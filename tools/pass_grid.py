# Tile the top of each N=16 terminal capture (report/fig/pass/<d>.png: PASS line .. static timing)
# into report/fig/pass_N16.png. Crop ends at the rule just above the critical-path table.
# `python tools/pass_grid.py 2`: Part 2 captures (report/fig/pass2/<d>_<N>.png) -> pass_part2.png, cols = N 8 | 16.
import sys
from PIL import Image
import numpy as np
P2 = sys.argv[1:] == ["2"]
D = [f"{d}_{n}" for d in ("booth_naive", "booth", "booth8") for n in (8, 16)] if P2 else "rca skip cla csel cinc bk sk ks hc lf kn".split()
SRC, OUT, cols = ("pass2", "pass_part2", 2) if P2 else ("pass", "pass_N16", 2)
crops = []
for d in D:
    im = Image.open(f"report/fig/{SRC}/{d}.png").convert("RGB")
    a = np.asarray(im.convert("L")) > 110
    w = a.shape[1] // 8 * 8
    lit = a[:, :w].reshape(a.shape[0], -1, 8).any(2).mean(1) > 0.8  # dashed/double rule rows
    seps = [y for y in range(1, a.shape[0]) if lit[y] and not lit[y - 1]]
    cut = next(s for i, s in enumerate(seps) if s > 200 and (i + 1 == len(seps) or seps[i + 1] - s > 150))
    crops.append(im.crop((0, 0, im.width, cut + 4)))
cw, ch, gap = max(c.width for c in crops), max(c.height for c in crops), 12
rows = -(-len(crops) // cols)
out = Image.new("RGB", (cols * cw + (cols - 1) * gap, rows * ch + (rows - 1) * gap), "white")
for k, c in enumerate(crops):
    x, y = (k % cols) * (cw + gap), (k // cols) * (ch + gap)
    out.paste(Image.new("RGB", (cw, ch), c.getpixel((c.width - 2, 2))), (x, y))  # pad with terminal bg
    out.paste(c, (x, y))
out.save(f"report/fig/{OUT}.png")
print(out.size, [c.height for c in crops])
