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
    """Draw in the style of the lecture's sign-extension slides: dots, s / s-bar / 1 as text, a box per row,
    the previous row's NEG (= its sign s) in a stepped cell at the row's right, PP labels in blue."""
    plt.rcParams["font.family"] = ["Calibri", "DejaVu Sans"]
    rows, W = rows8(N), 2 * N
    fig, ax = plt.subplots(figsize=(7.2, 0.62 * len(rows) + 0.75), dpi=220)
    seg = lambda xs, ys: ax.plot(xs, ys, color="black", lw=0.9, solid_capstyle="butt")
    for i, r in enumerate(rows):
        y, t, b = -i, -i + 0.5, -i - 0.5
        body = [W - 1 - w for w, k in r.items() if k in ("pp", "s", "ns")]
        L, D = min(body) - 0.5, max(body) + 0.5
        for w, k in r.items():
            x = W - 1 - w
            if k == "pp":
                ax.plot(x, y, "o", color="black", ms=8.5)
            else:
                txt = {"s": "s", "neg": "s", "one": "1", "ns": r"$\overline{\mathrm{s}}$"}[k]
                ax.text(x, y - (0.06 if k == "neg" else 0), txt, ha="center", va="center", fontsize=11)
        negs = [W - 1 - w for w, k in r.items() if k == "neg"]
        if negs:  # row outline with the NEG cell stepped off to the right, like the lecture slide
            Nl, Nr = negs[0] - 0.5, negs[0] + 0.5
            seg([L, Nr], [t, t]); seg([L, L], [t, b]); seg([L, D], [b, b]); seg([D, D], [t, b])
            seg([Nl, Nl], [t, b]); seg([Nl, Nr], [b, b]); seg([Nr, Nr], [t, b])
        else:
            seg([L, D, D, L, L], [t, t, b, b, t])
        ax.text(W + 0.3, y, f"$\\mathrm{{PP}}_{{{i}}}$", ha="left", va="center", fontsize=11, color="#1a9ad6")
    for w in range(W):
        ax.text(W - 1 - w, 0.85, str(w), ha="center", fontsize=6.5, color="#9ca3af")
    ax.set_xlim(-2.6, W + 1.6); ax.set_ylim(-len(rows) + 0.35, 1.25); ax.set_aspect("equal"); ax.axis("off")
    fig.savefig(out, bbox_inches="tight"); plt.close(fig)
    print(out)


if __name__ == "__main__":
    # self-check: N = 8 has 3 rows, row 0 = 10 pp + s s s s̄, row 1 = NEG at 0, pp 3..12, s̄ 13, 1 at 14, 15
    r = rows8(8)
    assert len(r) == 3 and [k for w, k in sorted(r[0].items())][10:] == ["s", "s", "s", "ns"], r[0]
    assert r[1][0] == "neg" and r[1][13] == "ns" and r[1][14] == r[1][15] == "one" and r[2][3] == "neg"
    main(sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 8)
