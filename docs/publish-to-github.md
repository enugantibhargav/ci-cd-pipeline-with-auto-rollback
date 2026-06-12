# Publish to GitHub

The local project is already committed on branch `main`.

The target public repository name is:

```text
ci-cd-pipeline-with-auto-rollback
```

## Authenticate GitHub CLI

Run:

```bash
gh auth login -h github.com
```

Choose:

- Git protocol: `HTTPS`
- Authenticate Git with GitHub credentials: `Yes`
- Browser or device-code login: either is fine

Verify:

```bash
gh auth status
```

## Create and Push the Public Repository

From the project folder:

```bash
gh repo create enugantibhargav/ci-cd-pipeline-with-auto-rollback \
  --public \
  --source=. \
  --remote=origin \
  --push \
  --description "CI/CD pipeline with automatic rollback using GitHub Actions, Jenkins, Docker, and AWS EC2"
```

## Add Suggested Topics

```bash
gh repo edit enugantibhargav/ci-cd-pipeline-with-auto-rollback \
  --add-topic devops \
  --add-topic cicd \
  --add-topic docker \
  --add-topic aws \
  --add-topic github-actions \
  --add-topic jenkins \
  --add-topic rollback \
  --add-topic blue-green-deployment
```

## Repository URL

After publishing, the repository will be available at:

```text
https://github.com/enugantibhargav/ci-cd-pipeline-with-auto-rollback
```
