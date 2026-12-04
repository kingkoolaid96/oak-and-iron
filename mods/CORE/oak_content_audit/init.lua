-- Clean-start content contract. These tests never preserve or migrate old worlds.
local t = vl_unittests
if not t.enabled then return end

-- Test-only denylist: keep removed dimension content out of the shipped game.
-- This is deliberately not loaded by gameplay code or used to filter rewards.
local removed_prefixes = {"mcl_nether:", "mcl_end:", "mcl_portals:", "mcl_blackstone:", "mcl_crimson:"}
local removed_exact = {
	["mcl_armor:elytra"] = true, ["mcl_armor:elytra_enchanted"] = true,
	["mcl_mobitems:shulker_shell"] = true, ["mcl_throwing:ender_pearl"] = true,
	["mcl_potions:dragon_breath"] = true, ["mcl_potions:ominous"] = true,
	["mcl_potions:withering"] = true, ["mcl_potions:compat_potion"] = true,
	["mcl_potions:compat_arrow"] = true, ["mcl_fire:fire_charge"] = true,
	["mcl_beacons:beacon"] = true, ["mcl_beacons:beacon_beam"] = true,
	["mcl_chests:ender_chest"] = true, ["mcl_chests:ender_chest_small"] = true,
	["mcl_mobitems:blaze_rod"] = true, ["mcl_mobitems:blaze_powder"] = true,
	["mcl_flowers:wither_rose"] = true, ["mcl_farming:hoe_netherite"] = true,
	["mcl_flowerpots:flower_pot_wither_rose"] = true,
	["mcl_fences:nether_brick_fence"] = true,
	["mclx_fences:red_nether_brick_fence"] = true,
	["mclx_fences:red_nether_brick_fence_gate"] = true,
	["mclx_fences:red_nether_brick_fence_gate_open"] = true,
	["mclx_fences:nether_brick_fence_gate"] = true,
	["mclx_fences:nether_brick_fence_gate_open"] = true,
	["mcl_mobitems:magma_cream"] = true, ["mcl_mobitems:ghast_tear"] = true,
	["mcl_mobitems:nether_star"] = true, ["mcl_heads:wither_skeleton"] = true,
	["mcl_mobitems:warped_fungus_on_a_stick"] = true,
	["mcl_lanterns:soul_lantern_floor"] = true,
	["mcl_lanterns:soul_lantern_ceiling"] = true,
	["mcl_walls:endbricks"] = true, ["mcl_walls:netherbrick"] = true,
	["mcl_walls:rednetherbrick"] = true,
	["mcl_signs:standing_sign_crimson"] = true, ["mcl_signs:wall_sign_crimson"] = true,
	["mcl_signs:standing_sign_warped"] = true, ["mcl_signs:wall_sign_warped"] = true,
	["vl_hollow_logs:crimson_hyphae_hollow"] = true,
	["vl_hollow_logs:stripped_crimson_hyphae_hollow"] = true,
	["vl_hollow_logs:warped_hyphae_hollow"] = true,
	["vl_hollow_logs:stripped_warped_hyphae_hollow"] = true,
	["vl_hollow_logs:crimson_hyphae_hollow_ladder"] = true,
	["vl_hollow_logs:stripped_crimson_hyphae_hollow_ladder"] = true,
	["vl_hollow_logs:warped_hyphae_hollow_ladder"] = true,
	["vl_hollow_logs:stripped_warped_hyphae_hollow_ladder"] = true,
}
for _, family in ipairs({"nether_brick", "red_nether_brick", "quartzblock", "quartz_smooth",
	"end_bricks", "purpur_block", "blackstone", "blackstone_polished",
	"blackstone_chiseled_polished", "blackstone_brick_polished", "warped_hyphae_wood",
	"crimson_hyphae_wood"}) do
	for _, shape in ipairs({"stair_", "slab_"}) do
		local name = "mcl_stairs:" .. shape .. family
		removed_exact[name] = true
		if shape == "stair_" then
			removed_exact[name .. "_inner"] = true
			removed_exact[name .. "_outer"] = true
		else
			removed_exact[name .. "_top"] = true
			removed_exact[name .. "_double"] = true
		end
	end
