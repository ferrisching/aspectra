#!/bin/bash
# Create a GitHub Release for Aspectra from locally built DMG/ZIP.
#
# This script does NOT commit or push source code. It only uploads the
# release assets (and lets GitHub create the tag for the release).
# Default mode creates a DRAFT release; use --publish to publish directly.
set -euo pipefail
cd "$(dirname "$0")"

VERSION="$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Info.plist)"
TAG="v$VERSION"
REPO=""
DRAFT=1
YES=0
DRY_RUN=0

usage() {
  cat <<EOF
Usage: ./release-gh.sh [options]

  --tag <tag>      Release tag (default: v<VERSION>, e.g. v1.0.1)
  --repo <owner/name>  GitHub repo; otherwise use the current git remote
  --publish        Publish directly instead of creating a draft
  --yes            Skip the confirmation prompt
  --dry-run        Print what would be uploaded, do nothing remote
  -h, --help       Show this help
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --tag) TAG="${2:?missing tag}"; shift 2 ;;
    --repo) REPO="${2:?missing owner/name}"; shift 2 ;;
    --publish) DRAFT=0; shift ;;
    --yes) YES=1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1"; usage; exit 1 ;;
  esac
done

ASSETS=(
  "dist/Aspectra-$VERSION.dmg"
  "dist/Aspectra-$VERSION.zip"
  "dist/SHA256SUMS-$VERSION.txt"
)

echo "Aspectra $VERSION  ->  release $TAG"
./package.sh

for asset in "${ASSETS[@]}"; do
  [ -f "$asset" ] || { echo "Missing asset: $asset"; exit 1; }
done

RELEASE_ARGS=(release create "$TAG" "${ASSETS[@]}" --title "Aspectra $VERSION" --notes-file RELEASE_NOTES.md)
if [ "$DRAFT" -eq 1 ]; then
  RELEASE_ARGS+=(--draft)
fi
if [ -n "$REPO" ]; then
  RELEASE_ARGS+=(--repo "$REPO")
fi

if [ "$DRY_RUN" -eq 1 ]; then
  echo
  echo "Dry run; command that would run:"
  printf "  gh"
  printf " %q" "${RELEASE_ARGS[@]}"
  printf "\n"
  exit 0
fi

command -v gh >/dev/null 2>&1 || { echo "GitHub CLI (gh) is required: brew install gh"; exit 1; }
gh auth status >/dev/null 2>&1 || { echo "gh is not authenticated. Run: gh auth login"; exit 1; }

if [ -z "$REPO" ]; then
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || {
    echo "Not inside a git repository; pass --repo owner/name."
    exit 1
  }
  gh repo view >/dev/null 2>&1 || {
    echo "No GitHub repository configured for this git repo; add a remote or pass --repo owner/name."
    exit 1
  }
fi

VIEW_ARGS=(release view "$TAG")
if [ -n "$REPO" ]; then
  VIEW_ARGS+=(--repo "$REPO")
fi
if gh "${VIEW_ARGS[@]}" >/dev/null 2>&1; then
  echo "Release $TAG already exists."
  exit 1
fi

if [ -n "$(git status --porcelain 2>/dev/null || true)" ]; then
  echo "Warning: working tree has uncommitted changes; release assets come from the current files."
fi

if [ "$YES" -eq 0 ]; then
  printf "Create %s%s on GitHub? [y/N] " "$TAG" "$( [ "$DRAFT" -eq 1 ] && echo " (draft)" )"
  read -r answer
  case "$answer" in
    y|Y|yes|YES) ;;
    *) echo "Aborted."; exit 1 ;;
  esac
fi

gh "${RELEASE_ARGS[@]}"
echo "Done. Review the release on GitHub, then publish it if it is a draft."