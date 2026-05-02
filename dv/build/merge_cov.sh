#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COV_DIR="${SCRIPT_DIR}/cov"
COV_CODE_DIR="${SCRIPT_DIR}/cov_code"
REPORT_DIR="${SCRIPT_DIR}/cov_reports"
MERGED_UCDB="${REPORT_DIR}/full_coverage.ucdb"
REPORT_TXT="${REPORT_DIR}/full_coverage_report.txt"

DESIGN_VERSION="02"
SEED=""
SEED_PASSED="0"
GUI="0"

for arg in "$@"; do
  case "$arg" in
    --design=*)
      DESIGN_VERSION="${arg#--design=}"
      ;;
    --seed=*)
      SEED="${arg#--seed=}"
      SEED_PASSED="1"
      ;;
    --gui)
      GUI="1"
      ;;
    --gui=*)
      GUI="${arg#--gui=}"
      ;;
    --help|-h)
      echo "Usage: sh merge_cov.sh [--design=02] [--seed=9386] [--gui=0|1]"
      exit 0
      ;;
    *)
      echo "ERROR: unsupported argument '$arg'" >&2
      echo "Usage: sh merge_cov.sh [--design=02] [--seed=9386] [--gui=0|1]" >&2
      exit 1
      ;;
  esac
done

TESTS=(packets_4 random_reset basic edge backpres)

if [[ "${SEED_PASSED}" == "1" ]]; then
  echo "=== RUN TESTS ==="
  for t in "${TESTS[@]}"; do
    echo "Running test: ${t} (design=${DESIGN_VERSION}, seed=${SEED})"
    sh "${SCRIPT_DIR}/run_oop.sh" --gui=0 --design="${DESIGN_VERSION}" --seed="${SEED}" --test="${t}"
  done
else
  echo "=== SKIP RUN TESTS ==="
  echo "Seed not provided, merge existing UCDB files only."
fi

shopt -s nullglob
UCDB_FILES=("${COV_DIR}"/*.ucdb "${COV_CODE_DIR}"/*.ucdb)
shopt -u nullglob

if [[ ${#UCDB_FILES[@]} -eq 0 ]]; then
  echo "ERROR: no UCDB files found in ${COV_DIR} or ${COV_CODE_DIR}" >&2
  exit 1
fi

echo "=== MERGE COVERAGE ==="
echo "Input files:"
for f in "${UCDB_FILES[@]}"; do
  echo "  - ${f}"
done

vcover merge "${MERGED_UCDB}" "${UCDB_FILES[@]}"

echo "=== REPORT ==="
vcover report -details "${MERGED_UCDB}" > "${REPORT_TXT}"

echo "Done. Outputs:"
echo "UCDB: ${MERGED_UCDB}"
echo "txt_report: ${REPORT_TXT}"

if [[ "${GUI}" == "1" ]]; then
  vsim -gui -coverage -viewcov "${MERGED_UCDB}"
fi
