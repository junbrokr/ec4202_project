# Build report/<name>.docx from the small markdown dialect in report/part1_report_<lang>.md.
#   #, ##, ###   title / headings      @meta a | b    subtitle line
#   ![cap](path|width_in)              figure + numbered caption
#   @table cap + "| ..." rows          table (first row = header)
#   @csv N cap                         results table from results/part1.csv
# usage: python tools/build_report.py report/part1_report_en.md report/part1_report_en.docx
import csv, re, sys, os
from docx import Document
from docx.shared import Pt, Inches, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.oxml.ns import qn
from docx.oxml import OxmlElement

src, out = sys.argv[1], sys.argv[2]
base = os.path.dirname(src)
ko = "_ko" in src
FIG, TAB = ("그림", "표") if ko else ("Figure", "Table")
EA = "맑은 고딕"

doc = Document()
sec = doc.sections[0]
sec.page_width, sec.page_height = Inches(8.27), Inches(11.69)  # A4
for m in ("left_margin", "right_margin", "top_margin", "bottom_margin"):
    setattr(sec, m, Inches(1))

def fonts(style_or_run, name="Calibri"):
    style_or_run.font.name = name
    rpr = style_or_run.element.get_or_add_rPr()
    rf = rpr.find(qn("w:rFonts"))
    if rf is None:
        rf = OxmlElement("w:rFonts"); rpr.append(rf)
    rf.set(qn("w:eastAsia"), EA)

st = doc.styles["Normal"]; fonts(st); st.font.size = Pt(11)
st.paragraph_format.space_after = Pt(6); st.paragraph_format.line_spacing = 1.15
ppr = st.element.get_or_add_pPr()
for tag in ("w:autoSpaceDE", "w:autoSpaceDN"):  # no extra gap between Korean and Latin ("group에서", not "group 에서")
    e = OxmlElement(tag); e.set(qn("w:val"), "0")
    sp = ppr.find(qn("w:spacing"))  # schema order: autoSpace* before spacing
    sp.addprevious(e) if sp is not None else ppr.append(e)
for name, size, before in (("Title", 20, 0), ("Heading 1", 14, 16), ("Heading 2", 12, 10)):
    s = doc.styles[name]; fonts(s); s.font.size = Pt(size); s.font.bold = True
    s.font.color.rgb = RGBColor(0x1F, 0x2A, 0x44)
    s.paragraph_format.space_before = Pt(before); s.paragraph_format.space_after = Pt(6)
    s.paragraph_format.keep_with_next = True

# inline: `code`, x_{sub}, x_sub, x^(sup), x^sup, log2 -> log with subscript 2
TOK = re.compile(r"(`[^`]+`|_\{[^}]+\}|_[A-Za-z0-9]+|\^\([^)]+\)|\^[A-Za-z0-9]+|(?<=log)2)")
def add_runs(p, text, size=None, bold=False):
    for part in TOK.split(text):
        if not part:
            continue
        if part.startswith("`"):
            r = p.add_run(part[1:-1]); fonts(r, "Consolas"); r.font.size = Pt((size or 11) - 1)
        elif part.startswith("_"):
            r = p.add_run(part[1:].strip("{}")); r.font.subscript = True
        elif part.startswith("^"):
            r = p.add_run(part[1:].strip("()") if part[1] == "(" else part[1:]); r.font.superscript = True
        elif part == "2" and p.text.endswith("log"):
            r = p.add_run("2"); r.font.subscript = True
        else:
            r = p.add_run(part)
        if size: r.font.size = Pt(size)
        r.bold = bold

def shade(cell, hex_):
    tcpr = cell._tc.get_or_add_tcPr()
    sh = OxmlElement("w:shd"); sh.set(qn("w:val"), "clear"); sh.set(qn("w:color"), "auto"); sh.set(qn("w:fill"), hex_)
    tcpr.append(sh)

