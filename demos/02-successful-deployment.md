# Demo Video 02: Successful Deployment

## Goal

Show a normal healthy deployment from GitHub Actions to EC2.

## Suggested Length

3 to 5 minutes.

## Setup

Before recording:

- EC2 is configured with `scripts/setup-ec2.sh`.
- GitHub repository secrets are added.
- The workflow has permission to publish packages.
- Port `80` is open in the EC2 security group.

## Demo Commands

Check the current live version:

```bash
curl http://EC2_PUBLIC_IP/version
```

Push a small change:

```bash
git add .
git commit -m "Demo successful deployment"
git push origin main
```

On EC2, inspect containers:

```bash
docker ps
cat /opt/cicd-demo/active_color
```

Check the new live version:

```bash
curl http://EC2_PUBLIC_IP/health
curl http://EC2_PUBLIC_IP/version
```

## Voiceover Draft

In this demo, I am showing the happy path. A push to `main` starts the GitHub Actions workflow. The workflow builds a Docker image, tags it with the commit SHA, pushes it to GitHub Container Registry, and connects to EC2 over SSH.

On the server, the deployment script checks which color is active, then starts the new version in the inactive color. The candidate container must become healthy before traffic changes. After that, Nginx reloads and the public health check confirms the app is reachable through the same path users use.

The deployment only gets marked successful after both health checks pass.

## Shots

- Git push
- GitHub Actions build logs
- Docker image push logs
- Deploy logs showing candidate health
- EC2 `docker ps`
- Browser or terminal showing `/health`
