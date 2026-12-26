#!/bin/sh
#
# check_cxx_standard.sh: check that helios-base is compiled with -std=c++20
# (C++20 without the GNU extensions).
#
# Usage: test/check_cxx_standard.sh <BuildDir>
#
# <BuildDir> is a CMake build directory (with CMakeCache.txt) or the top
# directory of an Autotools build (with Makefile made by configure). The last
# -std= option in the compiler flags must be -std=c++20:
#   CMake:     CXX_FLAGS in each flags.make of helios-base. The projects that
#              may be built in the build directory with their own CMakeCache.txt
#              are not checked, because they choose their own standard.
#   Autotools: CXX and CXXFLAGS in the top Makefile.
#
# The CI runs this script after configuring helios-base.
# This script is taken from librcsc (test/check_cxx_standard.sh).
# See docs/plan/2026-12-21-00_cxx20-cmake.md S1 and S3.
#
# Exit status: 0 if OK, 1 if not, 2 for a usage error.

set -u

expected=-std=c++20

usage()
{
    echo "Usage: $0 <BuildDir>" >&2
}

# print the last -std= option in the arguments (nothing if there is none)
last_std()
{
    last=
    for flag in "$@"; do
        case "$flag" in
            -std=*) last=$flag ;;
        esac
    done
    echo "$last"
}

if [ $# -ne 1 ]; then
    usage
    exit 2
fi

if [ ! -d "$1" ]; then
    echo "$1: not a directory" >&2
    exit 2
fi
build_dir=$(cd "$1" && pwd) || exit 2

status=0

if [ -f "$build_dir/CMakeCache.txt" ]; then
    checked=0
    for flags_file in $(find "$build_dir" -name flags.make | sort); do
        # skip the projects that have their own CMakeCache.txt
        root=$(dirname "$flags_file")
        while [ "$root" != "$build_dir" ] && [ ! -f "$root/CMakeCache.txt" ]; do
            root=$(dirname "$root")
        done
        if [ "$root" != "$build_dir" ]; then
            continue
        fi

        flags=$(sed -n 's/^CXX_FLAGS = //p' "$flags_file")
        if [ -z "$flags" ]; then
            continue
        fi
        checked=$((checked + 1))
        # word splitting of $flags is intended
        # shellcheck disable=SC2086
        std=$(last_std $flags)
        if [ "$std" != "$expected" ]; then
            echo "${flags_file#"$build_dir"/}: ${std:-no -std= option} (CXX_FLAGS = $flags)"
            status=1
        fi
    done
    if [ "$checked" -eq 0 ]; then
        echo "no flags.make with CXX_FLAGS in $build_dir (is it configured?)" >&2
        exit 1
    fi
    if [ "$status" -eq 0 ]; then
        echo "CMake: $expected is the last -std= option in $checked flags.make files"
    fi
elif [ -f "$build_dir/Makefile" ] && grep -q '^CXX = ' "$build_dir/Makefile"; then
    cxx=$(sed -n 's/^CXX = //p' "$build_dir/Makefile")
    cxxflags=$(sed -n 's/^CXXFLAGS = //p' "$build_dir/Makefile")
    # shellcheck disable=SC2086
    std=$(last_std $cxx $cxxflags)
    if [ "$std" = "$expected" ]; then
        echo "Autotools: $expected is the last -std= option (CXX = $cxx, CXXFLAGS = $cxxflags)"
    else
        echo "Autotools: ${std:-no -std= option} (CXX = $cxx, CXXFLAGS = $cxxflags)"
        status=1
    fi
else
    echo "$build_dir: neither a CMake build directory nor a configured Autotools build" >&2
    exit 2
fi

exit $status
