import json
import os
import urllib.error
import urllib.request
from pathlib import Path

DEFAULT_MODELS = ("gemini-2.5-flash", "gemini-2.5-flash-lite")


def load_gemini_api_key(repo_root: Path | None = None) -> str | None:
    key = os.environ.get("GEMINI_API_KEY", "").strip()
    if key:
        return key
    search_dirs = [repo_root] if repo_root else []
    search_dirs.append(Path.cwd())
    for d in search_dirs:
        if not d:
            continue
        env_file = d / ".env"
        if env_file.is_file():
            for line in env_file.read_text(encoding="utf-8", errors="replace").splitlines():
                line = line.strip()
                if not line or line.startswith("#") or "=" not in line:
                    continue
                k, v = line.split("=", 1)
                if k.strip() == "GEMINI_API_KEY":
                    val = v.strip().strip('"').strip("'")
                    if val:
                        return val
    return None


def list_supported_models(api_key: str, timeout: int = 8) -> list[str]:
    url = f"https://generativelanguage.googleapis.com/v1beta/models?key={api_key}"
    try:
        req = urllib.request.Request(url, method="GET")
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            data = json.loads(resp.read().decode("utf-8"))
        models = []
        for m in data.get("models", []):
            methods = m.get("supportedGenerationMethods", [])
            name = m.get("name", "")
            if "generateContent" in methods and name.startswith("models/gemini-"):
                short = name.split("/", 1)[1]
                if "embedding" not in short and "imagen" not in short:
                    models.append(short)
        return models
    except Exception:
        return []


def resolve_model(api_key: str) -> str:
    configured = os.environ.get("GEMINI_MODEL", "").strip()
    if configured and configured.lower() != "auto":
        return configured
    available = list_supported_models(api_key)
    for candidate in DEFAULT_MODELS:
        if candidate in available:
            return candidate
    if available:
        return available[0]
    return DEFAULT_MODELS[0]


def generate_text(prompt: str, api_key: str, model: str | None = None, timeout: int = 15) -> str | None:
    if not api_key:
        return None
    chosen = model or resolve_model(api_key)
    url = f"https://generativelanguage.googleapis.com/v1beta/models/{chosen}:generateContent?key={api_key}"
    payload = {
        "contents": [{"parts": [{"text": prompt}]}],
        "generationConfig": {"temperature": 0.2, "maxOutputTokens": 400},
    }
    try:
        req = urllib.request.Request(
            url,
            data=json.dumps(payload).encode("utf-8"),
            headers={"Content-Type": "application/json"},
            method="POST",
        )
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            data = json.loads(resp.read().decode("utf-8"))
        candidates = data.get("candidates", [])
        if not candidates:
            return None
        parts = candidates[0].get("content", {}).get("parts", [])
        text = "".join(p.get("text", "") for p in parts).strip()
        return text or None
    except (urllib.error.HTTPError, urllib.error.URLError, TimeoutError, json.JSONDecodeError):
        return None
