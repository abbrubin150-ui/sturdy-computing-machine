# Makefile — RTZ-NAND (git-ready)
IVERILOG ?= iverilog
VVP      ?= vvp
GTKWAVE  ?= gtkwave
N ?= 32

SRC_MVP  = src/ai_safety_chip_mvp_nand.v
TB_MVP   = sim/tb_rtz_safety.v
SRC_USER = src/user_ai_safety_chip.v
TB_USER  = sim/tb_from_user_code.v

all: sim_mvp

build:
	@mkdir -p build

sim_mvp: build
	@$(IVERILOG) -o build/rtz_mvp.vvp \
		-P ai_safety_chip_mvp_nand.COUNTER_INIT=$(N) \
		$(SRC_MVP) $(TB_MVP)
	@$(VVP) build/rtz_mvp.vvp | tee rtz.log

sim_user: build
	@$(IVERILOG) -o build/rtz_user.vvp $(SRC_USER) $(TB_USER)
	@$(VVP) build/rtz_user.vvp | tee rtz_user.log

wave:
	@$(GTKWAVE) sim/waves.vcd sim/gtkwave.gtkw &

plot:
	@python3 tools/plot_vcd.py

clean:
	rm -rf build rtz.log rtz_user.log sim/waves.vcd sim/waves.png
