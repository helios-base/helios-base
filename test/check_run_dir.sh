#!/bin/sh
#
# check_run_dir.sh: check the run directory made by the CMake build
# (build/bin).
#
# Usage: test/check_run_dir.sh <RunDir> <SrcDir> <Name>...
#
# CTest runs this script with the names of the links given in
# src/CMakeLists.txt (HELIOS_BASE_RUN_LINKS). It checks that
# (docs/plan/2026-12-21-00_cxx20-cmake.md D4, S11, S13):
#   - each <RunDir>/<Name> is a symbolic link to <SrcDir>/<Name>, which exists,
#   - the executables sample_player, sample_coach, and sample_trainer exist,
#   - start.sh, keepaway.sh, and train.sh are executable files (not links),
#   - the directory of librcsc in them (LIBPATH) has librcsc.so, and
#   - every file or directory that start.sh and keepaway.sh use by default
#     ("${DIR}/...") exists. train.sh is not checked, because it refers to
#     files that do not exist (docs/todo.md).
# This script is taken from helios (test/check_run_dir.sh).
#
# Exit status: 0 = pass, 1 = fail, 99 = error (Automake convention).

set -u

if [ $# -lt 3 ]; then
    echo "Usage: $0 <RunDir> <SrcDir> <Name>..." >&2
    exit 99
fi

run_dir="$1"
src_dir="$2"
shift 2

if [ ! -d "$run_dir" ] || [ ! -d "$src_dir" ]; then
    echo "error: $run_dir or $src_dir is not a directory" >&2
    exit 99
fi
src_dir=$(cd -P "$src_dir" && pwd) || exit 99

result=0
fail()
{
    echo "FAIL: $*" >&2
    result=1
}

# the symbolic links to src/
for name in "$@"; do
    link="$run_dir/$name"
    if [ ! -L "$link" ]; then
        fail "$link is not a symbolic link"
        continue
    fi
    if [ ! -e "$link" ]; then
        fail "$link -> $(readlink "$link") does not exist"
        continue
    fi
    target=$(readlink -f "$link")
    expected=$(readlink -f "$src_dir/$name")
    if [ "$target" != "$expected" ]; then
        fail "$link -> $target, not $expected"
    fi
done

# the executables
for program in sample_player sample_coach sample_trainer; do
    if [ ! -f "$run_dir/$program" ] || [ ! -x "$run_dir/$program" ]; then
        fail "$run_dir/$program is not an executable file"
    fi
done

# the scripts generated from *.sh.in
for name in start.sh keepaway.sh train.sh; do
    script="$run_dir/$name"
    if [ -L "$script" ] || [ ! -f "$script" ] || [ ! -x "$script" ]; then
        fail "$script is not an executable file"
        continue
    fi

    # the directory of librcsc (LIBPATH=@LIBRCSC_LIBDIR@)
    libpath=$(sed -n 's/^LIBPATH=//p' "$script")
    if [ -z "$libpath" ]; then
        fail "LIBPATH in $script is empty"
    elif ! ls "$libpath"/librcsc.so* > /dev/null 2>&1; then
        fail "LIBPATH=$libpath in $script does not have librcsc.so"
    fi

    # the files and the directories that the script uses by default
    [ "$name" = train.sh ] && continue
    for path in $(grep -o '\${DIR}/[^" ]*' "$script" | sed 's|^\${DIR}/||; s|/*$||' | sort -u); do
        if [ ! -e "$run_dir/$path" ]; then
            fail "$run_dir/$path (used by $name) does not exist"
        fi
    done
done

if [ "$result" -eq 0 ]; then
    echo "PASS: $run_dir ($# links to $src_dir)"
fi
exit "$result"
