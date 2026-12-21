# Basys 3 hardware trial — NOT YET EXECUTED

Board: Digilent Basys 3, XC7A35T-1CPG236C, 100 MHz oscillator. Tool: AMD Vivado (free edition with Artix-7 device support). The DE2 target is retained separately.

## Gate 1 — simulation and implementation

From the repository root:

```sh
python3 scripts/generate_extended.py --check
make -f Makefile.de2 check
vivado -mode batch -source fpga/basys3/build.tcl
```

The build stages the original golden ROM as a Vivado-supported .mem file and deletes any stale bitstream before attempting implementation. Review `build/basys3/timing.rpt`, `utilization.rpt` and `drc.rpt`: verify device, pin assignments, clock period (10 ns), setup and hold timing, unconstrained paths (only documented button/LED exceptions), and that no ROM initialization warnings or unresolved critical warnings remain. The script requests 100 MHz; this is not measured or closed timing until the reports are reviewed. Open-source Artix-7 mapping is not a substitute for fitted utilization or timing.

## Gate 2 — program and run

Confirm the physical board and JTAG device, obtain lab permission, set JP1 to JTAG, connect the PROG USB cable and power the board. No external circuitry is needed. From the repository root:

```sh
vivado -mode batch -source fpga/basys3/program.tcl
```

The self-test runs once after configuration; press and release the centre button (btnC) to re-run. Use volatile JTAG programming, not flash.

- LD15: sticky PASS.
- LD14: running.
- LD11: blinking clock heartbeat; may be off at a given instant.
- LD8: all 4,096 samples retired.
- LD9: mismatch or invalid first ROM sample; LD10: timeout.
- LD7–LD0: progress modulo 256.

Acceptance: LD15 and LD8 on, LD11 blinking, and all other LEDs off. Repeat ten button-reset trials and one power-cycle/reprogram trial. A PASS LED is not a throughput or Fmax measurement.

## Gate 3 — evidence

Record Vivado version, FPGA marking/JTAG ID, commit SHA, bitstream SHA256, routed utilization, setup and hold slack, reviewed timing/DRC reports, LED results and a photo/video of actual hardware in [hardware-trial record](../evidence/hardware-trial.md). Do not claim hardware success until actually observed.

Board pin reference: [Digilent Basys 3 master constraints](https://github.com/Digilent/Basys3/blob/master/Resources/XDC/Basys3_Master.xdc).
