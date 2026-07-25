#!/usr/bin/env bash

maintenance_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

load_version() {
  local version=${1:?Android version is required}
  local config="$maintenance_root/config/$version.env"

  if [[ ! -f "$config" ]]; then
    printf 'Unknown build version: %s\n' "$version" >&2
    exit 2
  fi

  source "$config"
  export FIND7_VERSION="$version"
  export FIND7_BUILD_ROOT="${FIND7_BUILD_ROOT:-$maintenance_root/.work/$version}"
  export LINEAGE_ROOT="${LINEAGE_ROOT:-$FIND7_BUILD_ROOT/src}"
  export OUT_DIR="${OUT_DIR:-$FIND7_BUILD_ROOT/out}"
  export CCACHE_DIR="${CCACHE_DIR:-$FIND7_BUILD_ROOT/ccache}"
  export PATH="$FIND7_BUILD_ROOT/bin:$PATH"
}
