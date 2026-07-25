#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source "$script_dir/common.sh"
load_version "${1:?usage: apply-patches.sh android11|android14}"

series="$maintenance_root/patches/$FIND7_VERSION/series.tsv"
if [[ ! -f "$series" ]]; then
  printf 'No cross-project patches required for %s.\n' "$FIND7_VERSION"
  exit 0
fi

while IFS=$'\t' read -r project patch_name; do
  [[ -z "$project" || "$project" == \#* ]] && continue
  repo="$LINEAGE_ROOT/$project"
  patch="$maintenance_root/patches/$FIND7_VERSION/$patch_name"
  if git -C "$repo" apply --check "$patch"; then
    git -C "$repo" apply "$patch"
    printf 'APPLIED %s -> %s\n' "$patch_name" "$project"
  elif git -C "$repo" apply --reverse --check "$patch"; then
    printf 'PRESENT %s -> %s\n' "$patch_name" "$project"
  else
    printf 'Patch cannot be applied cleanly: %s\n' "$patch_name" >&2
    exit 1
  fi
done <"$series"
