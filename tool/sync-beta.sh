#!/usr/bin/env bash
# Resets beta to main once its pull request is merged. main keeps a linear history, so a
# merge copies beta's commits with new SHAs; beta must start again from main, or the next
# pull request conflicts with the copies (CONTRIBUTING.md#workflow).
set -euo pipefail

cd "$(dirname "$0")/.."

die() {
  echo "sync-beta: $*" >&2
  exit 1
}

dry_run=false
case ${1:-} in
  '') ;;
  --dry-run) dry_run=true ;;
  *)
    echo "usage: tool/sync-beta.sh [--dry-run]" >&2
    exit 2
    ;;
esac

[[ $(git symbolic-ref --short -q HEAD) == beta ]] || die "check out beta first"
[[ -z $(git status --porcelain --untracked-files=no) ]] ||
  die "the working tree has changes; commit or stash them"

git fetch -q origin
main=$(git rev-parse origin/main)
remote=$(git rev-parse origin/beta)

[[ $(git rev-parse beta) == "$remote" ]] ||
  die "beta differs from origin/beta: push or pull it first"
if [[ $remote == "$main" ]]; then
  echo "beta is main already ($(git rev-parse --short "$main"))"
  exit 0
fi

# Every commit of beta must have reached main: as itself or as a copy with the same patch
# (Rebase). A squashed or conflict-resolved merge changes the patches; then beta's content
# must equal main's.
missing=$(git cherry "$main" "$remote" | sed -n 's/^+ //p')
if [[ -n $missing ]] && ! git diff --quiet "$main" "$remote"; then
  echo "sync-beta: these commits of beta are not in main; merge them first:" >&2
  git log --no-walk --format='  %h %s' $missing >&2
  exit 1
fi

echo "beta: $(git rev-parse --short "$remote") -> $(git rev-parse --short "$main") (origin/main)"
if $dry_run; then
  echo "dry run: nothing changed"
  exit 0
fi
git reset -q --hard "$main"
# Fails if someone pushed to beta after the fetch above.
git push --force-with-lease="beta:$remote" origin beta
