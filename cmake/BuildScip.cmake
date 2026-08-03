if(NOT DEFINED SUITE_DIR OR NOT DEFINED SCIP_ROOT OR NOT DEFINED SCIP_VERSION OR NOT DEFINED SOPLEX_VERSION)
  message(FATAL_ERROR "BuildScip.cmake requires SCIP_ROOT, SUITE_DIR, SCIP_VERSION and SOPLEX_VERSION")
endif()

if(NOT DEFINED MAKE_EXECUTABLE)
  set(MAKE_EXECUTABLE make)
endif()

# SCIP/SoPlex are distributed as an outer suite archive containing the
# component archives.  Unpack those inner archives in the external build
# directory; this is the supplied build layout, not a source patch.
if(EXISTS "${SUITE_DIR}/soplex-${SOPLEX_VERSION}.tgz" AND
   NOT EXISTS "${SUITE_DIR}/soplex-${SOPLEX_VERSION}")
  execute_process(
    COMMAND "${CMAKE_COMMAND}" -E tar xzf
            "${SUITE_DIR}/soplex-${SOPLEX_VERSION}.tgz"
    WORKING_DIRECTORY "${SUITE_DIR}"
    RESULT_VARIABLE result
  )
  if(NOT result EQUAL 0)
    message(FATAL_ERROR "SoPlex archive extraction failed with exit code ${result}")
  endif()
endif()
if(EXISTS "${SUITE_DIR}/scip-${SCIP_VERSION}.tgz" AND
   NOT EXISTS "${SUITE_DIR}/scip-${SCIP_VERSION}")
  execute_process(
    COMMAND "${CMAKE_COMMAND}" -E tar xzf
            "${SUITE_DIR}/scip-${SCIP_VERSION}.tgz"
    WORKING_DIRECTORY "${SUITE_DIR}"
    RESULT_VARIABLE result
  )
  if(NOT result EQUAL 0)
    message(FATAL_ERROR "SCIP archive extraction failed with exit code ${result}")
  endif()
endif()

set(soplex_dir "${SUITE_DIR}/soplex-${SOPLEX_VERSION}")
set(scip_dir "${SUITE_DIR}/scip-${SCIP_VERSION}")
if(NOT EXISTS "${soplex_dir}" OR NOT EXISTS "${scip_dir}")
  # ExternalProject extracts this archive at its SOURCE_DIR. The historical
  # Docker recipe extracted it one directory higher, so normalize the
  # temporary build workspace without touching any Git component checkout.
  file(MAKE_DIRECTORY "${SUITE_DIR}")
  file(GLOB extracted_entries LIST_DIRECTORIES TRUE "${SCIP_ROOT}/*")
  foreach(entry IN LISTS extracted_entries)
    if(NOT entry STREQUAL "${SUITE_DIR}" AND NOT entry STREQUAL "${SCIP_ROOT}/downloads")
      get_filename_component(entry_name "${entry}" NAME)
      file(RENAME "${entry}" "${SUITE_DIR}/${entry_name}")
    endif()
  endforeach()
endif()

set(soplex_dir "${SUITE_DIR}/soplex-${SOPLEX_VERSION}")
set(scip_dir "${SUITE_DIR}/scip-${SCIP_VERSION}")
if(NOT EXISTS "${soplex_dir}" OR NOT EXISTS "${scip_dir}")
  message(FATAL_ERROR "SCIP archive did not contain the expected source directories")
endif()

execute_process(
  COMMAND "${MAKE_EXECUTABLE}" -C "${soplex_dir}" -j "${MAKEJOBS}"
          SHARED=true GMP=false ZLIB=false READLINE=false OPT=opt
  RESULT_VARIABLE result
)
if(NOT result EQUAL 0)
  message(FATAL_ERROR "SoPlex build failed with exit code ${result}")
endif()

file(MAKE_DIRECTORY "${scip_dir}/lib")
file(REMOVE "${scip_dir}/lib/spxinc")
file(CREATE_LINK "../../soplex-${SOPLEX_VERSION}/src"
     "${scip_dir}/lib/spxinc" SYMBOLIC)
file(REMOVE "${scip_dir}/lib/libsoplex.linux.x86_64.gnu.opt.so")
file(CREATE_LINK "../../soplex-${SOPLEX_VERSION}/lib/libsoplex-${SOPLEX_VERSION}.linux.x86_64.gnu.opt.so"
     "${scip_dir}/lib/libsoplex.linux.x86_64.gnu.opt.so" SYMBOLIC)
file(REMOVE "${scip_dir}/lib/libsoplex.linux.x86_64.gnu.opt.a")
file(CREATE_LINK "../../soplex-${SOPLEX_VERSION}/lib/libsoplex-${SOPLEX_VERSION}.linux.x86_64.gnu.opt.so"
     "${scip_dir}/lib/libsoplex.linux.x86_64.gnu.opt.a" SYMBOLIC)

execute_process(
  COMMAND "${MAKE_EXECUTABLE}" -C "${scip_dir}" -j "${MAKEJOBS}"
          LPS=spx2 ZIMPL=false GMP=false ZLIB=false READLINE=false SHARED=true OPT=opt
  RESULT_VARIABLE result
)
if(NOT result EQUAL 0)
  message(FATAL_ERROR "SCIP build failed with exit code ${result}")
endif()

file(MAKE_DIRECTORY "${NATIVE_DIR}")
file(GLOB native_libraries
  "${soplex_dir}/lib/*.so*"
  "${scip_dir}/lib/*.so*"
)
foreach(library IN LISTS native_libraries)
  file(COPY "${library}" DESTINATION "${NATIVE_DIR}")
endforeach()
