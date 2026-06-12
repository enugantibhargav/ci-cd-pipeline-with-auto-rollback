# LinkedIn Post Drafts

Use these posts to explain your learning journey when you publish the project.

## Post 1: Project Launch

I built a CI/CD pipeline with automatic rollback using GitHub Actions, Docker, and AWS EC2.

The goal was not just to deploy an app. The goal was to understand what should happen when a deployment fails.

What the project does:

- Builds a Docker image in CI
- Pushes it to GitHub Container Registry
- Deploys to an EC2 instance over SSH
- Runs the new version in an inactive blue/green slot
- Checks container health before switching traffic
- Checks public health after switching traffic
- Automatically rolls back if health checks fail

The biggest learning was this: a good pipeline is not only about speed. It is about confidence. It should make success repeatable and failure recoverable.

GitHub: https://github.com/enugantibhargav

#DevOps #CICD #Docker #AWS #GitHubActions #CloudComputing

## Post 2: Architecture Learning

While building my CI/CD rollback project, I learned why deployment strategy matters as much as the pipeline tool.

The app uses a simple blue/green model on EC2:

- `cicd-demo-blue`
- `cicd-demo-green`

Nginx routes traffic to only one color at a time. During deployment, the inactive color is replaced with the new Docker image. If it passes health checks, Nginx switches traffic. If it fails, the previous color keeps serving users.

This helped me understand an important DevOps concept:

Do not replace the working version until the new version proves it can work.

It sounds obvious, but implementing it with scripts, health checks, Docker, and CI/CD made the idea much clearer.

GitHub: https://github.com/enugantibhargav

#DevOps #DeploymentStrategy #BlueGreenDeployment #AWS #Docker

## Post 3: Rollback Learning

I added automatic rollback to a CI/CD pipeline, and it changed how I think about deployments.

Before this project, I thought of CI/CD as:

1. Build
2. Test
3. Deploy

Now I think about it as:

1. Build
2. Test
3. Deploy candidate
4. Verify health
5. Switch traffic
6. Verify again
7. Roll back if needed

The second verification step is important. A container can be healthy by itself, but users reach it through the public traffic path. That is why this project checks both the Docker health check and the public `/health` endpoint through Nginx.

My key takeaway: rollback is not a backup plan you write later. It should be part of the deployment design from the beginning.

GitHub: https://github.com/enugantibhargav

#CICD #Rollback #DevOpsLearning #GitHubActions #AWS

## Post 4: Honest Build Reflection

I built a public DevOps project: a CI/CD pipeline with automatic rollback.

The most valuable part was not the YAML file. It was learning how many small decisions are involved in making deployment safer:

- Where should the Docker image be stored?
- How does EC2 pull the image?
- What happens if the new container starts but health checks fail?
- What happens if Nginx reload fails?
- How do I prove rollback works in a demo?

I used a failure flag, `FORCE_HEALTH_FAIL=1`, to intentionally break the health endpoint and test the rollback path. That made the failure scenario repeatable instead of random.

This project helped me connect CI/CD basics with real failure handling.

GitHub: https://github.com/enugantibhargav

#DevOps #LearningInPublic #CloudProjects #Docker #AWS #GitHubActions
