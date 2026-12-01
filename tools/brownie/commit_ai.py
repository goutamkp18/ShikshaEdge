import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
from pathlib import Path
from typing import Callable

try:
    from . import CATEGORIES, CATEGORY_DESCRIPTIONS
    from .gemini_client import generate_text, load_gemini_api_key
    from .sanitizer import sanitize_diff_for_ai
    from .validate_commit_msg import validate_commit_message
except ImportError:
    from __init__ import CATEGORIES, CATEGORY_DESCRIPTIONS
    from gemini_client import generate_text, load_gemini_api_key
    from sanitizer import sanitize_diff_for_ai
    from validate_commit_msg import validate_commit_message


CATEGORY_PRIORITY = {
    "brainwave": 9,
    "whack": 8,
    "unbreak": 7,
    "experiment": 6,
    "blueprint": 5,
    "tune": 4,
    "polish": 3,
    "checkpoint": 2,
    "scribble": 1,
}


def run_git(repo: Path, args: list[str]) -> str:
    res = subprocess.run(
        ["git", "-C", str(repo), *args],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    return res.stdout if res.returncode == 0 else ""


def _resolve_git_dir(repo: Path) -> Path:
    git_dir_raw = run_git(repo, ["rev-parse", "--git-dir"]).strip()
    if not git_dir_raw:
        return repo / ".git"
    p = Path(git_dir_raw)
    return p if p.is_absolute() else (repo / p)


def is_merge_or_rebase_in_progress(repo: Path) -> bool:
    git_dir = _resolve_git_dir(repo)
    markers = ("MERGE_HEAD", "REBASE_HEAD", "CHERRY_PICK_HEAD", "rebase-merge", "rebase-apply")
    return any((git_dir / m).exists() for m in markers)


def _staged_fingerprint(files: list[str], diff_text: str) -> str:
    h = hashlib.sha256()
    h.update("\n".join(sorted(files)).encode("utf-8"))
    h.update(b"\n---\n")
    h.update(diff_text.encode("utf-8", errors="replace"))
    return h.hexdigest()


def classify_file_and_diff(file_path: str, diff_chunk: str) -> str:
    fp = file_path.replace("\\", "/").lower()
    fname = Path(fp).name
    added_lines = "\n".join(
        l[1:] for l in diff_chunk.splitlines()
        if l.startswith("+") and not l.startswith("+++")
    ).lower()
    combined = fp + "\n" + added_lines

    # 1. checkpoint — Testing and validation
    if (
        "/test/" in fp or "/tests/" in fp or fname.startswith("test_")
        or "_test." in fname or ".test." in fname or ".spec." in fname
        or fname.startswith("verify_") or "unittest" in added_lines or "pytest" in added_lines
    ):
        return "checkpoint"

    # 2. scribble — Documentation
    if fp.endswith((".md", ".rst")) or "/docs/" in fp or fname in ("problem.md", "readme.md"):
        return "scribble"

    # 3. experiment — Experiments and prototypes (semantic check)
    if (
        any(seg in fp for seg in ("/experiment", "/experiments", "/prototype", "/prototypes", "/sandbox", "/poc", "/scratch"))
        or any(k in combined for k in ("prototype", "experiment", "proof of concept", "poc", "ab_test", "trial", "spike"))
    ):
        return "experiment"

    # 4. brainwave — AI/ML implementations (semantic check)
    if (
        any(seg in fp for seg in ("/ml/", "/ai/", "/models/", "bkt_engine", "adaptive", "gemini_client", "commit_ai"))
        or any(k in combined for k in (
            "bayesian knowledge tracing", "bkt", "neural", "embedding", "transformer",
            "machine learning", "llm", "gemini", "model.predict", "inference",
            "adaptive learning", "classifier", "training_data", "pytorch", "tensorflow",
        ))
    ):
        return "brainwave"

    # 5. tune — Performance improvements
    if any(k in combined for k in ("optimize", "cache", "memoize", "benchmark", "latency", "compress", "index", "performance", "debounce")):
        return "tune"

    # 6. polish — UI/UX improvements
    if (
        fp.endswith((".css", ".scss"))
        or "/widgets/" in fp or "/theme/" in fp or "_screen." in fname
        or any(k in added_lines for k in ("theme", "padding", "color", "animation", "layout", "ui", "ux", "tooltip", "accessibility"))
    ):
        return "polish"

    # 7. unbreak — Bug fixes
    if any(k in added_lines for k in ("fix", "bug", "error", "exception", "null check", "crash", "resolve", "patch", "fallback")):
        return "unbreak"

    # 8. blueprint — Architecture, schemas, migrations, refactoring, build/CI config
    if (
        fp.endswith((".sql", ".gradle", ".gradle.kts", ".yml", ".yaml"))
        or fp.startswith((".github/", "tools/"))
        or "/services/" in fp or "/repositories/" in fp or "/database/" in fp
        or fname in ("pubspec.yaml", "package.json", "pyproject.toml", "dockerfile", "makefile")
        or (fname.startswith("requirements") and fname.endswith(".txt"))
        or any(k in added_lines for k in ("refactor", "restructure", "architecture", "interface", "schema", "migration", "extract"))
    ):
        return "blueprint"

    # 9. whack — New features (default for new app functionality)
    return "whack"


def split_diff_by_file(diff_text: str) -> dict[str, str]:
    chunks: dict[str, list[str]] = {}
    current_file = "_general"
    for line in diff_text.splitlines(keepends=True):
        if line.startswith("diff --git "):
            parts = line.strip().split(" b/", 1)
            current_file = parts[1] if len(parts) == 2 else "_general"
            chunks.setdefault(current_file, [])
        chunks.setdefault(current_file, []).append(line)
    return {k: "".join(v) for k, v in chunks.items()}


def classify_offline(files: list[str], diff_text: str) -> tuple[str, str, list[str]]:
    """Offline heuristic classifier supporting all 9 mandatory wHACKiest categories."""
    by_file = split_diff_by_file(diff_text)
    file_cats: dict[str, set[str]] = {}
    for f in files:
        cat = classify_file_and_diff(f, by_file.get(f, ""))
        file_cats.setdefault(cat, set()).add(f)

    if not file_cats:
        return "blueprint", "blueprint: update staged repository files", []

    ranked = sorted(
        file_cats.items(),
        key=lambda kv: (len(kv[1]), CATEGORY_PRIORITY.get(kv[0], 0)),
        reverse=True,
    )
    primary_cat = ranked[0][0]
    secondary_cats = [c for c, _ in ranked[1:]]

    action_verbs = {
        "whack": "add",
        "unbreak": "fix",
        "polish": "improve",
        "brainwave": "implement AI logic in",
        "experiment": "prototype",
        "blueprint": "restructure",
        "scribble": "update documentation in",
        "tune": "optimize",
        "checkpoint": "add tests for",
    }
    if len(files) == 1:
        target = Path(files[0]).name
    else:
        first_dir = Path(files[0].replace("\\", "/")).parts[0]
        target = f"{len(files)} files in {first_dir}"

    header = f"{primary_cat}: {action_verbs[primary_cat]} {target}"
    if len(header) > 72:
        header = header[:69].rstrip() + "..."

    body_lines = []
    if secondary_cats:
        body_lines.append(f"Mixed changes: primary={primary_cat}; secondary={', '.join(secondary_cats)}")
    for c, fs in ranked:
        sample = ", ".join(Path(x).name for x in sorted(fs)[:3])
        if len(fs) > 3:
            sample += f" (+{len(fs) - 3} more)"
        body_lines.append(f"- [{c}] {sample}")

    full_msg = header + ("\n\n" + "\n".join(body_lines) if body_lines else "")
    return primary_cat, full_msg, secondary_cats


def generate_commit_suggestion(
    repo: Path,
    files: list[str] | None = None,
    diff_text: str | None = None,
    use_ai: bool = True,
) -> dict:
    staged_files = files if files is not None else [
        f.strip() for f in run_git(repo, ["diff", "--cached", "--name-only"]).splitlines() if f.strip()
    ]
    staged_diff = diff_text if diff_text is not None else run_git(repo, ["diff", "--cached"])
    fingerprint = _staged_fingerprint(staged_files, staged_diff)

    safe_files, sanitized_diff, skipped_sensitive = sanitize_diff_for_ai(staged_files, staged_diff)
    offline_cat, offline_msg, secondary = classify_offline(staged_files, staged_diff)

    api_key = load_gemini_api_key(repo) if use_ai else None
    source = "offline_fallback"
    final_msg = offline_msg
    category = offline_cat

    if api_key and safe_files:
        cat_guide = "\n".join(f"- {k}: {v}" for k, v in CATEGORY_DESCRIPTIONS.items())
        prompt = (
            "Classify the staged Git changes using ONLY the 9 wHACKiest categories below.\n"
            f"{cat_guide}\n\n"
            "Required format: <prefix>: <concise imperative summary <= 72 chars>\n"
            "Optionally include a blank line and brief bullet points.\n"
            "Return JSON ONLY: {\"type\":\"...\",\"message\":\"...\"}\n\n"
            f"Changed files: {', '.join(safe_files)}\n"
            f"Sanitized diff:\n{sanitized_diff}"
        )
        raw = generate_text(prompt, api_key)
        if raw:
            cleaned = re.sub(r"^```(?:json)?|```$", "", raw.strip(), flags=re.MULTILINE).strip()
            try:
                parsed = json.loads(cleaned)
                cand_msg = str(parsed.get("message", "")).strip()
                ok, _ = validate_commit_message(cand_msg)
                if ok:
                    final_msg = cand_msg
                    category = str(parsed.get("type", offline_cat)).strip()
                    source = "gemini"
            except json.JSONDecodeError:
                pass

    return {
        "category": category,
        "secondary_categories": secondary,
        "message": final_msg,
        "source": source,
        "skipped_sensitive": skipped_sensitive,
        "files": staged_files,
        "fingerprint": fingerprint,
    }


def run_pre_commit(repo: Path, use_ai: bool = True) -> int:
    """pre-commit hook: analyzes staged changes once and caches result for prepare-commit-msg."""
    git_dir = _resolve_git_dir(repo)
    cache_path = git_dir / "BROWNIE_PRECOMMIT_CACHE.json"
    if is_merge_or_rebase_in_progress(repo):
        cache_path.unlink(missing_ok=True)
        return 0

    result = generate_commit_suggestion(repo, use_ai=use_ai)
    if not result["files"]:
        cache_path.unlink(missing_ok=True)
        return 0

    cache_path.write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"[brownie pre-commit] Classified staged changes as '{result['category']}' ({result['source']}).")
    return 0


