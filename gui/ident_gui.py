"""A7-Lite Ident-GUI: Chip, DNA, FUSE_USER, XADC und Ringoszillator-Karte. Aufruf: ident_gui.py [COMx|SIM]"""
import csv
import os
import sys
import time
import tkinter as tk

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ident_link as L

POLL_MS = 400
# Reihenfolge wie in build.tcl (lsort der Clock-Regionen): RO-Index -> (Spalte, Zeile)
REGION = ["X0Y0", "X0Y1", "X0Y2", "X1Y0", "X1Y1", "X1Y2"]
BG, PANEL, INK, DIM, LINE = "#12151a", "#1b2028", "#e8ecf1", "#8892a0", "#2c3440"
OK, WARN, BAD, ACC = "#3ddc97", "#ffb454", "#ff5c6c", "#5cc8ff"
MONO = ("Consolas", 11)
LUT_SLOW_PS = 124          # LUT-Laufzeit im langsamen Eck fuer -1 (aus dem Gedaechtnis, DS181 Tilo)


def load_model():
    """out/ro_model.csv aus build.tcl: Summe der Leitungslaufzeiten je Oszillator (ps)."""
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out", "ro_model.csv")
    m = {}
    try:
        with open(path, newline="") as f:
            for r in csv.DictReader(f):
                m[int(r["ro"])] = float(r["net_slow_max_ps"]) + L.STAGES * LUT_SLOW_PS
    except (OSError, KeyError, ValueError):
        return None
    return m if len(m) == L.N_RO else None


RAILS = [("VCCINT", "vccint", 0.95, 1.05, 0.85, 1.15),
         ("VCCAUX", "vccaux", 1.71, 1.89, 1.55, 2.05),
         ("VCCBRAM", "vccbram", 0.95, 1.05, 0.85, 1.15)]


def heat(dev):
    """dev = Abweichung vom Mittel in Prozent: schnell = cyan, langsam = orange."""
    t = max(-1.0, min(1.0, dev / 4.0))
    a, m, b = (0x2a, 0xb7, 0xd9), (0x2f, 0x3a, 0x48), (0xff, 0x8a, 0x3c)
    lo, hi, k = (m, b, t) if t >= 0 else (m, a, -t)
    return "#%02x%02x%02x" % tuple(int(lo[i] + (hi[i] - lo[i]) * k) for i in range(3))


