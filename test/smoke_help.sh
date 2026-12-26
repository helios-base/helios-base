#!/bin/sh
#
# smoke_help.sh: start a program of helios-base with --help, and check that it
# prints the usage.
#
# Usage: test/smoke_help.sh <Program> <Kind>
#
# <Kind> is Player, Coach, or Trainer: the heading of the options of the
# agent ("<Kind> options:").
#
# The test passes when (docs/plan/2026-12-21-00_cxx20-cmake.md S13):
#   - the exit status is 0 or 1 (librcsc exits with 1 after printing the
#     usage; a larger status means an abnormal exit, e.g. 134 = SIGABRT,
#     139 = SIGSEGV), and
#   - the standard output has the two headings of the options printed by
#     librcsc: "System options:" and "<Kind> options:".
#
# The program is run in a temporary directory, so that no file is made in the
# current directory.
# This script is taken from helios (test/smoke_help.sh).
#
# Exit status: 0 = pass, 1 = fail, 99 = error (Automake convention).

set -u

if [ $# -ne 2 ]; then
    echo "Usage: $0 <Program> <Kind>" >&2
    exit 99
fi

program="$1"
kind="$2"

case "$program" in
    /*) ;;
    *) program="$(pwd)/$program" ;;
esac
if [ ! -x "$program" ]; then
    echo "error: $program is not an executable file" >&2
    exit 99
fi

tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/helios-base-smoke.XXXXXX") || exit 99
trap 'rm -rf "$tmpdir"' EXIT
trap 'exit 99' HUP INT TERM

(cd "$tmpdir" && "$program" --help > "$tmpdir/stdout" 2> "$tmpdir/stderr" < /dev/null)
status=$?

result=0
if [ "$status" -gt 1 ]; then
    echo "FAIL: $program exited with status $status" >&2
    result=1
fi
for heading in "System options:" "$kind options:"; do
    if ! grep -q -F -e "$heading" "$tmpdir/stdout"; then
        echo "FAIL: '$heading' was not printed" >&2
        result=1
    fi
done

if [ "$result" -ne 0 ]; then
    echo "----- stdout -----" >&2
    cat "$tmpdir/stdout" >&2
    echo "----- stderr -----" >&2
    cat "$tmpdir/stderr" >&2
else
    echo "PASS: $program --help (exit status $status)"
fi
exit "$result"
