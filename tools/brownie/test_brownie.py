import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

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


class WhackiestBrownieTests(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="brownie_whackiest_"))

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def test_all_9_whackiest_categories_and_validator(self):
        cases = [
            ("whack", ["app/classroom.py"], "+def enroll_student():\n+    return True\n"),
            ("unbreak", ["app/sync.py"], "+# fix null check crash on empty token\n"),
            ("polish", ["ui/widgets/audio_player.dart"], "+// improve padding, color, and tooltip layout\n"),
            ("brainwave", ["ml/bkt_engine.py"], "+# Bayesian Knowledge Tracing adaptive learning inference\n"),
            ("experiment", ["experiments/adaptive_poc.py"], "+# prototype proof of concept for adaptive trial\n"),
            ("blueprint", ["database/01_schema.sql"], "+-- restructure schema migration\n"),
            ("scribble", ["docs/INSTALL.md"], "+# Installation Guide\n"),
            ("tune", ["app/cache.py"], "+# optimize SQLite query latency with cache\n"),
            ("checkpoint", ["tests/test_sync.py"], "+def test_offline_sync(): assert True\n"),
        ]
        for expected_cat, files, diff_body in cases:
            diff_text = f"diff --git a/{files[0]} b/{files[0]}\n+++ b/{files[0]}\n{diff_body}"
            cat, msg, _ = commit_ai.classify_offline(files, diff_text)
            self.assertEqual(cat, expected_cat, f"Failed for {files}: got {cat}")
            ok, detail = validate_commit_msg.validate_commit_message(msg)
            self.assertTrue(ok, f"Validator rejected {msg!r}: {detail}")

        # Must reject old Conventional Commit prefixes and malformed headers
        for bad in ["", "feat: add login", "fix: bug", "docs: readme", "whack: x", "whack: " + "a" * 80]:
            ok, _ = validate_commit_msg.validate_commit_message(bad)
            self.assertFalse(ok, f"Expected rejection for {bad!r}")

    def test_mixed_category_classification(self):
        files = ["ml/bkt_engine.py", "tests/test_bkt.py", "README.md"]
        diff = (
            "diff --git a/ml/bkt_engine.py b/ml/bkt_engine.py\n+++ b/ml/bkt_engine.py\n+# Bayesian Knowledge Tracing\n"
            "diff --git a/tests/test_bkt.py b/tests/test_bkt.py\n+++ b/tests/test_bkt.py\n+def test_bkt(): pass\n"
            "diff --git a/README.md b/README.md\n+++ b/README.md\n+Docs\n"
        )
        cat, msg, secondary = commit_ai.classify_offline(files, diff)
        self.assertEqual(cat, "brainwave")
        self.assertIn("checkpoint", secondary)
        self.assertIn("scribble", secondary)
        self.assertIn("Mixed changes:", msg)

    def test_missing_api_key_and_offline_fallback(self):
        repo = init_temp_repo(self.tmp, "offline_repo")
        (repo / "model.py").write_text("# neural inference model\n", encoding="utf-8")
        git(repo, "add", "model.py")
        with mock.patch.dict(os.environ, {"GEMINI_API_KEY": ""}, clear=False):
            res = commit_ai.generate_commit_suggestion(repo, use_ai=True)
        self.assertEqual(res["source"], "offline_fallback")
        self.assertEqual(res["category"], "brainwave")

    def test_secret_protection(self):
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

    def test_all_three_hooks_cache_dedup_approval_edit_cancel_and_edge_cases(self):
        repo = init_temp_repo(self.tmp, "hooks_flow_repo")
        (repo / "main.py").write_text("def hello():\n    return 'hi'\n", encoding="utf-8")
        git(repo, "add", "main.py")

        msg_file = repo / ".git" / "COMMIT_EDITMSG"
        cache_file = repo / ".git" / "BROWNIE_PRECOMMIT_CACHE.json"
        stale_tmp = repo / ".git" / "BROWNIE_COMMIT_MSG.tmp"

        # 1. pre-commit populates cache; prepare-commit-msg reuses cache without duplicate classification
        self.assertEqual(commit_ai.run_pre_commit(repo, use_ai=False), 0)
        self.assertTrue(cache_file.exists())

        stale_tmp.write_text("stale leftover", encoding="utf-8")
        msg_file.write_text("# Please enter commit message\n", encoding="utf-8")
        with mock.patch.object(commit_ai, "generate_commit_suggestion", side_effect=AssertionError("Duplicate AI call!")):
            rc = commit_ai.run_prepare_commit_msg(repo, msg_file, interactive=True, input_fn=lambda _: "a")
        self.assertEqual(rc, 0)
        self.assertFalse(stale_tmp.exists())
        self.assertFalse(cache_file.exists())
        self.assertTrue(msg_file.read_text(encoding="utf-8").startswith("whack:"))

        # 2. Edit
        msg_file.write_text("# template\n", encoding="utf-8")
        answers = iter(["e", "unbreak: fix progress synchronization"])
        rc = commit_ai.run_prepare_commit_msg(repo, msg_file, interactive=True, input_fn=lambda _: next(answers), use_ai=False)
        self.assertEqual(rc, 0)
        self.assertEqual(msg_file.read_text(encoding="utf-8").strip(), "unbreak: fix progress synchronization")

        # 3. Cancel
        msg_file.write_text("# template\n", encoding="utf-8")
        rc = commit_ai.run_prepare_commit_msg(repo, msg_file, interactive=True, input_fn=lambda _: "c", use_ai=False)
        self.assertEqual(rc, 1)

        # 4. Never silently overwrite existing commit message (-m)
        msg_file.write_text("unbreak: user explicit message\n", encoding="utf-8")
        rc = commit_ai.run_prepare_commit_msg(repo, msg_file, commit_source="message", interactive=True, input_fn=lambda _: "a", use_ai=False)
        self.assertEqual(rc, 0)
        self.assertEqual(msg_file.read_text(encoding="utf-8").strip(), "unbreak: user explicit message")

        # 5. Merge / Rebase safe skip & non-interactive
        (repo / ".git" / "REBASE_HEAD").write_text("deadbeef\n", encoding="utf-8")
        rc = commit_ai.run_prepare_commit_msg(repo, msg_file, interactive=True, input_fn=lambda _: "c", use_ai=False)
        self.assertEqual(rc, 0)
        (repo / ".git" / "REBASE_HEAD").unlink()

        msg_file.write_text("# template\n", encoding="utf-8")
        rc = commit_ai.run_prepare_commit_msg(repo, msg_file, interactive=False, use_ai=False)
        self.assertEqual(rc, 1)
        self.assertEqual(msg_file.read_text(encoding="utf-8"), "# template\n")

    def test_eof_keyboard_interrupt_and_oserror_regression(self):
        repo = init_temp_repo(self.tmp, "eof_repo")
        (repo / "feature.py").write_text("def run():\n    return 1\n", encoding="utf-8")
        git(repo, "add", "feature.py")
        msg_file = repo / ".git" / "COMMIT_EDITMSG"

        for exc in (EOFError("no stdin"), KeyboardInterrupt(), OSError("CONIN$ unavailable")):
            msg_file.write_text("# template\n", encoding="utf-8")

            def _raiser(_prompt, e=exc):
                raise e

            rc = commit_ai.run_prepare_commit_msg(repo, msg_file, interactive=True, input_fn=_raiser, use_ai=False)
            self.assertEqual(rc, 1)
            self.assertEqual(msg_file.read_text(encoding="utf-8"), "# template\n")

        # Edit prompt EOFError must also abort gracefully
        msg_file.write_text("# template\n", encoding="utf-8")
        calls = {"n": 0}

        def _edit_eof(_prompt):
            calls["n"] += 1
            if calls["n"] == 1:
                return "e"
            raise EOFError("edit eof")

        rc_edit = commit_ai.run_prepare_commit_msg(repo, msg_file, interactive=True, input_fn=_edit_eof, use_ai=False)
        self.assertEqual(rc_edit, 1)

        # Verify platform TTY path selection
        with mock.patch.object(commit_ai.os, "name", "nt"):
            self.assertEqual(commit_ai._tty_device_path(), "CONIN$")
        with mock.patch.object(commit_ai.os, "name", "posix"):
            self.assertEqual(commit_ai._tty_device_path(), "/dev/tty")

    def test_custom_hook_preservation_and_uninstall_all_3_hooks(self):
        repo = init_temp_repo(self.tmp, "custom_hooks_repo")
        for h in ("pre-commit", "prepare-commit-msg", "commit-msg"):
            (repo / ".git" / "hooks" / h).write_text(f"#!/usr/bin/env sh\n# custom {h}\n", encoding="utf-8")

        res = install_hooks.install_hooks(repo)
        self.assertEqual(len(res), 3)
        for h in ("pre-commit", "prepare-commit-msg", "commit-msg"):
            self.assertIn("chained existing hook", res[h])
            self.assertTrue((repo / ".git" / "hooks" / f"{h}.brownie-backup").exists())
            raw_bytes = (repo / ".git" / "hooks" / h).read_bytes()
            self.assertNotIn(b"\r\n", raw_bytes, f"Hook {h} must use LF line endings")

        ures = install_hooks.uninstall_hooks(repo)
        for h in ("pre-commit", "prepare-commit-msg", "commit-msg"):
            self.assertEqual(ures[h], "uninstalled & restored backup")
            self.assertIn(f"# custom {h}", (repo / ".git" / "hooks" / h).read_text(encoding="utf-8"))
            self.assertFalse((repo / ".git" / "hooks" / f"{h}.brownie-backup").exists())

    def test_category_specific_readme_problem_preservation_and_idempotency(self):
        # Test 4 distinct repository categories: ai_ml, web_app, fintech, developer_tool
        configs = [
            ("ai_ml_repo", {"train.py": "import torch\n", "model.py": "def infer(): pass\n"}, "### Model & Inference Architecture"),
            ("web_app_repo", {"package.json": '{"name":"web"}\n', "routes/api.ts": "export const r = 1;\n"}, "### Web Application & API Structure"),
            ("fintech_repo", {"ledger/payments.py": "def settle(): pass\n"}, "### Ledger, Payments & Compliance Controls"),
            ("devtool_repo", {"cli.py": "import argparse\n"}, "### Developer Tooling & CLI Surface"),
        ]
        for name, files, expected_heading in configs:
            repo = init_temp_repo(self.tmp, name)
            for rel, body in files.items():
                p = repo / rel
                p.parent.mkdir(parents=True, exist_ok=True)
                p.write_text(body, encoding="utf-8")
            (repo / "PROBLEM.md").write_text(f"# Problem Statement\nSolve {name} challenges.\n", encoding="utf-8")
            (repo / "README.md").write_text(
                f"# {name}\n\n![Shot](shot.png)\n\nTeam: TEAMAPEX | Demo: https://demo.example\n",
                encoding="utf-8",
            )
            install_hooks.install_hooks(repo)
            git(repo, "add", ".")
            # Real git commit with invalid prefix must fail
            bad = git(repo, "commit", "-m", "feat: invalid conventional prefix")
            self.assertNotEqual(bad.returncode, 0)
            # Real git commit with valid wHACKiest prefix must succeed
            good = git(repo, "commit", "-m", f"whack: initialize {name}")
            self.assertEqual(good.returncode, 0, good.stderr)

            changed1, rpath = update_readme.update_readme(repo, use_ai=False)
            self.assertTrue(changed1)
            txt = rpath.read_text(encoding="utf-8")
            self.assertIn(expected_heading, txt)
            self.assertIn("PROBLEM.md", txt)
            self.assertIn("![Shot](shot.png)", txt)
            self.assertIn("Team: TEAMAPEX | Demo: https://demo.example", txt)
            self.assertIn("**`whack`**", txt)

            # Idempotency check
            changed2, _ = update_readme.update_readme(repo, use_ai=False)
            self.assertFalse(changed2)
            install_hooks.uninstall_hooks(repo)


if __name__ == "__main__":
    unittest.main(verbosity=2)
