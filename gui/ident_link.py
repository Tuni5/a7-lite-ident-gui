"""Verbindung zum Ident-Bitstream: Abfrage '?', Antwort '$ID1 ...'. Port 'SIM' = eingebautes Modell."""
import random
import time

GATE_S = (1 << 20) / 50e6      # Messfenster 20,97 ms
STAGES = 13                    # 1 NAND + 12 Inverter
N_RO = 6


class LinkError(Exception):
    pass


def parse(line):
    """Zerlegt eine Statuszeile. Wirft LinkError bei falschem Format."""
    t = line.strip().split()
    if len(t) != 14 or t[0] != "$ID1":
        raise LinkError("unerwartete Zeile: %r" % line.strip())
    want = [15, 8, 3, 3, 3, 3] + [6] * N_RO + [1]
    if [len(x) for x in t[1:]] != want:
        raise LinkError("falsche Feldlaengen: %r" % line.strip())
    try:
        v = [int(x, 16) for x in t[1:]]
    except ValueError:
        raise LinkError("kein Hex: %r" % line.strip())
    dna = v[0]
    ro = []
    for c in v[6:6 + N_RO]:
        f = c / GATE_S
        ro.append({"count": c, "mhz": f / 1e6,
                   "ps": (1e12 / (2 * STAGES * f)) if f > 0 else 0.0})
    return {
        "dna": dna,
        "dna_hex": "%015X" % dna,
        "dna_rev_hex": "%015X" % int(format(dna, "057b")[::-1], 2),
        "fuse_user": v[1],
        "temp_c": v[2] * 503.975 / 4096 - 273.15,
        "vccint": v[3] * 3.0 / 4096,
        "vccaux": v[4] * 3.0 / 4096,
        "vccbram": v[5] * 3.0 / 4096,
        "ro": ro,
        "key1": bool(v[12] & 1),
        "key2": bool(v[12] & 2),
        "raw": line.strip(),
    }


class SimBoard:
    """Board-Modell fuer 3_gui.bat SIM."""
    def query(self):
        cnt = [int((95e6 + i * 0.8e6 + random.gauss(0, 2e4)) * GATE_S) for i in range(N_RO)]
        return "$ID1 0A5C3F0123456B7 00000000 9C6 555 99A 555 " + \
               " ".join("%06X" % c for c in cnt) + " 0"

    def close(self):
        pass


class SerialBoard:
    def __init__(self, port, timeout=0.2):
        import serial
        try:
            self.s = serial.Serial(port, 115200, timeout=timeout)
        except Exception as e:
            raise LinkError("Port %s: %s" % (port, e))

    def query(self):
        try:
            self.s.reset_input_buffer()
            self.s.write(b"?")
            line = self.s.readline().decode("ascii", "replace")
        except Exception as e:
            raise LinkError(str(e))
        if not line.endswith("\n"):
            raise LinkError("keine Antwort (Timeout)")
        return line

    def close(self):
        try:
            self.s.close()
        except Exception:
            pass


def find_port():
    """Sucht den CH340 (VID 1A86). Gibt None zurueck, wenn keiner da ist."""
    try:
        from serial.tools import list_ports
    except ImportError:
        return None
    for p in list_ports.comports():
        if p.vid == 0x1A86:
            return p.device
    return None


def open_board(port):
    return SimBoard() if port.upper() == "SIM" else SerialBoard(port)
