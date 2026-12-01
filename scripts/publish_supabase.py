import json
import os
from pathlib import Path
import urllib.request
import urllib.error

BUNDLES_DIR = Path(r"D:\ShikshaEdge\bundles")
SUPABASE_URL = os.environ.get("SUPABASE_URL", "https://ckvjmsctfuzhykxxjqbh.supabase.co").rstrip("/")
SERVICE_ROLE_KEY = os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "").strip()


def main():
    meta_path = BUNDLES_DIR / "publication_metadata.json"
    if not meta_path.exists():
        print("Error: Run scripts/generate_bundles.py first.")
        return
    entries = json.loads(meta_path.read_text(encoding="utf-8"))

    if not SERVICE_ROLE_KEY:
        print("[Publish] SUPABASE_SERVICE_ROLE_KEY not set in environment.")
        print("[Publish] Ready-to-upload ZIP bundles and exact Supabase Storage targets:")
        for e in entries:
            print(f"  * {e['zip_filename']} -> bucket 'curriculum-bundles' path '{e['storage_path']}' ({e['file_size_bytes']} bytes, sha256={e['sha256']})")
        print("\nRun SQL migration `supabase_v2_bundles_and_isolation.sql` in Supabase SQL Editor,")
        print("create bucket `curriculum-bundles` (public read or authenticated read), upload the 5 ZIPs, and insert `publication_metadata.json`.")
        return

    for e in entries:
        zip_path = BUNDLES_DIR / e["zip_filename"]
        storage_url = f"{SUPABASE_URL}/storage/v1/object/curriculum-bundles/{e['storage_path']}"
        req = urllib.request.Request(
            storage_url,
            data=zip_path.read_bytes(),
            method="POST",
            headers={
                "apikey": SERVICE_ROLE_KEY,
                "Authorization": f"Bearer {SERVICE_ROLE_KEY}",
                "Content-Type": "application/zip",
                "x-upsert": "true",
            },
        )
        with urllib.request.urlopen(req) as resp:
            print(f"[Publish] Uploaded {e['storage_path']} -> HTTP {resp.code}")

        # Upsert catalogue metadata
        cat_url = f"{SUPABASE_URL}/rest/v1/content_bundles"
        cat_req = urllib.request.Request(
            cat_url,
            data=json.dumps({
                "bundle_id": e["bundle_id"],
                "class_id": e["class_id"],
                "version": e["version"],
                "storage_path": e["storage_path"],
                "file_size_bytes": e["file_size_bytes"],
                "sha256_hash": e["sha256"],
                "chapter_count": e["chapter_count"],
                "question_count": e["question_count"],
                "revision_page_count": e["revision_page_count"],
                "audio_count": e["audio_count"],
                "curriculum_coverage": e["curriculum_coverage"],
                "included_subjects": e["included_subjects"],
                "status": "published",
            }).encode("utf-8"),
            method="POST",
            headers={
                "apikey": SERVICE_ROLE_KEY,
                "Authorization": f"Bearer {SERVICE_ROLE_KEY}",
                "Content-Type": "application/json",
                "Prefer": "resolution=merge-duplicates",
            },
        )
        with urllib.request.urlopen(cat_req) as resp:
            print(f"[Publish] Upserted catalogue entry {e['bundle_id']} -> HTTP {resp.code}")


if __name__ == "__main__":
    main()
