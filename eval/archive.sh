#!/bin/sh
#
# archive.sh -- make an archive of the team for the evaluation
#
# Usage: eval/archive.sh [--autotools]
#
# It makes eval/helios-base-DATETIME.tar.gz. The name and the team name are
# given in eval/config.
#
# The executables, librcsc, the formations, and the configuration files are
# copied by ../make-package.sh, and the scripts to start the team in template/
# (start, start.sh, kill) are added. The CMake build (build/bin; the build
# directory is changed by the environment variable BUILD_DIR) is used by
# default, and the Autotools build in the source tree with --autotools.
# See docs/build.md, and docs/plan/2026-12-21-00_cxx20-cmake.md D5 and S19.

cd "$(dirname "$0")" || exit 1

. "./config"

usage()
{
    echo "Usage: eval/archive.sh [--autotools]"
}

package_opts=""
while [ $# -gt 0 ]; do
    case "$1" in
        --autotools) package_opts="--autotools" ;;
        --help|-h) usage; exit 0 ;;
        *)
            echo "Unknown argument: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
    shift
done

DIST_DATETIME=$(date +"%Y%m%d-%H%M%S")

echo "##### Create ${TEAM_NAME} Binary Package #####"

if [ -e "${PACKAGEDIR}" ]; then
    echo "The package directory eval/${PACKAGEDIR} already exists." >&2
    echo "Remove or rename it first." >&2
    exit 1
fi

# make-package.sh stops if the package directory exists, and removes the
# half-made one if it fails.
# package_opts is empty or one option.
# shellcheck disable=SC2086
../make-package.sh ${package_opts} "${PACKAGEDIR}" || exit 1
trap 'rm -rf "${PACKAGEDIR}"' EXIT
trap 'exit 1' HUP INT TERM

# start.sh made by make-package.sh is replaced by template/start.sh.
echo "copy the template"
cp -p template/start template/start.sh template/kill "${PACKAGEDIR}/" || exit 1

touch "${PACKAGEDIR}/${DIST_DATETIME}" || exit 1

# replace the placeholders
sed -i -e "s/@DIST_DATETIME@/${DIST_DATETIME}/g" \
    -e "s/@TEAM_NAME@/${TEAM_NAME}/g" "${PACKAGEDIR}/start" || exit 1

archive="${PACKAGEDIR}-${DIST_DATETIME}.tar.gz"
tar -czvpf "${archive}" "${PACKAGEDIR}" || exit 1
echo "made eval/${archive}"
