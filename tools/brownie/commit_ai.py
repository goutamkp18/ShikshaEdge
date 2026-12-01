import argparse
import json
import os
import re
import subprocess
import sys
from pathlib import Path
from typing import Callable

try:
    from . import CATEGORIES
    from .gemini_client import generate_text, load_gemini_api_key
    from .sanitizer import sanitize_diff_for_ai
    from .validate_commit_msg import validate_commit_message
except ImportError:
    from __init__ import CATEGORIES
    from gemini_client import generate_text, load_gemini_api_key
    from sanitizer import sanitize_diff_for_ai
    from validate_commit_msg import validate_commit_message


CATEGORY_PRIORITY = {
    "feat": 9,
    "fix": 8,
    "perf": 7,
    "refactor": 6,
    "test": 5,
    "build": 4,
    "docs": 3,
    "style": 2,
    "chore": 1,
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


def is_merge_or_rebase_in_progress(repo: Path) -> bool:
    git_dir_raw = run_git(repo, ["rev-parse", "--git-dir"]).strip()
    if not git_dir_raw:
        return False
    git_dir = Path(git_dir_raw) if Path(git_dir_raw).is_absolute() else (repo / git_dir_raw)
    markers = ("MERGE_HEAD", "REBASE_HEAD", "CHERRY_PICK_HEAD", "rebase-merge", "rebase-apply")
    return any((git_dir / m).exists() for m in markers)


def classify_file_and_diff(file_path: str, diff_chunk: str) -> str:
    fp = file_path.replace("\\", "/").lower()
    fname = Path(fp).name

    # 1. Tests
    if "/test/" in fp or "/tests/" in fp or fname.startswith("test_") or "_test." in fname or ".test." in fname or ".spec." in fname:
        return "test"
    # 2. Build / Dependencies (check before .txt docs so requirements*.txt is build)
    if fname in (
        "pubspec.yaml", "pubspec.lock", "package.json", "package-lock.json",
        "pyproject.toml", "setup.py", "cargo.toml",
        "go.mod", "pom.xml", "dockerfile", "makefile",
    ) or (fname.startswith("requirements") and fname.endswith(".txt")) or fname.endswith((".gradle", ".gradle.kts")) or fp.startswith("bundles/"):
        return "build"
    # 3. Docs
    if fp.endswith((".md", ".rst", ".txt")) or "/docs/" in fp:
        return "docs"
    # 4. Chore / CI / Tooling
    if fp.startswith(".github/") or fp.startswith("tools/") or fname in (".gitignore", ".editorconfig", ".env.example"):
        return "chore"
    # 5. Style (CSS, formatting, lint configs)
    if fp.endswith((".css", ".scss")) or fname in (".prettierrc", ".eslintrc", "analysis_options.yaml"):
        return "style"

    low_diff = diff_chunk.lower()
    added_lines = "\n".join(
        l[1:] for l in diff_chunk.splitlines()
        if l.startswith("+") and not l.startswith("+++")
    ).lower()

    # 6. Fix keywords in added diff
    if any(k in added_lines for k in ("fix", "bug", "error", "exception", "null check", "crash", "resolve", "patch")):
        return "fix"
    # 7. Perf keywords
    if any(k in added_lines for k in ("cache", "memoize", "optimize", "performance", "debounce", "benchmark", "index")):
        return "perf"
    # 8. Refactor keywords
    if any(k in added_lines for k in ("refactor", "extract", "rename", "cleanup", "simplify", "helper")):
        return "refactor"
    # 9. Feature keywords or new code files
    if any(k in added_lines for k in ("def ", "class ", "function ", "export ", "feature", "add ", "implement", "widget ")):
        return "feat"
    # Whitespace-only diff check
    changed_non_ws = [
        l[1:].strip() for l in diff_chunk.splitlines()
        if (l.startswith("+") or l.startswith("-")) and not l.startswith(("+++", "---"))
    ]
    if changed_non_ws and all(not x for x in changed_non_ws):
        return "style"
    if "fix" in low_diff:
        return "fix"
    return "feat"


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


def infer_scope(files: list[str]) -> str:
    if not files:
        return "repo"
    top_dirs = []
    for f in files:
        parts = Path(f.replace("\\", "/")).parts
        if len(parts) > 1:
            top_dirs.append(parts[0].lower())
        else:
            top_dirs.append(Path(f).stem.lower())
    # Clean scope characters
    most_common = max(set(top_dirs), key=top_dirs.count)
    cleaned = re.sub(r"[^a-z0-9_\-/]", "-", most_common).strip("-")
    return cleaned or "repo"


def classify_offline(files: list[str], diff_text: str) -> tuple[str, str, list[str]]:
    """Offline heuristic classifier supporting all 9 categories and mixed-category detection."""
    by_file = split_diff_by_file(diff_text)
    file_cats: dict[str, set[str]] = {}
    for f in files:
        cat = classify_file_and_diff(f, by_file.get(f, ""))
        file_cats.setdefault(cat, set()).add(f)

    if not file_cats:
        return "chore", "chore(repo): update staged files", []

    # Primary category by count, tie-broken by priority
    ranked = sorted(
        file_cats.items(),
        key=lambda kv: (len(kv[1]), CATEGORY_PRIORITY.get(kv[0], 0)),
        reverse=True,
    )
    primary_cat = ranked[0][0]
    secondary_cats = [c for c, _ in ranked[1:]]
    scope = infer_scope(files)

    action_verbs = {
        "feat": "add",
        "fix": "fix",
        "docs": "update",
        "style": "format",
        "refactor": "refactor",
        "perf": "optimize",
        "test": "add tests for",
        "build": "update build config for",
        "chore": "update",
    }
    if len(files) == 1:
        target = Path(files[0]).name
    else:
        target = f"{len(files)} files in {scope}"

    header = f"{primary_cat}({scope}): {action_verbs[primary_cat]} {target}"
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

    safe_files, sanitized_diff, skipped_sensitive = sanitize_diff_for_ai(staged_files, staged_diff)
    offline_cat, offline_msg, secondary = classify_offline(staged_files, staged_diff)

    api_key = load_gemini_api_key(repo) if use_ai else None
    source = "offline_fallback"
    final_msg = offline_msg
    category = offline_cat

    if api_key and safe_files:
        prompt = (
            "Generate a concise Conventional Commit message for the staged changes below.\n"
            f"Allowed types ONLY: {', '.join(CATEGORIES)}.\n"
            "Format: <type>(<scope>): <short imperative summary <= 72 chars>\n"
            "Optionally add a blank line and short bullet points.\n"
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
    }


def _extract_non_comment(text: str) -> str:
    return "\n".join(l for l in text.splitlines() if not l.lstrip().startswith("#")).strip()


def run_prepare_commit_msg(
    repo: Path,
    msg_file: Path,
    commit_source: str = "",
    interactive: bool | None = None,
    input_fn: Callable[[str], str] = input,
) -> int:
    # Cleanup any stale temp file first
    git_dir_raw = run_git(repo, ["rev-parse", "--git-dir"]).strip()
    git_dir = (Path(git_dir_raw) if Path(git_dir_raw).is_absolute() else (repo / git_dir_raw)) if git_dir_raw else (repo / ".git")
    stale_tmp = git_dir / "BROWNIE_COMMIT_MSG.tmp"
    if stale_tmp.exists():
        stale_tmp.unlink(missing_ok=True)

    try:
        # 1. Safe skip on merge, rebase, cherry-pick, squash, or amend
        if is_merge_or_rebase_in_progress(repo) or commit_source in ("merge", "squash", "commit"):
            return 0

        existing_raw = msg_file.read_text(encoding="utf-8", errors="replace") if msg_file.exists() else ""
        existing_body = _extract_non_comment(existing_raw)

        # Never silently overwrite an existing commit message (e.g. git commit -m "...")
        if commit_source == "message" or existing_body:
            return 0

        result = generate_commit_suggestion(repo)
        if not result["files"]:
            return 0

        suggested = result["message"]
        stale_tmp.write_text(suggested, encoding="utf-8")

        is_tty = sys.stdin.isatty() if interactive is None else interactive
        if os.environ.get("BROWNIE_NON_INTERACTIVE") == "1" or os.environ.get("CI") == "true":
            is_tty = False

        if not is_tty:
            # Non-interactive environment: only populate empty template if auto-apply requested;
            # otherwise leave comments intact so developer sees suggestion safely.
            if os.environ.get("BROWNIE_AUTO_APPLY") == "1":
                msg_file.write_text(suggested + "\n", encoding="utf-8")
            else:
                commented = "\n".join(f"# [brownie suggestion] {line}" for line in suggested.splitlines())
                msg_file.write_text(commented + "\n" + existing_raw, encoding="utf-8")
            return 0

        print(f"\n[brownie] Suggested commit ({result['source']}):\n---\n{suggested}\n---")
        choice = input_fn("Action: [a]pprove / [e]dit / [c]ancel / [k]eep empty? ").strip().lower()
        if choice in ("a", "approve", "y", "yes"):
            msg_file.write_text(suggested + "\n", encoding="utf-8")
            return 0
        if choice in ("e", "edit"):
            edited = input_fn("Enter commit message (single line or header): ").strip()
            if not edited:
                print("[brownie] Empty edit; commit canceled.", file=sys.stderr)
                return 1
            msg_file.write_text(edited + "\n", encoding="utf-8")
            return 0
        if choice in ("c", "cancel", "q"):
            print("[brownie] Commit canceled by developer.", file=sys.stderr)
            return 1
        # Keep original/empty for manual editor entry
        return 0
    finally:
        if stale_tmp.exists():
            stale_tmp.unlink(missing_ok=True)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Brownie AI Commit Classifier")
    parser.add_argument("--repo", default=".", help="Path to Git repository")
    parser.add_argument("--prepare-msg", help="Path to COMMIT_EDITMSG when called from prepare-commit-msg hook")
    parser.add_argument("--source", default="", help="Git commit_source ($2)")
    parser.add_argument("--offline", action="store_true", help="Force offline heuristic mode")
    parser.add_argument("--json", action="store_true", help="Output JSON result")
    args = parser.parse_args(argv)

    repo = Path(args.repo).resolve()
    if args.prepare_msg:
        return run_prepare_commit_msg(repo, Path(args.prepare_msg), commit_source=args.source)

    res = generate_commit_suggestion(repo, use_ai=not args.offline)
    if args.json:
        print(json.dumps(res, ensure_ascii=False, indent=2))
    else:
        print(res["message"])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
