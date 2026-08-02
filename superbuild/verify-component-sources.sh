#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
TAUARGUS_ROOT=${TAUARGUS_ROOT:-$(CDPATH= cd -- "${SCRIPT_DIR}/.." && pwd)}
BUILD_ROOT=${TAUARGUS_BUILD_ROOT:-${TAUARGUS_ROOT}/.tauargus-build/linux}
COMPONENTS_DIR=${TAUARGUS_COMPONENTS_DIR:-${BUILD_ROOT}/src}

for component in CSP CRP tauhitas taurounder libtauargus arguslibrary checkTauArgus; do
  checkout=${COMPONENTS_DIR}/${component}
  changes=$(git -C "${checkout}" status --porcelain --untracked-files=all)
  if [ -n "${changes}" ]; then
    echo "Build mutated the locked ${component} source checkout:" >&2
    echo "${changes}" >&2
    exit 1
  fi
done

echo "Locked component source checkouts remain unchanged"
