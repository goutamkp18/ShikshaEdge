import hashlib
import json
import sys
from pathlib import Path

ROOT = Path(r"D:\ShikshaEdge")
SCRIPTS_MANIFEST = ROOT / "narration_scripts" / "revision_lectures" / "manifest.json"
AUDIO_MANIFEST = ROOT / "audio" / "audio_manifest.json"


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

    verified = 0
    missing = 0
    for item in scripts:
        key = f"{item['chapter_id']}:{item['language']}"
        entry = audio_data.get(key)
        if not entry:
            missing += 1
            continue

        # Ensure strictly revision lectures (no quiz audio)
        assert "_q_" not in entry["chapter_id"], f"Forbidden quiz audio detected: {key}"

        mp3_path = ROOT / entry["file_path"]
        assert mp3_path.exists(), f"Missing MP3 file: {mp3_path}"
        actual_size = mp3_path.stat().st_size
        assert actual_size > 100, f"Invalid/empty MP3 file: {mp3_path} ({actual_size} B)"
        assert actual_size == entry["file_size_bytes"], f"Size mismatch on {mp3_path}"
        actual_sha = sha256_file(mp3_path)
        assert actual_sha == entry["sha256"], f"SHA-256 mismatch on {mp3_path}"
        verified += 1

    print(f"[PASS] Verified {verified} MP3 audio files. Missing/Pending: {missing} / {len(scripts)}.")
    if require_all and missing > 0:
        sys.exit(1)


if __name__ == "__main__":
    req_all = "--all" in sys.argv
    verify(require_all=req_all)
