find_program(TAUARGUS_ANT_EXECUTABLE ant REQUIRED)

set(TAUARGUS_BUILD_ROOT "${CMAKE_BINARY_DIR}" CACHE PATH "Tau-Argus build root")
set(TAUARGUS_JAVA_WORK_DIR "${TAUARGUS_BUILD_ROOT}/java-work")
set(TAUARGUS_JAVA_OUTPUT_DIR "${TAUARGUS_BUILD_ROOT}/java")
set(TAUARGUS_ARGUSLIB_BUILD_DIR "${TAUARGUS_BUILD_ROOT}/arguslibrary-build")
set(TAUARGUS_ARGUSLIB_DIST_DIR "${TAUARGUS_BUILD_ROOT}/arguslibrary-dist")
set(TAUARGUS_ARGUSLIB_JAR "${TAUARGUS_ARGUSLIB_DIST_DIR}/ArgusLib.jar")
set(TAUARGUS_TAUARGUS_JAR "${TAUARGUS_JAVA_OUTPUT_DIR}/TauArgus.jar")

add_custom_target(tauargus_arguslibrary
  COMMAND "${CMAKE_COMMAND}" -E rm -rf
    "${TAUARGUS_ARGUSLIB_BUILD_DIR}" "${TAUARGUS_ARGUSLIB_DIST_DIR}"
  COMMAND "${CMAKE_COMMAND}" -E make_directory "${TAUARGUS_ARGUSLIB_BUILD_DIR}"
  COMMAND "${CMAKE_COMMAND}" -E make_directory "${TAUARGUS_ARGUSLIB_DIST_DIR}"
  COMMAND "${TAUARGUS_ANT_EXECUTABLE}" -q
    "-Dplatforms.JDK_1.8_Zulu_32_bit.home=${Java_JAVA_HOME}"
    "-Dbuild.dir=${TAUARGUS_ARGUSLIB_BUILD_DIR}"
    "-Ddist.dir=${TAUARGUS_ARGUSLIB_DIST_DIR}" clean jar
  WORKING_DIRECTORY "${TAUARGUS_arguslibrary_SOURCE_DIR}")

add_custom_target(tauargus_java
  COMMAND "${CMAKE_COMMAND}" -E rm -rf
    "${TAUARGUS_JAVA_WORK_DIR}" "${TAUARGUS_JAVA_OUTPUT_DIR}"
  COMMAND "${CMAKE_COMMAND}" -E make_directory "${TAUARGUS_JAVA_WORK_DIR}/src"
  COMMAND "${CMAKE_COMMAND}" -E make_directory "${TAUARGUS_JAVA_OUTPUT_DIR}"
  COMMAND "${CMAKE_COMMAND}" -E copy_directory
    "${CMAKE_SOURCE_DIR}/src" "${TAUARGUS_JAVA_WORK_DIR}/src"
  COMMAND "${CMAKE_COMMAND}" -E copy_directory
    "${TAUARGUS_GENERATED_JAVA_DIR}" "${TAUARGUS_JAVA_WORK_DIR}/src"
  COMMAND "${TAUARGUS_ANT_EXECUTABLE}" -q
    "-Dplatforms.JDK_1.8_Zulu_32_bit.home=${Java_JAVA_HOME}"
    "-Dsrc.dir=${TAUARGUS_JAVA_WORK_DIR}/src"
    "-Dfile.reference.ArgusLib.jar=${TAUARGUS_ARGUSLIB_JAR}"
    "-Dbuild.dir=${TAUARGUS_JAVA_WORK_DIR}/classes"
    "-Ddist.dir=${TAUARGUS_JAVA_OUTPUT_DIR}"
    "-Ddist.jar=${TAUARGUS_TAUARGUS_JAR}"
    -Dskip.root.jar.copy=true clean jar
  COMMAND "${CMAKE_COMMAND}" -E copy
    "${TAUARGUS_ARGUSLIB_JAR}" "${TAUARGUS_JAVA_OUTPUT_DIR}/ArgusLib.jar"
  DEPENDS tauargus_arguslibrary tauargus_csp tauargus_crp tauargus_tauhitas
          tauargus_taurounder tauargus_libtauargus
  WORKING_DIRECTORY "${CMAKE_SOURCE_DIR}")

add_custom_target(tauargus-all DEPENDS tauargus_java)
