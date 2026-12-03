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

-- Cross-mod derived recipes are removed by the late load safeguard; the
-- test runner executes before on_mods_loaded callbacks, so those are verified
-- by the runtime callback order and static integration checks instead.
