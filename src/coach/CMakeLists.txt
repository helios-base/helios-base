add_executable(sample_coach
  sample_freeform_message.cpp
  sample_coach.cpp
  main_coach.cpp
  )

target_include_directories(sample_coach
  PRIVATE
    ${PROJECT_SOURCE_DIR}/src
    ${PROJECT_SOURCE_DIR}/src/coach
  )

target_link_libraries(sample_coach
  PRIVATE
    helios_base_config
    librcsc::rcsc
  )

helios_base_target_warnings(sample_coach)

set_target_properties(sample_coach
  PROPERTIES
  RUNTIME_OUTPUT_DIRECTORY ${HELIOS_BASE_RUN_DIR}
  )
