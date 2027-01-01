# a7-lite-ident-gui

A quick identity and speed check for the MicroPhase A7-Lite (XC7A35T-FGG484). Plain VHDL, no CPU, plus a small Python GUI.

Why it exists: on my board the FPGA's date code, lot number and 2D code are lasered off, so the package doesn't tell me the speed grade.

<img src="docs/a7_lite.jpg" width="420" alt="MicroPhase A7-Lite from the top, with blank lasered areas on the FPGA package">

**Built and measured by [Tony Frank](https://tonyfrank.com).** I design, bring up and measure FPGA and memory boards. Got one that doesn't behave? [Write to me](https://tonyfrank.com/#contact).

## Run it

| Step | File | What it does |
|---|---|---|
| 0 | `0_jtag_ident.bat` | No bitstream needed. Reads device name, IDCODE, FUSE_DNA, FUSE_USER, FUSE_CNTL and XADC into `out\jtag_ident.txt` |
| 1 | `1_build.bat` | Vivado build for speed grade -1 (`1_build.bat 2` for -2) |
| 2 | `2_program.bat` | Loads the bitstream over JTAG (volatile) |
| 3 | `3_gui.bat` | Starts the GUI and looks for the CH340. `3_gui.bat COM7` and `3_gui.bat SIM` work too |

Cables: USB-C on "JTAG" for steps 0 and 2, USB-C on "UART" for step 3. The GUI needs `pip install pyserial`.

## What the FPGA reports

Send `?` at 115200 8N1 and you get one line back, all hex:

`$ID1 <dna:15> <fuse_user:8> <temp:3> <vccint:3> <vccaux:3> <vccbram:3> <ro0:6> … <ro5:6> <keys:1>`

- **DNA:** 57 bits from `DNA_PORT`. Compare with FUSE_DNA from step 0. The GUI also shows the reversed bit order, because I haven't checked which way round FUSE_DNA is.
- **FUSE_USER:** from `EFUSE_USR`. Non-zero means the part has been programmed before.
- **XADC:** temperature = raw × 503.975 / 4096 − 273.15 °C, voltages = raw × 3 V / 4096.
- **RO0 to RO5:** ring oscillators (1 NAND + 12 inverters in LUTs), one per clock region, measured one after the other over 2^20 cycles of 50 MHz (20.97 ms). Delay per stage = 1 / (2 × 13 × f).
- **LED1** blinks, **LED2** is on while the PC is polling.

## Limits

- The oscillators are only pinned to a clock region. Vivado picks placement and routing (see `out\ro_place.rpt`). To compare with a second board, the LUTs need fixed placement first.
- A measurement can rule out speed grade -2. It can never prove it.
- The green bands on the voltage bars (0.95 to 1.05 V and 1.71 to 1.89 V) are from memory, not checked against DS181.

## Status

- Simulated with GHDL 4.1.0 using stand-in models for the Xilinx primitives (`sim/run.sh`). Python tests in `gui/test_link.py`.
- Build reports are in `out\`, board readings from 10 Dec 2026 in `log\`.
