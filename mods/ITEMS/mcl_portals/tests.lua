local t = vl_unittests
local legacy_portal_nodes = {
	"mcl_portals:portal",
	"mcl_portals:portal_end",
	"mcl_portals:portal_gateway",
	"mcl_portals:end_portal_frame",
	"mcl_portals:end_portal_frame_eye",
}

t.test("legacy portal nodes are inert and hidden", function()
	for _, name in ipairs(legacy_portal_nodes) do
		local def = minetest.registered_nodes[name]
		t.assert_equal(def ~= nil, true)
		t.assert_equal(def.drawtype, "airlike")
		t.assert_equal(def.walkable, false)
		t.assert_equal(def.pointable, false)
		t.assert_equal(def.diggable, false)
		t.assert_equal(def.drop, "")
		t.assert_equal(def.groups.not_in_creative_inventory, 1)
	end
end)

t.test("portal travel callbacks are not registered", function()
	t.assert_equal(mcl_portals.nether_portal_cooloff, nil)
	t.assert_equal(mcl_portals.end_teleport, nil)
end)
