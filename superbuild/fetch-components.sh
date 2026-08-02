#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
LOCK_FILE=${TAUARGUS_COMPONENTS_LOCK:-${SCRIPT_DIR}/components.lock}
COMPONENTS_DIR=${TAUARGUS_COMPONENTS_DIR:-${SCRIPT_DIR}/../.tauargus-build/linux/src}

# The lock file is maintained in this repository and deliberately uses simple
# shell assignments so the fetcher has no Python/YAML dependency.
# shellcheck disable=SC1090
. "${LOCK_FILE}"

mkdir -p "${COMPONENTS_DIR}"
COMPONENTS_DIR=$(CDPATH= cd -- "${COMPONENTS_DIR}" && pwd)

fetch_component() {
  name=$1
  repo=$2
  ref=$3
  destination=${COMPONENTS_DIR}/${name}

  # Each destination is a fixed child of the dedicated component cache. This
  # matters because refreshes intentionally discard generated/untracked files.
  case "${destination}" in
    "${COMPONENTS_DIR}"/*) ;;
    *)
      echo "Refusing unsafe component destination: ${destination}" >&2
      exit 1
      ;;
  esac

  if [ -e "${destination}" ] && [ ! -d "${destination}/.git" ]; then
    echo "Component destination exists but is not a Git checkout: ${destination}" >&2
    exit 1
  fi

  if [ ! -d "${destination}/.git" ]; then
    mkdir -p "${destination}"
    git -C "${destination}" init -q
    git -C "${destination}" remote add origin "${repo}"
  else
    git -C "${destination}" remote set-url origin "${repo}"
  fi

  echo "Fetching ${name} at ${ref}"
  git -C "${destination}" fetch -q --depth 1 origin "${ref}"
  git -C "${destination}" checkout -q --detach --force FETCH_HEAD
  git -C "${destination}" clean -q -d -f -x
}

fetch_component CSP "${CSP_REPO}" "${CSP_REF}"
fetch_component CRP "${CRP_REPO}" "${CRP_REF}"
fetch_component tauhitas "${TAUHITAS_REPO}" "${TAUHITAS_REF}"
fetch_component taurounder "${TAUROUNDER_REPO}" "${TAUROUNDER_REF}"
fetch_component libtauargus "${LIBTAUARGUS_REPO}" "${LIBTAUARGUS_REF}"
fetch_component arguslibrary "${ARGUSLIBRARY_REPO}" "${ARGUSLIBRARY_REF}"
fetch_component checkTauArgus "${CHECKTAUARGUS_REPO}" "${CHECKTAUARGUS_REF}"
