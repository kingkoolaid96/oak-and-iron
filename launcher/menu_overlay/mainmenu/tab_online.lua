-- Oak & Iron native multiplayer tab for Luanti 5.18.
-- SPDX-License-Identifier: GPL-3.0-or-later
-- Saved entries are user-designated; no protocol identifies the remote game.
local path = core.get_user_path() .. DIR_DELIM .. "oak-iron-servers.json"
local servers = {}
-- pwdfield has no default value. Keep a submitted password only in memory;
-- redraws show an empty field, and the explicit button clears the retained value.
local password = ""

local function text(value, maxlen)
	if type(value) ~= "string" or #value > maxlen or value:find("[%c]") then
		return nil
	end
	return value
end

local function endpoint(address, port)
	address = text(address, 253)
	if not address or address == "" or not address:match("^[%w_.:%-]+$") then
		return nil
	end
	if type(port) ~= "string" and type(port) ~= "number" then return nil end
	port = tostring(port)
	if not port:match("^%d+$") or #port > 5 then return nil end
	port = tonumber(port)
	if not port or port < 1 or port > 65535 then return nil end
	return address, port
end

local function entry(name, address, port)
	name = text(name, 80)
	address, port = endpoint(address, port)
	if not name or not name:find("%S") or not address then return nil end
	return {name = name, address = address, port = port}
end

