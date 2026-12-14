# Maintenance qualification review — 14 December 2026

Base revision: baa71fa96e97ae3b73092d88d3c07e91796374db. Original review revision. Integration base: 094f0404997869e87e714e60a17b4f3b6d7b26b4. Owner approved merge; integration CI required.

## Findings and disposition

The original review baseline had passing RTL regression and DE2 pre-hardware CI, but V3 used the same 256 sample values in six transport patterns. The BIST watchdog was not exercised by deliberate fault injection, and the self-test declared completion immediately after the last expected retirement. The full arithmetic SAT proof remains inconclusive.

This change expands V3 testing to five independently seeded streams with directed full-pipeline reset, arithmetic rails, randomized stalls, and midstream reset. The scoreboard compares expected readiness, valid, and both output payloads cycle by cycle. A separate eight-step SAT target checks reset and stalled-output stability on the actual core. These checks do not prove arbitrary-length arithmetic equivalence or eventual progress under an indefinitely blocked receiver.

Both the original and active 4,096-word BIST wrappers now verify a three-cycle quiet drain and has a simulation-only blocked-output negative control. The normal FPGA top does not enable fault parameters. The core arithmetic and pipeline registers are unchanged. Historical synthesis results are retained as historical evidence, not as new board measurements.

## Filter quality and product scope

The fixed binomial response is |cos(pi f/fs)|^3, with unity DC gain, Nyquist null and 1.5 accepted-sample group delay. The analytical half-power cutoff is obtained from acos(2^(-1/6))/pi; run scripts/filter_response.py to reproduce it. This is a smoothing filter, not a general-purpose programmable or sharp-cutoff FIR. Quantization floors rather than rounds. No adaptive coefficients, clock-domain crossing or certified bus interface are implemented.

## Acceptance criteria

- All baseline regression and generic synthesis checks remain passing.
- Five seeded V3 stress traces complete without mismatches.
- Eight-step protocol SAT returns success; timeout is not proof.
- BIST passes correct ROM, detects corrupt reference and blocked output, and retains terminal status after reset/retest.
- Golden ROM stays byte-identical.
- Physical DE2 compile, pin review, fitted timing, hardware self-test and actual resource reporting remain separate approval gates.

Run `make -f Makefile.de2 check` and `make regression synth`. CI is the authoritative execution evidence for this proposed revision. No changes to licensed ownership, target hardware, fixed filter coefficients, or the original architecture's interface are proposed.

## Integration with concurrent scale-up

Main advanced during review. Retained its 1,000,381-cycle V1/V2 regression, 102,400-output V3 campaign, six event bins, compressed 4,096-word ROM, extended fault controls and memory-preserving synthesis flow. The approved additional cycle-level test is named `cycle-stress` to avoid replacing the existing `stress` target. Added quiet drain to the active 4,096-word BIST, with its own completion latency and sticky-status checks. The original PR's 2,378-cell full 256-word wrapper metric is historical, not the new extended ROM synthesis result. See [scale-up evidence](../evidence/verification-scaleup.md) and [PR #3](https://github.com/Albin-cleatus/fixed-point-fir-rtl/pull/3) for separate execution evidence.
