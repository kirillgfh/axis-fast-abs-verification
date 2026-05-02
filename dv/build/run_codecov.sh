#!/bin/bash
set -euo pipefail

DESIGN_VERSION="02"
TEST_NAME="edge"
SEED="${RANDOM}"
GUI="0"
RTL_DIR_OVERRIDE=""

for arg in "$@"; do
  case "$arg" in
    --design=*)
      DESIGN_VERSION="${arg#--design=}"
      ;;
    --rtl-dir=*)
      RTL_DIR_OVERRIDE="${arg#--rtl-dir=}"
      ;;
    --test=*)
      TEST_NAME="${arg#--test=}"
      ;;
    --seed=*)
      SEED="${arg#--seed=}"
      ;;
    --gui)
      GUI="1"
      ;;
    --gui=*)
      GUI="${arg#--gui=}"
      if [[ "${GUI}" != "0" && "${GUI}" != "1" ]]; then
        echo "ERROR: --gui must be 0 or 1" >&2
        exit 1
      fi
      ;;
    --help|-h)
      echo "Usage: sh run_codecov.sh [--rtl-dir=/path/to/rtl] [--design=02] [--test=edge] [--seed=9386] [--gui=0|1]"
      exit 0
      ;;
    *)
      echo "ERROR: unsupported argument '${arg}'" >&2
      echo "Usage: sh run_codecov.sh [--rtl-dir=/path/to/rtl] [--design=02] [--test=edge] [--seed=9386] [--gui=0|1]" >&2
      exit 1
      ;;
  esac
done

module load mentor/QUESTA_ULTRA/2021.1

ROOT_DIR=$(pwd)
WORK_DIR="${ROOT_DIR}/work"
LOG_DIR="${ROOT_DIR}/logs"
COV_DIR="${ROOT_DIR}/cov_code"

if [[ -n "${RTL_DIR_OVERRIDE}" ]]; then
  RTL_DIR="${RTL_DIR_OVERRIDE}"
else
  RTL_DIR="${ROOT_DIR}/../../rtl/${DESIGN_VERSION}"
fi
TB_DIR="${ROOT_DIR}/../tb"
TOP_TB="tb_top"
TOP_OPT="${TOP_TB}_codecov_opt"

COV_CODE="sbceft"
COV_SCOPE="/${TOP_TB}/dut"

mkdir -p "${WORK_DIR}" "${LOG_DIR}" "${COV_DIR}"


if [[ -d "${WORK_DIR}" ]]; then
  vdel -all -lib "${WORK_DIR}" >/dev/null 2>&1 || true
fi
vlib "${WORK_DIR}"
vmap work "${WORK_DIR}"

RTL_FILES=$(find "${RTL_DIR}" -type f \( -name "*.v" -o -name "*.sv" \) | sort)

echo "=== COMPILE RTL AND CODE COVERAGE ==="
vlog \
  +cover="${COV_CODE}" \
  ${RTL_FILES} \
  -work "${WORK_DIR}" \
  2>&1 | tee "${LOG_DIR}/codecov_compile.log"

echo "=== COMPILE TB ==="
vlog \
  "${TB_DIR}/interfaces/axi_stream_if.sv" \
  "${TB_DIR}/agents/agent_pkg.sv" \
  "${TB_DIR}/env/env_pkg.sv" \
  "${TB_DIR}/sva/axi_s_fast_abs_sva.sv" \
  "${TB_DIR}/tb_top.sv" \
  -work "${WORK_DIR}" \
  2>&1 | tee -a "${LOG_DIR}/codecov_compile.log"

echo "=== VOPT (DUT SCOPE) ==="
vopt -64 \
  +cover=${COV_CODE}+${COV_SCOPE} \
  -work "${WORK_DIR}" \
  "${TOP_TB}" \
  -o "${TOP_OPT}" \
  +acc \
  2>&1 | tee "${LOG_DIR}/codecov_opt.log"

UCDB_FILE="${COV_DIR}/${TEST_NAME}_seed${SEED}_code.ucdb"

echo "=== SIMULATION ==="
if [[ "${GUI}" == "1" ]]; then
  vsim -64 \
    -voptargs="+cover=${COV_CODE}+${COV_SCOPE}" \
    "${TOP_OPT}" \
    -work "${WORK_DIR}" \
    -coverage \
    -onfinish stop \
    -sv_seed "${SEED}" \
    +TESTNAME="${TEST_NAME}" \
    -do "run -all; coverage save ${UCDB_FILE};" \
    2>&1 | tee "${LOG_DIR}/codecov_run.log"
else
  vsim -64 \
    "${TOP_OPT}" \
    -work "${WORK_DIR}" \
    -coverage \
    -onfinish stop \
    -c \
    -sv_seed "${SEED}" \
    +TESTNAME="${TEST_NAME}" \
    -do "run -all; coverage save ${UCDB_FILE}; quit -f;" \
    2>&1 | tee "${LOG_DIR}/codecov_run.log"
fi

echo "  UCDB:   ${UCDB_FILE}"
