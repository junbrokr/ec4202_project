# Draw the README figures as SVG: docs/img/overview.svg, flow.svg, delay_N64.svg.
# usage: python tools/readme_figs.py   (reads results/part1.csv)
import csv

GROUP, PREFIX, BASE, INK, SUB, LINE = "#c2410c", "#1d4ed8", "#4b5563", "#111827", "#374151", "#6b7280"
FONT = 'font-family="Segoe UI,Helvetica,Arial,sans-serif"'
ARROW = ('<defs><marker id="a" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" '
         f'orient="auto"><path d="M0,0L10,5L0,10z" fill="{LINE}"/></marker></defs>')
FAMILY = {d: "group" for d in ("skip", "cla", "csel", "cinc")} | {d: "prefix" for d in ("ks", "sk", "bk", "hc", "lf", "kn")} | {"rca": "baseline"}
COLOR = {"group": GROUP, "prefix": PREFIX, "baseline": BASE}


def svg(w, h, body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" {FONT}>'
            f'<rect width="100%" height="100%" fill="#fff"/>{ARROW}\n' + "\n".join(body) + "\n</svg>\n")


def box(x, y, w, h, title, lines=(), stroke=LINE, fill="#f9fafb", size=15):
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="10" fill="{fill}" stroke="{stroke}" stroke-width="1.5"/>',
           f'<text x="{x + w / 2}" y="{y + 26}" font-size="{size}" font-weight="600" text-anchor="middle" fill="{INK}">{title}</text>']
    for k, t in enumerate(lines):
        out.append(f'<text x="{x + w / 2}" y="{y + 48 + 19 * k}" font-size="13" text-anchor="middle" fill="{SUB}">{t}</text>')
    return out


def arrow(x1, y1, x2, y2):
    return f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{LINE}" stroke-width="1.5" marker-end="url(#a)"/>'


def overview():
    b = box(20, 95, 150, 90, "입력", ["a, b: N bit", "cin: 1 bit"])
    b += [arrow(172, 140, 208, 140)]
    b += box(210, 20, 400, 240, "내가 만든 adder netlist (Verilog)", ["lib/cells.v의 cell만 연결: INV, NAND2, AOI21, XOR2, MAJI, MUX2I …"])
    b += box(230, 90, 175, 75, "group adder 4종", ["skip  cla  csel  cinc"], stroke=GROUP, fill="#fff7ed", size=14)
    b += box(415, 90, 175, 75, "prefix adder 6종", ["ks  sk  bk  hc  lf  kn"], stroke=PREFIX, fill="#eff6ff", size=14)
    b += box(230, 175, 360, 65, "기준: ripple-carry rca (제공됨)", ["N = 16, 32, 64에서 같은 testbench로 비교"], stroke=BASE, size=14)
    b += [arrow(612, 140, 648, 140)]
    b += box(650, 20, 320, 240, "kit simulator 측정", [])
    for k, (t, s) in enumerate((("기능", "random 2000 + directed 6 → PASS"), ("delay", "logical effort d = gh + p  [τ]"),
                                ("area", "transistor width 합"), ("energy", "연산당 switching  [C V²]"))):
        y = 60 + 48 * k
        b += [f'<text x="668" y="{y + 18}" font-size="14" font-weight="600" fill="{INK}">{t}</text>',
              f'<text x="740" y="{y + 18}" font-size="13" fill="{SUB}">{s}</text>']
    return svg(990, 280, b)


def flow():
    steps = [("1 환경", "check.sh"), ("2-6 구현", "adder 10종"), ("7 sweep", "N = 16/32/64"), ("8 분석", "static vs sim"), ("9 보고서", "PDF + src.zip")]
    b = []
    for k, (t, s) in enumerate(steps):
        x = 30 + 180 * k
        b += box(x, 30, 150, 64, t, [s], stroke="#15803d", fill="#f0fdf4")
        b.append(f'<text x="{x + 150 - 12}" y="{30 + 20}" font-size="12" font-weight="700" text-anchor="end" fill="#15803d">완료</text>')
        if k:
            b.append(arrow(x - 28, 62, x - 3, 62))
    return svg(930, 120, b)


def delay_chart(rows):
    rows = sorted(rows, key=lambda r: float(r["sta_delay"]))
    left, top, bw, rh = 120, 54, 640, 30
    vmax = 1000
    b = [f'<text x="20" y="28" font-size="17" font-weight="600" fill="{INK}">N = 64 static delay [τ] (짧을수록 빠름)</text>']
    for k, (fam, label) in enumerate((("prefix", "prefix"), ("group", "group"), ("baseline", "baseline"))):
        x = 560 + 120 * k
        b += [f'<rect x="{x}" y="15" width="14" height="14" fill="{COLOR[fam]}"/>',
              f'<text x="{x + 20}" y="27" font-size="13" fill="{SUB}">{label}</text>']
    for t in range(0, vmax + 1, 200):
        x = left + bw * t / vmax
        b += [f'<line x1="{x}" y1="{top - 6}" x2="{x}" y2="{top + rh * len(rows)}" stroke="#e5e7eb"/>',
              f'<text x="{x}" y="{top + rh * len(rows) + 18}" font-size="12" text-anchor="middle" fill="{SUB}">{t}</text>']
    for k, r in enumerate(rows):
        y, d, fam = top + rh * k, r["design"], FAMILY[r["design"]]
        v, w = float(r["sta_delay"]), bw * float(r["sta_delay"]) / vmax
        b += [f'<text x="{left - 10}" y="{y + 19}" font-size="14" text-anchor="end" fill="{INK}">{d}</text>',
              f'<text x="{left - 52}" y="{y + 19}" font-size="11" text-anchor="end" fill="{COLOR[fam]}">{fam}</text>',
              f'<rect x="{left}" y="{y + 6}" width="{w:.1f}" height="18" rx="3" fill="{COLOR[fam]}"/>']
        note = f"{v:g}"
        if d == "skip":  # static path is false; the observed worst case is far shorter
            b.append(f'<rect x="{left}" y="{y + 6}" width="{bw * float(r["sim_delay"]) / vmax:.1f}" height="18" rx="3" fill="#fdba74"/>')
            note += f' (false path, 관측 {float(r["sim_delay"]):g})'
        b.append(f'<text x="{left + w + 6}" y="{y + 19}" font-size="13" fill="{INK}">{note}</text>')
    return svg(960, top + rh * len(rows) + 34, b)


rows = [r for r in csv.DictReader(open("results/part1.csv", encoding="utf8")) if r["N"] == "64"]
assert len(rows) == 11 and all(r["pass"] == "PASS" for r in rows)
for name, text in (("overview", overview()), ("flow", flow()), ("delay_N64", delay_chart(rows))):
    open(f"docs/img/{name}.svg", "w", encoding="utf8").write(text)
print("docs/img: overview.svg flow.svg delay_N64.svg")
