GHDL ?= ghdl
GHDL_FLAGS := --std=08
BUILD := $(abspath build)
RTL := rtl/fechadura.vhd rtl/janela_bobina.vhd
BANCADAS := testes/tb_fechadura.vhd testes/tb_janela_bobina.vhd

.DEFAULT_GOAL := test
.PHONY: analisar test test-core

analisar:
	mkdir -p "$(BUILD)"
	cd "$(BUILD)" && "$(GHDL)" -a $(GHDL_FLAGS) $(abspath $(RTL) $(BANCADAS))

test: analisar
	cd "$(BUILD)" && "$(GHDL)" -r $(GHDL_FLAGS) tb_janela_bobina --assert-level=error

test-core: analisar
	cd "$(BUILD)" && "$(GHDL)" -r $(GHDL_FLAGS) tb_fechadura --assert-level=error
