local t = vl_unittests

local legacy_nodes = {
	"mcl_end:end_stone",
	"mcl_end:end_bricks",
	"mcl_end:purpur_block",
	"mcl_end:purpur_pillar",
	"mcl_end:end_rod",
	"mcl_end:dragon_egg",
	"mcl_end:chorus_flower",
	"mcl_end:chorus_flower_dead",
	"mcl_end:chorus_plant",
}
for _, color in ipairs({"white", "grey", "silver", "black", "red", "yellow", "green", "cyan", "blue", "magenta", "orange", "purple", "brown", "pink", "lime", "lightblue"}) do
	table.insert(legacy_nodes, "mcl_end:end_rod_" .. color)
end
for _, name in ipairs(legacy_nodes) do
	t.test("legacy End node " .. name .. " is inert and hidden", function()
		local def = minetest.registered_nodes[name]
		t.assert_equal(def ~= nil, true)
		t.assert_equal(def.groups.not_in_creative_inventory, 1)
		t.assert_equal(def.drop, "")
	end)
end

local legacy_items = { "mcl_end:chorus_fruit", "mcl_end:chorus_fruit_popped" }
for _, name in ipairs(legacy_items) do
	t.test("legacy End item " .. name .. " is hidden", function()
		local def = minetest.registered_items[name]
		t.assert_equal(def ~= nil, true)
		t.assert_equal(def.groups.not_in_creative_inventory, 1)
	end)
end

t.test("End-exclusive recipes are unavailable", function()
	for _, name in ipairs({
		"mcl_end:end_bricks",
		"mcl_end:purpur_block",
		"mcl_end:purpur_pillar",
		"mcl_end:end_rod",
		"mcl_end:end_rod_white",
		"mcl_end:chorus_fruit_popped",
	}) do
		t.assert_equal(minetest.get_all_craft_recipes(name), nil)
	end
end)

t.test("legacy Ender Eye remains registered but hidden and unusable", function()
	local item = minetest.registered_items["mcl_end:ender_eye"]
	local entity = minetest.registered_entities["mcl_end:ender_eye"]
	t.assert_equal(item ~= nil, true)
	t.assert_equal(item.groups.not_in_creative_inventory, 1)
	t.assert_equal(item.on_use, nil)
	t.assert_equal(minetest.get_all_craft_recipes("mcl_end:ender_eye"), nil)
	t.assert_equal(entity ~= nil, true)
	t.assert_equal(entity.on_step, nil)
end)

t.test("legacy End Crystal remains registered but inert and uncraftable", function()
	local item = minetest.registered_items["mcl_end:crystal"]
	local entity = minetest.registered_entities["mcl_end:crystal"]
	local beam = minetest.registered_entities["mcl_end:crystal_beam"]
	t.assert_equal(item ~= nil, true)
	t.assert_equal(item.groups.not_in_creative_inventory, 1)
	t.assert_equal(item.on_place, nil)
	t.assert_equal(minetest.get_all_craft_recipes("mcl_end:crystal"), nil)
	t.assert_equal(entity ~= nil, true)
	t.assert_equal(entity.initial_properties.physical, false)
	t.assert_equal(entity.on_punch, nil)
	t.assert_equal(entity.on_activate, nil)
	t.assert_equal(beam ~= nil, true)
	t.assert_equal(beam.on_step, nil)
end)
