-- Oak and Iron: central policy for removed-dimension content.
-- Reject removed content in rewards and regression tests; no save migration.
local restricted_prefixes = {"mcl_nether:", "mcl_blackstone:", "mcl_crimson:"}
local restricted_derived_items = {
	"mcl_fences:nether_brick_fence",
	"mclx_fences:red_nether_brick_fence",
	"mclx_fences:red_nether_brick_fence_gate", "mclx_fences:red_nether_brick_fence_gate_open",
	"mclx_fences:nether_brick_fence_gate", "mclx_fences:nether_brick_fence_gate_open",
	"mcl_mobitems:flaming_rod", "mcl_mobitems:flaming_powder",
	"mcl_mobitems:magma_cream", "mcl_mobitems:ghast_tear", "mcl_mobitems:nether_star",
	"mcl_heads:wither_skeleton",
	"mcl_mobitems:warped_fungus_on_a_stick",
	"mcl_lanterns:soul_lantern_floor", "mcl_lanterns:soul_lantern_ceiling",
	"mcl_walls:endbricks", "mcl_walls:netherbrick", "mcl_walls:rednetherbrick",
	"mcl_signs:standing_sign_crimson", "mcl_signs:wall_sign_crimson",
	"mcl_signs:standing_sign_warped", "mcl_signs:wall_sign_warped",
	"vl_hollow_logs:crimson_hyphae_hollow", "vl_hollow_logs:stripped_crimson_hyphae_hollow",
	"vl_hollow_logs:warped_hyphae_hollow", "vl_hollow_logs:stripped_warped_hyphae_hollow",
	"vl_hollow_logs:crimson_hyphae_hollow_ladder", "vl_hollow_logs:stripped_crimson_hyphae_hollow_ladder",
	"vl_hollow_logs:warped_hyphae_hollow_ladder", "vl_hollow_logs:stripped_warped_hyphae_hollow_ladder",
}
local restricted_stair_families = {
	"nether_brick", "red_nether_brick", "quartzblock", "quartz_smooth",
	"end_bricks", "purpur_block",
	"blackstone", "blackstone_polished", "blackstone_chiseled_polished", "blackstone_brick_polished",
	"warped_hyphae_wood", "crimson_hyphae_wood",
}
for _, family in ipairs(restricted_stair_families) do
	for _, prefix in ipairs({"stair_", "slab_"}) do
		table.insert(restricted_derived_items, "mcl_stairs:" .. prefix .. family)
		if prefix == "stair_" then
			table.insert(restricted_derived_items, "mcl_stairs:" .. prefix .. family .. "_inner")
			table.insert(restricted_derived_items, "mcl_stairs:" .. prefix .. family .. "_outer")
		else
			table.insert(restricted_derived_items, "mcl_stairs:" .. prefix .. family .. "_top")
			table.insert(restricted_derived_items, "mcl_stairs:" .. prefix .. family .. "_double")
		end
	end
end
local restricted_set = {}
for _, name in ipairs(restricted_derived_items) do restricted_set[name] = true end

local function is_restricted(name)
	for _, prefix in ipairs(restricted_prefixes) do
		if name:sub(1, #prefix) == prefix then
			return true
		end
	end
	return restricted_set[name] == true
end


local legacy_only = {
	["mcl_mobitems:shulker_shell"] = true,
	["mcl_throwing:ender_pearl"] = true,
	["mcl_potions:dragon_breath"] = true,
	["mcl_potions:ominous"] = true,
	["mcl_potions:withering"] = true,
	["mcl_potions:compat_potion"] = true,
	["mcl_potions:compat_arrow"] = true,
	["mcl_fire:fire_charge"] = true,
	["mcl_beacons:beacon"] = true,
	["mcl_beacons:beacon_beam"] = true,
	["mcl_chests:ender_chest"] = true,
	["mcl_chests:ender_chest_small"] = true,
	["mcl_mobitems:blaze_rod"] = true,
	["mcl_mobitems:blaze_powder"] = true,
	["mcl_flowers:wither_rose"] = true,
	["mcl_farming:hoe_netherite"] = true,
	["mcl_flowerpots:flower_pot_wither_rose"] = true,
}

function mcl_vars.is_restricted_dimension_block(name)
	return type(name) == "string" and is_restricted(name)
end

local function is_legacy(name)
	return is_restricted(name) or legacy_only[name] == true
		or name:match("^mcl_end:") ~= nil
		or name:match("^mcl_portals:") ~= nil
		or name:match("^mcl_chests:.*_shulker_box") ~= nil
		or name:match("^mcl_beds:respawn_anchor") ~= nil
		or name:match("^mcl_tools:.*_netherite") ~= nil
		or name:match("^mcl_armor:.*_netherite") ~= nil
		or name:match("^vl_weaponry:.*_netherite") ~= nil
		or name:match("^mcl_potions:.*_lingering$") ~= nil
		or name:match("^mcl_potions:.*_arrow$") ~= nil
end

function mcl_vars.is_legacy_dimension_item(name)
	if type(name) ~= "string" then return false end
	name = name:match("^(%S+)") or ""
	if name == "" or name:sub(1, 6) == "group:" then return false end
	if is_legacy(name) then return true end
	-- Resolve registered aliases, including old resource names.
	local aliases = core.registered_aliases
	if not aliases[name] then return false end
	local seen = {}
	while aliases[name] and not seen[name] do
		seen[name] = true
		name = aliases[name]
		if is_legacy(name) then return true end
	end
	return false
end
