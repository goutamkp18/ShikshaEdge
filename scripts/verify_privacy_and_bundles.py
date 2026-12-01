import json
import subprocess
import zipfile
from pathlib import Path

BUNDLES_DIR = Path(r"D:\ShikshaEdge\bundles")

def main():
    # 1. Verify zero PDFs or secrets tracked in Git
    tracked = subprocess.check_output(["git", "ls-files"], cwd=r"D:\ShikshaEdge", text=True).splitlines()
    for f in tracked:
        fl = f.lower()
        assert not fl.endswith(".pdf"), f"PRIVACY VIOLATION: PDF tracked in git: {f}"
        assert ".env" not in fl, f"SECURITY VIOLATION: .env tracked in git: {f}"
    print(f"[PASS] Git tracking check: {len(tracked)} files checked, 0 PDFs or .env files tracked.")

    # 2. Verify all 5 ZIP bundles
    for grade in [3, 4, 5, 6, 7]:
        zp = BUNDLES_DIR / f"class_{grade:02d}_v1.0.0.zip"
        assert zp.exists(), f"Missing ZIP: {zp}"
        with zipfile.ZipFile(zp, "r") as zf:
            names = zf.namelist()
            for n in names:
                assert not n.lower().endswith(".pdf"), f"PDF found inside ZIP {zp}: {n}"
                assert ".." not in n and not n.startswith("/"), f"Unsafe path in {zp}: {n}"
            content = json.loads(zf.read("content.json").decode("utf-8"))
            manifest = json.loads(zf.read("manifest.json").decode("utf-8"))
            q_count = 0
            for s in content["subjects"]:
                for t in s["topics"]:
                    qs = t["questions"]
                    q_count += len(qs)
                    for q in qs:
                        correct = [o for o in q["options"] if o["is_correct"]]
                        assert len(correct) == 1, f"Question {q['id']} does not have exactly 1 correct answer!"
            assert q_count == manifest["question_count"], f"Manifest count mismatch in {zp}"
            print(f"[PASS] {zp.name}: {manifest['chapter_count']} chapters, {q_count} validated questions, 0 PDFs, 0 unsafe paths.")

if __name__ == "__main__":
    main()
