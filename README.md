# Streaming FIR Accelerator | FPGA Engineering Portfolio

**Fixed-point DSP • elastic RTL pipeline • bit-exact verification • FPGA bring-up**

An independent, vendor-neutral four-tap low-pass accelerator with a reproducible optimization study and an on-chip self-test target for the original Altera DE2. Designed to demonstrate engineering tradeoffs from mathematical specification to hardware deployment. This is an educational engineering IP demonstrator, not a commercially qualified product.

[Requirements](docs/requirements.md) · [Measured baseline](docs/results.md) · [Pre-hardware CI evidence](evidence/prehardware-ci.md) · [Board bring-up](docs/de2-bringup.md) · [Hardware trial](evidence/hardware-trial.md) · [Research](docs/sources.md)

## Engineering results

| Metric | Direct (V1) | Shift-add (V2) | Elastic pipeline (V3) |
|---|---:|---:|---:|
| Input/output | 16-bit Q1.15 | same | same |
| Raw accumulator | 34 bits | same | same |
| Explicit multipliers | 4 | 0 | 0 |
| Peak sustained throughput, simulation | 1 sample/clock | 1 | 1 |
| Earliest downstream transfer | 1 clock after accept | 1 | 2 |
| Generic mapped cells, Yosys 0.33 | 779 | 475 | 534 |
| FPGA place-and-route / timing | pending | pending | pending |

**Verified baseline:** V1 and V2 passed 50,381 cycle-by-cycle oracle comparisons each and achieved a 39.02% reduction in generic mapped cell count. [Original CI evidence](https://github.com/Albin-cleatus/SignalSense/actions/runs/49225479155). This metric is not ASIC area, FPGA logic elements, Fmax, or power. Full combinational SAT equivalence timed out after 120 seconds; no formal proof is claimed.

**Historical V3 pre-hardware trial:** 1,536 correct retired samples over six transport patterns; sustained 256 outputs in 258 clocks; both repeated self-test simulations passed and deliberate fault injection was detected. 534 generic cells, a 31.45% reduction vs V1 and 12.42% increase vs V2. No clock-frequency improvement is claimed without fitted timing. The BIST wrapper is subsequently changed; historical wrapper measurements are not current qualification results. [Exact evidence and limitations](evidence/prehardware-ci.md).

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

The DE2 check additionally runs seeded V3 transport stress, a bounded reset/stall SAT check, watchdog fault injection, and an analytical frequency-response calculation. See [qualification review](docs/qualification-review.md) for scope and acceptance gates.

The optional `make formal` is a separate timeout-bounded proof attempt. Do not treat its timeout as a proof or a functional failure. `make all` includes that optional proof and can return nonzero.

| Verification layer | Evidence |
|---|---|
| Python independent convolution | Arithmetic rails, directed and seeded random cases |
| V1/V2 | Five-seed cycle-by-cycle oracle comparison |
| V3 | Six 256-sample streams plus five seeded cycle traces, stall stability, flush while full, throughput check |
| Board self-test | Generated 256-word golden ROM; raw and quantized comparisons; timeout and injected-fault detection, quiet drain before PASS |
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
| formal/ | Optional full datapath equivalence target and bounded V3 protocol check |
| fpga/ | Golden ROM, self-test harness and original DE2 constraints |
| scripts/ | Generation, comparison and guarded Quartus build |
| docs/ | Requirements, results, sources and bring-up |
| evidence/ | Hardware trial record (not fabricated results) |
| .github/workflows/ | Reproducible verification and evidence artifacts |

## Ownership and limitations

AI-assisted scaffold; owner review approved for V2 publication. Student's independent implementation and board-validation record remain pending. See [review guide](docs/review.md). No proprietary research material, commercial qualification, measured silicon PPA, FPGA timing closure, or formal equivalence claim. Report failed tests and failed timing honestly.
