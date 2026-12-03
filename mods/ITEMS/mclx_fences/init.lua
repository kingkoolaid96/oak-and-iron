local S = minetest.get_translator(minetest.get_current_modname())

-- Red Nether Brick Fence

mcl_fences.register_fence_and_fence_gate(
	"red_nether_brick_fence",
	S("Red Nether Brick Fence"), S("Red Nether Brick Fence Gate"),
	"mcl_fences_fence_red_nether_brick.png",
	{pickaxey=1, deco_block=1, fence_nether_brick=1},
	minetest.registered_nodes["mcl_nether:red_nether_brick"]._mcl_hardness,
	minetest.registered_nodes["mcl_nether:red_nether_brick"]._mcl_blast_resistance,
	{"group:fence_nether_brick"},
	mcl_sounds.node_sound_stone_defaults(), "mcl_fences_nether_brick_fence_gate_open", "mcl_fences_nether_brick_fence_gate_close", 1, 1,
	"mcl_fences_fence_gate_red_nether_brick.png")

mcl_fences.register_fence_gate(
	"nether_brick_fence",
	S("Nether Brick Fence Gate"),
	"mcl_fences_fence_gate_nether_brick.png",
	{pickaxey=1, deco_block=1, fence_nether_brick=1},
	minetest.registered_nodes["mcl_nether:nether_brick"]._mcl_hardness,
	minetest.registered_nodes["mcl_nether:nether_brick"]._mcl_blast_resistance,
	mcl_sounds.node_sound_stone_defaults(), "mcl_fences_nether_brick_fence_gate_open", "mcl_fences_nether_brick_fence_gate_close", 1, 1)

-- Crafting

minetest.register_craft({
	output = "mclx_fences:red_nether_brick_fence 6",
	recipe = {
		{"mcl_nether:red_nether_brick", "mcl_nether:netherbrick", "mcl_nether:red_nether_brick"},
		{"mcl_nether:red_nether_brick", "mcl_nether:netherbrick", "mcl_nether:red_nether_brick"},
	}
})

minetest.register_craft({
	output = "mclx_fences:red_nether_brick_fence_gate",
	recipe = {
		{"mcl_nether:nether_wart_item", "mcl_nether:red_nether_brick", "mcl_nether:netherbrick"},
		{"mcl_nether:netherbrick", "mcl_nether:red_nether_brick", "mcl_nether:nether_wart_item"},
	}
})
minetest.register_craft({
	output = "mclx_fences:red_nether_brick_fence_gate",
	recipe = {
		{"mcl_nether:netherbrick", "mcl_nether:red_nether_brick", "mcl_nether:nether_wart_item"},
		{"mcl_nether:nether_wart_item", "mcl_nether:red_nether_brick", "mcl_nether:netherbrick"},
	}
})

minetest.register_craft({
	output = "mclx_fences:nether_brick_fence_gate 2",
	recipe = {
		{"mcl_nether:netherbrick", "mcl_nether:nether_brick", "mcl_nether:netherbrick"},
		{"mcl_nether:netherbrick", "mcl_nether:nether_brick", "mcl_nether:netherbrick"},
	}
})


-- Aliases for mcl_supplemental
minetest.register_alias("mcl_supplemental:red_nether_brick_fence", "mclx_fences:red_nether_brick_fence")

minetest.register_alias("mcl_supplemental:nether_brick_fence_gate", "mclx_fences:nether_brick_fence_gate")
minetest.register_alias("mcl_supplemental:nether_brick_fence_gate_open", "mclx_fences:nether_brick_fence_gate_open")

minetest.register_alias("mcl_supplemental:red_nether_brick_fence_gate", "mclx_fences:red_nether_brick_fence_gate")
minetest.register_alias("mcl_supplemental:red_nether_brick_fence_gate_open", "mclx_fences:red_nether_brick_fence_gate_open")

local legacy_nether_fences = {
	"mclx_fences:red_nether_brick_fence",
	"mclx_fences:red_nether_brick_fence_gate",
	"mclx_fences:red_nether_brick_fence_gate_open",
	"mclx_fences:nether_brick_fence_gate",
	"mclx_fences:nether_brick_fence_gate_open",
}
for _, name in ipairs(legacy_nether_fences) do
	local def = minetest.registered_nodes[name]
	local groups = table.copy(def.groups or {})
	groups.not_in_creative_inventory = 1
	minetest.override_item(name, {groups = groups, drop = ""})
	minetest.clear_craft({output = name})
end

if vl_unittests and vl_unittests.enabled then
	vl_unittests.test("legacy Nether fences and gates remain registered but unavailable", function()
		for _, name in ipairs({
			"mclx_fences:red_nether_brick_fence",
			"mclx_fences:red_nether_brick_fence_gate",
			"mclx_fences:red_nether_brick_fence_gate_open",
			"mclx_fences:nether_brick_fence_gate",
			"mclx_fences:nether_brick_fence_gate_open",
		}) do
			local def = minetest.registered_nodes[name]
			vl_unittests.assert_equal(def ~= nil, true, name)
			vl_unittests.assert_equal(def.groups.not_in_creative_inventory, 1, name)
			vl_unittests.assert_equal(def.drop, "", name)
			vl_unittests.assert_equal(minetest.get_all_craft_recipes(name), nil, name)
		end
	end)
end
