import argparse
import stat
from pathlib import Path

BROWNIE_MARKER = "# BROWNIE_MANAGED_HOOK"
HOOK_NAMES = ("pre-commit", "prepare-commit-msg", "commit-msg")
TOOLS_DIR = Path(__file__).resolve().parent


def _build_hook_script(hook_name: str, repo_root: Path, has_backup: bool) -> str:
    backup_rel = f".git/hooks/{hook_name}.brownie-backup"
    if hook_name == "pre-commit":
        brownie_cmd = f'python "{(TOOLS_DIR / "commit_ai.py").as_posix()}" --repo "{repo_root.as_posix()}" --pre-commit'
    elif hook_name == "prepare-commit-msg":
        brownie_cmd = (
            f'python "{(TOOLS_DIR / "commit_ai.py").as_posix()}" '
            f'--repo "{repo_root.as_posix()}" --prepare-msg "$1" --source "${{2:-}}"'
        )
    else:
        brownie_cmd = f'python "{(TOOLS_DIR / "validate_commit_msg.py").as_posix()}" "$1"'

    lines = [
        "#!/usr/bin/env sh",
        BROWNIE_MARKER,
        "set -e",
    ]
    if has_backup:
        lines.extend([
            f'if [ -f "{backup_rel}" ]; then',
            f'  sh "{backup_rel}" "$@"',
            "fi",
        ])
    lines.append(brownie_cmd)
    return "\n".join(lines) + "\n"


def _make_executable(path: Path) -> None:
    try:
        mode = path.stat().st_mode
        path.chmod(mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)
    except OSError:
        pass


def install_hooks(repo: Path) -> dict[str, str]:
    hooks_dir = repo / ".git" / "hooks"
    if not hooks_dir.exists():
        raise FileNotFoundError(f"Git hooks directory not found: {hooks_dir}")

    status = {}
    for hook in HOOK_NAMES:
        hook_path = hooks_dir / hook
        backup_path = hooks_dir / f"{hook}.brownie-backup"
        has_backup = backup_path.exists()

        if hook_path.exists():
            existing = hook_path.read_text(encoding="utf-8", errors="replace")
            if BROWNIE_MARKER not in existing and not backup_path.exists():
                hook_path.replace(backup_path)
                has_backup = True

        with open(hook_path, "w", encoding="utf-8", newline="\n") as hf:
            hf.write(_build_hook_script(hook, repo.resolve(), has_backup))
        _make_executable(hook_path)
        status[hook] = "installed (chained existing hook)" if has_backup else "installed"
    return status


def uninstall_hooks(repo: Path) -> dict[str, str]:
    hooks_dir = repo / ".git" / "hooks"
    status = {}
    for hook in HOOK_NAMES:
        hook_path = hooks_dir / hook
        backup_path = hooks_dir / f"{hook}.brownie-backup"

        if hook_path.exists():
            content = hook_path.read_text(encoding="utf-8", errors="replace")
            if BROWNIE_MARKER in content:
                hook_path.unlink()
                if backup_path.exists():
                    backup_path.replace(hook_path)
                    status[hook] = "uninstalled & restored backup"
                else:
                    status[hook] = "uninstalled"
            else:
                status[hook] = "skipped (not managed by Brownie)"
        elif backup_path.exists():
            backup_path.replace(hook_path)
            status[hook] = "restored backup"
        else:
            status[hook] = "not installed"
    return status


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Install or uninstall all 3 Brownie Git hooks safely.")
    parser.add_argument("--repo", default=".", help="Path to Git repository")
    parser.add_argument("--uninstall", action="store_true", help="Remove Brownie hooks and restore any backups")
    args = parser.parse_args(argv)

    repo = Path(args.repo).resolve()
    res = uninstall_hooks(repo) if args.uninstall else install_hooks(repo)
    for k, v in res.items():
        print(f"[brownie hooks] {k}: {v}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
