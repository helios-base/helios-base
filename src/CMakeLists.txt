# The run directory build/bin
# (docs/plan/2026-12-21-00_cxx20-cmake.md D4, S11)
#
# It has the executables (RUNTIME_OUTPUT_DIRECTORY of each target), the scripts
# generated from *.sh.in, and the symbolic links to the formations and the
# configuration files in src/. The changes made in either place are made in
# src/, and the changes in src/ are used without configuring again.
set(HELIOS_BASE_RUN_DIR ${PROJECT_BINARY_DIR}/bin)
file(MAKE_DIRECTORY ${HELIOS_BASE_RUN_DIR})

add_subdirectory(player)
add_subdirectory(coach)
add_subdirectory(trainer)

# generate the shell scripts and copy them to the run directory as executable scripts
foreach(name IN ITEMS start.sh keepaway.sh train.sh)
  configure_file(
    ${name}.in
    ${PROJECT_BINARY_DIR}${CMAKE_FILES_DIRECTORY}/${name}
    @ONLY
    )
  file(COPY
    ${PROJECT_BINARY_DIR}${CMAKE_FILES_DIRECTORY}/${name}
    DESTINATION ${HELIOS_BASE_RUN_DIR}
    FILE_PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE GROUP_READ GROUP_EXECUTE WORLD_READ WORLD_EXECUTE
    )
endforeach()

# the files linked from the run directory
# start-*.sh run ./start.sh, so they are run in the run directory.
set(HELIOS_BASE_RUN_LINKS
  formations-dt
  formations-keeper
  formations-taker
  player.conf
  coach.conf
  start-debug.sh
  start-offline.sh
  )
# for the test of the run directory (test/CMakeLists.txt)
set(HELIOS_BASE_RUN_DIR ${HELIOS_BASE_RUN_DIR} PARENT_SCOPE)
set(HELIOS_BASE_RUN_LINKS ${HELIOS_BASE_RUN_LINKS} PARENT_SCOPE)

# The previous CMakeLists.txt copied the formations and the configuration files
# to the run directory. They may have been edited there, so they are neither
# removed nor used: configure stops and shows how to compare and remove them.
set(_helios_base_diff "")
set(_helios_base_rm "")
foreach(name IN LISTS HELIOS_BASE_RUN_LINKS)
  set(_helios_base_link ${HELIOS_BASE_RUN_DIR}/${name})
  if(EXISTS ${_helios_base_link} AND NOT IS_SYMLINK ${_helios_base_link})
    if(IS_DIRECTORY ${_helios_base_link})
      set(_helios_base_diff_command "diff -r")
    else()
      set(_helios_base_diff_command "diff")
    endif()
    string(APPEND _helios_base_diff "  ${_helios_base_diff_command} ${CMAKE_CURRENT_SOURCE_DIR}/${name} ${_helios_base_link}\n")
    string(APPEND _helios_base_rm " ${_helios_base_link}")
  endif()
endforeach()

if(_helios_base_rm)
  message(FATAL_ERROR
    "The run directory ${HELIOS_BASE_RUN_DIR} has the files copied by the "
    "previous build settings. They are now symbolic links to the files in "
    "${CMAKE_CURRENT_SOURCE_DIR}, and the copies are not removed automatically, "
    "because they may have been edited.\n"
    "1. Compare the copies with the files in src/, and move your changes to "
    "src/ if any:\n"
    "${_helios_base_diff}"
    "2. Remove the copies:\n"
    "  rm -rf${_helios_base_rm}\n"
    "3. Configure again (e.g. ./cmake-helper.sh build).\n"
    "See docs/build.md for the details.")
endif()

foreach(name IN LISTS HELIOS_BASE_RUN_LINKS)
  set(_helios_base_link ${HELIOS_BASE_RUN_DIR}/${name})
  set(_helios_base_target ${CMAKE_CURRENT_SOURCE_DIR}/${name})
  if(IS_SYMLINK ${_helios_base_link})
    file(READ_SYMLINK ${_helios_base_link} _helios_base_old_target)
    if(_helios_base_old_target STREQUAL _helios_base_target)
      continue()
    endif()
    message(STATUS "Replace the symbolic link ${_helios_base_link} -> ${_helios_base_old_target}")
    file(REMOVE ${_helios_base_link})
  endif()
  file(CREATE_LINK ${_helios_base_target} ${_helios_base_link} SYMBOLIC)
endforeach()
