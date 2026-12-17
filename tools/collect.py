"""collect.py <sim_dir> <out.csv> [2] : parse sim/<design>_<N>.txt reports into one CSV (part 2: multipliers at N = 8, 16)."""
import csv, re, sys
from pathlib import Path

DESIGNS = "rca skip cla csel cinc bk sk ks hc lf kn".split()
MULTS = "array booth_naive booth booth8".split()
COLS = ["design", "N", "pass", "sim_delay", "cells", "area", "sta_delay", "energy", "trans_per_op", "trans_per_cell"]
PAT = {
    "sim_delay":    r"max delay \(sim\)\s*:\s*([\d.]+)",
    "cells":        r"cells\s*:\s*(\d+)",
    "area":         r"area\s*:\s*(\d+)",
    "sta_delay":    r"in\s+->\s+out\s+([\d.]+)",
    "energy":       r"energy per operation\s*:\s*([\d.]+)",
    "trans_per_op": r"output transitions per operation\s*:\s*([\d.]+)",
    "trans_per_cell": r"output transitions per operation\s*:\s*[\d.]+\s*\(([\d.]+) per cell",
}

def parse(path):
    t = Path(path).read_text(errors="replace")
    d, n = Path(path).stem.rsplit("_", 1)
    row = {"design": d, "N": int(n),
           "pass": "PASS" if "functional errors : 0 (PASS)" in t else "FAIL"}
    for k, p in PAT.items():
        m = re.search(p, t)
        row[k] = m.group(1) if m else ""
    return row

def main(sim, out, part="1"):
    ds, ns = (DESIGNS, (16, 32, 64)) if part == "1" else (MULTS, (8, 16))
    rows = [parse(f) for d in ds for n in ns
            if (f := Path(sim) / f"{d}_{n}.txt").exists()]
    with open(out, "w", newline="") as fh:
        w = csv.DictWriter(fh, COLS); w.writeheader(); w.writerows(rows)
    print(f"{len(rows)} rows -> {out}")

if __name__ == "__main__":
    if len(sys.argv) in (3, 4):
        main(*sys.argv[1:])
    else:  # self-check against the known rca N=16 report
        r = parse(Path(__file__).parent.parent / "sim" / "rca_16.txt")
        assert [r[c] for c in COLS[:9]] == ["rca", 16, "PASS", "190.00", "64", "1296", "190.00", "463.9", "44.6"], r
        print("self-check OK")
