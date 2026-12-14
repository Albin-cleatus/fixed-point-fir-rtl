# Engineering specification and acceptance matrix

Scope: a fixed-coefficient low-pass streaming DSP IP demonstrator, not a commercially qualified IP product. Design baseline remains intact. Q1.15 coefficients [1,3,3,1]/8, full 34-bit raw sum, arithmetic flooring to 16 bits. Unity DC gain ensures no overflow for legal signed samples. No live audio, adjustable coefficients, AXI/Avalon certification or asynchronous stream domain.

| ID | Requirement | Verification |
|---|---|---|
| R01 | Bit-exact raw and quantized results | Legacy oracle plus pipeline scoreboard |
| R02 | No drop/duplicate/reorder | Scoreboard counts and unexpected output check |
| R03 | Stable valid/payload while stalled | Pipeline stall assertion |
| R04 | Reset flushes both stages and sample history | Reset while full, replay golden stream |
| R05 | 1 sample/clock sustained, 2 edges acceptance-to-retirement | Unstalled 256-vector test, 258 cycles |
| R06 | On-board deterministic self-test | 256 ROM samples, pass/fail/timeout, sticky status |
| R07 | Detect faulty reference | Inject first-word bit fault in BIST testbench |
| R08 | 50 MHz board timing | Quartus fitted design TimeQuest setup/hold, pending |
| R09 | Repeatable build | Golden ROM consistency, CI, versioned QSF/SDC |
| R10 | Evidence traceability | Commit ID, tool versions, report hashes and hardware trial form |

Design constraints: elastic pipeline stores two in-flight samples, backpressure combinational path through two ready equations. Reset is synchronous inside core; board synchronizer handles asynchronous button release. Constant coefficients and small taps limit generality. Timing advantage is a hypothesis until compared on the same target. BIST logic/ROM overhead must not be attributed to the FIR core.

## Qualification additions
| ID | Requirement | Verification |
|---|---|---|
| R11 | Exercise distinct full-range sample streams with randomized midstream resets and backpressure | Five independent Python oracle traces; compare both handshakes and signed payload each cycle |
| R12 | Reset masks transfers; previous stalled payload remains stable unless reset intervenes | Eight-step SAT check with reset at step 1; bounded safety only |
| R13 | Watchdog causes sticky FAIL/timeout if output cannot retire | Simulation-only blocked-output negative control |
| R14 | BIST cannot declare PASS immediately after the final expected word | Three-cycle quiet drain; unexpected valid causes FAIL |
| R15 | Quantify ideal filter response and distinguish it from physical measurements | Analytical script, half-power cutoff and normalized magnitude |
