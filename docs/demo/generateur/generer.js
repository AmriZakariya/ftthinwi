// Génère le guide de démonstration en .docx et en .html (converti en PDF par Chrome).
// Usage : node docs/demo/generateur/generer.js <dossier_images> <dossier_sortie>
//   <dossier_images> : captures en .jpg (version allégée) + logo.png

const fs = require("fs");
const path = require("path");
const {
  Document, Packer, Paragraph, TextRun, ImageRun, Table, TableRow, TableCell,
  WidthType, AlignmentType, HeadingLevel, BorderStyle, ShadingType, PageBreak,
  LevelFormat, Footer, PageNumber, TabStopType, VerticalAlign,
} = require("docx");
const C = require("./contenu");

const IMG = path.resolve(process.argv[2] || "build/doc_img");
const OUT = path.resolve(process.argv[3] || "docs/demo");
const PRIMARY = "2B59C3";
const TEXT = "1D2433";
const MUTED = "6B7280";
const FONT = "Arial";

// ---------------------------------------------------------------- DOCX
const CONTENT_W = 11906 - 2 * 1134; // A4 width - 2cm margins (DXA)
const noBorder = { style: BorderStyle.NONE, size: 0, color: "FFFFFF" };
const noBorders = { top: noBorder, bottom: noBorder, left: noBorder, right: noBorder };
const thin = { style: BorderStyle.SINGLE, size: 4, color: "E3E7EF" };
const thinBorders = { top: thin, bottom: thin, left: thin, right: thin };

const p = (text, opts = {}) =>
  new Paragraph({
    spacing: { after: 120, line: 300 },
    ...opts,
    children: [new TextRun({ text, font: FONT, size: 21, color: TEXT, ...(opts.run || {}) })],
  });

function shotsTable(captures) {
  const n = 3;
  const colW = Math.floor(CONTENT_W / n);
  const cells = captures.map(([file, caption]) =>
    new TableCell({
      width: { size: colW, type: WidthType.DXA },
      borders: noBorders,
      children: [
        new Paragraph({
          alignment: AlignmentType.CENTER,
          children: [
            new ImageRun({
              type: "jpg",
              data: fs.readFileSync(path.join(IMG, file + ".jpg")),
              transformation: { width: 150, height: Math.round(150 * 2400 / 1080) },
            }),
          ],
        }),
        new Paragraph({
          alignment: AlignmentType.CENTER,
          spacing: { before: 60, after: 160 },
          children: [new TextRun({ text: caption, font: FONT, size: 17, italics: true, color: MUTED })],
        }),
      ],
    }));
  while (cells.length < n) {
    cells.push(new TableCell({ width: { size: colW, type: WidthType.DXA }, borders: noBorders, children: [new Paragraph("")] }));
  }
  return new Table({
    width: { size: colW * n, type: WidthType.DXA },
    columnWidths: Array(n).fill(colW),
    rows: [new TableRow({ cantSplit: true, children: cells })],
  });
}

function dataTable({ entetes, lignes, largeurs }) {
  const widths = largeurs.map((w) => Math.floor(CONTENT_W * w / 100));
  const total = widths.reduce((a, b) => a + b, 0);
  const cell = (text, i, head) =>
    new TableCell({
      width: { size: widths[i], type: WidthType.DXA },
      borders: thinBorders,
      shading: head ? { type: ShadingType.CLEAR, color: "auto", fill: PRIMARY } : undefined,
      margins: { top: 80, bottom: 80, left: 120, right: 120 },
      children: [new Paragraph({
        children: [new TextRun({ text, font: FONT, size: 19, bold: head || i === 0, color: head ? "FFFFFF" : TEXT })],
      })],
    });
  return new Table({
    width: { size: total, type: WidthType.DXA },
    columnWidths: widths,
    rows: [
      new TableRow({ tableHeader: true, children: entetes.map((t, i) => cell(t, i, true)) }),
      ...lignes.map((l) => new TableRow({ children: l.map((t, i) => cell(t, i, false)) })),
    ],
  });
}

