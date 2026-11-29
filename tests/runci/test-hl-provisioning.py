#!/usr/bin/env python3
"""Test HashLink provisioning on Linux or macOS with a local Git fixture.

Run with Python 3, Git, CMake, Make, and a built Haxe compiler.
"""

import argparse
from concurrent.futures import ThreadPoolExecutor
import os
from pathlib import Path
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory


REPO = Path(__file__).resolve().parents[2]
HASHLINK_REVISION = "b7a46cd1b666eec163d35bf2335fabf7c6b24a3a"

GIT_WRAPPER = """\
if [ "$1" = -C ] && [ "$3" = fetch ]; then
    [ "$5" = https://github.com/HaxeFoundation/hashlink.git ] &&
        [ "$6" = "$HASHLINK_REVISION" ] || exit 1
    printf 'fetch\\n' >> "$PROVISION_LOG"
    # Keep the first cache cold until both callers reach CMake script mode.
    for attempt in 1 2 3 4 5; do
        [ "$(grep -c '^provision$' "$PROVISION_LOG")" -ge "$EXPECTED_CALLERS" ] && break
        sleep 1
    done
    [ "$(grep -c '^provision$' "$PROVISION_LOG")" -ge "$EXPECTED_CALLERS" ] || exit 1
    exec "$REAL_GIT" -C "$2" fetch --depth=1 "$HASHLINK_FIXTURE" "$FIXTURE_REVISION"
fi
if [ "$1" = -C ] && [ "$3" = checkout ] && [ "$5" = "$HASHLINK_REVISION" ]; then
    exec "$REAL_GIT" -C "$2" checkout --detach "$FIXTURE_REVISION"
fi
if [ "$1" = --no-optional-locks ] && [ "$4" = diff ] && [ "$6" = "$HASHLINK_REVISION" ]; then
    exec "$REAL_GIT" "$1" "$2" "$3" "$4" "$5" "$FIXTURE_REVISION" "$7" "$8"
fi
if [ "$1" = init ]; then
    exec "$REAL_GIT" "$@"
fi
echo "Unexpected fixture Git command: $*" >&2
exit 1
"""

CMAKE_WRAPPER = """\
case "$1" in
    -DCACHE_LOCK=*) printf 'provision\\n' >> "$PROVISION_LOG" ;;
    -GNinja) shift; set -- '-GUnix Makefiles' "$@" ;;
    --build) [ "$#" -ne 2 ] || printf 'build\\n' >> "$PROVISION_LOG" ;;
esac
exec "$REAL_CMAKE" "$@"
"""


def write_command(path, script):
    path.write_text("#!/bin/sh\n" + script + "\n", encoding="utf-8")
    path.chmod(0o755)


def make_fixture(source, git):
    helper = source / "other/haxelib"
    helper.mkdir(parents=True)
    (helper / "Run.hx").write_text("class Run { static function main() {} }\n", encoding="utf-8")
    (helper / "haxelib.json").write_text('{"name":"hashlink","main":"Run"}\n', encoding="utf-8")
    (source / "hl.h").write_text("/* HashLink provisioning fixture */\n", encoding="utf-8")
    write_command(source / "hl", "exit 0")
    (source / "CMakeLists.txt").write_text(
        "cmake_minimum_required(VERSION 3.13)\n"
        "project(HashLinkFixture NONE)\n"
        "install(PROGRAMS hl DESTINATION bin)\n"
        "install(FILES hl.h DESTINATION include)\n",
        encoding="utf-8",
    )
    for args in (
        ["init", "--quiet"],
        ["add", "."],
        ["-c", "user.name=Fixture", "-c", "user.email=fixture@example.invalid", "-c", "commit.gpgsign=false",
         "commit", "--quiet", "-m", "Fixture"],
    ):
        subprocess.run([git, *args], cwd=source, check=True, timeout=10)
    return subprocess.check_output([git, "rev-parse", "HEAD"], cwd=source, text=True, timeout=10).strip()


