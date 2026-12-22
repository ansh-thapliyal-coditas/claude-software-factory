---
name: cicd-docker-review
description: Factory checklist for reviewing CI/CD pipelines, Dockerfiles, compose files and deployment readiness. Covers build reproducibility, secret handling, image hardening, health checks and release safety. Use when pipeline or container files change, and in /factory-release and /factory-security configuration review.
---

# CI/CD and container review

## Dockerfile
- Multi-stage build: the build toolchain is not in the runtime image. Use a pinned base image tag (no `latest`), ideally a slim or JRE/distroless runtime.
- The process runs as a **non-root** user. Only the needed files are copied (check `.dockerignore`: no `.git`, `.env`, `node_modules`, build caches).
- No secrets in `ENV`, `ARG` or copied files. Build secrets use the build tool's secret mounts.
- `EXPOSE` matches the app port. A `HEALTHCHECK` exists, or the orchestrator probes the app's health endpoint.
- Layer order puts the dependency layer before the source layer, for caching. Package-manager caches are cleaned.

## Compose / local stacks
- Credentials come from env or `.env` files that are ignored by git. Any inline default is clearly a local-only dummy.
- Ports are bound to localhost where possible. Volumes are named.

## CI pipelines
- The pipeline runs the same gates the factory runs: build, tests, lint, dependency scan.
- Secrets come from the CI secret store, are never echoed, and are not exposed to PRs from forks.
- Third-party actions or images are pinned to versions or SHAs. Workflow permissions are least privilege.
- Artefacts are versioned and traceable to a commit. Deploy steps need a manual approval for production.

## Deployment readiness
- Config is externalised per environment, and new properties are documented with safe defaults.
- DB migrations run before or with the deployment, are backward-compatible with the previous version, and have a rollback.
- Health and readiness endpoints exist. Logs are structured, with no secrets or personal data.
- A rollback path is known: the previous image or tag, and reversible migrations.

Report findings in the factory finding format, citing `file:line`.
