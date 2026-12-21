# Streaming FIR Accelerator — open-source fixed-point RTL

**Fixed-point DSP • elastic RTL pipeline • bit-exact verification • FPGA bring-up**

[![MIT License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE) [![RTL regression](https://github.com/Albin-cleatus/fixed-point-fir-rtl/actions/workflows/rtl.yml/badge.svg?branch=main)](https://github.com/Albin-cleatus/fixed-point-fir-rtl/actions/workflows/rtl.yml) [![DE2 verification](https://github.com/Albin-cleatus/fixed-point-fir-rtl/actions/workflows/de2-review.yml/badge.svg?branch=main)](https://github.com/Albin-cleatus/fixed-point-fir-rtl/actions/workflows/de2-review.yml)

An MIT-licensed, vendor-neutral four-tap low-pass accelerator, independent Python reference model and self-checking verification suite. It is intended for students, educators and FPGA developers learning fixed-point DSP, signed arithmetic, streaming backpressure and reproducible RTL synthesis. The Altera DE2 and Digilent Basys 3 self-tests provide paths to hardware validation, not completed physical trials. This is an educational reference implementation, not a commercially qualified product.

## Quick start (simulation, no FPGA required)

```sh
sudo apt-get update
sudo apt-get install -y python3 make iverilog yosys
git clone https://github.com/Albin-cleatus/fixed-point-fir-rtl.git
cd fixed-point-fir-rtl
make -f Makefile.de2 example
make test COUNT=300
```

The example target runs a five-output, bit-exact streaming impulse test. The short regression tests the original V1/V2 implementations against a Python oracle. The [integration guide](docs/integration.md) explains the ports, transfer timing, fixed-point representation and expected values. For your own data, put signed decimal Q1.15 integers (one per line) in a text file and run:

```sh
python3 examples/run_stream.py examples/samples.txt --out build/stream.csv
```

The harness simulates the actual V3 RTL with output stalls, independently checks every retired result against direct convolution, and writes a CSV only after all comparisons agree. Use a fresh output filename; existing files are not overwritten. Only Python 3 and Icarus Verilog are needed for this example; no board or third-party Python packages. See [user-sample integration](docs/integration.md#user-sample-streams). Run the full verification and synthesis suite below before making design claims.

[Contributing](CONTRIBUTING.md) · [Maintenance roadmap](docs/roadmap.md) · [Issue tracker](https://github.com/Albin-cleatus/fixed-point-fir-rtl/issues) · [License](LICENSE)

[Requirements](docs/requirements.md) · [Measured baseline](docs/results.md) · [Pre-hardware CI evidence](evidence/prehardware-ci.md) · [DE2 bring-up](docs/de2-bringup.md) · [Basys 3 bring-up](docs/basys3-bringup.md) · [Hardware trial](evidence/hardware-trial.md) · [Research](docs/sources.md)

## Engineering results

| Metric | Direct (V1) | Shift-add (V2) | Elastic pipeline (V3) |
|---|---:|---:|---:|
| Input/output | 16-bit Q1.15 | same | same |
| Raw accumulator | 34 bits | same | same |
| Explicit multipliers | 4 | 0 | 0 |
| Peak sustained throughput, simulation | 1 sample/clock | 1 | 1 |
| Earliest downstream transfer | 1 clock after accept | 1 | 2 |
| Generic mapped cells, Yosys 0.33 (current local revision) | 780 | 476 | 534 |
| FPGA place-and-route / timing | pending | pending | pending |

**Verified baseline:** V1 and V2 passed 50,381 cycle-by-cycle oracle comparisons each and achieved a 39.02% reduction in generic mapped cell count. [Original CI evidence](https://github.com/Albin-cleatus/SignalSense/actions/runs/49225479155). This metric is not ASIC area, FPGA logic elements, Fmax, or power. Full combinational SAT equivalence timed out after 120 seconds; no formal proof is claimed.

**Verified V3 pre-hardware trial:** 1,536 correct retired samples over six transport patterns; sustained 256 outputs in 258 clocks; both repeated self-test simulations passed and deliberate fault injection was detected. 534 generic cells, a 31.45% reduction vs V1 and 12.42% increase vs V2. No clock-frequency improvement is claimed without fitted timing. [Exact evidence and limitations](evidence/prehardware-ci.md).

## Expanded verification campaign

The verification-scaleup revision retains the measured V1/V2/V3 datapaths and expands tests rather than changing historical results. **Executed and passed:** 1,000,381 baseline clock cycles per architecture (five seeds); 102,400 pipeline output comparisons over 25 separately seeded reset epochs; all six defined event coverage bins; two 4,096-vector BIST simulation trials, including successful mismatch and watchdog negative controls. [Expanded verification evidence and CI logs](evidence/verification-scaleup.md). The new board ROM uses 35 bits per word (16-bit sample plus 19-bit exact weighted sum), or 143,360 logical bits; the omitted 12 low raw bits are always zero. Synchronous ROM read and one transaction at a time avoid a large dual-port combinational ROM. FPGA fit and timing remain pending. No code-coverage percentage or full formal equivalence claimed.

## Reset and self-test hardening

V1 and V2 now mask output valid during active reset, matching V3. All three cores discard pending output at the reset edge and prevent a false transfer when reset and sink ready coincide. The two BIST implementations also reject an indeterminate data comparison and require a definite idle output-valid signal during the quiet drain in four-state simulation. [Reproduction and verification results](docs/results.md#reset-and-bist-hardening).

## Architecture

```mermaid
flowchart LR
    IN["16-bit input + valid"] --> H["Accepted-sample history"]
    H --> A["Stage 1: symmetric 17-bit pre-adders"]
    A --> B["Stage 2: 19-bit shift-add and sign extension"]
    B --> O["34-bit raw / 16-bit Q1.15 output"]
    O -. ready .-> B
    B -. ready .-> A
    A -. ready .-> IN
```

Transfer function: H(z)=(1+z^-1)^3/8. Coefficients in Q1.15: [4096,12288,12288,4096]. Unity DC gain; zero Nyquist gain; group delay 1.5 accepted samples. Pre-add a=x0+x3 and b=x1+x2, compute raw=(a+b+2b)<<12. Output uses arithmetic floor (raw>>>15), not round-to-nearest. Signed widths are deliberate; all legal input combinations fit the output. Fixed coefficients and four taps are scope constraints.

V3 splits the arithmetic across two independently stallable registers. The history advances only on an input handshake; a downstream stall retains valid and both payloads. Reset flushes both stages and history. There is a two-stage combinational ready chain; this is a custom streaming interface, not certified AXI or Avalon-ST IP.

## Filter response and application limits

The ideal unquantized response is $|H(f)|=|\cos(\pi f/f_s)|^3$, with a half-power cutoff near 0.15008 times the sample rate. Here the sample rate is the rate of uniformly spaced accepted input samples, not necessarily the FPGA clock rate. The following values are analytical, not measured hardware data.

| Normalized frequency f/fs | Magnitude | Gain (dB) |
|---:|---:|---:|
| 0.00 | 1.000000 | 0.00 |
| 0.10 | 0.860239 | -1.31 |
| 0.20 | 0.529508 | -5.52 |
| 0.25 | 0.353553 | -9.03 |
| 0.40 | 0.029508 | -30.60 |
| 0.50 | 0.000000 | −∞ |

This four-tap binomial filter smooths low-frequency content but is not a sharp anti-aliasing filter. Verify the required stopband attenuation before applying it to a decimation problem. Fixed-point output flooring adds quantization error; the table describes the ideal linear response before that output quantization.

Reproduce the analytical values with `python3 scripts/filter_response.py`.

## Reproduce on Linux

```bash
sudo apt update
sudo apt install -y python3 make iverilog yosys gtkwave
make regression
make synth
make -f Makefile.de2 check
make wave
gtkwave build/fir4.vcd
```

The optional `make formal` is a separate timeout-bounded proof attempt. Do not treat its timeout as a proof or a functional failure. `make all` includes that optional proof and can return nonzero.

| Verification layer | Evidence |
|---|---|
| Python independent convolution | Arithmetic rails, directed and seeded random cases |
| V1/V2 | Five-seed cycle-by-cycle oracle comparison |
| V3 | Original six streams plus 25 seeded stress epochs; stall stability, flush while full, throughput and six event bins |
| Board self-test | Generated 4,096-word compressed golden ROM; raw/quantized comparisons; fault and watchdog negative controls; [board wrapper reset and LEDs](docs/results.md#board-wrapper-simulation) |
| Generic synthesis | Core and complete BIST top netlists; separate from FPGA fitter metrics |
| Physical board | Pending actual hardware access; see trial checklist |

## DE2 demonstration

```mermaid
flowchart LR
    ROM["Independent golden ROM"] --> SRC["Streaming source"]
    SRC --> DUT["Elastic FIR V3"]
    DUT --> CMP["Raw + scaled scoreboard"]
    ROM --> CMP
    CMP --> LED["PASS / FAIL / count"]
    WD["Watchdog"] --> LED
```

Original DE2 target only: EP2C35F672C6, 50 MHz, Quartus II 13.0sp1. The DE2-115/DE2-70 are different targets. Confirm the actual board marking and official pin table first. See [bring-up guide](docs/de2-bringup.md) for a guarded build, JTAG-only programming, LEDs, reset and timing evidence. No bitstream or board measurement has been produced yet.

## Repository map

| Path | Purpose |
|---|---|
| rtl/ | Direct, shift-add and pipelined architectures |
| model/ | Independent software oracle |
| tb/ | Self-checking tests and fault controls |
| formal/ | Optional full datapath equivalence attempt and protocol safety checks |
| examples/ | Minimal self-checking streaming integration example |
| fpga/ | Golden ROM, self-test harness and original DE2 constraints |
| scripts/ | Generation, comparison and guarded Quartus build |
| docs/ | Requirements, results, sources and bring-up |
| evidence/ | Hardware trial record (not fabricated results) |
| .github/workflows/ | Reproducible verification and evidence artifacts |

## Ownership and limitations

Primary maintainer: [Albin Cleatus](https://github.com/Albin-cleatus). The original design, verification scaffold and documentation were developed with AI assistance; owner review approved V2/V3 publication. See [provenance](NOTICE.md) and [contributing](CONTRIBUTING.md). Student's independent implementation and board-validation record remain pending. See [review guide](docs/review.md). No proprietary research material, commercial qualification, measured silicon PPA, FPGA timing closure, or formal equivalence claim. Report failed tests and failed timing honestly.

## Qualification follow-up

The expanded campaign is retained. Additional cycle-level oracle checks exercise randomized midstream resets, including resets with both pipeline stages occupied. An eight-step bounded SAT check verifies reset and stalled-output safety; a separate temporal induction target proved that same safety property from the reset-equivalent zero register state. [Executed proof and file-stream evidence](evidence/stream-integration.md). Both the original 256-word self-test and the active 4,096-word DE2 self-test require a quiet drain before reporting PASS. The latter retains its compressed synchronous ROM and watchdog. See [qualification review](docs/qualification-review.md) and run `make -f Makefile.de2 check`. The bounded protocol check is not a full arithmetic proof. Physical board qualification remains pending.

## License

Original repository material is provided under the [MIT License](LICENSE). Toolchains, external references and vendor material retain their own terms; see [NOTICE.md](NOTICE.md).

## Basys 3

The Digilent Basys 3 port targets the XC7A35T-1CPG236C at a 100 MHz requested clock. It reuses the exact same 4,096-vector BIST and FIR datapath as the original DE2 port. Use `make -f Makefile.de2 basys3-top basys3-synth` for the wrapper regression and open-source Artix-7 mapping; see [bring-up and LED acceptance criteria](docs/basys3-bringup.md). Vivado implementation, timing closure and a physical board trial remain pending. The shared BIST now rejects an all-zero/unloaded ROM via its known first impulse sample.
