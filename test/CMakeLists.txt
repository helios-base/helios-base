# The tests of helios-base (docs/plan/2026-12-21-00_cxx20-cmake.md S13)
#
# Run them by "./cmake-helper.sh test" or "cd build && ctest".
# The games (test/run_game.sh) are not run by CTest: they need rcssserver.

# the programs start and print the usage
add_test(NAME smoke_help_player
  COMMAND sh ${CMAKE_CURRENT_SOURCE_DIR}/smoke_help.sh $<TARGET_FILE:sample_player> Player
  )
add_test(NAME smoke_help_coach
  COMMAND sh ${CMAKE_CURRENT_SOURCE_DIR}/smoke_help.sh $<TARGET_FILE:sample_coach> Coach
  )
add_test(NAME smoke_help_trainer
  COMMAND sh ${CMAKE_CURRENT_SOURCE_DIR}/smoke_help.sh $<TARGET_FILE:sample_trainer> Trainer
  )

# the programs stop if librcsc loaded at run time is another version
# (https://github.com/helios-base/helios-base/issues/55).
# The fake library, loaded by LD_PRELOAD, makes librcsc look like another
# version. It uses only the header files of librcsc, and is not linked with it.
add_library(fake_librcsc_version MODULE fake_librcsc_version.cpp)
target_include_directories(fake_librcsc_version PRIVATE
  $<TARGET_PROPERTY:librcsc::rcsc,INTERFACE_INCLUDE_DIRECTORIES>
  )
add_test(NAME library_version_player
  COMMAND sh ${CMAKE_CURRENT_SOURCE_DIR}/check_library_version.sh
    $<TARGET_FILE:sample_player> $<TARGET_FILE:fake_librcsc_version>
  )
add_test(NAME library_version_coach
  COMMAND sh ${CMAKE_CURRENT_SOURCE_DIR}/check_library_version.sh
    $<TARGET_FILE:sample_coach> $<TARGET_FILE:fake_librcsc_version>
  )
add_test(NAME library_version_trainer
  COMMAND sh ${CMAKE_CURRENT_SOURCE_DIR}/check_library_version.sh
    $<TARGET_FILE:sample_trainer> $<TARGET_FILE:fake_librcsc_version>
  )

# the run directory build/bin (D4, S11)
add_test(NAME run_directory
  COMMAND sh ${CMAKE_CURRENT_SOURCE_DIR}/check_run_dir.sh
    ${HELIOS_BASE_RUN_DIR} ${PROJECT_SOURCE_DIR}/src ${HELIOS_BASE_RUN_LINKS}
  )

# the options that start.sh, keepaway.sh, and train.sh pass to the agents
# (https://github.com/helios-base/helios-base/issues/58)
add_test(NAME script_options
  COMMAND sh ${CMAKE_CURRENT_SOURCE_DIR}/check_script_options.sh ${HELIOS_BASE_RUN_DIR}
  )

# the package directory made by make-package.sh (D8, S18, S21)
add_test(NAME package
  COMMAND sh ${CMAKE_CURRENT_SOURCE_DIR}/check_package.sh
    ${PROJECT_SOURCE_DIR} ${PROJECT_BINARY_DIR}
  )

# the same source files in CMakeLists.txt and Makefile.am (S14)
add_test(NAME source_lists
  COMMAND sh ${CMAKE_CURRENT_SOURCE_DIR}/check_source_lists.sh ${PROJECT_SOURCE_DIR}
  )

# -std=c++20 in this build directory (S1, S3)
add_test(NAME cxx_standard
  COMMAND sh ${CMAKE_CURRENT_SOURCE_DIR}/check_cxx_standard.sh ${PROJECT_BINARY_DIR}
  )
