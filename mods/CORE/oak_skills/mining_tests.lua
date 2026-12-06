-- SPDX-License-Identifier: GPL-3.0-or-later
local mining = oak_mining

vl_unittests.test("mining: speed curve and scope", function()
	assert(mining.speed_multiplier(1) == 1)
	assert(mining.speed_multiplier(100) == 2)
	assert(mining.speed_multiplier(50) > 1 and mining.speed_multiplier(50) < 2)
	local caps = {
		full_punch_interval = 0.8, damage_groups = { fleshy = 4 },
		groupcaps = {
			pickaxey_dig_iron = { times = { [1] = 3, [2] = 0 }, uses = 251, maxlevel = 0 },
			axey_dig = { times = { [1] = 4 }, uses = 20, maxlevel = 0 },
		},
	}
	mining.apply_speed(caps, 1)
	assert(caps.groupcaps.pickaxey_dig_iron.times[1] == 3)
	mining.apply_speed(caps, 100)
	local pick = caps.groupcaps.pickaxey_dig_iron
	assert(pick.times[1] == 1.5 and pick.times[2] == 0)
	assert(pick.uses == 251 and pick.maxlevel == 0)
	assert(caps.groupcaps.axey_dig.times[1] == 4 and caps.groupcaps.axey_dig.uses == 20)
	assert(caps.full_punch_interval == 0.8 and caps.damage_groups.fleshy == 4)
end)

vl_unittests.test_final("mining: eligible natural nodes and harvest tiers", function()
	local q = mining.qualifying_difficulty
	assert(q("mcl_core:stone", "mcl_tools:pick_wood", false, false, false) == 10)
	assert(q("mcl_core:stone_with_iron", "mcl_tools:pick_stone", false, false, false) == 35)
	assert(q("mcl_copper:stone_with_copper", "mcl_tools:pick_stone", false, false, false) == 20)
	assert(q("mcl_deepslate:deepslate_with_diamond", "mcl_tools:pick_iron", false, false, false) == 90)
	assert(q("mcl_core:stone_with_redstone_lit", "mcl_tools:pick_iron", false, false, false) == 50)
	assert(not q("mcl_core:stone_with_iron", "mcl_tools:pick_wood", false, false, false))
	assert(not q("mcl_core:stone", "mcl_tools:axe_iron", false, false, false))
	assert(not q("mcl_core:stonebrick", "mcl_tools:pick_iron", false, false, false))
	assert(not q("mcl_core:stone", "mcl_tools:pick_iron", true, false, false))
	assert(not q("mcl_core:stone", "mcl_tools:pick_iron", false, true, false))
	assert(not q("mcl_core:stone", "mcl_tools:pick_iron", false, false, true))
end)

vl_unittests.test_final("mining: real Luanti pickaxe dig params keep wear", function()
	local tool = ItemStack("mcl_tools:pick_iron")
	local caps = tool:get_tool_capabilities()
	local groups = core.registered_nodes["mcl_core:stone_with_iron"].groups
	local baseline = core.get_dig_params(groups, caps, tool:get_wear())
	local boosted = core.get_dig_params(groups, mining.apply_speed(caps, 100), tool:get_wear())
	assert(baseline.diggable and boosted.diggable and baseline.time > 0)
	assert(math.abs(boosted.time * 2 - baseline.time) < 0.00001)
	assert(boosted.wear == baseline.wear)
end)

vl_unittests.test_final("mining: actual stack cache is removable", function()
	local pick = ItemStack("mcl_tools:pick_iron")
	mining.set_cached_speed_level(pick, 75)
	assert(mining.cached_speed_level(pick) == 75)
	mining.set_cached_speed_level(pick, 0)
	assert(mining.cached_speed_level(pick) == 0)
	assert(pick:get_meta():get_string("oak_mining:speed_level") == "")
end)
