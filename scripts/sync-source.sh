#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source "$script_dir/common.sh"
load_version "${1:?usage: sync-source.sh android11|android14}"

mkdir -p "$LINEAGE_ROOT/.repo/local_manifests" "$FIND7_BUILD_ROOT/manifests"
cd "$LINEAGE_ROOT"

if [[ ! -d .repo/manifests ]]; then
  repo init -u "$MANIFEST_URL" -b "$MANIFEST_BRANCH" --git-lfs --no-clone-bundle
fi
git -C .repo/manifests fetch origin "$MANIFEST_COMMIT"
git -C .repo/manifests checkout --detach "$MANIFEST_COMMIT"
install -m 0644 \
  "$maintenance_root/manifests/$FIND7_VERSION/local_manifests/find7.xml" \
  .repo/local_manifests/find7.xml
repo sync -c --no-clone-bundle --optimized-fetch --prune \
  --retry-fetches=3 -j"${FIND7_SYNC_JOBS:-$DEFAULT_SYNC_JOBS}"
repo manifest -r -o "$FIND7_BUILD_ROOT/manifests/locked.xml"
sha256sum "$FIND7_BUILD_ROOT/manifests/locked.xml"
