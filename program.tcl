# Laedt out/a7lite_ident.bit ueber JTAG (fluechtig, bis zum Ausschalten)
open_hw_manager
connect_hw_server
if {[llength [get_hw_targets -quiet]] == 0} {
  puts ""
  puts "== KEIN JTAG-KABEL GEFUNDEN =="
  puts "Vivado sieht keinen JTAG-Adapter. Pruefen:"
  puts " 1. USB-C steckt an der Buchse JTAG (nicht UART), Datenkabel, Board hat Strom."
  puts " 2. Geraete-Manager: taucht beim Einstecken ein FTDI-Geraet auf (VID_0403 PID_6014)?"
  puts " 3. Wenn ja: Das EEPROM des FT232H ist nicht fuer Vivado beschrieben (program_ftdi)."
  close_hw_manager
  exit 2
}
open_hw_target
set d [lindex [get_hw_devices xc7a*] 0]
current_hw_device $d
set_property PROGRAM.FILE out/a7lite_ident.bit $d
program_hw_devices $d
puts "== geladen: [get_property PART $d] =="
close_hw_manager
