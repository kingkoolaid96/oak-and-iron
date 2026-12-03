mcl_portals = {}

-- Keep legacy portal node names registered long enough for old worlds to load
-- cleanly. The LBM below removes them; no portal behavior or crafting remains.
local legacy_portal_nodes = {
	"mcl_portals:portal",
	"mcl_portals:portal_end",
	"mcl_portals:portal_gateway",
	"mcl_portals:end_portal_frame",
	"mcl_portals:end_portal_frame_eye",
}

for _, name in ipairs(legacy_portal_nodes) do
	minetest.register_node(name, {
		description = "Removed portal component",
		drawtype = "airlike",
		paramtype = "light",
		sunlight_propagates = true,
		walkable = false,
		pointable = false,
		diggable = false,
		buildable_to = true,
		drop = "",
		groups = {not_in_creative_inventory = 1, not_in_craft_guide = 1},
	})
end

minetest.register_lbm({
	label = "Remove portals from existing worlds",
	name = "mcl_portals:remove_legacy_portals",
	nodenames = legacy_portal_nodes,
	run_at_every_load = false,
	action = function(pos)
		minetest.remove_node(pos)
	end,
})

if vl_unittests.enabled then
	dofile(minetest.get_modpath(minetest.get_current_modname()) .. "/tests.lua")
end
