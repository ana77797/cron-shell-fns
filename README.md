# cron-shell-fns

Small shell helpers I kept retyping in cron jobs: make a directory only when it is missing, change into a directory only when it exists, and check whether a file has grown past a size limit before the next job runs. Written in bash, no install step, no network calls.

## What is inside

- `lib/functions.sh` holds the helpers. It is meant to be sourced, not executed.
- `bin/cron-prepare` is a tiny runnable wrapper that uses the helpers for one job.
- `bashrc.d/functions.snippet` is the part I paste into `.bashrc` for interactive use.
- `config/jobs.json` lists the sample jobs and their size limits.

## Behaviour notes

- `ensure_dir` is idempotent and uses `mkdir -p`, so a second run does nothing.
- `jump_dir` returns non-zero instead of leaving you in the wrong place.
- `file_size_bytes` works on regular files only; directories return 1.
- `size_over` compares against a limit and returns 0 when the file is too big.
- The wrapper exits 3 when the log is over its limit and 0 when it is fine.

## Usage

```sh
. lib/functions.sh
ensure_dir /var/tmp/reports
jump_dir /var/tmp/reports
if size_over app.log 1048576; then
  printf 'log needs rotation\n'
fi
```

A full job step looks like this:

```sh
./bin/cron-prepare /var/tmp/reports app.log 1048576
```

## Tests

```sh
bash tests/run.sh
```

The test script uses plain bash and a temporary directory, so it is safe to run on a laptop or in CI.

## Caveats

Sizes are read with `wc -c`, so sparse files report their apparent size. Nothing here downloads anything or edits your crontab; it only gives the job a few safe building blocks.
