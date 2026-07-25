#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source "$script_dir/common.sh"
load_version "${1:?usage: bootstrap-host.sh android11|android14}"

sudo apt-get update
sudo apt-get install -y \
  adb bc bison build-essential ccache curl flex g++-multilib gcc-multilib \
  git git-lfs gnupg gperf imagemagick lib32readline-dev lib32z1-dev \
  libelf-dev liblz4-tool libncurses-dev libsdl1.2-dev libssl-dev libxml2 \
  libxml2-utils lzop pngcrush rsync schedtool squashfs-tools xsltproc zip \
  zlib1g-dev "$JAVA_PACKAGE"

mkdir -p "$FIND7_BUILD_ROOT/bin" "$LINEAGE_ROOT" "$OUT_DIR" "$CCACHE_DIR"
curl -L https://storage.googleapis.com/git-repo-downloads/repo \
  -o "$FIND7_BUILD_ROOT/bin/repo"
chmod 0755 "$FIND7_BUILD_ROOT/bin/repo"
git lfs install
