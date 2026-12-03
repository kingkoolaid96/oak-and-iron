local S = minetest.get_translator(minetest.get_current_modname())
--local enable_damage = minetest.settings:get_bool("enable_damage")

local pos_to_dim = mcl_worlds.pos_to_dimension
local dim_change = mcl_worlds.dimension_change
local is_in_void = mcl_worlds.is_in_void
local get_spawn_pos = mcl_spawn.get_player_spawn_pos
local get_world_spawn_pos = mcl_spawn.get_world_spawn_pos
local get_safe_void_spawn_pos = mcl_spawn.get_safe_void_spawn_pos
local send_chat = minetest.chat_send_player
local get_connected = minetest.get_connected_players

local function get_safe_spawn_pos(player)
	local pos = get_safe_void_spawn_pos(get_spawn_pos(player), get_world_spawn_pos())
	local name = player:get_player_name()
	if mcl_spawn.is_safe_surface_spawn(pos, name) then return pos end
	return mcl_spawn.find_safe_surface_spawn(nil, name)
end

-- Keep old saves intact while the engine generates a checked rescue point.
-- Never hold a PlayerRef across an asynchronous emerge callback.
local recovering = {}
local function recover_player(player)
	local name = player:get_player_name()
	if recovering[name] then return end
	local function relocate(target, pos)
		target:set_pos(pos)
		dim_change(target, pos_to_dim(pos))
		send_chat(name, S("The void is off-limits to you!"))
	end
	local pos = get_safe_spawn_pos(player)
	if pos then
		relocate(player, pos)
		return
	end
	local state = {candidates = mcl_spawn.get_surface_spawn_candidates(), index = 0}
	recovering[name] = state
	local function next_candidate()
		if recovering[name] ~= state then return end
		local target = minetest.get_player_by_name(name)
		if not target or not target:get_pos() or not is_in_void(target:get_pos()) then
			recovering[name] = nil
			return
		end
		state.index = state.index + 1
		local candidate = state.candidates[state.index]
		if not candidate then
			-- No verified location; keep the player safe, and let an admin
			-- set a valid spawn or teleport them rather than lose inventory.
			minetest.log("error", "[mcl_void_damage] No safe Overworld spawn for " .. name)
			state.retry_at = minetest.get_gametime() + 30
			return
		end
		minetest.emerge_area(vector.offset(candidate, -1, -5, -1),
			vector.offset(candidate, 1, 5, 1), function(_, _, remaining)
				if remaining ~= 0 then return end
				minetest.after(0, function()
					if recovering[name] ~= state then return end
					local current = minetest.get_player_by_name(name)
					if not current or not current:get_pos() or not is_in_void(current:get_pos()) then
						recovering[name] = nil
						return
					end
					local safe = mcl_spawn.find_safe_surface_spawn({candidate}, name)
					if safe then
						recovering[name] = nil
						relocate(current, safe)
					else
						next_candidate()
					end
				end)
			end)
	end
	next_candidate()
end

minetest.register_on_leaveplayer(function(player)
	recovering[player:get_player_name()] = nil
end)

local voidtimer = 0
local VOID_DAMAGE_FREQ = 0.5
local VOID_DAMAGE = 4

-- Remove entities that fall too deep into the void
minetest.register_on_mods_loaded(function()
	-- We do this by overwriting on_step of all entities
	for entitystring, def in pairs(minetest.registered_entities) do
		local on_step_old = def.on_step
		if not on_step_old then
			on_step_old = function() end
		end
		local on_step = function(self, dtime, moveresult)
			on_step_old(self, dtime, moveresult)
			local obj = self.object
			local pos = obj:get_pos()
			-- Old on_step function might have deleted object,
			-- so we delete it
			if not pos then
				return
			end

			if not self._void_timer then
				self._void_timer = 0
			end
			self._void_timer = self._void_timer + dtime
			if self._void_timer <= VOID_DAMAGE_FREQ then
				return
			end
			self._void_timer = 0

			local _, void_deadly = is_in_void(pos)
			if void_deadly then
				obj:remove()
				return
			end
		end
		def.on_step = on_step
		minetest.register_entity(":"..entitystring, def)
	end
end)

-- Move players out of removed dimension layers when loading an existing world.
minetest.register_on_joinplayer(function(player)
	local name = player:get_player_name()
	minetest.after(0, function()
		local current = minetest.get_player_by_name(name)
		if current and current:get_pos() and is_in_void(current:get_pos()) then
			recover_player(current)
		end
	end)
end)

-- Hurt players or teleport them back to spawn if they are too deep in the void
minetest.register_globalstep(function(dtime)
	voidtimer = voidtimer + dtime
	if voidtimer > VOID_DAMAGE_FREQ then
		voidtimer = 0
		local enable_damage = minetest.settings:get_bool("enable_damage")
		local players = get_connected()
		for p=1, #players do
			local player = players[p]
			local pos = player:get_pos()
			local in_void, void_deadly = is_in_void(pos)
			local name = player:get_player_name()
			local state = recovering[name]
			if not in_void then
				recovering[name] = nil
			elseif state then
				-- An exhausted search is retried at a bounded rate. This
				-- also lets a corrected world spawn take effect.
				if state.retry_at and minetest.get_gametime() >= state.retry_at then
					recovering[name] = nil
					recover_player(player)
				end
			elseif void_deadly then
				local immortal_val = player:get_armor_groups().immortal
				local is_immortal = false
				if immortal_val and immortal_val > 0 then
					is_immortal = true
				end
				if is_immortal or not enable_damage then
					-- If damage is disabled, we can't kill players.
					-- So we just teleport the player back to spawn.
					recover_player(player)
				elseif enable_damage and not is_immortal then
					-- Damage enabled, not immortal: Deal void damage (4 HP / 0.5 seconds)
					if player:get_hp() > 0 then
						mcl_util.deal_damage(player, VOID_DAMAGE, {type = "out_of_world"})
					end
				end
			end
		end
	end
end)
