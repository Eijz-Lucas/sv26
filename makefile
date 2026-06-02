# ============================== set verdi env========================= #
export LD_LIBRARY_PATH := ${LD_LIBRARY_PATH}:/app/synopsys/Verdi_O-2018.09-SP2/share/PLI/VCS/LINUX64
export NOVAS_HOME := /app/synopsys/Verdi_O-2018.09-SP2

PYTHON_DIR  := /home/public/eda_script/pyauto
SRC1        := NONE
SRC2        := NONE
DST         := NONE

SIM_DIR     := ${PWD}
RUN_DIR_DCT := ${PWD}/backend/syn/dct
RUN_DIR_FM  := ${PWD}/backend/formality

TOP := topfile
NAME_BP := topfile
DIR_BP  := ${PWD}/backend/syn/backup/${NAME_BP}

SOURCE = NONE
FSDB_NUM =
CORNER =
COV  = on
DUMP = on
SIMMODE = RTL

# ============================== initial VCS_option========================= #
VCS_OPT = -debug_pp -R -full64 +plusarg_save +v2k -sverilog +evalorder +no_notifier +vc -R

ifeq	($(DUMP),on)
VCS_OPT += +define+DUMP
VCS_OPT += +DUMP
endif

VCS_OPT += -P $(VERDI_HOME)/share/PLI/VCS/LINUX64/novas.tab \
$(VERDI_HOME)/share/PLI/VCS/LINUX64/pli.a

# ==========================VCS coverage collection option================= #
ifeq	($(COV),on)
VCS_OPT += -cm_name $(SIMMODE)
VCS_OPT += -cm_hier ./cfg/hier_file.conf
VCS_OPT += -cm line+cond+fsm
VCS_OPT += -cm_line contassign
VCS_OPT += -cm_cond allops+event+anywidth
VCS_OPT += -cm_ignorepragmas
VCS_OPT += -cm_noconst
endif

# ==========================Verilator lint option================================ #
VERILATOR_ARGS=-Wall -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-WIDTHXZEXPAND
VERILATOR_ARGS+=-Wno-EOFNEWLINE -Wno-DECLFILENAME -Wno-PINCONNECTEMPTY -Wno-GENUNNAMED -Wno-IMPORTSTAR -Wno-VARHIDDEN -Wno-UNUSEDPARAM -Wno-UNUSEDSIGNAL

# ==========================frontend script command============================== #

nlint-%:
	$(eval LINT_TOP := $*)
	@echo "======= nlint LINT_TOP = $(LINT_TOP) ======="
	nLint -95 -2001 -sv -rs ./script/my_nLint.rs -out ./log/nlint/nLint_$(LINT_TOP).log -f ./filelist/lintfile/$(LINT_TOP).f

vlint-%:
	$(eval LINT_TOP := $*)
	@echo "======= verilator LINT_TOP = $(LINT_TOP) ======="
	$(eval FILES=$(shell ./utils/expand_list.sh ./filelist/lintfile/$(LINT_TOP).f))
	verilator --lint-only --timing $(VERILATOR_ARGS) -sv $(FILES) --top-module $(LINT_TOP) 2>&1 | less

vcs-%:
	$(eval SIM_TOP := $*)
	@echo "========= vcs SIM_TOP = $(SIM_TOP) ======="
	$(eval SIMFILE := -f filelist/simfile/$(SIM_TOP).f)
	$(eval VCS_OPT += +notimingcheck)
	$(eval VCS_OPT += +FSDB=fsdb/$(SIM_TOP).fsdb)
	$(eval LOG := log/sim/vcs_$(SIM_TOP).log)
	$(eval VCS_OPT += +FSDB=fsdb/$(SIM_TOP).fsdb)
	vcs $(VCS_OPT) ./testbench/timescale.v $(SIMFILE) | tee $(LOG)

