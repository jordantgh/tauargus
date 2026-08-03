include(ExternalProject)

find_program(TAUARGUS_MAKE_EXECUTABLE NAMES make gmake REQUIRED)

set(TAUARGUS_SCIP_ROOT "${CMAKE_BINARY_DIR}/_deps/scip" CACHE PATH
    "SCIP/SoPlex external build directory")
set(TAUARGUS_NATIVE_DIR "${CMAKE_BINARY_DIR}/native" CACHE PATH
    "Native output directory")
file(MAKE_DIRECTORY "${TAUARGUS_NATIVE_DIR}")

set(TAUARGUS_SCIP_SUITE_DIR
    "${TAUARGUS_SCIP_ROOT}/scipoptsuite-${TAUARGUS_SCIP_VERSION}")
ExternalProject_Add(tauargus_scip_external
  URL "${TAUARGUS_SCIP_URL}"
  URL_HASH "SHA256=${TAUARGUS_SCIP_SHA256}"
  DOWNLOAD_DIR "${TAUARGUS_SCIP_ROOT}/downloads"
  SOURCE_DIR "${TAUARGUS_SCIP_ROOT}"
  CONFIGURE_COMMAND ""
  BUILD_COMMAND "${CMAKE_COMMAND}"
    -DSUITE_DIR=${TAUARGUS_SCIP_SUITE_DIR}
    -DSCIP_ROOT=${TAUARGUS_SCIP_ROOT}
    -DSCIP_VERSION=${TAUARGUS_SCIP_VERSION}
    -DSOPLEX_VERSION=${TAUARGUS_SOPLEX_VERSION}
    -DMAKE_EXECUTABLE=${TAUARGUS_MAKE_EXECUTABLE}
    -DMAKEJOBS=${TAUARGUS_MAKEJOBS}
    -DNATIVE_DIR=${TAUARGUS_NATIVE_DIR}
    -P "${CMAKE_SOURCE_DIR}/cmake/BuildScip.cmake"
  BUILD_BYPRODUCTS
    "${TAUARGUS_NATIVE_DIR}/libscip.so"
    "${TAUARGUS_NATIVE_DIR}/libobjscip.so"
    "${TAUARGUS_NATIVE_DIR}/liblpispx2.so"
    "${TAUARGUS_NATIVE_DIR}/libnlpi.cppad.so"
    "${TAUARGUS_NATIVE_DIR}/libsoplex.so"
  BUILD_IN_SOURCE TRUE
  INSTALL_COMMAND ""
  LOG_DOWNLOAD TRUE
)

set(TAUARGUS_SCIP_INCLUDE_DIR
    "${TAUARGUS_SCIP_SUITE_DIR}/scip-${TAUARGUS_SCIP_VERSION}/src")
set(TAUARGUS_SOPLEX_INCLUDE_DIR
    "${TAUARGUS_SCIP_SUITE_DIR}/scip-${TAUARGUS_SCIP_VERSION}/lib/spxinc")
set(TAUARGUS_SCIP_LIB_DIR "${TAUARGUS_NATIVE_DIR}")

function(tauargus_import_scip_library target filename)
  add_library("${target}" SHARED IMPORTED GLOBAL)
  set_target_properties("${target}" PROPERTIES
    IMPORTED_LOCATION "${TAUARGUS_NATIVE_DIR}/${filename}"
    IMPORTED_SONAME "${filename}")
  add_dependencies("${target}" tauargus_scip_external)
endfunction()

tauargus_import_scip_library(tauargus_scip libscip.so)
tauargus_import_scip_library(tauargus_objscip libobjscip.so)
tauargus_import_scip_library(tauargus_lpispx2 liblpispx2.so)
tauargus_import_scip_library(tauargus_nlpi_cppad libnlpi.cppad.so)
tauargus_import_scip_library(tauargus_soplex libsoplex.so)
