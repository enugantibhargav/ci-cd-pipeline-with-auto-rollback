# Demo Videos

This folder contains recording-ready outlines for demo videos you can add to the public GitHub repository and LinkedIn posts.

Actual videos should be recorded after the repository is connected to your GitHub account and an EC2 instance. The scripts below are designed to make the demos short, repeatable, and easy to explain.

## Recommended Videos

| Video | Length | Goal |
| --- | --- | --- |
| `01-project-walkthrough.md` | 2 to 3 minutes | Explain the repository and architecture |
| `02-successful-deployment.md` | 3 to 5 minutes | Show a healthy deploy from GitHub Actions to EC2 |
| `03-auto-rollback-demo.md` | 3 to 5 minutes | Trigger a failed health check and prove rollback works |

## Where to Host

Good options:

- Upload to LinkedIn with your learning post.
- Upload to YouTube as unlisted or public and link from the README.
- Attach short clips to a GitHub Release.
- Store small compressed clips in `demos/media/` only if the files are small enough for GitHub.

## Recording Checklist

- Keep terminal font large enough to read.
- Hide private keys, tokens, IP allowlists, and account details.
- Show the GitHub Actions run result.
- Show `curl /health` and `curl /version`.
- Show `docker ps` on EC2 during the rollback demo.
- End each video with what you learned.
