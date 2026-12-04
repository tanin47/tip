# CLAUDE.md

## Git workflow

- Don't use a local `main` branch. If one exists, delete it.
- Before starting any work, run `git fetch origin` and create a new branch from `origin/main`:
  `git fetch origin && git checkout -b <branch-name> origin/main`
- After a branch's pull request is merged, delete the local branch, and the remote branch if it still exists.

## Build and test

See [DEVELOP.md](DEVELOP.md).
