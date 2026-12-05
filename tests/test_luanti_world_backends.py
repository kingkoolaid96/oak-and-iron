"""Integration checks for SQLite storage on the pinned Luanti engine.

Set OAK_IRON_LUANTI_HOME and OAK_IRON_LUANTI_BIN to a disposable
run-in-place Luanti installation whose games/oak_and_iron targets this tree.
No existing world is opened or modified.
"""
import os
import signal
import socket
import sqlite3
import subprocess
import tempfile
import time
import unittest
from pathlib import Path


BACKENDS = ("backend", "player_backend", "auth_backend", "mod_storage_backend")
PROBE = r"""
local storage = core.get_mod_storage()
local token = "oak-storage-regression-v1"
local pos = vector.new(0, 100, 0)
local auth_name = "oak_storage_probe"
local verify = core.settings:get_bool("oak_storage_probe_verify", false)

core.after(0, function()
	core.emerge_area(pos, pos, function(_, action, remaining)
		if remaining ~= 0 then return end
		assert(action ~= core.EMERGE_CANCELLED and action ~= core.EMERGE_ERRORED,
			"storage probe could not emerge its test node")
		-- The emerge callback may be running off the main server thread.
		core.after(0, function()
			local auth = core.get_auth_handler()
			if verify then
				assert(storage:get_string("token") == token, "mod storage did not persist")
				assert(core.get_node(pos).name == "mcl_core:goldblock", "map node did not persist")
				assert(core.get_meta(pos):get_string("oak_storage_probe") == token, "node metadata did not persist")
				local record = auth.get_auth(auth_name)
				assert(record and record.password == token, "authentication record did not persist")
			else
				assert(storage:get_string("token") == "", "probe requires a fresh world")
				assert(not auth.get_auth(auth_name), "probe account already exists")
				core.set_node(pos, {name = "mcl_core:goldblock"})
				core.get_meta(pos):set_string("oak_storage_probe", token)
				storage:set_string("token", token)
				-- A synthetic credential is never used for login. This verifies
				-- the auth handler writes and reloads a record in a disposable world.
				auth.create_auth(auth_name, token)
				local record = auth.get_auth(auth_name)
				assert(record and record.password == token, "authentication record was not written")
			end
			core.log("action", "[oak_storage_probe] " .. (verify and "verified" or "written"))
		end)
	end)
end)
"""


def _settings(path):
    result = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if "=" not in line or line.lstrip().startswith("#"):
            continue
        key, value = line.split("=", 1)
        result[key.strip()] = value.strip()
    return result


def _engine():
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
        [str(luanti_bin), "--version"], check=True, capture_output=True, text=True, timeout=15,
    ).stdout.splitlines()[0]
    assert version.startswith("Luanti 5.18.0 "), f"expected Luanti 5.18.0, got {version}"
    temp_root = Path(os.environ.get("OAK_IRON_TEST_TMPDIR", str(Path.home())))
    temp_root.mkdir(parents=True, exist_ok=True)
    return engine_home, luanti_bin, temp_root


def _log_text(log):
    return log.read_text(encoding="utf-8", errors="replace")


def _server_command(luanti_bin, world, config, port):
    # Dedicated binaries already run in server mode and reject --server.
    name = Path(luanti_bin).stem.lower()
    mode = [] if name in {"luantiserver", "minetestserver"} else ["--server"]
    return [
        str(luanti_bin), *mode, "--gameid", "oak_and_iron",
        "--world", str(world), "--config", str(config), "--port", str(port),
    ]


def test_server_command_supports_dedicated_and_combined_binaries():
    for name in ("luantiserver", "minetestserver", "luantiserver.exe", "minetestserver.exe",
                 "luanti", "minetest", "luanti.exe", "minetest.exe"):
        binary = Path("bin") / name
        expected = [] if binary.stem in {"luantiserver", "minetestserver"} else ["--server"]
        assert _server_command(binary, Path("world"), Path("config"), 30001) == [
            str(binary), *expected, "--gameid", "oak_and_iron",
            "--world", "world", "--config", "config", "--port", "30001",
        ]


