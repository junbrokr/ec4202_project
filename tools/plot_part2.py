"""plot_part2.py : results/part2.csv (+ part2_exp.csv) -> results/delay_area_part2.png, static delay vs area at N = 8, 16."""
import csv
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

COLOR = {"array": "#6b7280", "booth_naive": "#d97706", "booth": "#b91c1c", "booth8": "#2563eb"}
main = list(csv.DictReader(open("results/part2.csv")))
exp = list(csv.DictReader(open("results/part2_exp.csv")))
fig, axs = plt.subplots(1, 2, figsize=(9, 3.9), dpi=170)
for ax, n in zip(axs, ("8", "16")):
    for r in (r for r in main if r["N"] == n):
        x, y = float(r["area"]), float(r["sta_delay"])
        ax.scatter(x, y, s=46, color=COLOR[r["design"]], zorder=3)
        # booth_naive and booth share the delay: put naive's label below
        ax.annotate(r["design"], (x, y), textcoords="offset points", fontsize=8.5,
                    xytext=(6, -11) if r["design"] == "booth_naive" else (6, 4))
    e = sorted((r for r in exp if r["N"] == n), key=lambda r: float(r["area"]))
    ax.plot([float(r["area"]) for r in e], [float(r["sta_delay"]) for r in e], "o--", color="#b91c1c",
            mfc="white", ms=5, lw=1, label="booth + encoder copied per G selectors")
    for r in e:
        ax.annotate("G=" + r["design"].rsplit("G", 1)[1], (float(r["area"]), float(r["sta_delay"])),
                    textcoords="offset points", xytext=(4, -10), fontsize=7.5, color="#b91c1c")
    ax.set(title=f"N = {n}", xlabel="area (sum of transistor widths)", ylabel="static delay [tau]")
    ax.grid(alpha=0.3)
fig.legend(*axs[0].get_legend_handles_labels(), loc="lower center", fontsize=8, frameon=False)
for ax in axs: ax.margins(x=0.12, y=0.08)
fig.tight_layout(rect=(0, 0.06, 1, 1)); fig.savefig("results/delay_area_part2.png"); plt.close(fig)
print("results/delay_area_part2.png")
