mcl_worlds = {}

local get_connected_players = minetest.get_connected_players

-- For a given position, returns whether it is in the void and whether that void is deadly.
function mcl_worlds.is_in_void(pos)
	local void = pos.y < mcl_vars.mg_overworld_min
	local void_deadly = void and pos.y < mcl_vars.mg_overworld_min - 64
	return void, void_deadly
end

-- Returns the Overworld layer and dimension, or nil and "void" below it.
function mcl_worlds.y_to_layer(y)
	if y >= mcl_vars.mg_overworld_min then
		return y - mcl_vars.mg_overworld_min, "overworld", 0
	end
	return nil, "void", 3
end

local y_to_layer = mcl_worlds.y_to_layer

-- Takes a position and returns its dimension.
function mcl_worlds.pos_to_dimension(pos)
	local _, dim, dim_id = y_to_layer(pos.y)
	return dim, dim_id
end

local pos_to_dimension = mcl_worlds.pos_to_dimension

-- Convert an Overworld layer to a Y coordinate. Other dimensions were removed.
function mcl_worlds.layer_to_y(layer, mc_dimension)
	if mc_dimension == nil or mc_dimension == "overworld" then
		return layer + mcl_vars.mg_overworld_min
	end
end

-- Takes a position and returns true if this position can have weather
function mcl_worlds.has_weather(pos)
	-- Weather in the Overworld and the high part of the void below
	return pos.y <= mcl_vars.mg_overworld_max and pos.y >= mcl_vars.mg_overworld_min - 64
end

-- Nether dust no longer occurs; retained as a compatibility API for dependent mods.
function mcl_worlds.has_dust(_pos)
	return false
end

-- Takes a position (pos) and returns true if compasses are working here
function mcl_worlds.compass_works(pos)
	local _, dim = mcl_worlds.y_to_layer(pos.y)
	if dim == "void" then
		return pos.y <= mcl_vars.mg_overworld_max and pos.y >= mcl_vars.mg_overworld_min - 64
	end
	return true
end

-- Takes a position (pos) and returns true if clocks are working here
mcl_worlds.clock_works = mcl_worlds.compass_works

--------------- CALLBACKS ------------------
mcl_worlds.registered_on_dimension_change = {}

-- Register a callback function func(player, dimension).
-- It will be called whenever a player changes between dimensions.
-- The void counts as dimension.
-- * player: The player who changed the dimension
-- * dimension: The new dimension of the player ("overworld" or "void").
function mcl_worlds.register_on_dimension_change(func)
	table.insert(mcl_worlds.registered_on_dimension_change, func)
end

-- Playername-indexed table containig the name of the last known dimension the
-- player was in.
local last_dimension = {}

-- Notifies this mod about a dimension change of a player.
-- * player: Player who changed the dimension
-- * dimension: New dimension ("overworld" or "void")
function mcl_worlds.dimension_change(player, dimension)
	local playername = player:get_player_name()
	for i=1, #mcl_worlds.registered_on_dimension_change do
		mcl_worlds.registered_on_dimension_change[i](player, dimension, last_dimension[playername])
	end
	last_dimension[playername] = dimension
end

local dimension_change = mcl_worlds.dimension_change

----------------------- INTERNAL STUFF ----------------------

-- Update the dimension callbacks every DIM_UPDATE seconds
local DIM_UPDATE = 1
local dimtimer = 0

minetest.register_on_joinplayer(function(player)
	last_dimension[player:get_player_name()] = pos_to_dimension(player:get_pos())
end)

minetest.register_on_leaveplayer(function(player)
	last_dimension[player:get_player_name()] = nil
end)

minetest.register_globalstep(function(dtime)
	-- regular updates based on iterval
	dimtimer = dimtimer + dtime;
	if dimtimer >= DIM_UPDATE then
		local players = get_connected_players()
		for p = 1, #players do
			local dim = pos_to_dimension(players[p]:get_pos())
			local name = players[p]:get_player_name()
			if dim ~= last_dimension[name] then
				dimension_change(players[p], dim)
			end
		end
		dimtimer = 0
	end
end)

function mcl_worlds.get_cloud_parameters()
	if minetest.get_mapgen_setting("mg_name") == "valleys" then
		return {
			height = 384, --valleys has a much higher average elevation thus often "normal" landscape ends up in the clouds
			speed = {x=-2, z=0},
			thickness=5,
			color="#FFF0FEF",
			ambient = "#201060",
		}
	else
		-- MC-style clouds: Layer 127, thickness 4, fly to the “West”
		return {
			height = mcl_worlds.layer_to_y(127),
			speed = {x=-2, z=0},
			thickness = 4,
			color = "#FFF0FEF",
		}
	end
end

if vl_unittests.enabled then
	dofile(minetest.get_modpath(minetest.get_current_modname()) .. "/tests.lua")
end
