#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source "$script_dir/common.sh"
load_version "${1:?usage: build.sh android11|android14 [target]}"
target=${2:-bacon}

cd "$LINEAGE_ROOT"
source build/envsetup.sh
export USE_CCACHE=1
export WITH_TWRP=false
ccache --max-size "${FIND7_CCACHE_SIZE:-20G}"
lunch "$LUNCH_TARGET"
m "$target" -j"${FIND7_BUILD_JOBS:-$DEFAULT_BUILD_JOBS}"

if [[ "$target" == bacon ]]; then
  release_dir="$FIND7_BUILD_ROOT/releases/$(date +%Y%m%d-%H%M%S)"
  mkdir -p "$release_dir"
  find "$OUT_DIR/target/product/find7" -maxdepth 1 -type f \
    \( -name 'lineage-*.zip' -o -name 'boot.img' -o -name 'recovery.img' \) \
    -exec cp -a {} "$release_dir/" \;
  sha256sum "$release_dir"/* >"$release_dir/SHA256SUMS"
  repo manifest -r -o "$release_dir/manifest.xml"
fi
