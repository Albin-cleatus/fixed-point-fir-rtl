# From the repo root, board connected and powered on:
#   vivado -mode batch -source fpga/basys3/program.tcl
set bitfile build/basys3/basys3_top.bit
if {![file isfile $bitfile]} { error "No bitstream. Run build.tcl successfully first." }
open_hw_manager
connect_hw_server
open_hw_target
set devices [get_hw_devices xc7a35t*]
if {[llength $devices] != 1} { error "Expected exactly one XC7A35T JTAG device" }
set dev [lindex $devices 0]
current_hw_device $dev
set_property PROGRAM.FILE [file normalize $bitfile] $dev
program_hw_devices $dev
close_hw_manager
