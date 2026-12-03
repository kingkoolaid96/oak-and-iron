local S = minetest.get_translator(minetest.get_current_modname())

mcl_walls.register_wall("mcl_walls:cobble", S("Cobblestone Wall"), "mcl_core:cobble", {"mcl_walls_cobble_wall_top.png", "default_cobble.png", "mcl_walls_cobble_wall_side.png"})
mcl_walls.register_wall("mcl_walls:mossycobble", S("Mossy Cobblestone Wall"), "mcl_core:mossycobble", {"mcl_walls_cobble_mossy_wall_top.png", "default_mossycobble.png", "mcl_walls_cobble_mossy_wall_side.png"})
mcl_walls.register_wall("mcl_walls:andesite", S("Andesite Wall"), "mcl_core:andesite")
mcl_walls.register_wall("mcl_walls:granite", S("Granite Wall"), "mcl_core:granite")
mcl_walls.register_wall("mcl_walls:diorite", S("Diorite Wall"), "mcl_core:diorite")
mcl_walls.register_wall("mcl_walls:brick", S("Brick Wall"), "mcl_core:brick_block")
mcl_walls.register_wall("mcl_walls:sandstone", S("Sandstone Wall"), "mcl_core:sandstone")
mcl_walls.register_wall("mcl_walls:redsandstone", S("Red Sandstone Wall"), "mcl_core:redsandstone")
mcl_walls.register_wall("mcl_walls:stonebrick", S("Stone Brick Wall"), "mcl_core:stonebrick")
mcl_walls.register_wall("mcl_walls:stonebrickmossy", S("Mossy Stone Brick Wall"), "mcl_core:stonebrickmossy")
mcl_walls.register_wall("mcl_walls:prismarine", S("Prismarine Wall"), "mcl_ocean:prismarine")
mcl_walls.register_wall("mcl_walls:endbricks", S("End Stone Brick Wall"), "mcl_end:end_bricks")

local end_wall_name = "mcl_walls:endbricks"
local end_wall_def = minetest.registered_nodes[end_wall_name]
local end_wall_groups = table.copy(end_wall_def.groups or {})
end_wall_groups.not_in_creative_inventory = 1
minetest.override_item(end_wall_name, {groups = end_wall_groups, drop = ""})
minetest.clear_craft({output = end_wall_name})
for input, outputs in pairs(mcl_stonecutter.registered_recipes) do
	if input == "mcl_end:end_bricks" then
		mcl_stonecutter.registered_recipes[input] = nil
	else
		outputs[end_wall_name] = nil
	end
end

if vl_unittests and vl_unittests.enabled then
	vl_unittests.test("End Stone Brick Wall remains registered but unavailable", function()
		local name = "mcl_walls:endbricks"
		local def = minetest.registered_nodes[name]
		vl_unittests.assert_equal(def ~= nil, true, name)
		vl_unittests.assert_equal(def.groups.not_in_creative_inventory, 1, name)
		vl_unittests.assert_equal(def.drop, "", name)
		vl_unittests.assert_equal(minetest.get_all_craft_recipes(name), nil, name)
		vl_unittests.assert_equal(mcl_stonecutter.registered_recipes["mcl_end:end_bricks"], nil)
	end)
end

mcl_walls.register_wall("mcl_walls:netherbrick", S("Nether Brick Wall"), "mcl_nether:nether_brick")
mcl_walls.register_wall("mcl_walls:rednetherbrick", S("Red Nether Brick Wall"), "mcl_nether:red_nether_brick")
mcl_walls.register_wall("mcl_walls:mudbrick", S("Mud Brick Wall"), "mcl_mud:mud_bricks")
