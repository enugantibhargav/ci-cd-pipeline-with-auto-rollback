# Architecture Decisions

This file records the major implementation choices and the tradeoffs behind them.

## ADR 001: Use GitHub Actions as the Primary CI/CD Tool

**Status:** Accepted

GitHub Actions is the primary pipeline because it is easy to connect to a public GitHub repository and works well for a portfolio project. It can build the Docker image, push to GitHub Container Registry, and SSH into EC2 from one workflow.

**Alternatives considered:**

- Jenkins: useful in enterprise environments, but requires a running Jenkins controller and more setup.
- AWS CodePipeline: more cloud-native, but adds AWS-specific moving parts that are not necessary for the learning goal.

**Decision:** Use GitHub Actions as the main path and include Jenkins as an optional equivalent.

## ADR 002: Use Docker Images as Deployment Artifacts

**Status:** Accepted

The pipeline builds a Docker image once and deploys that exact image to EC2. This avoids differences between the CI machine and the server.

**Benefits:**

- Repeatable deploys
- Simple rollback target
- Easy health check support
- Same artifact can be used by GitHub Actions or Jenkins

**Tradeoff:** The EC2 host must have Docker installed and running.

## ADR 003: Use Blue/Green Containers Instead of In-Place Restart

**Status:** Accepted

An in-place restart would stop the old container before the new container is proven healthy. That creates unnecessary downtime and makes rollback harder.

Blue/green deployment keeps the current version running while the candidate version starts in the inactive slot.

**Decision:** Use `cicd-demo-blue` and `cicd-demo-green` containers with Nginx routing traffic to the active color.

## ADR 004: Use Nginx as the Traffic Switch

**Status:** Accepted

Nginx provides a small, understandable routing layer on EC2. The deployment script generates an Nginx config pointing to the active color and reloads the proxy.

**Benefits:**

- No app port changes exposed to users
- Easy public health check through the real traffic path
- Clear rollback by restoring the previous upstream

**Tradeoff:** Reloading proxy config is another step that can fail, so the deployment script treats proxy reload failure as a deployment failure.

## ADR 005: Perform Two Health Checks

**Status:** Accepted

The deployment performs:

1. Docker container health check on the candidate container.
2. Public HTTP health check through Nginx after traffic switch.

The first check catches application startup issues. The second catches routing and proxy mistakes.

**Decision:** Require both checks before marking the deployment successful.

## ADR 006: Keep Deployment Logic in Scripts

**Status:** Accepted

Both GitHub Actions and Jenkins call the same deployment scripts. This avoids duplicating rollback logic in two pipeline syntaxes.

**Benefits:**

- Easier testing
- Same behavior across CI tools
- Cleaner pipeline files

**Tradeoff:** The EC2 host needs the latest scripts copied before each deployment.

## ADR 007: Use a Simulated Failure Flag for Demo Purposes

**Status:** Accepted

The app supports:

```text
FORCE_HEALTH_FAIL=1
```

This intentionally makes `/health` return HTTP 503. It lets the rollback behavior be demonstrated safely.

**Decision:** Keep this flag because it turns rollback into a repeatable demo instead of relying on a random failure.
