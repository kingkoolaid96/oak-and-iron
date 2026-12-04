"""Integration checks for fresh-world storage on the pinned Luanti engine.

Set OAK_IRON_LUANTI_HOME and OAK_IRON_LUANTI_BIN to a disposable
run-in-place Luanti installation whose games/oak_and_iron targets this tree.
"""
import os
import signal
import socket
import sqlite3
import subprocess
import tempfile
import time
from pathlib import Path

import unittest


BACKENDS = ("backend", "player_backend", "auth_backend", "mod_storage_backend")


def _settings(path):
    result = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if "=" not in line or line.lstrip().startswith("#"):
            continue
        key, value = line.split("=", 1)
        result[key.strip()] = value.strip()
    return result


def test_fresh_world_configures_sqlite_for_all_storage_backends():
    engine_home = os.environ.get("OAK_IRON_LUANTI_HOME")
    luanti_bin = os.environ.get("OAK_IRON_LUANTI_BIN")
    if not engine_home or not luanti_bin:
        raise unittest.SkipTest("set OAK_IRON_LUANTI_HOME and OAK_IRON_LUANTI_BIN for Luanti integration tests")

    engine_home = Path(engine_home).resolve()
    luanti_bin = Path(luanti_bin).resolve()
    assert luanti_bin.is_file(), luanti_bin
    game = engine_home / "games" / "oak_and_iron"
    project_root = Path(__file__).resolve().parents[1]
    assert (game / "game.conf").is_file(), "Oak & Iron must be installed in the test engine"
    assert game.resolve() == project_root, (
        f"test engine uses {game.resolve()}, not the repository under test {project_root}"
    )
    version = subprocess.run(
        [str(luanti_bin), "--version"], check=True, capture_output=True, text=True
    ).stdout.splitlines()[0]
    assert version.startswith("Luanti 5.18.0 "), f"expected Luanti 5.18.0, got {version}"

    temp_root = Path(os.environ.get("OAK_IRON_TEST_TMPDIR", str(Path.home())))
    temp_root.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="oak-iron-sqlite-", dir=temp_root) as temp_name:
        test_root = Path(temp_name)
        world = test_root / "world"
        config = test_root / "luanti.conf"
        log = test_root / "server.log"
        config.write_text(
            "bind_address = 127.0.0.1\nserver_announce = false\n",
            encoding="utf-8",
        )
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
            sock.bind(("127.0.0.1", 0))
            port = sock.getsockname()[1]

        command = [
            str(luanti_bin), "--server", "--gameid", "oak_and_iron",
            "--world", str(world), "--config", str(config), "--port", str(port),
        ]
        with log.open("w", encoding="utf-8") as output:
            process = subprocess.Popen(
                command, cwd=engine_home, stdout=output, stderr=subprocess.STDOUT,
                start_new_session=True,
            )
            ready = False
            deadline = time.monotonic() + 90
            while time.monotonic() < deadline and process.poll() is None:
                if log.exists() and "listening on" in log.read_text(encoding="utf-8", errors="replace").lower():
                    ready = True
                    break
                time.sleep(0.25)
            if process.poll() is None:
                process.send_signal(signal.SIGINT)
            try:
                exit_code = process.wait(timeout=20)
            except subprocess.TimeoutExpired:
                process.terminate()
                try:
                    exit_code = process.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    process.kill()
                    exit_code = process.wait()

        log_text = log.read_text(encoding="utf-8", errors="replace")
        assert ready, "Luanti did not reach server-ready state:\n" + log_text[-6000:]
        assert exit_code == 0, "Luanti did not shut down cleanly:\n" + log_text[-6000:]
        assert world.is_dir(), "Luanti did not create the new world"
        settings = _settings(world / "world.mt")
        assert {name: settings.get(name) for name in BACKENDS} == {
            name: "sqlite3" for name in BACKENDS
        }
        for database in ("map.sqlite", "mod_storage.sqlite"):
            path = world / database
            assert path.is_file(), "missing SQLite database: " + database
            with sqlite3.connect(str(path)) as connection:
                assert connection.execute("PRAGMA integrity_check").fetchone() == ("ok",)
        assert "old mod storage files backend" not in log_text.lower()
