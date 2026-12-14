# Design research and applicability

- [Altera Cyclone II software support table](https://www.altera.com/developers/software/device-support) — establishes 13.0sp1 last supporting Cyclone II.
- [Quartus II Web 13.0sp1 Linux](https://www.altera.com/downloads/fpga-development-tools/quartus-ii-web-edition-design-software-version-13-0sp1-linux) and [Windows](https://www.altera.com/downloads/fpga-development-tools/quartus-ii-web-edition-design-software-version-13-0sp1-windows) — legacy compiler and device support.
- [Terasic original DE2 downloads](https://www.terasic.com.tw/cgi-bin/page/archive.pl?CategoryNo=53&Language=English&No=30&PartNo=4) — official manual and pin table. DE2 manual tables 4.2, 4.3, clock table 4.5; cross-check against physical revision.
- [Terasic DE2-115 specification](https://www.terasic.com.tw/cgi-bin/page/archive.pl?Language=English&No=502&PartNo=2) — different Cyclone IV target, not interchangeable.
- [AMD FIR Compiler PG149 symmetry](https://docs.amd.com/r/7.2-English/pg149-fir-compiler/Filter-Symmetry) — motivates pairwise preaddition, not a performance equivalence claim.
- [Altera Avalon-ST properties](https://docs.altera.com/r/docs/683091/22.3/avalon-interface-specifications/avalon-st-interface-properties) — ready latency concept. This design is custom ready/valid; no formal Avalon or AXI compliance.
- [Yosys command reference](https://yosyshq.readthedocs.io/projects/yosys/en/latest/cmd_ref.html) — reproducible generic mapping, not physical FPGA characterization.

Research checked 14 Dec 2026. Design authored for educational portfolio; not vendor IP.

## Qualification follow-up
- [LaForest, Rules for Ready/Valid Handshakes](https://www.fpgacpu.ca/fpga/handshake.html) — stability under stall and reset semantics inform the bounded protocol check.
- [Yosys SAT command](https://yosyshq.readthedocs.io/projects/yosys/en/0.46/cmd/sat.html) — bounded sequential proof semantics and explicit solver timeouts.
- [MathWorks FIR filter architectures](https://www.mathworks.com/help/dsphdl/ug/hdl-filter-architectures.html) — symmetric coefficient sharing and hardware architecture tradeoffs. No vendor performance or implementation claim is inherited.
