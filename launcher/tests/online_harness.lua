fgettext = function(s) return s end
DIR_DELIM = "/"
local disk, snapshots, settings, starts = {}, {}, {name="Alex", remote_port="30000"}, 0
local written_snapshots = {}
-- Model JSON serialization as a value copy, not a shared live Lua table.
local function clone(value)
  if type(value) ~= "table" then return value end
  local result = {}
  for key, item in pairs(value) do result[key] = clone(item) end
  return result
end
local original_open = io.open
io.open = function(path, mode)
  if path == "/user/oak-iron-servers.json" then
    if not disk[path] then return nil end
    return {read = function() return disk[path] end, close = function() end}
  end
  return original_open(path, mode)
end
core = {
  settings = {
    get = function(_, key) return settings[key] end,
    set = function(_, key, value) settings[key] = value end,
    get_bool = function() return false end,
  },
  get_user_path = function() return "/user" end,
  formspec_escape = function(s) return tostring(s or ""):gsub("([\\%[%];,])", "\\%1") end,
  write_json = function(t) snapshots[#snapshots+1] = clone(t); written_snapshots[#written_snapshots+1] = clone(t); return "json" .. #snapshots end,
  parse_json = function(s) if s == "bad" then error("corrupt") end; return clone(snapshots[tonumber((s or ""):match("^json(%d+)$"))]) end,
  safe_file_write = function(path, value) disk[path] = value; return true end,
  explode_textlist_event = function(s) local t,i = s:match("^(%u+):(%d+)$"); return {type=t,index=tonumber(i)} end,
  start = function() starts = starts + 1 end,
}
mm_game_theme = {set_engine=function() end}
gamedata = {}
local function load_tab() return assert(loadstring(MODULE_SOURCE))() end
local tab = load_tab()
assert(type(tab) == "table", "online menu module must return a native tab")
assert(tab.name == "online" and type(tab.cbf_formspec) == "function" and type(tab.cbf_button_handler) == "function", "native tab contract")
local d = {}
local function form() return tab.cbf_formspec(nil, "online", d) end
local function act(fields) return tab.cbf_button_handler(nil, fields, "online", d) end
local f = form()
assert(f:find("Direct Connect", 1, true) and f:find("Saved Servers", 1, true), "direct connect and saved list visible")
assert(not f:find("Public Servers", 1, true), "no public browser")
act({online_add=true})
act({online_save=true, server_name="Home", server_address="example.org", server_port="30000"})
assert(form():find("Home", 1, true), "saved entry shown")
local path = "/user/oak-iron-servers.json"
assert(disk[path] and snapshots[1][1].name == "Home", "saved to durable user path")
assert(not snapshots[1][1].password, "password never stored")
tab = load_tab(); d = {}; assert(form():find("Home",1,true), "list survives module reload")
-- A textlist click submits the live fields before it redraws the whole form.
act({online_servers="CHG:1", te_address="draft.local", te_port="12345", te_name="Alex", te_pwd="select-secret"})
assert(form():find("Password retained", 1, true), "selection retains password across redraw")
assert(not form():find("select-secret", 1, true), "password is never embedded in formspec")
act({online_join=true, te_pwd=""})
assert(gamedata.password == "select-secret", "join uses retained password after redraw")
starts = starts - 1
-- Non-selection actions must not throw away the direct-connect draft.
act({online_add=true, te_address="unsaved.local", te_port="43210", te_name="Eve", te_pwd="add-secret"})
act({online_cancel=true})
assert(form():find("te_address;;unsaved.local]",1,true) and form():find("te_port;;43210]",1,true), "add/cancel preserves direct endpoint")
assert(form():find("te_name;;Eve]",1,true) and form():find("Password retained",1,true), "add/cancel preserves credentials")
act({online_connect=true})
assert(gamedata.address == "unsaved.local" and gamedata.port == 43210 and gamedata.password == "add-secret", "direct connect can use retained fields")
starts = starts - 1
act({online_edit=true, te_address="edit-draft.local", te_port="45678", te_pwd="replacement"})
act({online_cancel=true})
assert(form():find("te_address;;edit-draft.local]",1,true) and form():find("te_port;;45678]",1,true), "edit/cancel preserves direct endpoint")
act({online_connect=true, te_pwd=""})
assert(gamedata.password == "replacement", "new password replaces retained password")
starts = starts - 1
act({online_add=true, te_address="", te_port=""})
act({online_cancel=true})
assert(form():find("te_address;;]",1,true) and form():find("te_port;;]",1,true), "intentionally empty direct fields remain empty")
act({online_servers="CHG:1"})
act({online_edit=true})
act({server_name="Draft", server_address="new.local", server_port="31337"})
assert(form():find("server_name;;Draft]",1,true) and form():find("server_address;;new.local]",1,true), "edit draft survives non-save events")
act({online_save=true, server_name="Friends", server_address="host.local", server_port="30001"})
assert(form():find("Friends",1,true) and not form():find("Home",1,true), "edit persisted")
tab = load_tab(); d = {}
assert(form():find("Friends",1,true) and not form():find("Home",1,true), "edited entry survives module reload")
act({online_servers="CHG:1"})
act({online_join=true, te_name="Alex", te_pwd="secret"})
assert(starts == 1 and gamedata.address == "host.local" and gamedata.port == 30001 and gamedata.playername == "Alex" and gamedata.password == "secret" and gamedata.mode == "join" and gamedata.selected_world == 0, "join selected server")
act({online_remove=true})
assert(not form():find("Friends",1,true), "remove persisted")
tab = load_tab(); d = {}
assert(not form():find("Friends",1,true), "removed entry stays removed after module reload")
act({online_connect=true, te_address="example.net", te_port="30000", te_name="Bob", te_pwd="pw"})
assert(starts == 2 and gamedata.address == "example.net" and gamedata.playername == "Bob" and gamedata.password == "pw", "direct connect supplies credentials")
core.settings.get_bool = function() return true end
act({online_connect=true, te_address="example.net", te_port="30000", te_name="Bob", te_pwd="pw"})
assert(gamedata.allow_login_or_register == "any", "single connect button permits existing and new accounts")
starts = starts - 1
act({online_connect=true, te_address="example.net;$(touch /tmp/bad)", te_port="30000", te_name="Bob", te_pwd="pw"})
act({online_connect=true, te_address="example.net", te_port="65536", te_name="Bob", te_pwd="pw"})
assert(starts == 2, "reject malicious host and invalid port")
act({online_add=true})
act({online_save=true, server_name="bad]button[0,0", server_address="example.org", server_port="0"})
assert(starts == 2 and not form():find("bad]button[0,0", 1, true), "invalid entry rejected and formspec escaped")
disk[path] = "bad"; tab = load_tab(); d = {}; assert(type(form()) == "string", "corrupt saved list tolerated")
settings.address = {}; settings.remote_port = {}; settings.name = {}; tab = load_tab(); d = {}; assert(type(form()) == "string", "corrupt settings tolerated")
-- Malformed but parseable lists are filtered, including unexpected password fields.
snapshots[#snapshots+1] = {false, {name="OK]button[1,1", address="::1", port=1234, password="discard"}, {name="bad", address="evil;command", port=1}}
disk[path] = "json" .. #snapshots; tab = load_tab(); d = {}
assert(form():find("OK\\]button\\[1\\,1", 1, true), "server names are formspec escaped")
assert(not form():find("evil", 1, true), "malformed list record skipped")
act({online_servers="CHG:1"}); act({online_edit=true}); act({online_save=true, server_name="OK", server_address="::1", server_port="1234"})
assert(not snapshots[#snapshots][1].password, "untrusted extra fields not persisted")
-- Clearing is explicit because an empty pwdfield after redraw is indistinguishable
-- from an intentional empty edit. Ensure a later join really uses no password.
act({online_clear_password=true, te_pwd=""})
assert(not form():find("Password retained",1,true), "clear removes retained password indicator")
act({online_join=true, te_name="Alex", te_pwd=""})
assert(gamedata.password == "", "clear prevents password reuse")
for _, snapshot in ipairs(written_snapshots) do
  for _, server in ipairs(snapshot) do
    for key, value in pairs(server) do
      assert(key == "name" or key == "address" or key == "port", "only server fields serialized")
      assert(value ~= "select-secret" and value ~= "add-secret" and value ~= "replacement" and value ~= "secret" and value ~= "pw", "no password serialized")
    end
  end
end
for key, value in pairs(settings) do
  assert(key ~= "password" and value ~= "select-secret" and value ~= "add-secret" and value ~= "replacement" and value ~= "secret" and value ~= "pw", "no password written to settings")
end
local old_disk = disk[path]
core.safe_file_write = function() return false end
act({online_remove=true})
assert(disk[path] == old_disk and form():find("OK", 1, true) and form():find("Could not save", 1, true), "write failure keeps list and reports error")
-- A freshly loaded module cannot retrieve an old password from disk or settings.
act({online_servers="DCL:1", te_name="Alex", te_pwd="doubleclick-secret"})
assert(gamedata.password == "doubleclick-secret", "double-click joins with submitted password")
tab = load_tab(); d = {}
act({online_servers="DCL:1", te_name="Alex", te_pwd=""})
assert(gamedata.password == "", "password does not survive module reload")
print("online menu behaviors passed")
