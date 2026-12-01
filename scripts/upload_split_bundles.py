"""Upload and verify the 10 ShikshaEdge v1.2.0 split curriculum & audio ZIPs in Supabase Storage.

Reads credentials from environment variables or D:\\ShikshaEdge\\.env without printing secrets.
Validates local sizes and SHA-256 hashes against publication_metadata_v1.2.0.json,
refuses to overwrite existing objects with differing content, uploads missing objects,
and verifies remote sizes and downloaded SHA-256 checksums.
"""

from __future__ import annotations

import hashlib
import json
import os
import sys
import urllib.error
import urllib.request
from pathlib import Path

ROOT_DIR = Path(r"D:\ShikshaEdge")
SPLIT_DIR = ROOT_DIR / "final_split_bundles"
METADATA_PATH = SPLIT_DIR / "publication_metadata_v1.2.0.json"
DOTENV_PATH = ROOT_DIR / ".env"

DEFAULT_SUPABASE_URL = "https://ckvjmsctfuzhykxxjqbh.supabase.co"
BUCKET = "curriculum-bundles"


def load_dotenv(path: Path) -> None:
    """Load key=value pairs from .env into os.environ if not already set."""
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
    """Return (byte_size, hex_sha256) for a local file."""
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


def local_path_for_entry(entry: dict) -> Path:
    """Resolve the local ZIP path corresponding to a publication_metadata_v1.2.0.json entry."""
    class_num = entry["class_id"].replace("class_", "").zfill(2)
    bundle_type = entry["bundle_type"]
    if bundle_type == "curriculum":
        return SPLIT_DIR / "curriculum" / f"class_{class_num}_curriculum_v1.2.0.zip"
    if bundle_type == "audio":
        return SPLIT_DIR / "audio" / f"class_{class_num}_audio_v1.2.0.zip"
    raise ValueError(f"Unsupported bundle_type: {bundle_type}")


def download_and_hash(url: str, headers: dict[str, str]) -> tuple[int, int, str]:
    """GET a remote object and return (http_status, byte_size, hex_sha256).

    Returns (status, 0, '') on 404/400 not-found.
    """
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
    """Upload bytes to Supabase Storage without x-upsert so existing objects are never overwritten."""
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

    if not METADATA_PATH.is_file():
        print(f"ERROR: Metadata file not found: {METADATA_PATH}")
        return 1

    entries = json.loads(METADATA_PATH.read_text(encoding="utf-8"))
    if len(entries) != 10:
        print(f"ERROR: Expected 10 entries in {METADATA_PATH}, found {len(entries)}")
        return 1

    print("[1/3] Validating all 10 local split ZIPs against publication_metadata_v1.2.0.json...")
    items: list[tuple[dict, Path]] = []
    for entry in entries:
        local_path = local_path_for_entry(entry)
        if not local_path.is_file():
            print(f"ERROR: Missing local file: {local_path}")
            return 1
        actual_size, actual_sha = sha256_file(local_path)
        expected_size = int(entry["file_size_bytes"])
        expected_sha = str(entry["sha256_hash"]).lower()
        if actual_size != expected_size or actual_sha != expected_sha:
            print(
                f"ERROR: Local checksum/size mismatch for {local_path.name}: "
                f"got size={actual_size}, sha256={actual_sha}; "
                f"expected size={expected_size}, sha256={expected_sha}"
            )
            return 1
        print(f"  OK  {local_path.name} ({actual_size} B, sha256={actual_sha[:12]}...)")
        items.append((entry, local_path))

    supabase_url = os.environ.get("SUPABASE_URL", DEFAULT_SUPABASE_URL).strip().rstrip("/")
    service_key = os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "").strip()

    if not service_key:
        print(
            "\nBLOCKED: SUPABASE_SERVICE_ROLE_KEY is not set in D:\\ShikshaEdge\\.env "
            "or the current environment."
        )
        print("Set SUPABASE_SERVICE_ROLE_KEY in D:\\ShikshaEdge\\.env and re-run:")
        print("  python scripts/upload_split_bundles.py")
        return 2

    auth_headers = {
        "apikey": service_key,
        "Authorization": f"Bearer {service_key}",
    }

    print(f"\n[2/3] Checking & uploading 10 objects to {supabase_url} (bucket: {BUCKET})...")
    for entry, local_path in items:
        storage_path = entry["storage_path"]
        obj_url = f"{supabase_url}/storage/v1/object/{BUCKET}/{storage_path}"
        expected_size = int(entry["file_size_bytes"])
        expected_sha = str(entry["sha256_hash"]).lower()

        status, remote_size, remote_sha = download_and_hash(obj_url, auth_headers)
        if status == 200:
            if remote_size == expected_size and remote_sha == expected_sha:
                print(f"  SKIP (already verified) {storage_path}")
                continue
            print(
                f"ERROR: Remote object {storage_path} already exists with DIFFERENT content "
                f"(remote size={remote_size}, sha256={remote_sha}). Refusing to overwrite."
            )
            return 3

        http_code = upload_object(obj_url, local_path.read_bytes(), service_key)
        print(f"  UPLOADED {storage_path} -> HTTP {http_code}")

    print("\n[3/3] Verifying all 10 remote objects (path, byte size, downloaded SHA-256)...")
    for entry, _ in items:
        storage_path = entry["storage_path"]
        obj_url = f"{supabase_url}/storage/v1/object/{BUCKET}/{storage_path}"
        expected_size = int(entry["file_size_bytes"])
        expected_sha = str(entry["sha256_hash"]).lower()

        status, remote_size, remote_sha = download_and_hash(obj_url, auth_headers)
        if status != 200:
            print(f"ERROR: Verification GET failed for {storage_path} -> HTTP {status}")
            return 4
        if remote_size != expected_size or remote_sha != expected_sha:
            print(
                f"ERROR: Remote verification mismatch for {storage_path}: "
                f"got size={remote_size}, sha256={remote_sha}; "
                f"expected size={expected_size}, sha256={expected_sha}"
            )
            return 4
        print(f"  VERIFIED {storage_path} ({remote_size} B, sha256={remote_sha[:12]}...)")

    print("\nSUCCESS: All 10 Supabase Storage objects uploaded and verified.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
