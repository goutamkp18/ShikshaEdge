import hashlib
import json
import os
import re
from pathlib import Path
import fitz  # PyMuPDF

CURRICULUM_ROOT = Path(r"D:\ShikshaEdge\android-app\curriculum")
OUTPUT_DIR = Path(r"D:\ShikshaEdge\tmp_extract")
OUTPUT_DIR.mkdir(parents=True, exist_ok=True)


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def is_garbled_text(text: str) -> bool:
    if not text.strip():
        return True
    # Check if text has lots of replacement chars or private use area / non-standard ASCII/Kannada/Devanagari
    total = len(text)
    if total == 0:
        return True
    # Kannada Unicode block: U+0C80-U+0CFF, Devanagari: U+0900-U+097F
    kannada = sum(1 for c in text if "\u0c80" <= c <= "\u0cff")
    devanagari = sum(1 for c in text if "\u0900" <= c <= "\u097f")
    ascii_alnum = sum(1 for c in text if c.isascii() and (c.isalnum() or c.isspace() or c in ".,:-/()"))
    weird = sum(1 for c in text if ord(c) > 127 and not ("\u0c80" <= c <= "\u0cff") and not ("\u0900" <= c <= "\u097f") and c not in "‘’“”–—•°×÷±√")
    if weird / max(1, total) > 0.20:
        return True
    return False


def scan():
    seen_hashes = {}
    catalog = []

    for class_dir in sorted(CURRICULUM_ROOT.iterdir()):
        if not class_dir.is_dir():
            continue
        class_label = class_dir.name  # e.g. "class 3"
        for pdf_path in sorted(class_dir.glob("*.pdf")):
            file_hash = sha256_file(pdf_path)
            is_dup = file_hash in seen_hashes
            dup_of = seen_hashes.get(file_hash)
            if not is_dup:
                seen_hashes[file_hash] = str(pdf_path.name)

            doc = fitz.open(pdf_path)
            page_count = len(doc)
            toc = doc.get_toc()  # list of [lvl, title, page]

            # Extract first 12 pages text locally to find Contents / Syllabus / Metadata
            front_pages = []
            legacy_font_detected = False
            for pno in range(min(12, page_count)):
                txt = doc[pno].get_text("text")
                if is_garbled_text(txt):
                    legacy_font_detected = True
                front_pages.append({"page": pno + 1, "text": txt[:2000]})

            fonts_sample = set()
            for pno in range(min(8, page_count)):
                for f in doc[pno].get_fonts():
                    if len(f) > 3 and f[3]:
                        fonts_sample.add(f[3])

            entry = {
                "class_folder": class_label,
                "filename": pdf_path.name,
                "size_bytes": pdf_path.stat().st_size,
                "sha256": file_hash,
                "is_duplicate": is_dup,
                "duplicate_of": dup_of,
                "page_count": page_count,
                "toc_count": len(toc),
                "toc": toc[:60],
                "legacy_font_suspected": legacy_font_detected,
                "fonts_sample": sorted(list(fonts_sample))[:15],
                "front_pages": front_pages,
            }
            catalog.append(entry)
            doc.close()

            status = f"DUP of {dup_of}" if is_dup else f"{page_count}p, TOC={len(toc)}, legacy={legacy_font_detected}"
            print(f"[{class_label}] {pdf_path.name} -> {status}")

    out_file = OUTPUT_DIR / "curriculum_scan.json"
    with open(out_file, "w", encoding="utf-8") as f:
        json.dump(catalog, f, ensure_ascii=False, indent=2)
    print(f"\nSaved scan report to {out_file} ({len(catalog)} files scanned)")


if __name__ == "__main__":
    scan()
