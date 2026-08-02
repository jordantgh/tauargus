#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
TAUARGUS_ROOT=${TAUARGUS_ROOT:-$(CDPATH= cd -- "${SCRIPT_DIR}/.." && pwd)}
BUILD_ROOT=${TAUARGUS_BUILD_ROOT:-${TAUARGUS_ROOT}/.tauargus-build/linux}
COMPONENTS_DIR=${TAUARGUS_COMPONENTS_DIR:-${BUILD_ROOT}/src}
JAVA_OUTPUT_DIR=${TAUARGUS_JAVA_OUTPUT_DIR:-${BUILD_ROOT}/java}
NATIVE_DIR=${TAUARGUS_NATIVE_DIR:-${BUILD_ROOT}/native}
STAGE_DIR=${TAUARGUS_STAGE_DIR:-${BUILD_ROOT}/stage/tauargus}
INCLUDE_JRE=${TAUARGUS_INCLUDE_JRE:-0}

# A stage operation replaces its destination. Requiring a tauargus-named leaf
# prevents a mistyped environment variable from clearing a broad directory.
case $(basename "${STAGE_DIR}") in
  tauargus|tauargus-*) ;;
  *) echo "Refusing stage directory without a tauargus leaf: ${STAGE_DIR}" >&2; exit 1 ;;
esac

mkdir -p "${STAGE_DIR}"
find "${STAGE_DIR}" -mindepth 1 -delete
mkdir -p "${STAGE_DIR}/bin" "${STAGE_DIR}/lib/native" "${STAGE_DIR}/doc"

cp "${JAVA_OUTPUT_DIR}/TauArgus.jar" "${STAGE_DIR}/TauArgus.jar"
cp "${TAUARGUS_ROOT}/TauArgus.properties" "${STAGE_DIR}/"
cp "${TAUARGUS_ROOT}/ErrorStrings.txt" "${STAGE_DIR}/"

for jar in "${TAUARGUS_ROOT}/lib/"*.jar; do
  case $(basename "${jar}") in
    ArgusLib.jar|ICEpdf.jar|spssjavaplugin.jar) continue ;;
  esac
  cp "${jar}" "${STAGE_DIR}/lib/"
done
cp "${JAVA_OUTPUT_DIR}/ArgusLib.jar" "${STAGE_DIR}/lib/ArgusLib.jar"
cp -a "${NATIVE_DIR}/." "${STAGE_DIR}/lib/native/"

cp "${TAUARGUS_ROOT}/LICENSE" "${STAGE_DIR}/doc/tauargus-LICENSE"
cp "${SCRIPT_DIR}/components.lock" "${STAGE_DIR}/doc/components.lock"

copy_component_notice() {
  component=$1
  source_name=$2
  output_name=$3
  if [ -f "${COMPONENTS_DIR}/${component}/${source_name}" ]; then
    cp "${COMPONENTS_DIR}/${component}/${source_name}" "${STAGE_DIR}/doc/${output_name}"
  fi
}

copy_component_notice CSP README.md CSP-README.md
copy_component_notice CRP README.md CRP-README.md
copy_component_notice libtauargus README.md libtauargus-README.md
copy_component_notice tauhitas README.md tauhitas-README.md
copy_component_notice taurounder README.md taurounder-README.md
copy_component_notice arguslibrary README.md arguslibrary-README.md

{
  for component in CSP CRP tauhitas taurounder libtauargus arguslibrary checkTauArgus; do
    printf '%s %s\n' "${component}" \
      "$(git -C "${COMPONENTS_DIR}/${component}" rev-parse HEAD)"
  done
} >"${STAGE_DIR}/doc/component-revisions.txt"

cat >"${STAGE_DIR}/bin/tauargus" <<'EOF'
#!/bin/sh
set -eu

BIN_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
APP_HOME=$(CDPATH= cd -- "${BIN_DIR}/.." && pwd)
NATIVE=${APP_HOME}/lib/native
PREFS=${TAUARGUS_PREFS:-${TMPDIR:-/tmp}/tauargus-prefs}
JAVA_FLAGS=${TAUARGUS_OPTS:-${TAUARGUS_JAVA_OPTS:-${JAVA_OPTS:-}}}

if [ -x "${APP_HOME}/jre/bin/java" ]; then
  JAVA=${APP_HOME}/jre/bin/java
else
  JAVA=${JAVA:-java}
fi

if [ "$#" -eq 0 ] || [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
  cat <<USAGE
Usage:
  tauargus <batch.arb> [logbook] [tempdir] [batch-data-dir]

Runs Tau-Argus in command-line batch mode. Relative input files are resolved
from the batch file directory first, then from batch-data-dir when supplied.

Environment:
  TAUARGUS_OPTS, TAUARGUS_JAVA_OPTS, or JAVA_OPTS may contain extra JVM flags.
USAGE
  exit 0
fi

export LD_LIBRARY_PATH="${NATIVE}${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
mkdir -p "${PREFS}"
exec "${JAVA}" \
  ${JAVA_FLAGS} \
  --add-opens java.base/java.net=ALL-UNNAMED \
  -Djava.awt.headless=true \
  -Djava.util.prefs.userRoot="${PREFS}" \
  -Djava.library.path="${NATIVE}" \
  -cp "${APP_HOME}/TauArgus.jar:${APP_HOME}/lib/*" \
  tauargus.model.Application "$@"
EOF
chmod +x "${STAGE_DIR}/bin/tauargus"

if [ "${INCLUDE_JRE}" = 1 ]; then
  jlink \
    --add-modules java.se,jdk.charsets,jdk.crypto.ec,jdk.unsupported \
    --strip-debug \
    --no-header-files \
    --no-man-pages \
    --compress=2 \
    --output "${STAGE_DIR}/jre"
fi

TAUARGUS_REVISION=${TAUARGUS_VERSION:-}
if [ -z "${TAUARGUS_REVISION}" ] && git -C "${TAUARGUS_ROOT}" rev-parse --verify HEAD >/dev/null 2>&1; then
  TAUARGUS_REVISION=$(git -C "${TAUARGUS_ROOT}" rev-parse HEAD)
fi
: "${TAUARGUS_REVISION:=unknown}"

{
  echo "Tau-Argus source: ${TAUARGUS_REVISION}"
  echo "Component lock: doc/components.lock"
  echo "Resolved components: doc/component-revisions.txt"
  echo "Platform: linux-$(uname -m)"
} >"${STAGE_DIR}/BUILD-MANIFEST.txt"
