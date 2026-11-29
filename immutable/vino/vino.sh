#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
test_mode=false
state_dir=""

transaction_log="/var/log/vino/transactions.csv"

csv_field() {
    local value=${1//\"/\"\"}
    printf '"%s"' "$value"
}

package_snapshot() {
    "$query_executable" --list-pkgs
}

log_transaction() {
    local timestamp=$1 transaction_id=$2 phase=$3 action=$4 status=$5
    local packages=$6 detail=$7
    local package_status package_id _rest

    mkdir -p -- "$(dirname -- "$transaction_log")"

    if [[ ! -e "$transaction_log" ]]; then
        printf 'timestamp,transaction_id,phase,action,status,package,detail\n' \
            >"$transaction_log"
    fi

    while read -r package_status package_id _rest; do
        [[ "$package_status" == "ii" && -n "$package_id" ]] || continue

        {
            csv_field "$timestamp"; printf ','
            csv_field "$transaction_id"; printf ','
            csv_field "$phase"; printf ','
            csv_field "$action"; printf ','
            csv_field "$status"; printf ','
            csv_field "$package_id"; printf ','
            csv_field "$detail"; printf '\n'
        } >>"$transaction_log"
    done <<<"$packages"
}

usage() {
    echo "Usage: $0 [--test-mode --state-dir DIR] install|remove|search PACKAGE... | update" >&2
}

while (($#)); do
    case "$1" in
        --test-mode)
            test_mode=true
            shift
            ;;
        --state-dir)
            if (($# < 2)); then
                echo "Error: --state-dir requires a directory" >&2
                usage
                exit 2
            fi
            state_dir=$2
            shift 2
            ;;
        --)
            shift
            break
            ;;
        *)
            break
            ;;
    esac
done

if (($# < 1)); then
    usage
    exit 2
fi

operation=$1
shift
requested_args=("$@")

case "$operation" in
    install)
        command_name=xbps-install
        (($# > 0)) || {
            echo "Error: install requires at least one package" >&2
            usage
            exit 2
        }
        ;;
    remove)
        command_name=xbps-remove
        (($# > 0)) || {
            echo "Error: remove requires at least one package" >&2
            usage
            exit 2
        }
        ;;
    update)
        command_name=xbps-install
        set -- -Syu "$@"
        ;;
    search)
        command_name=xbps-query
        (($# > 0)) || {
            echo "Error: search requires at least one search term" >&2
            usage
            exit 2
        }
        set -- -Rs "$@"
        ;;
    *)
        echo "Error: unsupported operation: $operation" >&2
        usage
        exit 2
        ;;
esac

if [[ "$test_mode" == true ]]; then
    mock_dir="$script_dir/tests/mocks"
    executable="$mock_dir/$command_name"
    query_executable="$mock_dir/xbps-query"

    # Keep your existing state_dir and mock checks, and also check:
    if [[ ! -x "$query_executable" ]]; then
        echo "Error: required mock is missing or not executable: $query_executable" >&2
        exit 2
    fi
    # Keep the rest of your test-mode setup.
else
    executable="$(command -v "$command_name" || true)"
    query_executable="$(command -v xbps-query || true)"

    if [[ -z "$executable" ]]; then
        echo "Error: $command_name not found in PATH" >&2
        exit 127
    fi
    if [[ -z "$query_executable" ]]; then
        echo "Error: xbps-query not found in PATH" >&2
        exit 127
    fi
fi

if [[ "$operation" == "search" ]]; then
    exec "$executable" "$@"
fi

transaction_id="$(date -u '+%Y%m%dT%H%M%SZ')-$$"
timestamp="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
detail="${requested_args[*]}"

before_packages="$(package_snapshot)"
log_transaction "$timestamp" "$transaction_id" begin "$operation" pending \
    "$before_packages" "$detail"

if "$executable" "$@"; then
    result=0
    status=success
else
    result=$?
    status=failure
fi

after_packages="$(package_snapshot)"
timestamp="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
log_transaction "$timestamp" "$transaction_id" end "$operation" "$status" \
    "$after_packages" "$detail"

exit "$result"
