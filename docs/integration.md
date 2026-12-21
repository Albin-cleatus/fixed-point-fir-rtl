# Integrating the streaming FIR

The reusable core is [`rtl/fir4_pipeline.v`](../rtl/fir4_pipeline.v). It implements a fixed four-tap binomial smoothing filter with two elastic stages and a single clock domain. It does not require FPGA vendor primitives.

| Port | Direction | Meaning |
|---|---|---|
| clk | Input | Rising-edge clock |
| rst | Input | Active-high synchronous reset; masks both handshakes while asserted |
| in_valid | Input | Source offers a sample |
| in_ready | Output | Core can accept a sample |
| in_sample | Input | Signed 16-bit Q1.15 sample |
| out_valid | Output | Core offers a result |
| out_ready | Input | Sink accepts a result |
| out_sample | Output | Signed 16-bit Q1.15 result, arithmetic floor |
| out_raw | Output | Signed 34-bit accumulator before right shift |

A transfer occurs only on a rising clock edge when the relevant valid and ready signals are both asserted. Hold input valid and payload stable until the core accepts them; assert output ready when the receiver can accept the result. The core holds its output payload during downstream stalls and advances filter history only when an input transfer occurs. Reset discards in-flight samples and clears filter history. Under continuous readiness, the earliest output retirement is two edges after input acceptance and sustained throughput is one result per clock.

The four fixed coefficients are `[4096, 12288, 12288, 4096]` in Q1.15. The output is `out_raw >>> 15` truncated to the signed 16-bit result; this is arithmetic flooring, not rounding. The raw value is the integer dot product of the signed input samples and quantized coefficients. No floating point or external DSP IP is required.

## Runnable example

```sh
make -f Makefile.de2 example
```

The self-checking [streaming impulse example](../examples/streaming_impulse_tb.sv) sends the signed Q1.15 sequence `[16384, 0, 0, 0, 0]` (a half-scale impulse) into a ready sink and checks each output. With zero initial history the expected quantized values are:

| Accepted sample index | Expected raw | Expected Q1.15 integer |
|---:|---:|---:|
| 0 | 67108864 | 2048 |
| 1 | 201326592 | 6144 |
| 2 | 201326592 | 6144 |
| 3 | 67108864 | 2048 |
| 4 | 0 | 0 |

It is a minimal integration example, not a substitute for the full seeded, stall/reset and BIST tests. Use `make -f Makefile.de2 check` for those tests. The underlying interface is custom ready/valid, not certified AXI-Stream or Avalon-ST. Add a wrapper and independent verification when implementing other protocols or clock-domain crossings.

## User sample streams

The file-driven example simulates the real `fir4_pipeline` core with deterministic output backpressure. Provide a UTF-8 text file (with or without a byte-order mark) with one signed decimal Q1.15 integer per line (range -32768 to 32767). Use ASCII decimal digits with an optional leading sign. Blank lines and comments beginning with `#` are allowed. The input must have between 1 and 1,000,000 samples. No floating-point conversion or hardware programming is performed. By default, each input produces exactly one output. To emit the three remaining convolution samples, pass `--flush-tail`; this appends three zero inputs to the simulated stream without changing the source file. The maximum original input size with this option is 999,997 samples.

```sh
sudo apt-get install -y python3 iverilog
python3 examples/run_stream.py examples/samples.txt --out build/stream.csv
python3 examples/run_stream.py examples/samples.txt --out build/full-response.csv --flush-tail
```

The CSV columns are `index,input_q15,raw,output_q15`. Index is the accepted-sample number, not a clock cycle. The testbench checks stall stability, completion and absence of extra outputs. Python independently computes the dot product for each accepted sample, starting from zero history, and compares every raw and quantized output. A mismatch or tool error exits nonzero without creating a result CSV. An existing output path is rejected before simulation, and exclusive file creation prevents overwriting a path created in the meantime.

Run `make -f Makefile.de2 file-stream` for input validation, known-response, seeded actual-RTL and command-line CSV export tests. The GitHub DE2 workflow also uploads the demonstration CSV; the same commands can be run without a DE2 board. This example does not establish FPGA timing or physical throughput.
