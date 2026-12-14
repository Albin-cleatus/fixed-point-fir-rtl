# Internal logic is synchronous to the original DE2 50 MHz oscillator.
create_clock -name clk50 -period 20.000 [get_ports CLOCK_50]
# KEY0 is an asynchronous reset input; release is synchronized.
set_false_path -from [get_ports KEY0]
# LEDs are human-visible status, not synchronous external interfaces.
set_false_path -to [get_ports {LEDR[*] LEDG[*]}]
