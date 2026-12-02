-- Oak & Iron About tab, adapted from the Luanti main menu.
-- Luanti Copyright (C) 2013 sapier
-- SPDX-License-Identifier: LGPL-2.1-or-later

local function game_path()
	local game = pkgmgr.find_by_gameid("oak_and_iron")
	return game and game.path ~= "" and game.path or nil
end

local function engine_path()
	return core.get_mainmenu_path() .. DIR_DELIM .. ".." .. DIR_DELIM .. ".."
end

local documents = {
	vox_credits = {"VoxeLibre and inherited game credits", "game", "CREDITS.md"},
	game_legal = {"Game legal information and asset attribution", "game", "LEGAL.md"},
	game_license = {"Game license", "game", "LICENSE.txt"},
	luanti_credits = {"Luanti engine credits", "menu", "credits.json"},
	luanti_license = {"Luanti engine license", "engine", "LICENSE.txt"},
}

local function document_text(doc)
	local base
	if doc[2] == "game" then
		base = game_path()
	elseif doc[2] == "engine" then
		base = engine_path()
	else
		base = core.get_mainmenu_path()
	end
	if not base then return fgettext("This document is unavailable.") end
	local ok, result = pcall(function()
		local file = io.open(base .. DIR_DELIM .. doc[3], "rb")
		if not file then return nil end
		local content = file:read("*all")
		file:close()
		return content
	end)
	if not ok or not result then return fgettext("This document is unavailable.") end
	if doc[3] == "credits.json" then
		local parsed_ok, credits = pcall(core.parse_json, result)
		if parsed_ok and type(credits) == "table" then
			local sections = {
				{"Core Developers", "core_developers"}, {"Core Team", "core_team"},
				{"Active Contributors", "contributors"},
				{"Previous Core Developers", "previous_core_developers"},
				{"Previous Contributors", "previous_contributors"},
			}
			local lines = {}
			for _, section in ipairs(sections) do
				if type(credits[section[2]]) == "table" then
					lines[#lines + 1] = fgettext(section[1])
					for _, person in ipairs(credits[section[2]]) do
						if type(person) == "string" then lines[#lines + 1] = person end
					end
					lines[#lines + 1] = ""
				end
			end
			return table.concat(lines, "\n")
		end
	end
	return result
end

local function button(x, y, width, id, label)
	return ("button[%s,%s;%s,0.65;%s;%s]"):format(x, y, width, id,
		core.formspec_escape(fgettext(label)))
end

return {
	name = "about",
	caption = fgettext("About"),

	cbf_formspec = function(tabview, name, tabdata)
		local doc = documents[tabdata.about_document]
		if doc then
			return "label[0.5,0.3;" .. core.formspec_escape(fgettext(doc[1])) .. "]" ..
				"style[about_document;editable=false]" ..
				"textarea[0.5,0.7;14.3,5.55;about_document;;" ..
				core.formspec_escape(document_text(doc)) .. "]" ..
				button(0.5, 6.45, 2.5, "about_back", "Back")
		end

		if tabdata.about_credit_list then
			return "label[0.5,0.45;" .. core.formspec_escape(fgettext("Credits and Licenses")) .. "]" ..
				button(0.5, 1.1, 6.7, "vox_credits", "VoxeLibre / game credits") ..
				button(7.4, 1.1, 6.7, "game_legal", "Game legal & asset credits") ..
				button(0.5, 2.0, 6.7, "game_license", "Game license") ..
				button(7.4, 2.0, 6.7, "luanti_credits", "Luanti engine credits") ..
				button(0.5, 2.9, 6.7, "luanti_license", "Luanti engine license") ..
				button(7.4, 2.9, 6.7, "game_files", "Game files / component notices") ..
				button(0.5, 3.8, 6.7, "engine_files", "Engine files / component licenses") ..
				button(0.5, 6.45, 2.5, "about_back", "Back")
		end

		local text = table.concat({
			"<big>Oak & Iron</big>\n\n",
			core.hypertext_escape(fgettext("An open-source medieval fantasy sandbox RPG in early development.")), "\n",
			core.hypertext_escape(fgettext("Created by King Koolaid with AI assistance.")), "\n\n",
			core.hypertext_escape(fgettext("Oak & Iron is built on the Luanti engine and derived from VoxeLibre. We're grateful to their contributors.")),
		})
		return "hypertext[0.5,0.15;14.4,4.25;about_text;" .. core.formspec_escape(text) .. "]" ..
			"button_url[0.5,4.7;5.8,0.7;project;" .. core.formspec_escape(fgettext("Oak & Iron project")) .. ";https://github.com/kingkoolaid96/oak-and-iron]" ..
			button(0.5, 5.6, 5.8, "about_more_credits", "Credits and Licenses")
	end,

	cbf_button_handler = function(this, fields, name, tabdata)
		if fields.about_back then
			if tabdata.about_document then
				tabdata.about_document = nil
			else
				tabdata.about_credit_list = false
			end
			return true
		end
		if fields.about_more_credits then
			tabdata.about_credit_list = true
			return true
		end
		for id in pairs(documents) do
			if fields[id] then
				tabdata.about_document = id
				return true
			end
		end
		if fields.game_files then
			local path = game_path()
			if path then core.open_dir(path) end
			return true
		elseif fields.engine_files then
			core.open_dir(engine_path())
			return true
		end
		return false
	end,

	on_change = function(type)
		if type == "ENTER" then
			mm_game_theme.set_engine()
		end
	end,
}
