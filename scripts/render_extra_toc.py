import json
from pathlib import Path
import pymupdf

SCAN_JSON = Path(r"D:\ShikshaEdge\tmp_extract\curriculum_scan.json")
CURRICULUM_ROOT = Path(r"D:\ShikshaEdge\android-app\curriculum")
RENDERS_DIR = Path(r"D:\ShikshaEdge\tmp_renders")

with open(SCAN_JSON, "r", encoding="utf-8") as f:
    catalog = json.load(f)

for entry in catalog:
    if entry["is_duplicate"] or not entry["legacy_font_suspected"]:
        continue
    cls = entry["class_folder"]
    fname = entry["filename"]
    pdf_path = CURRICULUM_ROOT / cls / fname
    doc = pymupdf.open(pdf_path)
    safe_name = fname.replace(" ", "_").replace(".pdf", "")
    out_sub = RENDERS_DIR / cls.replace(" ", "_") / safe_name
    out_sub.mkdir(parents=True, exist_ok=True)
    # Render pages 1-3 (for Part-2s) and 12-16 (for FL/SS/etc.)
    pages_to_render = list(range(0, 3)) + list(range(11, min(16, len(doc))))
    for pno in pages_to_render:
        out_img = out_sub / f"page_{pno+1:02d}.png"
        if not out_img.exists():
            pix = doc[pno].get_pixmap(dpi=120)
            pix.save(str(out_img))
    doc.close()
print("Done rendering extra TOC candidate pages.")
