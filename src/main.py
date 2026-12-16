"""Run offline Swift tests. The installed helper has no Python dependency."""

import argparse
import os
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / ".build"
COMMON = sorted(p for p in (ROOT / "src").glob("*.swift") if p.name != "main.swift")


def compile_test(name, *sources):
    binary = BUILD / name
    subprocess.run(
        ["xcrun", "swiftc", "-warnings-as-errors", *sources, "-o", binary],
        check=True,
        cwd=ROOT,
    )
    return binary


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--ui", action="store_true", help="Exercise mock macOS windows")
    args = parser.parse_args()
    BUILD.mkdir(exist_ok=True)
    checks = compile_test("checks", *COMMON, "tests/checks.swift")
    env = dict(os.environ, OFFAIR_EXTRA_IDS="test.dictator,com.microsoft.teams2")
    subprocess.run([checks, "--unit"], env=env, check=True)
    if args.ui:
        fixture = compile_test("fixture", "tests/fixture.swift")
        activity = compile_test(
            "activity", "-DGUARD_TEST", *COMMON, "tests/MonitorTests.swift"
        )
        for binary in [checks, activity]:
            subprocess.run([binary, fixture], check=True)


if __name__ == "__main__":
    main()
