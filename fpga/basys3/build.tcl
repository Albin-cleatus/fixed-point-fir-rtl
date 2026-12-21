# From the repo root: vivado -mode batch -source fpga/basys3/build.tcl
set out build/basys3
file mkdir $out
# Do not leave a stale programmable bitstream after a failed rebuild.
file delete -force $out/basys3_top.bit
set source_rom fpga/vectors/golden4096.hex
if {![file isfile $source_rom]} { error "Missing golden ROM: $source_rom" }
set f [open $source_rom r]
set words [split [string trim [read $f]] "\n"]
close $f
if {[llength $words] != 4096} { error "Golden ROM must contain 4096 words" }
foreach word $words {
    if {![regexp {^[0-7][0-9a-fA-F]{8}$} [string trim $word]]} {
        error "Invalid 35-bit golden ROM word: $word"
    }
}
if {[string tolower [string trim [lindex $words 0]]] ne "200004000"} {
    error "Golden ROM is missing the expected first impulse word"
}
# Vivado read_mem supports .mem; stage the unchanged, versioned .hex contents.
set rom $out/golden4096.mem
file copy -force $source_rom $rom
set_msg_config -id {Synth 8-4445} -new_severity ERROR
read_verilog {rtl/fir4_pipeline.v fpga/common/fir_bist4096.v fpga/basys3/basys3_top.v}
read_mem $rom
read_xdc fpga/basys3/basys3.xdc
synth_design -top basys3_top -part xc7a35tcpg236-1
opt_design
place_design
route_design
report_utilization -file $out/utilization.rpt
report_timing_summary -file $out/timing.rpt
report_drc -file $out/drc.rpt
foreach type {max min} {
    set paths [get_timing_paths -max_paths 1 -delay_type $type]
    if {[llength $paths] == 0} { error "No $type timing paths; no bitstream written" }
    set slack [get_property SLACK [lindex $paths 0]]
    puts "Worst $type-delay slack: $slack ns"
    if {$slack < 0} { error "Timing failed; no bitstream written" }
}
write_bitstream -force $out/basys3_top.bit
puts "Wrote $out/basys3_top.bit"
