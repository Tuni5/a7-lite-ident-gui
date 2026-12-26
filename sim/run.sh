#!/bin/sh
# GHDL simulation with a stand-in library for unisim
set -e
cd "$(dirname "$0")"
rm -rf work && mkdir work
ghdl -a --workdir=work --work=unisim unisim_fake.vhd
for f in uart_tx uart_rx dna_read xadc_onchip ring_osc ro_meas a7lite_ident; do
  ghdl -a --workdir=work -Pwork ../rtl/$f.vhd
done
ghdl -a --workdir=work -Pwork tb_ident.vhd
ghdl -e --workdir=work -Pwork tb_ident
ghdl -r --workdir=work -Pwork tb_ident --stop-time=20ms
