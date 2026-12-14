"""Decide whether pasted text needs bracketed paste confirmation."""

from libghostty_mojo import is_paste_safe


def main() raises:
    var candidates = [
        "ls -la",
        "echo 'héllo 👻'",
        "rm -rf /\n",
        "make build\nmake test\n",
        "",
    ]

    for candidate in candidates:
        var verdict = "safe" if is_paste_safe(candidate) else "NEEDS CONFIRMATION"
        print(verdict, "  ", repr(candidate))
