#!/bin/sh
#
# archive.sh -- make an archive of the team for a tournament
#
# Usage: tournament/archive.sh [--autotools] TEAM_NAME
#   e.g. tournament/archive.sh MyTeam2027
#
# It makes tournament/TEAM_NAME.tar.gz, which has the directory TEAM_NAME.
#
# The executables, librcsc, the formations, and the configuration files are
# copied by ../make-package.sh, and the scripts to start the team in template/
# (start, start.sh, kill) are added. The CMake build (build/bin; the build
# directory is changed by the environment variable BUILD_DIR) is used by
# default, and the Autotools build in the source tree with --autotools.
# See docs/build.md, and docs/plan/2026-12-21-00_cxx20-cmake.md D8 and S19.

cd "$(dirname "$0")" || exit 1

usage()
{
    echo "Usage: tournament/archive.sh [--autotools] TEAM_NAME"
    echo "  e.g. tournament/archive.sh MyTeam2027"
}

package_opts=""
TEAM_NAME=""
while [ $# -gt 0 ]; do
    case "$1" in
        --autotools) package_opts="--autotools" ;;
        --help|-h) usage; exit 0 ;;
        -*)
            echo "Unknown option: $1" >&2
            usage >&2
            exit 1
            ;;
        *)
            if [ -n "${TEAM_NAME}" ]; then
                echo "Too many arguments: $1" >&2
                usage >&2
                exit 1
            fi
            TEAM_NAME="$1"
            ;;
    esac
    shift
done

if [ -z "${TEAM_NAME}" ]; then
    usage >&2
    exit 1
fi
# The team name is sent to rcssserver, and used for the file names.
# rcssserver accepts at most 15 characters.
case "${TEAM_NAME}" in
    *[!A-Za-z0-9_-]*)
        echo "Invalid team name: ${TEAM_NAME}" >&2
        echo "Use only letters, digits, '-', and '_'." >&2
        exit 1
        ;;
esac
if [ "${#TEAM_NAME}" -gt 15 ]; then
    echo "Too long team name: ${TEAM_NAME}" >&2
    echo "Use at most 15 characters." >&2
    exit 1
fi
# "template" in this directory is not a team name.
if [ -e "${TEAM_NAME}" ] || [ -e "${TEAM_NAME}.tar.gz" ]; then
    echo "tournament/${TEAM_NAME} or tournament/${TEAM_NAME}.tar.gz already exists." >&2
    echo "Remove or rename it first." >&2
    exit 1
fi

DIST_DATETIME=$(date +"%Y%m%d-%H%M%S")

echo "##### Create ${TEAM_NAME} Binary Package #####"

# make-package.sh stops if the package directory exists, and removes the
# half-made one if it fails.
# package_opts is empty or one option.
# shellcheck disable=SC2086
../make-package.sh ${package_opts} "${TEAM_NAME}" || exit 1
trap 'rm -rf "${TEAM_NAME}"' EXIT
trap 'exit 1' HUP INT TERM

# start.sh made by make-package.sh is replaced by template/start.sh.
echo "copy the template"
cp -p template/start template/start.sh template/kill "${TEAM_NAME}/" || exit 1

touch "${TEAM_NAME}/${DIST_DATETIME}" || exit 1

# replace the placeholders
sed -i -e "s/@DIST_DATETIME@/${DIST_DATETIME}/g" \
    -e "s/@TEAM_NAME@/${TEAM_NAME}/g" "${TEAM_NAME}/start" || exit 1

tar -czvpf "${TEAM_NAME}.tar.gz" "${TEAM_NAME}" || exit 1
echo "made tournament/${TEAM_NAME}.tar.gz"
