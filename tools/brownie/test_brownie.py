import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import commit_ai
import install_hooks
import sanitizer
import update_readme
import validate_commit_msg


def git(repo: Path, *args: str) -> subprocess.CompletedProcess:
    return subprocess.run(
        ["git", "-C", str(repo), *args],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )


def init_temp_repo(base_dir: Path, name: str) -> Path:
    repo = base_dir / name
    repo.mkdir(parents=True, exist_ok=True)
    git(repo, "init")
    git(repo, "config", "user.name", "Brownie Tester")
    git(repo, "config", "user.email", "tester@example.com")
    return repo


class BrownieTests(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="brownie_test_"))

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def test_all_9_categories_and_validator(self):
        cases = [
            ("feat", ["app/login.py"], "+def login_user():\n+    return True\n"),
            ("fix", ["app/login.py"], "+# fix null check crash on empty token\n"),
            ("docs", ["docs/GUIDE.md"], "+# Setup Guide\n"),
            ("style", ["web/styles.css"], "+body { color: #111; }\n"),
            ("refactor", ["app/utils.py"], "+# refactor helper to simplify parsing\n"),
            ("perf", ["app/cache.py"], "+# optimize lookup with memoize cache\n"),
            ("test", ["tests/test_login.py"], "+def test_login(): assert True\n"),
            ("build", ["requirements.txt"], "+fastapi==0.115.0\n"),
            ("chore", [".github/workflows/ci.yml"], "+name: CI\n"),
        ]
        for expected_cat, files, diff_body in cases:
            diff_text = f"diff --git a/{files[0]} b/{files[0]}\n+++ b/{files[0]}\n{diff_body}"
            cat, msg, _ = commit_ai.classify_offline(files, diff_text)
            self.assertEqual(cat, expected_cat, f"Failed for {files}: got {cat}")
            ok, detail = validate_commit_msg.validate_commit_message(msg)
            self.assertTrue(ok, f"Validator rejected {msg!r}: {detail}")

        # Validator rejects invalid messages
        for bad in ["", "updated stuff", "unknown(scope): hello", "feat: x", "feat: " + "a" * 80]:
            ok, _ = validate_commit_msg.validate_commit_message(bad)
            self.assertFalse(ok, f"Expected rejection for {bad!r}")

    def test_mixed_category_classification(self):
        files = ["src/auth.py", "tests/test_auth.py", "README.md"]
        diff = (
            "diff --git a/src/auth.py b/src/auth.py\n+++ b/src/auth.py\n+def add_auth(): pass\n"
            "diff --git a/tests/test_auth.py b/tests/test_auth.py\n+++ b/tests/test_auth.py\n+def test_a(): pass\n"
            "diff --git a/README.md b/README.md\n+++ b/README.md\n+Docs\n"
        )
        cat, msg, secondary = commit_ai.classify_offline(files, diff)
        self.assertIn(cat, ("feat", "test", "docs"))
        self.assertTrue(len(secondary) >= 1)
        self.assertIn("Mixed changes:", msg)

    def test_sensitive_files_and_secrets_redacted(self):
        files = [".env", "config/service_account.json", "src/app.py"]
        diff = (
            "diff --git a/.env b/.env\n+++ b/.env\n+GEMINI_API_KEY=AIzaSyDummySecretKey12345678901234567890\n"
            "diff --git a/src/app.py b/src/app.py\n+++ b/src/app.py\n"
            "+TOKEN = 'sb_secret_abcdef123456'\n"
            "+API_KEY = 'AIzaSyDummySecretKey12345678901234567890'\n"
        )
        safe_files, sanitized, skipped = sanitizer.sanitize_diff_for_ai(files, diff)
        self.assertEqual(safe_files, ["src/app.py"])
        self.assertIn(".env", skipped)
        self.assertIn("config/service_account.json", skipped)
        self.assertNotIn("AIzaSyDummySecretKey", sanitized)
        self.assertNotIn("sb_secret_abcdef", sanitized)
        self.assertIn("[REDACTED", sanitized)

    def test_prepare_commit_msg_approval_edit_cancel_and_edge_cases(self):
        repo = init_temp_repo(self.tmp, "edge_repo")
        (repo / "main.py").write_text("def hello():\n    return 'hi'\n", encoding="utf-8")
        git(repo, "add", "main.py")

        msg_file = repo / ".git" / "COMMIT_EDITMSG"
        stale_tmp = repo / ".git" / "BROWNIE_COMMIT_MSG.tmp"

        # 1. Approve + stale tmp cleanup
        stale_tmp.write_text("stale leftover", encoding="utf-8")
        msg_file.write_text("# Please enter commit message\n", encoding="utf-8")
        rc = commit_ai.run_prepare_commit_msg(repo, msg_file, interactive=True, input_fn=lambda _: "a")
        self.assertEqual(rc, 0)
        self.assertFalse(stale_tmp.exists())
        self.assertTrue(msg_file.read_text(encoding="utf-8").startswith("feat("))

        # 2. Edit
        msg_file.write_text("# template\n", encoding="utf-8")
        answers = iter(["e", "fix(core): handle edge case safely"])
        rc = commit_ai.run_prepare_commit_msg(repo, msg_file, interactive=True, input_fn=lambda _: next(answers))
        self.assertEqual(rc, 0)
        self.assertEqual(msg_file.read_text(encoding="utf-8").strip(), "fix(core): handle edge case safely")

        # 3. Cancel
        msg_file.write_text("# template\n", encoding="utf-8")
        rc = commit_ai.run_prepare_commit_msg(repo, msg_file, interactive=True, input_fn=lambda _: "c")
        self.assertEqual(rc, 1)
        self.assertFalse(stale_tmp.exists())

        # 4. Never silently overwrite existing commit message (-m)
        msg_file.write_text("fix(auth): user provided message\n", encoding="utf-8")
        rc = commit_ai.run_prepare_commit_msg(repo, msg_file, commit_source="message", interactive=True, input_fn=lambda _: "a")
        self.assertEqual(rc, 0)
        self.assertEqual(msg_file.read_text(encoding="utf-8").strip(), "fix(auth): user provided message")

        # 5. Merge / Rebase safe skip
        (repo / ".git" / "MERGE_HEAD").write_text("deadbeef\n", encoding="utf-8")
        msg_file.write_text("Merge branch 'feature'\n", encoding="utf-8")
        rc = commit_ai.run_prepare_commit_msg(repo, msg_file, commit_source="merge", interactive=True, input_fn=lambda _: "c")
        self.assertEqual(rc, 0)
        (repo / ".git" / "MERGE_HEAD").unlink()

        # 6. Non-interactive environment
        msg_file.write_text("# template\n", encoding="utf-8")
        rc = commit_ai.run_prepare_commit_msg(repo, msg_file, interactive=False)
        self.assertEqual(rc, 0)
        self.assertIn("[brownie suggestion]", msg_file.read_text(encoding="utf-8"))

    def test_hook_preservation_and_uninstall(self):
        repo = init_temp_repo(self.tmp, "hooks_repo")
        custom_hook = repo / ".git" / "hooks" / "commit-msg"
        custom_content = "#!/usr/bin/env sh\necho 'custom hook ran'\n"
        custom_hook.write_text(custom_content, encoding="utf-8")

        res = install_hooks.install_hooks(repo)
        self.assertIn("chained existing hook", res["commit-msg"])
        self.assertTrue((repo / ".git" / "hooks" / "commit-msg.brownie-backup").exists())

        ures = install_hooks.uninstall_hooks(repo)
        self.assertEqual(ures["commit-msg"], "uninstalled & restored backup")
        self.assertEqual(custom_hook.read_text(encoding="utf-8"), custom_content)
        self.assertFalse((repo / ".git" / "hooks" / "commit-msg.brownie-backup").exists())

    def test_readme_preservation_and_idempotency(self):
        repo = init_temp_repo(self.tmp, "readme_repo")
        (repo / "app.py").write_text("print('ok')\n", encoding="utf-8")
        git(repo, "add", "app.py")
        git(repo, "commit", "-m", "feat(app): initial python script")

        custom_readme = (
            "# My Awesome Project\n\n"
            "![Screenshot](docs/screen.png)\n\n"
            "Team: TEAMAPEX | Demo: https://example.com/demo\n"
        )
        (repo / "README.md").write_text(custom_readme, encoding="utf-8")

        changed1, path = update_readme.update_readme(repo, use_ai=False)
        self.assertTrue(changed1)
        content1 = path.read_text(encoding="utf-8")
        self.assertIn("![Screenshot](docs/screen.png)", content1)
        self.assertIn("Team: TEAMAPEX | Demo: https://example.com/demo", content1)
        self.assertIn("`feat(app)`", content1)

        # Second run must be 100% idempotent
        changed2, _ = update_readme.update_readme(repo, use_ai=False)
        self.assertFalse(changed2)
        self.assertEqual(path.read_text(encoding="utf-8"), content1)

    def test_reusability_two_different_tech_stack_repos(self):
        # Repo 1: Node.js + TypeScript
        node_repo = init_temp_repo(self.tmp, "node_ts_app")
        (node_repo / "package.json").write_text('{"name":"node-ts-app","version":"1.0.0"}\n', encoding="utf-8")
        (node_repo / "tsconfig.json").write_text('{"compilerOptions":{"strict":true}}\n', encoding="utf-8")
        (node_repo / "src").mkdir()
        (node_repo / "src" / "index.ts").write_text("export function greet() { return 'hello'; }\n", encoding="utf-8")
        install_hooks.install_hooks(node_repo)
        git(node_repo, "add", ".")
        sugg = commit_ai.generate_commit_suggestion(node_repo, use_ai=False)
        c1 = git(node_repo, "commit", "-m", sugg["message"])
        self.assertEqual(c1.returncode, 0, c1.stderr)
        update_readme.update_readme(node_repo, use_ai=False)
        readme1 = (node_repo / "README.md").read_text(encoding="utf-8")
        self.assertIn("Node.js / JavaScript", readme1)
        self.assertIn("TypeScript", readme1)
        install_hooks.uninstall_hooks(node_repo)

        # Repo 2: Python + Docker
        py_repo = init_temp_repo(self.tmp, "py_docker_service")
        (py_repo / "requirements.txt").write_text("fastapi==0.115.0\n", encoding="utf-8")
        (py_repo / "Dockerfile").write_text("FROM python:3.13-slim\n", encoding="utf-8")
        (py_repo / "api").mkdir()
        (py_repo / "api" / "main.py").write_text("def health(): return {'ok': True}\n", encoding="utf-8")
        install_hooks.install_hooks(py_repo)
        git(py_repo, "add", ".")
        # Verify commit-msg hook rejects bad message
        bad_commit = git(py_repo, "commit", "-m", "bad commit message without category")
        self.assertNotEqual(bad_commit.returncode, 0)
        # Verify commit-msg hook accepts valid categorized message
        good_commit = git(py_repo, "commit", "-m", "feat(api): add health endpoint and docker config")
        self.assertEqual(good_commit.returncode, 0, good_commit.stderr)
        update_readme.update_readme(py_repo, use_ai=False)
        readme2 = (py_repo / "README.md").read_text(encoding="utf-8")
        self.assertIn("Python", readme2)
        self.assertIn("Docker", readme2)
        install_hooks.uninstall_hooks(py_repo)


if __name__ == "__main__":
    unittest.main(verbosity=2)
