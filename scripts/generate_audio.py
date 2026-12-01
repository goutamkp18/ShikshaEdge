import json
import os
from pathlib import Path
import urllib.request

SCRIPTS_DIR = Path(r"D:\ShikshaEdge\narration_scripts")
ELEVENLABS_API_KEY = os.environ.get("ELEVENLABS_API_KEY", "").strip()
DEFAULT_VOICE_ID = os.environ.get("ELEVENLABS_VOICE_ID", "21m00Tcm4TlvDq8ikWAM")  # Rachel


def main():
    if not ELEVENLABS_API_KEY:
        print("[AudioGenerator] ELEVENLABS_API_KEY not set in environment.")
        print("[AudioGenerator] Skipping MP3 generation (silent placeholder MP3s are strictly prohibited).")
        print("[AudioGenerator] Narration scripts are ready in:", SCRIPTS_DIR)
        for p in sorted(SCRIPTS_DIR.glob("*.json")):
            data = json.loads(p.read_text(encoding="utf-8"))
            print(f"  - {p.name}: {len(data)} chapters (audio_status: pending)")
        return

    out_audio = Path(r"D:\ShikshaEdge\bundle_audio")
    out_audio.mkdir(parents=True, exist_ok=True)
    for p in sorted(SCRIPTS_DIR.glob("*.json")):
        data = json.loads(p.read_text(encoding="utf-8"))
        for item in data[:2]:  # Test sample pronunciation first before batch
            for lang_key, path_key in [("en_script", "target_en_file"), ("kn_script", "target_kn_file")]:
                text = item[lang_key]
                target = out_audio / item[path_key]
                target.parent.mkdir(parents=True, exist_ok=True)
                req = urllib.request.Request(
                    f"https://api.elevenlabs.io/v1/text-to-speech/{DEFAULT_VOICE_ID}",
                    data=json.dumps({"text": text, "model_id": "eleven_multilingual_v2"}).encode("utf-8"),
                    headers={"xi-api-key": ELEVENLABS_API_KEY, "Content-Type": "application/json"},
                )
                with urllib.request.urlopen(req) as resp:
                    target.write_bytes(resp.read())
                print(f"[AudioGenerator] Generated {target}")


if __name__ == "__main__":
    main()