function etatsTable(etats) {
  const widths = [600, 3000, CONTENT_W - 3600];
  return new Table({
    width: { size: CONTENT_W, type: WidthType.DXA },
    columnWidths: widths,
    rows: etats.map(([nom, couleur, desc]) => new TableRow({
      children: [
        new TableCell({
          width: { size: widths[0], type: WidthType.DXA }, borders: thinBorders,
          shading: { type: ShadingType.CLEAR, color: "auto", fill: couleur.replace("#", "") },
          children: [new Paragraph("")],
        }),
        new TableCell({
          width: { size: widths[1], type: WidthType.DXA }, borders: thinBorders,
          margins: { top: 70, bottom: 70, left: 120, right: 120 }, verticalAlign: VerticalAlign.CENTER,
          children: [new Paragraph({ children: [new TextRun({ text: nom, font: FONT, size: 19, bold: true, color: TEXT })] })],
        }),
        new TableCell({
          width: { size: widths[2], type: WidthType.DXA }, borders: thinBorders,
          margins: { top: 70, bottom: 70, left: 120, right: 120 }, verticalAlign: VerticalAlign.CENTER,
          children: [new Paragraph({ children: [new TextRun({ text: desc, font: FONT, size: 19, color: TEXT })] })],
        }),
      ],
    })),
  });
}

function bullets(items, ref = "puces") {
  return items.map((t) => new Paragraph({
    numbering: { reference: ref, level: 0 },
    spacing: { after: 80, line: 290 },
    children: [new TextRun({ text: t, font: FONT, size: 21, color: TEXT })],
  }));
}

function sectionBlocks(s, level) {
  const out = [];
  if (s.titre) {
    out.push(new Paragraph({ heading: level, children: [new TextRun(s.titre)] }));
  }
  (s.paragraphes || []).forEach((t) =>
    out.push(p(t, s.captures ? { keepNext: true, keepLines: true } : {})));
  if (s.puces) out.push(...bullets(s.puces));
  if (s.etapes) out.push(...bullets(s.etapes, "etapes"));
  if (s.tableau) { out.push(dataTable(s.tableau)); out.push(p("")); }
  if (s.note) out.push(p(s.note, { run: { italics: true, color: MUTED, size: 18 } }));
  if (s.etats) { out.push(etatsTable(s.etats)); out.push(p("")); }
  if (s.captures) {
    for (let i = 0; i < s.captures.length; i += 3) out.push(shotsTable(s.captures.slice(i, i + 3)));
  }
  (s.sousSections || []).forEach((ss) => out.push(...sectionBlocks(ss, HeadingLevel.HEADING_2)));
  return out;
}

const cover = [
  new Paragraph({ spacing: { before: 2400 }, alignment: AlignmentType.CENTER, children: [
    new ImageRun({ type: "png", data: fs.readFileSync(path.join(IMG, "logo.png")), transformation: { width: 120, height: 120 } }),
  ] }),
  new Paragraph({ alignment: AlignmentType.CENTER, spacing: { before: 400, after: 120 }, children: [
    new TextRun({ text: C.titre, font: FONT, size: 64, bold: true, color: TEXT }),
  ] }),
  new Paragraph({ alignment: AlignmentType.CENTER, spacing: { after: 360 }, children: [
    new TextRun({ text: C.sousTitre, font: FONT, size: 36, color: PRIMARY }),
  ] }),
  new Paragraph({ alignment: AlignmentType.CENTER, spacing: { after: 1800 }, children: [
    new TextRun({ text: C.accroche, font: FONT, size: 24, color: MUTED }),
  ] }),
  new Paragraph({ alignment: AlignmentType.CENTER, children: [
    new TextRun({ text: C.version, font: FONT, size: 20, color: MUTED }),
  ] }),
  new Paragraph({ children: [new PageBreak()] }),
];

const body = C.sections.flatMap((s) => sectionBlocks(s, HeadingLevel.HEADING_1));

