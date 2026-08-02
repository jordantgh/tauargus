#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
TAUARGUS_ROOT=${TAUARGUS_ROOT:-$(CDPATH= cd -- "${SCRIPT_DIR}/.." && pwd)}
BUILD_ROOT=${TAUARGUS_BUILD_ROOT:-${TAUARGUS_ROOT}/.tauargus-build/linux}
COMPONENTS_DIR=${TAUARGUS_COMPONENTS_DIR:-${BUILD_ROOT}/src}
STAGE_DIR=${TAUARGUS_STAGE_DIR:-${BUILD_ROOT}/stage/tauargus}
TAUARGUS_BIN=${TAUARGUS_BIN:-${STAGE_DIR}/bin/tauargus}
FIXTURES=${TAUARGUS_TEST_FIXTURES:-${COMPONENTS_DIR}/checkTauArgus/inst/tests/Batch}
TMP_ROOT=${TMPDIR:-/tmp}
WORK_ROOT=$(mktemp -d "${TMP_ROOT%/}/tauargus-smoke.XXXXXX")

cleanup() {
  rm -rf "${WORK_ROOT}"
}
trap cleanup EXIT INT TERM

run_case() {
  case_name=$1
  value_column=$2
  first_value=$3
  expected_statuses=$4
  source_dir=${FIXTURES}/${case_name}
  work=${WORK_ROOT}/${case_name}
  mkdir -p "${work}"

  "${TAUARGUS_BIN}" "${source_dir}/batch_${case_name}.arb" \
    "${work}/command.log" "${work}" "${work}"

  python3 - "${work}" "tabout_${case_name}.txt" "${value_column}" \
    "${first_value}" "${expected_statuses}" <<'PY'
import csv
import math
import pathlib
import sys

work, output_name, value_column, first_value, expected_statuses = sys.argv[1:]
path = pathlib.Path(work) / output_name
if not path.exists():
    raise SystemExit(f"missing output {path}")

with path.open(newline="") as source:
    rows = list(csv.DictReader(source))

if len(rows) != 15:
    raise SystemExit(f"expected 15 rows, got {len(rows)}")
if value_column not in rows[0]:
    raise SystemExit(f"missing value column {value_column}; columns={list(rows[0])}")
if "Status" not in rows[0]:
    raise SystemExit(f"missing Status column; columns={list(rows[0])}")

actual_first = float(rows[0][value_column])
if not math.isclose(actual_first, float(first_value), rel_tol=0, abs_tol=1e-9):
    raise SystemExit(f"unexpected first {value_column}: {actual_first}")

expected = expected_statuses.split(",")
status_map = {
    "0": "s", "1": "s", "2": "s", "3": "u", "9": "u",
    "11": "x", "12": "x", "s": "s", "u": "u", "x": "x",
    "S": "s", "U": "u", "X": "x",
}
raw = [row["Status"].strip() for row in rows]
mapped = [status_map.get(value, value) for value in raw]
if mapped != expected:
    raise SystemExit(f"unexpected statuses: raw={raw} mapped={mapped}")
PY
}

"${TAUARGUS_BIN}" --help >/dev/null
run_case ex1 freq 5146 "s,s,s,s,x,u,s,s,s,s,x,x,s,s,s"
run_case ex2 num1 10484.95 "s,s,s,s,x,u,s,s,s,s,x,x,s,s,s"
