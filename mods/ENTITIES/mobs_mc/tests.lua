local t = vl_unittests

t.test_final("removed dimension mobs and eggs are absent", function()
	for _, mob in ipairs({
		"enderdragon", "wither", "shulker", "endermite", "elemental_fire", "blaze",
		"ghast", "hoglin", "zoglin", "piglin", "piglin_brute", "zombified_piglin",
		"strider", "magma_cube_big", "magma_cube_small", "magma_cube_tiny", "witherskeleton",
	}) do
		local name = "mobs_mc:" .. mob
		assert(not core.registered_entities[name], name .. ": registered entity")
		assert(not core.registered_items[name], name .. ": registered egg")
	end
	assert(not core.registered_items["mcl_throwing:ender_pearl"])
	assert(not core.registered_entities["mcl_throwing:ender_pearl_entity"])
end)

t.test("ordinary Overworld creatures remain available", function()
	for _, mob in ipairs({"pig", "witch", "rover", "slime_big", "slime_small", "slime_tiny"}) do
		assert(core.registered_entities["mobs_mc:" .. mob], mob)
	end
	local pig = core.registered_entities["mobs_mc:pig"]
	assert(not pig.on_lightning_strike)
	for _, mob in ipairs({"witch", "rover"}) do
		for _, drop in ipairs(core.registered_entities["mobs_mc:" .. mob].drops or {}) do
			assert(not drop.name:match("^mcl_nether:") and not drop.name:match("^mcl_end:")
				and not drop.name:match("^mcl_blackstone:") and not drop.name:match("^mcl_crimson:"), drop.name)
		end
	end
end)
