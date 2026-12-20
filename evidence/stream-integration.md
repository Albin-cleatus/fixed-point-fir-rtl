# User-data integration and protocol induction evidence

Executed on 20 December 2026, source commit `7968131bfd625d7d44fd59540e007dad7feea588` in [PR #7](https://github.com/Albin-cleatus/fixed-point-fir-rtl/pull/7).

- [RTL regression and synthesis](https://github.com/Albin-cleatus/fixed-point-fir-rtl/actions/runs/50639399145): success.
- [DE2 engineering verification](https://github.com/Albin-cleatus/fixed-point-fir-rtl/actions/runs/50639399192): success, job [156255924724](https://github.com/Albin-cleatus/fixed-point-fir-rtl/actions/runs/50639399192/job/156255924724).

## New executed checks

| Check | Observed result |
|---|---|
| File-driven input validation | PASS: signed rails, comments, empty/invalid/out-of-range input rejected |
| Independent known-response oracle | PASS: positive impulse and negative floor |
| Single-sample RTL run | 1 accepted and retired in 3 cycles |
| Seeded RTL stream | 4,133 accepted and retired in 6,201 cycles |
| Documented CSV demonstration | 13 accepted and retired in 21 cycles |
| All additional RTL comparisons | 4,147; all matched the independent direct convolution |
| Existing bounded reset/stall SAT check | PASS |
| Temporal induction of reset/stall property | Base case and induction step proven at length 1 |

The comparisons are not necessarily unique inputs. The self-checks use the actual V3 module and deterministic downstream backpressure, not a Python-only simulation. The CI artifact includes `file-stream.csv` and the induction solver log.

## Proof scope and reproduction

Yosys 0.33 (git sha1 2584903a060) reported **Base case for induction length 1 proven** and **Induction step proven: SUCCESS!**. The property in `formal/pipeline_protocol.sv` checks reset masking, empty/ready state after reset, and valid plus payload stability across a stalled clock edge unless reset is asserted. The all-zero initialization is equivalent to a completed synchronous reset and a cleared monitor; the induction step establishes this safety property for arbitrary subsequent clock steps. This is not an arithmetic equivalence, ordering, liveness or FPGA timing proof. The original full arithmetic miter remains inconclusive, and no physical board measurement is claimed.

Reproduce:
```sh
make -f Makefile.de2 protocol-induction file-stream
python3 examples/run_stream.py examples/samples.txt --out build/stream.csv
```

Logs: `build/pipeline-protocol-induction.log` and `build/protocol-yosys-version.log`. Use a fresh CSV filename. The GitHub run is execution evidence from the maintainer's CI, not an independent third-party reproduction.
