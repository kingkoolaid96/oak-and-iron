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

-- Initial tuning: skill has 80% weight, pickaxe tier (1-5) has 20%.
-- The two independent uniform rolls produce a triangular distribution,
-- favouring grades near the middle of the available range.
function api.quality_range(level, tier)
	assert(type(level) == "number" and level >= 1 and level <= 100 and level % 1 == 0)
	assert(type(tier) == "number" and tier >= 1 and tier <= 5 and tier % 1 == 0)
	local center = math.floor((4 * level + 20 * tier) / 5 + 0.5)
	return math.max(1, center - 10), math.min(100, center + 10)
end

function api.roll_quality(level, tier, rng)
	local low, high = api.quality_range(level, tier)
	rng = rng or math.random
	return math.floor((rng(low, high) + rng(low, high)) / 2)
end

-- Called only by node_dig after diggability and protection checks, before drops.
-- One server-side quality roll per eligible ore block, using pre-action skill.
function api.begin_action(pos, node, player, wielded)
	if not player or not player:is_player() or not wielded or not nodes[node.name] then return nil end
	if core.get_node(pos).name ~= node.name then return nil end
	local difficulty = api.qualifying_difficulty(node.name, wielded:get_name(),
		core.get_meta(pos):get_int(PLACED) ~= 0,
		core.is_creative_enabled(player:get_player_name()), node._vl_indirectly_mined)
	if not difficulty then return nil end
	local level = oak_skills.get(player, "mining").level
	local output = nodes[node.name].output
	local tier = core.registered_tools[wielded:get_name()]._mcl_diggroups.pickaxey.level
	return {
		difficulty = difficulty, output = output, level = level,
		quality = output and api.roll_quality(level, math.min(5, tier)) or nil,
	}
end

-- Only called after actual node removal. No independent drop or wear changes.
function api.finish_action(context, player)
	if context then return oak_skills.record_action(player, "mining", context.difficulty) end
end

-- Whole-number grades from the initial mining implementation remain valid.
-- Mixing uses integer hundredths so repeated rounding can never create quality.
local function quality_units(stack)
	if not quality_items[stack:get_name()] then return nil end
	local q = tonumber(stack:get_meta():get_string(QUALITY))
	if not q or q < 1 or q > 100 or q ~= q then return nil end
	local units = math.floor(q * 100 + 0.5)
	if math.abs(q * 100 - units) > 0.000001 then return nil end
	return units
end

local function quality_text(units)
	if units % 100 == 0 then return tostring(units / 100) end
	return string.format("%d.%02d", math.floor(units / 100), units % 100)
end

local function set_quality(stack, units)
	assert(units >= 100 and units <= 10000 and units % 1 == 0)
	stack:get_meta():set_string(QUALITY, quality_text(units))
	tt.reload_itemstack_description(stack)
end

function api.get_ore_quality(stack)
	local units = quality_units(stack)
	return units and units / 100 or nil
end

-- Preserve the original item name, wear, count and other metadata.
-- Silk touch yields a block instead of extracted ore and receives no grade.
function api.grade_drop(stack, context, silk_touch)
	if context and context.quality and not silk_touch and stack:get_name() == context.output then
		set_quality(stack, context.quality * 100)
	end
	return stack
end

tt.register_snippet(function(_, _, stack)
	local units = stack and quality_units(stack)
	if units then return "Quality: " .. quality_text(units) .. "/100" end
end)

-- Compare all non-grade metadata and wear. The tooltip is derived, not an
-- independent item property; preserve custom names and reject mismatched data.
local function matching_metadata(a, b)
	local ac, bc = ItemStack(a), ItemStack(b)
	for _, stack in ipairs({ac, bc}) do
		local meta = stack:get_meta()
		meta:set_string(QUALITY, "")
		meta:set_string("description", "")
	end
	return ac:get_wear() == bc:get_wear() and ac:get_meta() == bc:get_meta()
end

-- Pure operation on copies. Move only as many units as fit in destination.
-- Return new destination, remaining source, and count moved; nil on rejection.
function api.mix_stacks(destination, source)
	if destination:is_empty() or source:is_empty() or destination:get_name() ~= source:get_name() then
		return nil, "Choose two stacks of the same ore."
	end
	local dq, sq = quality_units(destination), quality_units(source)
	if not dq or not sq then return nil, "Both stacks must have a mining quality." end
	if not matching_metadata(destination, source) then
		return nil, "Stacks have incompatible item metadata."
	end
	local count = destination:get_count()
	local moved = math.min(source:get_count(), destination:get_stack_max() - count)
	if moved <= 0 then return nil, "Destination stack is full." end
	local result, remainder = ItemStack(destination), ItemStack(source)
	local blended = math.floor((dq * count + sq * moved) / (count + moved))
	result:set_count(count + moved)
	set_quality(result, blended)
	remainder:take_item(moved)
	return result, remainder, moved
end

-- Explicit operation on the player's own main inventory only. Read current
-- slots server-side, validate, then write the complete list in one operation.
function api.mix_inventory(inventory, source_index, destination_index)
	local list = inventory:get_list("main")
	if not list or type(source_index) ~= "number" or type(destination_index) ~= "number"
		or source_index % 1 ~= 0 or destination_index % 1 ~= 0
		or source_index < 1 or destination_index < 1
		or source_index > #list or destination_index > #list
		or source_index == destination_index then
		return false, "Choose two different valid main-inventory slots."
	end
	local result, remainder, moved = api.mix_stacks(list[destination_index], list[source_index])
	if not result then return false, remainder end
	list[destination_index], list[source_index] = result, remainder
	inventory:set_list("main", list)
	return true, string.format("Mixed %d ore into slot %d; new quality %s/100.",
		moved, destination_index, quality_text(quality_units(result)))
end

-- Basic explicit UI: /mixore lists graded stacks and their 1-based slots.
-- /mixore <source> <destination> blends only the selected stacks.
core.register_chatcommand("mixore", {
	params = "[source slot] [destination slot]",
	description = "List or manually combine graded ore stacks in your inventory",
	privs = { interact = true },
	func = function(name, param)
		local player = core.get_player_by_name(name)
		local inventory = player and player:get_inventory()
		if not inventory then return false, "An online player is required." end
		if not param:find("%S") then
			local lines = {"Use /mixore <source slot> <destination slot> to blend ore:"}
			for index, stack in ipairs(inventory:get_list("main") or {}) do
				local units = quality_units(stack)
				if units then
					lines[#lines + 1] = string.format("Slot %d: %s x%d (quality %s)",
						index, stack:get_name(), stack:get_count(), quality_text(units))
				end
			end
			if #lines == 1 then return true, "No graded ore in your main inventory." end
			return true, table.concat(lines, "\n")
		end
		local source, destination = param:match("^%s*(%d+)%s+(%d+)%s*$")
		if not source then return false, "Usage: /mixore [source slot] [destination slot]" end
		return api.mix_inventory(inventory, tonumber(source), tonumber(destination))
	end,
})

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
