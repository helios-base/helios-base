#!/bin/sh
#
# cmake-helper.sh -- shortcuts for the frequently used CMake commands of helios-base
#
# Run "./cmake-helper.sh help" for the usage.
# The commands are printed before they are run, so that you can learn the
# actual cmake commands.
# (docs/plan/2026-12-21-00_cxx20-cmake.md D2, S12)

set -e

usage()
{
    cat <<'EOF'
Usage: ./cmake-helper.sh COMMAND [OPTIONS]

Commands:
  configure                     (re)configure the build directory
  build                         configure (if needed) and build
  test                          build and run the tests
  run [-- ARGS...]              build and run the team by start.sh ARGS in the
                                run directory (build/bin)
  package DIR                   build and make a package directory DIR, with
                                no symbolic links (make-package.sh)
  clean                         remove the build directory
  help                          show this help

Environment variables:
  BUILD_DIR   the build directory (default: build)
  CMAKE_ARGS  additional options for configure, e.g.
              CMAKE_ARGS="-DCMAKE_BUILD_TYPE=Debug" ./cmake-helper.sh build
              CMAKE_ARGS="-DLIBRCSC_INSTALL_DIR=$HOME/rcss" ./cmake-helper.sh build
              (configure is run again when CMAKE_ARGS is set)
  JOBS        the number of parallel build jobs (default: the number of CPUs)

The main commands that are run:
  configure   cmake -S . -B build
  build       cmake --build build --parallel JOBS
  test        cd build && ctest --output-on-failure
  run         cd build/bin && ./start.sh ARGS...
  package     BUILD_DIR=build ./make-package.sh DIR
  clean       rm -rf build

The run directory build/bin has the executables, start.sh, and the symbolic
links to the formations and the configuration files in src/.
See docs/build.md for the details.
EOF
}

die()
{
    echo "cmake-helper.sh: $*" >&2
    exit 1
}

# print a command and run it
run_cmd()
{
    printf '+'
    for arg in "$@"; do
        case "$arg" in
            *[[:space:]]*|'') printf " '%s'" "$arg" ;;
            *) printf ' %s' "$arg" ;;
        esac
    done
    printf '\n'
    "$@"
}

# the current directory of the caller, for a relative DIR of "package"
caller_dir=$(pwd)

# move to the project root (the directory of this script)
cd "$(dirname "$0")"

command="${1:-help}"
[ $# -gt 0 ] && shift

case "$command" in
    help|-h|--help)
        usage
        exit 0
        ;;
    configure|build|test|run|package|clean)
        ;;
    *)
        usage >&2
        die "unknown command: $command"
        ;;
esac

build_dir="${BUILD_DIR:-build}"

if [ -z "${JOBS:-}" ]; then
    JOBS=$(nproc 2>/dev/null || getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)
fi

# The build directory has CMakeCache.txt even if configure has failed. It is
# configured only when it also has the build files.
is_configured()
{
    [ -f "$build_dir/CMakeCache.txt" ] || return 1
    [ -f "$build_dir/Makefile" ] || [ -f "$build_dir/build.ninja" ]
}

# configure if the build directory is not configured, or if forced or CMAKE_ARGS is set
configure()
{
    if [ "${1:-}" = force ] || [ -n "${CMAKE_ARGS:-}" ] || ! is_configured; then
        # CMAKE_ARGS is split into words intentionally.
        # shellcheck disable=SC2086
        run_cmd cmake -S . -B "$build_dir" ${CMAKE_ARGS:-}
    fi
}

build()
{
    configure
    run_cmd cmake --build "$build_dir" --parallel "$JOBS"
}

case "$command" in
    configure)
        configure force
        ;;
    build)
        build
        ;;
    test)
        build
        echo "+ cd $build_dir && ctest --output-on-failure"
        (cd "$build_dir" && ctest --output-on-failure)
        ;;
    run)
        [ "${1:-}" = "--" ] && shift
        build
        # start-*.sh in the run directory also run ./start.sh there.
        echo "+ cd $build_dir/bin && ./start.sh $*"
        cd "$build_dir/bin"
        exec ./start.sh "$@"
        ;;
    package)
        [ $# -eq 1 ] || die "package needs a directory: ./cmake-helper.sh package DIR"
        package_dir="$1"
        case "$package_dir" in
            /*) ;;
            *) package_dir="$caller_dir/$package_dir" ;;
        esac
        # check before building that make-package.sh does not stop
        if [ -e "$package_dir" ] || [ -L "$package_dir" ]; then
            die "$package_dir already exists. Remove or rename it first."
        fi
        build
        run_cmd env BUILD_DIR="$build_dir" ./make-package.sh "$package_dir"
        ;;
    clean)
        if [ ! -e "$build_dir" ]; then
            echo "$build_dir does not exist."
        elif [ ! -f "$build_dir/CMakeCache.txt" ]; then
            die "$build_dir is not a CMake build directory (no CMakeCache.txt). It is not removed."
        else
            run_cmd rm -rf -- "$build_dir"
        fi
        ;;
esac
