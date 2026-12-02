"""Behavioral regression tests for the locked main menu (requires Lua 5.1+)."""
import os
from pathlib import Path
import shlex
import shutil
import subprocess
import unittest

ROOT = Path(__file__).resolve().parent / 'menu_overlay' / 'mainmenu'


def lua_source(path):
    source = path.read_text(encoding='utf8')
    delimiter = '='
    while ']' + delimiter + ']' in source:
        delimiter += '='
    return 'assert(loadstring([' + delimiter + '[' + source + ']' + delimiter + ']))()'


def run_lua(script):
    command = os.environ.get('LUA_TEST_COMMAND')
    lua = shutil.which('luajit') or shutil.which('lua')
    if not command and not lua:
        raise unittest.SkipTest('Set LUA_TEST_COMMAND or install Lua')
    result = subprocess.run(shlex.split(command) if command else [lua, '-'],
                            input=script, capture_output=True, text=True)
    if result.returncode:
        raise AssertionError(result.stderr or result.stdout)


class LockRegressionTests(unittest.TestCase):
    def test_world_filter_rejects_aliases_and_foreign_ids(self):
        source = (ROOT / 'init.lua').read_text()
        filter_body = source.split('-- Filter function', 1)[1].split('\n\t)', 1)[0].strip()
        run_lua('''
local oak = {id="oak_and_iron", aliases={alias=true}}
pkgmgr = {normalize_game_id=function(id) return id and id:gsub("-", "_") end,
 find_by_gameid=function(id) if id == "oak_and_iron" or id == "alias" then return oak end end}
local filter = ''' + filter_body + '''
assert(filter({gameid="oak_and_iron"}, "oak_and_iron"), "exact ID rejected")
assert(not filter({gameid="alias"}, "oak_and_iron"), "alias accepted")
assert(not filter({gameid="oak-and-iron"}, "oak_and_iron"), "normalized ID accepted")
assert(not filter({gameid="foreign"}, "oak_and_iron"), "foreign accepted")
assert(not filter({gameid="oak_and_iron"}, "foreign"), "foreign filter accepted")
''')

    def test_play_rechecks_raw_world_id(self):
        run_lua('''
fgettext=function(s) return s end
local starts=0
core={settings={get=function() end, set=function() end, get_bool=function() return false end},
 get_textlist_index=function() return 1 end, get_us_time=function() return 1000000 end,
 start=function() starts=starts+1 end}
local oak={id="oak_and_iron",path="oak"}
pkgmgr={find_by_gameid=function(id) if id == "alias" or id == "oak_and_iron" then return oak end end}
string.split=function() return {} end
Settings=function() return {get=function() return nil end} end
menu_handle_key_up_down=function() return false end
gamedata={}
local world={gameid="alias"}
menudata={worldlist={get_raw_index=function() return 1 end, get_raw_element=function() return world end}}
local tab=''' + lua_source(ROOT / 'tab_local.lua') + '''
tab.cbf_button_handler({}, {play=true}, "local", {})
assert(starts==0, "alias world launched")
world.gameid="foreign"
tab.cbf_button_handler({}, {play=true}, "local", {})
assert(starts==0, "foreign world launched")
world.gameid="oak_and_iron"
tab.cbf_button_handler({}, {play=true}, "local", {})
assert(starts==1, "exact world did not launch")
''')

    def test_install_failures_and_skipping_dependencies(self):
        run_lua('''
fgettext=function(s) return s end
local oak={id="oak_and_iron"}
local available=true
pkgmgr={games={oak},find_by_gameid=function() if available then return oak,1 end end}
core={settings={get_bool=function() return false end},formspec_escape=function(s) return s end,
 is_yes=function(s) return s=="true" end}
local dlg
ui={find_by_name=function() return dlg end,update=function() end}
dialog_create=function(name,form,submit) dlg={data={},form=form,submit=submit,delete=function(self) self.deleted=true end}; return dlg end
local queue={}
local response=nil
contentdb={REASON_NEW="new",REASON_DEPENDENCY="dep",resolve_dependencies=function(p,g,cb) cb(response) end,
 queue_download=function(p,r) queue[#queue+1]=p.name end}
mt_color_orange="orange"
''' + lua_source(ROOT / 'content' / 'dlg_install.lua') + '''
local function create()
 dlg=create_install_dialog({name="main",title="Main"})
 dlg.data.has_hard_deps_ready=true
end
create()
local form=dlg.form(dlg.data)
assert(form:find("Error getting dependencies",1,true), "missing resolution error")
dlg.submit(dlg,{install_all=true})
assert(#queue==0, "queued despite failed resolution")
response={{name="dep",package={name="dep"}}}
create()
form=dlg.form(dlg.data)
dlg.submit(dlg,{will_install_deps="false"})
dlg.submit(dlg,{install_all=true})
assert(#queue==1 and queue[1]=="main", "skip dependencies failed")
create()
available=false
form=dlg.form(dlg.data)
assert(form:find("missing",1,true), "missing game not reported")
dlg.submit(dlg,{install_all=true})
assert(#queue==1, "queued without fixed game")
''')

    def test_install_uses_fixed_game_and_preserves_dependency_queue(self):
        run_lua('''
fgettext=function(s) return s end
local oak={id="oak_and_iron",title="Oak"}
local other={id="foreign",title="Foreign"}
local selected=other
pkgmgr={games={other,oak},find_by_gameid=function(id) if id=="oak_and_iron" then return oak,2 else return selected,1 end end}
core={settings={get=function() return "foreign" end,get_bool=function() return false end,set=function() end},
 formspec_escape=function(s) return s end, is_yes=function(s) return s=="true" end}
local dlg
ui={find_by_name=function() return dlg end,update=function() end}
dialog_create=function(name,form,submit) dlg={data={},form=form,submit=submit,delete=function(self) self.deleted=true end}; return dlg end
local queue={}
contentdb={REASON_NEW="new",REASON_DEPENDENCY="dep",
 resolve_dependencies=function(package,game,cb) assert(game==oak, "wrong game resolved"); cb({{name="needed",package={name="dep"}},{name="present",installed=true},{name="optional",is_optional=true,package={name="opt"}}}) end,
 queue_download=function(package,reason) queue[#queue+1]={package.name,reason} end}
mt_color_orange="orange"
''' + lua_source(ROOT / 'content' / 'dlg_install.lua') + '''
dlg=create_install_dialog({name="main",title="Main"})
dlg.data.has_hard_deps_ready=true
local form=dlg.form(dlg.data)
assert(not form:find("Base Game:",1,true) and not form:find(";selected_game;",1,true), "game selector visible")
dlg.submit(dlg,{selected_game="Foreign"})
dlg.submit(dlg,{install_all=true})
assert(#queue==2 and queue[1][1]=="main" and queue[2][1]=="dep", "incorrect dependency queue")
''')


if __name__ == '__main__':
    unittest.main()
