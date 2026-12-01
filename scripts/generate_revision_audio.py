import argparse
import hashlib
import json
import os
import sys
import time
from pathlib import Path

ROOT = Path(r"D:\ShikshaEdge")
CONFIG_PATH = ROOT / "scripts" / "audio_config.json"
SCRIPTS_MANIFEST = ROOT / "narration_scripts" / "revision_lectures" / "manifest.json"
AUDIO_ROOT = ROOT / "audio"
AUDIO_MANIFEST = AUDIO_ROOT / "audio_manifest.json"


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def load_audio_manifest() -> dict:
    if AUDIO_MANIFEST.exists():
        return json.loads(AUDIO_MANIFEST.read_text(encoding="utf-8"))
    return {"version": "1.2.0", "entries": {}}


def save_audio_manifest(manifest: dict) -> None:
    AUDIO_ROOT.mkdir(parents=True, exist_ok=True)
    AUDIO_MANIFEST.write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description="Generate ElevenLabs offline revision lecture MP3s.")
    parser.add_argument("--class", dest="class_filter", help="Filter by class folder (e.g. class_03) or class_id (class_3)")
    parser.add_argument("--chapter", dest="chapter_filter", help="Filter by chapter_id (e.g. c03_math_ch01)")
    parser.add_argument("--lang", dest="lang_filter", choices=["en", "kn", "hi"], help="Filter by language")
    parser.add_argument("--dry-run", action="store_true", help="Preview what would be generated without calling ElevenLabs API")
    parser.add_argument("--force", action="store_true", help="Regenerate even if cached script_sha256 and MP3 already exist")
    parser.add_argument("--max-credits", type=int, default=118800, help="Hard safety cap on credits for this run (default 90%% of 132,000)")
    args = parser.parse_args()

    if not SCRIPTS_MANIFEST.exists():
        print("ERROR: Run scripts/extract_revision_scripts.py first.")
        sys.exit(1)

    config = json.loads(CONFIG_PATH.read_text(encoding="utf-8"))
    scripts_data = json.loads(SCRIPTS_MANIFEST.read_text(encoding="utf-8"))["scripts"]
    audio_manifest = load_audio_manifest()
    entries = audio_manifest.setdefault("entries", {})

    # Filter targets
    targets = []
    for item in scripts_data:
        if args.class_filter and args.class_filter not in (item["class_folder"], item["class_id"]):
            continue
        if args.chapter_filter and item["chapter_id"] != args.chapter_filter:
            continue
        if args.lang_filter and item["language"] != args.lang_filter:
            continue
        targets.append(item)

    if not targets:
        print("No matching scripts found for filters.")
        sys.exit(0)

    client = None
    if not args.dry_run:
        from dotenv import load_dotenv
        from elevenlabs.client import ElevenLabs

        load_dotenv(ROOT / ".env")
        api_key = os.getenv("ELEVENLABS_API_KEY", "").strip()
        if not api_key:
            print("ERROR: ELEVENLABS_API_KEY missing in .env. Aborting without API calls.")
            sys.exit(1)
        client = ElevenLabs(api_key=api_key)

    credits_used = 0
    generated = 0
    skipped = 0

    for item in targets:
        cf = item["class_folder"]
        ch_id = item["chapter_id"]
        lang = item["language"]
        key = f"{ch_id}:{lang}"

        out_path = AUDIO_ROOT / cf / ch_id / f"{lang}.mp3"
        out_path.parent.mkdir(parents=True, exist_ok=True)
        rel_audio_path = f"audio/{cf}/{ch_id}/{lang}.mp3"

        existing = entries.get(key)
        if (
            not args.force
            and existing
            and existing.get("script_sha256") == item["script_sha256"]
            and out_path.exists()
            and out_path.stat().st_size > 0
        ):
            skipped += 1
            continue

        lang_cfg = config["languages"][lang]
        cost = int(item["char_count"] * lang_cfg["credits_per_char"])
        if credits_used + cost > args.max_credits:
            print(f"[STOP] Reached --max-credits limit ({args.max_credits}). Generated {generated}, skipped {skipped}.")
            break

        if args.dry_run:
            print(f"[DRY-RUN] Would generate {rel_audio_path} | model={lang_cfg['model_id']} | voice={lang_cfg['voice_id']} | chars={item['char_count']} | est_credits={cost}")
            credits_used += cost
            generated += 1
            continue

        script_text = (ROOT / item["script_path"]).read_text(encoding="utf-8")
        try:
            audio_stream = client.text_to_speech.convert(
                text=script_text,
                voice_id=lang_cfg["voice_id"],
                model_id=lang_cfg["model_id"],
                language_code=lang_cfg["language_code"],
                output_format=config["output_format"],
                voice_settings=lang_cfg["voice_settings"],
            )
            with open(out_path, "wb") as f:
                for chunk in audio_stream:
                    if chunk:
                        f.write(chunk)

            file_size = out_path.stat().st_size
            file_sha = sha256_file(out_path)
            entries[key] = {
                "chapter_id": ch_id,
                "class_id": item["class_id"],
                "class_folder": cf,
                "language": lang,
                "file_path": rel_audio_path,
                "file_size_bytes": file_size,
                "sha256": file_sha,
                "script_sha256": item["script_sha256"],
                "model_id": lang_cfg["model_id"],
                "voice_id": lang_cfg["voice_id"],
            }
            save_audio_manifest(audio_manifest)
            credits_used += cost
            generated += 1
            print(f"[OK] {rel_audio_path} ({file_size} B, ~{cost} credits)")
            time.sleep(0.2)
        except Exception as e:
            print(f"[ERROR] Failed {rel_audio_path}: {e}")
            save_audio_manifest(audio_manifest)
            sys.exit(1)

    print(f"\nDone. Generated={generated}, Cached/Skipped={skipped}, EstCredits={credits_used}")


if __name__ == "__main__":
    main()
