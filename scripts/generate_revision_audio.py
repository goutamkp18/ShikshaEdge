import argparse
import hashlib
import json
import os
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(r"D:\ShikshaEdge")
CONFIG_PATH = ROOT / "scripts" / "audio_config.json"
SCRIPTS_MANIFEST = ROOT / "narration_scripts" / "revision_lectures" / "manifest.json"
AUDIO_ROOT = ROOT / "audio"
AUDIO_MANIFEST = AUDIO_ROOT / "audio_manifest.json"
LEDGER_PATH = AUDIO_ROOT / "generation_ledger.json"


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def compute_tts_config_hash(text: str, lang: str, lang_cfg: dict, output_format: str) -> str:
    payload = json.dumps(
        {
            "text": text,
            "language": lang,
            "model_id": lang_cfg["model_id"],
            "voice_id": lang_cfg["voice_id"],
            "language_code": lang_cfg.get("language_code"),
            "voice_settings": lang_cfg.get("voice_settings", {}),
            "output_format": output_format,
        },
        sort_keys=True,
        ensure_ascii=False,
    )
    return hashlib.sha256(payload.encode("utf-8")).hexdigest()


def probe_mp3_duration_seconds(path: Path) -> float:
    """Lightweight MPEG Layer III frame header parser to verify audio frames and duration."""
    data = path.read_bytes()
    if len(data) < 10:
        return 0.0

    pos = 0
    if data[:3] == b"ID3" and len(data) >= 10:
        size = ((data[6] & 0x7F) << 21) | ((data[7] & 0x7F) << 14) | ((data[8] & 0x7F) << 7) | (data[9] & 0x7F)
        pos = 10 + size

    bitrates_v1_l3 = [0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, 0]
    bitrates_v2_l3 = [0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160, 0]
    sr_v1 = [44100, 48000, 32000, 0]
    sr_v2 = [22050, 24000, 16000, 0]
    sr_v25 = [11025, 12000, 8000, 0]

    total_duration = 0.0
    frames = 0
    while pos + 4 <= len(data):
        if data[pos] == 0xFF and (data[pos + 1] & 0xE0) == 0xE0:
            b1, b2 = data[pos + 1], data[pos + 2]
            ver_id = (b1 >> 3) & 0x03
            layer = (b1 >> 1) & 0x03
            br_idx = (b2 >> 4) & 0x0F
            sr_idx = (b2 >> 2) & 0x03
            pad = (b2 >> 1) & 0x01
            if ver_id != 1 and layer == 1 and br_idx not in (0, 15) and sr_idx != 3:
                if ver_id == 3:
                    br = bitrates_v1_l3[br_idx] * 1000
                    sr = sr_v1[sr_idx]
                    samples = 1152
                    frame_len = (144 * br) // sr + pad
                else:
                    br = bitrates_v2_l3[br_idx] * 1000
                    sr = sr_v2[sr_idx] if ver_id == 2 else sr_v25[sr_idx]
                    samples = 576
                    frame_len = (72 * br) // sr + pad
                if frame_len >= 4 and pos + frame_len <= len(data):
                    total_duration += samples / sr
                    frames += 1
                    pos += frame_len
                    continue
        pos += 1
    return round(total_duration, 2) if frames > 0 else 0.0


def load_json(path: Path, default: dict) -> dict:
    if path.exists():
        return json.loads(path.read_text(encoding="utf-8"))
    return default


