# Makefile to compile and run neuromorphic spike processor simulation

# Detect if we are on Windows or Linux to conditionally prefix with 'wsl'
ifeq ($(OS),Windows_NT)
    WSL = wsl
else
    WSL =
endif

# Source Files
RTL_SRCS = ../rtl/lif_neuron.v ../rtl/neuron_layer.v ../rtl/neuromorphic_core.v
TB_SRC   = tb_neuromorphic_core.v
OUT_VVP  = tb_neuromorphic_core.vvp
VCD_FILE = simulation.vcd

.PHONY: all compile run clean

all: compile run

compile:
	$(WSL) iverilog -g2012 -o $(OUT_VVP) $(RTL_SRCS) $(TB_SRC)

run:
	$(WSL) vvp $(OUT_VVP)

clean:
	$(WSL) rm -f $(OUT_VVP) $(VCD_FILE)
