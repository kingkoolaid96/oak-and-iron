-- No dimensional portal nodes, travel callbacks or world migration.
-- The empty namespace is temporary pending removal of dependent mod declarations.
mcl_portals = {}
if vl_unittests.enabled then
	dofile(minetest.get_modpath(minetest.get_current_modname()) .. "/tests.lua")
end
