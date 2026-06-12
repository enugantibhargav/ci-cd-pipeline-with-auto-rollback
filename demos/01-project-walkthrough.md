# Demo Video 01: Project Walkthrough

## Goal

Explain the project as a public GitHub portfolio entry.

## Suggested Length

2 to 3 minutes.

## Storyline

1. Open the GitHub repository.
2. Show the README and architecture diagram.
3. Explain the problem: deployments can fail after code is shipped.
4. Explain the solution: blue/green deployment with health checks and rollback.
5. Open the main files:
   - `.github/workflows/cicd.yml`
   - `scripts/deploy.sh`
   - `scripts/rollback.sh`
   - `app/server.py`
6. End with the key learning: CI/CD is not just automation, it is also failure handling.

## Voiceover Draft

This project is a CI/CD pipeline with automatic rollback. The app is intentionally simple because the focus is the deployment strategy. GitHub Actions builds a Docker image, pushes it to a registry, then deploys it to an EC2 host. On EC2, the deployment script uses blue and green containers. The new version starts in the inactive slot and must pass health checks before Nginx routes traffic to it. If the checks fail, traffic stays on the previous healthy version.

The biggest lesson from this project is that a deployment pipeline should not only answer, "Can I ship?" It should also answer, "What happens when the ship fails?"

## Shots

- Repository home page
- README architecture section
- GitHub Actions workflow
- Deployment script rollback function
- Health endpoint in the app
