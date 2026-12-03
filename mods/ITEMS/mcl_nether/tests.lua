local t = vl_unittests

local function is_restricted(name)
	return name:sub(1, #"mcl_nether:") == "mcl_nether:"
end

t.test("Nether-exclusive registered items are hidden and non-dropping", function()
	for name, def in pairs(minetest.registered_items) do
		if is_restricted(name) then
			t.assert_equal(def.groups.not_in_creative_inventory, 1, name)
			if minetest.registered_nodes[name] then
				t.assert_equal(def.drop, "", name)
				t.assert_equal(def._mcl_silk_touch_drop, false, name)
				t.assert_equal(def._mcl_fortune_drop, false, name)
			end
		end
	end
end)

t.test("Nether-exclusive progression resources have no crafting recipes", function()
	for _, name in ipairs({
		"mcl_nether:netherite_scrap",
		"mcl_nether:netherite_ingot",
		"mcl_nether:quartz",
		"mcl_nether:nether_wart_item",
	}) do
		t.assert_equal(minetest.get_all_craft_recipes(name), nil, name)
	end
end)

t.test("Nether-exclusive Overworld items are hidden and uncraftable", function()
	local restricted_items = {
		"mcl_mobitems:warped_fungus_on_a_stick",
		"mcl_lanterns:soul_lantern_floor",
		"mcl_lanterns:soul_lantern_ceiling",
	}
	for _, name in ipairs(restricted_items) do
		local def = minetest.registered_items[name]
		t.assert_equal(def.groups.not_in_creative_inventory, 1, name)
		if minetest.registered_nodes[name] then
			t.assert_equal(def.drop, "", name)
		end
		t.assert_equal(minetest.get_all_craft_recipes(name), nil, name)
	end
end)

t.test("Nether quartz Overworld recipes are removed", function()
	for _, name in ipairs({
		"mcl_core:granite",
		"mcl_core:diorite",
		"mcl_comparators:comparator_off_comp",
		"mesecons_lightstone:lightstone_off",
	}) do
		t.assert_equal(minetest.get_all_craft_recipes(name), nil, name)
	end
end)

-- Cross-mod recipes are cleared again after every mod has registered. The
-- test runner executes before that late callback, so these assertions cover
-- only recipes available at test time, not the late sweep itself.
t.test("Existing solar panel and observer recipe removals remain", function()
	for _, name in ipairs({
		"mesecons_solarpanel:solar_panel_off",
		"mcl_observers:observer_off",
	}) do
		t.assert_equal(minetest.get_all_craft_recipes(name), nil, name)
	end
end)
