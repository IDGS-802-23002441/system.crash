#!/usr/bin/env python3
"""Compila los documentos Markdown del portafolio en un HTML y un PDF.

Requiere el paquete `markdown` (se usó una instalación temporal):
    python3 -m pip install --target /tmp/opencode/pylib markdown
    PYTHONPATH=/tmp/opencode/pylib python3 tools/build_portfolio_pdf.py

El PDF se genera con Chromium headless a partir del HTML.
"""

import html
import re
import subprocess
from pathlib import Path

import markdown

BASE = Path(__file__).resolve().parents[1]
PORT = BASE / "portafolio"
DOCS = [
    "README.md",
    "01_documento_tecnico.md",
    "02_documento_de_diseno.md",
    "03_storyboard.md",
    "04_guion.md",
    "05_plan_de_trabajo.md",
    "06_manual_de_usuario.md",
    "07_reporte_de_pruebas_beta.md",
]

CSS = """
@page { size: A4; margin: 16mm 15mm 16mm 15mm; }
* { box-sizing: border-box; }
body {
  font-family: "DejaVu Sans", "Noto Sans", sans-serif;
  font-size: 10pt; line-height: 1.42; color: #17202b;
  background: #ffffff; margin: 0;
}
h1, h2, h3, h4 { font-family: "DejaVu Sans", sans-serif; color: #102a33; line-height: 1.2; }
h1 { font-size: 22pt; border-bottom: 3px solid #1f9d78; padding-bottom: 5px; margin-top: 0; }
h2 { font-size: 15pt; color: #0f6f68; margin-top: 18px; break-after: avoid; }
h3 { font-size: 12pt; color: #155e75; margin-top: 14px; break-after: avoid; }
p { margin: 5px 0 8px; }
ul, ol { margin: 5px 0 9px 18px; padding-left: 8px; }
li { margin: 2px 0; }
a { color: #0b6e99; text-decoration: none; }
code {
  font-family: "DejaVu Sans Mono", monospace; font-size: 8.5pt;
  background: #eef3f5; padding: 1px 4px; border-radius: 3px;
}
pre {
  background: #0e1720; color: #d9f5ea; padding: 9px 11px;
  border-radius: 4px; font-size: 8pt; line-height: 1.35;
  white-space: pre-wrap; overflow-wrap: anywhere; break-inside: avoid;
}
pre code { background: transparent; color: inherit; padding: 0; }
img {
  max-width: 100%; max-height: 98mm; object-fit: contain;
  display: block; margin: 9px auto; border: 1px solid #d6e2e6;
  break-inside: avoid;
}
table {
  width: 100%; border-collapse: collapse; margin: 8px 0 12px;
  font-size: 8.4pt; break-inside: avoid;
}
th, td { border: 1px solid #c9d7dc; padding: 4px 6px; vertical-align: top; }
th { background: #e3f2ee; color: #0d3b36; text-align: left; }
tr:nth-child(even) td { background: #f7fafb; }
blockquote {
  margin: 8px 0; padding: 7px 12px; border-left: 4px solid #1f9d78;
  background: #f2faf7; color: #24423d; break-inside: avoid;
}
hr { border: none; border-top: 1px solid #c9d7dc; margin: 15px 0; }
.doc { break-before: page; }
.doc:first-of-type { break-before: auto; }
.cover {
  height: 262mm; display: flex; flex-direction: column; justify-content: center;
  page-break-after: always; padding: 10mm 6mm;
}
.cover .tag { color: #1f9d78; font-size: 11pt; letter-spacing: 1.5px; font-weight: bold; }
.cover h1 {
  font-size: 40pt; border: none; color: #102a33; margin: 8px 0 2px;
  letter-spacing: -1px;
}
.cover .sub { font-size: 15pt; color: #34515c; margin-bottom: 18px; }
.cover .author { font-size: 11pt; color: #455f68; line-height: 1.7; }
.cover img {
  max-height: 95mm; margin: 18px 0 4px; border: 2px solid #102a33;
}
.cover .foot { margin-top: 14px; font-size: 9pt; color: #657b83; }
.toc { margin: 8px 0; padding: 10px 14px; background: #f2f7f8; border: 1px solid #cfdfe3; }
.toc p { margin: 4px 0; }
"""


def convert(name: str) -> str:
    text = (PORT / name).read_text(encoding="utf-8")
    body = markdown.markdown(
        text,
        extensions=["tables", "fenced_code", "sane_lists"],
        output_format="html5",
    )
    # Las imágenes del PDF deben caber y no quedar cortadas entre páginas.
    body = body.replace("<table>", '<table class="data">')
    return f'<section class="doc">\n{body}\n</section>'


def build() -> Path:
    toc = "".join(f"<p><b>{html.escape(name)}</b></p>" for name in DOCS)
    parts = [
        '<div class="cover">',
        '<div class="tag">PORTAFOLIO DE EVIDENCIAS · BETA 0.9</div>',
        "<h1>System.Crash()</h1>",
        '<div class="sub">Roguelite de plataformas y disparos en 360°</div>',
        '<div class="author">Autor: Diego Jair Borja Romero<br>'
        "Universidad Tecnológica de León · Creación de Videojuegos<br>"
        "Fecha: 3 de noviembre de 2026<br>Motor: Godot 4.7.2 · GDScript</div>",
        '<img src="capturas/01_menu_principal.png" alt="Menú principal">',
        '<div class="foot">Documento técnico · Diseño · Storyboard · Guion · '
        "Plan de trabajo · Manual · Reporte de pruebas</div>",
        "</div>",
        '<div class="toc"><h2>Contenido</h2>' + toc + "</div>",
    ]
    for name in DOCS:
        parts.append(convert(name))
    page = f"""<!DOCTYPE html>
<html lang="es"><head><meta charset="utf-8">
<title>Portafolio de evidencias — System.Crash()</title>
<style>{CSS}</style></head>
<body>
{"".join(parts)}
</body></html>"""
    html_path = PORT / "portafolio.html"
    html_path.write_text(page, encoding="utf-8")
    pdf_path = PORT / "Portafolio_SystemCrash.pdf"
    cmd = [
        "chromium",
        "--headless",
        "--disable-gpu",
        "--no-sandbox",
        "--no-pdf-header-footer",
        "--allow-file-access-from-files",
        f"--print-to-pdf={pdf_path}",
        html_path.resolve().as_uri(),
    ]
    subprocess.run(cmd, check=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    print("HTML:", html_path)
    print("PDF: ", pdf_path, pdf_path.stat().st_size, "bytes")
    return pdf_path


if __name__ == "__main__":
    build()
