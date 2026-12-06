-- SPDX-License-Identifier: GPL-3.0-or-later
-- Engine-independent skill rules and registry. All XP is server-authoritative.
local MAX_LEVEL = 100
local function integer(value, min, max, name)
	assert(type(value) == "number" and value >= min and value <= max
		and value % 1 == 0, name .. " must be an integer in range")
	return value
end

local function xp_for_level(level)
	integer(level, 1, MAX_LEVEL, "level")
	return 10 * (level - 1) * level
end

local MAX_XP = xp_for_level(MAX_LEVEL)

local function level_for_xp(xp)
	integer(xp, 0, MAX_XP, "XP")
	local lo, hi = 1, MAX_LEVEL
	while lo < hi do
		local mid = math.floor((lo + hi + 1) / 2)
		if xp_for_level(mid) <= xp then lo = mid else hi = mid - 1 end
	end
	return lo
end

local function chance(level, difficulty)
	integer(level, 1, MAX_LEVEL, "level")
	integer(difficulty, 1, MAX_LEVEL, "difficulty")
	return math.max(0.05, math.min(0.95, 0.5 + (level - difficulty) / 100))
end

-- A completed action at equal difficulty gives five XP. Trivial actions
-- (20 or more levels below the player) stop training that skill.
local function action_xp(level, difficulty)
	integer(level, 1, MAX_LEVEL, "level")
	integer(difficulty, 1, MAX_LEVEL, "difficulty")
	if level == MAX_LEVEL or level - difficulty >= 20 then return 0 end
	return math.max(1, math.min(10, 5 + math.floor((difficulty - level) / 5)))
end

local function new_registry()
	local definitions = {}
	local api = {
		MAX_LEVEL = MAX_LEVEL,
		MAX_XP = MAX_XP,
		xp_for_level = xp_for_level,
		level_for_xp = level_for_xp,
		success_chance = chance,
		action_xp = action_xp,
	}

	function api.register_skill(id, definition)
		assert(type(id) == "string" and id:match("^[a-z][a-z0-9_]*$"),
			"invalid skill ID")
		assert(not definitions[id], "duplicate skill: " .. id)
		assert(type(definition) == "table" and type(definition.label) == "string"
			and definition.label:find("%S"), "skill requires a label")
		definitions[id] = { label = definition.label }
	end

	local function resolve(player, id)
		assert(type(id) == "string" and definitions[id], "unknown skill")
		assert(player and player:is_player(), "skill operations require a player")
		return player:get_meta(), "oak_skills:xp:" .. id
	end

	local function read_xp(meta, key)
		-- Clamp corrupt/out-of-range stored values; do not let them escape the cap.
		return math.max(0, math.min(MAX_XP, meta:get_int(key)))
	end

	local function snapshot(id, xp)
		local level = level_for_xp(xp)
		local floor = xp_for_level(level)
		local ceiling = level < MAX_LEVEL and xp_for_level(level + 1) or floor
		return {
			id = id, label = definitions[id].label, level = level, xp = xp,
			progress = xp - floor, required = ceiling - floor,
		}
	end

	function api.get(player, id)
		local meta, key = resolve(player, id)
		return snapshot(id, read_xp(meta, key))
	end

	function api.list(player)
		local ids, result = {}, {}
		for id in pairs(definitions) do ids[#ids + 1] = id end
		table.sort(ids)
		for _, id in ipairs(ids) do result[#result + 1] = api.get(player, id) end
		return result
	end

	function api.get_success_chance(player, id, difficulty)
		return chance(api.get(player, id).level, difficulty)
	end

	-- Call once after a validated, completed gameplay action. This does not
	-- perform the action or authorize it. Never call from raw client fields.
	-- Returns the updated snapshot and the actual XP awarded.
	function api.record_action(player, id, difficulty)
		integer(difficulty, 1, MAX_LEVEL, "difficulty")
		local meta, key = resolve(player, id)
		local old = read_xp(meta, key)
		local updated = math.min(MAX_XP, old + action_xp(level_for_xp(old), difficulty))
		if updated ~= old then meta:set_int(key, updated) end
		return snapshot(id, updated), updated - old
	end

	return api
end

return new_registry
