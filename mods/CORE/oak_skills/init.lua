-- SPDX-License-Identifier: GPL-3.0-or-later
local path = core.get_modpath(core.get_current_modname())
local new_registry = dofile(path .. "/engine.lua")
oak_skills = new_registry()

-- First integrated skill.
oak_skills.register_skill("mining", { label = "Mining" })
dofile(path .. "/mining.lua")
dofile(path .. "/mining_tests.lua")

local function show_skills(player)
	local rows = {}
	for _, skill in ipairs(oak_skills.list(player)) do
		local progress = skill.level == oak_skills.MAX_LEVEL and "Mastered"
			or string.format("%d / %d XP", skill.progress, skill.required)
		rows[#rows + 1] = core.formspec_escape(string.format(
			"%s  |  Level %d  |  %s", skill.label, skill.level, progress))
	end
	core.show_formspec(player:get_player_name(), "oak_skills:overview",
		"formspec_version[4]size[10,8]"
		.. "label[0.5,0.5;Character skills]"
		.. "textlist[0.5,1.1;9,5.8;skills;" .. table.concat(rows, ",") .. ";0;false]"
		.. "button_exit[3.5,7.1;3,0.7;close;Close]")
end

core.register_chatcommand("skills", {
	description = "View your character skills",
	func = function(name)
		local player = core.get_player_by_name(name)
		if not player then return false, "This command requires an online player." end
		show_skills(player)
		return true
	end,
})

dofile(path .. "/tests.lua")(new_registry)
