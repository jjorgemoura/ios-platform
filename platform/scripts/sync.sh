#!/usr/bin/env bash
#
# sync.sh — copy the shared files in platform/templates/sync into library repos.
#
# Usage:
#   sync.sh --local-dir DIR [repo] Apply to a local checkout. Nothing is committed or pushed:
#                                  review the result with `git diff` in DIR. Needs no gh. Name
#                                  the repo to apply its sync_exclude list.
#   sync.sh [--dry-run] [repo ...] Clone each repo, apply, and open (or update) one pull
#                                  request per repo. Repos come from registry/repos.yml:
#                                  status: active and sync: true. Name repos to limit it.
#
#   --dry-run   Clone and show what would change, but do not commit, push or open PRs.
#
# How files map:
#   templates/sync/<path>       -> <repo>/<path>   (whole file, overwritten)
#   templates/sync/AGENTS.md    -> the block between the BEGIN/END platform markers inside
#                                  <repo>/AGENTS.md; the library part below it is kept.
#
# Exclusions: a repo's `sync_exclude: [path, ...]` in registry/repos.yml lists template files or
# folders (relative to templates/sync) that the repo owns or that do not apply to it. They are
# never written (ADR-0016).
#
# Known gaps (TODO):
#   - Files deleted from templates/sync are not deleted in the repos.
#
# Requirements: bash 3.2+, git, awk. For the PR mode also gh (authenticated).

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEMPLATES="$ROOT/templates/sync"
REGISTRY="$ROOT/registry/repos.yml"

# shellcheck source=lib/git-account.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/git-account.sh"

BRANCH="platform-sync"
BEGIN_MARK="<!-- BEGIN platform (synced, do not edit) -->"
END_MARK="<!-- END platform -->"

DRY_RUN=false
LOCAL_DIR=""
ONLY=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run)   DRY_RUN=true ;;
    --local-dir) LOCAL_DIR="${2:?--local-dir needs a directory}"; shift ;;
    -h|--help)   sed -n '2,27p' "$0"; exit 0 ;;
    *)           ONLY+=("$1") ;;
  esac
  shift
done

PLATFORM_SHA="$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo unknown)"

log() { printf '[%s] %s\n' "$1" "$2"; }

# Replace (or insert) the managed block in $2 with the contents of $1.
sync_managed_block() {
  local src="$1" dest="$2" tmp
  tmp="$(mktemp)"

  if [[ -f "$dest" ]] && grep -qF "$BEGIN_MARK" "$dest"; then
    awk -v begin="$BEGIN_MARK" -v end="$END_MARK" -v src="$src" '
      index($0, begin) == 1 { print; while ((getline line < src) > 0) print line; skip = 1; next }
      index($0, end)   == 1 { skip = 0 }
      !skip { print }
    ' "$dest" > "$tmp"
  else
    # No markers yet: put the managed block at the top, keep any existing content below.
    { echo "$BEGIN_MARK"; cat "$src"; echo "$END_MARK"; echo
      [[ -f "$dest" ]] && cat "$dest"; } > "$tmp"
  fi

  cat "$tmp" > "$dest"
  rm -f "$tmp"
}

# Template paths repo $1 owns, one per line, from its `sync_exclude: [a, b]` registry entry.
registry_excludes() {
  awk -v n="$1" '
    /^  - name:/ { inrepo = ($3 == n); next }
    inrepo && /^    sync_exclude:/ {
      sub(/^    sync_exclude: *\[/, ""); sub(/\].*$/, "")
      count = split($0, items, ",")
      for (i = 1; i <= count; i++) { gsub(/^ +| +$/, "", items[i]); if (items[i] != "") print items[i] }
    }
  ' "$REGISTRY"
}

# True when template path $1 is in the exclusion list $2, or inside an excluded folder.
is_excluded() {
  local rel="$1" item
  while IFS= read -r item; do
    [[ -n "$item" ]] || continue
    if [[ "$rel" == "$item" || "$rel" == "${item%/}/"* ]]; then return 0; fi
  done <<< "$2"
  return 1
}

