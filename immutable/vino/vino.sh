#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
test_mode=false
state_dir=""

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

    if [[ -z "$state_dir" ]]; then
        echo "Error: --test-mode requires --state-dir DIR" >&2
        exit 2
    fi

    if [[ ! -x "$executable" ]]; then
        echo "Error: required mock is missing or not executable: $executable" >&2
        exit 2
    fi

    mkdir -p -- "$state_dir"
    export MOCK_STATE_FILE="$state_dir/packages"
    export MOCK_LOG_FILE="$state_dir/commands.log"
else
    executable="$(command -v "$command_name" || true)"
    if [[ -z "$executable" ]]; then
        echo "Error: $command_name not found in PATH" >&2
        exit 127
    fi
fi

exec "$executable" "$@"
