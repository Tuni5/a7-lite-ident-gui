"""Tests for ident_link: lines from the VHDL simulation, error cases, board model."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ident_link as L

# Line from sim/run.sh (window there is 2**10 clocks; only the format matters here)
d = L.parse("$ID1 0A5C3F0123456B7 00C0FFEE 9C6 555 99A 554 0007B2 0007B2 0007B2 0007B2 0007B2 0007B2 1\r\n")
assert d["dna_hex"] == "0A5C3F0123456B7" and d["fuse_user"] == 0xC0FFEE
assert abs(d["temp_c"] - 34.7) < 0.1 and abs(d["vccint"] - 1.0) < 0.001 and abs(d["vccaux"] - 1.8) < 0.001
assert d["key1"] and not d["key2"] and len(d["ro"]) == 6
assert int(format(int(d["dna_rev_hex"], 16), "057b")[::-1], 2) == d["dna"]
# 96.15 MHz with 13 stages of 400 ps each
c = int(96.1538e6 * L.GATE_S)
d = L.parse("$ID1 000000000000000 00000000 000 000 000 000 " + " ".join(["%06X" % c] * 6) + " 0")
assert abs(d["ro"][0]["ps"] - 400) < 0.1, d["ro"][0]
for bad in ["", "$ID1 1 2", "$ID2 " + "0 " * 13, "$ID1 0A5C3F0123456B7 00C0FFEE 9C6 555 99A 554 0007B2 0007B2 0007B2 0007B2 0007B2 0007BG 1"]:
    try:
        L.parse(bad); raise SystemExit("not detected: %r" % bad)
    except L.LinkError:
        pass
d = L.parse(L.open_board("SIM").query())
assert 90 < d["ro"][0]["mhz"] < 100 and d["fuse_user"] == 0
try:
    L.open_board("COM_DOES_NOT_EXIST"); raise SystemExit("missing port not detected")
except L.LinkError:
    pass
print("all tests passed")
