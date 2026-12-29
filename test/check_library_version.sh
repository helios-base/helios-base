#!/bin/sh
#
# check_library_version.sh: start a program of helios-base with librcsc that
# looks like another version, and check that the program detects it.
#
# Usage: test/check_library_version.sh <Program> <Fake library>
#
# <Fake library> is the library built from test/fake_librcsc_version.cpp. It
# is loaded by LD_PRELOAD, and its rcsc::version() returns "19700101.01"
# instead of the version of librcsc. The path must not have spaces or colons,
# which separate the libraries in LD_PRELOAD.
#
# The test passes when:
#   - the exit status is 1 (EXIT_FAILURE),
#   - the standard error has the message of the check with the fake version,
#     and
#   - the standard output does not have the usage ("System options:"), i.e.
#     the program stopped before the agent was initialized.
#
# The program is run in a temporary directory, so that no file is made in the
# current directory.
#
# Exit status: 0 = pass, 1 = fail, 99 = error (Automake convention).

set -u

if [ $# -ne 2 ]; then
    echo "Usage: $0 <Program> <Fake library>" >&2
    exit 99
fi

program="$1"
fake_library="$2"

case "$program" in
    /*) ;;
    *) program="$(pwd)/$program" ;;
esac
case "$fake_library" in
    /*) ;;
    *) fake_library="$(pwd)/$fake_library" ;;
esac
if [ ! -x "$program" ]; then
    echo "error: $program is not an executable file" >&2
    exit 99
fi
if [ ! -f "$fake_library" ]; then
    echo "error: $fake_library is not found" >&2
    exit 99
fi

tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/helios-base-version.XXXXXX") || exit 99
trap 'rm -rf "$tmpdir"' EXIT
trap 'exit 99' HUP INT TERM

(cd "$tmpdir" && LD_PRELOAD="$fake_library" "$program" --help > "$tmpdir/stdout" 2> "$tmpdir/stderr" < /dev/null)
status=$?

result=0
if [ "$status" -ne 1 ]; then
    echo "FAIL: $program exited with status $status, not 1" >&2
    result=1
fi
if ! grep -q -F -e "librcsc 19700101.01 is loaded, but this program is compiled with librcsc " "$tmpdir/stderr"; then
    echo "FAIL: the different version of librcsc was not reported" >&2
    result=1
fi
if grep -q -F -e "System options:" "$tmpdir/stdout"; then
    echo "FAIL: the program did not stop before the agent was initialized" >&2
    result=1
fi

if [ "$result" -ne 0 ]; then
    echo "----- stdout -----" >&2
    cat "$tmpdir/stdout" >&2
    echo "----- stderr -----" >&2
    cat "$tmpdir/stderr" >&2
else
    echo "PASS: $program detected librcsc of another version (exit status $status)"
fi
exit "$result"
