import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
import main


class LauncherTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.engine = Path(self.tmp.name) / "engine"
        self.worlds = self.engine / "worlds"
        self.worlds.mkdir(parents=True)
        self.config = self.engine / "minetest.conf"
        self.exe = self.engine / "bin" / "luanti"
        (self.engine / "games" / main.GAME_ID).mkdir(parents=True)
        (self.engine / "games" / main.GAME_ID / "game.conf").touch()
        self.patches = patch.multiple(main, ENGINE=self.engine, WORLD_ROOT=self.worlds, CONFIG=self.config)
        self.patches.start()
        self.addCleanup(self.patches.stop)

    def test_world_validation(self):
        self.assertEqual(main.world_path("My World"), self.worlds / "My World")
        for value in ("../escape", "/tmp", "CON", "", "a/b", "-option"):
            with self.subTest(value=value), self.assertRaises(ValueError):
                main.world_path(value)

    def test_existing_world_game_id(self):
        world = self.worlds / "Old"
        world.mkdir()
        (world / "world.mt").write_text("gameid = voxelibre\n",encoding="utf-8")
        with self.assertRaises(ValueError):
            main.world_path("Old")
        (world / "world.mt").write_text("gameid = oak_and_iron\n",encoding="utf-8")
        self.assertEqual(main.world_path("Old"),world)

    def test_endpoint(self):
        self.assertEqual(main.endpoint("example.org","30000","Player_1"),("example.org","30000","Player_1"))
        self.assertEqual(main.endpoint("::1","1","Player"),("::1","1","Player"))
        for host,port,name in (("https://example.org","30000","Player"),("host","0","Player"),
                               ("host","65536","Player"),("host","30000","bad name"),("--go","30000","Player")):
            with self.subTest(host=host,port=port,name=name), self.assertRaises(ValueError):
                main.endpoint(host,port,name)

    def test_config_initialization_creates_empty_config(self):
        self.assertFalse(self.config.exists())
        main.ensure_config()
        self.assertEqual(self.config.read_text(encoding="utf-8"), "")

    def test_config_initialization_preserves_existing_config(self):
        self.config.write_text("server_announce = false\n", encoding="utf-8")
        main.ensure_config()
        self.assertEqual(self.config.read_text(encoding="utf-8"), "server_announce = false\n")

    def test_native_menu_command_uses_bundled_game_without_skipping_menu(self):
        with patch.object(main, "executable", return_value=self.exe):
            args = main.native_menu_command()
        self.assertEqual(args, [str(self.exe), "--config", str(self.config), "--gameid", main.GAME_ID])
        self.assertNotIn("--go", args)

    def test_native_menu_rejects_missing_game(self):
        (self.engine / "games" / main.GAME_ID / "game.conf").unlink()
        with patch.object(main, "executable", return_value=self.exe):
            with self.assertRaises(FileNotFoundError):
                main.native_menu_command()

    def test_start_opens_native_menu_with_existing_config_intact(self):
        self.config.write_text("name = Player\nmenu_last_game = oak_and_iron\n", encoding="utf-8")
        with patch.object(main, "executable", return_value=self.exe), \
             patch.object(main.subprocess, "run") as run:
            run.return_value.returncode = 0
            result = main.start_native_menu()
        self.assertEqual(result, 0)
        self.assertEqual(self.config.read_text(encoding="utf-8"), "name = Player\nmenu_last_game = oak_and_iron\n")
        run.assert_called_once_with([str(self.exe), "--config", str(self.config), "--gameid", main.GAME_ID], cwd=self.engine)

    def test_native_launcher_imports_and_starts_without_tkinter(self):
        # Simulate a Python installation without Tk, even when this runner has it.
        script = """
import builtins
import sys
from pathlib import Path
from unittest.mock import patch
real_import = builtins.__import__
def without_tk(name, *args, **kwargs):
    if name == "tkinter" or name.startswith("tkinter."):
        raise ModuleNotFoundError("simulated missing tkinter")
    return real_import(name, *args, **kwargs)
builtins.__import__ = without_tk
import main
assert main.tk is None
with patch.object(main, "native_menu_command", return_value=["luanti"]), \\
     patch.object(main, "ensure_config"), patch.object(main.subprocess, "run") as run:
    run.return_value.returncode = 0
    assert main.start_native_menu() == 0
    run.assert_called_once_with(["luanti"], cwd=main.ENGINE)
with patch.object(main, "ROOT", Path(sys.argv[1])):
    main.report_startup_error(ValueError("test failure"))
    assert (main.ROOT / "launcher-error.txt").read_text().strip() == "test failure"
"""
        result = subprocess.run(
            [sys.executable, "-c", script, self.tmp.name],
            cwd=Path(main.__file__).parent, capture_output=True, text=True, timeout=30,
        )
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_commands(self):
        with patch.object(main,"executable",return_value=self.exe):
            solo = main.command("solo",world="My World")
            self.assertIn("--go",solo)
            self.assertEqual(solo[solo.index("--world")+1],str(self.worlds/"My World"))
            self.assertIn(main.GAME_ID,solo)
            join = main.command("join",host="localhost",player="Player",password_file=Path("private"))
            self.assertIn("--password-file",join)
            self.assertNotIn("--password",join)
            self.assertEqual(join[join.index("--address")+1],"localhost")


if __name__ == "__main__":
    unittest.main()
