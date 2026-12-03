local t = vl_unittests

t.test("Ender Dragon entity is not registered", function()
	t.assert_equal(minetest.registered_entities["mobs_mc:enderdragon"], nil)
end)

t.test("shulkers remain registered, but legacy spawn eggs and shell drops are inert", function()
	local shulker = minetest.registered_entities["mobs_mc:shulker"]
	local egg = minetest.registered_items["mobs_mc:shulker"]
	t.assert_equal(shulker ~= nil, true)
	t.assert_equal(egg ~= nil, true)
	t.assert_equal(egg.groups.not_in_creative_inventory, 1)
	t.assert_equal(egg.on_place, nil)
	t.assert_equal(#(shulker.drops or {}), 0)
end)

t.test("Wither entity is not registered", function()
	t.assert_equal(minetest.registered_entities["mobs_mc:wither"], nil)
end)

t.test("legacy ghasts do not award the removed fireball achievement", function()
	local ghast = minetest.registered_entities["mobs_mc:ghast"]
	t.assert_equal(ghast ~= nil, true)
	t.assert_equal(ghast.on_die, nil)
end)

t.test("Overworld witches do not drop Nether-exclusive glowstone dust", function()
	local witch = minetest.registered_entities["mobs_mc:witch"]
	t.assert_equal(witch ~= nil, true)
	for _, drop in ipairs(witch.drops or {}) do
		t.assert_equal(drop.name == "mcl_nether:glowstone_dust", false)
	end
end)

t.test("Nether-exclusive mob entities remain registered for old worlds", function()
	for _, name in ipairs({
		"mobs_mc:elemental_fire", "mobs_mc:ghast", "mobs_mc:hoglin", "mobs_mc:zoglin",
		"mobs_mc:piglin", "mobs_mc:zombified_piglin", "mobs_mc:strider",
		"mobs_mc:magma_cube_big", "mobs_mc:witherskeleton",
	}) do
		t.assert_equal(minetest.registered_entities[name] ~= nil, true, name)
	end
end)

t.test("Nether-exclusive mobs have no spawn eggs", function()
	for _, name in ipairs({
		"mobs_mc:elemental_fire", "mobs_mc:ghast", "mobs_mc:hoglin", "mobs_mc:piglin",
		"mobs_mc:piglin_brute", "mobs_mc:zombified_piglin", "mobs_mc:strider",
		"mobs_mc:magma_cube_big", "mobs_mc:witherskeleton",
	}) do
		t.assert_equal(minetest.registered_items[name], nil, name)
	end
end)

t.test("Overworld pigs do not convert into Nether-exclusive zombified piglins", function()
	local pig = minetest.registered_entities["mobs_mc:pig"]
	t.assert_equal(pig ~= nil, true)
	t.assert_equal(pig.on_lightning_strike, nil)
end)

t.test("legacy Endermite spawn egg is retained but inert and hidden", function()
	local endermite = minetest.registered_entities["mobs_mc:endermite"]
	local egg = minetest.registered_items["mobs_mc:endermite"]
	t.assert_equal(endermite ~= nil, true)
	t.assert_equal(egg ~= nil, true)
	t.assert_equal(egg.groups.spawn_egg, 1)
	t.assert_equal(egg.groups.not_in_creative_inventory, 1)
	t.assert_equal(egg.on_place, nil)
end)

t.test("Ender Pearls are hidden, unusable, and legacy projectiles are discarded", function()
	local item = minetest.registered_items["mcl_throwing:ender_pearl"]
	if not item then
		return
	end
	t.assert_equal(item.groups.not_in_creative_inventory, 1)
	t.assert_equal(item.on_use, nil)
	t.assert_equal(minetest.get_all_craft_recipes("mcl_throwing:ender_pearl"), nil)

	local projectile = minetest.registered_entities["mcl_throwing:ender_pearl_entity"]
	t.assert_equal(projectile ~= nil, true)
	local removed = false
	projectile.on_activate({object = {remove = function() removed = true end}}, "", 0)
	t.assert_equal(removed, true)

	local rover = mcl_mobs.registered_mobs["mobs_mc:rover"]
	for _, drop in ipairs(rover.drops or {}) do
		t.assert_equal(drop.name == "mcl_throwing:ender_pearl", false)
	end
end)

t.test("legacy Nether mobs cannot drop Nether-exclusive progression items", function()
	local blocked_drops = {
		["mcl_mobitems:flaming_rod"] = true,
		["mcl_mobitems:ghast_tear"] = true,
		["mcl_mobitems:magma_cream"] = true,
		["mcl_heads:wither_skeleton"] = true,
	}
	for _, mobname in ipairs({
		"mobs_mc:elemental_fire", "mobs_mc:ghast", "mobs_mc:magma_cube_big",
		"mobs_mc:magma_cube_small", "mobs_mc:magma_cube_tiny", "mobs_mc:witherskeleton",
	}) do
		local def = minetest.registered_entities[mobname]
		for _, drop in ipairs(def.drops or {}) do
			t.assert_equal(blocked_drops[drop.name] == true, false, mobname .. " drops " .. drop.name)
		end
	end
end)
