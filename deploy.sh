#!/usr/bin/env bash
# Manual/offline fallback deploy: build the site and publish it to the
# mixcas/mixcas.github.io submodule. GitHub Actions is the primary deploy path.
set -euo pipefail

msg="${1:-rebuilding site $(date)}"

echo -e "\033[0;32mDeploying updates to GitHub...\033[0m"

cd "$(git rev-parse --show-toplevel)"

if ! git symbolic-ref -q HEAD >/dev/null; then
  echo "error: HEAD is detached; check out a branch before deploying" >&2
  exit 1
fi

# In a submodule public/.git is a file (a gitfile), not a directory, so ask
# Git whether the path is a working tree instead of testing for a directory.
if ! git -C public rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "error: public/ is not an initialized submodule; run 'git submodule update --init public'" >&2
  exit 1
fi

if ! git -C public symbolic-ref -q HEAD >/dev/null; then
  echo "error: public/ is in detached HEAD state; run 'git -C public switch main' first" >&2
  exit 1
fi

if ! command -v rsync >/dev/null 2>&1; then
  echo "error: rsync is required" >&2
  exit 1
fi

# Build into a clean temporary directory, then mirror it into public/. The
# rsync excludes keep the hosting repo's own files (.git, .gitignore, CNAME).
build_dir="$(mktemp -d)"
trap 'rm -rf "$build_dir"' EXIT

hugo --cleanDestinationDir --destination "$build_dir"

rsync -a --checksum --delete \
  --exclude=.git \
  --exclude=.gitignore \
  --exclude=CNAME \
  "$build_dir/" public/

cd public
git add -A

if git diff --cached --quiet; then
  echo "Nothing to deploy: build output is unchanged."
  exit 0
fi

git commit -m "$msg"
git push origin HEAD:main
