import json
from pathlib import Path
import pymupdf

SCAN_JSON = Path(r"D:\ShikshaEdge\tmp_extract\curriculum_scan.json")
CURRICULUM_ROOT = Path(r"D:\ShikshaEdge\android-app\curriculum")
RENDERS_DIR = Path(r"D:\ShikshaEdge\tmp_renders")
RENDERS_DIR.mkdir(parents=True, exist_ok=True)

with open(SCAN_JSON, "r", encoding="utf-8") as f:
    catalog = json.load(f)

for entry in catalog:
    if entry["is_duplicate"]:
        continue
    cls = entry["class_folder"]
    fname = entry["filename"]
    print("=" * 80)
    print(f"[{cls}] {fname} (legacy={entry['legacy_font_suspected']}, pages={entry['page_count']})")
    if not entry["legacy_font_suspected"]:
        for p in entry["front_pages"]:
            txt = p["text"].strip()
            if any(k in txt.lower() for k in ["contents", "unit", "chapter", "lesson", "sl. no", "index", "syllabus"]):
                print(f"--- Page {p['page']} ---")
                print(txt[:1500])
    else:
        # Render pages 4 to 10 (indices 3 to 9) to find the Contents page
        pdf_path = CURRICULUM_ROOT / cls / fname
        doc = pymupdf.open(pdf_path)
        safe_name = fname.replace(" ", "_").replace(".pdf", "")
        out_sub = RENDERS_DIR / cls.replace(" ", "_") / safe_name
        out_sub.mkdir(parents=True, exist_ok=True)
        rendered = []
        for pno in range(3, min(11, len(doc))):
            pix = doc[pno].get_pixmap(dpi=130)
            out_img = out_sub / f"page_{pno+1:02d}.png"
            pix.save(str(out_img))
            rendered.append(out_img.name)
        doc.close()
        print(f"Rendered pages {rendered} -> {out_sub}")
