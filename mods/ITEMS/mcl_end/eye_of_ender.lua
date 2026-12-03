-- Legacy Ender Eye compatibility registrations.
-- Keep saved stacks and entity IDs readable without restoring progression.
local S = minetest.get_translator(minetest.get_current_modname())

minetest.register_entity("mcl_end:ender_eye", {
	initial_properties = {
		physical = false,
		pointable = false,
		visual = "sprite",
		textures = {"mcl_end_ender_eye.png"},
		visual_size = {x = 1.5, y = 1.5},
		collisionbox = {0, 0, 0, 0, 0, 0},
	},
})

minetest.register_craftitem("mcl_end:ender_eye", {
	description = S("Eye of Ender"),
	_tt_help = S("This legacy item has no use."),
	_doc_items_longdesc = S("An obsolete compatibility item. It cannot locate structures or activate portals."),
	inventory_image = "mcl_end_ender_eye.png",
	wield_image = "mcl_end_ender_eye.png",
	stack_max = 64,
	groups = {not_in_creative_inventory = 1},
})
