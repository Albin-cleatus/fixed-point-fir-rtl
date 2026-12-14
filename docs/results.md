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
