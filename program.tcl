# Loads out/a7lite_ident.bit over JTAG (volatile, until power-off)
open_hw_manager
connect_hw_server
if {[llength [get_hw_targets -quiet]] == 0} {
  puts ""
  puts "== NO JTAG CABLE FOUND =="
  puts "Vivado sees no JTAG adapter. Check:"
  puts " 1. USB-C is in the JTAG connector (not UART), it is a data cable, the board has power."
  puts " 2. Device Manager: does an FTDI device show up when you plug it in (VID_0403 PID_6014)?"
  puts " 3. If yes: the EEPROM of the FT232H is not programmed for Vivado (program_ftdi)."
  close_hw_manager
  exit 2
}
open_hw_target
set d [lindex [get_hw_devices xc7a*] 0]
current_hw_device $d
set_property PROGRAM.FILE out/a7lite_ident.bit $d
program_hw_devices $d
puts "== loaded: [get_property PART $d] =="
close_hw_manager
