--TODO: Add sounds for the respawn anchor (charge sounds etc.)

local S = minetest.get_translator(minetest.get_current_modname())
--local mod_doc = minetest.get_modpath("doc") -> maybe add documentation ?
for i=0,4 do

	local function rightclick(pos, node, player, itemstack)
		-- Keep legacy node IDs loadable but disable charging, explosions, and
		-- spawn-setting behavior now that the Nether dimension is unavailable.
		return itemstack
	end


	if i == 0 then
		minetest.register_node("mcl_beds:respawn_anchor",{
			description=S("Respawn Anchor"),
			tiles = {
				"respawn_anchor_top_off.png",
				"respawn_anchor_bottom.png",
				"respawn_anchor_side0.png"
			},
			on_rightclick = rightclick,
			groups = {pickaxey=1, material_stone=1, not_in_creative_inventory=1},
			_mcl_hardness = 22.5,
			sounds= mcl_sounds.node_sound_stone_defaults(),
			use_texture_alpha = "blend",
		})
		mesecon.register_mvps_stopper("mcl_beds:respawn_anchor")
	else
		minetest.register_node("mcl_beds:respawn_anchor_charged_"..i,{
			description=S("Respawn Anchor"),
			tiles = {
			{
				name = "respawn_anchor_top_on.png^[noalpha",
				animation={type="vertical_frames", aspect_w=16, aspect_h=16, length=2.0}
			},
				"respawn_anchor_bottom.png",
				"respawn_anchor_side"..i ..".png"
			},
			on_rightclick = rightclick,
			groups = {pickaxey=1, material_stone=1, not_in_creative_inventory=1},
			_mcl_hardness = 22.5,
			sounds= mcl_sounds.node_sound_stone_defaults(),
			drop = {
				max_items = 1,
				items = {
					{items = {"mcl_beds:respawn_anchor"}},
				}
			},
			light_source = math.min((4 * i) - 1, minetest.LIGHT_MAX),
			use_texture_alpha = "blend",
		})
		mesecon.register_mvps_stopper("mcl_beds:respawn_anchor_charged_"..i)
	end
 end


-- No respawn-anchor crafting recipe without the Nether. Charged legacy node
-- IDs above remain registered so saved maps can still load them.

if vl_unittests and vl_unittests.enabled then
	vl_unittests.test("respawn anchors remain registered but cannot be crafted or activated", function()
		vl_unittests.assert_equal(minetest.get_all_craft_recipes("mcl_beds:respawn_anchor"), nil)
		for i = 0, 4 do
			local name = i == 0 and "mcl_beds:respawn_anchor" or "mcl_beds:respawn_anchor_charged_" .. i
			local def = minetest.registered_nodes[name]
			vl_unittests.assert_equal(def ~= nil, true, name)
			local stack = {}
			vl_unittests.assert_equal(def.on_rightclick({}, {name = name}, nil, stack), stack)
		end
	end)
end
