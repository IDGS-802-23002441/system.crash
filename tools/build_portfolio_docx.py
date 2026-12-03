#!/usr/bin/env python3
"""Genera el DOCX editable del portafolio con formato académico.

Portada institucional, índice, un título por página y cuerpo en Arial 12.
"""

import re
from pathlib import Path

from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor

BASE = Path(__file__).resolve().parents[1]
PORT = BASE / "portafolio"
BLACK = RGBColor(0, 0, 0)
FONT = "Arial"

GROUPS = [
    (
        "Portafolio_SystemCrash_01_DocumentoTecnicoYPlan.docx",
        [
            ("01_documento_tecnico.md", "Documento técnico"),
            ("05_plan_de_trabajo.md", "Propuesta de plan de trabajo"),
        ],
    ),
    (
        "Portafolio_SystemCrash_02_DocumentoDeDiseno.docx",
        [
            ("02_documento_de_diseno.md", "Documento de diseño"),
        ],
    ),
    (
        "Portafolio_SystemCrash_03_StoryboardYGuion.docx",
        [
            ("03_storyboard.md", "Storyboard"),
            ("04_guion.md", "Guion"),
        ],
    ),
]

REFERENCES = [
    "Aseprite. (s. f.). Aseprite Documentation. https://www.aseprite.org/docs/",
    "Field, S. (2005). Screenplay: The foundations of screenwriting. Delta.",
    "Godot Engine. (s. f.). Godot Engine Documentation 4.x. https://docs.godotengine.org/",
    "Godot Engine. (s. f.). Exporting for Linux and Windows. https://docs.godotengine.org/en/stable/tutorials/export/",
    "Gooseworx. (2023). The Amazing Digital Circus [Serie web]. YouTube.",
    "ImageMagick Studio LLC. (s. f.). ImageMagick Documentation. https://imagemagick.org/",
    "Krita Foundation. (s. f.). Krita Documentation. https://docs.krita.org/",
    "Maddy Makes Games. (2018). Celeste [Videojuego]. PC.",
    "McKee, R. (1997). Story: Substance, structure, style, and the principles of screenwriting. ReganBooks.",
    "McMillen, E., & Himsl, F. (2011). The Binding of Isaac [Videojuego]. PC.",
    "Pillow. (s. f.). Pillow Documentation. https://pillow.readthedocs.io/",
    "Python Software Foundation. (s. f.). Python 3.13 Documentation. https://docs.python.org/3.13/",
    "Team Meat. (2010). Super Meat Boy [Videojuego]. Xbox 360.",
    "The Behemoth. (2013). BattleBlock Theater [Videojuego]. Xbox 360.",
    "Williams, R. (2009). The animator's survival kit. Faber & Faber.",
]

TOKEN = re.compile(
    r"!\[([^\]]*)\]\(([^)]+)\)"
    r"|\[([^\]]+)\]\(([^)]+)\)"
    r"|\*\*([^*]+)\*\*"
    r"|\*([^*]+)\*"
    r"|`([^`]+)`"
)


def format_run(
    run, size: float = 12, bold: bool | None = None, italic: bool = False
) -> None:
    run.font.name = FONT
    run.font.size = Pt(size)
    run.font.color.rgb = BLACK
    run.italic = italic
    if bold is not None:
        run.bold = bold
    fonts = run._element.get_or_add_rPr().get_or_add_rFonts()
    fonts.set(qn("w:ascii"), FONT)
    fonts.set(qn("w:hAnsi"), FONT)
    fonts.set(qn("w:eastAsia"), FONT)
    fonts.set(qn("w:cs"), FONT)


def paragraph(
    doc: Document,
    align=None,
    before: int = 0,
    after: int = 6,
    keep_next: bool = False,
    indent: float | None = None,
):
    p = doc.add_paragraph()
    fmt = p.paragraph_format
    fmt.space_before = Pt(before)
    fmt.space_after = Pt(after)
    fmt.line_spacing = 1.15
    fmt.keep_with_next = keep_next
    if indent is not None:
        fmt.left_indent = Cm(indent)
    if align is not None:
        p.alignment = align
    return p


