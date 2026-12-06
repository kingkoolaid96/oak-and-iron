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

vl_unittests.test_final("mining: ore grading preserves quantities and metadata", function()
	local stack = ItemStack("mcl_raw_ores:raw_iron 7")
	stack:get_meta():set_string("test:other", "retained")
	local ctx = { output = "mcl_raw_ores:raw_iron", level = 50, quality = 42 }
	assert(not mining.get_ore_quality(stack))
	mining.grade_drop(stack, ctx, false)
	assert(stack:get_name() == ctx.output and stack:get_count() == 7)
	assert(stack:get_meta():get_string("test:other") == "retained")
	assert(mining.get_ore_quality(stack) == 42)
	assert(stack:get_meta():get_string("description"):find("Quality: 42/100", 1, true))
	assert(mining.get_ore_quality(ItemStack(stack:to_string())) == 42)
	local split = stack:take_item(2)
	assert(split:get_count() == 2 and mining.get_ore_quality(split) == 42)
	assert(stack:get_count() == 5 and mining.get_ore_quality(stack) == 42)
	local silk = ItemStack("mcl_core:stone_with_iron")
	mining.grade_drop(silk, ctx, true)
	assert(silk:get_meta():get_int("oak_quality:value") == 0)
	local wrong = ItemStack("mcl_raw_ores:raw_gold")
	mining.grade_drop(wrong, ctx, false)
	assert(not mining.get_ore_quality(wrong))
	mining.grade_drop(wrong, nil, false)
	assert(not mining.get_ore_quality(wrong))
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

vl_unittests.test("mining: randomized quality bounds and progression", function()
	local range, roll = mining.quality_range, mining.roll_quality
	local low, high = range(50, 4)
	assert(low == 46 and high == 66)
	assert(roll(50, 4, function(a) return a end) == low)
	assert(roll(50, 4, function(_, b) return b end) == high)
	local calls = 0
	assert(roll(50, 4, function(a, b)
		calls = calls + 1
		return calls == 1 and a or b
	end) == 56 and calls == 2)
	for tier = 1, 5 do
		local last_low, last_high = 0, 0
		for level = 1, 100 do
			local a, b = range(level, tier)
			assert(a >= 1 and b <= 100 and a <= b)
			assert(a >= last_low and b >= last_high)
			local q = roll(level, tier)
			assert(q >= a and q <= b and q % 1 == 0)
			last_low, last_high = a, b
		end
	end
	local wood_low, wood_high = range(50, 1)
	local diamond_low, diamond_high = range(50, 5)
	assert(wood_low < diamond_low and wood_high < diamond_high)
end)

local function graded(name, count, q)
	local stack = ItemStack(name .. " " .. count)
	return mining.grade_drop(stack, {output = name, quality = q}, false)
end

vl_unittests.test_final("mining: weighted mixing conserves count and never creates quality", function()
	local name = "mcl_raw_ores:raw_iron"
	local a, b = graded(name, 20, 30), graded(name, 10, 60)
	local combined, remainder, moved = mining.mix_stacks(a, b)
	assert(combined and remainder:is_empty() and moved == 10)
	assert(combined:get_count() == 30 and mining.get_ore_quality(combined) == 40)
	assert(a:get_count() == 20 and b:get_count() == 10)
	assert(mining.get_ore_quality(a) == 30 and mining.get_ore_quality(b) == 60)
	local fraction = mining.mix_stacks(graded(name, 2, 30), graded(name, 1, 31))
	assert(mining.get_ore_quality(fraction) == 30.33)
	assert(mining.get_ore_quality(ItemStack(fraction:to_string())) == 30.33)
	assert(fraction:get_meta():get_string("description"):find("Quality: 30.33/100", 1, true))
	assert(mining.get_ore_quality(fraction:take_item(1)) == 30.33)
	assert(mining.get_ore_quality(fraction) == 30.33)
end)

vl_unittests.test_final("mining: partial blending and incompatible stacks", function()
	local name = "mcl_raw_ores:raw_iron"
	local limit = ItemStack(name):get_stack_max()
	local a, b = graded(name, limit - 1, 20), graded(name, 5, 80)
	local mixed, remainder, moved = mining.mix_stacks(a, b)
	assert(mixed:get_count() == limit and remainder:get_count() == 4 and moved == 1)
	assert(mining.get_ore_quality(remainder) == 80)
	assert(mining.get_ore_quality(mixed) * limit <= 20 * (limit - 1) + 80 + 0.000001)
	assert(not mining.mix_stacks(mixed, remainder))
	assert(not mining.mix_stacks(a, graded("mcl_raw_ores:raw_gold", 5, 80)))
	assert(not mining.mix_stacks(a, ItemStack(name .. " 5")))
	b:get_meta():set_string("test:extra", "different")
	assert(not mining.mix_stacks(a, b))
	a:get_meta():set_string("test:extra", "different")
	local compatible = mining.mix_stacks(a, b)
	assert(compatible and compatible:get_meta():get_string("test:extra") == "different")
end)

vl_unittests.test_final("mining: inventory mixing only mutates valid selected slots", function()
	local name = "mcl_raw_ores:raw_iron"
	local list = {graded(name, 10, 60), graded(name, 20, 30), ItemStack("mcl_core:stone")}
	local writes = 0
	local inv = {
		get_list = function(_, key) assert(key == "main"); return list end,
		set_list = function(_, key, value) assert(key == "main"); list = value; writes = writes + 1 end,
	}
	assert(not mining.mix_inventory(inv, 1, 1))
	assert(not mining.mix_inventory(inv, 1, 4))
	assert(not mining.mix_inventory(inv, 1, 3))
	assert(not mining.mix_inventory(inv, 0, 2))
	assert(writes == 0)
	assert(mining.mix_inventory(inv, 1, 2))
	assert(writes == 1 and list[1]:is_empty())
	assert(list[2]:get_count() == 30 and mining.get_ore_quality(list[2]) == 40)
	assert(list[3]:get_name() == "mcl_core:stone")
end)
