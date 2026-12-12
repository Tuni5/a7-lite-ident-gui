## MicroPhase A7-Lite (XC7A35T-FGG484). Pins: Schaltplan A7-LITE_R11, Referenzhandbuch und
## LiteX-Plattform microphase_a7_lite stimmen ueberein (10.12.2026).
set_property -dict {PACKAGE_PIN J19 IOSTANDARD LVCMOS33} [get_ports clk50]
create_clock -name clk50 -period 20.000 [get_ports clk50]

## USB-UART (CH340E): FPGA sendet auf V2, empfaengt auf U2
set_property -dict {PACKAGE_PIN V2 IOSTANDARD LVCMOS33} [get_ports uart_tx]
set_property -dict {PACKAGE_PIN U2 IOSTANDARD LVCMOS33} [get_ports uart_rx]

## Tasten K1, K2: 10 k nach 3V3, Taste nach GND (gedrueckt = 0)
set_property -dict {PACKAGE_PIN AA1 IOSTANDARD LVCMOS33} [get_ports {key_n[0]}]
set_property -dict {PACKAGE_PIN W1  IOSTANDARD LVCMOS33} [get_ports {key_n[1]}]

## LEDs D6 (LED1), D5 (LED2): laut Schaltplan von 3V3 ueber 1 k, also 0 = an (am Board pruefen)
set_property -dict {PACKAGE_PIN M18 IOSTANDARD LVCMOS33} [get_ports {led_n[0]}]
set_property -dict {PACKAGE_PIN N18 IOSTANDARD LVCMOS33} [get_ports {led_n[1]}]

set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]

## Tasten und UART sind asynchron
set_false_path -from [get_ports {key_n[*] uart_rx}]
set_false_path -to   [get_ports {uart_tx led_n[*]}]
