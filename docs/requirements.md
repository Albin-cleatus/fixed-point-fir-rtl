# Engineering specification and acceptance matrix

Scope: a fixed-coefficient low-pass streaming DSP IP demonstrator, not a commercially qualified IP product. Design baseline remains intact. Q1.15 coefficients [1,3,3,1]/8, full 34-bit raw sum, arithmetic flooring to 16 bits. Unity DC gain ensures no overflow for legal signed samples. No live audio, adjustable coefficients, AXI/Avalon certification or asynchronous stream domain.

| ID | Requirement | Verification |
|---|---|---|
| R01 | Bit-exact raw and quantized results | Legacy oracle plus pipeline scoreboard |
| R02 | No drop/duplicate/reorder | Scoreboard counts and unexpected output check |
| R03 | Stable valid/payload while stalled | Pipeline stall assertion |
| R04 | Reset flushes both stages and sample history | Reset while full, replay golden stream |
| R05 | 1 sample/clock sustained, 2 edges acceptance-to-retirement | Unstalled 256-vector test, 258 cycles |
| R06 | On-board deterministic self-test | 4,096 ROM samples, pass/fail/timeout, sticky status |
| R07 | Detect faulty reference | Inject first-word bit fault and blocked sink in extended BIST testbench |
| R08 | 50 MHz board timing | Quartus fitted design TimeQuest setup/hold, pending |
| R09 | Repeatable build | Golden ROM consistency, CI, versioned QSF/SDC |
| R10 | Evidence traceability | Commit ID, tool versions, report hashes and hardware trial form |

Design constraints: elastic pipeline stores two in-flight samples, backpressure combinational path through two ready equations. Reset is synchronous inside core; board synchronizer handles asynchronous button release. Constant coefficients and small taps limit generality. Timing advantage is a hypothesis until compared on the same target. BIST logic/ROM overhead must not be attributed to the FIR core.

R11: stress gate requires 102,400 oracle output comparisons across 25 reset epochs, and hits on six explicitly defined event bins (source gap, output stall, full, simultaneous transfers, signed rail, prolonged stall). R12: baseline regression uses 200,000 random cycles per seed across five seeds; reported executed cycles include directed prefixes and drain. These are verification targets, not blanket code coverage or formal proof.

## Additional qualification requirements

| ID | Requirement | Verification |
|---|---|---|
| R13 | Randomized midstream reset with full-range data and stalls | Five independent cycle-level traces with exact handshakes and payload comparisons |
| R14 | Reset masks handshakes and stalls retain payload | Cycle oracle for V1/V2; eight-step SAT safety check for V3, reset at step 1 |
| R15 | Self-test detects blocked output and reference corruption | Both BIST testbenches, positive and negative controls |
| R16 | Three quiet cycles after final retirement before PASS | Both BIST designs; extended test checks completion latency and sticky status |
| R17 | Analytical filter characterization | Response script; no physical measurement claim |

## File-driven integration and induction

| ID | Requirement | Verification |
|---|---|---|
| R18 | File-driven integration with user-provided Q1.15 data | Validate input, compare every actual V3 output with independent convolution and test output stalls |
| R19 | Unbounded reset/stall safety from equivalent reset state | Temporal induction target; success requires base and induction proof, timeout is inconclusive |
| R20 | Unknown reference comparison cannot falsely pass simulation | Inject one unknown bit in each BIST ROM and check definite fail before retirement |
| R21 | Board-wrapper reset and LED states | Pin-level simulation of actual DE2 top, interrupted trial, complete trials, mismatch and watchdog controls |
| R22 | Quiet-drain check rejects unknown output-valid simulation state | Force unknown valid after last correct retirement in both BIST wrappers; require definite FAIL |
