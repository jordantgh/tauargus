find_package(Python3 REQUIRED COMPONENTS Interpreter)
find_program(TAUARGUS_PATCHELF patchelf REQUIRED)

set(TAUARGUS_INSTALL_ROOT "${CMAKE_BINARY_DIR}/install" CACHE PATH
    "Default prefix used by CTest distribution checks")
set(TAUARGUS_MANIFEST "${CMAKE_BINARY_DIR}/BUILD-MANIFEST.json")
set(TAUARGUS_LAUNCHER "${CMAKE_BINARY_DIR}/tauargus-launcher")

configure_file("${CMAKE_SOURCE_DIR}/cmake/tauargus.in"
               "${TAUARGUS_LAUNCHER}" COPYONLY)
file(CHMOD "${TAUARGUS_LAUNCHER}" FILE_PERMISSIONS
     OWNER_READ OWNER_WRITE OWNER_EXECUTE GROUP_READ GROUP_EXECUTE
     WORLD_READ WORLD_EXECUTE)

set(TAUARGUS_TOOLCHAIN_IMAGE_DIGEST "unknown" CACHE STRING
    "Pinned Debian build image digest")
set(TAUARGUS_DEBIAN_SNAPSHOT "unknown" CACHE STRING
    "Pinned Debian package snapshot timestamp")
set(TAUARGUS_TOOLCHAIN_FILE "${CMAKE_SOURCE_DIR}/containers/linux-toolchain.lock.json")
if(EXISTS "${TAUARGUS_TOOLCHAIN_FILE}")
  file(READ "${TAUARGUS_TOOLCHAIN_FILE}" TAUARGUS_TOOLCHAIN_JSON)
  string(JSON TAUARGUS_TOOLCHAIN_IMAGE_DIGEST GET "${TAUARGUS_TOOLCHAIN_JSON}" image_digest)
  string(JSON TAUARGUS_DEBIAN_SNAPSHOT GET "${TAUARGUS_TOOLCHAIN_JSON}" debian_snapshot)
else()
  set(TAUARGUS_TOOLCHAIN_JSON "{}")
endif()

set(TAUARGUS_SOURCE_COMMIT "" CACHE STRING
    "Exact Tau-Argus source commit to record in the build manifest")
if(NOT TAUARGUS_SOURCE_COMMIT)
  execute_process(COMMAND git -C "${CMAKE_SOURCE_DIR}" rev-parse HEAD
    OUTPUT_VARIABLE TAUARGUS_SOURCE_COMMIT OUTPUT_STRIP_TRAILING_WHITESPACE
    ERROR_QUIET)
endif()
if(NOT TAUARGUS_SOURCE_COMMIT)
  set(TAUARGUS_SOURCE_COMMIT "working-tree")
endif()
execute_process(COMMAND "${CMAKE_C_COMPILER}" --version
  OUTPUT_VARIABLE TAUARGUS_COMPILER_VERSION OUTPUT_STRIP_TRAILING_WHITESPACE
  ERROR_QUIET)
string(REGEX REPLACE "\n.*" "" TAUARGUS_COMPILER_VERSION "${TAUARGUS_COMPILER_VERSION}")
execute_process(COMMAND "${Java_JAVA_EXECUTABLE}" -version
  ERROR_VARIABLE TAUARGUS_JAVA_VERSION ERROR_STRIP_TRAILING_WHITESPACE)
string(REGEX REPLACE "\n.*" "" TAUARGUS_JAVA_VERSION "${TAUARGUS_JAVA_VERSION}")
execute_process(COMMAND "${SWIG_EXECUTABLE}" -version
  OUTPUT_VARIABLE TAUARGUS_SWIG_VERSION
  ERROR_VARIABLE TAUARGUS_SWIG_ERROR)
string(CONCAT TAUARGUS_SWIG_OUTPUT "${TAUARGUS_SWIG_VERSION}\n" "${TAUARGUS_SWIG_ERROR}")
string(REGEX MATCH "SWIG Version [^\n]+" TAUARGUS_SWIG_VERSION "${TAUARGUS_SWIG_OUTPUT}")
if(NOT TAUARGUS_SWIG_VERSION)
  set(TAUARGUS_SWIG_VERSION "unknown")
endif()

file(READ "${CMAKE_SOURCE_DIR}/components.lock.json" TAUARGUS_COMPONENT_LOCK_JSON)
function(tauargus_json_string value output)
  string(REPLACE "\\" "\\\\" value "${value}")
  string(REPLACE "\"" "\\\"" value "${value}")
  string(REPLACE "\n" "\\n" value "${value}")
  string(REPLACE "\r" "\\r" value "${value}")
  set("${output}" "\"${value}\"" PARENT_SCOPE)