def caption(text, n, kind):
    p = doc.add_paragraph(); p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after = Pt(10)
    if kind == TAB:
        p.paragraph_format.keep_with_next = True; p.paragraph_format.space_after = Pt(4)
    body = re.sub(r"^(Table|표) \d+\.\s*", "", text)
    r = p.add_run(f"{kind} {n}. "); r.bold = True; r.font.size = Pt(9.5)
    add_runs(p, body, size=9.5)

def table(rows):
    t = doc.add_table(rows=len(rows), cols=len(rows[0])); t.style = "Table Grid"
    t.alignment = WD_TABLE_ALIGNMENT.CENTER; t.autofit = False
    # column width ~ longest cell text, capped so one long column cannot squeeze the rest
    need = [min(max(len(r[j]) for r in rows), 40) + 4 for j in range(len(rows[0]))]
    widths = [Inches(6.27 * n / sum(need)) for n in need]
    for i, row in enumerate(rows):
        t.rows[i]._tr.get_or_add_trPr().append(OxmlElement("w:cantSplit"))
        for j, val in enumerate(row):
            c = t.cell(i, j); c.text = ""; c.width = widths[j]
            p = c.paragraphs[0]; p.paragraph_format.space_after = Pt(0)
            p.paragraph_format.keep_with_next = i < len(rows) - 1  # keep the table on one page
            p.alignment = WD_ALIGN_PARAGRAPH.LEFT if j == 0 else WD_ALIGN_PARAGRAPH.CENTER
            add_runs(p, val, size=9, bold=(i == 0))
            if i == 0: shade(c, "E3E8F0")
    doc.add_paragraph().paragraph_format.space_after = Pt(2)

def csv_rows(n):
    hdr = (["설계", "static delay (τ)", "sim delay (τ)", "cells", "area", "energy (C·VDD²)"] if ko else
           ["design", "static delay (τ)", "sim delay (τ)", "cells", "area", "energy (C·VDD²)"])
    rows = [hdr]
    for r in csv.DictReader(open(os.path.join(base, "../results/part1.csv"), encoding="utf8")):
        if r["N"] == n:
            assert r["pass"] == "PASS"
            rows.append([r["design"], f'{float(r["sta_delay"]):.2f}', f'{float(r["sim_delay"]):.2f}',
                         r["cells"], r["area"], f'{float(r["energy"]):.1f}'])
    return rows

lines = open(src, encoding="utf8").read().splitlines()
nfig = ntab = 0
i = 0
while i < len(lines):
    ln = lines[i].rstrip()
    if not ln:
        pass
    elif ln.startswith("# "):
        doc.add_paragraph(ln[2:], style="Title")
    elif ln.startswith("@meta"):
        p = doc.add_paragraph(); r = p.add_run(ln[6:].replace(" | ", "   ·   ")); r.font.size = Pt(11)
        r.font.color.rgb = RGBColor(0x55, 0x5F, 0x6D)
    elif ln.startswith("## "):
        doc.add_paragraph(ln[3:], style="Heading 1")
    elif ln.startswith("### "):
        doc.add_paragraph(ln[4:], style="Heading 2")
    elif ln.startswith("!["):
        m = re.match(r"!\[(.*)\]\((.+)\|([\d.]+)\)", ln)
        p = doc.add_paragraph(); p.alignment = WD_ALIGN_PARAGRAPH.CENTER; p.paragraph_format.keep_with_next = True
        p.add_run().add_picture(os.path.join(base, m.group(2)), width=Inches(float(m.group(3))))
        nfig += 1; caption(m.group(1), nfig, FIG)
    elif ln.startswith("@table"):
        ntab += 1; caption(ln[7:], ntab, TAB)
        rows = []
        while i + 1 < len(lines) and lines[i + 1].startswith("|"):
            i += 1; rows.append([c.strip() for c in lines[i].strip().strip("|").split("|")])
        table(rows)
    elif ln.startswith("@csv"):
        _, n, cap = ln.split(" ", 2)
        ntab += 1; caption(cap, ntab, TAB); table(csv_rows(n))
    else:
        add_runs(doc.add_paragraph(), ln)
    i += 1

doc.save(out)
print(out, "figures", nfig, "tables", ntab)
