GHDL ?= ghdl
GHDL_FLAGS := --std=08
BUILD := $(abspath build)
RTL := rtl/fechadura.vhd rtl/janela_bobina.vhd rtl/ef01_pkg.vhd rtl/uart_8n1.vhd \
       rtl/ef01_link.vhd rtl/leitor_digital.vhd rtl/fechadura_fpga.vhd
BANCADAS := testes/tb_fechadura.vhd testes/tb_janela_bobina.vhd testes/tb_fechadura_fpga.vhd

.DEFAULT_GOAL := test
.PHONY: analisar test test-core synth

analisar:
	mkdir -p "$(BUILD)"
	cd "$(BUILD)" && "$(GHDL)" -a $(GHDL_FLAGS) $(abspath $(RTL) $(BANCADAS))

test: analisar
	cd "$(BUILD)" && "$(GHDL)" -r $(GHDL_FLAGS) tb_janela_bobina --assert-level=error
	cd "$(BUILD)" && "$(GHDL)" -r $(GHDL_FLAGS) tb_fechadura_fpga --assert-level=error

test-core: analisar
	cd "$(BUILD)" && "$(GHDL)" -r $(GHDL_FLAGS) tb_fechadura --assert-level=error

synth: analisar
	cd "$(BUILD)" && "$(GHDL)" synth $(GHDL_FLAGS) --out=verilog fechadura_fpga > fechadura_fpga.v
