#!/bin/bash
# Unattended publish: copy the freshly built dashboard into site/, commit it, push.
# Called by refresh-scheduled.sh only after a refresh succeeded, so a failed or partial
# refresh never reaches the live site. Non-fatal to the caller: the warehouse refresh
# has already succeeded by the time this runs.
#
# Only site/index.html is ever committed (pathspec commit), so anything else staged or
# modified in the working tree is left alone.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

say() { printf '[%s] publish: %s\n' "$(date +%H:%M:%S)" "$*"; }

branch="$(git rev-parse --abbrev-ref HEAD)"
if [ "$branch" != "main" ]; then
  say "on branch '$branch', not main — skipping"
  exit 1
fi

[ -f dashboard.html ] || { say "dashboard.html missing — skipping"; exit 1; }
cp dashboard.html site/index.html || exit 1

if git diff --quiet -- site/index.html; then
  say "site/index.html unchanged — nothing to publish"
  exit 0
fi

through="$(sqlite3 foundry_analytics.db 'SELECT MAX(run_day) FROM v_agent_runs' 2>/dev/null || echo unknown)"
git add site/index.html || exit 1
git commit -m "Update dashboard (data through $through)" -- site/index.html || exit 1
if git push origin main; then
  say "pushed (data through $through)"
else
  say "PUSH FAILED — commit is local only; run 'git push' by hand"
  exit 1
fi
