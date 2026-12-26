#!/bin/sh
#
# check_source_lists.sh: check that the CMake build and the Autotools build
# compile the same source files.
#
# Usage: test/check_source_lists.sh [<SourceDir>]
#
# <SourceDir> is the top of the source tree (default: the parent directory of
# this script).
#
# For each directory in src/ that has CMakeLists.txt or Makefile.am, the source
# files (*.cpp) listed in add_executable() and add_library() of CMakeLists.txt
# are compared with those listed in the *_SOURCES variables of Makefile.am.
# The lists are compared for each directory, not for each program.
# When you add or remove a source file, change both files.
#
# The source files listed in neither of them are not reported
# (docs/plan/2026-12-21-00_cxx20-cmake.md S14, docs/todo.md).
# This script is taken from helios (test/check_source_lists.sh).
#
# Exit status: 0 = pass, 1 = fail, 99 = error (Automake convention).

set -u

if [ $# -gt 1 ]; then
    echo "Usage: $0 [<SourceDir>]" >&2
    exit 99
fi
top_dir="${1:-$(dirname "$0")/..}"
if [ ! -f "$top_dir/CMakeLists.txt" ] || [ ! -f "$top_dir/configure.ac" ]; then
    echo "error: $top_dir is not the top of the source tree of helios-base" >&2
    exit 99
fi
cd "$top_dir" || exit 99

tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/helios-base-sources.XXXXXX") || exit 99
trap 'rm -rf "$tmpdir"' EXIT
trap 'exit 99' HUP INT TERM

# the sources in add_executable() and add_library() of CMakeLists.txt
cmake_sources()
{
    sed 's/#.*$//' "$1" | awk '
        /(add_executable|add_library)[[:space:]]*\(/ { in_block = 1 }
        in_block {
            line = $0
            sub(/^.*(add_executable|add_library)[[:space:]]*\(/, "", line)
            end_block = (line ~ /\)/)
            sub(/\).*$/, "", line)
            n = split(line, words)
            for (i = 1; i <= n; i++) {
                if (words[i] ~ /\.cpp$/) {
                    print words[i]
                }
            }
            if (end_block) {
                in_block = 0
            }
        }' | sort -u
}

# the sources in the *_SOURCES variables of Makefile.am
automake_sources()
{
    sed 's/#.*$//' "$1" | awk '
        /^[[:space:]]*[A-Za-z0-9_]+_SOURCES[[:space:]]*\+?=/ { in_block = 1; sub(/^[^=]*=/, "") }
        in_block {
            line = $0
            continued = (line ~ /\\[[:space:]]*$/)
            gsub(/\\/, " ", line)
            n = split(line, words)
            for (i = 1; i <= n; i++) {
                if (words[i] ~ /\.cpp$/) {
                    print words[i]
                }
            }
            if (!continued) {
                in_block = 0
            }
        }' | sort -u
}

result=0
checked=0
for dir in $(find src -name CMakeLists.txt -o -name Makefile.am | sed 's|/[^/]*$||' | sort -u); do
    : > "$tmpdir/cmake"
    : > "$tmpdir/automake"
    [ -f "$dir/CMakeLists.txt" ] && cmake_sources "$dir/CMakeLists.txt" > "$tmpdir/cmake"
    [ -f "$dir/Makefile.am" ] && automake_sources "$dir/Makefile.am" > "$tmpdir/automake"
    if [ ! -s "$tmpdir/cmake" ] && [ ! -s "$tmpdir/automake" ]; then
        continue
    fi
    checked=$((checked + 1))
    if ! cmp -s "$tmpdir/cmake" "$tmpdir/automake"; then
        echo "FAIL: $dir: the source lists differ" >&2
        comm -23 "$tmpdir/cmake" "$tmpdir/automake" | sed 's/^/  only in CMakeLists.txt: /' >&2
        comm -13 "$tmpdir/cmake" "$tmpdir/automake" | sed 's/^/  only in Makefile.am: /' >&2
        result=1
    fi
done

if [ "$checked" -eq 0 ]; then
    echo "error: no source file is listed in CMakeLists.txt and Makefile.am in src/" >&2
    exit 99
fi

if [ "$result" -eq 0 ]; then
    echo "PASS: the CMake and Autotools builds have the same source files in $checked directories"
fi
exit "$result"
