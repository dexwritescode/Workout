#!/usr/bin/env bash
# Writes code=true to $GITHUB_OUTPUT when anything other than docs changed since BASE,
# code=false for doc-only changes. Docs: *.md, docs/, Makefile.
# Falls back to code=true when BASE is missing or unknown (first push, force push).
set -euo pipefail

base="${1:-}"
out="${GITHUB_OUTPUT:-/dev/stdout}"

if [ -z "$base" ] || ! git cat-file -e "${base}^{commit}" 2>/dev/null; then
  echo "No usable base commit; running full CI"
  echo "code=true" >> "$out"
  exit 0
fi

changed="$(git diff --name-only "$base" HEAD)"
echo "Changed files:"
echo "$changed"

if echo "$changed" | grep -vE '(\.md$|^docs/|^Makefile$|^$)' >/dev/null; then
  echo "code=true" >> "$out"
else
  echo "Doc-only change; skipping build and tests"
  echo "code=false" >> "$out"
fi
