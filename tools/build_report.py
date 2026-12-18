# Build report/<name>.docx from the small markdown dialect in report/part1_report_<lang>.md,
# styled like a LaTeX article (serif, centered title, numbered sections, booktabs tables, italic math).
#   #, ##, ###   title (" | " breaks the line) / headings      @meta a | b | c   lines under the title
#   ![cap](path|width_in)              figure + numbered caption
#   @table cap + "| ..." rows          table (first row = header)
#   @csv N cap                         results table from results/part1.csv
# usage: python tools/build_report.py report/part1_report_en.md report/part1_report_en.docx
import csv, re, sys, os, datetime
from docx import Document
from docx.shared import Pt, Inches
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.oxml.ns import qn
from docx.oxml import OxmlElement

src, out = sys.argv[1], sys.argv[2]
base = os.path.dirname(src)
ko = "_ko" in src
FIG, TAB = ("그림", "표") if ko else ("Figure", "Table")
SERIF, EA, MONO = "Times New Roman", "바탕", "Courier New"

doc = Document()
cp, now = doc.core_properties, datetime.datetime.now(datetime.timezone.utc)  # replace python-docx default author/comment/2013 dates
cp.author = cp.last_modified_by = "박준형"
cp.comments, cp.title, cp.created, cp.modified, cp.revision = "", "EC4202 Term Project", now, now, 1
sec = doc.sections[0]
sec.page_width, sec.page_height = Inches(8.27), Inches(11.69)  # A4
sec.left_margin = sec.right_margin = Inches(1.2)
sec.top_margin, sec.bottom_margin = Inches(1.1), Inches(1.1)
TEXT_W = 8.27 - 2.4

def fonts(obj, name=SERIF):
    obj.font.name = name
    rpr = obj.element.get_or_add_rPr()
    rf = rpr.find(qn("w:rFonts"))
    if rf is None:
        rf = OxmlElement("w:rFonts"); rpr.append(rf)
    rf.set(qn("w:eastAsia"), EA)
    for a in ("w:asciiTheme", "w:hAnsiTheme", "w:eastAsiaTheme", "w:cstheme"):  # heading styles default to theme (sans) fonts
        rf.attrib.pop(qn(a), None)

st = doc.styles["Normal"]; fonts(st); st.font.size = Pt(11)
pf = st.paragraph_format
pf.space_before = Pt(0); pf.space_after = Pt(0); pf.line_spacing = 1.2
pf.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
ppr = st.element.get_or_add_pPr()
# autoSpace off: no extra gap between Korean and Latin ("group에서", not "group 에서").
# (wordWrap off was tried: it also splits English words mid-word, so justify gaps are the lesser evil.)
for tag in ("w:autoSpaceDE", "w:autoSpaceDN"):
    e = OxmlElement(tag); e.set(qn("w:val"), "0")
    sp = ppr.find(qn("w:spacing"))  # schema order: autoSpace* before spacing
    sp.addprevious(e) if sp is not None else ppr.append(e)
for name, size, before, after in (("Heading 1", 14, 18, 8), ("Heading 2", 12, 12, 6)):
    s = doc.styles[name]; fonts(s); s.font.size = Pt(size); s.font.bold = True; s.font.italic = False
    s.font.color.rgb = None
    s.paragraph_format.space_before = Pt(before); s.paragraph_format.space_after = Pt(after)
    s.paragraph_format.keep_with_next = True; s.paragraph_format.alignment = WD_ALIGN_PARAGRAPH.LEFT

# page number, centered (LaTeX \pagestyle{plain})
fp = sec.footer.paragraphs[0]; fp.alignment = WD_ALIGN_PARAGRAPH.CENTER
for kind, text in (("begin", None), (None, "PAGE"), ("end", None)):
    r = fp.add_run()
    if kind:
        e = OxmlElement("w:fldChar"); e.set(qn("w:fldCharType"), kind)
    else:
        e = OxmlElement("w:instrText"); e.set(qn("xml:space"), "preserve"); e.text = text
    r._r.append(e)

