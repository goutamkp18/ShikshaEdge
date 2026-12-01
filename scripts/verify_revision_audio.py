import hashlib
import json
import sys
from pathlib import Path

ROOT = Path(r"D:\ShikshaEdge")
SCRIPTS_MANIFEST = ROOT / "narration_scripts" / "revision_lectures" / "manifest.json"
AUDIO_ROOT = ROOT / "audio"
AUDIO_MANIFEST = AUDIO_ROOT / "audio_manifest.json"
REPORT_PATH = AUDIO_ROOT / "verification_report.json"

sys.path.insert(0, str(ROOT / "scripts"))
from generate_revision_audio import probe_mp3_duration_seconds


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def verify(require_all: bool = False) -> None:
    if not AUDIO_MANIFEST.exists():
        print("INFO: audio/audio_manifest.json not found yet (no audio generated yet).")
        if require_all:
            sys.exit(1)
        return

    scripts = json.loads(SCRIPTS_MANIFEST.read_text(encoding="utf-8"))["scripts"]
    audio_data = json.loads(AUDIO_MANIFEST.read_text(encoding="utf-8")).get("entries", {})

    # Check for leftover .part files
    leftover_parts = list(AUDIO_ROOT.rglob("*.part"))
    assert not leftover_parts, f"Incomplete .part files found: {leftover_parts}"

    verified = 0
    missing = 0
    by_class = {}
    by_lang = {"en": 0, "kn": 0, "hi": 0}
    total_duration = 0.0
    total_bytes = 0

    for item in scripts:
        key = f"{item['chapter_id']}:{item['language']}"
        entry = audio_data.get(key)
        if not entry:
            missing += 1
            continue

        assert "_q_" not in entry["chapter_id"], f"Forbidden quiz audio detected: {key}"
        mp3_path = ROOT / entry["file_path"]
        assert mp3_path.exists(), f"Missing MP3 file: {mp3_path}"
        actual_size = mp3_path.stat().st_size
        assert actual_size == entry["file_size_bytes"] and actual_size > 100
        actual_sha = sha256_file(mp3_path)
        assert actual_sha == entry["sha256"], f"SHA-256 mismatch on {mp3_path}"
        duration = probe_mp3_duration_seconds(mp3_path)
        assert duration > 0.0, f"Invalid/unplayable MP3 duration on {mp3_path}"

        verified += 1
        cf = item["class_folder"]
        by_class[cf] = by_class.get(cf, 0) + 1
        by_lang[item["language"]] += 1
        total_duration += duration
        total_bytes += actual_size

    report = {
        "verified_mp3_files": verified,
        "missing_or_pending": missing,
        "expected_total": len(scripts),
        "by_class": by_class,
        "by_language": by_lang,
        "total_duration_seconds": round(total_duration, 2),
        "total_size_bytes": total_bytes,
    }
    REPORT_PATH.write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(f"[PASS] Verified {verified} MP3 audio files ({round(total_duration, 1)}s, {total_bytes} B). Pending: {missing}/{len(scripts)}.")
    if require_all and missing > 0:
        sys.exit(1)


if __name__ == "__main__":
    verify(require_all=("--all" in sys.argv))
