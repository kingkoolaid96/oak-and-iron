minetest.register_craft({
	output = "mcl_core:sandstonecarved",
	recipe = {
		{"mcl_stairs:slab_sandstone"},
		{"mcl_stairs:slab_sandstone"}
	}
})

minetest.register_craft({
	output = "mcl_core:redsandstonecarved",
	recipe = {
		{"mcl_stairs:slab_redsandstone"},
		{"mcl_stairs:slab_redsandstone"}
	}
})

minetest.register_craft({
	output = "mcl_core:stonebrickcarved",
	recipe = {
		{"mcl_stairs:slab_stonebrick"},
		{"mcl_stairs:slab_stonebrick"}
	}
})

-- Fuel
minetest.register_craft({
	type = "fuel",
	recipe = "group:wood_stairs",
	burntime = 15,
})
minetest.register_craft({
	type = "fuel",
	recipe = "group:wood_slab",
	-- Original burn time: 7.5 (PC edition)
	burntime = 8,
})

