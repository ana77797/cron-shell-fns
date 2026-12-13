#!/usr/bin/env bash
# Plain bash assertions, no test framework needed.
set -u

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_dir=$(dirname -- "$script_dir")

. "${repo_dir}/lib/functions.sh"

failures=0
checks=0

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/cronfns.XXXXXX") || exit 1
trap 'rm -rf "$tmp_root"' EXIT INT TERM

check() {
    checks=$((checks + 1))
    if [ "$1" -ne 0 ]; then
        failures=$((failures + 1))
        printf 'not ok %s\n' "$2" >&2
    else
        printf 'ok %s\n' "$2"
    fi
}

test_ensure_dir_creates() {
    target="${tmp_root}/a/b/c"
    ensure_dir "$target"
    [ -d "$target" ]
}

test_ensure_dir_is_idempotent() {
    target="${tmp_root}/idem"
    ensure_dir "$target"
    ensure_dir "$target"
    [ -d "$target" ]
}

test_ensure_dir_rejects_empty() {
    ensure_dir ""
    [ "$?" -eq 2 ]
}

test_jump_dir_missing() {
    jump_dir "${tmp_root}/nope"
    [ "$?" -eq 1 ]
}

test_jump_dir_works() {
    target="${tmp_root}/jump"
    ensure_dir "$target"
    start=$(pwd)
    jump_dir "$target" || return 1
    here=$(pwd)
    cd -- "$start" || return 1
    [ "$here" = "$target" ]
}

test_file_size_bytes() {
    target="${tmp_root}/sized.txt"
    printf '12345' > "$target"
    [ "$(file_size_bytes "$target")" -eq 5 ]
}

test_file_size_bytes_directory() {
    file_size_bytes "$tmp_root"
    [ "$?" -eq 1 ]
}

test_size_over_true() {
    target="${tmp_root}/big.txt"
    printf '0123456789' > "$target"
    size_over "$target" 4
}

test_size_over_false() {
    target="${tmp_root}/small.txt"
    printf '0123456789' > "$target"
    size_over "$target" 40
    [ "$?" -eq 1 ]
}

test_size_over_rejects_word() {
    target="${tmp_root}/small.txt"
    printf 'x' > "$target"
    size_over "$target" many
    [ "$?" -eq 2 ]
}

test_prepare_workdir() {
    target="${tmp_root}/prepared"
    start=$(pwd)
    prepare_workdir "$target" || return 1
    here=$(pwd)
    cd -- "$start" || return 1
    [ "$here" = "$target" ]
}

test_retry_once_recovers() {
    counter="${tmp_root}/counter"
    printf '0' > "$counter"
    bump() {
        value=$(cat "$counter")
        value=$((value + 1))
        printf '%s' "$value" > "$counter"
        [ "$value" -ge 2 ]
    }
    retry_once bump
}

test_cli_reports_over_limit() {
    target="${tmp_root}/cli"
    ensure_dir "$target"
    printf '0123456789' > "${target}/app.log"
    "${repo_dir}/bin/cron-prepare" "$target" "${target}/app.log" 4 >/dev/null 2>&1
    [ "$?" -eq 3 ]
}

test_cli_reports_within_limit() {
    target="${tmp_root}/cli2"
    ensure_dir "$target"
    printf 'abc' > "${target}/app.log"
    "${repo_dir}/bin/cron-prepare" "$target" "${target}/app.log" 400 >/dev/null 2>&1
    [ "$?" -eq 0 ]
}

for name in $(declare -F | awk '{print $3}' | grep '^test_'); do
    if "$name"; then
        check 0 "$name"
    else
        check 1 "$name"
    fi
done

printf '\n%d checks, %d failures\n' "$checks" "$failures"
[ "$failures" -eq 0 ]
