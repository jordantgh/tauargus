#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
TAUARGUS_ROOT=${TAUARGUS_ROOT:-$(CDPATH= cd -- "${SCRIPT_DIR}/.." && pwd)}
BUILD_ROOT=${TAUARGUS_BUILD_ROOT:-${TAUARGUS_ROOT}/.tauargus-build/linux}
COMPONENTS_DIR=${TAUARGUS_COMPONENTS_DIR:-${BUILD_ROOT}/src}
GENERATED_JAVA_DIR=${TAUARGUS_GENERATED_JAVA_DIR:-${BUILD_ROOT}/generated-java}
JAVA_OUTPUT_DIR=${TAUARGUS_JAVA_OUTPUT_DIR:-${BUILD_ROOT}/java}
JAVA_WORK_DIR=${BUILD_ROOT}/java-work

JAVA_HOME=${JAVA_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")}
ANT_PLATFORM="-Dplatforms.JDK_1.8_Zulu_32_bit.home=${JAVA_HOME}"

if [ ! -d "${GENERATED_JAVA_DIR}/tauargus" ]; then
  echo "Missing generated SWIG bindings; run the native build first" >&2
  exit 1
fi

case "${JAVA_WORK_DIR}" in
  "${BUILD_ROOT}"/*) ;;
  *) echo "Refusing unsafe Java work directory: ${JAVA_WORK_DIR}" >&2; exit 1 ;;
esac
rm -rf "${JAVA_WORK_DIR}" "${JAVA_OUTPUT_DIR}"
mkdir -p "${JAVA_WORK_DIR}/src" "${JAVA_OUTPUT_DIR}"

# Merge generated SWIG classes into a disposable source tree. This avoids
# rewriting the generated classes tracked by the application repository.
cp -a "${TAUARGUS_ROOT}/src/." "${JAVA_WORK_DIR}/src/"
cp -a "${GENERATED_JAVA_DIR}/." "${JAVA_WORK_DIR}/src/"

ARGUSLIB_BUILD_DIR=${BUILD_ROOT}/arguslibrary-build
ARGUSLIB_DIST_DIR=${BUILD_ROOT}/arguslibrary-dist
rm -rf "${ARGUSLIB_BUILD_DIR}" "${ARGUSLIB_DIST_DIR}"

(
  cd "${COMPONENTS_DIR}/arguslibrary"
  ant -q "${ANT_PLATFORM}" \
    "-Dbuild.dir=${ARGUSLIB_BUILD_DIR}" \
    "-Ddist.dir=${ARGUSLIB_DIST_DIR}" \
    clean jar
)

ARGUSLIB_JAR=${ARGUSLIB_DIST_DIR}/ArgusLib.jar
if [ ! -f "${ARGUSLIB_JAR}" ]; then
  echo "ArgusLib build did not produce ${ARGUSLIB_JAR}" >&2
  exit 1
fi

(
  cd "${TAUARGUS_ROOT}"
  ant -q "${ANT_PLATFORM}" \
    "-Dsrc.dir=${JAVA_WORK_DIR}/src" \
    "-Dfile.reference.ArgusLib.jar=${ARGUSLIB_JAR}" \
    "-Dbuild.dir=${JAVA_WORK_DIR}/classes" \
    "-Ddist.dir=${JAVA_OUTPUT_DIR}" \
    "-Ddist.jar=${JAVA_OUTPUT_DIR}/TauArgus.jar" \
    -Dskip.root.jar.copy=true \
    clean jar
)

cp "${ARGUSLIB_JAR}" "${JAVA_OUTPUT_DIR}/ArgusLib.jar"
test -f "${JAVA_OUTPUT_DIR}/TauArgus.jar"
