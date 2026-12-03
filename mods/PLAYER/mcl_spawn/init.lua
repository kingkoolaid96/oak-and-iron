mcl_spawn = {}

local S = minetest.get_translator(minetest.get_current_modname())
local storage = minetest.get_mod_storage()

local function mcl_log (message)
	mcl_util.mcl_log (message, "[Spawn]")
end

-- Resolution of search grid in nodes.
local res = 64
local half_res = 32 -- for emerge areas around the position
local alt_min = -10
local alt_max = 200
-- Number of points checked in the square search grid (edge * edge).
local checks = 128 * 128
-- Starting point for biome checks. This also sets the y co-ordinate for all
-- points checked, so the suitable biomes must be active at this y.
local start_pos = minetest.setting_get_pos("static_spawnpoint") or {x = 0, y = 8, z = 0}

if vl_unittests and vl_unittests.enabled then
	vl_unittests.test("saved respawn-anchor spawn points are disabled", function()
		for _, name in ipairs({
			"mcl_beds:respawn_anchor",
			"mcl_beds:respawn_anchor_charged_1",
			"mcl_beds:respawn_anchor_charged_4",
		}) do
			vl_unittests.assert_equal(mcl_spawn.is_disabled_respawn_anchor(name), true, name)
		end
		vl_unittests.assert_equal(mcl_spawn.is_disabled_respawn_anchor("mcl_beds:bed_bottom"), false)
	end)
	vl_unittests.test("saved spawn points in removed dimensions use a safe fallback", function()
		local old_dimension_spawn = {x = 0, y = mcl_vars.mg_overworld_min - 128, z = 0}
		local shallow_void_spawn = {x = 0, y = mcl_vars.mg_overworld_min - 1, z = 0}
		local overworld_spawn = {x = 0, y = mcl_vars.mg_overworld_min + 8, z = 0}
		local safe = mcl_spawn.get_safe_void_spawn_pos(shallow_void_spawn, overworld_spawn)
		vl_unittests.assert_equal(safe.x, overworld_spawn.x)
		vl_unittests.assert_equal(safe.y, overworld_spawn.y)
		vl_unittests.assert_equal(safe.z, overworld_spawn.z)

		local original = mcl_spawn.find_safe_surface_spawn
		mcl_spawn.find_safe_surface_spawn = function() return overworld_spawn end
		local ok, fallback = pcall(mcl_spawn.get_safe_void_spawn_pos, old_dimension_spawn, old_dimension_spawn)
		mcl_spawn.find_safe_surface_spawn = original
		vl_unittests.assert_equal(ok, true)
		vl_unittests.assert_equal(fallback, overworld_spawn)
	end)
	vl_unittests.test("void world spawn falls back through the respawn path", function()
		local void_world_spawn = {x = 0, y = mcl_vars.mg_overworld_min - 128, z = 0}
		local values = {}
		local meta = {
			get_string = function(_, key) return values[key] or "" end,
			set_string = function(_, key, value) values[key] = value end,
		}
		local actual_spawn
		local player = {
			is_player = function() return true end,
			get_meta = function() return meta end,
			get_player_name = function() return "migration-test" end,
			set_pos = function(_, pos) actual_spawn = pos end,
		}
		local original_world_spawn = mcl_spawn.get_world_spawn_pos
		local original_find = mcl_spawn.find_safe_surface_spawn
		local safe = {x = 16, y = mcl_vars.mg_overworld_min + 20, z = 16}
		mcl_spawn.get_world_spawn_pos = function() return void_world_spawn end
		mcl_spawn.find_safe_surface_spawn = function() return safe end
		local ok = pcall(mcl_spawn.spawn, player)
		mcl_spawn.find_safe_surface_spawn = original_find
		mcl_spawn.get_world_spawn_pos = original_world_spawn
		vl_unittests.assert_equal(ok, true)
		vl_unittests.assert_equal(actual_spawn.x, safe.x)
		vl_unittests.assert_equal(actual_spawn.y, safe.y)
		vl_unittests.assert_equal(actual_spawn.z, safe.z)
	end)
	vl_unittests.test("surface fallback never returns invented coordinates", function()
		local old = {x = 0, y = mcl_vars.mg_overworld_min - 128, z = 0}
		local original = mcl_spawn.find_safe_surface_spawn
		mcl_spawn.find_safe_surface_spawn = function() return nil end
		local ok, fallback = pcall(mcl_spawn.get_safe_void_spawn_pos, old, old)
		mcl_spawn.find_safe_surface_spawn = original
		vl_unittests.assert_equal(ok, true)
		vl_unittests.assert_equal(fallback, nil)
	end)
	vl_unittests.test("surface spawn requires loaded terrain, solid ground and clear dry headroom", function()
		local pos = {x = 0, y = mcl_vars.mg_overworld_min + 20, z = 0}
		local old_get_node, old_get_node_or_nil = core.get_node, core.get_node_or_nil
		local old_protected = core.is_protected
		local nodes, protected = {}, false
		local function get_node(p)
			local name = nodes[p.y - pos.y]
			return name and {name = name} or nil
		end
		core.get_node = get_node
		core.get_node_or_nil = get_node
		core.is_protected = function() return protected end
		local ok, err = pcall(function()
			nodes = {[-1] = "mcl_core:stone", [0] = "air", [1] = "air"}
			vl_unittests.assert_equal(mcl_spawn.is_safe_surface_spawn(pos, "test"), true)
			nodes[1] = "mcl_core:stone"
			vl_unittests.assert_equal(mcl_spawn.is_safe_surface_spawn(pos, "test"), false)
			nodes[1] = "air"
			nodes[0] = "mcl_core:water_source"
			vl_unittests.assert_equal(mcl_spawn.is_safe_surface_spawn(pos, "test"), false)
			nodes[0] = "mcl_core:lava_source"
			vl_unittests.assert_equal(mcl_spawn.is_safe_surface_spawn(pos, "test"), false)
			nodes[0] = "air"
			nodes[-1] = "air"
			vl_unittests.assert_equal(mcl_spawn.is_safe_surface_spawn(pos, "test"), false)
			nodes[-1] = "mcl_core:stone"
			protected = true
			vl_unittests.assert_equal(mcl_spawn.is_safe_surface_spawn(pos, "test"), false)
			protected = false
			nodes[1] = nil
			vl_unittests.assert_equal(mcl_spawn.is_safe_surface_spawn(pos, "test"), false)
		end)
		core.get_node, core.get_node_or_nil = old_get_node, old_get_node_or_nil
		core.is_protected = old_protected
		if not ok then error(err) end
	end)
	vl_unittests.test("legacy command spawn in removed dimension is migrated on respawn", function()
		local old_spawn = {x = 0, y = mcl_vars.mg_overworld_min - 128, z = 0}
		local world_spawn = {x = 12, y = mcl_vars.mg_overworld_min + 8, z = 12}
		local values = {
			["mcl_spawn:spawnpoint"] = core.pos_to_string(old_spawn) .. ";false",
		}
		local meta = {
			get_string = function(_, key) return values[key] or "" end,
			set_string = function(_, key, value) values[key] = value end,
		}
		local actual_spawn
		local player = {
			is_player = function() return true end,
			get_meta = function() return meta end,
			get_player_name = function() return "migration-test" end,
			set_pos = function(_, pos) actual_spawn = pos end,
		}
		local original_world_spawn = mcl_spawn.get_world_spawn_pos
		mcl_spawn.get_world_spawn_pos = function() return world_spawn end
		local ok, custom_spawn = pcall(mcl_spawn.spawn, player)
		mcl_spawn.get_world_spawn_pos = original_world_spawn
		vl_unittests.assert_equal(ok, true)
		vl_unittests.assert_equal(custom_spawn, true)
		vl_unittests.assert_equal(actual_spawn.x, world_spawn.x)
		vl_unittests.assert_equal(actual_spawn.y, world_spawn.y)
		vl_unittests.assert_equal(actual_spawn.z, world_spawn.z)
		vl_unittests.assert_equal(values["mcl_spawn:spawnpoint"], "")
	end)
	vl_unittests.test("stale bed spawn metadata in removed dimension is cleared on respawn", function()
		local old_spawn = {x = 4, y = mcl_vars.mg_overworld_min - 128, z = 4}
		local world_spawn = {x = 12, y = mcl_vars.mg_overworld_min + 8, z = 12}
		local values = {
			["mcl_spawn:spawnpoint"] = core.pos_to_string(old_spawn) .. ";true",
			["mcl_beds:spawn"] = core.pos_to_string(old_spawn),
		}
		local meta = {
			get_string = function(_, key) return values[key] or "" end,
			set_string = function(_, key, value) values[key] = value end,
		}
		local actual_spawn
		local player = {
			is_player = function() return true end,
			get_meta = function() return meta end,
			get_player_name = function() return "migration-test" end,
			set_pos = function(_, pos) actual_spawn = pos end,
		}
		local original_world_spawn = mcl_spawn.get_world_spawn_pos
		local original_get_meta = core.get_meta
		mcl_spawn.get_world_spawn_pos = function() return world_spawn end
		core.get_meta = function() return {get_string = function() return "" end} end
		local ok = pcall(mcl_spawn.spawn, player)
		mcl_spawn.get_world_spawn_pos = original_world_spawn
		core.get_meta = original_get_meta
		vl_unittests.assert_equal(ok, true)
		vl_unittests.assert_equal(actual_spawn.x, world_spawn.x)
		vl_unittests.assert_equal(actual_spawn.y, world_spawn.y)
		vl_unittests.assert_equal(actual_spawn.z, world_spawn.z)
		vl_unittests.assert_equal(values["mcl_spawn:spawnpoint"], "")
		vl_unittests.assert_equal(values["mcl_beds:spawn"], "")
	end)
	vl_unittests.test("saved respawn-anchor spawn metadata is cleared on respawn", function()
		local anchor_pos = {x = 4, y = mcl_vars.mg_overworld_min + 8, z = 4}
		local world_spawn = {x = 12, y = mcl_vars.mg_overworld_min + 8, z = 12}
		local values = {
			["mcl_spawn:spawnpoint"] = core.pos_to_string(anchor_pos) .. ";true",
		}
		local meta = {
			get_string = function(_, key) return values[key] or "" end,
			set_string = function(_, key, value) values[key] = value end,
		}
		local actual_spawn
		local player = {
			is_player = function() return true end,
			get_meta = function() return meta end,
			get_player_name = function() return "migration-test" end,
			set_pos = function(_, pos) actual_spawn = pos end,
		}
		local original_world_spawn = mcl_spawn.get_world_spawn_pos
		local original_get_node = core.get_node
		local original_get_meta = core.get_meta
		mcl_spawn.get_world_spawn_pos = function() return world_spawn end
		core.get_node = function() return {name = "mcl_beds:respawn_anchor_charged_4"} end
		core.get_meta = function() return {get_string = function() return "" end} end
		local ok = pcall(mcl_spawn.spawn, player)
		mcl_spawn.get_world_spawn_pos = original_world_spawn
		core.get_node = original_get_node
		core.get_meta = original_get_meta
		vl_unittests.assert_equal(ok, true)
		vl_unittests.assert_equal(actual_spawn.x, world_spawn.x)
		vl_unittests.assert_equal(actual_spawn.y, world_spawn.y)
		vl_unittests.assert_equal(actual_spawn.z, world_spawn.z)
		vl_unittests.assert_equal(values["mcl_spawn:spawnpoint"], "")
	end)
