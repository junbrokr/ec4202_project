# Render the PASS header of sim/<d>_16.txt for all 11 designs into one figure.
import sys
from PIL import Image, ImageDraw, ImageFont
D = "rca skip cla csel cinc bk sk ks hc lf kn".split()
font = ImageFont.truetype("C:/Windows/Fonts/consola.ttf", 18)
bold = ImageFont.truetype("C:/Windows/Fonts/consolab.ttf", 18)
blocks = []
for d in D:
    lines = open(f"sim/{d}_16.txt", encoding="utf8").read().splitlines()
    body = [l.rstrip() for l in lines[1:4]]
    assert "0 (PASS)" in body[1], d
    blocks.append((f"sim/{d}_16.txt", body))
W, LH, PAD = 640, 26, 14
BH = LH * 4 + PAD * 2
cols, rows = 2, (len(blocks) + 1) // 2
img = Image.new("RGB", (cols * W + 30, rows * (BH + 12) + 18), "white")
dr = ImageDraw.Draw(img)
for n, (title, body) in enumerate(blocks):
    x, y = 10 + (n % 2) * (W + 10), 10 + (n // 2) * (BH + 12)
    dr.rectangle([x, y, x + W, y + BH], fill="#1e1e1e")
    dr.text((x + PAD, y + PAD), title, font=bold, fill="#9cdcfe")
    for j, l in enumerate(body):
        col = "#6adc6a" if "PASS" in l else "#d4d4d4"
        dr.text((x + PAD, y + PAD + LH * (j + 1)), l, font=font, fill=col)
img.save(sys.argv[1])
