"""Run the native menu contract tests with LuaJIT (local or via bazzite)."""
import os
from pathlib import Path
import shlex
import shutil
import subprocess
import unittest

ROOT = Path(__file__).resolve().parents[1]

class OnlineMenuTests(unittest.TestCase):
    def test_online_menu(self):
        source = ROOT / "menu_overlay" / "mainmenu" / "tab_online.lua"
        module = source.read_text() if source.exists() else ""
        harness = (ROOT / "tests" / "online_harness.lua").read_text()
        script = "MODULE_SOURCE = [====[" + module + "]====]\n" + harness
        lua = shutil.which("luajit") or shutil.which("lua")
        override = os.environ.get("LUA_TEST_COMMAND")
        if not lua and not override:
            self.skipTest("Lua interpreter unavailable")
        command = shlex.split(override) if override else [lua, "-"]
        result = subprocess.run(command, input=script, text=True, capture_output=True, timeout=30)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

if __name__ == "__main__":
    unittest.main()