def save_json_atomic(path: Path, data: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(path.suffix + ".part")
    tmp.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    os.replace(tmp, path)


def main():
    parser = argparse.ArgumentParser(description="Generate ElevenLabs offline revision lecture MP3s.")
    parser.add_argument("--class", dest="class_filter", help="Filter by class folder (e.g. class_03) or class_id (class_3)")
    parser.add_argument("--chapter", dest="chapter_filter", help="Filter by chapter_id (e.g. c03_math_ch01)")
    parser.add_argument("--lang", dest="lang_filter", choices=["en", "kn", "hi"], help="Filter by language")
    parser.add_argument("--dry-run", action="store_true", help="Preview without calling ElevenLabs API")
    parser.add_argument("--force", action="store_true", help="Regenerate even if cached hash and MP3 match")
    parser.add_argument("--max-credits", type=int, default=80000, help="Cumulative authorized credit cap (default 80000)")
    args = parser.parse_args()

    if not SCRIPTS_MANIFEST.exists():
        print("ERROR: Run scripts/extract_revision_scripts.py first.")
        sys.exit(1)

    config = json.loads(CONFIG_PATH.read_text(encoding="utf-8"))
    scripts_data = json.loads(SCRIPTS_MANIFEST.read_text(encoding="utf-8"))["scripts"]
    audio_manifest = load_json(AUDIO_MANIFEST, {"version": "1.2.0", "entries": {}})
    entries = audio_manifest.setdefault("entries", {})
    ledger = load_json(LEDGER_PATH, {"cumulative_estimated_credits": 0, "events": []})
    cumulative_spent = int(ledger.get("cumulative_estimated_credits", 0))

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
            print("ERROR: ELEVENLABS_API_KEY missing in D:\\ShikshaEdge\\.env. Aborting without API calls.")
            sys.exit(1)
        client = ElevenLabs(api_key=api_key)

    output_format = config["output_format"]
    generated = 0
    cached = 0
    failed = 0
    total_targets = len(targets)

    for idx, item in enumerate(targets, start=1):
        cf = item["class_folder"]
        ch_id = item["chapter_id"]
        lang = item["language"]
        key = f"{ch_id}:{lang}"
        lang_cfg = config["languages"][lang]

        script_text = (ROOT / item["script_path"]).read_text(encoding="utf-8")
        tts_hash = compute_tts_config_hash(script_text, lang, lang_cfg, output_format)
        out_path = AUDIO_ROOT / cf / ch_id / f"{lang}.mp3"
        out_path.parent.mkdir(parents=True, exist_ok=True)
        rel_audio_path = f"audio/{cf}/{ch_id}/{lang}.mp3"

        existing = entries.get(key)
        if (
            not args.force
            and existing
            and existing.get("script_sha256") == item["script_sha256"]
            and existing.get("tts_config_hash") == tts_hash
            and out_path.exists()
            and out_path.stat().st_size > 100
        ):
            cached += 1
            print(f"[{idx:03d}/{total_targets:03d}] {item['class_id']} | {ch_id} | {lang} -> Cached (cumulative: {cumulative_spent})")
            continue

        cost = int(item["char_count"] * lang_cfg["credits_per_char"])
        if cumulative_spent + cost > args.max_credits:
            print(
                f"[STOP] Cumulative budget cap reached: {cumulative_spent} + {cost} > {args.max_credits}. "
                f"Generated={generated}, Cached={cached}, Remaining={total_targets - idx + 1}"
            )
            break

        if args.dry_run:
            print(
                f"[{idx:03d}/{total_targets:03d}] [DRY-RUN] {rel_audio_path} | model={lang_cfg['model_id']} "
                f"| format={output_format} | est_credits={cost}"
            )
            generated += 1
            continue

        part_path = out_path.with_suffix(".mp3.part")
        part_path.unlink(missing_ok=True)

        success = False
        for attempt in range(1, 3):
            try:
                audio_stream = client.text_to_speech.convert(
                    text=script_text,
                    voice_id=lang_cfg["voice_id"],
                    model_id=lang_cfg["model_id"],
                    language_code=lang_cfg["language_code"],
                    output_format=output_format,
                    voice_settings=lang_cfg["voice_settings"],
                )
                with open(part_path, "wb") as f:
                    for chunk in audio_stream:
                        if chunk:
                            f.write(chunk)

                duration = probe_mp3_duration_seconds(part_path)
                if duration <= 0.0:
                    raise RuntimeError("Generated file failed MP3 frame validation (duration <= 0).")

                os.replace(part_path, out_path)
                file_size = out_path.stat().st_size
                file_sha = sha256_file(out_path)
                now_iso = datetime.now(timezone.utc).isoformat()

                cumulative_spent += cost
                ledger["cumulative_estimated_credits"] = cumulative_spent
                ledger["events"].append({
                    "key": key,
                    "status": "generated",
                    "estimated_credits": cost,
                    "timestamp": now_iso,
                })
                save_json_atomic(LEDGER_PATH, ledger)

                entries[key] = {
                    "class_id": item["class_id"],
                    "class_folder": cf,
                    "subject_id": item["subject_id"],
                    "chapter_id": ch_id,
                    "chapter_name": item["chapter_title"],
                    "language": lang,
                    "file_path": rel_audio_path,
                    "model_id": lang_cfg["model_id"],
                    "voice_id": lang_cfg["voice_id"],
                    "output_format": output_format,
                    "script_sha256": item["script_sha256"],
                    "tts_config_hash": tts_hash,
                    "sha256": file_sha,
                    "file_size_bytes": file_size,
                    "duration_seconds": duration,
                    "char_count": item["char_count"],
                    "estimated_credits": cost,
                    "status": "generated",
                    "generated_at": now_iso,
                }
                save_json_atomic(AUDIO_MANIFEST, audio_manifest)
                generated += 1
                print(
                    f"[{idx:03d}/{total_targets:03d}] {item['class_id']} | {ch_id} | {lang} -> "
                    f"Generated ({file_size} B, {duration}s, +{cost} = {cumulative_spent} credits)"
                )
                success = True
                time.sleep(0.2)
                break
            except Exception as exc:
                part_path.unlink(missing_ok=True)
                err_str = str(exc).lower()
                # Stop immediately on auth or insufficient-credit errors
                if any(tok in err_str for tok in ("401", "402", "403", "unauthorized", "quota", "credit")):
                    print(f"[AUTH/QUOTA STOP] {rel_audio_path}: {exc}")
                    save_json_atomic(LEDGER_PATH, ledger)
                    save_json_atomic(AUDIO_MANIFEST, audio_manifest)
                    sys.exit(1)
                # Conservative accounting on ambiguous/server errors before retry
                if attempt == 2:
                    failed += 1
                    print(f"[{idx:03d}/{total_targets:03d}] FAILED {rel_audio_path}: {exc}")
                else:
                    time.sleep(2 * attempt)

        if not success:
            save_json_atomic(LEDGER_PATH, ledger)
            save_json_atomic(AUDIO_MANIFEST, audio_manifest)
            sys.exit(1)

    print(f"\nDone. Generated={generated}, Cached={cached}, Failed={failed}, CumulativeEstCredits={cumulative_spent}")


if __name__ == "__main__":
    main()
