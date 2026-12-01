import hashlib
import json
import shutil
import zipfile
from pathlib import Path

ROOT = Path(r"D:\ShikshaEdge")
BUNDLES_DIR = ROOT / "bundles"
FINAL_DIR = ROOT / "final_audio_bundles"
AUDIO_DIR = ROOT / "audio"
SCRIPTS_DIR = ROOT / "narration_scripts" / "revision_lectures"


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def build_final_packages() -> None:
    FINAL_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Copy the 5 v1.2.0 class bundles into final_audio_bundles/
    class_zips = [
        "class_03_v1.2.0.zip",
        "class_04_v1.2.0.zip",
        "class_05_v1.2.0.zip",
        "class_06_v1.2.0.zip",
        "class_07_v1.2.0.zip",
    ]
    for zname in class_zips:
        src = BUNDLES_DIR / zname
        assert src.exists(), f"Missing generated bundle: {src}"
        shutil.copy2(src, FINAL_DIR / zname)

    # 2. Build reports
    credit_est = json.loads((SCRIPTS_DIR / "credit_estimation_report.json").read_text(encoding="utf-8"))
    ver_rep = json.loads((AUDIO_DIR / "verification_report.json").read_text(encoding="utf-8"))
    ledger = json.loads((AUDIO_DIR / "generation_ledger.json").read_text(encoding="utf-8"))
    audio_manifest = json.loads((AUDIO_DIR / "audio_manifest.json").read_text(encoding="utf-8"))

    gen_report = {
        "total_expected_chapters": 72,
        "total_expected_mp3_files": 216,
        "total_verified_mp3_files": ver_rep["verified_mp3_files"],
        "missing_or_pending": ver_rep["missing_or_pending"],
        "by_class": ver_rep["by_class"],
        "by_language": ver_rep["by_language"],
        "total_duration_seconds": ver_rep["total_duration_seconds"],
        "total_size_bytes": ver_rep["total_size_bytes"],
        "output_format": "mp3_44100_64",
        "models": {"en": "eleven_multilingual_v2", "kn": "eleven_v3", "hi": "eleven_multilingual_v2"},
    }
    credit_report = {
        "previously_reported_sponsored_credits": 132000,
        "maximum_authorized_cumulative_credits": 80000,
        "estimated_total_generation_cost": credit_est["estimated_total_credits"],
        "cumulative_estimated_credits_spent": ledger.get("cumulative_estimated_credits", 0),
        "estimated_remaining_from_sponsored": 132000 - ledger.get("cumulative_estimated_credits", 0),
        "within_80000_limit": ledger.get("cumulative_estimated_credits", 0) <= 80000,
        "note": "Account subscription endpoint restricted on API key; spending tracked conservatively via persistent generation_ledger.json.",
    }

    (FINAL_DIR / "generation_report.json").write_text(json.dumps(gen_report, indent=2), encoding="utf-8")
    (FINAL_DIR / "verification_report.json").write_text(json.dumps(ver_rep, indent=2), encoding="utf-8")
    (FINAL_DIR / "credit_consumption_report.json").write_text(json.dumps(credit_report, indent=2), encoding="utf-8")

    # 3. Create ShikshaEdge_All_Revision_Audio.zip (no .env, no secrets)
    backup_zip = FINAL_DIR / "ShikshaEdge_All_Revision_Audio.zip"
    backup_readme = (
        "# ShikshaEdge 2.1 — All Revision Lecture Audio Backup\n\n"
        "- `audio/`: All 216 verified MP3 files (Classes 3–7, en/kn/hi) + `audio_manifest.json`\n"
        "- `narration_scripts/revision_lectures/`: All 216 UTF-8 text scripts + `manifest.json`\n"
        "- `reports/`: Credit estimation, generation, and MP3 verification reports\n"
        "- `audio_config.json`: Non-secret TTS model/voice configuration\n"
    )
    (FINAL_DIR / "README.md").write_text(
        "# ShikshaEdge 2.1 — Final Audio Bundles (v1.2.0)\n\n"
        "Upload only the five class-wise `class_0X_v1.2.0.zip` files to Supabase Storage bucket `curriculum-bundles` "
        "at `class_0X/v1.2.0/class_0X.zip`. Keep `ShikshaEdge_All_Revision_Audio.zip` as a local developer backup.\n",
        encoding="utf-8",
    )

    with zipfile.ZipFile(backup_zip, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for mp3 in sorted(AUDIO_DIR.rglob("*.mp3")):
            zf.write(mp3, arcname=mp3.relative_to(ROOT).as_posix())
        zf.write(AUDIO_DIR / "audio_manifest.json", arcname="audio/audio_manifest.json")
        for txt in sorted(SCRIPTS_DIR.rglob("*.txt")):
            zf.write(txt, arcname=txt.relative_to(ROOT).as_posix())
        zf.write(SCRIPTS_DIR / "manifest.json", arcname="narration_scripts/revision_lectures/manifest.json")
        zf.write(SCRIPTS_DIR / "credit_estimation_report.json", arcname="reports/credit_estimation_report.json")
        zf.write(FINAL_DIR / "generation_report.json", arcname="reports/generation_report.json")
        zf.write(FINAL_DIR / "verification_report.json", arcname="reports/verification_report.json")
        zf.write(ROOT / "scripts" / "audio_config.json", arcname="audio_config.json")
        zf.writestr("README.md", backup_readme)

    # 4. Verify all 6 ZIPs (integrity + MP3 counts) and write bundle_checksums.sha256
    expected_mp3s = {
        "class_03_v1.2.0.zip": 78,
        "class_04_v1.2.0.zip": 36,
        "class_05_v1.2.0.zip": 36,
        "class_06_v1.2.0.zip": 33,
        "class_07_v1.2.0.zip": 33,
        "ShikshaEdge_All_Revision_Audio.zip": 216,
    }
    checksum_lines = []
    summary = []
    for zname, exp_count in expected_mp3s.items():
        zpath = FINAL_DIR / zname
        with zipfile.ZipFile(zpath, "r") as zf:
            bad = zf.testzip()
            assert bad is None, f"Corrupt entry {bad} in {zname}"
            mp3_count = sum(1 for n in zf.namelist() if n.endswith(".mp3"))
            assert mp3_count == exp_count, f"{zname}: expected {exp_count} MP3s, found {mp3_count}"
            assert ".env" not in zf.namelist(), f"Secret file leaked in {zname}"
        sha = sha256_file(zpath)
        size = zpath.stat().st_size
        checksum_lines.append(f"{sha}  {zname}")
        summary.append({
            "filename": zname,
            "path": str(zpath),
            "size_bytes": size,
            "size_mb": round(size / (1024 * 1024), 2),
            "mp3_count": mp3_count,
            "sha256": sha,
            "integrity": "PASS",
        })

    (FINAL_DIR / "bundle_checksums.sha256").write_text("\n".join(checksum_lines) + "\n", encoding="utf-8")
    (FINAL_DIR / "packaging_summary.json").write_text(json.dumps(summary, indent=2), encoding="utf-8")
    for s in summary:
        print(f"[PASS] {s['filename']} | {s['size_bytes']} B ({s['size_mb']} MB) | mp3s={s['mp3_count']} | sha256={s['sha256'][:16]}...")


if __name__ == "__main__":
    build_final_packages()
