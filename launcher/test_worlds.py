import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import main


class WorldCatalogTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.engine = self.root / "engine"
        self.worlds = self.engine / "worlds"
        self.worlds.mkdir(parents=True)
        game = self.engine / "games" / main.GAME_ID
        game.mkdir(parents=True)
        (game / "game.conf").touch()
        self.patches = patch.multiple(main, ENGINE=self.engine, WORLD_ROOT=self.worlds)
        self.patches.start()
        self.addCleanup(self.patches.stop)

    def add_world(self, name, gameid=main.GAME_ID):
        world = self.worlds / name
        world.mkdir()
        (world / "world.mt").write_text(f"gameid = {gameid}\n", encoding="utf-8")
        return world

    def test_world_list_refreshes_and_excludes_foreign_or_unrecognized_directories(self):
        self.add_world("Zebra")
        self.add_world("Foreign", "voxelibre")
        (self.worlds / "Incomplete").mkdir()
        first = main.list_worlds()
        self.add_world("Alpha")
        second = main.list_worlds()
        self.assertEqual(first, ["Zebra"])
        self.assertEqual(second, ["Alpha", "Zebra"])

    def test_world_creation_config_applies_seed_and_mapgen_after_existing_settings(self):
        base = "mg_name = flat\nfixed_map_seed = previous\nsound_volume = 0.5\n"
        result = main.world_creation_config(base, "987654321", "valleys")
        self.assertTrue(result.startswith(base))
        self.assertTrue(result.rstrip().endswith(
            "mg_name = valleys\nfixed_map_seed = 987654321\nbind_address = 127.0.0.1\nserver_announce = false"
        ))
        self.assertEqual(base, "mg_name = flat\nfixed_map_seed = previous\nsound_volume = 0.5\n")

    def test_empty_seed_overrides_fixed_seed_to_random(self):
        result = main.world_creation_config("fixed_map_seed = old\n", "", "v7")
        self.assertTrue(result.rstrip().endswith(
            "mg_name = v7\nfixed_map_seed =\nbind_address = 127.0.0.1\nserver_announce = false"
        ))

    def test_world_creation_config_rejects_unsupported_mapgen(self):
        with self.assertRaises(ValueError):
            main.world_creation_config("", "1", "not-a-mapgen")

    def test_world_creation_config_rejects_seed_config_injection(self):
        with self.assertRaises(ValueError):
            main.world_creation_config("", "1\nmg_name = flat", "v7")

    def test_world_creation_command_uses_server_mode_without_auto_play(self):
        self.add_world("Existing")
        with patch.object(main, "executable", return_value=self.engine / "bin/luanti"):
            command = main.world_creation_command("New World", self.root / "create.conf", 43210)
        self.assertIn("--server", command)
        self.assertNotIn("--go", command)
        self.assertEqual(command[command.index("--gameid") + 1], main.GAME_ID)
        self.assertEqual(command[command.index("--world") + 1], str(self.worlds / "New World"))
        self.assertEqual(command[command.index("--config") + 1], str(self.root / "create.conf"))
        self.assertEqual(command[command.index("--port") + 1], "43210")
        with patch.object(main, "executable", return_value=self.engine / "bin/luanti"):
            with self.assertRaises(ValueError):
                main.world_creation_command("Existing", self.root / "create.conf", 43210)


if __name__ == "__main__":
    unittest.main()