end

-- Bed spawning offsets
local node_search_list =
	{
	--[[1]]	{x =  0, y = 0, z = -1},	--
	--[[2]]	{x = -1, y = 0, z =  0},	--
	--[[3]]	{x = -1, y = 0, z =  1},	--
	--[[4]]	{x =  0, y = 0, z =  2},	-- z^ 8 4 9
	--[[5]]	{x =  1, y = 0, z =  1},	--  | 3   5
	--[[6]]	{x =  1, y = 0, z =  0},	--  | 2 * 6
	--[[7]]	{x = -1, y = 0, z = -1},	--  | 7 1 A
	--[[8]]	{x = -1, y = 0, z =  2},	--  +----->
	--[[9]]	{x =  1, y = 0, z =  2},	--	x
	--[[A]]	{x =  1, y = 0, z = -1},	--
	--[[B]]	{x =  0, y = 1, z =  0},	--
	--[[C]]	{x =  0, y = 1, z =  1},	--
	}

-- End of parameters
--------------------


-- Initial variables

local return_spawn = minetest.settings:get_bool("mcl_return_spawn", true)


local function get_far_node(pos)
	local node = minetest.get_node(pos)
	if node.name ~= "ignore" then
		return node
	end
	minetest.get_voxel_manip():read_from_map(pos, pos)
	return minetest.get_node(pos)