def add_line(
    doc: Document,
    text: str,
    size: float = 12,
    bold: bool = False,
    align=None,
    before: int = 0,
    after: int = 6,
) -> None:
    p = paragraph(doc, align=align, before=before, after=after)
    format_run(p.add_run(text), size=size, bold=bold)


def add_inline(p, text: str, size: float = 12) -> None:
    pos = 0
    for match in TOKEN.finditer(text):
        if match.start() > pos:
            format_run(p.add_run(text[pos : match.start()]), size=size)
        image_alt, image_src, link_text, link_url, bold, italic, code = match.groups()
        if image_alt is not None:
            format_run(p.add_run(image_alt), size=size)
        elif link_text is not None:
            format_run(p.add_run(link_text), size=size)
        elif bold is not None:
            format_run(p.add_run(bold), size=size, bold=True)
        elif italic is not None:
            format_run(p.add_run(italic), size=size, italic=True)
        else:
            format_run(p.add_run(code), size=size)
        pos = match.end()
    if pos < len(text):
        format_run(p.add_run(text[pos:]), size=size)


def add_page_break(doc: Document) -> None:
    p = doc.add_paragraph()
    p.paragraph_format.space_after = Pt(0)
    run = p.add_run()
    run.add_break(WD_BREAK.PAGE)


def add_page_number_footer(section) -> None:
    section.different_first_page_header_footer = True
    footer = section.footer
    p = footer.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run()
    format_run(run, size=12)
    begin = OxmlElement("w:fldChar")
    begin.set(qn("w:fldCharType"), "begin")
    instr = OxmlElement("w:instrText")
    instr.set(qn("xml:space"), "preserve")
    instr.text = "PAGE"
    end = OxmlElement("w:fldChar")
    end.set(qn("w:fldCharType"), "end")
    run._r.append(begin)
    run._r.append(instr)
    run._r.append(end)


def page_with_title(doc: Document, title: str) -> None:
    for _ in range(12):
        add_line(doc, "", after=0)
    add_line(doc, title, size=14, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER, after=0)
    add_page_break(doc)


def cover(doc: Document) -> None:
    for _ in range(5):
        add_line(doc, "", after=0)
    add_line(
        doc,
        "Universidad Tecnológica de León",
        size=14,
        bold=True,
        align=WD_ALIGN_PARAGRAPH.CENTER,
        after=18,
    )
    add_line(
        doc,
        "Diego Jair Borja Romero",
        size=12,
        align=WD_ALIGN_PARAGRAPH.CENTER,
        after=6,
    )
    add_line(
        doc,
        "Ingeniería en Desarrollo y Gestión de Software",
        size=12,
        align=WD_ALIGN_PARAGRAPH.CENTER,
        after=6,
    )
    add_line(
        doc,
        "Creación de Videojuegos",
        size=12,
        align=WD_ALIGN_PARAGRAPH.CENTER,
        after=6,
    )
    add_line(
        doc,
        "3 de noviembre de 2026",
        size=12,
        align=WD_ALIGN_PARAGRAPH.CENTER,
        after=42,
    )
    add_line(
        doc,
        "Portafolio de Evidencias",
        size=14,
        bold=True,
        align=WD_ALIGN_PARAGRAPH.CENTER,
        after=10,
    )
    add_line(
        doc,
        "Proyecto Parcial 2",
        size=12,
        bold=True,
        align=WD_ALIGN_PARAGRAPH.CENTER,
        after=0,
    )
    add_page_break(doc)


