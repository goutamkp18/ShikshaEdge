import re
from pathlib import Path

SENSITIVE_FILENAME_PATTERNS = [
    re.compile(r"(^|/)\.env(\.|$)", re.IGNORECASE),
    re.compile(r"\.(pem|key|p12|pfx|jks|keystore)$", re.IGNORECASE),
    re.compile(r"(^|/).*(secret|credential|service[_-]?account|google-services).*\.json$", re.IGNORECASE),
    re.compile(r"(^|/)id_(rsa|ed25519|ecdsa)$", re.IGNORECASE),
]

SECRET_VALUE_PATTERNS = [
    (re.compile(r"AIza[0-9A-Za-z\-_]{35}"), "[REDACTED_GOOGLE_API_KEY]"),
    (re.compile(r"sk-[A-Za-z0-9\-_]{20,}"), "[REDACTED_API_KEY]"),
    (re.compile(r"sb_secret_[A-Za-z0-9\-_]+"), "[REDACTED_SUPABASE_SECRET]"),
    (re.compile(r"sb_publishable_[A-Za-z0-9\-_]+"), "[REDACTED_SUPABASE_PUBLISHABLE]"),
    (re.compile(r"gh[pousr]_[A-Za-z0-9]{20,}"), "[REDACTED_GITHUB_TOKEN]"),
    (re.compile(r"eyJ[A-Za-z0-9_\-]{10,}\.eyJ[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{10,}"), "[REDACTED_JWT]"),
    (re.compile(r"(?i)(Bearer\s+)[A-Za-z0-9\-_.]{12,}"), r"\1[REDACTED_TOKEN]"),
    (re.compile(r"(?i)((?:api_?key|secret|password|passwd|token|private_?key)\s*[:=]\s*['\"]?)([^'\"\s\n]{6,})(['\"]?)"), r"\1[REDACTED]\3"),
]


def is_sensitive_path(file_path: str) -> bool:
    norm = file_path.replace("\\", "/").strip()
    return any(p.search(norm) for p in SENSITIVE_FILENAME_PATTERNS)


def redact_secrets(text: str) -> str:
    if not text:
        return text
    out = text
    for pattern, repl in SECRET_VALUE_PATTERNS:
        out = pattern.sub(repl, out)
    return out


def sanitize_diff_for_ai(files: list[str], diff_text: str, max_chars: int = 8000) -> tuple[list[str], str, list[str]]:
    """Filters out sensitive files and redacts secret values from diff text."""
    safe_files = []
    skipped_sensitive = []
    for f in files:
        if is_sensitive_path(f):
            skipped_sensitive.append(f)
        else:
            safe_files.append(f)

    # Filter diff sections belonging to sensitive files
    filtered_chunks = []
    current_skip = False
    for line in diff_text.splitlines(keepends=True):
        if line.startswith("diff --git "):
            # diff --git a/path b/path
            parts = line.strip().split(" b/", 1)
            fpath = parts[1] if len(parts) == 2 else ""
            current_skip = is_sensitive_path(fpath)
            if current_skip:
                filtered_chunks.append(f"[SENSITIVE FILE DIFF OMITTED: {Path(fpath).name}]\n")
                continue
        if not current_skip:
            filtered_chunks.append(line)

    sanitized = redact_secrets("".join(filtered_chunks))
    if len(sanitized) > max_chars:
        sanitized = sanitized[:max_chars] + "\n... [DIFF TRUNCATED] ..."
    return safe_files, sanitized, skipped_sensitive
