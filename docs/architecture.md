# Architecture

This project demonstrates a small but production-inspired CI/CD pipeline for a Dockerized service running on AWS EC2.

The core idea is simple: deploy the new version beside the old version, check it, then switch traffic only if it is healthy. If anything fails, keep or restore the last healthy version.

## System Context

```mermaid
flowchart LR
  Developer["Developer"] --> GitHub["GitHub Repository"]
  GitHub --> Actions["GitHub Actions"]
  Actions --> Registry["GitHub Container Registry"]
  Actions --> EC2["AWS EC2 Instance"]
  Registry --> EC2
  Users["Users"] --> Nginx["Nginx Reverse Proxy"]
  Nginx --> Blue["Blue App Container"]
  Nginx --> Green["Green App Container"]
```

## Runtime Components

| Component | Purpose |
| --- | --- |
| Sample app | Python HTTP service with `/health` and `/version` endpoints |
| Docker image | Immutable application artifact built by CI |
| GitHub Actions | Builds, pushes, and deploys the image |
| GitHub Container Registry | Stores deployable images |
| EC2 instance | Runs Docker containers and Nginx |
| Nginx container | Routes public traffic to the active app color |
| Blue and green containers | Two deployment slots used for safe switching |
| Deployment scripts | Shared deployment logic used by GitHub Actions and Jenkins |

## Deployment Flow

```mermaid
sequenceDiagram
  participant Dev as Developer
  participant CI as CI Pipeline
  participant Reg as Container Registry
  participant EC2 as EC2 Host
  participant New as Inactive Color
  participant Proxy as Nginx Proxy
  participant Old as Active Color

  Dev->>CI: Push to main
  CI->>CI: Build Docker image
  CI->>Reg: Push image tag
  CI->>EC2: SSH and run deploy.sh
  EC2->>Reg: Pull image
  EC2->>New: Start new container
  EC2->>New: Check Docker health
  alt Candidate is healthy
    EC2->>Proxy: Reload config to new color
    EC2->>Proxy: Check public /health
    alt Public check passes
      EC2->>EC2: Mark new color active
    else Public check fails
      EC2->>Proxy: Restore old color
      EC2->>New: Remove failed candidate
    end
  else Candidate is unhealthy
    EC2->>Old: Keep old container serving traffic
    EC2->>New: Remove failed candidate
  end
```

## Rollback Strategy

Rollback is handled in two places:

1. **Before traffic switch:** the new container must pass Docker health checks. If it fails, Nginx is never pointed at it.
2. **After traffic switch:** the public `/health` endpoint must pass through Nginx. If it fails, Nginx is switched back to the previous active color.

This gives two layers of validation:

- Container-local validation confirms the app process works.
- Public validation confirms the proxy and app are working together.

## Blue/Green Model

The EC2 host keeps two app container names:

```text
cicd-demo-blue
cicd-demo-green
```

Only one color receives traffic at a time. The inactive color is replaced during deployment. The file below records the active color:

```text
/opt/cicd-demo/active_color
```

Nginx reads a generated config from:

```text
/opt/cicd-demo/nginx/default.conf
```

When deployment succeeds, the active color file is updated. When deployment fails, it stays on or returns to the previous healthy color.

## Health Checks

The application exposes:

```text
GET /health
GET /version
```

`/health` returns HTTP 200 for healthy releases and HTTP 503 when the environment variable below is enabled:

```text
FORCE_HEALTH_FAIL=1
```

That switch exists so the rollback path can be demonstrated without breaking the app code on purpose.

## Security Notes

- SSH keys are stored as GitHub Actions secrets.
- Registry tokens are optional and only needed when pulling private images.
- The EC2 security group should expose port `80` publicly and port `22` only from trusted IPs.
- No cloud credentials are stored in the repository.

## Limitations

This project intentionally uses plain Docker on EC2 to keep the learning focused. For larger systems, the next step would be to move this pattern to ECS, Kubernetes, or an orchestrator that has service discovery, autoscaling, and deployment history built in.