def index_page(doc: Document, entries: list[tuple[str, str]]) -> None:
    add_line(doc, "Contenido", size=12, bold=True, after=18)
    for i, (_, title) in enumerate(entries, 1):
        p = paragraph(doc, after=6, indent=0.5)
        format_run(p.add_run(f"{i}. "), size=12, bold=True)
        format_run(p.add_run(title), size=12)
    p = paragraph(doc, after=6, indent=0.5)
    format_run(p.add_run(f"{len(entries) + 1}. "), size=12, bold=True)
    format_run(p.add_run("Referencias"), size=12)
    add_line(doc, "", after=12)
    add_line(
        doc,
        "El videojuego en versión beta se entrega en la carpeta del "
        "proyecto Godot que acompaña a este documento.",
        size=12,
        after=6,
    )
    add_page_break(doc)


def references_page(doc: Document) -> None:
    add_line(doc, "Referencias", size=12, bold=True, after=12)
    add_line(
        doc,
        "Fuentes consultadas para el desarrollo técnico, el diseño y la "
        "narrativa del proyecto.",
        size=12,
        after=10,
    )
    for reference in REFERENCES:
        p = paragraph(doc, after=6, indent=0.75)
        p.paragraph_format.first_line_indent = Cm(-0.5)
        format_run(p.add_run(reference), size=12)


def add_image(doc: Document, source: Path, caption: str) -> None:
    target = (PORT / source).resolve()
    if not target.is_file():
        add_line(doc, f"[Falta imagen: {source}]", size=12)
        return
    p = paragraph(
        doc, align=WD_ALIGN_PARAGRAPH.CENTER, before=6, after=3, keep_next=True
    )
    p.add_run().add_picture(str(target), width=Cm(15.0))
    if caption:
        c = paragraph(doc, align=WD_ALIGN_PARAGRAPH.CENTER, after=8)
        format_run(c.add_run(caption), size=12, italic=True)


def add_table(doc: Document, rows: list[list[str]]) -> None:
    if not rows:
        return
    table = doc.add_table(rows=len(rows), cols=len(rows[0]))
    table.style = "Table Grid"
    table.autofit = True
    for r, row in enumerate(rows):
        for c, cell in enumerate(row):
            p = table.cell(r, c).paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            # Evita que una tabla corta se parta entre dos páginas.
            p.paragraph_format.keep_with_next = len(rows) <= 8 and r < len(rows) - 1
            add_inline(p, cell.strip(), size=12)
            if r == 0:
                for run in p.runs:
                    run.bold = True
    # Repite el encabezado si la tabla continúa en otra página.
    if table.rows:
        tr_pr = table.rows[0]._tr.get_or_add_trPr()
        tbl_header = OxmlElement("w:tblHeader")
        tbl_header.set(qn("w:val"), "true")
        tr_pr.append(tbl_header)


