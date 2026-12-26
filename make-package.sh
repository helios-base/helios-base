#!/bin/sh
#
# make-package.sh -- make a package directory of the team, with no symbolic
# links, that can be moved to another place or another computer
#
# Usage: ./make-package.sh [--autotools] PACKAGE_DIR
#
# PACKAGE_DIR must not exist. It is made with (docs/plan/2026-12-21-00_cxx20-cmake.md
# D5, D8, S18):
#   sample_player, sample_coach  the executables (stripped) of the CMake build
#                                ($BUILD_DIR/bin), or of the Autotools build
#                                in the source tree (src/player, src/coach)
#                                with --autotools
#   lib/librcsc.so.N             the shared library of librcsc that the
#                                executables use with start.sh of the build
#                                (stripped, named by its SONAME)
#   start.sh                     made from src/start.sh.in. It uses lib/.
#   player.conf, coach.conf
#   formations-dt                src/formations-dt, without the files below
#
# The files not copied from src/formations-dt:
#   *.conf.*, *.conf_*, *.conf-*, *~   backups of formations
#   .formation-history/                histories of the formation editor
# The files copied but not tracked by git are listed, so that you can check
# them. sample_trainer, the scripts and the formations for the keepaway and the
# training, and start-*.sh are not copied.
#
# Options:
#   --autotools   use the executables of the Autotools build in the source tree
#   --help        show this help
#
# Environment variables:
#   BUILD_DIR     the CMake build directory, relative to the directory of this
#                 script (default: build), as in cmake-helper.sh
#
# eval/archive.sh and tournament/archive.sh make their archives from this
# package. See docs/build.md for the details.
# This script is taken from helios (make-package.sh).
#
# Exit status: 0 = success, 1 = error

set -u

usage()
{
    sed -n '3,/^# Exit status/p' "$0" | sed 's/^# \{0,1\}//'
}

die()
{
    echo "make-package.sh: $*" >&2
    exit 1
}

top_dir=$(cd "$(dirname "$0")" && pwd -P) || exit 1

from=cmake
package_dir=""
while [ $# -gt 0 ]; do
    case "$1" in
        --autotools) from=autotools ;;
        --help|-h) usage; exit 0 ;;
        -*) die "unknown option: $1" ;;
        *)
            [ -z "$package_dir" ] || die "too many arguments: $1"
            package_dir="$1"
            ;;
    esac
    shift
done
if [ -z "$package_dir" ]; then
    usage >&2
    exit 1
fi

