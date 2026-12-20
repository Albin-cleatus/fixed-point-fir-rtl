# Maintenance roadmap

This is a small educational reference, not a commercial product roadmap. The following work items are open; no completion date or external adoption is claimed.

| Priority | Work | Acceptance criterion |
|---|---|---|
| Near term | Independently reproduce in a fresh Linux/WSL environment | Record revision, tool versions, commands and actual outcomes; use the file-driven integration example with independently chosen inputs; fix reproducible setup problems |
| Near term | Physical DE2 validation | Verify original EP2C35F672C6 device and pin assignments, obtain fitter and TimeQuest reports, perform the 4,096-vector BIST with correct LED state and record evidence |
| Follow-up | Explore a tractable full arithmetic equivalence proof | Record proof scope, assumptions, solver version and definitive result or timeout; do not conflate the existing bounded protocol check with equivalence |
| Follow-up | Evaluate portable targets | Provide board-specific constraints and verified fit/timing; keep the common RTL vendor-neutral |
| Follow-up | Improve integration and regression coverage | Add targeted examples and directed tests when real integration problems are found |

The [requirements matrix](requirements.md), [qualification review](qualification-review.md) and [hardware trial record](../evidence/hardware-trial.md) define the current verification limits.
