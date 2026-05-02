#!/bin/bash
set -euo pipefail

DESIGN_VERSION="00"
GUI="0"
TEST_NAME="backpres"
SEED=${RANDOM}
RTL_DIR_OVERRIDE=""

for arg in "$@"; do
  case "$arg" in
    --design=*)
      DESIGN_VERSION="${arg#--design=}"
      ;;
    --rtl-dir=*)
      RTL_DIR_OVERRIDE="${arg#--rtl-dir=}"
      ;;
    --gui)
      GUI="1"
      ;;
    --gui=*)
      GUI="${arg#--gui=}"
      if [[ "$GUI" != "0" && "$GUI" != "1" ]]; then
        echo "ERROR: --gui must be 0 or 1" >&2
        echo "Usage: sh run_oop.sh [--rtl-dir=/path/to/rtl] [--design=01] [--gui] [--test=backpres]" >&2
        exit 1
      fi
      ;;
    --test=*)
      TEST_NAME="${arg#--test=}"
      ;;
    --seed=*)
      SEED="${arg#--seed=}"
      ;;
    *)
      echo "ERROR: unsupported argument '$arg'" >&2
      echo "Usage: sh run_oop.sh [--rtl-dir=/path/to/rtl] [--design=01] [--gui] [--test=backpres] [--seed=12345]" >&2
      exit 1
      ;;
  esac
done

# -----------------------------
# Load QuestaSim
# -----------------------------
module load mentor/QUESTA_ULTRA/2021.1

# -----------------------------
# Directories
# -----------------------------
ROOT_DIR=$(pwd)
WORK_DIR=${ROOT_DIR}/work
LOG_DIR=${ROOT_DIR}/logs
COV_DIR=${ROOT_DIR}/cov

mkdir -p ${WORK_DIR}
mkdir -p ${LOG_DIR}
mkdir -p ${COV_DIR}

if [[ -d "${WORK_DIR}" ]]; then
  vdel -all -lib ${WORK_DIR} >/dev/null 2>&1 || true
fi
vlib ${WORK_DIR}
vmap work ${WORK_DIR}

# -----------------------------
# Files
# -----------------------------
if [[ -n "${RTL_DIR_OVERRIDE}" ]]; then
  RTL_DIR="${RTL_DIR_OVERRIDE}"
else
  RTL_DIR=${ROOT_DIR}/../../rtl/${DESIGN_VERSION}
fi
TB_DIR=${ROOT_DIR}/../tb

TOP_TB=tb_top

# -----------------------------
# Compilation
# -----------------------------
echo "=== COMPILATION ==="
echo "=== DESIGN VERSION: ${DESIGN_VERSION} ==="
echo "=== GUI MODE: ${GUI} ==="
echo "=== TEST NAME: ${TEST_NAME} ==="
echo "=== SEED: ${SEED} ==="

RTL_FILES=$(find ${RTL_DIR} -type f \( -name "*.v" -o -name "*.sv" \) | sort)

vlog \
  ${RTL_FILES} \
  ${TB_DIR}/interfaces/axi_stream_if.sv \
  ${TB_DIR}/agents/agent_pkg.sv \
  ${TB_DIR}/env/env_pkg.sv \
  ${TB_DIR}/sva/axi_s_fast_abs_sva.sv \
  ${TB_DIR}/tb_top.sv \
  -work ${WORK_DIR} \
  2>&1 | tee ${LOG_DIR}/compile.log

# -----------------------------
# Elaboration (optimization)
# -----------------------------
echo "=== ELABORATION ==="

vopt -64 \
  -work ${WORK_DIR} \
  ${TOP_TB} \
  -o ${TOP_TB}_opt \
  +acc \
  2>&1 | tee ${LOG_DIR}/opt.log

# -----------------------------
# Simulation
# -----------------------------
echo "=== SIMULATION ==="

UCDB_FILE=${COV_DIR}/${TEST_NAME}_seed${SEED}.ucdb

if [[ "$GUI" == "1" ]]; then
  WAVE_DO="
  view wave;
  log -r sim:/tb_top/*;
  coverage save -onexit ${UCDB_FILE};
  add wave -group CTRL sim:/tb_top/clk; 
  add wave -group CTRL sim:/tb_top/ss_if/aresetn; 

  add wave -group INPUT_SS sim:/tb_top/ss_if/tvalid; 
  add wave -group INPUT_SS sim:/tb_top/ss_if/tready; 
  add wave -group INPUT_SS sim:/tb_top/ss_if/tlast; 
  add wave -group INPUT_SS -radix unsigned sim:/tb_top/ss_if/tid; 
  add wave -group INPUT_SS -radix decimal sim:/tb_top/ss_if/tdata_re; 
  add wave -group INPUT_SS -radix decimal sim:/tb_top/ss_if/tdata_im; 

  add wave -group OUTPUT_SM sim:/tb_top/sm_if/tvalid; 
  add wave -group OUTPUT_SM sim:/tb_top/sm_if/tready; 
  add wave -group OUTPUT_SM sim:/tb_top/sm_if/tlast; 
  add wave -group OUTPUT_SM -radix unsigned sim:/tb_top/sm_if/tid; 
  add wave -group OUTPUT_SM -radix unsigned sim:/tb_top/sm_if/tdata; 
  add wave -group OUTPUT_SM sim:/tb_top/dut/sm_tdata_o;
  run -all;
  wave zoom full
  "

  vsim -64 \
    ${TOP_TB}_opt \
    -work ${WORK_DIR} \
    -coverage \
    -onfinish stop \
    -sv_seed ${SEED} \
    +TESTNAME=${TEST_NAME} \
    -do "$WAVE_DO" \
    2>&1 | tee ${LOG_DIR}/run.log
else
  vsim -64 \
    ${TOP_TB}_opt \
    -work ${WORK_DIR} \
    -coverage \
    -onfinish stop \
    -c \
    -sv_seed ${SEED} \
    +TESTNAME=${TEST_NAME} \
    -do "coverage save -onexit ${UCDB_FILE}; run -a; coverage save ${UCDB_FILE}; quit -f;" \
    2>&1 | tee ${LOG_DIR}/run.log
fi

echo "=== DONE ==="