endfunction()
set(TAUARGUS_MANIFEST_JSON "{}")
foreach(manifest_field IN ITEMS tauargus_version tauargus_commit platform cmake_version
        compiler java swig toolchain_image_digest debian_package_snapshot)
  if(manifest_field STREQUAL "tauargus_version")
    set(manifest_value "${TAUARGUS_RELEASE_VERSION}")
  elseif(manifest_field STREQUAL "tauargus_commit")
    set(manifest_value "${TAUARGUS_SOURCE_COMMIT}")
  elseif(manifest_field STREQUAL "platform")
    set(manifest_value "linux-x86_64")
  elseif(manifest_field STREQUAL "cmake_version")
    set(manifest_value "${CMAKE_VERSION}")
  elseif(manifest_field STREQUAL "compiler")
    set(manifest_value "${TAUARGUS_COMPILER_VERSION}")
  elseif(manifest_field STREQUAL "java")
    set(manifest_value "${TAUARGUS_JAVA_VERSION}")
  elseif(manifest_field STREQUAL "swig")
    set(manifest_value "${TAUARGUS_SWIG_VERSION}")
  elseif(manifest_field STREQUAL "toolchain_image_digest")
    set(manifest_value "${TAUARGUS_TOOLCHAIN_IMAGE_DIGEST}")
  else()
    set(manifest_value "${TAUARGUS_DEBIAN_SNAPSHOT}")
  endif()
  tauargus_json_string("${manifest_value}" quoted_value)
  string(JSON TAUARGUS_MANIFEST_JSON SET "${TAUARGUS_MANIFEST_JSON}"
         "${manifest_field}" "${quoted_value}")
endforeach()
string(JSON TAUARGUS_MANIFEST_JSON SET "${TAUARGUS_MANIFEST_JSON}"
       component_lock "${TAUARGUS_COMPONENT_LOCK_JSON}")
string(JSON TAUARGUS_MANIFEST_JSON SET "${TAUARGUS_MANIFEST_JSON}"
       toolchain "${TAUARGUS_TOOLCHAIN_JSON}")
file(WRITE "${TAUARGUS_MANIFEST}" "${TAUARGUS_MANIFEST_JSON}\n")

set(TAUARGUS_NATIVE_TARGETS
    tauargus_csp tauargus_crp tauargus_tauhitas tauargus_taurounder
    tauargus_libtauargus)
install(TARGETS ${TAUARGUS_NATIVE_TARGETS}
        LIBRARY DESTINATION lib/native
        RUNTIME DESTINATION lib/native)
install(DIRECTORY "${TAUARGUS_NATIVE_DIR}/" DESTINATION lib/native
        FILES_MATCHING PATTERN "*.so*")
configure_file("${CMAKE_SOURCE_DIR}/cmake/SetRpath.cmake.in"
               "${CMAKE_BINARY_DIR}/SetRpath.cmake" @ONLY)
install(SCRIPT "${CMAKE_BINARY_DIR}/SetRpath.cmake")
install(FILES "${CMAKE_BINARY_DIR}/java/TauArgus.jar"
        DESTINATION .)
install(FILES "${CMAKE_BINARY_DIR}/java/ArgusLib.jar" DESTINATION lib)
install(FILES "${CMAKE_SOURCE_DIR}/TauArgus.properties"
              "${CMAKE_SOURCE_DIR}/ErrorStrings.txt"
        DESTINATION .)
install(FILES "${CMAKE_SOURCE_DIR}/README.md"
              "${CMAKE_SOURCE_DIR}/VERSION"
        DESTINATION .)
install(FILES "${CMAKE_SOURCE_DIR}/docs/maintaining-the-fork.md"
        DESTINATION docs)
install(PROGRAMS "${TAUARGUS_LAUNCHER}" DESTINATION bin RENAME tauargus)
install(FILES "${TAUARGUS_MANIFEST}" DESTINATION doc)
install(FILES "${CMAKE_SOURCE_DIR}/components.lock.json"
        DESTINATION doc)
install(FILES "${CMAKE_SOURCE_DIR}/LICENSE"
        DESTINATION doc RENAME tauargus-LICENSE)

file(GLOB TAUARGUS_RUNTIME_JARS CONFIGURE_DEPENDS
     "${CMAKE_SOURCE_DIR}/lib/*.jar")
foreach(jar IN LISTS TAUARGUS_RUNTIME_JARS)
  get_filename_component(jar_name "${jar}" NAME)
  if(NOT jar_name MATCHES "^(ArgusLib|ICEpdf|spssjavaplugin)\\.jar$")
    install(FILES "${jar}" DESTINATION lib)
  endif()
endforeach()