ctb-%:
	$(eval SIM_TOP := $*)
	@echo "======= cocotb SIM_TOP = $(SIM_TOP) ======="
	$(MAKE) -f testbench/cocotb/ctb.mk SIM_TOP=$(SIM_TOP)

cov:
	verilator_coverage --write-info coverage.info coverage.dat
	genhtml coverage.info -o cov_html

verdi-%:
	$(eval SIM_TOP := $*)
	@echo "======= SIM_TOP = $(SIM_TOP) ======="
	$(eval SIMFILE := -f filelist/simfile/$(SIM_TOP).f)
	verdi -sv -ssf ./fsdb/$(SIM_TOP).fsdb ./testbench/timescale.v $(SIMFILE) > ./log/sim/verdi.log
	@echo "(>.<)"

upload:
	bash ./utils/upload_file.sh ./utils/files.f

# ==========================SpinalHDL ========================================== #
SBT ?= sbt
SBTFLAGS ?=

sbt-compile:
	@echo "[SBT] compile"
	@$(SBT) $(SBTFLAGS) compile

sbt-clean:
	@echo "[SBT] clean"
	@$(SBT) $(SBTFLAGS) clean

sbt-reload:
	@echo "[SBT] reload"
	@$(SBT) $(SBTFLAGS) reload

sbt-%:
	@case "$*" in \
		compile|clean|reload|help) \
		exit 0 ;; \
	esac; \
	pkg="$*"; \
	if [ -n "$(SBT_TOP)" ]; then \
		top="$(SBT_TOP)"; \
	else \
		top="$${pkg}Generation"; \
	fi; \
	echo "[INFO] runMain $$pkg.$$top"; \
	$(SBT) $(SBTFLAGS) "runMain $$pkg.$$top"

# ==========================dc command============================== #
SCAN      			?= 0
SPG_PLACEMENT_DEF 	?=
SAIF_FILE 			?=

dc-%:
	$(eval DC_TOP := $*)
	@echo "========= dc DC_TOP = $(DC_TOP) ======="
	./utils/convert_to_absolute_path.sh ./backend/syn/dct/inputs/$(DC_TOP).f
	$(eval LIST := ./backend/syn/dct/inputs/$(DC_TOP)_temp.f)
	$(eval FUNC_SDC := ./backend/syn/dct/inputs/$(DC_TOP).func.sdc)
	$(eval CMD := -x "set FUNC_SDC $(FUNC_SDC); set TOP $(DC_TOP); set SCAN $(SCAN); set FILE_LIST $(LIST); set SAIF_FILE $(SAIF_FILE);")
	dc_shell-xg-t -no_gui $(CMD) -f ./backend/syn/dct/script/dc.tcl | tee ./backend/dc.log
	rm ./backend/syn/dct/inputs/$(DC_TOP)_temp.f

# ==========================auto script command============================== #

flstgen: ${PYTHON_DIR}
	python ${PYTHON_DIR}/autoeda.py flstgen ${SRC1} ${DST}

cpfile: ${PYTHON_DIR}
	python ${PYTHON_DIR}/autoeda.py cpfile ${SRC1} ${DST}

simfilegen: ${PYTHON_DIR}
	python ${PYTHON_DIR}/autoeda.py simfilegen ${SRC1} ${SRC2} ${DST}

tbgen: ${PYTHON_DIR}
	python ${PYTHON_DIR}/autoeda.py tbgen ${SRC1} ${DST}

spramtbgen: ${PYTHON_DIR}
	python ${PYTHON_DIR}/autoeda.py spramtbgen ${SRC1} ${DST}

dpramtbgen: ${PYTHON_DIR}
	python ${PYTHON_DIR}/autoeda.py dpramtbgen ${SRC1} ${DST}

ramgen: ${PYTHON_DIR}
	python ${PYTHON_DIR}/autoeda.py ramgen ${SRC1} ${DST}

link: ${PYTHON_DIR}
	python ${PYTHON_DIR}/autoeda.py link ${SRC1} ${DST}

