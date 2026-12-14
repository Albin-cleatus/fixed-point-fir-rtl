PYTHON ?= python3
SEED ?= 42
COUNT ?= 200000
.PHONY: all vectors test regression wave synth formal clean
all: regression synth formal
vectors:
	$(PYTHON) model/reference.py --seed $(SEED) --count $(COUNT)
build/fir4_tb: rtl/fir4.sv tb/fir4_tb.sv
	mkdir -p build
	iverilog -g2012 -Wall -s fir4_tb -o $@ $^
test: vectors build/fir4_tb
	vvp build/fir4_tb +vectors=build/vectors.txt
regression: build/fir4_tb
	@set -e; for seed in 42 9001 20261214 314159 271828; do \
	  $(PYTHON) model/reference.py --seed $$seed --count $(COUNT) --out build/vectors-$$seed.txt; \
	  vvp build/fir4_tb +vectors=build/vectors-$$seed.txt; done
wave: vectors build/fir4_tb
	vvp build/fir4_tb +vectors=build/vectors.txt +vcd
synth:
	mkdir -p build
	yosys -V > build/yosys-version.txt
	yosys -Q -l build/direct.log -p 'read_verilog -sv rtl/fir4.sv; hierarchy -top fir4 -chparam OPT 0; synth -top fir4 -flatten; check -assert; stat; write_json build/direct.json'
	yosys -Q -l build/shiftadd.log -p 'read_verilog -sv rtl/fir4.sv; hierarchy -top fir4 -chparam OPT 1; synth -top fir4 -flatten; check -assert; stat; write_json build/shiftadd.json'
	$(PYTHON) scripts/compare.py
formal:
	mkdir -p build
	yosys -Q -l build/formal.log -p 'read_verilog -sv rtl/fir4.sv formal/math_miter.sv; prep -top math_miter -flatten; sat -verify -prove ok 1 -show-inputs -timeout 120'
clean:
	rm -rf build
