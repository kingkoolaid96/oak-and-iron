-- Legacy End Crystal compatibility registrations.
-- Preserve identifiers for saved stacks/entities without restoring placement,
-- explosions, beams, portal construction, or dragon resurrection.
local S = minetest.get_translator(minetest.get_current_modname())

local inert_entity = {
	initial_properties = {
		physical = false,
		pointable = false,
		visual = "mesh",
		visual_size = {x = 6, y = 6},
		mesh = "mcl_end_crystal.b3d",
		textures = {"mcl_end_crystal.png"},
		collisionbox = {0, 0, 0, 0, 0, 0},
	},
}

minetest.register_entity("mcl_end:crystal", inert_entity)
minetest.register_entity("mcl_end:crystal_beam", {
	initial_properties = {
		physical = false,
		pointable = false,
		visual = "sprite",
		textures = {"blank.png"},
		visual_size = {x = 0, y = 0},
		collisionbox = {0, 0, 0, 0, 0, 0},
		static_save = false,
	},
})

minetest.register_craftitem("mcl_end:crystal", {
	description = S("End Crystal"),
	_tt_help = S("This legacy item has no use."),
	_doc_items_longdesc = S("An obsolete compatibility item. It cannot be placed, detonated, or used to resurrect a dragon."),
	inventory_image = "mcl_end_crystal_item.png",
	stack_max = 64,
	groups = {not_in_creative_inventory = 1},
})

minetest.register_alias("mcl_end_crystal:end_crystal", "mcl_end:crystal")
