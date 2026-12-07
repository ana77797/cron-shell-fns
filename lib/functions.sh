# shellcheck shell=bash
# Small helpers for cron jobs. Source this file, do not run it.

# Print a timestamped line to stderr so cron mail stays readable.
log_line() {
    printf '%s %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" "$*" >&2
}

# Create a directory tree only when the path is missing. Idempotent.
ensure_dir() {
    if [ "$#" -ne 1 ]; then
        log_line "ensure_dir needs exactly one path"
        return 2
    fi
    if [ -z "$1" ]; then
        log_line "ensure_dir got an empty path"
        return 2
    fi
    if [ -d "$1" ]; then
        return 0
    fi
    mkdir -p -- "$1" || {
        log_line "could not create $1"
        return 1
    }
    return 0
}

# Change into a directory, but never leave the caller in a bad state.
jump_dir() {
    if [ "$#" -ne 1 ]; then
        log_line "jump_dir needs exactly one path"
        return 2
    fi
    if [ ! -d "$1" ]; then
        log_line "not a directory: $1"
        return 1
    fi
    cd -- "$1" || {
        log_line "cd failed for $1"
        return 1
    }
    return 0
}

# Print the byte size of a regular file. Directories and devices return 1.
file_size_bytes() {
    if [ "$#" -ne 1 ]; then
        return 2
    fi
    if [ ! -f "$1" ]; then
        return 1
    fi
    wc -c < "$1" | tr -d ' '
}

# Return 0 when the file is larger than the given byte limit.
size_over() {
    if [ "$#" -ne 2 ]; then
        log_line "size_over needs a file and a limit"
        return 2
    fi
    case "$2" in
        ''|*[!0-9]*)
            log_line "limit must be a whole number: $2"
            return 2
            ;;
    esac
    if [ ! -f "$1" ]; then
        log_line "no such file: $1"
        return 1
    fi
    _size=$(file_size_bytes "$1") || return 1
    if [ "$_size" -gt "$2" ]; then
        return 0
    fi
    return 1
}

# Ensure a directory exists and then move into it, in one call.
prepare_workdir() {
    if [ "$#" -ne 1 ]; then
        return 2
    fi
    ensure_dir "$1" || return 1
    jump_dir "$1" || return 1
    return 0
}

# Run a command a fixed number of times before giving up.
retry_once() {
    if [ "$#" -lt 1 ]; then
        return 2
    fi
    "$@" && return 0
    log_line "first attempt failed, retrying: $*"
    "$@"
}