end

local function good_for_respawn(pos, player)
	local pos0 = {x = pos.x, y = pos.y - 1, z = pos.z}
	local pos1 = {x = pos.x, y = pos.y, z = pos.z}
	local pos2 = {x = pos.x, y = pos.y + 1, z = pos.z}
	local node0 = get_far_node(pos0)
	local node1 = get_far_node(pos1)
	local node2 = get_far_node(pos2)

	local nn0, nn1, nn2 = node0.name, node1.name, node2.name
	if	   minetest.get_item_group(nn0, "destroys_items") ~=0
		or minetest.get_item_group(nn1, "destroys_items") ~=0
		or minetest.get_item_group(nn2, "destroys_items") ~=0
		or minetest.get_item_group(nn0, "portal") ~=0
		or minetest.get_item_group(nn1, "portal") ~=0
		or minetest.get_item_group(nn2, "portal") ~=0
		or minetest.is_protected(pos0, player or "")
		or minetest.is_protected(pos1, player or "")
		or minetest.is_protected(pos2, player or "")
		or (not player and (minetest.get_node_light(pos1, 0.5) or 0) < 8)
		or (not player and (minetest.get_node_light(pos2, 0.5) or 0) < 8)
		or nn0 == "ignore"
		or nn1 == "ignore"
		or nn2 == "ignore"
		   then
			return false
	end

	local def0 = minetest.registered_nodes[nn0]
	local def1 = minetest.registered_nodes[nn1]
	local def2 = minetest.registered_nodes[nn2]
	if not (def0 and def1 and def2) then return false end
	local function harmless(def)
		return (def.damage_per_second or 0) <= 0
			and (not def.liquidtype or def.liquidtype == "none")
	end
	return def0.walkable and not def1.walkable and not def2.walkable
		and harmless(def0) and harmless(def1) and harmless(def2)
