import hashlib
import json
import sys
import zipfile
from pathlib import Path

ROOT = Path(r"D:\ShikshaEdge")
BUNDLES_DIR = ROOT / "bundles"
META_PATH = BUNDLES_DIR / "publication_metadata_v1.1.0.json"


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def verify():
    if not META_PATH.exists():
        print(f"ERROR: Missing {META_PATH}")
        sys.exit(1)

    metadata = json.loads(META_PATH.read_text(encoding="utf-8"))
    assert len(metadata) == 5, f"Expected 5 bundles, got {len(metadata)}"

    total_questions = 0
    total_chapters = 0

    for entry in metadata:
        zip_path = BUNDLES_DIR / entry["zip_filename"]
        assert zip_path.exists(), f"Missing ZIP: {zip_path}"

        actual_size = zip_path.stat().st_size
        actual_sha = sha256_file(zip_path)
        assert actual_size == entry["file_size_bytes"], (
            f"{entry['zip_filename']}: size mismatch {actual_size} != {entry['file_size_bytes']}"
        )
        assert actual_sha == entry["sha256"], (
            f"{entry['zip_filename']}: sha256 mismatch {actual_sha} != {entry['sha256']}"
        )
        assert len(actual_sha) == 64

        with zipfile.ZipFile(zip_path, "r") as zf:
            names = set(zf.namelist())
            assert "manifest.json" in names
            assert "content.json" in names
            assert "checksums.json" in names

            manifest = json.loads(zf.read("manifest.json").decode("utf-8"))
            assert manifest["version"] == "1.1.0"
            assert manifest["supported_languages"] == ["en", "kn", "hi"], (
                f"{entry['zip_filename']}: unexpected languages {manifest['supported_languages']}"
            )

            content = json.loads(zf.read("content.json").decode("utf-8"))
            bundle_questions = 0
            for subj in content["subjects"]:
                for topic in subj["topics"]:
                    total_chapters += 1
                    rev_page = topic["revision_page"]
                    assert rev_page in names, f"Missing revision page {rev_page} in {zip_path.name}"
                    for q in topic["questions"]:
                        bundle_questions += 1
                        total_questions += 1
                        for field in ("question_text_hi", "explanation_hi", "hint_hi"):
                            val = q.get(field, "")
                            assert isinstance(val, str) and val.strip(), (
                                f"Missing {field} on {q['id']} in {zip_path.name}"
                            )
                        for opt in q["options"]:
                            t_hi = opt.get("text_hi", "")
                            assert isinstance(t_hi, str) and t_hi.strip(), (
                                f"Missing text_hi on {opt['id']} in {zip_path.name}"
                            )

            assert bundle_questions == entry["question_count"], (
                f"{zip_path.name}: counted {bundle_questions} != {entry['question_count']}"
            )

        print(f"[PASS] {entry['zip_filename']} | size={actual_size} B | sha256={actual_sha[:16]}... | questions={bundle_questions}")

    assert total_chapters == 72, f"Expected 72 chapters, got {total_chapters}"
    assert total_questions == 1080, f"Expected 1080 questions, got {total_questions}"
    print(f"\nALL 5 v1.1.0 BUNDLES VERIFIED: {total_chapters} chapters, {total_questions} trilingual questions.")


if __name__ == "__main__":
    verify()
