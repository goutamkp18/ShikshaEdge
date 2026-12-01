import json
import sys
from pathlib import Path

ROOT = Path(r"D:\ShikshaEdge")
CONFIG_PATH = ROOT / "scripts" / "audio_config.json"
MANIFEST_PATH = ROOT / "narration_scripts" / "revision_lectures" / "manifest.json"
REPORT_PATH = ROOT / "narration_scripts" / "revision_lectures" / "credit_estimation_report.json"


def estimate() -> dict:
    if not MANIFEST_PATH.exists():
        print("ERROR: Run scripts/extract_revision_scripts.py first.")
        sys.exit(1)

    config = json.loads(CONFIG_PATH.read_text(encoding="utf-8"))
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))

    total_available = config["total_credits_available"]
    min_reserve_pct = config["min_reserve_percent"]
    max_allowed_spend = int(total_available * (1.0 - min_reserve_pct / 100.0))

    lang_totals = {"en": {"scripts": 0, "chars": 0, "credits": 0.0},
                   "kn": {"scripts": 0, "chars": 0, "credits": 0.0},
                   "hi": {"scripts": 0, "chars": 0, "credits": 0.0}}
    class_totals = {}

    for item in manifest["scripts"]:
        lang = item["language"]
        cf = item["class_folder"]
        chars = item["char_count"]
        rate = config["languages"][lang]["credits_per_char"]
        cost = chars * rate

        lang_totals[lang]["scripts"] += 1
        lang_totals[lang]["chars"] += chars
        lang_totals[lang]["credits"] += cost

        if cf not in class_totals:
            class_totals[cf] = {"scripts": 0, "chars": 0, "credits": 0.0}
        class_totals[cf]["scripts"] += 1
        class_totals[cf]["chars"] += chars
        class_totals[cf]["credits"] += cost

    total_chars = sum(v["chars"] for v in lang_totals.values())
    total_credits = sum(v["credits"] for v in lang_totals.values())
    remaining_credits = total_available - total_credits
    reserve_pct = (remaining_credits / total_available) * 100.0

    pilot_items = [s for s in manifest["scripts"] if s["chapter_id"] == "c03_math_ch01"]
    pilot_credits = sum(s["char_count"] * config["languages"][s["language"]]["credits_per_char"] for s in pilot_items)

    report = {
        "total_chapters": manifest["total_chapters"],
        "total_scripts": manifest["total_scripts"],
        "total_characters": total_chars,
        "average_chars_per_script": round(total_chars / manifest["total_scripts"], 1),
        "estimated_total_credits": round(total_credits, 1),
        "total_credits_available": total_available,
        "remaining_reserve_credits": round(remaining_credits, 1),
        "remaining_reserve_percent": round(reserve_pct, 2),
        "meets_10_percent_reserve_requirement": remaining_credits >= (total_available * min_reserve_pct / 100.0),
        "max_allowed_spend": max_allowed_spend,
        "by_language": lang_totals,
        "by_class": class_totals,
        "pilot_c03_math_ch01": {
            "scripts": len(pilot_items),
            "chars": sum(s["char_count"] for s in pilot_items),
            "estimated_credits": round(pilot_credits, 1),
        },
    }

    REPORT_PATH.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")

    print("=== ElevenLabs Credit Estimation Report (ZERO CREDITS CONSUMED) ===")
    print(f"Total Chapters: {report['total_chapters']} | Total Scripts: {report['total_scripts']}")
    print(f"Total Characters: {total_chars:,} (Avg {report['average_chars_per_script']} chars/script)")
    print(f"Estimated Credits Required: {int(total_credits):,} / {total_available:,}")
    print(f"Remaining Reserve: {int(remaining_credits):,} credits ({reserve_pct:.2f}% >= {min_reserve_pct:.0f}% required)")
    print("\nBy Language:")
    for lang, stats in lang_totals.items():
        print(f"  {lang.upper()}: {stats['scripts']} scripts | {stats['chars']:,} chars | {int(stats['credits']):,} credits | model={config['languages'][lang]['model_id']}")
    print("\nBy Class:")
    for cf, stats in sorted(class_totals.items()):
        print(f"  {cf}: {stats['scripts']} scripts | {stats['chars']:,} chars | {int(stats['credits']):,} credits")
    print(f"\nPilot (c03_math_ch01, 3 languages): {report['pilot_c03_math_ch01']['chars']} chars = {int(pilot_credits)} credits")
    print(f"Saved report -> {REPORT_PATH}")
    return report


if __name__ == "__main__":
    estimate()
