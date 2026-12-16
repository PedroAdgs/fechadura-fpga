FERRAMENTAS := $(abspath build/ferramentas-gowin/bin)
GHDL ?= $(or $(wildcard $(FERRAMENTAS)/ghdl),ghdl)
YOSYS ?= $(or $(wildcard $(FERRAMENTAS)/yowasp-yosys),yosys)
NEXTPNR_GOWIN ?= $(or $(wildcard $(FERRAMENTAS)/yowasp-nextpnr-himbaechel-gowin),nextpnr-himbaechel)
GOWIN_PACK ?= $(or $(wildcard $(FERRAMENTAS)/gowin_pack),gowin_pack)
NGSPICE ?= $(or $(wildcard $(FERRAMENTAS)/ngspice),ngspice)
GNUPLOT ?= gnuplot
GHDL_FLAGS := --std=08
BUILD := $(abspath build)
PLACA := placas/tang-nano-1k
BUILD_TANG := $(BUILD)/tang-nano-1k
RTL := rtl/fechadura.vhd rtl/janela_bobina.vhd rtl/ef01_pkg.vhd rtl/uart_8n1.vhd \
       rtl/ef01_link.vhd rtl/leitor_digital.vhd rtl/fechadura_fpga.vhd \
       $(PLACA)/fechadura_tang_nano_1k.vhd
BANCADAS := testes/tb_fechadura.vhd testes/tb_janela_bobina.vhd testes/tb_fechadura_fpga.vhd

.DEFAULT_GOAL := test
.PHONY: analisar test test-core test-tang-nano-1k synth tang-nano-1k spice plot-spice

analisar:
	mkdir -p "$(BUILD)"
	cd "$(BUILD)" && "$(GHDL)" -a $(GHDL_FLAGS) $(abspath $(RTL) $(BANCADAS))

test: analisar
	cd "$(BUILD)" && "$(GHDL)" -r $(GHDL_FLAGS) tb_janela_bobina --assert-level=error
	cd "$(BUILD)" && "$(GHDL)" -r $(GHDL_FLAGS) tb_fechadura_fpga --assert-level=error

test-core: analisar
	cd "$(BUILD)" && "$(GHDL)" -r $(GHDL_FLAGS) tb_fechadura --assert-level=error

test-tang-nano-1k: analisar
	cd "$(BUILD)" && "$(GHDL)" -r $(GHDL_FLAGS) tb_fechadura_fpga -gTESTAR_TANG_NANO_1K=true --assert-level=error

synth: analisar
	cd "$(BUILD)" && "$(GHDL)" synth $(GHDL_FLAGS) --out=verilog fechadura_fpga > fechadura_fpga.v

tang-nano-1k: analisar
	mkdir -p "$(BUILD_TANG)"
	cp "$(PLACA)/pinos.cst" "$(BUILD_TANG)/pinos.cst"
	rm -f "$(BUILD_TANG)/fechadura.fs"
	cd "$(BUILD)" && "$(GHDL)" synth $(GHDL_FLAGS) --out=verilog fechadura_tang_nano_1k > "$(BUILD_TANG)/fechadura.v"
	cd "$(BUILD_TANG)" && "$(YOSYS)" -Q -q -l sintese.log -p 'read_verilog fechadura.v; synth_gowin -top fechadura_tang_nano_1k -noalu -nowidelut -json sintese.json'
	cd "$(BUILD_TANG)" && "$(NEXTPNR_GOWIN)" --quiet --device 'GW1NZ-LV1QN48C6/I5' \
		--vopt family=GW1NZ-1 --vopt cst=pinos.cst --freq 27 \
		--json sintese.json --write roteado.json --report relatorio.json --log roteamento.log
	cd "$(BUILD_TANG)" && "$(GOWIN_PACK)" -d GW1NZ-1 -o fechadura.fs roteado.json

spice:
	mkdir -p "$(BUILD)/spice"
	cd "$(BUILD)/spice" && "$(NGSPICE)" -b "$(abspath modelos/potencia.cir)" > potencia.log 2>&1 || { cat "$(BUILD)/spice/potencia.log"; exit 1; }
	tail -10 "$(BUILD)/spice/potencia.log"

plot-spice: spice
	cd "$(BUILD)/spice" && "$(GNUPLOT)" "$(abspath modelos/potencia.gp)"
