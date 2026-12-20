# Reproducible baseline results

Source: [SignalSense review commit](https://github.com/Albin-cleatus/SignalSense/commit/d08a2ce9c8b740d3d53d9c19986ed101730e2570), [CI run 49225479155](https://github.com/Albin-cleatus/SignalSense/actions/runs/49225479155), 14 December 2026. These results are from the copied RTL before standalone publication.

## RTL regression

| Seed | Cycles | Accepted | Retired | Reset-flushed | Stalled |
|---:|---:|---:|---:|---:|---:|
| 42 | 10076 | 5851 | 5655 | 196 | 2937 |
| 9001 | 10076 | 5741 | 5554 | 187 | 3129 |
| 20261214 | 10077 | 5841 | 5651 | 190 | 2998 |
| 314159 | 10076 | 5841 | 5675 | 166 | 3019 |
| 271828 | 10076 | 5784 | 5626 | 158 | 3085 |
| Total | 50381 | 29058 | 28161 | 897 | 15168 |

Both RTL variants matched the independent reference for all cycles. Python additionally checks 102,401 directed and seeded random arithmetic cases. The separate waveform run passed 376 cycles.

## Generic logic synthesis

Tool: Yosys 0.33 (git sha1 2584903a060). Both variants synthesized with identical settings; `check -assert` passed.

| Variant | Generic mapped cells |
|---|---:|
| Direct | 779 |
| Symmetric shift-add | 475 |

304 fewer cells, or 39.0244% reduction relative to baseline. This is a generic netlist cell-count comparison, not area, timing, power, LUT utilization or measured silicon performance.

## Formal verification

The full 64-input-bit combinational SAT equivalence query exceeded its 120-second solver timeout. This is inconclusive: no successful formal proof or counterexample was reported. The original workflow failed on this step even though regression, waveform and synthesis succeeded. The standalone repository separates mandatory simulation/synthesis CI from the manually triggered experimental SAT target. Run `make formal` locally to reproduce the original timeout-bounded proof attempt. The test and synthesis CI passing does not imply formal equivalence.

Artifacts: [original evidence bundle](https://github.com/Albin-cleatus/SignalSense/actions/runs/49225479155/artifacts/16722563336) (GitHub retention and login may apply). Reproduce with `make regression`, `make synth`, `make wave` and `make formal`.


## Reset and BIST hardening

A local maintenance audit on 21 December 2026 reproduced two protocol/verification defects against commit `0ef42b1`.

- The original V1/V2 output-valid register could remain asserted up to the active reset clock edge. A sink with ready high could see a transfer during reset. Updating the independent cycle oracle to require both handshakes masked during reset exposed the failure at cycle 72 of the 300-cycle random regression.
- Both original BIST comparators treated an unknown equality result as a successful match in four-state simulation. Substituting one unknown reference bit in each testbench's first ROM word caused both original testbenches to fail the new negative control. The updated comparators count only a definite match as a success.

The fixes retain the coefficient arithmetic, align V1/V2 reset handshakes with V3, and leave the golden ROM contents byte-identical. LF attributes on ROM and shell files prevent a Windows checkout from invalidating byte-for-byte ROM checks.

Local execution on WSL Ubuntu 24.04 with Icarus Verilog 12.0 and Yosys 0.33 (git sha1 2584903a060):

| Command / check | Result |
| --- | --- |
| `make regression synth` | 1,000,381 oracle cycles checked per V1/V2 architecture. Synthesized and passed structural checks for both variants. |
| `make -f Makefile.de2 check` | Passed six pipeline patterns, 102,400 independent stream outputs, six event bins, five cycle-stress seeds, original and extended BIST trials, structural synthesis and six file-stream tests. Both BIST variants detected the unknown reference bit on two reset trials. |
| Protocol SAT and induction within DE2 check | Both succeeded for the existing V3 reset/stall safety property. |

The current generic cell counts are 780 (V1), 476 (V2) and 534 (V3), using Yosys 0.33. The extra reset masking changes each legacy implementation by one generic cell compared with the recorded historical baseline. The V2 reduction is now 304 cells (38.97%) relative to V1. These are local generic synthesis results. The original full arithmetic SAT attempt remains inconclusive. Quartus fitting, physical FPGA timing and actual hardware self-test are pending.


## Board wrapper simulation

A separate pin-level test drives the actual `de2_top` through its 50 MHz clock, active-low KEY0, LEDR and LEDG ports. It exercises asynchronous assertion of reset, release on the second rising clock, nonzero visible progress before interruption, and repeatable success after resetting. Three completed trials each pass with LEDG0 and LEDR8 asserted after 16,388 clocks. The simulation-only corrupted first expected ROM word produces the FAIL LED in five clocks, and a forced blocked sink produces FAIL and timeout after 131,072 clocks. Terminal states remain stable; clearing the fault and resetting produces another full pass. The production core, board wrapper, ROM and pin constraints remain the same.

Run `make -f Makefile.de2 board-top`, now also included in the DE2 check target. Executed successfully with Icarus Verilog 12.0 on WSL Ubuntu 24.04. This verifies logic-level LED behavior, not physical switches, FPGA pin assignments, timing or actual board operation.


## Quiet-drain simulation safety

Independent review forced the FIR output-valid line to an unknown value immediately after the last retirements (256 and 4096, respectively). The original quiet-drain condition interpreted an unknown value as quiet and falsely reported PASS despite an indeterminate output. Both wrappers now require output-valid to be definitely zero on every drain cycle. The new negative controls reject the original implementations and pass after correction on two repeated reset trials, with the completed retirement count retained and FAIL sticky. Binary hardware behavior of the quiet-drain comparison is unchanged; the negative controls exercise four-state simulation semantics.
