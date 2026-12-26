# FindLibrcsc
# -----------
#
# Find the librcsc library without librcscConfig.cmake, e.g. librcsc installed
# by its Autotools build. (The CMake build of librcsc installs
# librcscConfig.cmake, which CMakeLists.txt looks for first.)
# This file is taken from helios and soccerwindow2, and Librcsc_VERSION is
# added (docs/plan/2026-12-21-00_cxx20-cmake.md S9, D11).
#
# Search hints (searched before the system default paths):
#   LIBRCSC_INSTALL_DIR  CMake cache variable (defined in CMakeLists.txt)
#   LIBRCSC_PREFIX       environment variable
#
# Result variables:
#   Librcsc_FOUND
#   Librcsc_LIBRARY
#   Librcsc_INCLUDE_DIR
#   Librcsc_VERSION      the version written in rcsc/version.h (YYYYMMDD.NN),
#                        or empty if librcsc is older than 20261225.01, whose
#                        rcsc/version.h does not have the version. The caller
#                        checks it.
#
# Imported target:
#   librcsc::rcsc  the same name as the imported target of librcscConfig.cmake.
#                  It requires C++20 like librcscConfig.cmake: the installed
#                  header files of librcsc require C++20 since the migration
#                  to C++20 of librcsc (LIB-01).

find_path(Librcsc_INCLUDE_DIR
  NAMES rcsc/types.h
  HINTS ${LIBRCSC_INSTALL_DIR} ENV LIBRCSC_PREFIX
  PATH_SUFFIXES include
  )

find_library(Librcsc_LIBRARY
  NAMES rcsc
  HINTS ${LIBRCSC_INSTALL_DIR} ENV LIBRCSC_PREFIX
  PATH_SUFFIXES lib
  )

mark_as_advanced(
  Librcsc_INCLUDE_DIR
  Librcsc_LIBRARY
  )

# #define RCSC_VERSION_STRING "20261225.01"
set(Librcsc_VERSION "")
if(Librcsc_INCLUDE_DIR AND EXISTS "${Librcsc_INCLUDE_DIR}/rcsc/version.h")
  file(STRINGS "${Librcsc_INCLUDE_DIR}/rcsc/version.h" _Librcsc_version_line
    REGEX "^#define RCSC_VERSION_STRING \"[0-9.]+\""
    )
  if(_Librcsc_version_line MATCHES "\"([0-9.]+)\"")
    set(Librcsc_VERSION "${CMAKE_MATCH_1}")
  endif()
  unset(_Librcsc_version_line)
endif()

include(FindPackageHandleStandardArgs)
find_package_handle_standard_args(Librcsc
  REQUIRED_VARS Librcsc_LIBRARY Librcsc_INCLUDE_DIR
  REASON_FAILURE_MESSAGE "If librcsc is installed, give its directory by -DLIBRCSC_INSTALL_DIR=DIR (see docs/build.md)."
  )

if(Librcsc_FOUND AND NOT TARGET librcsc::rcsc)
  add_library(librcsc::rcsc UNKNOWN IMPORTED)
  set_target_properties(librcsc::rcsc PROPERTIES
    IMPORTED_LINK_INTERFACE_LANGUAGES "CXX"
    IMPORTED_LOCATION "${Librcsc_LIBRARY}"
    INTERFACE_INCLUDE_DIRECTORIES "${Librcsc_INCLUDE_DIR}"
    INTERFACE_COMPILE_FEATURES "cxx_std_20"
    )
endif()