# inline tokens: `code`, sub/superscripts, log2, gh, and single-letter math variables (italic, LaTeX style)
SKIP_EN = {"a", "A", "I"}  # English words, italic only when followed by _ / digit / " ="
TOK = re.compile(r"(`[^`]+`|_\{[^}]+\}|_[A-Za-z0-9]+|\^\{(?:[^{}]|\{[^}]*\})+\}|\^\([^)]+\)|\^[A-Za-z0-9]+|(?<![A-Za-z])log2|(?<![A-Za-z])gh(?![A-Za-z])"
                 r"|(?<![A-Za-z0-9_\[])[A-Za-z](?:\d+(?![\d.]))?(?![A-Za-z0-9\]]))")

def add_runs(p, text, size=None, bold=False):
    pos = 0
    for part in TOK.split(text):
        pos += len(part)
        if not part:
            continue
        runs = []
        if part.startswith("`"):
            r = p.add_run(part[1:-1]); fonts(r, MONO); r.font.size = Pt((size or 11) - 1); runs = [r]
        elif part.startswith("_"):
            r = p.add_run(part[1:].strip("{}")); r.font.subscript = True; runs = [r]
        elif part.startswith("^{"):  # ^{N+2}, ^{q_i}: subscripts inside become smaller superscript text
            for k, seg in enumerate(re.split(r"_\{?([^}_\s]+)\}?", part[2:-1])):
                if seg:
                    r = p.add_run(seg); r.font.superscript = True
                    if k % 2: r.font.size = Pt((size or 11) - 3)
                    runs.append(r)
        elif part.startswith("^"):
            r = p.add_run(part[2:-1] if part[1] == "(" else part[1:]); r.font.superscript = True
            r.italic = part[1:].isalpha(); runs = [r]
        elif part == "log2":
            a = p.add_run("log"); b = p.add_run("2"); b.font.subscript = True; runs = [a, b]
        elif part == "gh":
            r = p.add_run("gh"); r.italic = True; runs = [r]
        elif re.fullmatch(r"[A-Za-z]\d*", part):
            rest = text[pos:]
            if not ko and part in SKIP_EN and not re.match(r"\s*=|_", rest):
                runs = [p.add_run(part)]
            else:
                r = p.add_run(part[0]); r.italic = True; runs = [r]
                if len(part) > 1:
                    s = p.add_run(part[1:]); s.font.subscript = True; runs.append(s)
        else:
            runs = [p.add_run(part)]
        for r in runs:
            if size: r.font.size = Pt(size)
            if bold: r.bold = True

def border(el, tag, sides):
    b = OxmlElement(tag)
    for side, sz in sides.items():
        e = OxmlElement(f"w:{side}"); e.set(qn("w:val"), "single" if sz else "nil")
        if sz: e.set(qn("w:sz"), str(sz)); e.set(qn("w:color"), "000000"); e.set(qn("w:space"), "0")
        b.append(e)
    el.append(b)

def caption(text, n, kind, above):
    p = doc.add_paragraph(); p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(4 if above else 6)
    p.paragraph_format.space_after = Pt(6 if above else 14)
    p.paragraph_format.keep_with_next = above
    body = re.sub(r"^(Table|표|Figure|그림) \d+\.\s*", "", text).rstrip(".")
    add_runs(p, f"{kind} {n}: " + body, size=10)