end


function mcl_spawn.get_world_spawn_pos()
	local pos

	-- Static spawn position
	pos = core.setting_get_pos("static_spawnpoint")
	if pos then return pos end

	-- World spawn position
	pos = core.string_to_pos(storage:get_string("mcl_spawn_world_spawn_point")) or nil
	if pos then return pos end

	return start_pos
end

-- Sets the world's spawn position to pos.
-- If message is set to true, informs all players with a chat message when the spawn
-- position changed, otherwise set to false.
function mcl_spawn.set_world_spawn_pos(pos, message)
	local spawn_changed = false
	local oldpos = core.string_to_pos(storage:get_string("mcl_spawn_world_spawn_point")) or nil

	-- Note: World spawn point can't be in any dimension other than the Overworld
	if (not mcl_worlds.is_in_void(pos)) and mcl_worlds.pos_to_dimension(pos) == "overworld" then
		storage:set_string("mcl_spawn_world_spawn_point", core.pos_to_string(pos))

		if oldpos then
			-- We don't bother sending a message if the new spawn pos is basically the same
			spawn_changed = vector.distance(pos, oldpos) > 0.1
		else
			-- If it wasn't set and now it will be set, it means it is changed
			spawn_changed = true
		end
		if spawn_changed and message then
			core.chat_send_all(S("New world spawn position set!"))
		end
	else
		if message then
			core.chat_send_all(S("Trying to set invalid world spawn position!"))
		end
	end
	return spawn_changed
