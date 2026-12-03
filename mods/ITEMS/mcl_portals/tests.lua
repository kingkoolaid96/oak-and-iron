vl_unittests.test_final("removed portal nodes and storage are not registered", function()
	for _, name in ipairs({
		"mcl_portals:portal", "mcl_portals:portal_end", "mcl_portals:portal_gateway",
		"mcl_portals:end_portal_frame", "mcl_portals:end_portal_frame_eye",
		"mcl_chests:ender_chest", "mcl_chests:ender_chest_small",
		"mcl_beds:respawn_anchor", "mcl_beds:respawn_anchor_charged_4",
	}) do
		assert(not core.registered_items[name], name)
	end
	for name in pairs(core.registered_items) do
		assert(not name:match("^mcl_chests:.*_shulker_box"), name)
	end
end)
