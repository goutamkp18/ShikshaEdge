import argparse
import json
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


def _collect_repo_signals(repo: Path) -> dict:
    files = []
    filenames = set()
    for p in repo.rglob("*"):
        if any(part in IGNORE_DIRS for part in p.parts):
            continue
        if p.is_file():
            rel = p.relative_to(repo).as_posix()
            files.append(rel.lower())
            filenames.add(p.name.lower())
            if len(files) >= 2500:
                break

    stacks = []
    if "pubspec.yaml" in filenames:
        stacks.append("Flutter / Dart")
    if "package.json" in filenames:
        stacks.append("Node.js / JavaScript")
    if "tsconfig.json" in filenames:
        stacks.append("TypeScript")
    if "requirements.txt" in filenames or "requirements-audio.txt" in filenames or "pyproject.toml" in filenames or any(f.endswith(".py") for f in files):
        stacks.append("Python")
    if "cargo.toml" in filenames:
        stacks.append("Rust")
    if "go.mod" in filenames:
        stacks.append("Go")
    if "dockerfile" in filenames:
        stacks.append("Docker")
    if any(f.endswith(".sql") for f in files):
        stacks.append("PostgreSQL / SQL")

    joined = "\n".join(files)
    # Classify repository domain
    if "pubspec.yaml" in filenames and ("bkt_engine" in joined or "curriculum_catalogue.json" in filenames):
        domain = "edtech_mobile"
    elif any(k in joined for k in ("ledger", "payment", "wallet", "invoice", "upi", "stripe", "fintech")):
        domain = "fintech"
    elif any(k in joined for k in ("train.py", "model.py", "pytorch", "tensorflow", "notebook", ".ipynb", "inference", "embedding")):
        domain = "ai_ml"
    elif "package.json" in filenames or any(k in joined for k in ("app.tsx", "index.html", "routes/", "fastapi", "flask", "express")):
        domain = "web_app"
    else:
        domain = "developer_tool"

    problem_text = ""
    problem_file = repo / "PROBLEM.md"
    if problem_file.is_file():
        problem_text = problem_file.read_text(encoding="utf-8", errors="replace").strip()

    return {
        "repo_name": repo.resolve().name,
        "files": files,
        "filenames": filenames,
        "stacks": stacks or ["General Software Project"],
        "domain": domain,
        "problem_text": problem_text,
    }


def _verified_shikshaedge_features(repo: Path) -> list[str]:
    features = []
    if (repo / "android-app" / "lib" / "core" / "database" / "database_helper.dart").is_file():
        features.append("**Offline-First Flutter & SQLite App**: Local SQLite (`v3`) storage for profiles, curriculum, BKT mastery, and sync queue.")
    if (repo / "android-app" / "lib" / "services" / "adaptive_learning" / "bkt_engine.dart").is_file():
        features.append("**Bayesian Knowledge Tracing (BKT) & Adaptive Quizzes**: On-device mastery estimation (`L0=0.30, T=0.10, G=0.20, S=0.10`) with live `English | ಕನ್ನಡ | हिन्दी` switching.")
    if (repo / "android-app" / "lib" / "services" / "classroom" / "classroom_service.dart").is_file():
        features.append("**Mandatory Classroom Enrollment & Supabase Sync**: Server-side classroom verification (`validate_classroom_code`, `enroll_student_in_classroom`), RLS isolation, and academic-only sync.")
    if (repo / "TEACHER_DASHBOARD_CONTRACT.md").is_file():
        features.append("**Teacher Dashboard Integration**: Documented data contract and `classroom_mastery` RLS view for authorized teachers.")
    if (repo / "bundles" / "publication_metadata_v1.1.0.json").is_file():
        features.append("**Classes 3–7 Trilingual Bundles (`v1.1.0`)**: 72 chapters and 1,080 trilingual questions packaged with SHA-256 verification.")
    if (repo / "narration_scripts" / "revision_lectures" / "manifest.json").is_file():
        audio_manifest = repo / "audio" / "audio_manifest.json"
        if audio_manifest.is_file():
            features.append("**ElevenLabs Revision Lectures**: Offline chapter lecture MP3s integrated into the revision player.")
        else:
            features.append("**ElevenLabs Revision Lectures (Scripts & Player Ready)**: 216 trilingual lecture scripts and offline `just_audio` player integrated; paid MP3 synthesis pending approval.")
    return features