# Copy every template file into the repo checkout at $1, skipping the paths repo $2 owns.
apply_templates() {
  local repo_dir="$1" repo="${2:-}" file rel excludes=""
  [[ -n "$repo" ]] && excludes="$(registry_excludes "$repo")"
  while IFS= read -r -d '' file; do
    rel="${file#"$TEMPLATES"/}"
    if is_excluded "$rel" "$excludes"; then
      continue
    fi
    mkdir -p "$repo_dir/$(dirname "$rel")"
    if [[ "$rel" == "AGENTS.md" ]]; then
      sync_managed_block "$file" "$repo_dir/$rel"
    else
      cp "$file" "$repo_dir/$rel"
    fi
  done < <(find "$TEMPLATES" -type f ! -name .DS_Store -print0)
}

# Names of repos to sync: status active and sync true.
registry_repos() {
  awk '
    function flush() { if (name != "" && status == "active" && sync == "true") print name }
    /^  - name:/ { flush(); name = $3; status = ""; sync = ""; next }
    /^    status:/ { status = $2; next }
    /^    sync:/ { sync = $2; next }
    END { flush() }
  ' "$REGISTRY"
}

sync_repo_in() {
  local name="$1" full="$2" dir="$3"

  log "$name" "cloning $full"
  clone_as_owner "$full" "$dir"
  git -C "$dir" checkout --quiet -B "$BRANCH"
  use_platform_identity "$dir"
  use_gh_credentials "$dir"

  apply_templates "$dir" "$name"

  if [[ -z "$(git -C "$dir" status --porcelain)" ]]; then
    log "$name" "up to date"
    return 0
  fi

  log "$name" "changes:"
  git -C "$dir" status --short | sed 's/^/    /'

  if $DRY_RUN; then
    git -C "$dir" --no-pager diff --stat
    return 0
  fi

  git -C "$dir" add -A
  git -C "$dir" commit --quiet -m "chore: sync platform templates (ios-platform@$PLATFORM_SHA)"
  # Force-push: the sync branch is always regenerated from main + templates.
  git -C "$dir" push --quiet --force origin "$BRANCH"

  local pr
  pr="$(gh pr list --repo "$full" --head "$BRANCH" --state open --json number -q '.[0].number')"
  if [[ -n "$pr" ]]; then
    gh pr comment "$pr" --repo "$full" --body "Updated to ios-platform@$PLATFORM_SHA."
    log "$name" "updated PR #$pr"
  else
    gh pr create --repo "$full" --head "$BRANCH" --base main \
      --title "chore: sync platform templates" \
      --body "Automated sync of shared files from \`platform/templates/sync\` at ios-platform@$PLATFORM_SHA.

Review the diff. The managed block in \`AGENTS.md\` is replaced; the rest of that file is untouched."
    log "$name" "opened PR"
  fi
}

# --- local mode ------------------------------------------------------------

if [[ -n "$LOCAL_DIR" ]]; then
  [[ -d "$LOCAL_DIR" ]] || { echo "error: $LOCAL_DIR is not a directory" >&2; exit 1; }
  apply_templates "$LOCAL_DIR" "${ONLY[0]:-}"
  log "$(basename "$LOCAL_DIR")" "applied. Review with: git -C \"$LOCAL_DIR\" diff"
  exit 0
fi

# --- PR mode ---------------------------------------------------------------

for tool in git gh; do
  command -v "$tool" >/dev/null || { echo "error: $tool is required" >&2; exit 1; }
done

OWNER="$(sed -n 's/^owner: *//p' "$REGISTRY" | head -n 1)"

REPOS=()
if [[ ${#ONLY[@]} -gt 0 ]]; then
  REPOS=("${ONLY[@]}")
else
  while IFS= read -r line; do REPOS+=("$line"); done < <(registry_repos)
fi

if [[ ${#REPOS[@]} -eq 0 ]]; then
  echo "No repos to sync (need status: active and sync: true in $REGISTRY)." >&2
  exit 0
fi

FAILED=()
for repo in "${REPOS[@]}"; do
  dir="$(mktemp -d)"
  # Not `if sync_repo_in` or `||`: bash ignores `set -e` there, so a failed push would go unnoticed.
  set +e
  (set -e; sync_repo_in "$repo" "$OWNER/$repo" "$dir")
  rc=$?
  set -e
  rm -rf "$dir"
  if [[ $rc -ne 0 ]]; then
    log "$repo" "FAILED"
    FAILED+=("$repo")
  fi
done

if [[ ${#FAILED[@]} -gt 0 ]]; then
  echo "Failed: ${FAILED[*]}" >&2
  exit 1
fi
