import hashlib
import io
import json
import urllib.request
import urllib.error
import zipfile
from pathlib import Path

SUPABASE_URL = "https://ckvjmsctfuzhykxxjqbh.supabase.co"
ANON_KEY = "sb_publishable_EKnrIqc-Eh45NmtQtjHRpA_LEWg2Xkn"
BUNDLES_DIR = Path(r"D:\ShikshaEdge\bundles")

def main():
    # 1. Authenticate anonymously
    req_auth = urllib.request.Request(
        f"{SUPABASE_URL}/auth/v1/signup",
        data=b"{}",
        headers={"apikey": ANON_KEY, "Content-Type": "application/json"},
    )
    with urllib.request.urlopen(req_auth, timeout=15) as resp:
        auth_data = json.loads(resp.read().decode("utf-8"))
    token = auth_data["access_token"]
    print(f"Authenticated anonymously as UID: {auth_data['user']['id']}\n")

    # 2. Fetch content_bundles catalogue
    req_cat = urllib.request.Request(
        f"{SUPABASE_URL}/rest/v1/content_bundles?select=*&order=class_id.asc",
        headers={"apikey": ANON_KEY, "Authorization": f"Bearer {token}"},
    )
    with urllib.request.urlopen(req_cat, timeout=15) as resp:
        catalogue = json.loads(resp.read().decode("utf-8"))

    print(f"Catalogue entries returned: {len(catalogue)}")
    for item in catalogue:
        cid = item["class_id"]
        grade = int(cid.split("_")[1])
        local_zip = BUNDLES_DIR / f"class_{grade:02d}_v{item['version']}.zip"
        local_bytes = local_zip.read_bytes() if local_zip.exists() else b""
        local_sha = hashlib.sha256(local_bytes).hexdigest() if local_bytes else "MISSING"
        cat_sha = item["sha256_hash"]

        # 3. Download from Supabase Storage
        dl_url = f"{SUPABASE_URL}/storage/v1/object/curriculum-bundles/{item['storage_path']}"
        req_dl = urllib.request.Request(
            dl_url,
            headers={"apikey": ANON_KEY, "Authorization": f"Bearer {token}"},
        )
        try:
            with urllib.request.urlopen(req_dl, timeout=30) as resp:
                http_code = resp.status
                dl_bytes = resp.read()
                dl_sha = hashlib.sha256(dl_bytes).hexdigest()
                is_valid_zip = zipfile.is_zipfile(io.BytesIO(dl_bytes))
        except urllib.error.HTTPError as e:
            http_code = e.code
            dl_bytes = e.read()
            dl_sha = f"HTTP_ERR_{http_code}: {dl_bytes.decode('utf-8', errors='ignore')[:120]}"
            is_valid_zip = False

        print("=" * 80)
        print(f"Class: {cid} ({item['storage_path']})")
        print(f"  Local Size:      {len(local_bytes)} | Catalogue Size: {item['file_size_bytes']} | Downloaded Size: {len(dl_bytes)}")
        print(f"  HTTP Status:     {http_code} | Valid ZIP: {is_valid_zip}")
        print(f"  Local SHA-256:   {local_sha}")
        print(f"  Catalog SHA-256: {cat_sha}")
        print(f"  Storage SHA-256: {dl_sha}")
        print(f"  Match Local==Cat: {local_sha == cat_sha} | Cat==Storage: {cat_sha == dl_sha} | Local==Storage: {local_sha == dl_sha}")

if __name__ == "__main__":
    main()
