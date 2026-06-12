# Deployment Runbook

Use this runbook when setting up, deploying, testing, or recovering the project.

## Prerequisites

- Public GitHub repository
- AWS EC2 instance running Ubuntu or Amazon Linux
- Inbound port `80` open to users
- Inbound port `22` restricted to trusted IPs
- Docker installed on EC2, or permission to run `scripts/setup-ec2.sh`

## First-Time EC2 Setup

Copy the setup script:

```bash
scp -i /path/to/key.pem scripts/setup-ec2.sh ubuntu@EC2_PUBLIC_IP:/tmp/setup-ec2.sh
```

Run it:

```bash
ssh -i /path/to/key.pem ubuntu@EC2_PUBLIC_IP "sudo bash /tmp/setup-ec2.sh"
```

For Amazon Linux, replace `ubuntu` with `ec2-user`.

## Required GitHub Secrets

| Secret | Purpose |
| --- | --- |
| `EC2_HOST` | Public DNS name or IP address of the EC2 instance |
| `EC2_USER` | SSH username, usually `ubuntu` or `ec2-user` |
| `EC2_SSH_KEY` | Private SSH key for the EC2 instance |
| `REGISTRY_USERNAME` | Optional username for private registry pulls |
| `REGISTRY_TOKEN` | Optional token for private registry pulls |

## Normal Deployment

Push to `main`:

```bash
git push origin main
```

The pipeline will:

1. Build the Docker image.
2. Push it to GitHub Container Registry.
3. Copy deployment scripts to EC2.
4. Start the new image in the inactive color.
5. Run health checks.
6. Switch Nginx traffic if healthy.

## Rollback Demo

Run the workflow manually and set:

```text
force_health_fail = 1
```

Expected result:

- New candidate container starts.
- Candidate health check fails.
- Traffic remains on the previous active color.
- Workflow fails intentionally to show the rollback path.

Confirm the live app still works:

```bash
curl http://EC2_PUBLIC_IP/health
curl http://EC2_PUBLIC_IP/version
```

## Manual Rollback

SSH into EC2:

```bash
ssh -i /path/to/key.pem ubuntu@EC2_PUBLIC_IP
```

Run:

```bash
sudo /opt/cicd-demo/scripts/rollback.sh
```

The script switches traffic to the inactive color only if that container is present and healthy.

## Troubleshooting

Check running containers:

```bash
docker ps
```

Check active color:

```bash
cat /opt/cicd-demo/active_color
```

Check proxy logs:

```bash
docker logs cicd-demo-proxy
```

Check app logs:

```bash
docker logs cicd-demo-blue
docker logs cicd-demo-green
```

Check generated Nginx config:

```bash
cat /opt/cicd-demo/nginx/default.conf
```

## Common Failure Cases

| Symptom | Likely Cause | Fix |
| --- | --- | --- |
| `docker pull` fails | Private registry token missing | Add `REGISTRY_USERNAME` and `REGISTRY_TOKEN` |
| SSH fails | Wrong EC2 username or key | Check `EC2_USER` and `EC2_SSH_KEY` |
| Public health check fails | Security group or proxy issue | Verify port `80` and Nginx container |
| Candidate unhealthy | App startup or health endpoint issue | Check candidate container logs |
| Permission denied in `/opt/cicd-demo` | EC2 user does not own app directory | Rerun `setup-ec2.sh` with sudo |
