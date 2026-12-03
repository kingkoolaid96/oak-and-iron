local modname = core.get_current_modname()
local S = core.get_translator(modname)

-- Legacy Ender Pearls remain registered for saved inventories, but are inert.
core.register_craftitem("mcl_throwing:ender_pearl", {
	description = S("Ender Pearl"),
	_tt_help = S("Legacy item retained for compatibility; use is disabled."),
	_doc_items_longdesc = S("Ender Pearl teleportation is disabled in this game."),
	_doc_items_usagehelp = S("This legacy item can no longer be used."),
	wield_image = "mcl_throwing_ender_pearl.png",
	inventory_image = "mcl_throwing_ender_pearl.png",
	stack_max = 16,
	groups = {not_in_creative_inventory = 1},
})

-- Keep the legacy projectile ID registered, but discard old saved projectiles.
local function remove_disabled_pearl(self)
	self.object:remove()
end

-- Ender pearl entity
vl_projectile.register("mcl_throwing:ender_pearl_entity",{
	initial_properties = {
		physical = true,
		collisionbox = {-0.1,-0.1,-0.1,0.1,0.1,0.1},
		pointable = false,
		visual_size = {x=0.9, y=0.9},
		textures = {"mcl_throwing_ender_pearl.png"},
	},
	timer=0,
	on_activate = remove_disabled_pearl,
	on_step = remove_disabled_pearl,
	_vl_projectile = {
		behaviors = {},
	},
})