# ==========================system command============================== #

.PHONY: clean_sim
clean_sim:
	-rm -f ./*.log
	-rm -f ./*.rc
	-rm -f ./*.conf
	-rm -f ./smiv*
	-rm -f ./*.key
	-rm -f ./log/sim/*.log
	-rm -f ./log/sim/*.xml
	-rm -f ./fsdb/*.fsdb
	-rm -rf ./csrc
	-rm -rf ./simv*
	-rm -f *.dat
	-rm -f *.fst
	-rm -f *.vcd
	-rm -rf ./verdiLog
	-rm -rf ./cov_html

.PHONY: clean_dc
clean_dc:
	-rm -f ./*.pvl
	-rm -f ./*.syn
	-rm -f ./*.mr
	-rm -f ./*.html
	-rm -f ./*.csh
	-rm -f ./*.pvk
	-rm -rf ./.DC_log*
	-rm -rf alib-52
	
.PHONY: clean_nlint
clean_nlint:
	-rm -rf ./nLintDB
	-rm -rf ./nLintLog

.PHONY: clean_all
clean_all: clean_dc clean_nlint clean_sim

.PHONY: clearprj
clearprj:
	mkdir ../makefile_save
	mv ./makefile ../makefile_save/
	mv ./docs/* ../makefile_save/
	-rm -rf ./*
	mv ../makefile_save/* ./
	-rm -rf ../makefile_save
	@echo "good bye,designer"

# ==========================help============================== #
help:
	@echo "================ makefile help ================"
	@echo "make new       : create a new workspace"
	@echo -e "\n"
	@echo "================ frontend script command ================"
	@echo "make nlint     : start nlint to check the code in simfile"
	@echo "make vcs       : start simulation"
	@echo "make cov       : create the report of cover"
	@echo "make verdi     : start verdi to observe the wave"
	@echo -e "\n"
	@echo "================ backend script command ================"
	@echo "make dc_link   : link the rtl in a file for dc synthesis"
	@echo "make update    : update rtl and sdc file"
	@echo "make backup    : backup rtl and sdc file"
	@echo "make dc        : run dc synthesis scripts"
	@echo "make fm_dct    : run dc netlist formality scripts"
	@echo "make fm_apr    : run apr netlist formality scripts"
	@echo -e "\n"
	@echo "================ clean command ================"
	@echo "make clean_dct : clean synthesis redundant files"
	@echo "make clean_sim : clean the simulation temp file"
	@echo "make clearprj  : remove all files except makefile"
	@echo -e "\n"
	@echo "================ autoeda command ================"
	@echo "make flstgen   : generate file list under the specified path"
	@echo "make cpfile    : copy file from filelist/folder to destination folder"
	@echo "make tbgen     : generate testbench"
	@echo "make spramtbgen: generate testbench for auto generating single port ram model"
	@echo "make dpramtbgen: generate testbench for auto generating double port ram model"
	@echo "make ramgen    : generate ram model"
	@echo "make link      : generate module top file "
	@echo "make simfilegen: generate simfile filelist according to rtl and testbench"
	@echo -e "\n"
	@echo "================ SpinalHDL ================"
	@echo "make sbt-compile                 : compile the spinalhdl code"	
	@echo "make sbt-clean                   : clean the generated files of spinalhdl"
	@echo "make sbt-reload                  : reload the sbt project"
	@echo "make sbt-<pkg>                   : generate rtl for the top-level object in the specified package"  
	@echo "make sbt-<pkg> TOP=<top_object>  : generate rtl for the specified top-level object in the specified package"
	@echo ""
	@echo "Examples:"
	@echo "  make sbt-uart"
	@echo "    -> sbt \"runMain uart.uartsv\""
	@echo ""
	@echo "  make sbt-uart TOP=UartTopVerilog"
	@echo "    -> sbt \"runMain uart.UartTopVerilog\""