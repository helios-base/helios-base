#!/bin/sh
#
# check_package.sh: make a package directory by make-package.sh from the CMake
# build, and check its contents.
#
# Usage: test/check_package.sh <SourceDir> <BuildDir>
#
# The package is made in <BuildDir>/test-package, and removed when the test
# passes. It checks that (docs/plan/2026-12-21-00_cxx20-cmake.md D8, S18, S21):
#   - make-package.sh succeeds, and stops without a change when the package
#     directory exists,
#   - the package has no symbolic links,
#   - it has only the expected files in its top directory (sample_player,
#     sample_coach, lib, start.sh, player.conf, coach.conf, formations-dt),
#   - sample_player and sample_coach are stripped, and have no path of the
#     source tree (__FILE__ is the path from the directory of each target, S20),
#   - lib/ has only the librcsc that the executables need,
#   - player.conf and coach.conf are the same as in src/,
#   - formations-dt has the same files as src/formations-dt, except the backups,
#   - start.sh is src/start.sh.in with LIBPATH=${DIR}/lib, and
#   - after the package is moved, the executables in it use lib/ by
#     LD_LIBRARY_PATH (before their RUNPATH), start, and print the usage.
# This script is taken from helios (test/check_package.sh).
#
# Exit status: 0 = pass, 1 = fail, 99 = error (Automake convention).

set -u

if [ $# -ne 2 ]; then
    echo "Usage: $0 <SourceDir> <BuildDir>" >&2
    exit 99
fi

src_top=$(cd "$1" && pwd -P) || exit 99
# the source tree as given (CMake uses it in the compile commands)
case "$1" in
    /*) src_given="${1%/}" ;;
    *) src_given="$src_top" ;;
esac
build_dir=$(cd "$2" && pwd -P) || exit 99
test_dir=$(cd "$(dirname "$0")" && pwd -P) || exit 99
for command in readelf ldd cmp strings; do
    command -v "$command" > /dev/null || { echo "error: $command is not found" >&2; exit 99; }
done

pkg="$build_dir/test-package"
moved="$build_dir/test-package-moved"
rm -rf "$pkg" "$moved"

tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/helios-base-package.XXXXXX") || exit 99
trap 'rm -rf "$tmpdir"' EXIT
trap 'exit 99' HUP INT TERM

result=0
fail()
{
    echo "FAIL: $*" >&2
    result=1
}

# ---------------------------------------------------------------------------
# make the package

if ! BUILD_DIR="$build_dir" sh "$src_top/make-package.sh" "$pkg"; then
    echo "FAIL: make-package.sh failed" >&2
    exit 1
fi

# the second run stops, and the package is not changed
touch "$pkg/test-marker"
if BUILD_DIR="$build_dir" sh "$src_top/make-package.sh" "$pkg" > /dev/null 2>&1; then
    fail "make-package.sh did not stop when $pkg exists"
fi
[ -f "$pkg/test-marker" ] || fail "make-package.sh changed the existing $pkg"
rm -f "$pkg/test-marker"

# ---------------------------------------------------------------------------
# the files

links=$(find "$pkg" -type l)
[ -z "$links" ] || fail "symbolic links in the package: $links"

names=$(cd "$pkg" && LC_ALL=C ls -A | tr '\n' ' ')
expected="coach.conf formations-dt lib player.conf sample_coach sample_player start.sh "
[ "$names" = "$expected" ] || fail "the package has [$names], not [$expected]"

for name in sample_player sample_coach; do
    if [ ! -f "$pkg/$name" ] || [ ! -x "$pkg/$name" ]; then
        fail "$name is not an executable file"
    elif readelf -S "$pkg/$name" | grep -q -F '.symtab'; then
        fail "$name is not stripped"
    else
        n=$(strings "$pkg/$name" | grep -c -F -e "$src_top/" -e "$src_given/")
        [ "$n" -eq 0 ] || fail "$name has $n strings with the path of the source tree $src_top"
    fi
done

# lib/: only the librcsc that sample_player needs (NEEDED)
needed=$(readelf -d "$build_dir/bin/sample_player" | sed -n 's/.*\[\(librcsc\.so[^]]*\)\].*/\1/p')
libs=$(cd "$pkg/lib" 2> /dev/null && ls -A)
if [ -z "$needed" ]; then
    fail "sample_player does not need librcsc"
elif [ "$libs" != "$needed" ]; then
    fail "lib/ has [$libs], not [$needed]"
elif [ ! -f "$pkg/lib/$needed" ] || [ -L "$pkg/lib/$needed" ]; then
    fail "lib/$needed is not a file"
fi

for name in player.conf coach.conf; do
    cmp -s "$src_top/src/$name" "$pkg/$name" || fail "$name differs from src/$name"
done

# formations-dt: src/formations-dt without the files excluded by make-package.sh
(cd "$src_top/src" && find -L formations-dt -type f) \
    | grep -v -E '/\.formation-history/|\.conf[._-][^/]*$|~$' \
    | LC_ALL=C sort > "$tmpdir/expected.txt"
(cd "$pkg" && find formations-dt -type f) | LC_ALL=C sort > "$tmpdir/actual.txt"
if ! diff "$tmpdir/expected.txt" "$tmpdir/actual.txt" > "$tmpdir/diff.txt"; then
    fail "the files in formations-dt differ from src/formations-dt (< src/formations-dt, > the package):"
    head -n 20 "$tmpdir/diff.txt" >&2
else
    while IFS= read -r file; do
        cmp -s "$src_top/src/$file" "$pkg/$file" || fail "$file differs from src/$file"
    done < "$tmpdir/actual.txt"
fi
n_formations=$(wc -l < "$tmpdir/actual.txt")

# start.sh: src/start.sh.in with LIBPATH=${DIR}/lib
if [ ! -f "$pkg/start.sh" ] || [ ! -x "$pkg/start.sh" ]; then
    fail "start.sh is not an executable file"
else
    sh -n "$pkg/start.sh" || fail "start.sh has a syntax error"
    if ! sed 's|^LIBPATH=\${DIR}/lib$|LIBPATH=@LIBRCSC_LIBDIR@|' "$pkg/start.sh" \
            | cmp -s - "$src_top/src/start.sh.in"; then
        fail "start.sh is not src/start.sh.in with LIBPATH=\${DIR}/lib"
    fi
fi

# ---------------------------------------------------------------------------
# move the package, and run the executables in it

mv "$pkg" "$moved" || exit 99
for name in sample_player sample_coach; do
    lib=$(LD_LIBRARY_PATH="$moved/lib" ldd "$moved/$name" | awk '$1 ~ /^librcsc\.so/ { print $3 }')
    [ "$lib" = "$moved/lib/$needed" ] || fail "$name in the package uses ${lib:-no librcsc}, not lib/$needed"
done
LD_LIBRARY_PATH="$moved/lib" sh "$test_dir/smoke_help.sh" "$moved/sample_player" Player > /dev/null \
    || fail "sample_player in the package does not print the usage"
LD_LIBRARY_PATH="$moved/lib" sh "$test_dir/smoke_help.sh" "$moved/sample_coach" Coach > /dev/null \
    || fail "sample_coach in the package does not print the usage"

if [ "$result" -eq 0 ]; then
    rm -rf "$moved"
    echo "PASS: the package has the executables, lib/$needed, start.sh, the configuration files, and $n_formations formations"
else
    echo "The package is left in $moved" >&2
fi
exit "$result"
