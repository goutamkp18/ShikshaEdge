import hashlib
import importlib
import json
import shutil
import sys
import zipfile
from pathlib import Path

ROOT = Path(r"D:\ShikshaEdge")
SCRIPTS_DIR = ROOT / "scripts"
AUDIO_DIR = ROOT / "audio"
AUDIO_MANIFEST_PATH = AUDIO_DIR / "audio_manifest.json"
SPLIT_OUT = ROOT / "final_split_bundles"
CURR_OUT = SPLIT_OUT / "curriculum"
AUDIO_OUT = SPLIT_OUT / "audio"
STAGING = ROOT / "bundle_staging" / "split_v1_2_0"

sys.path.insert(0, str(SCRIPTS_DIR))
import generate_bundles as gb


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def build_split_bundles() -> None:
    assert AUDIO_MANIFEST_PATH.exists(), f"Missing {AUDIO_MANIFEST_PATH}"
    global_audio = json.loads(AUDIO_MANIFEST_PATH.read_text(encoding="utf-8")).get("entries", {})

    CURR_OUT.mkdir(parents=True, exist_ok=True)
    AUDIO_OUT.mkdir(parents=True, exist_ok=True)

    # First ensure curriculum-only v1.2.0 staging builds without copying MP3s:
    # We temporarily build each class using generate_bundles helpers into STAGING.
    pub_records = []
    packaging_report = []
    checksum_lines = []
    total_curr_bytes = 0
    total_audio_bytes = 0
    total_mp3_verified = 0

    class_modules = [
        ("data.class_03", 78),
        ("data.class_04", 36),
        ("data.class_05", 36),
        ("data.class_06", 33),
        ("data.class_07", 33),
    ]

    for mod_name, expected_mp3_count in class_modules:
        mod = importlib.import_module(mod_name)
        meta = dict(mod.CLASS_META)
        grade = meta["grade"]
        class_id = meta["class_id"]
        class_folder = f"class_{grade:02d}"

        # ------------------------------------------------------------------
        # 1. Curriculum-Only ZIP (no MP3s!)
        # ------------------------------------------------------------------
        # Generate via generate_bundles with version='1.1.0' logic (trilingual quizzes, 0 MP3s)
        # then customize manifest.json to version='1.2.0', bundle_type='curriculum'
        curr_stage = STAGING / f"{class_folder}_curr"
        if curr_stage.exists():
            shutil.rmtree(curr_stage)
        curr_stage.mkdir(parents=True, exist_ok=True)

        # Build v1.1.0 content first into standard staging, then copy without audio
        gb.build_class_bundle(mod_name, version_override="1.1.0")
        v11_stage = gb.STAGING_DIR / class_id
        shutil.copytree(v11_stage, curr_stage, dirs_exist_ok=True)

        # Update manifest.json & content.json version to 1.2.0 curriculum-only
        manifest_obj = json.loads((curr_stage / "manifest.json").read_text(encoding="utf-8"))
        manifest_obj["version"] = "1.2.0"
        manifest_obj["bundle_type"] = "curriculum"
        manifest_obj["audio_count"] = 0
        manifest_obj["audio_status"] = "optional_separate"
        (curr_stage / "manifest.json").write_text(json.dumps(manifest_obj, ensure_ascii=False, indent=2), encoding="utf-8")

        content_obj = json.loads((curr_stage / "content.json").read_text(encoding="utf-8"))
        content_obj["version"] = "1.2.0"
        (curr_stage / "content.json").write_text(json.dumps(content_obj, ensure_ascii=False, indent=2), encoding="utf-8")

        # Recompute checksums.json inside curriculum bundle
        checksums = {}
        extracted_curr_bytes = 0
        for fp in sorted(curr_stage.rglob("*")):
            if fp.is_file() and fp.name != "checksums.json":
                assert not fp.name.endswith(".mp3"), f"Unexpected MP3 in curriculum bundle: {fp}"
                rel = fp.relative_to(curr_stage).as_posix()
                checksums[rel] = sha256_file(fp)
                extracted_curr_bytes += fp.stat().st_size
        (curr_stage / "checksums.json").write_text(json.dumps(checksums, indent=2), encoding="utf-8")
        extracted_curr_bytes += (curr_stage / "checksums.json").stat().st_size

        curr_zip_name = f"{class_folder}_curriculum_v1.2.0.zip"
        curr_zip_path = CURR_OUT / curr_zip_name
        with zipfile.ZipFile(curr_zip_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
            for fp in sorted(curr_stage.rglob("*")):
                if fp.is_file():
                    zf.write(fp, arcname=fp.relative_to(curr_stage).as_posix())

        curr_sha = sha256_file(curr_zip_path)
        curr_size = curr_zip_path.stat().st_size
        total_curr_bytes += curr_size
        checksum_lines.append(f"{curr_sha}  curriculum/{curr_zip_name}")

        # ------------------------------------------------------------------
        # 2. Optional Audio-Only ZIP
        # ------------------------------------------------------------------
        audio_stage = STAGING / f"{class_folder}_audio"
        if audio_stage.exists():
            shutil.rmtree(audio_stage)
        audio_stage.mkdir(parents=True, exist_ok=True)

        class_audio_entries = []
        extracted_audio_bytes = 0
        chapter_ids = [ch["id"] for s in mod.SUBJECTS for ch in s["chapters"]]

        for ch_id in chapter_ids:
            for lang in ("en", "kn", "hi"):
                key = f"{ch_id}:{lang}"
                entry = global_audio.get(key)
                assert entry, f"Missing audio_manifest entry for {key}"
                src_mp3 = ROOT / entry["file_path"]
                assert src_mp3.exists(), f"Missing MP3 file: {src_mp3}"

                rel_audio = f"audio/{class_folder}/{ch_id}/{lang}.mp3"
                dest_mp3 = audio_stage / rel_audio
                dest_mp3.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(src_mp3, dest_mp3)
                extracted_audio_bytes += dest_mp3.stat().st_size

                class_audio_entries.append({
                    "chapter_id": ch_id,
                    "subject_id": entry["subject_id"],
                    "language": lang,
                    "file_path": rel_audio,
                    "file_size_bytes": entry["file_size_bytes"],
                    "duration_seconds": entry["duration_seconds"],
                    "sha256": entry["sha256"],
                    "script_sha256": entry["script_sha256"],
                })

        assert len(class_audio_entries) == expected_mp3_count, (
            f"{class_id}: expected {expected_mp3_count} MP3s, got {len(class_audio_entries)}"
        )

        audio_manifest_obj = {
            "bundle_type": "audio",
            "bundle_id": f"bundle_{class_folder}_audio_v1_2",
            "class_id": class_id,
            "version": "1.2.0",
            "compatible_curriculum_versions": ["1.0.0", "1.1.0", "1.2.0"],
            "audio_count": len(class_audio_entries),
            "supported_languages": ["en", "kn", "hi"],
            "attribution": "Powered by ElevenLabs",
            "entries": class_audio_entries,
        }
        (audio_stage / "audio_manifest.json").write_text(
            json.dumps(audio_manifest_obj, ensure_ascii=False, indent=2), encoding="utf-8"
        )
        extracted_audio_bytes += (audio_stage / "audio_manifest.json").stat().st_size

        audio_zip_name = f"{class_folder}_audio_v1.2.0.zip"
        audio_zip_path = AUDIO_OUT / audio_zip_name
        with zipfile.ZipFile(audio_zip_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
            for fp in sorted(audio_stage.rglob("*")):
                if fp.is_file():
                    zf.write(fp, arcname=fp.relative_to(audio_stage).as_posix())

        audio_sha = sha256_file(audio_zip_path)
        audio_size = audio_zip_path.stat().st_size
        total_audio_bytes += audio_size
        checksum_lines.append(f"{audio_sha}  audio/{audio_zip_name}")

        # Verify both ZIPs
        with zipfile.ZipFile(curr_zip_path, "r") as zf:
            assert zf.testzip() is None
            assert sum(1 for n in zf.namelist() if n.endswith(".mp3")) == 0
        with zipfile.ZipFile(audio_zip_path, "r") as zf:
            assert zf.testzip() is None
            mp3s = [n for n in zf.namelist() if n.endswith(".mp3")]
            assert len(mp3s) == expected_mp3_count
            assert "content.json" not in zf.namelist()
            total_mp3_verified += len(mp3s)

        # Publication metadata entries
        pub_records.append({
            "bundle_id": f"bundle_{class_folder}_v1_2",
            "class_id": class_id,
            "bundle_type": "curriculum",
            "is_optional": False,
            "version": "1.2.0",
            "storage_path": f"{class_folder}/v1.2.0/{class_folder}.zip",
            "file_size_bytes": curr_size,
            "extracted_size_bytes": extracted_curr_bytes,
            "sha256_hash": curr_sha,
            "chapter_count": manifest_obj["chapter_count"],
            "question_count": manifest_obj["question_count"],
            "revision_page_count": manifest_obj["revision_page_count"],
            "audio_count": 0,
            "supported_languages": ["en", "kn", "hi"],
            "compatible_curriculum_version": "1.2.0",
            "curriculum_coverage": meta["curriculum_coverage"],
            "included_subjects": manifest_obj["included_subjects"],
            "status": "published",
        })
        pub_records.append({
            "bundle_id": f"bundle_{class_folder}_audio_v1_2",
            "class_id": class_id,
            "bundle_type": "audio",
            "is_optional": True,
            "version": "1.2.0",
            "storage_path": f"{class_folder}/v1.2.0/audio/{class_folder}_audio.zip",
            "file_size_bytes": audio_size,
            "extracted_size_bytes": extracted_audio_bytes,
            "sha256_hash": audio_sha,
            "chapter_count": manifest_obj["chapter_count"],
            "question_count": 0,
            "revision_page_count": 0,
            "audio_count": len(class_audio_entries),
            "supported_languages": ["en", "kn", "hi"],
            "compatible_curriculum_version": "1.2.0",
            "curriculum_coverage": "Optional Offline Revision Audio Lectures (EN, KN, HI)",
            "included_subjects": manifest_obj["included_subjects"],
            "status": "published",
        })

        packaging_report.append({
            "class_id": class_id,
            "curriculum_zip": str(curr_zip_path),
            "curriculum_size_bytes": curr_size,
            "curriculum_extracted_bytes": extracted_curr_bytes,
            "curriculum_sha256": curr_sha,
            "audio_zip": str(audio_zip_path),
            "audio_size_bytes": audio_size,
            "audio_extracted_bytes": extracted_audio_bytes,
            "audio_sha256": audio_sha,
            "mp3_count": len(class_audio_entries),
        })
        print(
            f"[PASS] {class_id}: curriculum={curr_size} B (0 MP3s) | "
            f"audio={audio_size} B ({len(class_audio_entries)} MP3s)"
        )

    assert total_mp3_verified == 216, f"Expected 216 total MP3s, got {total_mp3_verified}"

    (SPLIT_OUT / "publication_metadata_v1.2.0.json").write_text(
        json.dumps(pub_records, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    (SPLIT_OUT / "packaging_report.json").write_text(
        json.dumps({"total_curriculum_bytes": total_curr_bytes, "total_audio_bytes": total_audio_bytes, "classes": packaging_report}, indent=2),
        encoding="utf-8",
    )
    (SPLIT_OUT / "verification_report.json").write_text(
        json.dumps({"total_zips": 10, "total_mp3s_verified": total_mp3_verified, "curriculum_mp3s": 0, "status": "PASS"}, indent=2),
        encoding="utf-8",
    )
    (SPLIT_OUT / "bundle_checksums.sha256").write_text("\n".join(checksum_lines) + "\n", encoding="utf-8")
    (SPLIT_OUT / "README.md").write_text(
        "# ShikshaEdge 2.1 — Split Curriculum & Optional Audio Bundles (v1.2.0)\n\n"
        "- `curriculum/`: 5 required curriculum-only ZIPs (`0` MP3s)\n"
        "- `audio/`: 5 optional audio-only ZIPs (`216` total MP3s across Classes 3–7)\n"
        "- `publication_metadata_v1.2.0.json`: Exact metadata for Supabase `content_bundles`\n",
        encoding="utf-8",
    )
    print(f"\nALL 10 SPLIT BUNDLES VERIFIED: {total_mp3_verified} MP3s | curriculum_total={total_curr_bytes} B | audio_total={total_audio_bytes} B")


if __name__ == "__main__":
    build_split_bundles()
