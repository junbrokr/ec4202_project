"""plot.py <part1.csv> <out_dir> : delay(static) vs area scatter per N + markdown tables."""
import csv, sys
from pathlib import Path
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import matplotlib.ticker

GROUP = {"rca": "#6b7280", "skip": "#d97706", "cla": "#d97706", "csel": "#d97706", "cinc": "#d97706"}
PREFIX = "#2563eb"

def main(src, out):
    out = Path(out); rows = list(csv.DictReader(open(src)))
    md = ["# Part 1 results (static timing delay, tb default 2000 random + 6 directed vectors)\n"]
    for n in ("16", "32", "64"):
        rs = [r for r in rows if r["N"] == n]
        fig, ax = plt.subplots(figsize=(7, 5), dpi=150)
        seen = {}
        for r in sorted(rs, key=lambda r: float(r["sta_delay"])):
            x, y = float(r["area"]), float(r["sta_delay"])
            ax.scatter(x, y, s=40, color=GROUP.get(r["design"], PREFIX), zorder=3)
            # same area (ks/kn, sk/hc): put the slower one's label on the left so they don't overlap
            off, ha = ((-6, 4), "right") if x in seen else ((6, 4), "left")
            seen[x] = 1
            ax.annotate(r["design"], (x, y), textcoords="offset points", xytext=off, ha=ha, fontsize=9)
        ax.set(title=f"Delay (static timing) vs area, N = {n}", xlabel="area (sum of transistor widths)",
               ylabel="delay [tau] (log scale)")
        ax.set_yscale("log")
        ax.yaxis.set_major_formatter(matplotlib.ticker.ScalarFormatter())
        ax.yaxis.set_minor_formatter(matplotlib.ticker.ScalarFormatter())
        ax.grid(alpha=0.3)
        ax.scatter([], [], color="#d97706", label="group / ripple-based")
        ax.scatter([], [], color=PREFIX, label="prefix tree")
        ax.scatter([], [], color="#6b7280", label="rca (baseline)")
        ax.legend(loc="upper right", fontsize=8)
        fig.tight_layout(); fig.savefig(out / f"delay_area_N{n}.png"); plt.close(fig)
        md += [f"\n## N = {n}\n", "| design | pass | sim delay [τ] | static delay [τ] | cells | area | energy [C·VDD²] |",
               "|---|---|---:|---:|---:|---:|---:|"]
        md += [f"| {r['design']} | {r['pass']} | {r['sim_delay']} | {r['sta_delay']} | {r['cells']} | {r['area']} | {r['energy']} |"
               for r in rs]
    (out / "part1_table.md").write_text("\n".join(md) + "\n", encoding="utf8")
    print("plots + table ->", out)

if __name__ == "__main__":
    main(*sys.argv[1:])
