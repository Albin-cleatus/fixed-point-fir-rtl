# Owner review guide

## Explain without reading the code
- Why signed 17-bit pre-adders and a 19-bit weighted sum are required.
- Why -1 shifted right by 15 remains -1, not zero.
- Why the filter is causal and sample history cannot advance during backpressure.
- Why constant multiplication in the baseline may synthesize into shifts/adders automatically.
- Why a generic cell count cannot establish Fmax, ASIC area, power or FPGA LUT count.

## Independent work
Run the regression and inspect waveform around reset/stall. Add one new directed test (e.g. a periodic Nyquist sequence after settling); show expected output and pass/fail. Then select a board/part, specify clock constraints, implement and report tool version, LUT/FF/DSP count and timing slack only after actual place-and-route. Record your contributions in the project history.

## Approval gate
Owner approved publication to a standalone repository. Full formal proof remains inconclusive and independent student contribution remains pending. Keep the original SignalSense application unchanged.