set(TAUARGUS_NOTICE_COMPONENTS
    "CSP|CSP-README.md" "CRP|CRP-README.md"
    "libtauargus|libtauargus-README.md" "tauhitas|tauhitas-README.md"
    "taurounder|taurounder-README.md" "arguslibrary|arguslibrary-README.md")
foreach(notice IN LISTS TAUARGUS_NOTICE_COMPONENTS)
  string(REPLACE "|" ";" notice_parts "${notice}")
  list(GET notice_parts 0 component)
  list(GET notice_parts 1 output_name)
  if(DEFINED TAUARGUS_${component}_SOURCE_DIR AND
     EXISTS "${TAUARGUS_${component}_SOURCE_DIR}/README.md")
    install(FILES "${TAUARGUS_${component}_SOURCE_DIR}/README.md"
            DESTINATION doc RENAME "${output_name}")
  endif()
endforeach()

if(TAUARGUS_BUNDLE_JRE)
  find_program(TAUARGUS_JLINK jlink HINTS "${Java_JAVA_EXECUTABLE}")
  if(NOT TAUARGUS_JLINK)
    message(FATAL_ERROR "TAUARGUS_BUNDLE_JRE requires jlink")
  endif()
  set(TAUARGUS_JRE_DIR "${CMAKE_BINARY_DIR}/jre")
  add_custom_command(
    OUTPUT "${TAUARGUS_JRE_DIR}/bin/java"
    COMMAND "${CMAKE_COMMAND}" -E rm -rf "${TAUARGUS_JRE_DIR}"
    COMMAND "${TAUARGUS_JLINK}" --add-modules java.se,jdk.charsets,jdk.crypto.ec,jdk.unsupported
            --strip-debug --no-header-files --no-man-pages --compress=2
            --output "${TAUARGUS_JRE_DIR}"
    DEPENDS tauargus_java)
  add_custom_target(tauargus_jre DEPENDS "${TAUARGUS_JRE_DIR}/bin/java")
  add_dependencies(tauargus-java tauargus_jre)
  install(DIRECTORY "${TAUARGUS_JRE_DIR}/" DESTINATION jre
          USE_SOURCE_PERMISSIONS)
endif()

set(TAUARGUS_TEST_PREFIX "${CMAKE_BINARY_DIR}/test-dist")
add_test(NAME tauargus_install
  COMMAND "${CMAKE_COMMAND}" --install "${CMAKE_BINARY_DIR}"
          --prefix "${TAUARGUS_TEST_PREFIX}")
set_tests_properties(tauargus_install PROPERTIES FIXTURES_SETUP tauargus_dist)
add_test(NAME tauargus_help
  COMMAND "${TAUARGUS_TEST_PREFIX}/bin/tauargus" --help)
set_tests_properties(tauargus_help PROPERTIES FIXTURES_REQUIRED tauargus_dist)
add_test(NAME tauargus_batch
  COMMAND "${Python3_EXECUTABLE}" "${CMAKE_SOURCE_DIR}/tests/verify_batch.py"
          --launcher "${TAUARGUS_TEST_PREFIX}/bin/tauargus"
          --fixtures "${TAUARGUS_checkTauArgus_SOURCE_DIR}/inst/tests/Batch")
set_tests_properties(tauargus_batch PROPERTIES FIXTURES_REQUIRED tauargus_dist)
add_test(NAME tauargus_runtime
  COMMAND "${Python3_EXECUTABLE}" "${CMAKE_SOURCE_DIR}/tests/verify_runtime.py"
          --prefix "${TAUARGUS_TEST_PREFIX}")
set_tests_properties(tauargus_runtime PROPERTIES FIXTURES_REQUIRED tauargus_dist)
add_custom_target(tauargus_verify_sources
  COMMAND "${CMAKE_COMMAND}"
          "-DCOMPONENT_PATHS=${TAUARGUS_COMPONENT_PATHS}"
          "-DSTATUS_DIR=${TAUARGUS_STATUS_DIR}"
          -P "${CMAKE_SOURCE_DIR}/cmake/VerifySources.cmake"
  DEPENDS tauargus_java)
add_test(NAME tauargus_sources
  COMMAND "${CMAKE_COMMAND}"
          "-DCOMPONENT_PATHS=${TAUARGUS_COMPONENT_PATHS}"
          "-DSTATUS_DIR=${TAUARGUS_STATUS_DIR}"
          -P "${CMAKE_SOURCE_DIR}/cmake/VerifySources.cmake")

set(CPACK_GENERATOR TGZ CACHE STRING "CPack generators")
set(CPACK_PACKAGE_NAME "tauargus")
set(CPACK_PACKAGE_VERSION "${TAUARGUS_RELEASE_VERSION}")
set(CPACK_PACKAGE_FILE_NAME
    "tauargus-${TAUARGUS_RELEASE_VERSION}-linux-x86_64")
include(CPack)
