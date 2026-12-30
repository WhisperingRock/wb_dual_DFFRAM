PKG_REL_SRCS	:= $(shell find pkg -name '*.sv')
PKG_SRCS 		:= $(realpath $(PKG_REL_SRCS))

RTL_SRCS 		:= $(shell find rtl -name '*.sv' -or -name '*.v')
RTL_DIRS		:= $(sort $(dir $(RTL_SRCS)))

INTRFCE_SRCS	:= rtl/interfaces.sv

TOP_SRCS		:= $(filter-out $(INTRFCE_SRCS), $(RTL_SRCS))

LINT_SRCS		:= $(PKG_SRCS) $(RTL_SRCS)
LINT_OPTS 		+= --lint-only --timing $(LINT_INCLUDES)

# Include both Include and RTL directories for linting
LINT_INCLUDES	:= $(foreach dir, $(INCLUDE_DIRS) $(RTL_DIRS), -I$(realpath $(dir)))
ifneq ($(strip $(PDKPATH)),)
LINT_INCLUDES	+= -I$(PDKPATH)
endif

TEST_DIR		:= ./tests
TEST_SUBDIRS 	= $(shell cd $(TEST_DIR) && ls -d */ | grep -v "__pycache__" )
TESTS			= $(TEST_SUBDIRS:/=)
TB_CONST_TOP	:= tb_top

# Main Linter and Simulatior is Verilator
LINTER := verilator
SIMULATOR := verilator
SIMULATOR_ARGS := 	--binary \
					--timing \
					--quiet \
					--trace \
					--trace-structs \
					--assert \
					--coverage \
					--timescale 1ns \
					-DLOCALTEST \
					-DUSE_SVA

SIMULATOR_BINARY := ./obj_dir/V*
SIMULATOR_SRCS := $(PKG_SRCS) *.sv

# Coverage through Verilator
COVERAGE_FILES:= $(TEST_DIR)/$(TESTS)/coverage.dat
MERGED:= $(TEST_DIR)/merged_coverage.dat

# Optional use of Icarus as Linter and Simulator
ifdef ICARUS
SIMULATOR := iverilog
SIMULATOR_ARGS := -g2012 -DLOCALTEST
SIMULATOR_BINARY := a.out
SIMULATOR_SRCS := $(PKG_SRCS) $(foreach src, $(RTL_SRCS), $(realpath $(src)))  *.sv 
SIM_TOP := `$(shell pwd)/scripts/top.sh -s`
# LINT_INCLUDES := ""
endif

# Gate Level Verification
ifdef GL
SIMULATOR := iverilog
LINT_INCLUDES := -I$(PDKPATH) -I$(realpath gl)
SIMULATOR_ARGS := -g2012 -DFUNCTIONAL -DGATELEVEL
SIMULATOR_BINARY := a.out
SIMULATOR_SRCS = $(realpath gl)/* *.sv
endif


# Text formatting for tests
BOLD = `tput bold`
GREEN = `tput setaf 2`
ORANG = `tput setaf 214`
RED = `tput setaf 1`
RESET = `tput sgr0`

TEST_GREEN := $(shell tput setaf 2)
TEST_ORANGE := $(shell tput setaf 214)
TEST_RED := $(shell tput setaf 1)
TEST_RESET := $(shell tput sgr0)

all: lint_all tests merge_coverage itests

lint: lint_all

.PHONY: lint_all
lint_all: 
	@printf "\n$(GREEN)$(BOLD) ----- Linting All Modules ----- $(RESET)\n"
	@for src in $(TOP_SRCS); do \
		top_module=$$(basename $$src .sv); \
		top_module=$$(basename $$top_module .v); \
		printf "Linting $$src . . . "; \
		if $(LINTER) $(LINT_OPTS) --top-module $$top_module $(LINT_SRCS) > /dev/null 2>&1; then \
			printf "$(GREEN)PASSED$(RESET)\n"; \
		else \
			printf "$(RED)FAILED$(RESET)\n"; \
			$(LINTER) $(LINT_OPTS) --top-module $$top_module $(LINT_SRCS); \
		fi; \
	done

.PHONY: lint_top
lint_top:
	@printf "\n$(GREEN)$(BOLD) ----- Linting $(TOP_MODULE) ----- $(RESET)\n"
	@printf "Linting Top Level Module: $(TOP_FILE)\n";
	$(LINTER) $(LINT_OPTS) --top-module $(TOP_MODULE) $(TOP_FILE)


tests: $(TESTS) 

tests/%: FORCE
	make -s $(subst /,, $(basename $*))

itests: 
	@ICARUS=1 make tests

gl_tests:
	@mkdir -p gl
	@cp runs/recent/final/pnl/* gl/
	@cat scripts/gatelevel.vh gl/*.v > gl/temp
	@mv -f gl/temp gl/*.v
	@rm -f gl/temp
	@GL=1 make tests

.PHONY: $(TESTS)
$(TESTS): 
	@printf "\n$(GREEN)$(BOLD) ----- Running Test: $@ ----- $(RESET)\n"
	@printf "\n$(BOLD) Building with $(SIMULATOR)... $(RESET)\n"

# Build With Simulator
	@cd $(TEST_DIR)/$@;\
		$(SIMULATOR) $(SIMULATOR_ARGS) --top-module $(TB_CONST_TOP) $(SIMULATOR_SRCS) ../$(INTRFCE_SRCS) $(LINT_INCLUDES)  > build.log

	
	@printf "\n$(BOLD) Running... $(RESET)\n"

# Run Binary and Check for Error in Result
	@if cd $(TEST_DIR)/$@;\
		./$(SIMULATOR_BINARY) > results.log \
		&& !( cat results.log | grep -qi error ) \
		then \
			printf "$(GREEN)PASSED $@$(RESET)\n"; \
			cat results.log; \
		else \
			printf "$(RED)FAILED $@$(RESET)\n"; \
			cat results.log; \
		fi; \

COCOTEST_DIR = ./cocotests
COCOTEST_SUBDIRS = $(shell cd $(COCOTEST_DIR) && ls -d */ | grep -v "__pycache__" )
COCOTESTS = $(COCOTEST_SUBDIRS:/=)
.PHONY: cocotests
cocotests:
	@$(foreach test,  $(COCOTESTS), make -sC $(COCOTEST_DIR)/$(test);)

LIBRELANE_CONF ?= config.*
librelane:
	@`which librelane` --flow Classic $(LIBRELANE_CONF)
	@cd runs && rm -f recent && ln -sf `ls | tail -n 1` recent

%.json %.yaml: FORCE
	@echo $@
	LIBRELANE_CONF=$@ make librelane

FORCE: ;

openroad:
	scripts/openroad_launch.sh | openroad

yosys:
	scripts/yosys_sch_launch.sh | yosys
	netlistsvg ./synth/design.json -o ./synth/gates.svg
	xdg-open ./synth/gates.svg

.PHONY: merge-coverage
merge-coverage:
	verilator_coverage \
		--report summary,hierarchy \
		--include-reset-arcs \
		-write $(MERGED) $(COVERAGE_FILES) > sva_coverage_report.log

.PHONY: clean
clean:
	rm -f `find tests -iname "*.vcd"`
	rm -f `find tests -iname "a.out"`
	rm -f `find tests -iname "*.log"`
	rm -rf `find tests -iname "obj_dir"`

.PHONY: VERILOG_SOURCES
VERILOG_SOURCES: 
	@echo $(realpath $(RTL_SRCS))
