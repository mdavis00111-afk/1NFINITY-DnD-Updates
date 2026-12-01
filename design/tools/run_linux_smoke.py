#!/usr/bin/env python3
"""Run Godot smoke suites in a disposable Linux project with a test SQLite transport."""

import argparse
import json
import os
from pathlib import Path
import shutil
import sqlite3
import struct
import time
import subprocess
import sys
from tempfile import TemporaryDirectory


def sqlite_worker():
    # Mirrors the production protocol while using the Linux system SQLite.
    connections = {}
    while header := sys.stdin.buffer.read(4):
        size, = struct.unpack("<I", header)
        request = json.loads(sys.stdin.buffer.read(size))
        started = time.monotonic_ns()
        readonly = request["readonly"]
        mode = "ro" if readonly else "rwc"
        key = (request["database"], mode)
        db = connections.pop(key, None)
        try:
            if db is None:
                if len(connections) == 8:
                    connections.pop(next(iter(connections))).close()
                uri = Path(request["database"]).as_uri() + "?mode=" + mode
                db = sqlite3.connect(uri, uri=True, timeout=5, isolation_level=None)
                db.execute("PRAGMA foreign_keys = ON")
            if not readonly:
                db.execute("BEGIN IMMEDIATE")
            results = []
            for statement in request["statements"]:
                params = [None if value is None else str(value) for value in statement["params"]]
                cursor = db.execute(statement["sql"], params)
                rows = []
                if cursor.description:
                    columns = [column[0] for column in cursor.description]
                    rows = [
                        {name: None if value is None else str(value)
                         for name, value in zip(columns, row)}
                        for row in cursor
                    ]
                results.append(rows)
            if not readonly:
                db.execute("COMMIT")
                if os.environ.get("INFINITY_TEST_DROP_ROLL_ACK") == "1" and any(
                    statement["sql"].startswith("INSERT INTO gameplay_requests(")
                    and "roll_dice" in statement["params"]
                    for statement in request["statements"]
                ):
                    db.close()
                    break
            if db.in_transaction:
                raise sqlite3.OperationalError("SQLite batch left a transaction open")
            connections[key] = db
            response = {"ok": True, "results": results}
        except (sqlite3.Error, ValueError) as error:
            if db is not None:
                db.close()
            response = {"ok": False, "error": str(error)}
        response["connections"] = len(connections)
        response["database_elapsed_ms"] = (time.monotonic_ns() - started) / 1e6
        payload = json.dumps(response).encode()
        sys.stdout.buffer.write(struct.pack("<I", len(payload)))
        sys.stdout.buffer.write(payload)
        sys.stdout.buffer.flush()
    for db in connections.values():
        db.close()


def patch_copy(adapter):
    source = adapter.read_text(encoding="utf-8")
    start = source.index("static func start_worker")
    end = source.index("static func run", start)
    command = (
        "static func start_worker() -> Dictionary:\n"
        '\treturn OS.execute_with_pipe(OS.get_environment("INFINITY_TEST_PYTHON"), PackedStringArray(['
        'OS.get_environment("INFINITY_TEST_TRANSPORT"), "--sqlite-worker"]))\n\n'
    )
    adapter.write_text(source[:start] + command + source[end:], encoding="utf-8")


SUITES = ("sqlite", "character", "layout", "campaign", "ai_profile", "gameplay", "world", "coordinator", "cartography_assets", "cartography_renderer", "persistence", "noncombat", "m04_parity", "m05_spell_math", "m05_effect_storage", "m05_decision", "complete_gameplay", "semantic_integration")


def run(suites, semantic_mode=None):
    repo = Path(__file__).resolve().parents[2]
    with TemporaryDirectory(prefix="infinity-linux-smoke-") as temp:
        root = Path(temp)
        project = root / "game"
        shutil.copytree(repo / "game", project, ignore=shutil.ignore_patterns(".godot"))
        patch_copy(project / "systems" / "sqlite.gd")
        child_env = {
            **os.environ,
            "INFINITY_TEST_PYTHON": sys.executable,
            "INFINITY_TEST_TRANSPORT": str(Path(__file__).resolve()),
            "XDG_CACHE_HOME": str(root / "cache"),
            "XDG_CONFIG_HOME": str(root / "config"),
            "XDG_DATA_HOME": str(root / "data"),
        }
        godot = ["godot", "--headless", "--path", str(project)]
        imported = subprocess.run(
            [*godot, "--editor", "--import"], env=child_env, capture_output=True, text=True, timeout=90
        )
        import_output = imported.stdout + imported.stderr
        if imported.returncode or "ERROR:" in import_output:
            print(import_output, end="", file=sys.stderr)
            return imported.returncode or 1
        print("Godot import passed using the disposable Linux test copy.", flush=True)
        failed = False
        for index, suite in enumerate(suites):
            # Separate fresh user:// for every suite; campaign and AI tests refuse existing saves/settings.
            suite_root = root / f"suite-{index}-{suite}"
            data = suite_root / "data"
            suite_env = {
                **child_env,
                "XDG_CACHE_HOME": str(suite_root / "cache"),
                "XDG_CONFIG_HOME": str(suite_root / "config"),
                "XDG_DATA_HOME": str(data),
                "INFINITY_TEST_USER_ROOT": str(data / "1NFINITY_DnD_Godot"),
            }
            command = [*godot, "--script", f"res://tests/{suite}_smoke.gd"]
            if suite == "semantic_integration" and semantic_mode:
                if semantic_mode == "menu-shortcuts":
                    command[1:1] = ["--log-file", str(root / "game.log")]
                command += ["--", "--" + semantic_mode]
            started = time.monotonic()
            try:
                result = subprocess.run(
                    command, env=suite_env, capture_output=True, text=True, timeout=180,
                )
            except subprocess.TimeoutExpired:
                print(f"{suite}: timed out after 180 seconds", flush=True)
                failed = True
                continue
            output = result.stdout + result.stderr
            print(output, end="")
            failed |= result.returncode != 0 or "SCRIPT ERROR:" in output or "ERROR:" in output
            print(f"{suite}: exit {result.returncode} in {time.monotonic() - started:.3f}s", flush=True)
        return int(failed)


def main():
    if sys.argv[1:] == ["--sqlite-worker"]:
        sqlite_worker()
        return 0
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("suites", nargs="*", metavar="SUITE", help=", ".join(SUITES))
    parser.add_argument("--semantic-mode", help="Focused semantic integration mode, for example dm-stall.")
    args = parser.parse_args()
    suites = args.suites or list(SUITES)
    if set(suites) - set(SUITES):
        parser.error("choose " + ", ".join(SUITES))
    try:
        return run(suites, args.semantic_mode)
    except (OSError, ValueError, subprocess.TimeoutExpired) as error:
        print(f"Smoke runner failed: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
