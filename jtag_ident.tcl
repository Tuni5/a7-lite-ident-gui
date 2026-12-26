# Reads over JTAG, without a bitstream: device name, IDCODE, eFUSE registers, XADC.
# Result: out/jtag_ident.txt (short version) and out/jtag_props.txt (all properties)
file mkdir out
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
set f [open out/jtag_ident.txt w]
proc say {f s} { puts $s; puts $f $s }
say $f "Time    [clock format [clock seconds] -format {%Y-%m-%d %H:%M:%S}]"
say $f "Target  [current_hw_target]"
foreach d [get_hw_devices] {
  current_hw_device $d
  catch { refresh_hw_device $d }
  say $f "Device  $d"
  foreach p {PART IDCODE IDCODE_HEX REGISTER.IDCODE REGISTER.USERCODE
             REGISTER.EFUSE.FUSE_DNA REGISTER.EFUSE.FUSE_USER REGISTER.EFUSE.FUSE_CNTL
             REGISTER.EFUSE.FUSE_KEY REGISTER.CONFIG_STATUS} {
    if {[catch { set v [get_property $p $d] }]} { set v "(not present)" }
    say $f [format "  %-28s %s" $p $v]
  }
  set g [open out/jtag_props.txt w]
  catch { puts $g [report_property -return_string $d] }
  close $g
  catch {
    foreach p [lsort [list_property $d]] {
      if {[string match "REGISTER.EFUSE*" $p]} { say $f [format "  %-28s %s" $p [get_property $p $d]] }
    }
  }
}
catch {
  set s [lindex [get_hw_sysmons] 0]
  refresh_hw_sysmon $s
  foreach p {TEMPERATURE VCCINT VCCAUX VCCBRAM} { say $f [format "  XADC %-23s %s" $p [get_property $p $s]] }
}
close $f
close_hw_manager
