-- SPDX-License-Identifier: GPL-3.0-or-later
-- Mining uses existing dig controls, harvesting requirements and drops.
oak_mining = {}
local api = oak_mining
local PLACED = "oak_mining:non_natural"
local QUALITY = "oak_quality:value"
local SPEED = "oak_mining:speed_level"
local nodes = {
	["mcl_core:stone"] = { difficulty = 10 },
	["mcl_core:granite"] = { difficulty = 15 },
	["mcl_core:andesite"] = { difficulty = 15 },
	["mcl_core:diorite"] = { difficulty = 15 },
	["mcl_core:sandstone"] = { difficulty = 10 },
	["mcl_core:redsandstone"] = { difficulty = 10 },
	["mcl_deepslate:deepslate"] = { difficulty = 25 },
	["mcl_deepslate:tuff"] = { difficulty = 20 },
	["mcl_core:obsidian"] = { difficulty = 65 },
}
local ores = {
	coal = { difficulty = 5, output = "mcl_core:coal_lump" },
	copper = { difficulty = 20, output = "mcl_copper:raw_copper" },
	iron = { difficulty = 35, output = "mcl_raw_ores:raw_iron" },
	lapis = { difficulty = 40, output = "mcl_core:lapis" },
	redstone = { difficulty = 50, output = "mesecons:redstone" },
	gold = { difficulty = 55, output = "mcl_raw_ores:raw_gold" },
	emerald = { difficulty = 75, output = "mcl_core:emerald" },
	diamond = { difficulty = 85, output = "mcl_core:diamond" },
}
local quality_items = {}
for ore, rule in pairs(ores) do
	local prefix = ore == "copper" and "mcl_copper:" or "mcl_core:"
	nodes[prefix .. "stone_with_" .. ore] = rule
	nodes["mcl_deepslate:deepslate_with_" .. ore] = {
		difficulty = rule.difficulty + 5, output = rule.output,
	}
	quality_items[rule.output] = true
end
nodes["mcl_core:stone_with_redstone_lit"] = nodes["mcl_core:stone_with_redstone"]
nodes["mcl_deepslate:deepslate_with_redstone_lit"] = nodes["mcl_deepslate:deepslate_with_redstone"]

function api.mark_non_natural(pos)
	core.get_meta(pos):set_int(PLACED, 1)
end

core.register_on_placenode(function(pos, node)
	if nodes[node.name] then api.mark_non_natural(pos) end
end)

function api.qualifying_difficulty(nodename, toolname, placed, creative, indirect)
	local rule = nodes[nodename]
	if not rule or placed or creative or indirect then return nil end
	local tool = core.registered_tools[toolname]
	local node = core.registered_nodes[nodename]
	local pick = tool and tool._mcl_diggroups and tool._mcl_diggroups.pickaxey
	local required = node and node.groups.pickaxey
	if not pick or core.get_item_group(toolname, "pickaxe") <= 0
		or not required or required <= 0 or pick.level < required then return nil end
	return rule.difficulty
end

-- Called only by node_dig after diggability and protection checks, before drops.
-- The captured skill level determines quality for the current action.
function api.begin_action(pos, node, player, wielded)
	if not player or not player:is_player() or not wielded or not nodes[node.name] then return nil end
	if core.get_node(pos).name ~= node.name then return nil end
	local difficulty = api.qualifying_difficulty(node.name, wielded:get_name(),
		core.get_meta(pos):get_int(PLACED) ~= 0,
		core.is_creative_enabled(player:get_player_name()), node._vl_indirectly_mined)
	if not difficulty then return nil end
	return {
		difficulty = difficulty, output = nodes[node.name].output,
		level = oak_skills.get(player, "mining").level,
	}
end

-- Only called after actual node removal. No independent drop or wear changes.
function api.finish_action(context, player)
	if context then return oak_skills.record_action(player, "mining", context.difficulty) end
end

function api.get_ore_quality(stack)
	if not quality_items[stack:get_name()] then return nil end
	local q = stack:get_meta():get_int(QUALITY)
	if q >= 1 and q <= 100 then return q end
	return nil
end

-- Preserve the original item name, wear, count and other metadata.
-- Silk touch yields a block instead of extracted ore and receives no grade.
function api.grade_drop(stack, context, silk_touch)
	if context and not silk_touch and stack:get_name() == context.output then
		stack:get_meta():set_int(QUALITY, context.level)
		tt.reload_itemstack_description(stack)
	end
	return stack
end

tt.register_snippet(function(_, _, stack)
	local q = stack and api.get_ore_quality(stack)
	if q then return "Quality: " .. q .. "/100" end
end)

-- Level 1 uses vanilla speed; level 100 is twice as fast. Only pickaxe
-- dig times change, not uses, harvest tier, damage, or punch interval.
function api.speed_multiplier(level)
	return 1 + (level - 1) / 99
end

function api.apply_speed(caps, level)
	if level <= 1 then return caps end
	local multiplier = api.speed_multiplier(level)
	for group, capability in pairs(caps.groupcaps or {}) do
		if group:match("^pickaxey_dig_") then
			for index, time in pairs(capability.times or {}) do
				capability.times[index] = time / multiplier
			end
		end
	end
	return caps
end

-- A per-stack marker is only a cache of the current wielder's skill. Rebuild
-- from base/enchantments when a different player holds the stack.
function api.speed_level(player, stack)
	if not player or not player:is_player() or core.is_creative_enabled(player:get_player_name())
		or core.get_item_group(stack:get_name(), "pickaxe") <= 0 then return 0 end
	local level = oak_skills.get(player, "mining").level
	return level > 1 and level or 0
end

function api.cached_speed_level(stack)
	return stack:get_meta():get_int(SPEED)
end

function api.set_cached_speed_level(stack, level)
	local meta = stack:get_meta()
	if level > 1 then meta:set_int(SPEED, level)
	else meta:set_string(SPEED, "") end
end

function api.has_excess_speed(player, stack)
	if not player or not player:is_player() or not stack
		or core.is_creative_enabled(player:get_player_name()) then return false end
	return api.cached_speed_level(stack) > api.speed_level(player, stack)
end
