#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp_dir="$(mktemp -d)"
trap 'rm -rf -- "$tmp_dir"' EXIT

chmod +x \
    "$script_dir/tests/mocks/xbps-install" \
    "$script_dir/tests/mocks/xbps-remove" \
    "$script_dir/tests/mocks/xbps-query"

state_dir="$tmp_dir/state"
mkdir -p "$state_dir"
printf 'demo=1.0\nkeep=3.0\n' >"$state_dir/packages"

"$script_dir/vino.sh" --test-mode --state-dir "$state_dir" \
    install demo=2.0 newpkg=1.0

grep -qx 'demo=2.0' "$state_dir/packages"
grep -qx 'newpkg=1.0' "$state_dir/packages"
grep -qx 'keep=3.0' "$state_dir/packages"

"$script_dir/vino.sh" --test-mode --state-dir "$state_dir" \
    remove newpkg

! grep -q '^newpkg=' "$state_dir/packages"
grep -qx 'demo=2.0' "$state_dir/packages"

# Search returns matching package names and versions from mock state.
search_output="$(
    "$script_dir/vino.sh" --test-mode --state-dir "$state_dir" search demo
)"
grep -qx 'demo-2.0' <<<"$search_output"

# A non-matching search returns no results.
search_output="$(
    "$script_dir/vino.sh" --test-mode --state-dir "$state_dir" search missing
)"
[[ -z "$search_output" ]]

# Update is logged and does not modify mock package state.
cp -- "$state_dir/packages" "$tmp_dir/packages.before-update"
"$script_dir/vino.sh" --test-mode --state-dir "$state_dir" update
cmp -s "$tmp_dir/packages.before-update" "$state_dir/packages"

grep -qx 'xbps-install -Syu' "$state_dir/commands.log"
grep -q '^xbps-install ' "$state_dir/commands.log"
grep -q '^xbps-remove ' "$state_dir/commands.log"
grep -q '^xbps-query -Rs demo$' "$state_dir/commands.log"
grep -q '^xbps-query -Rs missing$' "$state_dir/commands.log"

echo "wrapper mock tests passed"
