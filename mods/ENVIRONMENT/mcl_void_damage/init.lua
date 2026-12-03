local is_in_void = mcl_worlds.is_in_void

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

-- The void is a lethal world boundary, not a route to a rescue teleport.
-- Invulnerable players are exempt in accordance with their game mode.
minetest.register_globalstep(function(dtime)
	voidtimer = voidtimer + dtime
	if voidtimer < VOID_DAMAGE_FREQ then return end
	voidtimer = 0
	if not minetest.settings:get_bool("enable_damage", true) then return end
	for _, player in ipairs(minetest.get_connected_players()) do
		local pos = player:get_pos()
		local immortal = (player:get_armor_groups().immortal or 0) > 0
		if pos and not immortal and player:get_hp() > 0 then
			local _, deadly = is_in_void(pos)
			if deadly then
				mcl_util.deal_damage(player, VOID_DAMAGE, {type = "out_of_world"})
			end
		end
	end
end)
