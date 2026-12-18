"""dot_diagram.py <out.png> [N] : partial-product rows of booth8_mult (radix-8, sign-extension trick), same rules as the .v."""
import sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt


def rows8(N):
    """list of rows; each row is {weight: kind}, kind in pp / neg / s / ns / one. Bits >= 2N are dropped."""
    W, R = 2 * N, (N + 3) // 3
    out = []
    for i in range(R):
        r = {}
        for w in range(W):
            if 3 * i <= w <= 3 * i + N + 1: r[w] = "pp"
            elif i > 0 and w == 3 * i - 3: r[w] = "neg"
            elif i == R - 1: continue                       # top row: x[3R-1] = 0, never negative
            elif i == 0 and N + 2 <= w <= N + 4: r[w] = "s"
            elif i == 0 and w == N + 5: r[w] = "ns"
            elif i > 0 and w == 3 * i + N + 2: r[w] = "ns"
            elif i > 0 and w in (3 * i + N + 3, 3 * i + N + 4): r[w] = "one"
        out.append(r)
    return out


def main(out, N=8):
    rows, W = rows8(N), 2 * N
    fig, ax = plt.subplots(figsize=(7.2, 0.62 * len(rows) + 1.3), dpi=200)
    style = {"pp": dict(marker="o", color="#111827", ms=11),
             "neg": dict(marker="s", color="#b91c1c", ms=10, mfc="#fee2e2"),
             "s": dict(marker="o", color="#b91c1c", ms=11, mfc="white", mew=1.8),
             "ns": dict(marker="o", color="#b91c1c", ms=11, mfc="#b91c1c")}
    for y, r in enumerate(rows):
        for w, k in r.items():
            x = W - 1 - w
            if k == "one":
                ax.text(x, -y, "1", ha="center", va="center", fontsize=12, color="#b91c1c", weight="bold")
            else:
                ax.plot(x, -y, ls="none", **style[k])
        ax.text(-1.3, -y, f"row {y}", ha="right", va="center", fontsize=9)
    for w in range(W):
        ax.text(W - 1 - w, 0.85, str(w), ha="center", fontsize=7, color="#6b7280")
    lab = [("pp", "selected bit of 0, ±Y, ±2Y, ±3Y, ±4Y (⊕NEG)"), ("neg", "NEG of the previous row (+1 at its LSB)"),
           ("s", "sign s"), ("ns", "inverted sign s̄")]
    for k, t in lab:
        ax.plot([], [], ls="none", label=t, **style[k])
    ax.plot([], [], ls="none", marker="$1$", color="#b91c1c", ms=9, label="constant 1")
    ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.04), ncol=2, fontsize=7.5, frameon=False, columnspacing=2.5, handletextpad=0.6, labelspacing=1.0, markerscale=0.7)
    ax.set_xlim(-4.2, W - 0.4); ax.set_ylim(-len(rows) + 0.4, 1.3); ax.axis("off")
    fig.tight_layout(); fig.savefig(out, bbox_inches="tight"); plt.close(fig)
    print(out)


if __name__ == "__main__":
    # self-check: N = 8 has 3 rows, row 0 = 10 pp + s s s s̄, row 1 = NEG at 0, pp 3..12, s̄ 13, 1 at 14, 15
    r = rows8(8)
    assert len(r) == 3 and [k for w, k in sorted(r[0].items())][10:] == ["s", "s", "s", "ns"], r[0]
    assert r[1][0] == "neg" and r[1][13] == "ns" and r[1][14] == r[1][15] == "one" and r[2][3] == "neg"
    main(sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 8)