const doc = new Document({
  creator: C.titre,
  title: `${C.titre} – ${C.sousTitre}`,
  styles: {
    default: { document: { run: { font: FONT, size: 21 } } },
    paragraphStyles: [
      { id: "Heading1", name: "Heading 1", basedOn: "Normal", next: "Normal", quickFormat: true,
        run: { font: FONT, size: 34, bold: true, color: PRIMARY },
        paragraph: { spacing: { before: 360, after: 160 }, keepNext: true, outlineLevel: 0,
          border: { bottom: { style: BorderStyle.SINGLE, size: 6, color: "E3E7EF", space: 4 } } } },
      { id: "Heading2", name: "Heading 2", basedOn: "Normal", next: "Normal", quickFormat: true,
        run: { font: FONT, size: 26, bold: true, color: TEXT },
        paragraph: { spacing: { before: 280, after: 100 }, keepNext: true, outlineLevel: 1 } },
    ],
  },
  numbering: {
    config: [
      { reference: "puces", levels: [{ level: 0, format: LevelFormat.BULLET, text: "•", alignment: AlignmentType.LEFT,
        style: { paragraph: { indent: { left: 540, hanging: 270 } } } }] },
      { reference: "etapes", levels: [{ level: 0, format: LevelFormat.DECIMAL, text: "%1.", alignment: AlignmentType.LEFT,
        style: { paragraph: { indent: { left: 540, hanging: 340 } } } }] },
    ],
  },
  sections: [
    { properties: { page: { size: { width: 11906, height: 16838 }, margin: { top: 1134, bottom: 1134, left: 1134, right: 1134 } } },
      children: cover },
    { properties: { page: { size: { width: 11906, height: 16838 }, margin: { top: 1134, bottom: 1134, left: 1134, right: 1134 } } },
      footers: { default: new Footer({ children: [new Paragraph({
        tabStops: [{ type: TabStopType.RIGHT, position: CONTENT_W }],
        children: [
          new TextRun({ text: `${C.titre} · ${C.sousTitre}`, font: FONT, size: 16, color: MUTED }),
          new TextRun({ children: ["\tPage ", PageNumber.CURRENT], font: FONT, size: 16, color: MUTED }),
        ],
      })] }) },
      children: body },
  ],
});

// ---------------------------------------------------------------- HTML (→ PDF)
const esc = (s) => String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
const img64 = (f, type) => `data:image/${type};base64,${fs.readFileSync(path.join(IMG, f)).toString("base64")}`;

function sectionHtml(s, tag) {
  const blk = s.captures || s.etats || s.tableau;
  let h = blk ? `<div class="block">` : "";
  if (s.titre) h += `<${tag}>${esc(s.titre)}</${tag}>`;
  (s.paragraphes || []).forEach((t) => (h += `<p>${esc(t)}</p>`));
  if (s.puces) h += `<ul>${s.puces.map((t) => `<li>${esc(t)}</li>`).join("")}</ul>`;
  if (s.etapes) h += `<ol>${s.etapes.map((t) => `<li>${esc(t)}</li>`).join("")}</ol>`;
  if (s.tableau) {
    const t = s.tableau;
    h += `<table class="data"><colgroup>${t.largeurs.map((w) => `<col style="width:${w}%">`).join("")}</colgroup>`
      + `<thead><tr>${t.entetes.map((e) => `<th>${esc(e)}</th>`).join("")}</tr></thead><tbody>`
      + t.lignes.map((l) => `<tr>${l.map((c) => `<td>${esc(c)}</td>`).join("")}</tr>`).join("")
      + `</tbody></table>`;
  }
  if (s.note) h += `<p class="note">${esc(s.note)}</p>`;
  if (s.etats) {
    h += `<table class="etats">` + s.etats.map(([n, c, d]) =>
      `<tr><td><span class="chip" style="background:${c}1f;color:${c}"><i style="background:${c}"></i>${esc(n)}</span></td><td>${esc(d)}</td></tr>`).join("") + `</table>`;
  }
  if (s.captures) {
    for (let i = 0; i < s.captures.length; i += 3) {
      h += `<div class="shots">` + s.captures.slice(i, i + 3).map(([f, c]) =>
        `<figure><img src="${img64(f + ".jpg", "jpeg")}"><figcaption>${esc(c)}</figcaption></figure>`).join("") + `</div>`;
    }
  }
  if (blk) h += `</div>`;
  (s.sousSections || []).forEach((ss) => (h += sectionHtml(ss, "h2")));
  return h;
}

