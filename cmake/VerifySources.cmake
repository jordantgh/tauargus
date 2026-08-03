if(NOT DEFINED COMPONENT_PATHS OR NOT DEFINED STATUS_DIR)
  message(FATAL_ERROR "VerifySources.cmake requires COMPONENT_PATHS and STATUS_DIR")
endif()
file(STRINGS "${COMPONENT_PATHS}" component_lines)
foreach(line IN LISTS component_lines)
  string(REPLACE "|" ";" fields "${line}")
  list(GET fields 0 component)
  list(GET fields 1 component_dir)
  execute_process(COMMAND git -C "${component_dir}" status --porcelain --untracked-files=all
    OUTPUT_VARIABLE current_status OUTPUT_STRIP_TRAILING_WHITESPACE
    RESULT_VARIABLE status_result)
  if(NOT status_result EQUAL 0)
    message(FATAL_ERROR "Cannot inspect component ${component}: ${component_dir}")
  endif()
  file(READ "${STATUS_DIR}/${component}.status" baseline_status)
  string(STRIP "${baseline_status}" baseline_status)
  string(STRIP "${current_status}" current_status)
  if(NOT "${baseline_status}" STREQUAL "${current_status}")
    message(FATAL_ERROR
      "Component ${component} changed during the build.\n"
      "Before:\n${baseline_status}\nAfter:\n${current_status}")
  endif()
endforeach()