def _extract_non_comment(text: str) -> str:
    return "\n".join(l for l in text.splitlines() if not l.lstrip().startswith("#")).strip()


def _tty_device_path() -> str:
    return "CONIN$" if os.name == "nt" else "/dev/tty"


def _has_interactive_console() -> bool:
    if os.environ.get("BROWNIE_NON_INTERACTIVE") == "1" or os.environ.get("CI") == "true":
        return False
    if sys.stdin is not None and sys.stdin.isatty():
        return True
    try:
        with open(_tty_device_path(), "r", encoding="utf-8", errors="replace"):
            return True
    except OSError:
        return False


def _read_console_line(prompt: str, input_fn: Callable[[str], str] | None = None) -> str:
    if input_fn is not None:
        return input_fn(prompt)

    tty_in = _tty_device_path()
    try:
        if os.name == "nt":
            try:
                with open("CONOUT$", "w", encoding="utf-8", errors="replace") as out:
                    out.write(prompt)
                    out.flush()
            except OSError:
                sys.stderr.write(prompt)
                sys.stderr.flush()
        else:
            sys.stderr.write(prompt)
            sys.stderr.flush()

        with open(tty_in, "r", encoding="utf-8", errors="replace") as con:
            line = con.readline()
            if line == "":
                raise EOFError(f"EOF while reading from {tty_in}")
            return line.rstrip("\r\n")
    except OSError:
        if sys.stdin is not None and sys.stdin.isatty():
            return input(prompt)
        raise