end

-- Returns a spawn position of player.
-- If player is nil or not a player, nil is returned.
-- The second return value is true if returned spawn point is set from a bed
-- or a respawn anchor, false otherwise.
function mcl_spawn.get_player_spawnpoint(player)
	local pos, on_bed = nil, false
	if player and player:is_player() then
		local params = string.split(player:get_meta():get_string("mcl_spawn:spawnpoint"), ";")
		if params[1] and params[2] then
			pos = core.string_to_pos(params[1])
			on_bed = params[2] == "true"
		elseif player:get_meta():get_string("mcl_beds:spawn") ~= "" then
			-- For compatibility with old worlds
			pos = core.string_to_pos(player:get_meta():get_string("mcl_beds:spawn"))
			on_bed = true
		end
	end
	return pos, on_bed
end

-- DEPRECATED: Returns a spawn position of player.
-- If player is nil or not a player, a world spawn point is returned.
-- The second return value is true if returned spawn point is player-chosen,
-- false otherwise.
function mcl_spawn.get_bed_spawn_pos(player)
	local spawn = mcl_spawn.get_player_spawnpoint(player)
	local is_psp = true
	if not spawn then
		spawn = mcl_spawn.get_world_spawn_pos()
		is_psp = false
	end
	return spawn, is_psp
end

-- Sets the player's spawn position to pos.
-- Set pos to nil to clear the spawn position.
-- Set on_bed to true if the spawn position is set from a bed or a respawn anchor,
-- otherwise set to false.
-- If message is set to true, informs the player with a chat message when the spawn
-- position changed, otherwise set to false.
function mcl_spawn.set_player_spawn_pos(player, pos, on_bed, message)
	local spawn_changed = false
	local meta = player:get_meta()
	local oldpos, old_on_bed = mcl_spawn.get_player_spawnpoint(player)
	local reset_old_bed = old_on_bed
	if pos == nil then
		meta:set_string("mcl_spawn:spawnpoint", "")
		meta:set_string("mcl_beds:spawn", "") -- For compatibility

		if oldpos then
			spawn_changed = true
			if message then
				core.chat_send_player(player:get_player_name(), S("Respawn position cleared!"))
			end
		end
	elseif not mcl_worlds.is_in_void(pos) then
		meta:set_string("mcl_spawn:spawnpoint", core.pos_to_string(pos) .. ";" .. tostring(on_bed))
		meta:set_string("mcl_beds:spawn", "") -- For compatibility

		if on_bed then
			-- Set player ownership on bed
			local bed_node = core.get_node(pos)
			local bed_meta = core.get_meta(pos)

			local bed_bottom = mcl_beds.get_bed_bottom(pos)
			local bed_bottom_meta = core.get_meta(bed_bottom)

			reset_old_bed = false
			if bed_meta then
				if bed_node then
					mcl_log("Bed name: " .. bed_node.name)
				end

				mcl_log("Setting bed meta: " .. player:get_player_name())
				bed_meta:set_string("player", player:get_player_name())

				-- Pass in villager as arg. Shouldn't know about villagers
				if bed_bottom_meta then
					mcl_log("Removing villager from bed bottom meta")
					bed_bottom_meta:set_string("villager", "")
				else
					mcl_log("Cannot remove villager from bed bottom meta")
				end

				if oldpos and (not vector.equals(oldpos, pos)) then
					reset_old_bed = true
				end
			end
		end

		if oldpos then
			-- We don't bother sending a message if the new spawn pos is basically the same
			spawn_changed = vector.distance(pos, oldpos) > 0.1
		else
			-- If it wasn't set and now it will be set, it means it is changed
			spawn_changed = true
		end
		if spawn_changed and message then
			core.chat_send_player(player:get_player_name(), S("New respawn position set!"))
		end
	else
		if message then
			core.chat_send_player(player:get_player_name(), S("Trying to set invalid respawn position!"))
		end
	end

	if reset_old_bed and oldpos then
		local old_bed_meta = core.get_meta(oldpos)
		if old_bed_meta and old_bed_meta:get_string("player") == player:get_player_name() then
			mcl_log("Removing old bed meta")
			old_bed_meta:set_string("player", "")
		else
			mcl_log("Cannot remove old bed meta")
		end
	else
		mcl_log("No old bed meta to remove or same as current")
	end
	return spawn_changed
