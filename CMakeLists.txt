cmake_minimum_required(VERSION 3.16)

# NOTE: Update the version in configure.ac (AC_INIT) at the same time.
project(helios-base VERSION 2023.03 LANGUAGES CXX)

# compiler options
# C++20 without the GNU extensions (-std=c++20)
# (docs/plan/2026-12-21-00_cxx20-cmake.md S1)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# The default build type is Release (-O3 -DNDEBUG).
if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
  set(CMAKE_BUILD_TYPE "Release" CACHE STRING "Build type" FORCE)
endif()

# compile_commands.json in the build directory, for the editors
# (docs/plan/2026-12-21-00_cxx20-cmake.md S10)
# CMake makes an empty cache entry of CMAKE_EXPORT_COMPILE_COMMANDS before
# reading this file, so ON is set only when it is empty. A value given by the
# user (-DCMAKE_EXPORT_COMPILE_COMMANDS=OFF) is kept.
if("${CMAKE_EXPORT_COMPILE_COMMANDS}" STREQUAL "")
  set(CMAKE_EXPORT_COMPILE_COMMANDS ON CACHE BOOL "Write compile_commands.json" FORCE)
endif()

list(APPEND CMAKE_MODULE_PATH "${PROJECT_SOURCE_DIR}/cmake")

# librcsc (docs/plan/2026-12-21-00_cxx20-cmake.md S9, D11)
# Boost and zlib are not checked: helios-base does not use them, and
# librcsc.so is linked with zlib by itself (D6, S6).
# 20261229.01 adds rcsc::check_library_version(), which the main() files use.
# 20270101.01 adds the option --transport of the agents, which the scripts
# (src/*.sh.in) pass. An older librcsc ignores it and connects by UDP
# (https://github.com/helios-base/helios-base/issues/58).
# 20270101.02 adds the functions that take std::unique_ptr (e.g.
# PlayerAgent::setNeckAction()), and 20270101.03 adds copy() of the actions,
# which the derived classes override instead of clone()
# (https://github.com/helios-base/helios-base/issues/60).
#
# NOTE: Update the required version in configure.ac at the same time.
set(HELIOS_BASE_LIBRCSC_REQUIRED_VERSION 20270101.03)
# LIBRCSC_INSTALL_DIR and the environment variable LIBRCSC_PREFIX are
# searched before the other places.
set(LIBRCSC_INSTALL_DIR "$ENV{HOME}/.local;$ENV{HOME}/local" CACHE PATH "The path where librcsc is installed.")
# 1. librcscConfig.cmake, installed by the CMake build of librcsc.
#    Besides the hints, only the places given explicitly (librcsc_DIR,
#    librcsc_ROOT, and CMAKE_PREFIX_PATH) are searched, so that a librcsc
#    found from PATH or in the system directories does not take priority over
#    the one in LIBRCSC_INSTALL_DIR installed by Autotools.
#    librcsc older than the required version is skipped.
find_package(librcsc ${HELIOS_BASE_LIBRCSC_REQUIRED_VERSION} CONFIG QUIET
  HINTS ${LIBRCSC_INSTALL_DIR} $ENV{LIBRCSC_PREFIX}
  NO_SYSTEM_ENVIRONMENT_PATH
  NO_CMAKE_PACKAGE_REGISTRY
  NO_CMAKE_SYSTEM_PATH
  NO_CMAKE_SYSTEM_PACKAGE_REGISTRY
  )
if(librcsc_FOUND)
  set(_helios_base_librcsc_version ${librcsc_VERSION})
  set(_helios_base_librcsc_found_by "librcscConfig.cmake")
