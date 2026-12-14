# Pre-hardware trial evidence

**Status:** software/RTL trial PASS; physical FPGA trial NOT PERFORMED.

Source commit: `8f82d517649661e6e28ed3a43b5021af634dc7bb`  
[GitHub Actions run 49228195170](https://github.com/Albin-cleatus/fixed-point-fir-rtl/actions/runs/49228195170), 14 December 2026. Job 151445546362, conclusion success. Tool: Yosys 0.33 (git sha1 2584903a060).

## Pipeline simulation

The independent golden ROM generator passed its byte-for-byte consistency check. SHA256:
`e8f64036931b63e5d713ca2f9b78f726a403a85ebd7b89d4f6eb693a32822b1a`

| Round | Correct retired samples | Clock cycles |
|---|---:|---:|
| 0, continuously ready | 256 | 258 |
| 1, randomized gaps/stalls | 256 | 475 |
| 2 | 256 | 405 |
| 3 | 256 | 374 |
| 4 | 256 | 351 |
| 5 | 256 | 382 |
| Total | 1536 | 2245 |

The testbench also passed reset while both pipeline stages were occupied, payload stability under backpressure and absence of extra transfers. This uses six transport patterns over the same 256 input values, not 1,536 distinct input vectors. The original V1/V2 verification has a separate 50,381-cycle regression.

## Self-test positive and negative controls (simulation)

| Trial | Good instance | Deliberately corrupted reference | Elapsed cycles |
|---|---|---|---:|
| 0 | 256 correct, PASS | detected, FAIL | 343 |
| 1, after reset | 256 correct, PASS | detected, FAIL | 343 |

The negative control is a simulation-only instance parameter, not enabled in the programmed top. The test checks sticky pass/fail status; watchdog logic exists but watchdog fault injection was not exercised in this run. At 50 MHz, 343 cycles corresponds to 6.86 us nominal design time; not a physical measurement.

## Synthesis

| Design | Generic mapped cells | Yosys structural check |
|---|---:|---|
| V1 direct (historical baseline) | 779 | pass |
| V2 shift-add (historical baseline) | 475 | pass |
| V3 elastic pipeline | 534 | pass |
| Entire hierarchical DE2 wrapper, ROM, BIST and V3 core | 2366 | pass |

V3 has 59 more generic cells than V2 (+12.42%) and 245 fewer than V1 (-31.45%). This is an explicit storage/latency tradeoff; improved clock frequency is a hypothesis. Generic Yosys cells are not Cyclone II logic elements, physical area, measured power or timing. The entire BIST top overhead is not part of the core metric.

## Sign-off boundaries

The QSF and SDC were not consumed by the open-source generic synthesis flow. Quartus II compile, fitter placement/routing, 50 MHz timing closure, JTAG programming and actual board LED results are pending. See [hardware trial record](hardware-trial.md). The earlier full combinational SAT proof remains inconclusive; no formal equivalence claim. The tested revision precedes a QSF quoting/documentation-only update, whose final CI is separately tracked.

Reproduce: `make -f Makefile.de2 check`. Obtain run artifacts from the linked GitHub Actions page. Do not interpret simulated PASS as a board measurement.
