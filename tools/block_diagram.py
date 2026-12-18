# Draw the booth8_mult block diagram: report/fig/booth8_block.png
# usage: python tools/block_diagram.py report/fig/booth8_block.png
import sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch

INK, SUB, LINE, RED, GIVEN = "#111827", "#4b5563", "#6b7280", "#b91c1c", "#eef2f7"


def box(ax, x, y, w, h, title, lines=(), fill="#f9fafb", edge=LINE):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0,rounding_size=0.12",
                                fc=fill, ec=edge, lw=1.3))
    ax.text(x + w / 2, y + h - 0.3, title, ha="center", va="top", fontsize=8.5, weight="bold", color=INK)
    for k, t in enumerate(lines):
        ax.text(x + w / 2, y + h - 0.85 - 0.4 * k, t, ha="center", va="top", fontsize=7, color=SUB)


def arrow(ax, p, q, color=LINE, lw=1.2):
    ax.annotate("", xy=q, xytext=p, arrowprops=dict(arrowstyle="-|>", color=color, lw=lw, shrinkA=0, shrinkB=0))


def label(ax, x, y, t, color=LINE, va="bottom"):
    ax.text(x, y, t, ha="center", va=va, fontsize=6.8, color=color)


def main(out):
    fig, ax = plt.subplots(figsize=(7.4, 3.7), dpi=220)
    ax.set_xlim(0, 18.9); ax.set_ylim(0, 9.2); ax.axis("off")
    ax.text(0.6, 6.2, "x", ha="center", va="center", fontsize=9, weight="bold")
    ax.text(0.6, 2.4, "y", ha="center", va="center", fontsize=9, weight="bold")
    box(ax, 1.4, 5.0, 4.4, 2.4, "Encoder × R", ["x3i+2 … x3i−1", "→ ONE … FOUR", "NEG = x3i+2"])
    box(ax, 1.4, 1.3, 4.4, 2.2, "3Y adder (shared)", ["ks, width N + 1", "{0, y} + {y, 0}"], edge=RED)
    box(ax, 7.4, 2.3, 3.4, 4.2, "Selector", ["× R(N + 2) bits", "", "2 AOI22 + NAND2", "+ XOR2 (⊕ NEG)", "", "0, Y, 2Y, 3Y, 4Y"], edge=RED)
    box(ax, 11.6, 2.3, 3.2, 4.2, "Rows", ["R = ⌈(N+1)/3⌉", "pp at 3i", "NEG(i−1) at 3i−3", "row 0: s s s s̄", "i > 0: s̄ 1 1"])
    box(ax, 15.6, 2.3, 2.9, 4.2, "pp_reduce", ["(given)", "", "3:2 CSA tree", "R → 2 rows", "", "ks, width 2N"], fill=GIVEN, edge=RED)
    arrow(ax, (0.95, 6.2), (1.4, 6.2))
    arrow(ax, (0.95, 2.4), (1.4, 2.4), color=RED, lw=1.6)
    arrow(ax, (5.8, 5.8), (7.4, 5.5)); label(ax, 6.6, 5.45, "ONE…FOUR", va="top")
    ax.plot([4.6, 4.6, 13.2], [7.4, 7.9, 7.9], color=LINE, lw=1.2); arrow(ax, (13.2, 7.9), (13.2, 6.5))
    label(ax, 8.9, 7.98, "NEG (= sign s) to the row and to the next row")
    arrow(ax, (5.8, 2.4), (7.4, 3.0), color=RED, lw=1.6); label(ax, 6.3, 2.3, "3Y", RED, va="top")
    ax.plot([1.15, 1.15, 6.9, 6.9], [2.4, 0.75, 0.75, 4.2], color=LINE, lw=1.2); arrow(ax, (6.9, 4.2), (7.4, 4.2))
    label(ax, 3.6, 0.62, "Y, 2Y, 4Y = wire shifts", va="top")
    arrow(ax, (10.8, 4.4), (11.6, 4.4), color=RED, lw=1.6); label(ax, 11.2, 4.5, "pp", RED)
    arrow(ax, (14.8, 4.4), (15.6, 4.4), color=RED, lw=1.6); label(ax, 15.2, 4.5, "rows", RED)
    arrow(ax, (17.05, 2.3), (17.05, 1.3), color=RED, lw=1.6)
    ax.text(17.05, 1.05, "p [2N−1:0]", ha="center", va="top", fontsize=8.5, weight="bold")
    ax.plot([], [], color=RED, lw=1.6, label="critical path: y → 3Y → THREE selector → CSA tree → ks")
    ax.legend(loc="upper center", bbox_to_anchor=(0.5, 1.0), frameon=False, fontsize=7)
    fig.savefig(out, bbox_inches="tight"); plt.close(fig)
    print(out)


if __name__ == "__main__":
    main(sys.argv[1])
