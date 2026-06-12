# Demo Video 03: Auto Rollback Demo

## Goal

Trigger a failed health check and show that the previous version stays live.

## Suggested Length

3 to 5 minutes.

## Setup

Have one healthy deployment already running.

## Demo Steps

1. Open GitHub Actions.
2. Select the workflow.
3. Click **Run workflow**.
4. Set:

```text
force_health_fail = 1
```

5. Start the workflow.
6. Watch the deployment logs show the candidate failing health checks.
7. Confirm the old app is still live:

```bash
curl http://EC2_PUBLIC_IP/health
curl http://EC2_PUBLIC_IP/version
```

8. SSH into EC2 and inspect containers:

```bash
docker ps
cat /opt/cicd-demo/active_color
```

## Voiceover Draft

This is the most important demo in the project. I am intentionally deploying a version with `FORCE_HEALTH_FAIL=1`. That makes the new container return HTTP 503 from `/health`.

The deployment script starts the candidate in the inactive color, then waits for Docker health checks. Because the candidate is unhealthy, the script removes it and exits with a failed deployment status. The important part is that Nginx was never switched to the bad version, so the previous healthy version continues serving users.

This is the difference between a pipeline that only deploys and a pipeline that understands failure.

## Expected Result

- GitHub Actions run fails.
- Failed candidate container is removed.
- Previous color remains active.
- Public `/health` still returns healthy.

## Shots

- Manual workflow input
- Failed health check logs
- Rollback or keep-old-version log line
- `curl /health` still succeeding
- `active_color` unchanged