def _build_domain_sections(repo: Path, signals: dict) -> list[str]:
    domain = signals["domain"]
    files = signals["files"]

    if domain == "edtech_mobile":
        verified = _verified_shikshaedge_features(repo)
        lines = [
            "### Verified Platform Capabilities",
            "",
            *[f"- {item}" for item in verified],
        ]
        return lines

    if domain == "ai_ml":
        ml_files = [f for f in files if any(k in f for k in ("model", "train", "infer", "eval", ".ipynb"))][:6]
        return [
            "### Model & Inference Architecture",
            "",
            f"- **Core ML Modules**: {', '.join(f'`{f}`' for f in ml_files) or 'Detected AI/ML pipeline'}",
            "- **Execution**: Supports reproducible local inference and automated validation.",
        ]

    if domain == "fintech":
        fin_files = [f for f in files if any(k in f for k in ("ledger", "payment", "wallet", "audit", "auth"))][:6]
        return [
            "### Ledger, Payments & Compliance Controls",
            "",
            f"- **Financial Modules**: {', '.join(f'`{f}`' for f in fin_files) or 'Core transaction modules'}",
            "- **Security & Auditability**: Input validation, idempotent transaction handling, and secret redaction.",
        ]

    if domain == "web_app":
        web_files = [f for f in files if any(k in f for k in ("package.json", "tsconfig", "route", "api", "index.html", "app."))][:6]
        return [
            "### Web Application & API Structure",
            "",
            f"- **Entrypoints & Routes**: {', '.join(f'`{f}`' for f in web_files) or 'Web frontend & API'}",
            "- **Deployment**: Configured for reproducible builds and environment isolation.",
        ]

    # developer_tool
    cli_files = [f for f in files if f.endswith((".py", ".sh", ".ps1", ".ts"))][:6]
    return [
        "### Developer Tooling & CLI Surface",
        "",
        f"- **Automation Modules**: {', '.join(f'`{f}`' for f in cli_files) or 'CLI utilities'}",
        "- **Extensibility**: Modular hooks and offline-capable workflows.",
    ]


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
    signals = _collect_repo_signals(repo)
    repo_name = signals["repo_name"]
    stacks = signals["stacks"]
    domain = signals["domain"]
    top_dirs = sorted(
        d.name for d in repo.iterdir()
        if d.is_dir() and d.name not in IGNORE_DIRS and not d.name.startswith(".")
    )

    problem_excerpt = ""
    if signals["problem_text"]:
        for line in signals["problem_text"].splitlines():
            s = line.strip()
            if s and not s.startswith(("#", "---")):
                problem_excerpt = s.lstrip("> ").strip()
                break

    overview = (
        f"**{repo_name}** (`{domain}`) is built with **{', '.join(stacks)}**. "
        + (f"Problem focus: {problem_excerpt}" if problem_excerpt else f"Key modules: {', '.join(f'`{d}/`' for d in top_dirs[:8]) or '`./`'}.")
    )

    api_key = load_gemini_api_key(repo) if use_ai else None
    if api_key:
        prompt = (
            f"Write a concise 2-sentence technical overview for repository '{repo_name}' (domain: {domain}).\n"
            f"Detected stack: {', '.join(stacks)}.\n"
            f"Problem context: {problem_excerpt or 'General software repository'}.\n"
            "Do not invent unverified features or credentials. Plain Markdown only."
        )
        ai_text = generate_text(prompt, api_key)
        if ai_text and len(ai_text) < 600:
            overview = ai_text.strip()

    lines = [
        SUMMARY_START,
        "### Personalized Project Summary (Auto-Generated)",
        "",
        overview,
        "",
        f"- **Repository Category**: `{domain}`",
        f"- **Detected Stack**: {', '.join(stacks)}",
        f"- **Problem Statement Source**: `{'PROBLEM.md' if signals['problem_text'] else 'Repository Inspection'}`",
        f"- **Key Directories**: {', '.join(f'`{d}/`' for d in top_dirs[:10]) or 'None'}",
        "",
        *_build_domain_sections(repo, signals),
        SUMMARY_END,
    ]
    return "\n".join(lines)


def build_recent_changes_block(repo: Path) -> str:
    commits = get_recent_commits(repo, limit=10)
    lines = [
        CHANGES_START,
        "### Recent wHACKiest Categorized Changes",
        "",
    ]
    if not commits:
        lines.append("- _No commits recorded yet._")
    else:
        cat_re = re.compile(rf"^({'|'.join(CATEGORIES)}):\s*(.+)$")
        for sha, msg in commits:
            m = cat_re.match(msg)
            if m:
                cat, desc = m.group(1), m.group(2)
                lines.append(f"- `{sha}` **`{cat}`**: {desc}")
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
    parser = argparse.ArgumentParser(description="Idempotent Brownie Personalized README Updater")
    parser.add_argument("--repo", default=".", help="Path to Git repository")
    parser.add_argument("--offline", action="store_true", help="Force offline fallback mode")
    args = parser.parse_args(argv)

    changed, path = update_readme(Path(args.repo).resolve(), use_ai=not args.offline)
    print(f"[brownie readme] {'Updated' if changed else 'Unchanged (idempotent)'}: {path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
