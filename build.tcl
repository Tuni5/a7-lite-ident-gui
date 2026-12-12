# Build ohne Projekt:  vivado -mode batch -source build.tcl [-tclargs <speedgrade>]
# Standard ist Speedgrade -1 (der Grad des Bausteins ist nicht belegbar).
set sg 1
if {[llength $argv] > 0} { set sg [lindex $argv 0] }
set part "xc7a35tfgg484-$sg"
set top  a7lite_ident
file mkdir out
puts "== Build fuer $part =="

read_vhdl [glob rtl/*.vhd]
read_xdc  constr/a7lite.xdc
synth_design -top $top -part $part -flatten_hierarchy none

# Ringoszillatoren: Schleifen sind gewollt
catch { set_property ALLOW_COMBINATORIAL_LOOPS TRUE [get_nets -hier -filter {NAME =~ *u_osc/chain*}] }
catch { set_property SEVERITY {Warning} [get_drc_checks LUTLP-1] }

# Je Oszillator (mit Zaehler) eine Clock-Region
set crs [lsort [get_property NAME [get_clock_regions]]]
puts "Clock-Regionen: $crs"
for {set i 0} {$i < 6} {incr i} {
  set cr [lindex $crs [expr {$i % [llength $crs]}]]
  create_pblock pb_ro$i
  add_cells_to_pblock [get_pblocks pb_ro$i] [get_cells "g_ro\[$i\].u_ro"]
  resize_pblock [get_pblocks pb_ro$i] -add "CLOCKREGION_$cr:CLOCKREGION_$cr"
}

opt_design
place_design
route_design

report_timing_summary -file out/timing.rpt
report_utilization    -file out/util.rpt
report_io             -file out/io.rpt
report_drc            -file out/drc.rpt
write_checkpoint -force out/$top.dcp

# Lage und Modell-Laufzeiten der Ringoszillatoren (Laufzeiten: ungetestete Abfrage)
set f [open out/ro_place.rpt w]
puts $f "Part $part"
for {set i 0} {$i < 6} {incr i} {
  puts $f "--- RO$i"
  foreach c [lsort -dictionary [get_cells -hier -filter "NAME =~ g_ro\[$i\].u_ro/u_osc/* && IS_PRIMITIVE"]] {
    puts $f [format "%-40s %-16s %s" $c [get_property LOC $c] [get_property BEL $c]]
  }
  catch {
    foreach n [lsort -dictionary [get_nets -hier -filter "NAME =~ g_ro\[$i\].u_ro/u_osc/chain*"]] {
      foreach d [get_net_delays -of_objects $n] {
        puts $f [format "  net %-36s slow_max %s  fast_min %s" $n \
          [get_property SLOW_MAX $d] [get_property FAST_MIN $d]]
      }
    }
  }
}
close $f

# Modell je Oszillator: Summe der Leitungslaufzeiten im Ring (ps) fuer die GUI
set g [open out/ro_model.csv w]
puts $g "ro,net_slow_max_ps,net_fast_min_ps"
for {set i 0} {$i < 6} {incr i} {
  catch {
    set ss 0; set sf 0
    for {set k 0} {$k <= 12} {incr k} {
      set net [get_nets "g_ro\[$i\].u_ro/u_osc/chain\[$k\]"]
      if {$k < 12} {
        set pin [get_pins "g_ro\[$i\].u_ro/u_osc/g_inv\[[expr {$k + 1}]\].u_lut/I0"]
      } else {
        set pin [get_pins "g_ro\[$i\].u_ro/u_osc/u_nand/I1"]
      }
      set d [lindex [get_net_delays -of_objects $net -to $pin] 0]
      set ss [expr {$ss + [get_property SLOW_MAX $d]}]
      set sf [expr {$sf + [get_property FAST_MIN $d]}]
    }
    puts $g "$i,$ss,$sf"
  }
}
close $g

write_bitstream -force out/$top.bit
puts "== fertig: out/$top.bit =="
