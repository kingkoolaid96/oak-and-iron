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
				t.assert_equal(def._mcl_shears_drop, false, name)
				t.assert_equal(def._vl_crushing_drop, false, name)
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

t.test_final("restored Overworld recipes are available without legacy ingredients", function()
	for _, name in ipairs({
		"mcl_core:granite", "mcl_core:diorite", "mcl_comparators:comparator_off_comp",
		"mesecons_lightstone:lightstone_off", "mesecons_solarpanel:solar_panel_off",
		"mcl_observers:observer_off", "mcl_compass:lodestone",
	}) do
		local recipes = minetest.get_all_craft_recipes(name)
		assert(recipes and #recipes > 0, name .. ": missing replacement recipe")
		for _, recipe in ipairs(recipes) do
			for _, item in pairs(recipe.items or {}) do
				assert(not item:match("^mcl_nether:"), name .. ": legacy ingredient " .. item)
			end
		end
	end
end)

t.test_final("legacy item policy handles aliases without blocking ordinary resources", function()
	for _, name in ipairs({"mcl_nether:quartz", "mcl_end:ender_eye", "mcl_mobitems:blaze_powder",
		"mcl_chests:ender_chest_small", "mcl_tools:pick_netherite", "mcl_potions:healing_lingering",
		"mcl_potions:healing_arrow", "mcl_portals:portal_end"}) do
		assert(mcl_vars.is_legacy_dimension_item(name), name)
	end
	for _, name in ipairs({"mcl_core:iron_ingot", "mcl_core:charcoal_lump", "mcl_mushrooms:mushroom_brown",
		"mcl_potions:awkward", "mcl_potions:healing", "mcl_potions:healing_splash", "group:wood"}) do
		assert(not mcl_vars.is_legacy_dimension_item(name), name)
	end
end)
