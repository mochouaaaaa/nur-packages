import argparse
import json
import re
import shlex
import subprocess
from pathlib import Path


def main():
    parser = argparse.ArgumentParser(description="Run the repository's package updaters.")
    parser.add_argument("package", nargs="?", help="Update only this package attribute")
    parser.add_argument("--dry-run", action="store_true", help="Print the update commands")
    parser.add_argument("--message-file", type=Path, help="Write the CI commit message here")
    args = parser.parse_args()

    root = Path(__file__).resolve().parents[2]
    plan = json.loads(subprocess.check_output(
        ["nix", "eval", "--impure", "--json", "--file", ".github/scripts/update-plan.nix"],
        cwd=root,
    ))
    if args.package:
        plan = [entry for entry in plan if entry["attr"] == args.package]
        if not plan:
            parser.error(f"No updater configured for {args.package!r}")

    summaries = []
    for entry in plan:
        command = entry["command"]
        print(f"-> {shlex.join(command)}", flush=True)
        if args.dry_run:
            continue

        with subprocess.Popen(command, cwd=root, text=True, stdout=subprocess.PIPE,
                              stderr=subprocess.STDOUT) as proc:
            for line in proc.stdout:
                print(line, end="", flush=True)
                match = re.search(r"\bUpdate\s+(\S+)\s+->\s+(\S+)", line)
                if match:
                    summaries.append(f"[{entry['attr']}] {match[0]}")
            if status := proc.wait():
                raise SystemExit(f"{entry['attr']} updater exited with status {status}")

    if args.message_file and not args.dry_run:
        args.message_file.write_text(
            "chore: auto-update packages\n\n" + "\n".join(summaries) + "\n",
            encoding="utf-8",
        )


if __name__ == "__main__":
    main()