def table(rows):
    t = doc.add_table(rows=len(rows), cols=len(rows[0]))
    t.alignment = WD_TABLE_ALIGNMENT.CENTER; t.autofit = False
    tblpr = t._tbl.tblPr  # booktabs: top/bottom rules only, no verticals
    border(tblpr, "w:tblBorders", {"top": 12, "left": 0, "bottom": 12, "right": 0, "insideH": 0, "insideV": 0})
    # monospace code and Hangul are wider than serif Latin text
    ln = lambda v: len(v) * 1.5 if v.startswith("`") and v.endswith("`") else sum(2 if ord(ch) >= 0x1100 else 1 for ch in v)
    need = [min(max(ln(r[j]) for r in rows), 40) + 4 for j in range(len(rows[0]))]
    widths = [Inches(TEXT_W * n / sum(need)) for n in need]
    for i, row in enumerate(rows):
        t.rows[i]._tr.get_or_add_trPr().append(OxmlElement("w:cantSplit"))
        for j, val in enumerate(row):
            c = t.cell(i, j); c.text = ""; c.width = widths[j]
            if i == 0:  # \midrule under the header
                border(c._tc.get_or_add_tcPr(), "w:tcBorders", {"bottom": 6})
            p = c.paragraphs[0]
            p.paragraph_format.space_before = Pt(2); p.paragraph_format.space_after = Pt(2)
            p.paragraph_format.keep_with_next = i < len(rows) - 1
            p.alignment = WD_ALIGN_PARAGRAPH.LEFT if j == 0 else WD_ALIGN_PARAGRAPH.CENTER
            add_runs(p, val, size=10 if len(rows[0]) < 9 else 9)
    gap = doc.add_paragraph(); gap.paragraph_format.space_after = Pt(10)

def csv_rows(n):
    hdr = ["설계" if ko else "design", "static delay (τ)", "sim delay (τ)", "cells", "area", "energy (C V_{DD}^2)"]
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
        p = doc.add_paragraph(); p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.space_before = Pt(36); p.paragraph_format.space_after = Pt(18)
        for k, part in enumerate(ln[2:].split(" | ")):  # " | " in the title = line break
            if k: r.add_break()
            r = p.add_run(part); r.font.size = Pt(17)
    elif ln.startswith("@meta"):
        for k, item in enumerate(ln[6:].split(" | ") + [datetime.date.today().strftime("%B %-d, %Y" if os.name != "nt" else "%B %#d, %Y")]):
            p = doc.add_paragraph(); p.alignment = WD_ALIGN_PARAGRAPH.CENTER
            p.paragraph_format.space_after = Pt(4 if k < 3 else 30)
            r = p.add_run(item); r.font.size = Pt(12 if k == 0 else 11)
    elif ln.startswith("## ") or ln.startswith("### "):
        lvl = 1 if ln.startswith("## ") else 2
        head = ln[lvl + 2:]
        m = re.match(r"^([\d.]+?)\.?\s+(.*)$", head)
        p = doc.add_paragraph(style=f"Heading {lvl}")
        if m:
            p.add_run(m.group(1)); p.add_run(" ")
            add_runs(p, m.group(2), bold=True)
        else:
            add_runs(p, head, bold=True)
    elif ln.startswith("!["):
        m = re.match(r"!\[(.*)\]\((.+)\|([\d.]+)\)", ln)
        p = doc.add_paragraph(); p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.space_before = Pt(10); p.paragraph_format.keep_with_next = True
        p.add_run().add_picture(os.path.join(base, m.group(2)), width=Inches(float(m.group(3))))
        nfig += 1; caption(m.group(1), nfig, FIG, above=False)
    elif ln.startswith("@table"):
        ntab += 1; caption(ln[7:], ntab, TAB, above=True)
        rows = []
        while i + 1 < len(lines) and lines[i + 1].startswith("|"):
            i += 1; rows.append([c.strip() for c in lines[i].strip().strip("|").split("|")])
        table(rows)
    elif ln.startswith("@csv"):
        _, n, cap = ln.split(" ", 2)
        ntab += 1; caption(cap, ntab, TAB, above=True); table(csv_rows(n))
    else:
        p = doc.add_paragraph()
        p.paragraph_format.space_after = Pt(4)
        p.paragraph_format.first_line_indent = Pt(16)
        p.paragraph_format.keep_together = True  # move a paragraph whole instead of splitting it across pages
        add_runs(p, ln)
    i += 1

doc.save(out)
print(out, "figures", nfig, "tables", ntab)
