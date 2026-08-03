cmake_minimum_required(VERSION 3.25)
project(TauArgus LANGUAGES C CXX)

# VERSION is the single release identifier used by CMake, CPack, Make, and CI.
file(STRINGS "${CMAKE_SOURCE_DIR}/VERSION" TAUARGUS_RELEASE_VERSION
     LIMIT_COUNT 1)
string(STRIP "${TAUARGUS_RELEASE_VERSION}" TAUARGUS_RELEASE_VERSION)
if(NOT TAUARGUS_RELEASE_VERSION MATCHES "^[0-9]+\\.[0-9]+\\.[0-9]+\\.[0-9]+-jordantgh\\.[0-9]+$")
  message(FATAL_ERROR "Invalid Tau-Argus release version: ${TAUARGUS_RELEASE_VERSION}")
endif()

include(GNUInstallDirs)
include(CTest)

option(TAUARGUS_BUNDLE_JRE "Bundle a minimized JRE in the release stage" OFF)
set(TAUARGUS_MAKEJOBS "2" CACHE STRING "Parallel jobs for the SCIP/SoPlex external build")

include(cmake/TauArgusDependencies.cmake)
include(cmake/TauArgusScip.cmake)
include(cmake/TauArgusNative.cmake)
include(cmake/TauArgusJava.cmake)

add_custom_target(tauargus-native
  DEPENDS tauargus_csp tauargus_crp tauargus_tauhitas tauargus_taurounder
          tauargus_libtauargus)
add_custom_target(tauargus-java DEPENDS tauargus_java)

include(cmake/TauArgusPackage.cmake)
