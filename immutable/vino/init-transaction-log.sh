#!/usr/bin/env bash
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
    echo "Run this script as root."
    exit 1
fi

# transaction_log=$1
transaction_dir="/var/log/vino"
install -d -o root -g root -m 0750 /var/log/vino
transaction_log="$transaction_dir/transactions.csv"

query_bin=${XBPS_QUERY:-xbps-query}

if [[ -e "$transaction_log" ]]; then
    echo "Error: transaction log already exists: $transaction_log" >&2
    exit 1
fi

# Capture state before creating the log, so a query failure leaves no partial log.
if ! packages="$("$query_bin" --list-pkgs)"; then
    echo "Error: failed to read installed package state with $query_bin" >&2
    exit 1
fi

csv_field() {
    local value=${1//\"/\"\"}
    printf '"%s"' "$value"
}

timestamp="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
transaction_id="baseline-${timestamp//[-:]/}-$$"

mkdir -p -- "$(dirname -- "$transaction_log")"
tmp_file="$(mktemp "${transaction_log}.tmp.XXXXXX")"
trap 'rm -f -- "$tmp_file"' EXIT

{
    printf 'timestamp,transaction_id,phase,action,status,package,detail\n'

    while read -r status package_id _; do
        [[ "$status" == "ii" && -n "$package_id" ]] || continue

        csv_field "$timestamp"; printf ','
        csv_field "$transaction_id"; printf ','
        csv_field baseline; printf ','
        csv_field initialize; printf ','
        csv_field success; printf ','
        csv_field "$package_id"; printf ','
        csv_field 'Initial package state'; printf '\n'
    done <<<"$packages"
} >"$tmp_file"

mv -- "$tmp_file" "$transaction_log"
trap - EXIT

echo "Initialized transaction log: $transaction_log"