def run_prepare_commit_msg(
    repo: Path,
    msg_file: Path,
    commit_source: str = "",
    interactive: bool | None = None,
    input_fn: Callable[[str], str] | None = None,
    use_ai: bool = True,
) -> int:
    git_dir = _resolve_git_dir(repo)
    stale_tmp = git_dir / "BROWNIE_COMMIT_MSG.tmp"
    cache_path = git_dir / "BROWNIE_PRECOMMIT_CACHE.json"
    if stale_tmp.exists():
        stale_tmp.unlink(missing_ok=True)

    try:
        if is_merge_or_rebase_in_progress(repo) or commit_source in ("merge", "squash", "commit"):
            return 0

        existing_raw = msg_file.read_text(encoding="utf-8", errors="replace") if msg_file.exists() else ""
        existing_body = _extract_non_comment(existing_raw)

        # Never silently overwrite an existing commit message (e.g. git commit -m "...")
        if commit_source == "message" or existing_body:
            return 0

        staged_files = [
            f.strip() for f in run_git(repo, ["diff", "--cached", "--name-only"]).splitlines() if f.strip()
        ]
        if not staged_files:
            return 0
        staged_diff = run_git(repo, ["diff", "--cached"])
        current_fp = _staged_fingerprint(staged_files, staged_diff)

        # Reuse pre-commit cache to prevent duplicate AI API requests
        result = None
        if cache_path.exists():
            try:
                cached = json.loads(cache_path.read_text(encoding="utf-8"))
                if cached.get("fingerprint") == current_fp:
                    result = cached
            except json.JSONDecodeError:
                pass

        if result is None:
            result = generate_commit_suggestion(repo, files=staged_files, diff_text=staged_diff, use_ai=use_ai)

        suggested = result["message"]
        stale_tmp.write_text(suggested, encoding="utf-8")
        header_line = suggested.splitlines()[0]

        is_tty = _has_interactive_console() if interactive is None else interactive
        if os.environ.get("BROWNIE_NON_INTERACTIVE") == "1" or os.environ.get("CI") == "true":
            is_tty = False

        if not is_tty:
            print(
                f"\n[brownie] Suggested commit ({result['source']}):\n---\n{suggested}\n---\n"
                "[brownie] Interactive terminal unavailable for approval; commit aborted without auto-approving.\n"
                f'[brownie] Retry explicitly with: git commit -m "{header_line}"',
                file=sys.stderr,
            )
            return 1

        # Print suggestion to CONOUT$ on Windows when available so user sees it even if stdout is redirected
        banner = f"\n[brownie] Suggested commit ({result['source']}):\n---\n{suggested}\n---\n"
        if os.name == "nt" and input_fn is None:
            try:
                with open("CONOUT$", "w", encoding="utf-8", errors="replace") as out:
                    out.write(banner)
                    out.flush()
            except OSError:
                sys.stderr.write(banner)
                sys.stderr.flush()
        else:
            print(banner, end="")

        try:
            choice = _read_console_line(
                "Action: [a]pprove / [e]dit / [c]ancel / [k]eep empty? ",
                input_fn=input_fn,
            ).strip().lower()
        except (EOFError, KeyboardInterrupt, OSError) as exc:
            print(
                f"\n[brownie] Console input unavailable ({exc.__class__.__name__}); "
                "commit aborted without auto-approving.\n"
                f'[brownie] Retry explicitly with: git commit -m "{header_line}"',
                file=sys.stderr,
            )
            return 1

        if choice in ("a", "approve", "y", "yes"):
            msg_file.write_text(suggested + "\n", encoding="utf-8")
            return 0
        if choice in ("e", "edit"):
            try:
                edited = _read_console_line(
                    "Enter wHACKiest commit message (<prefix>: <description>): ",
                    input_fn=input_fn,
                ).strip()
            except (EOFError, KeyboardInterrupt, OSError) as exc:
                print(
                    f"\n[brownie] Edit aborted ({exc.__class__.__name__}). Commit canceled.",
                    file=sys.stderr,
                )
                return 1
            if not edited:
                print("[brownie] Empty edit; commit canceled.", file=sys.stderr)
                return 1
            msg_file.write_text(edited + "\n", encoding="utf-8")
            return 0
        if choice in ("c", "cancel", "q"):
            print("[brownie] Commit canceled by developer.", file=sys.stderr)
            return 1
        return 0
    finally:
        stale_tmp.unlink(missing_ok=True)
        cache_path.unlink(missing_ok=True)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Brownie wHACKiest Commit Classifier")
    parser.add_argument("--repo", default=".", help="Path to Git repository")
    parser.add_argument("--pre-commit", action="store_true", help="Run pre-commit analysis & cache")
    parser.add_argument("--prepare-msg", help="Path to COMMIT_EDITMSG when called from prepare-commit-msg hook")
    parser.add_argument("--source", default="", help="Git commit_source ($2)")
    parser.add_argument("--offline", action="store_true", help="Force offline heuristic mode")
    parser.add_argument("--json", action="store_true", help="Output JSON result")
    args = parser.parse_args(argv)

    repo = Path(args.repo).resolve()
    if args.pre_commit:
        return run_pre_commit(repo, use_ai=not args.offline)
    if args.prepare_msg:
        return run_prepare_commit_msg(repo, Path(args.prepare_msg), commit_source=args.source, use_ai=not args.offline)

    res = generate_commit_suggestion(repo, use_ai=not args.offline)
    if args.json:
        print(json.dumps(res, ensure_ascii=False, indent=2))
    else:
        print(res["message"])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