def append_document(doc: Document, name: str) -> None:
    lines = (PORT / name).read_text(encoding="utf-8").splitlines()
    paragraph_lines: list[str] = []
    list_lines: list[str] = []
    list_number: str | None = None
    quote_lines: list[str] = []
    code_lines: list[str] | None = None
    table_lines: list[str] = []
    skipped_title = False

    def flush_paragraph() -> None:
        text = " ".join(part.strip() for part in paragraph_lines if part.strip())
        paragraph_lines.clear()
        if text:
            p = paragraph(doc, after=6)
            add_inline(p, text)

    def flush_list() -> None:
        nonlocal list_lines, list_number
        if not list_lines:
            return
        text = " ".join(part.strip() for part in list_lines if part.strip())
        if list_number is None:
            p = doc.add_paragraph(style="List Bullet")
            p.paragraph_format.space_after = Pt(2)
            p.paragraph_format.line_spacing = 1.15
        else:
            p = paragraph(doc, after=2, indent=0.75)
            p.paragraph_format.first_line_indent = Cm(-0.5)
            text = f"{list_number}. {text}"
        add_inline(p, text)
        for run in p.runs:
            run.font.name = FONT
            run.font.size = Pt(12)
            run.font.color.rgb = BLACK
        list_lines.clear()
        list_number = None

    def flush_quote() -> None:
        nonlocal quote_lines
        if quote_lines:
            p = paragraph(doc, after=6, indent=0.5)
            add_inline(p, " ".join(part.strip() for part in quote_lines if part.strip()))
            for run in p.runs:
                run.italic = True
            quote_lines = []

    def flush_table() -> None:
        if table_lines:
            rows = [
                [cell.strip() for cell in line.strip().strip("|").split("|")]
                for line in table_lines
                if not re.fullmatch(r"\|?[\s:\-|]+\|?", line.strip())
            ]
            add_table(doc, rows)
            table_lines.clear()

    def flush_code() -> None:
        nonlocal code_lines
        if code_lines:
            p = paragraph(doc, before=3, after=8, indent=0.5)
            format_run(p.add_run("\n".join(code_lines)), size=12)
        code_lines = None

    def flush_all() -> None:
        flush_paragraph()
        flush_list()
        flush_quote()
        flush_table()

    for raw in lines + [""]:
        line = raw.rstrip()
        if line.strip().startswith("```"):
            if code_lines is None:
                flush_all()
                code_lines = []
            else:
                flush_code()
            continue
        if code_lines is not None:
            code_lines.append(line)
            continue
        if not line.strip():
            flush_all()
            continue
        if line.strip() == "---":
            flush_all()
            continue
        if match := re.match(r"\s*([-*])\s+(.*)", line):
            flush_all()
            list_lines.append(match.group(2))
            list_number = None
            continue
        if match := re.match(r"\s*(\d+)[.)]\s+(.*)", line):
            flush_all()
            list_lines.append(match.group(2))
            list_number = match.group(1)
            continue
        if line.lstrip().startswith(">"):
            flush_paragraph()
            flush_list()
            quote_lines.append(line.lstrip(">").strip())
            continue
        if table_lines == [] and line.strip().startswith("|") and line.strip().endswith("|"):
            flush_paragraph()
            flush_list()
            flush_quote()
            table_lines.append(line)
            continue
        if table_lines:
            if line.strip().startswith("|"):
                table_lines.append(line)
                continue
            flush_table()
        if list_lines and (line.startswith(" ") or line.startswith("\t")):
            list_lines.append(line)
            continue
        flush_list()
        flush_quote()
        if match := re.match(r"(#{1,4})\s+(.*)", line.strip()):
            flush_paragraph()
            level, text = len(match.group(1)), match.group(2)
            if level == 1 and not skipped_title:
                skipped_title = True
                continue
            p = paragraph(doc, before=12, after=6, keep_next=True)
            add_inline(p, text)
            for run in p.runs:
                run.bold = True
                run.font.size = Pt(12)
            continue
        if match := re.fullmatch(r"!\[([^\]]*)\]\(([^)]+)\)", line.strip()):
            flush_paragraph()
            add_image(doc, Path(match.group(2)), match.group(1))
            continue
        paragraph_lines.append(line)
        if raw.endswith("  "):
            flush_paragraph()

    flush_all()
    flush_code()


def build_group(filename: str, entries: list[tuple[str, str]]) -> Path:
    doc = Document()
    section = doc.sections[0]
    section.page_width, section.page_height = Cm(21.0), Cm(29.7)
    section.left_margin = section.right_margin = Cm(2.5)
    section.top_margin = section.bottom_margin = Cm(2.5)
    normal = doc.styles["Normal"]
    normal.font.name = FONT
    normal.font.size = Pt(12)
    normal.font.color.rgb = BLACK

    doc.core_properties.title = f"Portafolio de Evidencias — {entries[0][1]}"
    doc.core_properties.author = "Diego Jair Borja Romero"
    doc.core_properties.subject = "Creación de Videojuegos"

    add_page_number_footer(section)
    cover(doc)
    index_page(doc, entries)
    for i, (name, title) in enumerate(entries):
        if i > 0:
            add_page_break(doc)
        page_with_title(doc, title)
        append_document(doc, name)

    add_page_break(doc)
    references_page(doc)

    target = PORT / filename
    doc.save(target)
    print(f"DOCX: {target} ({target.stat().st_size} bytes)")
    return target


def build() -> list[Path]:
    return [build_group(filename, entries) for filename, entries in GROUPS]


if __name__ == "__main__":
    build()
