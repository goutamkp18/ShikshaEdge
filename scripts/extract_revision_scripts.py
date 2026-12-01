import hashlib
import importlib
import json
import sys
from pathlib import Path

ROOT = Path(r"D:\ShikshaEdge")
SCRIPTS_DIR = ROOT / "scripts"
OUT_ROOT = ROOT / "narration_scripts" / "revision_lectures"

sys.path.insert(0, str(SCRIPTS_DIR))
from data.hindi_lectures import HINDI_LECTURES

CLASS_MODULES = [
    "data.class_03",
    "data.class_04",
    "data.class_05",
    "data.class_06",
    "data.class_07",
]


def sha256_text(text: str) -> str:
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def build_en_script(ch: dict) -> str:
    title = ch["title"].strip()
    recap = ch["recap"].strip()
    example = ch["example"][0].strip()
    mistake = ch["mistake"][0].strip().rstrip(".")
    return (
        f"Let us revise {title}. {recap} "
        f"For example: {example} "
        f"Remember to avoid this common mistake: {mistake}."
    )


def build_kn_script(ch: dict) -> str:
    title_kn = ch["title_kn"].strip()
    recap_kn = ch["recap_kn"].strip()
    example_kn = ch["example"][1].strip()
    mistake_kn = ch["mistake"][1].strip().rstrip(".").rstrip("।")
    return (
        f"ಬನ್ನಿ, {title_kn} ಪಾಠವನ್ನು ಪುನರಾವರ್ತಿಸೋಣ. {recap_kn} "
        f"ಉದಾಹರಣೆಗೆ: {example_kn} "
        f"ನೆನಪಿಡಿ, ಈ ತಪ್ಪನ್ನು ಮಾಡಬೇಡಿ: {mistake_kn}."
    )


def build_hi_script(ch: dict) -> str:
    ch_id = ch["id"]
    if ch_id not in HINDI_LECTURES:
        raise KeyError(f"Missing Hindi lecture script for {ch_id}")
    return HINDI_LECTURES[ch_id].strip()


def extract_all() -> dict:
    OUT_ROOT.mkdir(parents=True, exist_ok=True)
    entries = []
    class_summary = {}

    for mod_name in CLASS_MODULES:
        mod = importlib.import_module(mod_name)
        meta = mod.CLASS_META
        class_id = meta["class_id"]
        class_folder = f"class_{meta['grade']:02d}"
        class_summary[class_folder] = {"chapters": 0, "scripts": 0, "chars": {"en": 0, "kn": 0, "hi": 0}}

        for subj in mod.SUBJECTS:
            subj_id = subj["id"]
            for ch in subj["chapters"]:
                ch_id = ch["id"]
                class_summary[class_folder]["chapters"] += 1
                ch_dir = OUT_ROOT / class_folder / subj_id / ch_id
                ch_dir.mkdir(parents=True, exist_ok=True)

                scripts = {
                    "en": build_en_script(ch),
                    "kn": build_kn_script(ch),
                    "hi": build_hi_script(ch),
                }

                for lang, text in scripts.items():
                    txt_path = ch_dir / f"{lang}.txt"
                    txt_path.write_text(text, encoding="utf-8")
                    char_count = len(text)
                    class_summary[class_folder]["scripts"] += 1
                    class_summary[class_folder]["chars"][lang] += char_count

                    entries.append({
                        "class_id": class_id,
                        "class_folder": class_folder,
                        "subject_id": subj_id,
                        "subject_name": subj["name"],
                        "chapter_id": ch_id,
                        "chapter_title": ch["title"],
                        "language": lang,
                        "script_path": txt_path.relative_to(ROOT).as_posix(),
                        "char_count": char_count,
                        "script_sha256": sha256_text(text),
                    })

    manifest = {
        "total_chapters": sum(v["chapters"] for v in class_summary.values()),
        "total_scripts": len(entries),
        "class_summary": class_summary,
        "scripts": entries,
    }
    manifest_path = OUT_ROOT / "manifest.json"
    manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"[OK] Extracted {manifest['total_scripts']} scripts across {manifest['total_chapters']} chapters -> {manifest_path}")
    return manifest


if __name__ == "__main__":
    extract_all()
