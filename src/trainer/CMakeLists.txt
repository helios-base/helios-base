add_executable(sample_trainer
  sample_trainer.cpp
  main_trainer.cpp
  )

target_include_directories(sample_trainer
  PRIVATE
    ${PROJECT_SOURCE_DIR}/src
    ${PROJECT_SOURCE_DIR}/src/trainer
  )

target_link_libraries(sample_trainer
  PRIVATE
    helios_base_config
    librcsc::rcsc
  )

helios_base_target_warnings(sample_trainer)

set_target_properties(sample_trainer
  PROPERTIES
  RUNTIME_OUTPUT_DIRECTORY ${HELIOS_BASE_RUN_DIR}
  )
