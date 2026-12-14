# Verification scale-up: executed results

Date: 14 December 2026. Tested source commit: `dc55b0913e522f1edb08324affd1478fb579e077`. Merged through [PR #2](https://github.com/Albin-cleatus/fixed-point-fir-rtl/pull/2). Both required CI jobs passed.

## Baseline regression

[CI run 49230714928](https://github.com/Albin-cleatus/fixed-point-fir-rtl/actions/runs/49230714928)

| Seed | Cycles per RTL variant | Accepted | Retired | Reset-flushed | Stalled |
|---:|---:|---:|---:|---:|---:|
| 42 | 200076 | 115484 | 111890 | 3594 | 60047 |
| 9001 | 200076 | 115507 | 111947 | 3560 | 60030 |
| 20261214 | 200077 | 115050 | 111586 | 3464 | 60400 |
| 314159 | 200076 | 115362 | 111885 | 3477 | 59953 |
| 271828 | 200076 | 115487 | 112079 | 3408 | 60444 |
| Total | 1000381 | 576890 | 559387 | 17503 | 300874 |

Both V1/V2 matched the oracle on every checked cycle. The separate 376-cycle waveform run is excluded. The repeated arithmetic self-test uses the same seed and is not counted as new unique cases. Generic mapped-cell reduction remains 39.02439024390244% for V2 vs V1 (779 vs 475); no core RTL change.

## Expanded pipeline and board verification

[CI run 49230714878](https://github.com/Albin-cleatus/fixed-point-fir-rtl/actions/runs/49230714878)

102,400 correct output comparisons across 25 separately seeded streams; excludes the original 1,536-output smoke test. Reset epochs drain before reset; the original smoke test separately tests reset while full.

| Defined event bin | Hits |
|---|---:|
| Source gap | 34196 |
| Output stall | 36349 |
| Full pipeline under backpressure | 31025 |
| Simultaneous input/output transfers | 84550 |
| Accepted signed-rail values | 804 |
| Stall episodes reaching 32 clocks | 168 |

All six defined bins hit. This is selected functional event coverage, not exhaustive functional or RTL code coverage.

Two extended BIST simulation trials each checked 4,096 outputs; both passed in 16,385 clocks. Deliberate mismatch was detected and deliberate blocked-sink injection produced watchdog timeout at 131,072 clocks. Normal positive control did not time out. Board ROM consistency passed; SHA256:
`19bcb1dd9485a14a1f2ac163cef1a6aa7e0c9a57efd1fc99352311314c1e43bc`.
The 35-bit x 4096 logical ROM requires 143,360 bits; Yosys coarse synthesis preserves one memory cell and reports no structural problems. This does not establish Cyclone II memory block utilization or fitting.

## Outstanding qualification

Full formal equivalence remains inconclusive; no code coverage percentage measured. Quartus compile, board model/pins, physical timing, JTAG programming and actual 4,096-vector board trial remain pending. No silicon area, Fmax or power measurements claimed.

Reproduce: `make regression`, `make synth`, `make -f Makefile.de2 check`.
