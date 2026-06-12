# CI/CD Pipeline with Auto Rollback

This project is a complete learning scaffold for deploying a Dockerized app to an AWS EC2 instance with automatic rollback when health checks fail.

The primary pipeline uses GitHub Actions. A Jenkinsfile is also included as an equivalent option. Both pipelines call the same EC2 deployment scripts so the rollback behavior is consistent.

## What You Build

- Docker image build and push
- SSH-based deployment to EC2
- Blue/green container switching
- Docker health checks before traffic changes
- Public health checks after traffic changes
- Automatic rollback if the new version fails
- Manual rollback script for recovery drills

## Architecture

```mermaid
flowchart LR
  Dev["Developer pushes to main"] --> CI["GitHub Actions or Jenkins"]
  CI --> Build["Build Docker image"]
  Build --> Registry["Container registry"]
  CI --> SSH["SSH to EC2"]
  SSH --> Pull["Pull new image"]
  Pull --> Candidate["Start inactive color"]
  Candidate --> Health["Check Docker health"]
  Health -->|healthy| Switch["Reload Nginx to new color"]
  Health -->|failed| KeepOld["Keep old color live"]
  Switch --> PublicCheck["Check public /health"]
  PublicCheck -->|healthy| Success["Mark new color active"]
  PublicCheck -->|failed| Rollback["Switch Nginx back to old color"]
```

## Repository Layout

```text
.
├── .github/workflows/cicd.yml
├── Jenkinsfile
├── Dockerfile
├── app/server.py
├── demos/
│   ├── 01-project-walkthrough.md
│   ├── 02-successful-deployment.md
│   └── 03-auto-rollback-demo.md
├── docs/
│   ├── architecture.md
│   ├── decisions.md
│   └── deployment-runbook.md
├── scripts/
│   ├── deploy.sh
│   ├── health-check.sh
│   ├── lib.sh
│   ├── rollback.sh
│   └── setup-ec2.sh
├── social/linkedin-posts.md
└── README.md
```

## Project Documentation

- [Architecture](docs/architecture.md) explains the blue/green EC2 deployment flow.
- [Architecture decisions](docs/decisions.md) records why the project uses GitHub Actions, Docker, Nginx, and health checks.
- [Deployment runbook](docs/deployment-runbook.md) gives setup, deployment, rollback, and troubleshooting steps.
- [Publish guide](docs/publish-to-github.md) shows the exact commands to create the public GitHub repository.
- [Demo video scripts](demos/README.md) provide recording plans for a project walkthrough, successful deployment, and rollback demo.
- [LinkedIn post drafts](social/linkedin-posts.md) help explain the learning publicly.

## Local Run

```bash
docker build -t cicd-rollback-demo:local .
docker run --rm -p 8080:8080 cicd-rollback-demo:local
curl http://localhost:8080/health
```

To simulate a bad release:

```bash
docker run --rm -p 8080:8080 -e FORCE_HEALTH_FAIL=1 cicd-rollback-demo:local
curl http://localhost:8080/health
```

## EC2 Setup

Start with an Ubuntu or Amazon Linux EC2 instance. Open inbound TCP port `80` in the instance security group.

Copy and run the setup script on the instance:

```bash
scp -i /path/to/key.pem scripts/setup-ec2.sh ubuntu@EC2_PUBLIC_IP:/tmp/setup-ec2.sh
ssh -i /path/to/key.pem ubuntu@EC2_PUBLIC_IP "sudo bash /tmp/setup-ec2.sh"
```

For Amazon Linux, use the `ec2-user` username instead of `ubuntu`.

The setup script installs Docker, creates `/opt/cicd-demo`, and prepares the Nginx reverse proxy directory used by deployments.

## GitHub Actions Setup

The workflow builds and pushes an image to GitHub Container Registry:

```text
ghcr.io/<owner>/<repo>:<commit-sha>
```

Add these repository secrets:

| Secret | Required | Description |
| --- | --- | --- |
| `EC2_HOST` | yes | EC2 public DNS name or IP address |
| `EC2_USER` | yes | SSH username, usually `ubuntu` or `ec2-user` |
| `EC2_SSH_KEY` | yes | Private SSH key with access to the instance |
| `REGISTRY_USERNAME` | optional | Registry username for EC2 `docker pull` |
| `REGISTRY_TOKEN` | optional | Registry token for EC2 `docker pull` |

If the GHCR package is private, set `REGISTRY_USERNAME` and `REGISTRY_TOKEN` to a GitHub user and a PAT with package read permission. If the package is public, those two can be omitted.

Deployments run on pushes to `main`. You can also trigger the workflow manually.

## Test Automatic Rollback

1. Deploy a healthy version from `main`.
2. Run the GitHub Actions workflow manually.
3. Set `force_health_fail` to `1`.
4. Watch the deployment fail its candidate health check.
5. Confirm the old version is still live:

```bash
curl http://EC2_PUBLIC_IP/health
```

The failed candidate container is removed and Nginx keeps routing to the previous healthy container.

## Manual Rollback

On the EC2 instance:

```bash
sudo /opt/cicd-demo/scripts/rollback.sh
```

This switches traffic back to the inactive color if that container is present and healthy.

## Deployment Strategy

The EC2 host runs two app container names:

- `cicd-demo-blue`
- `cicd-demo-green`

Nginx runs as `cicd-demo-proxy` and routes port `80` to whichever color is active. During deployment, the inactive color is replaced with the new image and checked first. If it passes, Nginx reloads to route traffic to the new color. If the public health check fails after the switch, the script reloads Nginx back to the old color.

This is a compact version of blue/green deployment. It keeps the last healthy release available for rollback without needing an orchestrator.

## Useful EC2 Commands

```bash
docker ps
cat /opt/cicd-demo/active_color
docker logs cicd-demo-proxy
docker logs cicd-demo-blue
docker logs cicd-demo-green
curl http://localhost/health
```

## Jenkins Option

The included `Jenkinsfile` expects:

- Docker available on the Jenkins agent
- SSH access to the EC2 host
- Credentials named `registry-credentials` for the container registry
- SSH credential named `ec2-ssh-key`

Configure these Jenkins environment values for your repo:

```groovy
REGISTRY = 'ghcr.io'
IMAGE_NAME = 'owner/repo'
EC2_HOST = 'EC2_PUBLIC_IP'
EC2_USER = 'ubuntu'
```

The Jenkins pipeline also supports a `FORCE_HEALTH_FAIL` parameter for rollback testing.
