"""Headless tests for the actual Luanti About tab; supports remote Lua via stdin."""
import os
import shlex
import shutil
import subprocess
import unittest
from pathlib import Path

MENU = Path(__file__).parent / 'menu_overlay' / 'mainmenu' / 'tab_about.lua'


def run_lua(check):
    command = os.environ.get('LUA_TEST_COMMAND')
    executable = shutil.which('luajit') or shutil.which('lua')
    if not command and not executable:
        raise unittest.SkipTest('Set LUA_TEST_COMMAND or install Lua')
    # Stream all Lua code to stdin: the interpreter may run on a different host.
    source = MENU.read_text(encoding='utf-8') if MENU.exists() else 'return nil'
    script = r'''
local files = {}
local opened = {}
local fsopen = io.open
io.open = function(path, mode)
  opened[#opened+1] = path
  if not files[path] then return nil, 'not found' end
  return { read=function() return files[path] end, close=function() end }
end
core = {
 formspec_escape=function(s) return s end,
 hypertext_escape=function(s) return s end,
 get_mainmenu_path=function() return '/engine/builtin/mainmenu' end,
 open_dir=function(path) _G.last_dir=path end,
}
fgettext = function(s) return s end
fgettext_ne = fgettext
DIR_DELIM = '/'
pkgmgr = {find_by_gameid=function(id)
 assert(id == 'oak_and_iron'); return {path='/engine/games/oak_and_iron'}
end}
mm_game_theme = {set_engine=function() end}
local about = (function()
''' + source + '\nend)()\n' + check
    args = shlex.split(command) if command else [executable, '-']
    result = subprocess.run(args, input=script, text=True, capture_output=True, timeout=30)
    if result.returncode:
        raise AssertionError(result.stderr or result.stdout)


class AboutTests(unittest.TestCase):
    def test_oak_about_screen(self):
        run_lua(r'''
assert(about, 'Oak & Iron About tab is missing')
local view = about.cbf_formspec(nil, nil, {})
assert(view:find('Oak & Iron', 1, true))
assert(not view:find('Oak &amp; Iron', 1, true), 'Luanti hypertext is not HTML')
assert(view:find('early development', 1, true))
assert(view:find('King Koolaid', 1, true), 'credit the creator by pseudonym')
assert(view:find('built on the Luanti engine and derived from VoxeLibre', 1, true))
assert(not view:find('independent, open%-source'), 'avoid punctuation escaping in hypertext')
assert(view:find('Luanti engine', 1, true))
assert(view:find('VoxeLibre', 1, true))
assert(view:find('github.com/kingkoolaid96/oak%-and%-iron'))
assert(not view:find('Core Developers', 1, true), 'engine team must not be presented as Oak & Iron credits')
assert(view:find('about_more_credits', 1, true), 'full credits should be accessible through one secondary button')
assert(not view:find('vox_credits', 1, true), 'individual credit buttons must not crowd the main page')
assert(view:find('hypertext[0.5,0.15;14.4,4.25;', 1, true), 'attribution needs enough visible space')
''')

    def test_document_buttons_read_complete_correctly_labeled_files_and_back(self):
        run_lua(r'''
local docs = {
 {button='vox_credits', title='VoxeLibre and inherited game credits', path='/engine/games/oak_and_iron/CREDITS.md'},
 {button='game_legal', title='Game legal information and asset attribution', path='/engine/games/oak_and_iron/LEGAL.md'},
 {button='game_license', title='Game license', path='/engine/games/oak_and_iron/LICENSE.txt'},
 {button='luanti_credits', title='Luanti engine credits', path='/engine/builtin/mainmenu/credits.json'},
 {button='luanti_license', title='Luanti engine license', path='/engine/builtin/mainmenu/../../LICENSE.txt'},
}
local data = {}
assert(about.cbf_button_handler(nil, {about_more_credits=true}, nil, data))
local initial = about.cbf_formspec(nil, nil, data)
for _, doc in ipairs(docs) do
 assert(initial:find(doc.button, 1, true), 'missing button ' .. doc.button)
 files[doc.path] = 'BEGIN ' .. doc.title .. '\nEND marker'
 assert(about.cbf_button_handler(nil, {[doc.button]=true}, nil, data))
 local view = about.cbf_formspec(nil, nil, data)
 assert(view:find(doc.title, 1, true), doc.title)
 assert(view:find('BEGIN ' .. doc.title .. '\nEND marker', 1, true), doc.path)
 assert(about.cbf_button_handler(nil, {about_back=true}, nil, data))
end
assert(about.cbf_button_handler(nil, {about_back=true}, nil, data))
assert(about.cbf_formspec(nil, nil, data):find('early development', 1, true))
''')

    def test_luanti_credits_are_readable_and_attributed(self):
        run_lua(r'''
local data = {}
files['/engine/builtin/mainmenu/credits.json'] = 'json'
core.parse_json = function() return {core_developers={'Engine Person'}, core_team={'Team Person'}, contributors={}, previous_core_developers={}, previous_contributors={}} end
about.cbf_button_handler(nil, {about_more_credits=true}, nil, data)
about.cbf_button_handler(nil, {luanti_credits=true}, nil, data)
local view = about.cbf_formspec(nil, nil, data)
assert(view:find('Core Developers', 1, true) and view:find('Engine Person', 1, true))
assert(view:find('Core Team', 1, true) and view:find('Team Person', 1, true))
''')

    def test_missing_documents_and_game_are_safe(self):
        run_lua(r'''
local data = {}
about.cbf_button_handler(nil, {luanti_credits=true}, nil, data)
assert(about.cbf_formspec(nil, nil, data):find('unavailable', 1, true))
pkgmgr.find_by_gameid = function() return nil end
files['/engine/builtin/mainmenu/LEGAL.md'] = 'WRONG PROJECT LEGAL'
about.cbf_button_handler(nil, {game_legal=true}, nil, data)
assert(about.cbf_formspec(nil, nil, data):find('unavailable', 1, true))
''')

    def test_windows_paths_and_component_directories(self):
        run_lua(r'''
DIR_DELIM = '\\'
core.get_mainmenu_path = function() return 'C:\\Oak Iron\\engine\\builtin\\mainmenu' end
pkgmgr.find_by_gameid = function() return {path='C:\\Oak Iron\\engine\\games\\oak_and_iron'} end
local data = {}
files['C:\\Oak Iron\\engine\\games\\oak_and_iron\\CREDITS.md'] = 'Windows credits'
about.cbf_button_handler(nil, {vox_credits=true}, nil, data)
assert(about.cbf_formspec(nil, nil, data):find('Windows credits', 1, true))
files['C:\\Oak Iron\\engine\\builtin\\mainmenu\\..\\..\\LICENSE.txt'] = 'Windows engine license'
about.cbf_button_handler(nil, {luanti_license=true}, nil, data)
assert(about.cbf_formspec(nil, nil, data):find('Windows engine license', 1, true))
about.cbf_button_handler(nil, {engine_files=true}, nil, data)
assert(last_dir == 'C:\\Oak Iron\\engine\\builtin\\mainmenu\\..\\..')
about.cbf_button_handler(nil, {game_files=true}, nil, data)
assert(last_dir == 'C:\\Oak Iron\\engine\\games\\oak_and_iron')
''')


if __name__ == '__main__':
    unittest.main()
