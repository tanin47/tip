# CLAUDE.md

## Git workflow

- Don't use a local `main` branch. If one exists, delete it.
- Before starting work when no pull request is open, run `git fetch origin` and create a new branch from `origin/main`:
  `git fetch origin && git checkout -b <branch-name> origin/main`
- Keep all changes on one branch and one pull request until that pull request is merged. Don't start a separate branch or pull request for new work while one is still open; add the new work to the open one.
- After a branch's pull request is merged, delete the local branch, and the remote branch if it still exists.

## Build and test

See [DEVELOP.md](DEVELOP.md).