def check_provisioning(work, haxe, git, cmake):
    fixture = work / "hashlink fixture"
    revision = make_fixture(fixture, git)
    tools = work / "bin"
    tools.mkdir()
    (tools / "haxe").symlink_to(haxe)
    write_command(tools / "git", GIT_WRAPPER)
    write_command(tools / "cmake", CMAKE_WRAPPER)
    write_command(tools / "hl", "exit 1")
    write_command(tools / "haxelib", 'test "$1" = dev && test "$2" = hashlink')
    write_command(tools / "dpkg-query", "exit 0")

    (work / "ProvisionHashLink.hx").write_text(
        "class ProvisionHashLink {\n"
        "    static function main() runci.targets.Hl.getHlDependencies();\n"
        "}\n",
        encoding="utf-8",
    )
    home = work / "home"
    # RunCi creates this shared directory before invoking the HL target.
    (home / "haxe-ci/downloads").mkdir(parents=True)
    log = work / "provision.log"
    env = os.environ.copy()
    env.update(
        HOME=str(home),
        PATH=os.pathsep.join((str(tools), env["PATH"])),
        HAXE_STD_PATH=str(REPO / "std"),
        GITHUB_ACTIONS="true",
        REAL_GIT=git,
        REAL_CMAKE=cmake,
        HASHLINK_FIXTURE=str(fixture),
        HASHLINK_REVISION=HASHLINK_REVISION,
        FIXTURE_REVISION=revision,
        PROVISION_LOG=str(log),
        EXPECTED_CALLERS="2",
    )

    def provision():
        result = subprocess.run(
            [str(haxe), "-cp", str(work), "--run", "ProvisionHashLink"],
            cwd=REPO / "tests", env=env, capture_output=True, text=True, timeout=30,
        )
        if result.returncode:
            raise RuntimeError(result.stdout + result.stderr)

    with ThreadPoolExecutor(max_workers=2) as callers:
        attempts = [callers.submit(provision) for _ in range(2)]
        failures = [attempt.exception() for attempt in attempts]
    if any(failures):
        raise RuntimeError("\n".join(str(failure) for failure in failures if failure))
    events = log.read_text(encoding="utf-8").splitlines()
    if sorted(events) != ["build", "fetch", "provision", "provision"]:
        raise AssertionError(f"Expected two callers and one cold install, got {events}")

    cache_name = f"hashlink-{HASHLINK_REVISION}"
    downloads = home / "haxe-ci/downloads"
    helper = downloads / cache_name / "other/haxelib/Run.hx"
    manifest = downloads / f"{cache_name}-build/install_manifest.txt"
    helper.unlink()
    if not manifest.is_file() or not helper.with_name("haxelib.json").is_file():
        raise AssertionError("The repair fixture should retain the manifest and helper metadata")
    # Simulate a CMake build cache copied from a different location.
    cmake_cache = manifest.with_name("CMakeCache.txt")
    cache_lines = cmake_cache.read_text(encoding="utf-8").splitlines()
    cmake_cache.write_text(
        "\n".join(
            f"CMAKE_CACHEFILE_DIR:INTERNAL={work / 'old build'}"
            if line.startswith("CMAKE_CACHEFILE_DIR:INTERNAL=") else line
            for line in cache_lines
        ) + "\n",
        encoding="utf-8",
    )
    env["EXPECTED_CALLERS"] = "1"

    def verify_repair(missing_file):
        log.write_text("", encoding="utf-8")
        provision()
        events = log.read_text(encoding="utf-8").splitlines()
        if not missing_file.is_file() or events != ["provision", "fetch", "build"]:
            raise AssertionError(f"Expected the runner to restore {missing_file.name}, got {events}")

    verify_repair(helper)

    # A copied manifest still points at the intact original installation.
    copied_home = work / "copied home"
    shutil.copytree(home, copied_home, symlinks=True)
    copied_header = copied_home / "haxe-ci" / cache_name / "include/hl.h"
    copied_header.unlink()
    env["HOME"] = str(copied_home)
    verify_repair(copied_header)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--haxe", type=Path, default=REPO / "haxe")
    haxe = parser.parse_args().haxe.resolve()
    git = shutil.which("git")
    cmake = shutil.which("cmake")
    if sys.platform not in ("linux", "darwin"):
        parser.error("this test uses a POSIX shell fixture")
    if not os.access(haxe, os.X_OK) or not git or not cmake or not shutil.which("make"):
        parser.error("build Haxe and install Git, CMake, and Make before running this test")
    with TemporaryDirectory(prefix="hashlink provisioning ") as directory:
        check_provisioning(Path(directory), haxe, git, cmake)
    print("HashLink provisioning regression passed")


if __name__ == "__main__":
    main()