if [ "$from" = cmake ]; then
    build_dir="${BUILD_DIR:-build}"
    case "$build_dir" in
        /*) ;;
        *) build_dir="$top_dir/$build_dir" ;;
    esac
    from_name="the CMake build ($build_dir/bin)"
    player="$build_dir/bin/sample_player"
    coach="$build_dir/bin/sample_coach"
    build_start_sh="$build_dir/bin/start.sh"
    build_hint="./cmake-helper.sh build"
else
    from_name="the Autotools build in the source tree"
    player="$top_dir/src/player/sample_player"
    coach="$top_dir/src/coach/sample_coach"
    build_start_sh="$top_dir/src/start.sh"
    build_hint="./bootstrap && ./configure && make"
fi

for file in "$player" "$coach" "$build_start_sh"; do
    [ -f "$file" ] && [ -x "$file" ] || die "$file is not found. Build helios-base first ($build_hint)."
done
for command in strip ldd tar; do
    command -v "$command" > /dev/null || die "$command is not found"
done

case "$package_dir" in
    /*) ;;
    *) package_dir="$(pwd)/$package_dir" ;;
esac
if [ -e "$package_dir" ] || [ -L "$package_dir" ]; then
    die "$package_dir already exists. Remove or rename it first."
fi

work_dir=$(mktemp -d "${TMPDIR:-/tmp}/make-package.XXXXXX") || exit 1
made_package=false
cleanup()
{
    rm -rf "$work_dir"
    # remove the half-made package on an error
    if [ "$made_package" = true ] && [ "${success:-false}" != true ]; then
        rm -rf "$package_dir"
    fi
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM

# ---------------------------------------------------------------------------
# librcsc: the one that the executables use with start.sh of the build
# (start.sh puts its LIBPATH before LD_LIBRARY_PATH)

libpath=$(sed -n 's/^LIBPATH=//p' "$build_start_sh" | head -n 1)

# print "SONAME PATH" of librcsc that the executable $1 uses
librcsc_of()
{
    LD_LIBRARY_PATH="$libpath${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" ldd "$1" \
        | awk '$1 ~ /^librcsc\.so/ { print $1, $3; exit }'
}

player_lib=$(librcsc_of "$player")
coach_lib=$(librcsc_of "$coach")
soname=${player_lib%% *}
lib_file=${player_lib#* }
[ -n "$player_lib" ] || die "$player does not use librcsc (ldd)"
[ -f "$lib_file" ] || die "librcsc ($soname) of $player is not found. LIBPATH in $build_start_sh: $libpath"
lib_file=$(readlink -f "$lib_file")
[ "$lib_file" = "$(readlink -f "${coach_lib#* }")" ] \
    || die "sample_player and sample_coach use different librcsc: $lib_file and ${coach_lib#* }"

# ---------------------------------------------------------------------------
# formations-dt: the files to copy

formation_list="$work_dir/formations.txt"
all_list="$work_dir/all.txt"
(cd "$top_dir/src" && find -L formations-dt -type f) | LC_ALL=C sort > "$all_list" || exit 1
grep -v -E '/\.formation-history/|\.conf[._-][^/]*$|~$' "$all_list" > "$formation_list"
n_all=$(wc -l < "$all_list")
n_formations=$(wc -l < "$formation_list")
[ "$n_formations" -gt 0 ] || die "no formation in $top_dir/src/formations-dt"

# the files not tracked by git (only in a git work tree of this source tree)
untracked_list="$work_dir/untracked.txt"
: > "$untracked_list"
if [ "$(git -C "$top_dir" rev-parse --show-toplevel 2> /dev/null)" = "$top_dir" ]; then
    git -C "$top_dir" ls-files -z -- src/formations-dt | tr '\0' '\n' | sed 's#^src/##' \
        | LC_ALL=C sort > "$work_dir/tracked.txt"
    LC_ALL=C comm -23 "$formation_list" "$work_dir/tracked.txt" > "$untracked_list"
fi

# ---------------------------------------------------------------------------
# make the package

echo "make-package.sh: make $package_dir from $from_name"

mkdir -p "$(dirname "$package_dir")" || exit 1
mkdir "$package_dir" || exit 1
made_package=true

cp -p "$player" "$coach" "$package_dir/" || exit 1
strip "$package_dir/sample_player" "$package_dir/sample_coach" || exit 1

mkdir "$package_dir/lib" || exit 1
cp -p "$lib_file" "$package_dir/lib/$soname" || exit 1
strip "$package_dir/lib/$soname" || exit 1

cp -p "$top_dir/src/player.conf" "$top_dir/src/coach.conf" "$package_dir/" || exit 1

(cd "$top_dir/src" && tar -cf - -h --no-recursion -T "$formation_list") \
    | (cd "$package_dir" && tar -xpf -) || exit 1
n_copied=$(cd "$package_dir" && find formations-dt -type f | wc -l)
[ "$n_copied" -eq "$n_formations" ] || die "$n_copied files of formations-dt are copied (expected $n_formations)"

sed -e 's|^LIBPATH=@LIBRCSC_LIBDIR@$|LIBPATH=${DIR}/lib|' "$top_dir/src/start.sh.in" \
    > "$package_dir/start.sh" || exit 1
grep -q -F 'LIBPATH=${DIR}/lib' "$package_dir/start.sh" \
    || die "LIBPATH=@LIBRCSC_LIBDIR@ is not found in src/start.sh.in"
if grep -q -E '@[A-Za-z_]+@' "$package_dir/start.sh"; then
    die "start.sh has a placeholder that is not replaced: $(grep -E '@[A-Za-z_]+@' "$package_dir/start.sh" | head -n 1)"
fi
chmod 755 "$package_dir/start.sh" || exit 1

success=true

echo "  sample_player, sample_coach  <- $(dirname "$player"), $(dirname "$coach")"
echo "  lib/$soname  <- $lib_file"
echo "  start.sh  <- src/start.sh.in (LIBPATH=\${DIR}/lib)"
echo "  player.conf, coach.conf  <- src/"
echo "  formations-dt: $n_formations files  <- src/formations-dt ($((n_all - n_formations)) files are not copied)"
if [ -s "$untracked_list" ]; then
    echo "note: $(wc -l < "$untracked_list") files in formations-dt are not tracked by git. Check that they should be in the package:"
    sed 's/^/  /' "$untracked_list"
fi
