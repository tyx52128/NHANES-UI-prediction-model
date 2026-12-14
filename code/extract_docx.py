import docx, os
from docx.oxml.table import CT_Tbl
from docx.oxml.text.paragraph import CT_P
from docx.table import Table
from docx.text.paragraph import Paragraph

def iter_block(doc):
    for child in doc.element.body.iterchildren():
        if isinstance(child, CT_P):
            yield Paragraph(child, doc)
        elif isinstance(child, CT_Tbl):
            yield Table(child, doc)

def dump(path, out):
    d = docx.Document(path)
    lines = []
    for b in iter_block(d):
        if isinstance(b, Paragraph):
            t = b.text.strip()
            if t:
                lines.append(t)
        else:
            for r in b.rows:
                cells = [c.text.strip().replace('\n', ' ') for c in r.cells]
                lines.append(" | ".join(cells))
    with open(out, 'w', encoding='utf-8') as f:
        f.write("\n".join(lines))
    print(out, "lines:", len(lines))

base = r"E:\资料\写作"
outdir = r"C:\Users\Administrator\Doubao\chats\2026-12-05\new-chat\temp"
os.makedirs(outdir, exist_ok=True)
dump(os.path.join(base, "医学SCI 手册.docx"), os.path.join(outdir, "manual.txt"))
dump(os.path.join(base, "医学SCI 模板.docx"), os.path.join(outdir, "template.txt"))
