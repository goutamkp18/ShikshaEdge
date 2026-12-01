import datetime
import os
from pathlib import Path
from dotenv import load_dotenv
from elevenlabs.client import ElevenLabs

ROOT = Path(r"D:\ShikshaEdge")


def main():
    load_dotenv(ROOT / ".env")
    key = os.getenv("ELEVENLABS_API_KEY", "").strip()
    print("ELEVENLABS_API_KEY present:", bool(key))
    if not key:
        raise SystemExit(1)

    client = ElevenLabs(api_key=key)

    # 1. Subscription / Credits
    try:
        sub = client.user.subscription.get()
        used = getattr(sub, "character_count", None)
        limit = getattr(sub, "character_limit", None)
        rem = (limit - used) if (limit is not None and used is not None) else None
        reset_ts = getattr(sub, "next_character_count_reset_unix", None)
        reset_dt = (
            datetime.datetime.fromtimestamp(reset_ts, datetime.timezone.utc).isoformat()
            if reset_ts
            else None
        )
        print(
            f"Subscription: tier={getattr(sub, 'tier', None)} | status={getattr(sub, 'status', None)} | "
            f"used={used} | limit={limit} | remaining={rem} | next_reset_utc={reset_dt} | "
            f"can_extend={getattr(sub, 'can_extend_character_limit', None)}"
        )
    except Exception as e:
        print(f"Subscription check restricted/error: {type(e).__name__}: {str(e)[:200]}")

    # 2. Models
    try:
        models = client.models.list()
        by_id = {m.model_id: m for m in models}
        for mid in ("eleven_multilingual_v2", "eleven_v3"):
            m = by_id.get(mid)
            if m:
                langs = [l.language_id for l in (getattr(m, "languages", None) or [])]
                rates = getattr(m, "model_rates", None)
                print(
                    f"Model {mid}: tts={getattr(m, 'can_do_text_to_speech', None)} | "
                    f"langs={len(langs)} | en={'en' in langs} | hi={'hi' in langs} | kn={'kn' in langs} | rates={rates}"
                )
            else:
                print(f"Model {mid}: NOT FOUND")
    except Exception as e:
        print(f"Models check restricted/error: {type(e).__name__}: {str(e)[:200]}")

    # 3. Voices
    for vname, vid in [
        ("Rachel", "21m00Tcm4TlvDq8ikWAM"),
        ("Adam", "pNInz6obpgDQGcFmaJgB"),
        ("Sarah", "EXAVITQu4vr4xnSDxMaL"),
    ]:
        try:
            v = client.voices.get(voice_id=vid)
            print(f"Voice {vname} ({vid}): OK -> name={getattr(v, 'name', None)}, category={getattr(v, 'category', None)}")
        except Exception as e:
            print(f"Voice {vname} ({vid}): restricted/error -> {type(e).__name__}: {str(e)[:180]}")


if __name__ == "__main__":
    main()
