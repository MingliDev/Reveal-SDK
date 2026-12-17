#!/usr/bin/env bash
# Publishes a new RevealServer zip as a SwiftPM release.
#
# Usage:
#   scripts/release.sh /path/to/RevealServer-60.zip [--dry-run]
#
# The script:
#   1. validates and copies the zip into the repo root (Git LFS);
#   2. commits and pushes the zip, recording its commit SHA;
#   3. computes the SwiftPM checksum and updates Package.swift to point at
#      the immutable zip commit URL with the new checksum;
#   4. commits and pushes Package.swift;
#   5. creates and pushes the semver tag `1.<N>.0` (e.g. 1.60.0) so version
#      range requirements (upToNextMajor from 1.0.0) pick it up automatically.
#
# Requires: git, git-lfs, shasum, unzip.
# Set REVEAL_APP_WORKSPACE to an .xcworkspace path to refresh packages after
# tagging (e.g. ../tong-shu-almanac-2017/TongShuAlmanac_2017.xcworkspace).

set -euo pipefail

if [ $# -lt 1 ]; then
  echo "Usage: $0 /path/to/RevealServer-<version>.zip [--dry-run]" >&2
  exit 1
fi

SOURCE_ZIP="$1"
DRY_RUN=0
if [ "${2:-}" = "--dry-run" ]; then
  DRY_RUN=1
fi

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_ROOT"

if [ ! -f "$SOURCE_ZIP" ]; then
  echo "Error: zip not found: $SOURCE_ZIP" >&2
  exit 1
fi

ZIP_NAME="$(basename "$SOURCE_ZIP")"
if [[ "$ZIP_NAME" =~ ^RevealServer-([0-9]+)\.zip$ ]]; then
  VERSION="${BASH_REMATCH[1]}"
else
  echo "Error: expected filename RevealServer-<number>.zip, got: $ZIP_NAME" >&2
  exit 1
fi

ZIP_CONTENTS="$(unzip -l "$SOURCE_ZIP")"
if ! grep -qE 'RevealServer\.xcframework/' <<< "$ZIP_CONTENTS"; then
  echo "Error: $ZIP_NAME does not contain RevealServer.xcframework" >&2
  exit 1
fi

if ! command -v git-lfs >/dev/null 2>&1; then
  echo "Error: git-lfs is required (zips are stored in Git LFS)" >&2
  exit 1
fi

if [ "$DRY_RUN" -eq 1 ]; then
  echo "[dry-run] Would publish $ZIP_NAME as version $VERSION (tag 1.${VERSION}.0)"
  exit 0
fi

if [ -n "$(git status --porcelain)" ]; then
  echo "Error: working tree is not clean; commit or stash changes first." >&2
  git status --short >&2
  exit 1
fi

DEST_ZIP="$REPO_ROOT/$ZIP_NAME"
if [ "$SOURCE_ZIP" != "$DEST_ZIP" ]; then
  cp "$SOURCE_ZIP" "$DEST_ZIP"
fi

git add "$ZIP_NAME"
if git diff --cached --quiet; then
  echo "Error: $ZIP_NAME produced no change (already committed?)" >&2
  exit 1
fi
git commit -m "add ${ZIP_NAME}"
git push origin HEAD
ZIP_COMMIT="$(git rev-parse HEAD)"

CHECKSUM="$(shasum -a 256 "$DEST_ZIP" | awk '{print $1}')"
echo "Zip commit: $ZIP_COMMIT"
echo "Checksum:   $CHECKSUM"

python3 - "$CHECKSUM" "$ZIP_COMMIT" "$VERSION" <<'PY'
import re, sys
checksum, commit, version = sys.argv[1], sys.argv[2], sys.argv[3]
path = 'Package.swift'
s = open(path).read()
url = f'https://media.githubusercontent.com/media/MingliDev/Reveal-SDK/{commit}/RevealServer-{version}.zip'
s2, n1 = re.subn(r'url:\s*"[^"]+"', f'url: "{url}"', s, count=1)
s3, n2 = re.subn(r'checksum:\s*"[0-9a-fA-F]+"', f'checksum: "{checksum}"', s2, count=1)
if n1 != 1 or n2 != 1:
    raise SystemExit(f'Failed to update Package.swift (url={n1}, checksum={n2})')
open(path, 'w').write(s3)
PY

git add Package.swift
git commit -m "Update RevealServer to ${VERSION}"
git push origin HEAD

TAG="1.${VERSION}.0"
if git rev-parse -q --verify "refs/tags/$TAG" >/dev/null; then
  echo "Error: tag $TAG already exists" >&2
  exit 1
fi
git tag "$TAG"
git push origin "$TAG"

echo "Published RevealServer ${VERSION} as tag ${TAG}"

if [ -n "${REVEAL_APP_WORKSPACE:-}" ]; then
  echo "Refreshing Swift packages for $REVEAL_APP_WORKSPACE"
  xcodebuild -resolvePackageDependencies -workspace "$REVEAL_APP_WORKSPACE"
fi
