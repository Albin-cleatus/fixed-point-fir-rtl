# Contributing

This project is a small, maintainable reference implementation for learning fixed-point streaming DSP, bit-exact RTL verification and FPGA bring-up. Independent reproduction, portability fixes, and clear failure reports are useful contributions.

## Get started

From the repository root on Linux or WSL:

```sh
sudo apt-get update
sudo apt-get install -y python3 make iverilog yosys
git clone https://github.com/Albin-cleatus/fixed-point-fir-rtl.git
cd fixed-point-fir-rtl
make -f Makefile.de2 example
make test COUNT=300
```

The example checks five impulse-response outputs against exact signed raw and Q1.15 values. The short regression checks the baseline V1/V2 datapaths. No FPGA, proprietary simulator or application account is needed.

## Before submitting changes

1. Open an issue describing a reproducible defect or scoped feature before substantial design changes.
2. Fork the repository and create a branch from `main`.
3. Preserve the signed fixed-point arithmetic and ready/valid contract; explain intentional changes to either.
4. Run `make regression synth` and `make -f Makefile.de2 check`. For documentation-only changes, check links and commands. Report the command, tool version and result; document failures or timeouts instead of suppressing them.
5. Add a directed regression case for behavioral fixes. Keep generated vectors reproducible, and do not commit local build outputs or proprietary files.
6. Open a pull request identifying affected requirements, tests, and limitations. Submit only work you have the right to contribute under the repository's [MIT license](LICENSE); retain any applicable third-party notices.

## Review and scope

The primary maintainer is [Albin Cleatus](https://github.com/Albin-cleatus). Pull requests are reviewed against the [requirements](docs/requirements.md), CI results and evidence. This is a best-effort educational project, not a supported commercial hardware product. Review schedules and future features are not guaranteed.

Useful work is tracked in the [roadmap](docs/roadmap.md) and [issues](https://github.com/Albin-cleatus/fixed-point-fir-rtl/issues). Do not report board-level success without board, commit, tool, pin and timing evidence.