class App:
    def __init__(self, root, port):
        self.root, self.port, self.board, self.n_ok = root, port, None, 0
        self.hist = []
        self.model = load_model()
        root.title("A7-Lite Ident")
        root.configure(bg=BG)
        root.resizable(False, False)
        c = self.c = tk.Canvas(root, width=1000, height=640, bg=BG, highlightthickness=0)
        c.pack()
        T = c.create_text
        T(24, 28, text="A7-LITE IDENT", fill=INK, font=("Segoe UI", 18, "bold"), anchor="w")
        T(24, 54, text="XC7A35T-FGG484 · Markierung teilweise entfernt · Speedgrade nicht belegbar",
          fill=DIM, font=("Segoe UI", 10), anchor="w")
        self.pill = c.create_rectangle(760, 16, 976, 44, fill=PANEL, outline=LINE)
        self.link = T(868, 30, text="--", fill=DIM, font=("Segoe UI", 10, "bold"))
        for x0, x1 in ((16, 330), (346, 660), (676, 984)):
            c.create_rectangle(x0, 76, x1, 596, fill=PANEL, outline=LINE)

        # --- Chip ---------------------------------------------------------
        T(32, 96, text="BAUSTEIN", fill=DIM, font=("Segoe UI", 9, "bold"), anchor="w")
        x, y, s = 58, 116, 230
        c.create_polygon(x + 14, y, x + s, y, x + s, y + s, x, y + s, x, y + 14, fill="#0b0d10", outline="#3a424e", width=2)
        c.create_polygon(x + 22, y + 8, x + s - 8, y + 8, x + s - 8, y + s - 8, x + 8, y + s - 8, x + 8, y + 22,
                         fill="#20252d", outline="#2b323c")
        c.create_oval(x + 22, y + 24, x + 30, y + 32, fill="#39414d", outline="")
        mk = "#aab3bf"
        T(x + 40, y + 46, text="AMD", fill=mk, font=("Segoe UI", 17, "bold"), anchor="w")
        T(x + 40, y + 72, text="ARTIX-7", fill=mk, font=("Segoe UI", 12, "bold"), anchor="w")
        T(x + 40, y + 96, text="XC7A35T", fill=mk, font=MONO, anchor="w")
        T(x + 40, y + 116, text="FGG484ABX26", fill=mk, font=MONO, anchor="w")
        T(x + 40, y + 146, text="D4B", fill=mk, font=MONO, anchor="w")
        for r in ((x + 142, y + 108, x + 172, y + 124), (x + 70, y + 138, x + 150, y + 154),
                  (x + 150, y + 160, x + 206, y + 212)):
            c.create_rectangle(*r, fill="#59616d", outline="#6b7481", stipple="gray50")
        T(x + 206, y + 150, text="gelöscht", fill=WARN, font=("Segoe UI", 8), anchor="e")
        c.create_line(x + 40, y + 188, x + 140, y + 188, fill=mk)
        T(x + 40, y + 202, text="TAIWAN", fill=mk, font=("Consolas", 9), anchor="w")

        def field(yy, label):
            T(32, yy, text=label, fill=DIM, font=("Segoe UI", 9, "bold"), anchor="w")
            return T(32, yy + 20, text="--", fill=INK, font=MONO, anchor="w")
        self.t_dna = field(372, "DNA (DNA_PORT, 57 BIT)")
        self.t_rev = field(420, "DNA, BITFOLGE GEDREHT")
        self.t_fuse = field(468, "FUSE_USER")
        self.b_fuse = c.create_rectangle(150, 478, 314, 500, fill=PANEL, outline=LINE)
        self.t_fb = T(232, 489, text="--", fill=DIM, font=("Segoe UI", 9, "bold"))
        T(32, 528, text="TASTEN", fill=DIM, font=("Segoe UI", 9, "bold"), anchor="w")
        self.k = [c.create_oval(110 + 70 * i, 519, 128 + 70 * i, 537, fill=BG, outline=LINE) for i in range(2)]
        for i in range(2):
            T(136 + 70 * i, 528, text="K%d" % (i + 1), fill=DIM, font=("Segoe UI", 9), anchor="w")
        T(32, 566, text="Vergleich: FUSE_DNA aus 0_jtag_ident.bat", fill=DIM, font=("Segoe UI", 9), anchor="w")

        # --- Die-Karte ----------------------------------------------------
        T(362, 96, text="RINGOSZILLATOREN JE CLOCK-REGION", fill=DIM, font=("Segoe UI", 9, "bold"), anchor="w")
        self.cell, self.c_mhz, self.c_ps = [], [], []
        for i, name in enumerate(REGION):
            col, row = int(name[1]), int(name[3])
            x0, y0 = 372 + col * 134, 116 + (2 - row) * 118
            self.cell.append(c.create_rectangle(x0, y0, x0 + 128, y0 + 112, fill="#2f3a48", outline=BG, width=2))
            T(x0 + 10, y0 + 16, text="RO%d · %s" % (i, name), fill=INK, font=("Segoe UI", 9, "bold"), anchor="w")
            self.c_ps.append(T(x0 + 64, y0 + 58, text="--", fill=INK, font=("Segoe UI", 20, "bold")))
            self.c_mhz.append(T(x0 + 64, y0 + 92, text="--", fill=INK, font=("Segoe UI", 8)))
        T(372, 482, text=("% der Modell-Laufzeit (-1, langsam) · Farbe: Abweichung"
                          if self.model else "ps je Stufe · Farbe: Abweichung vom Mittel"),
          fill=DIM, font=("Segoe UI", 9), anchor="w")
        for j in range(60):
            c.create_rectangle(372 + j * 4.4, 496, 377 + j * 4.4, 506, fill=heat(-4 + j * 8 / 59), outline="")
        T(372, 518, text="−4 % schneller", fill=DIM, font=("Segoe UI", 8), anchor="w")
        T(636, 518, text="+4 % langsamer", fill=DIM, font=("Segoe UI", 8), anchor="e")
        self.t_stat = T(372, 546, text="--", fill=INK, font=("Segoe UI", 12, "bold"), anchor="w")
        self.t_stat2 = T(372, 570, text="", fill=DIM, font=("Segoe UI", 9), anchor="w")

        # --- XADC ---------------------------------------------------------
        T(692, 96, text="XADC", fill=DIM, font=("Segoe UI", 9, "bold"), anchor="w")
        self.t_temp = T(692, 136, text="-- °C", fill=INK, font=("Segoe UI", 26, "bold"), anchor="w")
        T(968, 142, text="Chiptemperatur", fill=DIM, font=("Segoe UI", 9), anchor="e")
        self.bar, self.t_v = [], []
        for n, (name, key, lo, hi, a, b) in enumerate(RAILS):
            y0 = 186 + n * 74
            T(692, y0, text=name, fill=DIM, font=("Segoe UI", 9, "bold"), anchor="w")
            self.t_v.append(T(968, y0, text="-- V", fill=INK, font=("Consolas", 13, "bold"), anchor="e"))
            c.create_rectangle(692, y0 + 18, 968, y0 + 30, fill=BG, outline=LINE)
            f = lambda v: 692 + 276 * (v - a) / (b - a)
            c.create_rectangle(f(lo), y0 + 18, f(hi), y0 + 30, fill="#1f3a31", outline="")
            T(f(lo), y0 + 42, text="%.2f" % lo, fill=DIM, font=("Segoe UI", 8))
            T(f(hi), y0 + 42, text="%.2f" % hi, fill=DIM, font=("Segoe UI", 8))
            self.bar.append(c.create_rectangle(0, y0 + 14, 0, y0 + 34, fill=OK, outline=""))
        T(692, 420, text="MITTEL, VERLAUF", fill=DIM, font=("Segoe UI", 9, "bold"), anchor="w")
        c.create_rectangle(692, 436, 968, 566, fill=BG, outline=LINE)
        self.spark = c.create_line(692, 500, 693, 500, fill=ACC, width=2)
        self.t_sp = T(964, 578, text="", fill=DIM, font=("Segoe UI", 8), anchor="e")
        self.t_log = T(24, 618, text="", fill=DIM, font=("Segoe UI", 9), anchor="w")

        os.makedirs(os.path.join(os.path.dirname(__file__), "..", "log"), exist_ok=True)
        self.logname = os.path.abspath(os.path.join(
            os.path.dirname(__file__), "..", "log", time.strftime("ident_%Y%m%d_%H%M%S.csv")))
        self.logf = None
        self.tick()

    def log(self, d):
        if self.logf is None:
            self.logf = open(self.logname, "w", newline="")
            self.w = csv.writer(self.logf)
            self.w.writerow(["zeit", "dna", "fuse_user", "temp_c", "vccint", "vccaux", "vccbram"]
                            + ["ro%d_mhz" % i for i in range(L.N_RO)])
        self.w.writerow([time.strftime("%H:%M:%S"), d["dna_hex"], "%08X" % d["fuse_user"],
                         "%.2f" % d["temp_c"], "%.4f" % d["vccint"], "%.4f" % d["vccaux"],
                         "%.4f" % d["vccbram"]] + ["%.4f" % r["mhz"] for r in d["ro"]])
        self.logf.flush()

    def show(self, d):
        c = self.c
        c.itemconfig(self.t_dna, text=d["dna_hex"])
        c.itemconfig(self.t_rev, text=d["dna_rev_hex"])
        fu = d["fuse_user"]
        c.itemconfig(self.t_fuse, text="%08X" % fu)
        c.itemconfig(self.b_fuse, fill="#143326" if fu == 0 else "#3d1a20", outline=OK if fu == 0 else BAD)
        c.itemconfig(self.t_fb, text="leer" if fu == 0 else "PROGRAMMIERT", fill=OK if fu == 0 else BAD)
        for i, on in enumerate((d["key1"], d["key2"])):
            c.itemconfig(self.k[i], fill=ACC if on else BG)
        c.itemconfig(self.t_temp, text="%.1f °C" % d["temp_c"])
        for n, (name, key, lo, hi, a, b) in enumerate(RAILS):
            v = d[key]
            x = 692 + 276 * (min(max(v, a), b) - a) / (b - a)
            y0 = 186 + n * 74
            c.coords(self.bar[n], x - 2, y0 + 14, x + 2, y0 + 34)
            c.itemconfig(self.bar[n], fill=OK if lo <= v <= hi else BAD)
            c.itemconfig(self.t_v[n], text="%.3f V" % v)
        ok = all(r["mhz"] > 0 for r in d["ro"])
        if ok:
            if self.model:      # gemessene Umlaufzeit gegen das Vivado-Modell dieses Oszillators
                val = [100 * (1e6 / (2 * r["mhz"])) / self.model[i] for i, r in enumerate(d["ro"])]
                unit, fmt = "%", "%.1f %%"
            else:
                val = [r["ps"] for r in d["ro"]]
                unit, fmt = "ps", "%.1f"
            m = sum(val) / len(val)
            for i, r in enumerate(d["ro"]):
                c.itemconfig(self.cell[i], fill=heat(100 * (val[i] - m) / m))
                c.itemconfig(self.c_ps[i], text=fmt % val[i])
                c.itemconfig(self.c_mhz[i], text="%.2f MHz · %.0f ps" % (r["mhz"], 1e6 / (2 * r["mhz"])))
            c.itemconfig(self.t_stat, text="Mittel %.1f %s · Spanne %.1f %%" % (m, unit, 100 * (max(val) - min(val)) / m))
            c.itemconfig(self.t_stat2, text="bei %.1f °C und VCCINT %.3f V" % (d["temp_c"], d["vccint"]))
            self.hist = (self.hist + [m])[-140:]
            lo, hi = min(self.hist), max(self.hist)
            span = max(hi - lo, 0.5 if unit == "ps" else 0.1)
            pts = []
            for j, v in enumerate(self.hist):
                pts += [694 + j * 272 / 139, 560 - 118 * (v - lo) / span]
            if len(pts) >= 4:
                c.coords(self.spark, *pts)
            c.itemconfig(self.t_sp, text="%.2f bis %.2f %s" % (lo, hi, unit))
        c.itemconfig(self.t_log, text="Protokoll: " + self.logname)

    def tick(self):
        c = self.c
        try:
            if self.board is None:
                port = self.port or L.find_port()
                if port is None:
                    raise L.LinkError("kein CH340 gefunden")
                self.board = L.open_board(port)
                self.cur = port
            d = L.parse(self.board.query())
            self.n_ok += 1
            c.itemconfig(self.link, text="%s · verbunden · %d" % (self.cur, self.n_ok), fill=OK)
            c.itemconfig(self.pill, outline=OK)
            self.show(d)
            self.log(d)
        except L.LinkError as e:
            c.itemconfig(self.link, text=str(e)[:30], fill=BAD)
            c.itemconfig(self.pill, outline=BAD)
            if self.board is not None:
                self.board.close()
                self.board = None
        self.root.after(POLL_MS, self.tick)


if __name__ == "__main__":
    root = tk.Tk()
    App(root, sys.argv[1] if len(sys.argv) > 1 else None)
    root.mainloop()