def _run_server(engine_home, luanti_bin, world, config, log, marker="listening on"):
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]
    command = _server_command(luanti_bin, world, config, port)
    with log.open("w", encoding="utf-8") as output:
        process = subprocess.Popen(
            command, cwd=engine_home, stdout=output, stderr=subprocess.STDOUT,
            start_new_session=True,
        )
        observed = False
        try:
            deadline = time.monotonic() + 120
            while time.monotonic() < deadline:
                log_text = _log_text(log).lower()
                if "listening on" in log_text and marker.lower() in log_text:
                    observed = True
                    break
                if process.poll() is not None:
                    break
                time.sleep(0.25)
        finally:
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

    log_text = _log_text(log)
    assert observed, f"Luanti did not reach expected marker {marker!r}:\n" + log_text[-6000:]
    assert exit_code == 0, "Luanti did not shut down cleanly:\n" + log_text[-6000:]
    assert "old mod storage files backend" not in log_text.lower()


def _assert_backends(world):
    settings = _settings(world / "world.mt")
    assert {name: settings.get(name) for name in BACKENDS} == {
        name: "sqlite3" for name in BACKENDS
    }


def _assert_integrity(world, databases):
    for database in databases:
        path = world / database
        assert path.is_file(), "missing SQLite database: " + database
        # Read-only mode prevents SQLite from silently creating a missing file.
        connection = sqlite3.connect(path.as_uri() + "?mode=ro", uri=True)
        try:
            assert connection.execute("PRAGMA integrity_check").fetchall() == [("ok",)], database
        finally:
            connection.close()


def test_fresh_world_configures_sqlite_for_all_storage_backends():
    engine_home, luanti_bin, temp_root = _engine()
    with tempfile.TemporaryDirectory(prefix="oak-iron-sqlite-", dir=temp_root) as temp_name:
        test_root = Path(temp_name).resolve()
        world = test_root / "world"
        config = test_root / "luanti.conf"
        base_config = "bind_address = 127.0.0.1\nserver_announce = false\n"
        config.write_text(base_config, encoding="utf-8")

        # Start without supplying world.mt so the engine chooses the defaults.
        _run_server(engine_home, luanti_bin, world, config, test_root / "fresh.log")
        _assert_backends(world)
        _assert_integrity(world, ("map.sqlite", "mod_storage.sqlite"))

        # Install the test-only mod in the disposable world, never the game tree.
        probe = world / "worldmods" / "oak_storage_probe"
        probe.mkdir(parents=True)
        (probe / "mod.conf").write_text("name = oak_storage_probe\ndepends = mcl_core\n", encoding="utf-8")
        (probe / "init.lua").write_text(PROBE, encoding="utf-8")

        # Explicitly write records through the engine APIs, then stop and reopen
        # the exact same world. The verification phase cannot silently recreate
        # missing records because the phase comes from the server configuration.
        config.write_text(base_config + "oak_storage_probe_verify = false\n", encoding="utf-8")
        _run_server(engine_home, luanti_bin, world, config, test_root / "write.log",
                    "[oak_storage_probe] written")
        _assert_backends(world)
        _assert_integrity(world, ("map.sqlite", "mod_storage.sqlite", "auth.sqlite"))

        config.write_text(base_config + "oak_storage_probe_verify = true\n", encoding="utf-8")
        _run_server(engine_home, luanti_bin, world, config, test_root / "reopen.log",
                    "[oak_storage_probe] verified")
        _assert_backends(world)
        _assert_integrity(world, ("map.sqlite", "mod_storage.sqlite", "auth.sqlite"))

        # A real connected player is still required to exercise player record
        # persistence. If the backend created its database at startup, inspect
        # its integrity too, without pretending this proves a player was saved.
        if (world / "players.sqlite").is_file():
            _assert_integrity(world, ("players.sqlite",))