end
local function is_removed_content(name)
	if type(name) ~= "string" then return false end
	name = name:match("^(%S+)") or ""
	if removed_exact[name] then return true end
	for _, prefix in ipairs(removed_prefixes) do
		if name:sub(1, #prefix) == prefix then return true end
	end
	return name:match("^mcl_chests:.*_shulker_box") ~= nil
		or name:match("^mcl_beds:respawn_anchor") ~= nil
		or name:match("^mcl_tools:.*_netherite") ~= nil
		or name:match("^mcl_armor:.*_netherite") ~= nil
		or name:match("^vl_weaponry:.*_netherite") ~= nil
		or name:match("^mcl_potions:.*_lingering$") ~= nil
		or name:match("^mcl_potions:.*_arrow$") ~= nil
end

t.test_final("removed dimension mods are absent", function()
	for _, name in ipairs({"mcl_wither_spawning", "mcl_beacons", "mcl_blackstone", "mcl_crimson", "mcl_end", "mcl_nether", "mcl_portals", "mclx_fences", "mcl_end_island", "mcl_nether_fortresses", "mcl_strongholds"}) do
		assert(not core.get_modpath(name), name .. ": obsolete mod still exists")
	end
end)

t.test_final("removed dimension items are not registered at all", function()
	local failures = {}
	for name in pairs(core.registered_items) do
		if is_removed_content(name) then
			failures[#failures + 1] = name
		end
	end
	table.sort(failures)
	assert(#failures == 0, "Removed content registered:\n" .. table.concat(failures, "\n"))
end)

t.test_final("removed derived tools and mob loot are absent", function()
	for _, name in ipairs({
		"mcl_mobitems:warped_fungus_on_a_stick", "mcl_mobitems:flaming_rod",
		"mcl_mobitems:flaming_powder", "mcl_mobitems:magma_cream",
		"mcl_mobitems:ghast_tear", "mcl_mobitems:nether_star", "mcl_mobitems:shulker_shell",
		"mcl_tools:pick_netherite", "mcl_tools:shovel_netherite", "mcl_tools:axe_netherite",
		"mcl_tools:sword_netherite", "mcl_farming:hoe_netherite", "mcl_armor:helmet_netherite",
		"mcl_armor:chestplate_netherite", "mcl_armor:leggings_netherite", "mcl_armor:boots_netherite",
		"mcl_flowers:wither_rose", "mcl_flowerpots:flower_pot_wither_rose",
		"mcl_heads:wither_skeleton",
		"vl_weaponry:hammer_netherite", "vl_weaponry:spear_netherite", "vl_weaponry:scythe_netherite",
	}) do
		assert(not core.registered_items[name], name)
	end
end)

t.test_final("restored Overworld recipes are available without legacy ingredients", function()
	for _, name in ipairs({
		"mcl_core:granite", "mcl_core:diorite", "mcl_comparators:comparator_off_comp",
		"mesecons_lightstone:lightstone_off", "mesecons_solarpanel:solar_panel_off",
		"mcl_observers:observer_off", "mcl_compass:lodestone", "mcl_compass:18_recovery",
		"mcl_armor:eye", "mcl_armor:rib", "mcl_armor:spire",
	}) do
		local recipes = minetest.get_all_craft_recipes(name)
		assert(recipes and #recipes > 0, name .. ": missing replacement recipe")
		for _, recipe in ipairs(recipes) do
			for _, item in pairs(recipe.items or {}) do
				assert(not is_removed_content(item), name .. ": removed ingredient " .. item)
			end
		end
	end
end)

t.test_final("removed content alias targets and ordinary items are classified correctly", function()
	for alias, target in pairs(core.registered_aliases) do
		assert(not is_removed_content(alias), alias .. " is an alias for removed content")
		assert(not is_removed_content(target), alias .. " -> " .. target)
	end
	for _, name in ipairs({"mcl_nether:quartz", "mcl_end:ender_eye", "mcl_mobitems:blaze_powder",
		"mcl_chests:ender_chest_small", "mcl_tools:pick_netherite", "mcl_farming:hoe_netherite", "mcl_potions:healing_lingering",
		"mcl_potions:healing_arrow", "mcl_potions:water_lingering", "vl_weaponry:hammer_netherite", "mcl_portals:portal_end"}) do
		assert(is_removed_content(name), name)
	end
	for _, name in ipairs({"mcl_core:iron_ingot", "mcl_core:charcoal_lump", "mcl_mushrooms:mushroom_brown",
		"mcl_potions:awkward", "mcl_potions:healing", "mcl_potions:healing_splash", "group:wood"}) do
		assert(not is_removed_content(name), name)
	end
end)

t.test_final("legacy stairs and armor aliases are absent", function()
	for alias in pairs(core.registered_aliases) do
		assert(not alias:match("^stairs:"), alias .. " is a legacy stairs alias")
		assert(not alias:match("^3d_armor:"), alias .. " is a legacy armor alias")
		assert(not alias:match("^3d_armor_stand:"), alias .. " is a legacy armor stand alias")
	end
end)

-- Scan actual final engine registrations instead of relying only on source
-- grep, which misses recipes generated by Lua helper functions.
t.test_final("ordinary registered recipes do not depend on removed dimensions", function()
	local issues = {}
	for name, def in pairs(minetest.registered_items) do
		if name ~= "" and not is_removed_content(name) then
			for _, recipe in ipairs(minetest.get_all_craft_recipes(name) or {}) do
				for _, ingredient in pairs(recipe.items or {}) do
					if is_removed_content(ingredient) then
						issues[#issues + 1] = name .. " requires " .. ingredient
					end
				end
			end
		end
	end
	table.sort(issues)
	assert(#issues == 0, "Legacy recipe dependencies:\n" .. table.concat(issues, "\n"))
end)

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

-- Check every registered creature definition, not just a sample of mobs.
t.test_final("registered creature drops do not reference removed content", function()
	local failures = {}
	for name, def in pairs(core.registered_entities) do
		if type(def.drops) == "table" then
			for _, drop in ipairs(def.drops) do
				if type(drop) == "table" and is_removed_content(drop.name) then
					failures[#failures + 1] = name .. ": " .. drop.name
				end
			end
		end
	end
	table.sort(failures)
	assert(#failures == 0, "Removed creature drops:\n" .. table.concat(failures, "\n"))
end)

t.test_final("only current railway nodes are registered", function()
	for _, name in ipairs({"rail", "golden_rail", "golden_rail_on", "activator_rail", "activator_rail_on", "detector_rail", "detector_rail_on"}) do
		assert(not core.registered_nodes["mcl_minecarts:" .. name], name .. ": old rail registered")
	end
	assert(core.registered_nodes["mcl_minecarts:rail_v2"])
	assert(core.registered_nodes["mcl_minecarts:activator_rail_v2_on"])
end)

-- Validate concrete item references independently of the retired-content
-- denylist. Empty recipe cells and group selectors are not concrete items.
local function missing_item(spec)
	if type(spec) ~= "string" then return false end
	local name = spec:match("^(%S+)") or ""
	if name == "" or name:sub(1, 6) == "group:" then return false end
	return not core.registered_items[ItemStack(spec):get_name()]
end

t.test_final("registered recipes reference existing concrete items", function()
	local failures = {}
	for name in pairs(core.registered_items) do
		if name ~= "" then
			for _, recipe in ipairs(core.get_all_craft_recipes(name) or {}) do
				for _, ingredient in pairs(recipe.items or {}) do
					if missing_item(ingredient) then
						failures[#failures + 1] = name .. " requires " .. ingredient
					end
				end
			end
		end
	end
	table.sort(failures)
	assert(#failures == 0, "Unregistered recipe ingredients:\n" .. table.concat(failures, "\n"))
end)

t.test_final("registered creature drops reference existing items", function()
	local failures = {}
	for name, def in pairs(core.registered_entities) do
		if type(def.drops) == "table" then
			for _, drop in ipairs(def.drops) do
				if type(drop) == "table" and missing_item(drop.name) then
					failures[#failures + 1] = name .. " drops " .. drop.name
				end
			end
		end
	end
	table.sort(failures)
	assert(#failures == 0, "Unregistered creature drops:\n" .. table.concat(failures, "\n"))
end)

t.test_final("registered shooter projectile entities exist", function()
	local failures = {}
	for name, def in pairs(core.registered_entities) do
		if type(def.arrow) == "string" and not core.registered_entities[def.arrow] then
			failures[#failures + 1] = name .. " references missing projectile " .. def.arrow
		end
	end
	table.sort(failures)
	assert(#failures == 0, "Missing shooter projectiles:\n" .. table.concat(failures, "\n"))
end)

-- Read every packaged mod schematic with the engine, including trees, villages,
-- and terrain features. Validate names after final registrations are available.
t.test_final("packaged schematics contain only registered nodes", function()
	local failures = {}
	local function inspect_dir(dir)
		for _, filename in ipairs(core.get_dir_list(dir, false)) do
			if filename:sub(-4) == ".mts" then
				local path = dir .. "/" .. filename
				local schematic = core.read_schematic(path, {})
				if not schematic or type(schematic.data) ~= "table" then
					failures[#failures + 1] = path .. ": unreadable schematic"
				else
					local seen = {}
					for _, node in ipairs(schematic.data) do
						local name = node.name
						if not seen[name] then
							seen[name] = true
							local resolved = ItemStack(name):get_name()
							if is_removed_content(name) or
								(name ~= "ignore" and not core.registered_nodes[resolved]) then
								failures[#failures + 1] = path .. ": invalid node " .. name
							end
						end
					end
				end
			end
		end
		for _, child in ipairs(core.get_dir_list(dir, true)) do
			inspect_dir(dir .. "/" .. child)
		end
	end
	for _, modname in ipairs(core.get_modnames()) do
		inspect_dir(core.get_modpath(modname))
	end
	table.sort(failures)
	assert(#failures == 0, "Invalid schematic nodes:\n" .. table.concat(failures, "\n"))
end)

t.test_final("mobs can remove multiple matching texture modifiers", function()
	local applied_mod
	local mob = {
		texture_mods = {"prefix", "remove", "middle", "remove", "suffix"},
		object = {
			set_texture_mod = function(_, value)
				applied_mod = value
			end,
		},
	}
	mcl_mobs.mob_class.remove_texture_mod(mob, "remove")
	assert(table.concat(mob.texture_mods, ",") == "prefix,middle,suffix",
		"matching texture modifiers remain in the mob state")
	assert(applied_mod == "prefixmiddlesuffix",
		"the object texture modifier string should exclude removed entries")
end)

t.test_final("sheep child eating animation has the correct frame range", function()
	local sheep = mcl_mobs.registered_mobs["mobs_mc:sheep"]
	assert(sheep and sheep.child_animations, "sheep child animations are registered")
	assert(sheep.child_animations.eat_start == 121, "child eating animation starts at frame 121")
	assert(sheep.child_animations.eat_end == 161, "child eating animation ends at frame 161")
end)

t.test_final("bone overrides apply scale-only changes and clear absolute components", function()
	local function component(vec, absolute)
		return {vec = vec, absolute = absolute}
	end
	local function identity_override()
		return {
			position = component(vector.zero(), false),
			rotation = component(vector.zero(), false),
			scale = component(vector.new(1, 1, 1), false),
		}
	end
	local current, writes = identity_override(), 0
	local obj = {
		get_bone_override = function() return current end,
		set_bone_override = function(_, _, value)
			writes = writes + 1
			current = identity_override()
			for key, field in pairs(value) do current[key] = field end
		end,
	}
	mcl_util.set_bone_position(obj, "test")
	assert(writes == 0, "unchanged relative identity should not be rewritten")
	local scale = vector.new(-1, 1, 1)
	mcl_util.set_bone_position(obj, "test", nil, nil, scale)
	assert(writes == 1 and current.scale.vec.x == -1, "scale-only override was ignored")
	mcl_util.set_bone_position(obj, "test", nil, nil, scale)
	assert(writes == 1, "unchanged override was rewritten")
	mcl_util.set_bone_position(obj, "test", vector.zero(), vector.zero(), vector.new(1, 1, 1))
	assert(writes == 2 and current.position.absolute and current.rotation.absolute and current.scale.absolute)
	mcl_util.set_bone_position(obj, "test")
	assert(writes == 3 and not current.position.absolute and not current.rotation.absolute and not current.scale.absolute,
		"absolute identity override was not cleared")
end)

t.test_final("retired gliding is absent and ordinary fireworks remain registered", function()
	assert(not core.registered_items["mcl_armor:elytra"])
	assert(not core.registered_items["mcl_armor:elytra_enchanted"])
	assert(mcl_playerplus.elytra == nil, "obsolete gliding state is still exported")
	local rocket = core.registered_items["vl_fireworks:rocket"]
	assert(rocket and rocket.on_place and rocket._on_dispense, "ordinary fireworks must still work")
	assert(not rocket.on_use, "obsolete rocket flight handler remains")
	assert(core.registered_entities["vl_fireworks:rocket"], "firework projectile is missing")
end)

-- Check the registered pools themselves, not merely a random selection of loot.
t.test_final("registered structure loot references existing items and containers", function()
	local failures = {}
	local checked = 0
	for name, def in pairs(mcl_structures.registered_structures) do
		for container, pools in pairs(def.loot or {}) do
			if is_removed_content(container) or not core.registered_nodes[ItemStack(container):get_name()] then
				failures[#failures + 1] = name .. ": missing loot container " .. container
			end
			for _, pool in ipairs(pools) do
				for _, entry in ipairs(pool.items or {}) do
					local item = entry.itemstring or (entry.itemstack and entry.itemstack:get_name())
					if item then
						checked = checked + 1
						if is_removed_content(item) or missing_item(item) then
							failures[#failures + 1] = name .. ": invalid loot item " .. item
						end
					end
				end
			end
		end
	end
	assert(checked > 0, "structure loot audit did not inspect any items")
	table.sort(failures)
	assert(#failures == 0, "Invalid structure loot:\n" .. table.concat(failures, "\n"))
end)
