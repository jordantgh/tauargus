include(FetchContent)

set(TAUARGUS_LOCK_FILE "${CMAKE_SOURCE_DIR}/components.lock.json" CACHE FILEPATH
    "Tau-Argus component lock file")
file(READ "${TAUARGUS_LOCK_FILE}" TAUARGUS_LOCK_JSON)

function(tauargus_lock_value component field output)
  string(JSON value ERROR_VARIABLE error GET "${TAUARGUS_LOCK_JSON}" components
         "${component}" "${field}")
  if(error)
    message(FATAL_ERROR "Missing ${field} for locked component ${component}: ${error}")
  endif()
  set("${output}" "${value}" PARENT_SCOPE)
endfunction()

function(tauargus_component_path component output)
  tauargus_lock_value("${component}" repository repo)
  tauargus_lock_value("${component}" version version)
  tauargus_lock_value("${component}" commit commit)

  string(TOLOWER "${component}" component_key)
  set(source_root "${TAUARGUS_COMPONENT_SOURCE_ROOT}")
  if(source_root)
    set(candidate "${source_root}/${component}")
    if(NOT EXISTS "${candidate}/.git")
      message(FATAL_ERROR "Workspace component ${component} is missing: ${candidate}")
    endif()
    if(TAUARGUS_ENFORCE_LOCK)
      execute_process(
        COMMAND git -C "${candidate}" rev-parse HEAD
        OUTPUT_VARIABLE actual_commit
        OUTPUT_STRIP_TRAILING_WHITESPACE
        RESULT_VARIABLE result
      )
      if(NOT result EQUAL 0 OR NOT actual_commit STREQUAL commit)
        message(FATAL_ERROR
          "Workspace component ${component} is ${actual_commit}, expected ${commit}")
      endif()
    endif()
    set("${output}" "${candidate}" PARENT_SCOPE)
    return()
  endif()

  FetchContent_Declare(
    "${component_key}"
    GIT_REPOSITORY "${repo}"
    GIT_TAG "${commit}"
    GIT_SHALLOW FALSE
    GIT_PROGRESS TRUE
  )
  FetchContent_GetProperties("${component_key}")
  if(NOT "${${component_key}_POPULATED}")
    FetchContent_Populate("${component_key}")
  endif()
  set("${output}" "${${component_key}_SOURCE_DIR}" PARENT_SCOPE)
endfunction()

set(TAUARGUS_COMPONENT_SOURCE_ROOT "" CACHE PATH
    "Directory containing local component checkouts")
option(TAUARGUS_ENFORCE_LOCK "Require workspace checkouts to match lock commits" ON)

foreach(component IN ITEMS CSP CRP tauhitas taurounder libtauargus arguslibrary checkTauArgus)
  tauargus_component_path("${component}" TAUARGUS_${component}_SOURCE_DIR)
endforeach()

# Record each checkout's pre-build status.  Workspace presets may start dirty,
# so verification compares against this snapshot rather than requiring clean
# inputs; release presets still enforce the locked commit above.
set(TAUARGUS_COMPONENT_NAMES CSP CRP tauhitas taurounder libtauargus arguslibrary checkTauArgus)
set(TAUARGUS_STATUS_DIR "${CMAKE_BINARY_DIR}/component-status")
file(MAKE_DIRECTORY "${TAUARGUS_STATUS_DIR}")
set(TAUARGUS_COMPONENT_PATHS "${CMAKE_BINARY_DIR}/component-paths.txt")
if(NOT EXISTS "${TAUARGUS_COMPONENT_PATHS}")
  file(WRITE "${TAUARGUS_COMPONENT_PATHS}" "")
  foreach(component IN LISTS TAUARGUS_COMPONENT_NAMES)
    set(component_dir "${TAUARGUS_${component}_SOURCE_DIR}")
    execute_process(COMMAND git -C "${component_dir}" status --porcelain --untracked-files=all
      OUTPUT_VARIABLE component_status OUTPUT_STRIP_TRAILING_WHITESPACE
      RESULT_VARIABLE component_status_result)
    if(NOT component_status_result EQUAL 0)
      message(FATAL_ERROR "Cannot inspect component source status: ${component_dir}")
    endif()
    file(WRITE "${TAUARGUS_STATUS_DIR}/${component}.status" "${component_status}\n")
    file(APPEND "${TAUARGUS_COMPONENT_PATHS}" "${component}|${component_dir}\n")
  endforeach()
endif()

string(JSON TAUARGUS_SCIP_VERSION GET "${TAUARGUS_LOCK_JSON}" scip version)
string(JSON TAUARGUS_SOPLEX_VERSION GET "${TAUARGUS_LOCK_JSON}" scip soplex_version)
string(JSON TAUARGUS_SCIP_ARCHIVE GET "${TAUARGUS_LOCK_JSON}" scip archive)
string(JSON TAUARGUS_SCIP_URL GET "${TAUARGUS_LOCK_JSON}" scip url)
string(JSON TAUARGUS_SCIP_SHA256 GET "${TAUARGUS_LOCK_JSON}" scip sha256)
