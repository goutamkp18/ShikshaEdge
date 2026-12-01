import argparse
import re
import subprocess
from pathlib import Path

try:
    from . import CATEGORIES
    from .gemini_client import generate_text, load_gemini_api_key
except ImportError:
    from __init__ import CATEGORIES
    from gemini_client import generate_text, load_gemini_api_key

SUMMARY_START = "<!-- BROWNIE:AUTO-SUMMARY:START -->"
SUMMARY_END = "<!-- BROWNIE:AUTO-SUMMARY:END -->"
CHANGES_START = "<!-- BROWNIE:RECENT-CHANGES:START -->"
CHANGES_END = "<!-- BROWNIE:RECENT-CHANGES:END -->"

IGNORE_DIRS = {".git", "node_modules", ".dart_tool", "build", "__pycache__", ".venv", "venv", "bundle_staging"}


def detect_tech_stack(repo: Path) -> list[str]:
    stacks = []
    files = set()
    for p in repo.rglob("*"):
        if any(part in IGNORE_DIRS for part in p.parts):
            continue
        if p.is_file():
            files.add(p.name.lower())
            if len(files) > 2000:
                break

    if "pubspec.yaml" in files:
        stacks.append("Flutter / Dart")
    if "package.json" in files:
        stacks.append("Node.js / JavaScript")
    if "tsconfig.json" in files:
        stacks.append("TypeScript")
    if "requirements.txt" in files or "pyproject.toml" in files or any(f.endswith(".py") for f in files):
        stacks.append("Python")
    if "cargo.toml" in files:
        stacks.append("Rust")
    if "go.mod" in files:
        stacks.append("Go")
    if "dockerfile" in files:
        stacks.append("Docker")
    if any(f.endswith(".sql") for f in files):
        stacks.append("PostgreSQL / SQL")
    return stacks or ["General Software Project"]


def get_recent_commits(repo: Path, limit: int = 10) -> list[tuple[str, str]]:
    res = subprocess.run(
        ["git", "-C", str(repo), "log", f"-n{limit}", "--pretty=format:%h|%s"],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    if res.returncode != 0 or not res.stdout.strip():
        return []
    commits = []
    for line in res.stdout.strip().splitlines():
        if "|" in line:
            sha, msg = line.split("|", 1)
            commits.append((sha.strip(), msg.strip()))
    return commits


def build_summary_block(repo: Path, use_ai: bool = True) -> str:
    repo_name = repo.resolve().name
    stacks = detect_tech_stack(repo)
    top_dirs = sorted(
        d.name for d in repo.iterdir()
        if d.is_dir() and d.name not in IGNORE_DIRS and not d.name.startswith(".")
    )

    overview = (
        f"**{repo_name}** is powered by **{', '.join(stacks)}**. "
        f"Top-level modules: {', '.join(f'`{d}/`' for d in top_dirs[:8]) or '`./`'}."
    )

    api_key = load_gemini_api_key(repo) if use_ai else None
    if api_key:
        prompt = (
            f"Write a concise 2-sentence technical overview for repository '{repo_name}'.\n"
            f"Detected stack: {', '.join(stacks)}.\n"
            f"Top-level directories: {', '.join(top_dirs[:10])}.\n"
            "Do not invent features, URLs, or credentials. Plain Markdown only."
        )
        ai_text = generate_text(prompt, api_key)
        if ai_text and len(ai_text) < 600:
            overview = ai_text.strip()

    lines = [
        SUMMARY_START,
        "### Project Overview (Auto-Generated)",
        "",
        overview,
        "",
        f"- **Detected Stack**: {', '.join(stacks)}",
        f"- **Key Directories**: {', '.join(f'`{d}/`' for d in top_dirs[:10]) or 'None'}",
        SUMMARY_END,
    ]
    return "\n".join(lines)


def build_recent_changes_block(repo: Path) -> str:
    commits = get_recent_commits(repo, limit=10)
    lines = [
        CHANGES_START,
        "### Recent Categorized Changes",
        "",
    ]
    if not commits:
        lines.append("- _No commits recorded yet._")
    else:
        cat_re = re.compile(rf"^({'|'.join(CATEGORIES)})(\([^)]+\))?:\s*(.+)$")
        for sha, msg in commits:
            m = cat_re.match(msg)
            if m:
                cat, scope, desc = m.group(1), m.group(2) or "", m.group(3)
                lines.append(f"- `{sha}` **`{cat}{scope}`**: {desc}")
            else:
                lines.append(f"- `{sha}` {msg}")
    lines.append(CHANGES_END)
    return "\n".join(lines)


def _replace_or_append_block(content: str, start_marker: str, end_marker: str, new_block: str) -> str:
    pattern = re.compile(
        re.escape(start_marker) + r".*?" + re.escape(end_marker),
        flags=re.DOTALL,
    )
    if pattern.search(content):
        return pattern.sub(lambda _: new_block, content, count=1)
    sep = "\n\n" if content and not content.endswith("\n\n") else ("\n" if content and not content.endswith("\n") else "")
    return content + sep + new_block + "\n"


def update_readme(repo: Path, use_ai: bool = True) -> tuple[bool, Path]:
    readme_path = repo / "README.md"
    if readme_path.exists():
        original = readme_path.read_text(encoding="utf-8")
    else:
        original = f"# {repo.resolve().name}\n"

    summary_block = build_summary_block(repo, use_ai=use_ai)
    changes_block = build_recent_changes_block(repo)

    updated = _replace_or_append_block(original, SUMMARY_START, SUMMARY_END, summary_block)
    updated = _replace_or_append_block(updated, CHANGES_START, CHANGES_END, changes_block)
    if not updated.endswith("\n"):
        updated += "\n"

    changed = updated != original
    if changed:
        readme_path.write_text(updated, encoding="utf-8")
    return changed, readme_path


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Idempotent Brownie README updater")
    parser.add_argument("--repo", default=".", help="Path to Git repository")
    parser.add_argument("--offline", action="store_true", help="Force offline fallback mode")
    args = parser.parse_args(argv)

    changed, path = update_readme(Path(args.repo).resolve(), use_ai=not args.offline)
    print(f"[brownie readme] {'Updated' if changed else 'Unchanged (idempotent)'}: {path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
