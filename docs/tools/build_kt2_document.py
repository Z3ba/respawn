"""Render the combined KT1 and KT2 documentation and its illustrations."""

import json
import re

from reportlab.lib.styles import ParagraphStyle
from reportlab.platypus import (
    Frame, Image, NextPageTemplate, PageBreak, PageTemplate, Paragraph,
    Spacer, Table, TableStyle,
)
from reportlab.platypus.tableofcontents import TableOfContents

from build_document import (
    AcademicDocument, CONTENT, Cover, DesignOverview, Figure, HEIGHT, MARGIN,
    ROOT, WIDTH, body_background, rich, setup_fonts,
)


def screenshot_group(spec, caption_style):
    images = []
    captions = []
    pairs = [pair.split(":", 1) for pair in spec.split("|")]
    width = {1: 166, 2: 168, 3: 140}[len(pairs)]
    for name, caption in pairs:
        path = ROOT / "docs/images/kt2" / f"{name}.png"
        image = Image(str(path))
        image.drawHeight = width * image.imageHeight / image.imageWidth
        image.drawWidth = width
        images.append(image)
        captions.append(Paragraph(rich(caption), caption_style))
    column_width = CONTENT / len(pairs)
    return Table(
        [images, captions],
        colWidths=[column_width] * len(pairs),
        style=TableStyle([
            ("ALIGN", (0, 0), (-1, -1), "CENTER"),
            ("VALIGN", (0, 0), (-1, -1), "TOP"),
            ("LEFTPADDING", (0, 0), (-1, -1), 0),
            ("RIGHTPADDING", (0, 0), (-1, -1), 0),
            ("TOPPADDING", (0, 0), (-1, -1), 5),
        ]),
    )


def main():
    setup_fonts()
    metadata_path = ROOT / "docs/project-metadata.json"
    metadata = json.loads(metadata_path.read_text(encoding="utf-8"))
    source = (ROOT / "docs/KT2-IT27-2024.md").read_text(encoding="utf-8")
    styles = {
        "#": ParagraphStyle("H1", fontName="Respawn-Bold", fontSize=20, leading=24,
                            spaceBefore=7, spaceAfter=14, keepWithNext=True),
        "##": ParagraphStyle("H2", fontName="Respawn-Bold", fontSize=14, leading=18,
                             spaceBefore=8, spaceAfter=7, keepWithNext=True),
        "body": ParagraphStyle("Body", fontName="Respawn", fontSize=12, leading=15,
                               spaceAfter=10, alignment=4),
        "caption": ParagraphStyle("Caption", fontName="Respawn", fontSize=10, leading=12,
                                  alignment=1),
        "contents": ParagraphStyle("Contents", fontName="Respawn-Bold", fontSize=20,
                                   leading=24, spaceAfter=18),
    }
    toc = TableOfContents()
    toc.levelStyles = [
        ParagraphStyle("TOC0", fontName="Respawn", fontSize=12, leading=17, spaceBefore=5),
        ParagraphStyle("TOC1", fontName="Respawn", fontSize=11, leading=15, leftIndent=16),
    ]
    story = [
        Cover(metadata), NextPageTemplate("toc"), PageBreak(),
        Paragraph("Sadržaj", styles["contents"]), toc,
        NextPageTemplate("body"), PageBreak(),
    ]
    kt1_figures = {
        "{{PROJECT_STRUCTURE}}": Figure("structure"),
        "{{INITIAL_APP}}": Figure("app"),
        "{{DESIGN_OVERVIEW}}": DesignOverview(),
    }
    for page, block in enumerate(source.split("<!-- PAGE -->")[1:]):
        if page:
            story.append(PageBreak())
        for line in block.splitlines():
            line = line.strip()
            if not line:
                continue
            if line in kt1_figures:
                story.extend([kt1_figures[line], Spacer(1, 10)])
                continue
            if line.startswith("{{FIGURE|"):
                story.extend([
                    screenshot_group(line[len("{{FIGURE|"):-2], styles["caption"]),
                    Spacer(1, 16),
                ])
                continue
            heading = re.match(r"^(#{1,2}) (.+)$", line)
            style, content = heading.groups() if heading else ("body", line)
            story.append(Paragraph(rich(content), styles[style]))

    output = ROOT / "output/kt1-kt2/KT2-IT27-2024.pdf"
    output.parent.mkdir(parents=True, exist_ok=True)
    document = AcademicDocument(
        str(output), pagesize=(WIDTH, HEIGHT), title="Respawn - Kontrolne tačke 1 i 2",
        author=metadata["student"], subject="Mobilne informacione tehnologije",
    )
    frame = Frame(MARGIN, 48, CONTENT, HEIGHT - 109, leftPadding=0, rightPadding=0,
                  topPadding=0, bottomPadding=0)
    document.addPageTemplates([
        PageTemplate(id="cover", frames=[frame]),
        PageTemplate(id="toc", frames=[frame]),
        PageTemplate(id="body", frames=[frame], onPage=body_background),
    ])
    document.multiBuild(story)
    print(output)


if __name__ == "__main__":
    main()
