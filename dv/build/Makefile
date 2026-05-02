SHELL := /bin/bash

TEST ?= backpres
GUI ?= 0
JOBS ?= 4
COV ?= 0

ROOT_DIR := $(CURDIR)
WORK_DIR := $(ROOT_DIR)/work
LOG_DIR := $(ROOT_DIR)/logs
COV_DIR := $(ROOT_DIR)/cov

RTL_DIR ?= $(ROOT_DIR)/../../rtl
TB_DIR := $(ROOT_DIR)/../tb
TOP_TB := tb_top
TOP_OPT := $(TOP_TB)_opt

TESTS := packets_4 random_reset basic edge backpres
RUN_PAR_TARGETS := $(addprefix run-test-,$(TESTS))

RTL_FILES := $(shell find "$(RTL_DIR)" -type f \( -name "*.v" -o -name "*.sv" \) | sort)

COV_CODE := sbceft
COV_SCOPE := /$(TOP_TB)/dut

UCDB_FILE := $(COV_DIR)/$(TEST).ucdb
MERGED_UCDB := $(COV_DIR)/full_coverage.ucdb
REPORT_TXT := $(COV_DIR)/full_coverage_report.txt

.PHONY: help all prep compile elab run run-all-tests run-test-% merge-report clean

all: run

help:
	@echo "make run TEST=basic"
	@echo "make run TEST=random_reset COV=1"
	@echo "make -j$(JOBS) run-all-tests COV=1"
	@echo "tests: $(TESTS)"

prep:
	@mkdir -p "$(WORK_DIR)" "$(LOG_DIR)" "$(COV_DIR)"
	@vlib "$(WORK_DIR)"
	@vmap work "$(WORK_DIR)"

compile: prep
	@echo "=== COMPILATION ==="
	@vlog \
		$(if $(filter 1, $(COV)),+cover="$(COV_CODE)") \
		$(RTL_FILES) \
		"$(TB_DIR)/interfaces/axi_stream_if.sv" \
		"$(TB_DIR)/agents/agent_pkg.sv" \
		"$(TB_DIR)/env/env_pkg.sv" \
		"$(TB_DIR)/sva/axi_s_fast_abs_sva.sv" \
		"$(TB_DIR)/tb_top.sv" \
		-work "$(WORK_DIR)" \
		-l "$(LOG_DIR)/compile.log"

elab: compile
	@echo "=== ELABORATION ==="
	@vopt -64 \
		$(if $(filter 1,$(COV)),+cover=$(COV_CODE)+$(COV_SCOPE)) \
		-work "$(WORK_DIR)" \
		"$(TOP_TB)" \
		-o "$(TOP_OPT)" \
		+acc \
		-l "$(LOG_DIR)/opt.log"

RUN_DO := run -a; quit -f;
ifeq ($(COV),1)
RUN_DO := coverage save -onexit $(UCDB_FILE); run -a; coverage save $(UCDB_FILE); quit -f;
endif

RUN_GUI := -c
ifeq ($(GUI),1)
RUN_GUI :=
RUN_DO := run -a
endif

run: elab
	@echo "=== RUN TEST=$(TEST) COV=$(COV) ==="
	@vsim -64 \
		"$(TOP_OPT)" \
		-work "$(WORK_DIR)" \
		$(if $(filter 1,$(COV)),-coverage) \
		-onfinish stop \
		$(RUN_GUI) \
		+TESTNAME="$(TEST)" \
		-do "$(RUN_DO)" \
		-l "$(LOG_DIR)/run.log"

run-all-tests: $(RUN_PAR_TARGETS)

run-test-%: elab
	@echo "=== RUN $* ==="
	@vsim -64 \
		"$(TOP_OPT)" \
		-work "$(WORK_DIR)" \
		$(if $(filter 1,$(COV)),-coverage) \
		-onfinish stop \
		-c \
		+TESTNAME="$*" \
		-do "$(if $(filter 1,$(COV)),coverage save -onexit $(COV_DIR)/$*.ucdb; run -a; coverage save $(COV_DIR)/$*.ucdb; quit -f;,run -a; quit -f;)" \
		-l "$(LOG_DIR)/run_$*.log"

merge-report:
	@vcover merge "$(MERGED_UCDB)" "$(COV_DIR)"/*.ucdb
	@vcover report -details "$(MERGED_UCDB)" > "$(REPORT_TXT)"

clean:
	@rm -rf "$(WORK_DIR)" "$(LOG_DIR)" "$(COV_DIR)"
