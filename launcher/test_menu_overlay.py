import tempfile
import unittest
import os
import shlex
import shutil
import subprocess
from pathlib import Path
import package


class MenuOverlayTests(unittest.TestCase):
    def test_lua_game_discovery_and_contentdb_filter(self):
        command = os.environ.get('LUA_TEST_COMMAND')
        executable = shutil.which('luajit') or shutil.which('lua')
        if not command and not executable:
            self.skipTest('Lua interpreter unavailable')
        root = package.HERE / 'menu_overlay' / 'mainmenu' / 'content'
        pkgmgr = (root / 'pkgmgr.lua').read_text(encoding='utf8')
        contentdb = (root / 'contentdb.lua').read_text(encoding='utf8')
        script = '''
core = { get_games = function() return {
  {id="foreign",title="Foreign",aliases={}},
  {id="oak_and_iron",title="Oak & Iron",path="oak",aliases={}}
} end, get_content_info=function(path) return {path=path,textdomain="test"} end,
get_http_api=function() end, urlencode=function(s) return s end }
''' + pkgmgr + '''
pkgmgr.update_translations = function() end
pkgmgr.reload_games()
assert(#pkgmgr.games == 1 and pkgmgr.games[1].id == "oak_and_iron")
assert(pkgmgr.find_by_gameid("foreign") == nil)
''' + contentdb + '''
local packages = {
 {type="game",author="author",name="game",release=1},
 {type="mod",author="author",name="mod",release=1},
 {type="txp",author="author",name="txp",release=1},
}
contentdb.set_packages_from_api(packages)
assert(#contentdb.packages_full == 2)
assert(contentdb.packages_full[1].type == "mod")
assert(contentdb.packages_full[2].type == "txp")
contentdb.queue_download({type="game"}, "new")
assert(#contentdb.download_queue == 0)
'''
        args = shlex.split(command) if command else [executable, '-']
        result = subprocess.run(args, input=script, text=True, capture_output=True)
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_menu_locks_game_and_hides_game_controls(self):
        root = package.HERE / 'menu_overlay' / 'mainmenu'
        local = (root / 'tab_local.lua').read_text(encoding='utf8')
        content = (root / 'tab_content.lua').read_text(encoding='utf8')
        cdb = (root / 'content' / 'dlg_contentdb.lua').read_text(encoding='utf8')
        self.assertIn('pkgmgr.find_by_gameid("oak_and_iron")', local)
        self.assertNotIn('buttonbar_create(', local)
        self.assertNotIn('fgettext("Games"), fgettext("Mods")', content)
        self.assertNotIn('make_category_button("type_game"', cdb)

    def test_about_overlay_requires_original_engine_file(self):
        self.assertIn('mainmenu/tab_about.lua', package.MENU_BASE_HASHES)

    def test_settings_sidebar_is_wide_enough_for_category_titles(self):
        settings = (package.HERE / 'menu_overlay' / 'common' / 'settings' / 'dlg_settings.lua').read_text(encoding='utf8')
        self.assertIn('local left_pane_width = 6.0', settings)
        self.assertIn('and 19.5 or 18.5', settings)

    def test_native_menu_keeps_oak_theme_across_tabs(self):
        theme = (package.HERE / 'menu_overlay' / 'mainmenu' / 'game_theme.lua').read_text(encoding='utf8')
        self.assertIn('pkgmgr.find_by_gameid("oak_and_iron")', theme)
        self.assertIn('mm_game_theme.set_game(game)', theme)
        self.assertIn('core.set_topleft_text("")', theme)
        self.assertIn('mm_game_theme.set_game_single("header", gamedetails)', theme)

    def test_title_wordmark_leaves_vertical_room_in_native_header(self):
        import struct
        menu = package.GAME / 'menu'
        for name in ('header.png', 'header.1.png', 'header.2.png', 'header.3.png'):
            data = (menu / name).read_bytes()
            width, height = struct.unpack('>II', data[16:24])
            self.assertGreaterEqual(width, 900, name)
            self.assertGreaterEqual(height, 180, name)
            self.assertGreaterEqual(width / height, 4.5, name)

    def test_native_menu_can_add_spacing_below_the_wordmark(self):
        mainmenu = (package.HERE / 'menu_overlay' / 'mainmenu' / 'init.lua').read_text(encoding='utf8')
        tabview_path = package.HERE / 'menu_overlay' / 'fstk' / 'tabview.lua'
        self.assertIn('tv_main.anchor_offset_y = -0.75', mainmenu)
        self.assertTrue(tabview_path.is_file())
        tabview = tabview_path.read_text(encoding='utf8')
        self.assertIn('self.anchor_offset_y or 0', tabview)
        self.assertIn('fstk/tabview.lua', package.MENU_BASE_HASHES)

    def test_packager_checks_engine_binary_and_builtin_integrity(self):
        from unittest.mock import patch
        with tempfile.TemporaryDirectory() as tmp:
            engine = Path(tmp)
            builtin = engine / 'builtin' / 'mainmenu'
            builtin.mkdir(parents=True)
            (builtin / 'init.lua').write_text('wrong engine menu', encoding='utf8')
            executable = engine / 'bin' / 'luanti'
            executable.parent.mkdir()
            executable.touch()
            result = subprocess.CompletedProcess([], 0, 'Luanti 5.18.0 (Linux)\n', '')
            with patch.object(package.subprocess, 'run', return_value=result):
                with self.assertRaisesRegex(ValueError, 'builtin'):
                    package.verify_engine_compatibility(engine, executable)

    def test_packager_rejects_wrong_engine_version_before_writing(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            with self.assertRaisesRegex(ValueError, '5.18.0'):
                package.build(root / 'engine', root / 'source', root / 'output', '5.17.0')
            self.assertFalse((root / 'output').exists())

    def test_staged_menu_manifest_checks_all_overlay_files_and_detects_tampering(self):
        with tempfile.TemporaryDirectory() as tmp:
            builtin = Path(tmp) / "builtin"
            package.copy_menu_overlay(builtin)
            self.assertFalse((builtin / "README.md").exists())
            records = package.verify_staged_menu(builtin)
            self.assertEqual(set(records), set(package.MENU_BASE_HASHES))
            relative = "mainmenu/tab_about.lua"
            self.assertEqual(records[relative]["upstream_sha256"],
                             package.MENU_BASE_HASHES[relative])
            self.assertEqual(records[relative]["oak_and_iron_sha256"],
                             package.digest(builtin / relative))
            (builtin / relative).write_text("unexpected modification", encoding="utf8")
            with self.assertRaisesRegex(ValueError, "differs from source"):
                package.verify_staged_menu(builtin)

    def test_overlay_is_copied_into_builtin_without_mutating_input(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            builtin = root / 'builtin'
            (builtin / 'mainmenu').mkdir(parents=True)
            original = builtin / 'mainmenu' / 'tab_local.lua'
            original.write_text('upstream', encoding='utf8')
            package.copy_menu_overlay(builtin)
            self.assertIn('oak_and_iron', original.read_text(encoding='utf8'))
            self.assertTrue((builtin / 'mainmenu' / 'content' / 'dlg_contentdb.lua').is_file())
            self.assertTrue((builtin / 'mainmenu' / 'content' / 'pkgmgr.lua').is_file())
            self.assertIn('Saved Servers', (builtin / 'mainmenu' / 'tab_online.lua').read_text(encoding='utf8'))
            self.assertIn('Oak & Iron', (builtin / 'mainmenu' / 'tab_about.lua').read_text(encoding='utf8'))

if __name__ == '__main__':
    unittest.main()