-- A corrupt file or malformed record must not prevent the menu from opening.
do
	local file = io.open(path, "r")
	if file then
		local contents = file:read("*all")
		file:close()
		local ok, data = pcall(core.parse_json, contents)
		if ok and type(data) == "table" then
			for _, item in ipairs(data) do
				if #servers >= 500 then break end
				if type(item) == "table" then
					local valid = entry(item.name, item.address, item.port)
					if valid then servers[#servers + 1] = valid end
				end
			end
		end
	end
end

local function save(list, data)
	local ok, result = pcall(function()
		return core.safe_file_write(path, core.write_json(list))
	end)
	if not ok or not result then
		data.error = fgettext("Could not save the server list.")
		return false
	end
	servers = list
	return true
end

local function copy_servers()
	local result = {}
	for i, server in ipairs(servers) do result[i] = server end
	return result
end

local function setting(name, fallback, maxlen)
	return text(core.settings:get(name), maxlen) or fallback
end

local function escape(value)
	return core.formspec_escape(value or "")
end

local function get_formspec(tabview, name, data)
	local rows = {}
	for _, server in ipairs(servers) do
		rows[#rows + 1] = escape(server.name .. "  (" .. server.address .. ":" .. server.port .. ")")
	end
	local selected = data.selected or 0
	local result = "label[0.25,0.3;" .. fgettext("Saved Servers") .. "]" ..
		"textlist[0.25,0.6;8.8,4.7;online_servers;" .. table.concat(rows, ",") .. ";" .. selected .. ";false]" ..
		"button[0.25,5.45;2.05,0.7;online_add;" .. fgettext("Add") .. "]" ..
		"button[2.5,5.45;2.05,0.7;online_edit;" .. fgettext("Edit") .. "]" ..
		"button[4.75,5.45;2.05,0.7;online_remove;" .. fgettext("Remove") .. "]" ..
		"button[7,5.45;2.05,0.7;online_join;" .. fgettext("Join") .. "]" ..
		"label[9.45,0.3;" .. fgettext("Direct Connect") .. "]" ..
		"label[9.45,0.75;" .. fgettext("Address") .. "]" ..
		"field[9.45,0.95;4,0.65;te_address;;" .. escape(data.address or setting("address", "", 253)) .. "]" ..
		"label[13.55,0.75;" .. fgettext("Port") .. "]" ..
		"field[13.55,0.95;1.7,0.65;te_port;;" .. escape(data.port or setting("remote_port", "30000", 5)) .. "]" ..
		"label[9.45,1.95;" .. fgettext("Name") .. "]" ..
		"field[9.45,2.15;5.8,0.65;te_name;;" .. escape(data.playername or setting("name", "", 20)) .. "]" ..
		"label[9.45,3.15;" .. fgettext("Password") .. "]" ..
		"pwdfield[9.45,3.35;5.8,0.65;te_pwd;]" ..
		(password ~= "" and "label[9.45,4.05;" .. fgettext("Password retained (enter a new one to replace)") .. "]" or "") ..
		"button[9.45,4.5;5.8,0.7;online_connect;" .. fgettext("Connect") .. "]" ..
		"button[9.45,5.4;5.8,0.7;online_clear_password;" .. fgettext("Clear Password") .. "]" ..
		"label[0.25,6.75;" .. (data.error or "") .. "]"
	if data.editing then
		local server = data.draft or {}
		result = "label[0.25,0.3;" .. (data.editing == "add" and fgettext("Add Server") or fgettext("Edit Server")) .. "]" ..
			"label[0.25,1;" .. fgettext("Server Name") .. "]" ..
			"field[0.25,1.2;7,0.7;server_name;;" .. escape(server.name) .. "]" ..
			"label[0.25,2.2;" .. fgettext("Address") .. "]" ..
			"field[0.25,2.4;7,0.7;server_address;;" .. escape(server.address) .. "]" ..
			"label[0.25,3.4;" .. fgettext("Port") .. "]" ..
			"field[0.25,3.6;3,0.7;server_port;;" .. escape(server.port or "30000") .. "]" ..
			"button[0.25,5;3,0.7;online_save;" .. fgettext("Save") .. "]" ..
			"button[3.5,5;3,0.7;online_cancel;" .. fgettext("Cancel") .. "]" ..
			"label[0.25,6;" .. (data.error or "") .. "]"
	end
	return result
end

local function connect(server, fields, data)
	local address, port = endpoint(server.address, server.port)
	local player = text(fields.te_name or data.playername or setting("name", "", 20), 20)
	if not address or not player or not player:match("^[%w_-]+$") or
			type(password) ~= "string" or #password > 1024 or password:find("[%c]") then
		data.error = fgettext("Enter a valid address, port and player name.")
		return
	end
	core.settings:set("address", address)
	core.settings:set("remote_port", tostring(port))
	core.settings:set("name", player)
	gamedata.mode = "join"
	gamedata.address = address
	gamedata.port = port
	gamedata.playername = player
	gamedata.password = password
	gamedata.selected_world = 0
	-- There is one Connect action rather than separate login/register buttons.
	gamedata.allow_login_or_register = "any"
	core.start()
end

local function button_handler(tabview, fields, name, data)
	data.error = nil
	if fields.te_name then data.playername = text(fields.te_name, 20) end
	if fields.te_address ~= nil then data.address = text(fields.te_address, 253) or "" end
	if fields.te_port ~= nil then data.port = text(fields.te_port, 5) or "" end
	if not data.editing and type(fields.te_pwd) == "string" and fields.te_pwd ~= "" then
		password = fields.te_pwd
	end
	if fields.online_clear_password then password = ""; return true end
	if fields.online_cancel then data.editing = nil; data.draft = nil; return true end
	if data.editing then
		local draft = data.draft or {}
		data.draft = {
			name = fields.server_name ~= nil and fields.server_name or draft.name,
			address = fields.server_address ~= nil and fields.server_address or draft.address,
			port = fields.server_port ~= nil and fields.server_port or draft.port,
		}
		if fields.online_save then
			local server = entry(data.draft.name, data.draft.address, data.draft.port)
			if not server then
				data.error = fgettext("Enter a server name, valid address and port (1-65535).")
				return true
			end
			local list = copy_servers()
			local index = data.editing == "add" and (#list + 1) or data.selected
			if not index or index > #list + 1 or index < 1 or #list >= 500 and data.editing == "add" then
				data.error = fgettext("Could not add this server.")
				return true
			end
			list[index] = server
			if save(list, data) then data.selected = index; data.editing = nil; data.draft = nil end
			return true
		end
		return false
	end
	if fields.online_servers then
		local event = core.explode_textlist_event(fields.online_servers)
		if event and event.index and servers[event.index] then
			data.selected = event.index
			local server = servers[event.index]
			data.address, data.port = server.address, tostring(server.port)
			if event.type == "DCL" then connect(server, fields, data) end
		end
		return true
	end
	if fields.online_add then data.editing = "add"; data.draft = {}; return true end
	if fields.online_edit and servers[data.selected or 0] then
		data.editing = "edit"; data.draft = servers[data.selected]; return true
	end
	if fields.online_remove and servers[data.selected or 0] then
		local list = copy_servers()
		table.remove(list, data.selected)
		if save(list, data) then data.selected = nil end
		return true
	end
	if fields.online_join and servers[data.selected or 0] then
		connect(servers[data.selected], fields, data); return true
	end
	if fields.online_connect or fields.key_enter_field == "te_port" or fields.key_enter_field == "te_pwd" then
		connect({address = data.address or setting("address", "", 253),
			port = data.port or setting("remote_port", "30000", 5)}, fields, data); return true
	end
	return false
end

return {
	name = "online",
	caption = fgettext("Join Game"),
	cbf_formspec = get_formspec,
	cbf_button_handler = button_handler,
	on_change = function(change) if change == "ENTER" then mm_game_theme.set_engine() end end,
}
