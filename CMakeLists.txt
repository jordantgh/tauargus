cmake_minimum_required(VERSION 3.25)
project(TauArgus LANGUAGES C CXX)

set(TAUARGUS_RELEASE_VERSION "4.2.5.3-jordantgh.5" CACHE STRING
    "Tau-Argus distribution version")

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