end

-- DEPRECATED: Sets the player's spawn position to pos.
-- Set pos to nil to clear the spawn position.
-- If message is set to true, informs the player with a chat message when the
-- spawn position changed, otherwise set to false.
-- The spawn position set using this function will always be marked as on bed
-- for compatibility.
function mcl_spawn.set_spawn_pos(player, pos, message)
	return mcl_spawn.set_player_spawn_pos(player, pos, true, message)
end

-- Respawn anchors are compatibility-only; old saved spawn references to them
-- must be discarded rather than continuing to use the removed mechanic.
function mcl_spawn.is_disabled_respawn_anchor(name)
	return name == "mcl_beds:respawn_anchor"
		or name:match("^mcl_beds:respawn_anchor_charged_[1-4]$") ~= nil
end

-- Find a real Overworld surface, not an arbitrary coordinate. Only use
-- terrain that has been loaded and checked for headroom, liquids and damage.
function mcl_spawn.is_safe_surface_spawn(pos, player_name)
	if not pos or mcl_worlds.is_in_void(pos) then return false end
	pos = vector.round(pos)
	-- Avoid synchronous disk loads for every candidate in the surface search.
	-- An unloaded candidate is not safe until the recovery code emerges it.
	for dy = -1, 1 do
		local node = core.get_node_or_nil(vector.offset(pos, 0, dy, 0))
		if not node or node.name == "ignore" then return false end
	end
	return good_for_respawn(pos, player_name or "")
end

