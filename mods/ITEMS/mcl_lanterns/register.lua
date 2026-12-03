local S = minetest.get_translator("mcl_lanterns")

mcl_lanterns.register_lantern("lantern", {
	description = S("Lantern"),
	longdesc = S("Lanterns are light sources which can be placed on the top or the bottom of most blocks."),
	texture = "mcl_lanterns_lantern.png",
	texture_inv = "mcl_lanterns_lantern_inv.png",
	light_level = 14,
})

mcl_lanterns.register_lantern("soul_lantern", {
	description = S("Soul Lantern"),
	longdesc = S("Lanterns are light sources which can be placed on the top or the bottom of most blocks."),
	texture = "mcl_lanterns_soul_lantern.png",
	texture_inv = "mcl_lanterns_soul_lantern_inv.png",
	light_level = 10,
})

mcl_lanterns.register_lantern("gold_lantern", {
	description = S("Gold Lantern"),
	longdesc = S("Gold Lanterns are light sources which can be placed on the top or the bottom of most blocks."),
	texture = "mcl_lanterns_gold_lantern.png",
	texture_inv = "mcl_lanterns_gold_lantern_inv.png",
	light_level = 14,
})

minetest.register_craft({
	output = "mcl_lanterns:lantern_floor",
	recipe = {
		{"mcl_core:iron_nugget", "mcl_core:iron_nugget", "mcl_core:iron_nugget"},
		{"mcl_core:iron_nugget", "mcl_torches:torch"   , "mcl_core:iron_nugget"},
		{"mcl_core:iron_nugget", "mcl_core:iron_nugget", "mcl_core:iron_nugget"},
	},
})

minetest.register_craft({
	output = "mcl_lanterns:soul_lantern_floor",
	recipe = {
		{"mcl_core:iron_nugget", "mcl_core:iron_nugget"      , "mcl_core:iron_nugget"},
		{"mcl_core:iron_nugget", "mcl_blackstone:soul_torch" , "mcl_core:iron_nugget"},
		{"mcl_core:iron_nugget", "mcl_core:iron_nugget"      , "mcl_core:iron_nugget"},
	},
})

minetest.register_craft({
	output = "mcl_lanterns:gold_lantern_floor",
	recipe = {
		{"mcl_core:gold_nugget", "mcl_core:gold_nugget", "mcl_core:gold_nugget"},
		{"mcl_core:gold_nugget", "mcl_torches:torch"   , "mcl_core:gold_nugget"},
		{"mcl_core:gold_nugget", "mcl_core:gold_nugget", "mcl_core:gold_nugget"},
	},
})

-- Soul lanterns are legacy-compatible but Nether-exclusive in this game.
for _, name in ipairs({
	"mcl_lanterns:soul_lantern_floor",
	"mcl_lanterns:soul_lantern_ceiling",
}) do
	local groups = table.copy(minetest.registered_items[name].groups or {})
	groups.not_in_creative_inventory = 1
	minetest.override_item(name, {groups = groups, drop = ""})
end
minetest.clear_craft({output = "mcl_lanterns:soul_lantern_floor"})
