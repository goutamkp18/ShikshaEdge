import re
import sys
from pathlib import Path

try:
    from . import CATEGORIES
except ImportError:
    from __init__ import CATEGORIES

CONVENTIONAL_RE = re.compile(
    rf"^({'|'.join(CATEGORIES)})(\([a-zA-Z0-9_.\-/]+\))?(!)?:\s+(.+)$"
)
SPECIAL_GIT_PREFIXES = ("Merge ", "Revert ", "fixup! ", "squash! ", "amend! ")


def validate_commit_message(raw_message: str) -> tuple[bool, str]:
    """Validates a Git commit message against the 9 Brownie Conventional Commit categories."""
    lines = [
        line for line in raw_message.splitlines()
        if not line.lstrip().startswith("#")
    ]
    cleaned = "\n".join(lines).strip()
    if not cleaned:
        return False, "Commit message is empty. Expected '<type>(<scope>): <description>'."

    first_line = cleaned.splitlines()[0].strip()
    if first_line.startswith(SPECIAL_GIT_PREFIXES):
        return True, "Valid Git system/merge commit message."

    match = CONVENTIONAL_RE.match(first_line)
    if not match:
        allowed = ", ".join(CATEGORIES)
        return (
            False,
            f"Invalid commit format: '{first_line}'. Must start with one of [{allowed}] "
            f"followed by optional '(scope): description'.",
        )

    subject = match.group(4).strip()
    if len(subject) < 3:
        return False, "Commit description is too short (minimum 3 characters)."
    if len(first_line) > 72:
        return False, f"Commit header is {len(first_line)} chars (maximum 72 characters)."

    return True, f"Valid '{match.group(1)}' commit message."


def main(argv: list[str] | None = None) -> int:
    args = argv if argv is not None else sys.argv[1:]
    if not args:
        print("Usage: validate_commit_msg.py <commit-msg-file>", file=sys.stderr)
        return 1
    msg_path = Path(args[0])
    if not msg_path.exists():
        print(f"Commit message file not found: {msg_path}", file=sys.stderr)
        return 1

    ok, detail = validate_commit_message(msg_path.read_text(encoding="utf-8", errors="replace"))
    if not ok:
        print(f"[brownie commit-msg] REJECTED: {detail}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