function mcl_spawn.get_surface_spawn_candidates()
	local candidates = {}
	for _, radius in ipairs({0, 16, 32, 64, 128, 256}) do
		for _, x in ipairs(radius == 0 and {0} or {-radius, 0, radius}) do
			for _, z in ipairs(radius == 0 and {0} or {-radius, 0, radius}) do
				if radius == 0 or math.abs(x) == radius or math.abs(z) == radius then
					local y = core.get_spawn_level(x, z)
					if y and y >= mcl_vars.mg_overworld_min then
						candidates[#candidates + 1] = {x = x, y = y, z = z}
					end
				end
			end
		end
	end
	return candidates
end

function mcl_spawn.find_safe_surface_spawn(candidates, player_name)
	for _, candidate in ipairs(candidates or mcl_spawn.get_surface_spawn_candidates()) do
		for dy = -3, 3 do
			local pos = vector.offset(candidate, 0, dy, 0)
			if mcl_spawn.is_safe_surface_spawn(pos, player_name) then
				return pos
			end
		end
	end
	return nil
end

-- Keep persisted player/world spawns out of removed dimension layers.
function mcl_spawn.get_safe_void_spawn_pos(player_spawn, world_spawn)
	local function is_void(pos)
		if not pos then
			return false
		end
		local in_void = mcl_worlds.is_in_void(pos)
		return in_void
	end

	local spawn = player_spawn
	if not spawn or is_void(spawn) then
		spawn = world_spawn
	end
	if not spawn or is_void(spawn) then
		spawn = mcl_spawn.find_safe_surface_spawn()
	end
	return spawn
end

-- Returns a spawn position of player (for spawning).
-- The second return value is true if returned spawn point is player-chosen,
-- false otherwise.
function mcl_spawn.get_player_spawn_pos(player)
	local pos, on_bed = mcl_spawn.get_player_spawnpoint(player)
	local world_spawn = mcl_spawn.get_safe_void_spawn_pos(nil, mcl_spawn.get_world_spawn_pos())
	if pos and mcl_worlds.is_in_void(pos) then
		-- Old saved points in removed dimensions cannot remain active.
		mcl_spawn.set_player_spawn_pos(player, nil, false, false)
		return world_spawn, false
	end
	if pos and on_bed then
		-- Check if bed is still there
		local node_bed = get_far_node(pos)
		if mcl_spawn.is_disabled_respawn_anchor(node_bed.name) then
			mcl_spawn.set_player_spawn_pos(player, nil, false, false)
			return world_spawn, false
		end
		local bgroup = core.get_item_group(node_bed.name, "bed")
		if bgroup ~= 1 and bgroup ~= 2 then
			-- Bed is destroyed:
			if return_spawn then
				mcl_spawn.set_player_spawn_pos(player, nil, false, false)
				core.chat_send_player(player:get_player_name(), S("Your spawn bed was missing or blocked!"))
				return world_spawn, false
			end
		end

		-- Find spawning position on/near the bed free of solid or damaging blocks iterating a square spiral 15x15:
		local dir = core.facedir_to_dir(core.get_node(pos).param2)
		local offset
		for _, o in ipairs(node_search_list) do
			if dir.z == -1 then
				offset = {x =  o.x, y = o.y,  z =  o.z}
			elseif dir.z == 1 then
				offset = {x = -o.x, y = o.y,  z = -o.z}
			elseif dir.x == -1 then
				offset = {x =  o.z, y = o.y,  z = -o.x}
			else -- dir.x == 1
				offset = {x = -o.z, y = o.y,  z =  o.x}
			end
			local player_spawn_pos = vector.add(pos, offset)
			if good_for_respawn(player_spawn_pos, player:get_player_name()) then
				return player_spawn_pos, true
			end
		end
		-- We here if we didn't find suitable place for respawn
	elseif pos then
		-- The spawn point is set via command, ignore obstructions
		return pos, true
	end
	return world_spawn, false
end

function mcl_spawn.spawn(player)
	local pos, is_psp = mcl_spawn.get_player_spawn_pos(player)
	if not pos then
		-- Let the engine handle its normal spawn search; never set a nil or
		-- fabricated position. The void recovery callback handles old saves.
		return false
	end
	local custom_spawn = true
	if (not is_psp) and pos == start_pos then
		-- We here if we have neither player's nor world's spawn point
		custom_spawn = false
	else
		player:set_pos(pos)
	end
	return custom_spawn
end

-- Respawn player at specified respawn position
core.register_on_respawnplayer(mcl_spawn.spawn)

core.register_privilege("setspawn", {
	description = S("Can set or remove spawn point via command"),
	give_to_singleplayer = false
})

core.register_chatcommand("spawnpoint", {
	description = S("Sets the spawn point for a player."),
	params = S("[<player>] [<x> <y> <z>]"),
	privs = {setspawn = true},
	func = function(name, param)
		-- Try different patterns
		local target_name
		local pos = {}
		while true do
			-- Input has no parameters:
			if param == "" then
				target_name = name
				break
			end

			-- Input has all parameters:
			target_name, pos.x, pos.y, pos.z = string.match(param, "^(%S+) +(-?%d+%.?%d*)[, ] *(-?%d+%.?%d*)[, ] *(-?%d+%.?%d*)$")
			if target_name and pos.x and pos.y and pos.z then break end

			-- Input has position but no player name:
			target_name = name
			pos.x, pos.y, pos.z = string.match(param, "^(-?%d+%.?%d*)[, ] *(-?%d+%.?%d*)[, ] *(-?%d+%.?%d*)$")
			if pos.x and pos.y and pos.z then break end

			-- Input has player name but no position:
			target_name = string.match(param, "^(%S+)$")
			if target_name then break end

			-- Invalid input
			return false, S("Invalid parameters (see /help spawnpoint)")
		end

		if not core.check_player_privs(name, {server = true}) and target_name ~= name then
			return false, S("You need the 'server' privilege in order to set spawn point for somebody else!")
		end

		local target = core.get_player_by_name(target_name)
		if not target then
			return false, S("Invalid target player")
		end

		if pos.x and pos.y and pos.z then
			pos.x, pos.y, pos.z = tonumber(pos.x), tonumber(pos.y), tonumber(pos.z)
		else
			-- Position is not specified, use command executor's position
			pos = core.get_player_by_name(name):get_pos()
		end

		if mcl_worlds.is_in_void(pos) then
			return false, S("Invalid respawn position")
		end

		mcl_spawn.set_player_spawn_pos(target, pos, false, true)
		return true, S("Set respawn point for @1 to @2", target_name, core.pos_to_string(pos, 1))
	end
})

core.register_chatcommand("clearspawn", {
	description = S("Resets the spawn point for a player."),
	params = S("[<player>]"),
	privs = {setspawn = true},
	func = function(name, param)
		-- Try different patterns
		local target_name
		while true do
			-- Input has no parameters:
			if param == "" then
				target_name = name
				break
			end

			-- Input has player name:
			target_name = string.match(param, "^(%S+)$")
			if target_name then break end

			-- Invalid input
			return false, S("Invalid parameters (see /help clearspawn)")
		end

		if not core.check_player_privs(name, {server = true}) and target_name ~= name then
			return false, S("You need the 'server' privilege in order to reset spawn point for somebody else!")
		end

		local target = core.get_player_by_name(target_name)
		if not target then
			return false, S("Invalid target player")
		end

		mcl_spawn.set_player_spawn_pos(target, nil, false, true)
		return true, S("Cleared respawn point for @1", target_name)
	end
})

core.register_chatcommand("setworldspawn", {
	description = S("Sets the default spawn point for all players, works only in the Overworld."),
	params = S("[<x> <y> <z>]"),
	privs = {setspawn = true, server = true},
	func = function(name, param)
		-- Try different patterns
		local pos = {}
		while true do
			-- Input has no parameters:
			if param == "" then break end

			-- Input has position:
			pos.x, pos.y, pos.z = string.match(param, "^(-?%d+%.?%d*)[, ] *(-?%d+%.?%d*)[, ] *(-?%d+%.?%d*)$")
			if pos.x and pos.y and pos.z then break end

			-- Invalid input
			return false, S("Invalid parameters (see /help setworldspawn)")
		end

		if pos.x and pos.y and pos.z then
			pos.x, pos.y, pos.z = tonumber(pos.x), tonumber(pos.y), tonumber(pos.z)
		else
			-- Position is not specified, use command executor's position
			pos = core.get_player_by_name(name):get_pos()
		end

		if mcl_worlds.is_in_void(pos) or mcl_worlds.pos_to_dimension(pos) ~= "overworld" then
			return false, S("Invalid world spawn position")
		end

		mcl_spawn.set_world_spawn_pos(pos, true)
		return true, S("Set world spawn point to @1", core.pos_to_string(pos, 1))
	end
})
