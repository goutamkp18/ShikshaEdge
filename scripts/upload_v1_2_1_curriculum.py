"""Upload and verify the 5 ShikshaEdge v1.2.1 curriculum ZIPs in Supabase Storage.

Reads credentials from environment variables or D:\\ShikshaEdge\\.env without printing secrets.
Uploads ONLY the 5 v1.2.1 curriculum ZIPs, refuses to overwrite existing objects with
differing content, and verifies remote sizes and downloaded SHA-256 checksums.
"""

from __future__ import annotations

import hashlib
import os
import sys
import urllib.error
import urllib.request
from pathlib import Path

ROOT_DIR = Path(r"D:\ShikshaEdge")
CURRICULUM_DIR = ROOT_DIR / "final_split_bundles" / "curriculum"
DOTENV_PATH = ROOT_DIR / ".env"
DEFAULT_SUPABASE_URL = "https://ckvjmsctfuzhykxxjqbh.supabase.co"
BUCKET = "curriculum-bundles"


def load_dotenv(path: Path) -> None:
    if not path.is_file():
        return
    for raw_line in path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, val = line.split("=", 1)
        key = key.strip()
        val = val.strip().strip('"').strip("'")
        if key and key not in os.environ:
            os.environ[key] = val


def sha256_file(path: Path) -> tuple[int, str]:
    h = hashlib.sha256()
    size = 0
    with path.open("rb") as f:
        while True:
            chunk = f.read(1024 * 1024)
            if not chunk:
                break
            h.update(chunk)
            size += len(chunk)
    return size, h.hexdigest()


def download_and_hash(url: str, headers: dict[str, str]) -> tuple[int, int, str]:
    req = urllib.request.Request(url, method="GET", headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=120) as resp:
            h = hashlib.sha256()
            size = 0
            while True:
                chunk = resp.read(1024 * 1024)
                if not chunk:
                    break
                h.update(chunk)
                size += len(chunk)
            return resp.status, size, h.hexdigest()
    except urllib.error.HTTPError as exc:
        if exc.code in (400, 404):
            return exc.code, 0, ""
        raise


def upload_object(url: str, data: bytes, service_key: str) -> int:
    req = urllib.request.Request(
        url,
        data=data,
        method="POST",
        headers={
            "apikey": service_key,
            "Authorization": f"Bearer {service_key}",
            "Content-Type": "application/zip",
            "x-upsert": "false",
        },
    )
    with urllib.request.urlopen(req, timeout=300) as resp:
        return resp.status


def main() -> int:
    load_dotenv(DOTENV_PATH)

    supabase_url = os.environ.get("SUPABASE_URL", DEFAULT_SUPABASE_URL).strip().rstrip("/")
    service_key = os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "").strip()
    if not service_key:
        print("BLOCKED: SUPABASE_SERVICE_ROLE_KEY is not set.")
        return 2

    items: list[tuple[str, Path, int, str]] = []
    print("[1/3] Computing local sizes and SHA-256 for 5 v1.2.1 curriculum ZIPs...")
    for grade in range(3, 8):
        num = f"0{grade}"
        local_path = CURRICULUM_DIR / f"class_{num}_curriculum_v1.2.1.zip"
        if not local_path.is_file():
            print(f"ERROR: Missing local file: {local_path}")
            return 1
        size, sha = sha256_file(local_path)
        storage_path = f"class_{num}/v1.2.1/class_{num}.zip"
        items.append((storage_path, local_path, size, sha))
        print(f"  OK  {local_path.name} -> {storage_path} ({size} B, sha256={sha})")

    auth_headers = {
        "apikey": service_key,
        "Authorization": f"Bearer {service_key}",
    }

    print(f"\n[2/3] Uploading 5 objects to {supabase_url} (bucket: {BUCKET})...")
    for storage_path, local_path, expected_size, expected_sha in items:
        obj_url = f"{supabase_url}/storage/v1/object/{BUCKET}/{storage_path}"
        status, remote_size, remote_sha = download_and_hash(obj_url, auth_headers)
        if status == 200:
            if remote_size == expected_size and remote_sha == expected_sha:
                print(f"  SKIP (already verified) {storage_path}")
                continue
            print(f"ERROR: {storage_path} already exists with DIFFERENT content. Refusing to overwrite.")
            return 3
        http_code = upload_object(obj_url, local_path.read_bytes(), service_key)
        print(f"  UPLOADED {storage_path} -> HTTP {http_code}")

    print("\n[3/3] Downloading and verifying all 5 remote objects...")
    for storage_path, _, expected_size, expected_sha in items:
        obj_url = f"{supabase_url}/storage/v1/object/{BUCKET}/{storage_path}"
        status, remote_size, remote_sha = download_and_hash(obj_url, auth_headers)
        if status != 200:
            print(f"ERROR: Verification GET failed for {storage_path} -> HTTP {status}")
            return 4
        if remote_size != expected_size or remote_sha != expected_sha:
            print(f"ERROR: Verification mismatch for {storage_path}: got ({remote_size}, {remote_sha}) != expected ({expected_size}, {expected_sha})")
            return 4
        print(f"  VERIFIED {storage_path} ({remote_size} B, sha256={remote_sha})")

    print("\nSUCCESS: All 5 v1.2.1 curriculum ZIPs uploaded and verified.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