const html = `<!doctype html><html lang="fr"><head><meta charset="utf-8"><title>${esc(C.titre)} – ${esc(C.sousTitre)}</title>
<style>
@page { size: A4; margin: 18mm 18mm 20mm 18mm; }
body { font-family: -apple-system, "Helvetica Neue", Arial, sans-serif; color: #${TEXT}; font-size: 10.5pt; line-height: 1.5; margin: 0; }
.cover { height: 250mm; display: flex; flex-direction: column; align-items: center; justify-content: center; text-align: center; page-break-after: always;
  background: linear-gradient(135deg, #1B3A8C, #2B59C3 60%, #3B82F6); color: #fff; border-radius: 16px; }
.cover img { width: 110px; height: 110px; border-radius: 26px; box-shadow: 0 10px 30px rgba(0,0,0,.25); }
.cover h1 { font-size: 36pt; margin: 28px 0 6px; border: 0; color: #fff; }
.cover .sub { font-size: 18pt; opacity: .95; }
.cover .acc { font-size: 12pt; opacity: .8; margin-top: 18px; max-width: 120mm; }
.cover .ver { font-size: 10pt; opacity: .75; margin-top: 70px; }
h1 { color: #${PRIMARY}; font-size: 18pt; border-bottom: 2px solid #E3E7EF; padding-bottom: 4px; margin: 26px 0 10px; page-break-after: avoid; }
h2 { font-size: 13pt; margin: 20px 0 6px; page-break-after: avoid; }
p { margin: 0 0 8px; } ul, ol { margin: 0 0 10px; padding-left: 22px; } li { margin-bottom: 4px; }
.note { color: #${MUTED}; font-style: italic; font-size: 9pt; }
.block { break-inside: avoid; page-break-inside: avoid; }
.shots { display: flex; gap: 8mm; justify-content: flex-start; margin: 8px 0 14px; page-break-inside: avoid; }
figure { margin: 0; width: 40mm; text-align: center; }
figure img { width: 40mm; border-radius: 10px; border: 1px solid #E3E7EF; box-shadow: 0 4px 14px rgba(29,36,51,.10); }
figcaption { font-size: 8.5pt; color: #${MUTED}; font-style: italic; margin-top: 4px; }
table { border-collapse: collapse; width: 100%; margin: 6px 0 14px; page-break-inside: avoid; }
table.data th { background: #${PRIMARY}; color: #fff; text-align: left; padding: 6px 8px; font-size: 9.5pt; }
table.data td { border: 1px solid #E3E7EF; padding: 6px 8px; font-size: 9.5pt; vertical-align: top; }
table.data td:first-child { font-weight: 700; }
table.etats td { border-bottom: 1px solid #E3E7EF; padding: 5px 8px; font-size: 9.5pt; }
.chip { display: inline-flex; align-items: center; gap: 6px; padding: 2px 10px; border-radius: 20px; font-weight: 700; font-size: 9pt; white-space: nowrap; }
.chip i { width: 7px; height: 7px; border-radius: 50%; display: inline-block; }
</style></head><body>
<section class="cover"><img src="${img64("logo.png", "png")}"><h1>${esc(C.titre)}</h1>
<div class="sub">${esc(C.sousTitre)}</div><div class="acc">${esc(C.accroche)}</div><div class="ver">${esc(C.version)}</div></section>
${C.sections.map((s) => sectionHtml(s, "h1")).join("\n")}
</body></html>`;

fs.mkdirSync(OUT, { recursive: true });
fs.writeFileSync(path.join(OUT, "Guide_Demo_Raccordement_App.html"), html);
Packer.toBuffer(doc).then((buf) => {
  fs.writeFileSync(path.join(OUT, "Guide_Demo_Raccordement_App.docx"), buf);
  console.log("ok");
});
