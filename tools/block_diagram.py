# Draw the booth8_mult block diagram in the style of the lecture's "Booth Hardware" slide
# (light-blue rounded blocks with blue names, black wires, buffer triangles on control lines).
# usage: python tools/block_diagram.py report/fig/booth8_block.png
import sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, Polygon

plt.rcParams["font.family"] = ["Calibri", "DejaVu Sans"]
BLUE_EDGE, BLUE_TXT, INK, SUB, RED = "#5ab4e5", "#1a9ad6", "#111111", "#555555", "#c0392b"


def block(ax, x, y, w, h, name, lines=(), given=False):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0,rounding_size=0.3",
                                fc="#f3f8fc" if given else "white", ec=BLUE_EDGE, lw=1.1))
    ax.text(x + 0.25, y + 0.3, name, ha="left", va="bottom", fontsize=9, color=BLUE_TXT)
    for k, t in enumerate(lines):
        ax.text(x + w / 2, y + h - 0.55 - 0.5 * k, t, ha="center", va="top", fontsize=8, color=SUB)


def wire(ax, xs, ys, color=INK, lw=0.9, arrow=True):
    ax.plot(xs, ys, color=color, lw=lw, solid_capstyle="butt")
    if arrow:
        ax.annotate("", xy=(xs[-1], ys[-1]), xytext=(xs[-2], ys[-2]),
                    arrowprops=dict(arrowstyle="-|>", color=color, lw=lw, shrinkA=0, shrinkB=0, mutation_scale=8))


def buf(ax, x, y, s=0.22):  # buffer triangle pointing right, like the encoder outputs on the slide
    ax.add_patch(Polygon([(x - s, y + s), (x - s, y - s), (x + s, y)], closed=True, fc="white", ec=INK, lw=0.9, zorder=3))


def lab(ax, x, y, t, ha="left", va="bottom", color=INK, size=9):
    ax.text(x, y, t, ha=ha, va=va, fontsize=size, color=color)


def main(out):
    fig, ax = plt.subplots(figsize=(7.4, 3.9), dpi=220)
    ax.set_xlim(0, 21); ax.set_ylim(-0.8, 12.2); ax.set_aspect("equal"); ax.axis("off")
    # Booth encoder, one per row
    block(ax, 1.8, 3.0, 4.6, 5.8, "Booth Encoder", ["3 XOR2, 3 XNOR2", "3 NOR2, 1 NOR3"])
    for k, t in enumerate((r"$x_{3i-1}$", r"$x_{3i}$", r"$x_{3i+1}$", r"$x_{3i+2}$")):
        y = 8.2 - 0.6 * k
        lab(ax, 1.55, y, t, ha="right", va="center"); wire(ax, [1.6, 1.8], [y, y], arrow=False)
    ax.text(4.1, 2.3, "⋮", ha="center", va="center", fontsize=14, color=SUB)
    for name, y in (("ONE", 7.8), ("TWO", 7.0), ("THREE", 6.2), ("FOUR", 5.4), ("NEG", 3.8)):
        wire(ax, [6.4, 9.8], [y, y], arrow=False); buf(ax, 7.3, y)
        lab(ax, 7.7, y + 0.08, rf"$\mathrm{{{name}}}_i$", size=8.5)
    # 3Y adder (shared) and the Y input, top
    block(ax, 11.4, 9.6, 3.9, 1.5, "3Y = Y + 2Y (ks)")
    lab(ax, 10.6, 11.45, r"0, $Y_{N-1:0}$", ha="center", va="bottom")
    wire(ax, [10.6, 10.6], [11.4, 8.8]); wire(ax, [10.6, 11.4], [10.35, 10.35], color=RED, lw=1.4)
    wire(ax, [13.6, 13.6], [9.6, 8.8], color=RED, lw=1.4); lab(ax, 13.45, 8.9, r"$3Y_{N+1:0}$", ha="right", size=8.5, color=RED)
    # Booth selector, one per bit
    block(ax, 9.8, 2.0, 4.6, 6.8, "Booth Selector",
          ["", "<<1, <<2 → 2Y, 4Y", "", "2 AOI22", "+ NAND2", "+ XOR2 (⊕ NEG)", "", "j = 0 … N+1"])
    wire(ax, [12.1, 12.1, 15.4], [2.0, 1.2, 1.2], color=RED, lw=1.4)
    lab(ax, 12.25, 1.3, r"$PP_{i,\,N+1:0}$", size=8.5, color=RED)
    # NEG also goes to the row assembly (sign bits and the next row's LSB)
    wire(ax, [9.2, 9.2, 15.0, 15.0, 15.4], [3.8, 0.0, 0.0, 3.6, 3.6])
    # Row assembly (bottom right) feeds pp_reduce (top right)
    block(ax, 15.4, 0.6, 5.2, 4.8, "Row assembly",
          ["R = ⌈(N+1)/3⌉ rows", "PP at weight 3i", r"$\mathrm{NEG}_i$ → row i+1", "at weight 3i", "sign: s̄ s s s / 1 1 s̄"])
    block(ax, 15.4, 6.2, 5.2, 3.4, "pp_reduce (given)", ["3:2 CSA tree", "+ ks, width 2N"], given=True)
    wire(ax, [18.0, 18.0], [5.4, 6.2], color=RED, lw=1.4)
    wire(ax, [18.0, 18.0], [9.6, 10.4], color=RED, lw=1.4); lab(ax, 18.15, 10.1, r"$P_{2N-1:0}$", size=9)
    lab(ax, 10.5, -0.35, "red: static timing critical path at N = 16 (Y → 3Y → THREE selector → CSA tree → ks)",
        ha="center", va="top", size=8, color=RED)
    fig.savefig(out, bbox_inches="tight"); plt.close(fig)
    print(out)


if __name__ == "__main__":
    main(sys.argv[1])