else()
  # 2. librcsc without librcscConfig.cmake (installed by Autotools).
  #    cmake/FindLibrcsc.cmake defines the same imported target librcsc::rcsc.
  #    librcsc skipped above, which is too old, is also found here, and the
  #    message below is shown.
  find_package(Librcsc REQUIRED)
  set(_helios_base_librcsc_version ${Librcsc_VERSION})
  set(_helios_base_librcsc_found_by "cmake/FindLibrcsc.cmake (without librcscConfig.cmake)")
  if("${Librcsc_VERSION}" VERSION_LESS HELIOS_BASE_LIBRCSC_REQUIRED_VERSION)
    set(_helios_base_message "librcsc ${HELIOS_BASE_LIBRCSC_REQUIRED_VERSION} or later is required, but librcsc ")
    if(Librcsc_VERSION)
      string(APPEND _helios_base_message "${Librcsc_VERSION}")
    else()
      string(APPEND _helios_base_message "without the version number (older than 20261225.01)")
    endif()
    string(APPEND _helios_base_message
      " was found:\n"
      "  library: ${Librcsc_LIBRARY}\n"
      "  include directory: ${Librcsc_INCLUDE_DIR}\n"
      "Update librcsc and configure again. If a newer librcsc is installed in "
      "another directory, give it by -DLIBRCSC_INSTALL_DIR=DIR.")
    # Search librcsc again in the next time, instead of using the result in
    # the cache.
    unset(Librcsc_LIBRARY CACHE)
    unset(Librcsc_INCLUDE_DIR CACHE)
    message(FATAL_ERROR "${_helios_base_message}")
  endif()
endif()

# the directory of the librcsc library, for LD_LIBRARY_PATH in start.sh etc.
get_target_property(_helios_base_librcsc_lib librcsc::rcsc LOCATION)
get_filename_component(LIBRCSC_LIBDIR "${_helios_base_librcsc_lib}" DIRECTORY)

# config.h is generated only in the build directory. The top of the source
# tree is not added to the include paths, so that config.h made there by the
# Autotools build is not read (docs/plan/2026-12-21-00_cxx20-cmake.md S10).
configure_file(
  ${PROJECT_SOURCE_DIR}/cmake-config.h.in
  ${PROJECT_BINARY_DIR}/config.h
  )
add_library(helios_base_config INTERFACE)
target_compile_definitions(helios_base_config INTERFACE HAVE_CONFIG_H)
target_include_directories(helios_base_config INTERFACE ${PROJECT_BINARY_DIR})

# The warning options are given to each target, not by CMAKE_CXX_FLAGS, so
# that the flags given by the user (CXXFLAGS) are kept
# (docs/plan/2026-12-21-00_cxx20-cmake.md S10).
function(helios_base_target_warnings target)
  target_compile_options(${target} PRIVATE -W -Wall)
endfunction()

# __FILE__ (used in the debug logs) is the path from the directory of the
# target, e.g. "basic_actions/basic_actions.cpp", as in the Autotools build,
# and not the absolute path in the computer that builds helios-base. The paths
# in the debug information (-g) are not changed
# (docs/plan/2026-12-21-00_cxx20-cmake.md S20).
include(CheckCXXCompilerFlag)
check_cxx_compiler_flag(-fmacro-prefix-map=/a=b HELIOS_BASE_HAVE_MACRO_PREFIX_MAP)
if(HELIOS_BASE_HAVE_MACRO_PREFIX_MAP)
  add_compile_options("-fmacro-prefix-map=$<TARGET_PROPERTY:SOURCE_DIR>/=")
endif()

# check the settings
get_target_property(_helios_base_librcsc_include_dirs librcsc::rcsc INTERFACE_INCLUDE_DIRECTORIES)
message(STATUS "Found librcsc ${_helios_base_librcsc_version} by ${_helios_base_librcsc_found_by}:")
message(STATUS "  library: ${_helios_base_librcsc_lib}")
message(STATUS "  include directory: ${_helios_base_librcsc_include_dirs}")
message(STATUS "Build settings:")
message(STATUS "  BUILD_TYPE=${CMAKE_BUILD_TYPE}")

# sub directories
add_subdirectory(src)

# tests (docs/plan/2026-12-21-00_cxx20-cmake.md S13)
option(BUILD_TESTING "Build the tests" ON)
if(BUILD_TESTING)
  enable_testing()
  add_subdirectory(test)
endif()
