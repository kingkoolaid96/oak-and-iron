local S = minetest.get_translator(minetest.get_current_modname())

local mod_screwdriver = minetest.get_modpath("screwdriver")
local on_rotate
if mod_screwdriver then
	on_rotate = screwdriver.rotate_3way
end

minetest.register_node("mcl_nether:glowstone", {
	description = S("Glowstone"),
	_doc_items_longdesc = S("Glowstone is a naturally-glowing block which is home to the Nether."),
	tiles = {"mcl_nether_glowstone.png"},
	is_ground_content = true,
	stack_max = 64,
	groups = {handy=1,building_block=1, material_glass=1},
	drop = {
	max_items = 1,
	items = {
			{items = {"mcl_nether:glowstone_dust 4"}, rarity = 3},
			{items = {"mcl_nether:glowstone_dust 3"}, rarity = 3},
			{items = {"mcl_nether:glowstone_dust 2"}},
		}
	},
	paramtype = "light",
	light_source = minetest.LIGHT_MAX,
	sounds = mcl_sounds.node_sound_glass_defaults(),
	_mcl_blast_resistance = 0.3,
	_mcl_hardness = 0.3,
	_mcl_silk_touch_drop = true,
	_mcl_fortune_drop = {
		discrete_uniform_distribution = true,
		items = {"mcl_nether:glowstone_dust"},
		min_count = 2,
		max_count = 4,
		cap = 4,
	}
})

minetest.register_node("mcl_nether:quartz_ore", {
	description = S("Nether Quartz Ore"),
	_doc_items_longdesc = S("Nether quartz ore is an ore containing nether quartz. It is commonly found around netherrack in the Nether."),
	stack_max = 64,
	tiles = {"mcl_nether_quartz_ore.png"},
	is_ground_content = true,
	groups = {pickaxey=1, building_block=1, material_stone=1, xp=5},
	drop = "mcl_nether:quartz",
	sounds = mcl_sounds.node_sound_stone_defaults(),
	_mcl_blast_resistance = 3,
	_mcl_hardness = 3,
	_mcl_silk_touch_drop = true,
	_mcl_fortune_drop = mcl_core.fortune_drop_ore
})

minetest.register_node("mcl_nether:ancient_debris", {
	description = S("Ancient Debris"),
	_doc_items_longdesc = S("Ancient debris can be found in the nether and is very very rare."),
	stack_max = 64,
	tiles = {"mcl_nether_ancient_debris_top.png", "mcl_nether_ancient_debris_side.png"},
	is_ground_content = true,
	groups = {pickaxey=4, building_block=1, material_stone=1, xp=0, blast_furnace_smeltable = 1},
	drop = "mcl_nether:ancient_debris",
	sounds = mcl_sounds.node_sound_stone_defaults(),
	_mcl_blast_resistance = 1200,
	_mcl_hardness = 30,
	_mcl_silk_touch_drop = true
})

minetest.register_node("mcl_nether:netheriteblock", {
	description = S("Netherite Block"),
	_doc_items_longdesc = S("Netherite block is very hard and can be made of 9 netherite ingots."),
	stack_max = 64,
	tiles = {"mcl_nether_netheriteblock.png"},
	is_ground_content = true,
	groups = { pickaxey=4, building_block=1, material_stone=1, xp = 0, fire_immune=1 },
	drop = "mcl_nether:netheriteblock",
	sounds = mcl_sounds.node_sound_stone_defaults(),
	_mcl_blast_resistance = 1200,
	_mcl_hardness = 50,
	_mcl_silk_touch_drop = true,
})

-- For eternal fire on top of netherrack and magma blocks
-- (this code does not require a dependency on mcl_fire)
local function eternal_after_destruct(pos, oldnode)
	pos.y = pos.y + 1
	if minetest.get_node(pos).name == "mcl_fire:eternal_fire" then
		minetest.remove_node(pos)
	end
end

local function eternal_on_ignite(player, pointed_thing)
	local pos = pointed_thing.under
	local flame_pos = {x = pos.x, y = pos.y + 1, z = pos.z}
	local fn = minetest.get_node(flame_pos)
	local pname = player:get_player_name()
	if minetest.is_protected(flame_pos, pname) then
		minetest.record_protection_violation(flame_pos, pname)
		return
	end
	if fn.name == "air" and pointed_thing.under.y < pointed_thing.above.y then
		minetest.set_node(flame_pos, {name = "mcl_fire:eternal_fire"})
		return true
	else
		return false
	end
end

minetest.register_node("mcl_nether:netherrack", {
	description = S("Netherrack"),
	_doc_items_longdesc = S("Netherrack is a stone-like block home to the Nether. Starting a fire on this block will create an eternal fire."),
	stack_max = 64,
	tiles = {"mcl_nether_netherrack.png"},
	is_ground_content = true,
	groups = {pickaxey=1, building_block=1, material_stone=1, enderman_takable=1},
	sounds = mcl_sounds.node_sound_stone_defaults(),
	_mcl_blast_resistance = 0.4,
	_mcl_hardness = 0.4,

	-- Eternal fire on top
	after_destruct = eternal_after_destruct,
	_on_ignite = eternal_on_ignite,
})

minetest.register_node("mcl_nether:magma", {
	description = S("Magma Block"),
	_tt_help = minetest.colorize(mcl_colors.YELLOW, S("Burns your feet")),
	_doc_items_longdesc = S("Magma blocks are hot solid blocks which hurt anyone standing on it, unless they have fire resistance. Starting a fire on this block will create an eternal fire."),
	stack_max = 64,
	tiles = {{name="mcl_nether_magma.png", animation={type="vertical_frames", aspect_w=32, aspect_h=32, length=1.5}}},
	is_ground_content = true,
	light_source = 3,
	sunlight_propagates = false,
	groups = {pickaxey=1, building_block=1, material_stone=1, fire=1},
	sounds = mcl_sounds.node_sound_stone_defaults(),
	-- From walkover mod
	on_walk_over = function(loc, nodeiamon, player)
		local armor_feet = player:get_inventory():get_stack("armor", 5)
		if player and player:get_player_control().sneak or (minetest.global_exists("mcl_enchanting") and mcl_enchanting.has_enchantment(armor_feet, "frost_walker")) or (minetest.global_exists("mcl_potions") and mcl_potions.has_effect(player, "fire_resistance")) then
			return
		end
		-- Hurt players standing on top of this block
		if player:get_hp() > 0 then
			mcl_util.deal_damage(player, 1, {type = "hot_floor"})
		end
	end,
	_mcl_blast_resistance = 0.5,
	_mcl_hardness = 0.5,

	-- Eternal fire on top
	after_destruct = eternal_after_destruct,
	_on_ignite = eternal_on_ignite,
})

minetest.register_node("mcl_nether:soul_sand", {
	description = S("Soul Sand"),
	_tt_help = S("Reduces walking speed"),
	_doc_items_longdesc = S("Soul sand is a block from the Nether. One can only slowly walk on soul sand. The slowing effect is amplified when the soul sand is on top of ice, packed ice or a slime block."),
	stack_max = 64,
	tiles = {"mcl_nether_soul_sand.png"},
	is_ground_content = true,
	groups = {handy = 1, shovely = 1, building_block = 1, soil_nether_wart = 1, material_sand = 1, soul_block = 1 },
	collision_box = {
		type = "fixed",
		fixed = { -0.5, -0.5, -0.5, 0.5, 0.5 - 2/16, 0.5 },
	},
	sounds = mcl_sounds.node_sound_sand_defaults(),
	_mcl_blast_resistance = 0.5,
	_mcl_hardness = 0.5,
	-- Movement handling is done in mcl_playerplus mod
})

minetest.register_node("mcl_nether:nether_brick", {
	-- Original name: Nether Brick
	description = S("Nether Brick Block"),
	_doc_items_longdesc = doc.sub.items.temp.build,
	stack_max = 64,
	tiles = {"mcl_nether_nether_brick.png"},
	is_ground_content = false,
	groups = {pickaxey=1, building_block=1, material_stone=1},
	sounds = mcl_sounds.node_sound_stone_defaults(),
	_mcl_blast_resistance = 6,
	_mcl_hardness = 2,
})

minetest.register_node("mcl_nether:red_nether_brick", {
	-- Original name: Red Nether Brick
	description = S("Red Nether Brick Block"),
	_doc_items_longdesc = doc.sub.items.temp.build,
	stack_max = 64,
	tiles = {"mcl_nether_red_nether_brick.png"},
	is_ground_content = false,
	groups = {pickaxey=1, building_block=1, material_stone=1},
	sounds = mcl_sounds.node_sound_stone_defaults(),
	_mcl_blast_resistance = 6,
	_mcl_hardness = 2,
})


minetest.register_node("mcl_nether:nether_wart_block", {
	description = S("Nether Wart Block"),
	_doc_items_longdesc = S("A nether wart block is a purely decorative block made from nether wart."),
	stack_max = 64,
	tiles = {"mcl_nether_nether_wart_block.png"},
	is_ground_content = false,
	groups = {handy=1, hoey=7, swordy=1, building_block=1, compostability = 85},
	sounds = mcl_sounds.node_sound_leaves_defaults(
		{
			footstep={name="default_dirt_footstep", gain=0.7},
			dug={name="default_dirt_footstep", gain=1.5},
		}
	),
	_mcl_blast_resistance = 1,
	_mcl_hardness = 1,
})

minetest.register_node("mcl_nether:quartz_block", {
	description = S("Block of Quartz"),
	_doc_items_longdesc = doc.sub.items.temp.build,
	stack_max = 64,
	is_ground_content = false,
	tiles = {"mcl_nether_quartz_block_top.png", "mcl_nether_quartz_block_bottom.png", "mcl_nether_quartz_block_side.png"},
	groups = {pickaxey=1, quartz_block=1,building_block=1, material_stone=1},
	sounds = mcl_sounds.node_sound_stone_defaults(),
	_mcl_blast_resistance = 0.8,
	_mcl_hardness = 0.8,
})

minetest.register_node("mcl_nether:quartz_chiseled", {
	description = S("Chiseled Quartz Block"),
	_doc_items_longdesc = doc.sub.items.temp.build,
	stack_max = 64,
	is_ground_content = false,
	tiles = {"mcl_nether_quartz_chiseled_top.png", "mcl_nether_quartz_chiseled_top.png", "mcl_nether_quartz_chiseled_side.png"},
	groups = {pickaxey=1, quartz_block=1,building_block=1, material_stone=1},
	sounds = mcl_sounds.node_sound_stone_defaults(),
	_mcl_blast_resistance = 0.8,
	_mcl_hardness = 0.8,
})

minetest.register_node("mcl_nether:quartz_pillar", {
	description = S("Pillar Quartz Block"),
	_doc_items_longdesc = doc.sub.items.temp.build,
	stack_max = 64,
	paramtype2 = "facedir",
	is_ground_content = false,
	on_place = mcl_util.rotate_axis,
	tiles = {"mcl_nether_quartz_pillar_top.png", "mcl_nether_quartz_pillar_top.png", "mcl_nether_quartz_pillar_side.png"},
	groups = {pickaxey=1, quartz_block=1,building_block=1, material_stone=1},
	sounds = mcl_sounds.node_sound_stone_defaults(),
	on_rotate = on_rotate,
	_mcl_blast_resistance = 0.8,
	_mcl_hardness = 0.8,
})
minetest.register_node("mcl_nether:quartz_smooth", {
	description = S("Smooth Quartz"),
	_doc_items_longdesc = doc.sub.items.temp.build,
	stack_max = 64,
	is_ground_content = false,
	tiles = {"mcl_nether_quartz_block_bottom.png"},
	groups = {pickaxey=1, quartz_block=1,building_block=1, material_stone=1},
	sounds = mcl_sounds.node_sound_stone_defaults(),
	_mcl_blast_resistance = 6,
	_mcl_hardness = 2,
})

minetest.register_craftitem("mcl_nether:glowstone_dust", {
	description = S("Glowstone Dust"),
	_doc_items_longdesc = S("Glowstone dust is the dust which comes out of broken glowstones. It is mainly used in crafting."),
	inventory_image = "mcl_nether_glowstone_dust.png",
	stack_max = 64,
	groups = { craftitem=1, brewitem=1 },
})

minetest.register_craftitem("mcl_nether:quartz", {
	description = S("Nether Quartz"),
	_doc_items_longdesc = S("Nether quartz is a versatile crafting ingredient."),
	inventory_image = "mcl_nether_quartz.png",
	stack_max = 64,
	groups = { craftitem = 1 },
})

minetest.register_craftitem("mcl_nether:netherite_scrap", {
	description = S("Netherite Scrap"),
	_doc_items_longdesc = S("Netherite scrap is a crafting ingredient for netherite ingots."),
	inventory_image = "mcl_nether_netherite_scrap.png",
	stack_max = 64,
	groups = { craftitem = 1, fire_immune=1 },
})

minetest.register_craftitem("mcl_nether:netherite_ingot", {
	description = S("Netherite Ingot"),
	_doc_items_longdesc = S("Netherite ingots can be used with a smithing table to upgrade items to netherite."),
	inventory_image = "mcl_nether_netherite_ingot.png",
	stack_max = 64,
	groups = { craftitem = 1, fire_immune=1 },
})

minetest.register_craftitem("mcl_nether:netherbrick", {
	description = S("Nether Brick"),
	_doc_items_longdesc = S("Nether bricks are the main crafting ingredient for crafting nether brick blocks and nether fences."),
	inventory_image = "mcl_nether_netherbrick.png",
	stack_max = 64,
	groups = { craftitem = 1 },
})

minetest.register_craft({
	output = "mcl_nether:quartz_block",
	recipe = {
		{"mcl_nether:quartz", "mcl_nether:quartz"},
		{"mcl_nether:quartz", "mcl_nether:quartz"},
	}
})

minetest.register_craft({
	output = "mcl_nether:quartz_pillar 2",
	recipe = {
		{"mcl_nether:quartz_block"},
		{"mcl_nether:quartz_block"},
	}
})

minetest.register_craft({
	output = "mcl_nether:glowstone",
	recipe = {
		{"mcl_nether:glowstone_dust", "mcl_nether:glowstone_dust"},
		{"mcl_nether:glowstone_dust", "mcl_nether:glowstone_dust"},
	}
})

minetest.register_craft({
	output = "mcl_nether:magma",
	recipe = {
		{"mcl_mobitems:magma_cream", "mcl_mobitems:magma_cream"},
		{"mcl_mobitems:magma_cream", "mcl_mobitems:magma_cream"},
	}
})

minetest.register_craft({
	type = "cooking",
	output = "mcl_nether:netherbrick",
	recipe = "mcl_nether:netherrack",
	cooktime = 10,
})

minetest.register_craft({
	output = "mcl_nether:nether_brick",
	recipe = {
		{"mcl_nether:netherbrick", "mcl_nether:netherbrick"},
		{"mcl_nether:netherbrick", "mcl_nether:netherbrick"},
	}
})

minetest.register_craft({
	output = "mcl_nether:red_nether_brick",
	recipe = {
		{"mcl_nether:nether_wart_item", "mcl_nether:netherbrick"},
		{"mcl_nether:netherbrick", "mcl_nether:nether_wart_item"},
	}
})
minetest.register_craft({
	output = "mcl_nether:red_nether_brick",
	recipe = {
		{"mcl_nether:netherbrick", "mcl_nether:nether_wart_item"},
		{"mcl_nether:nether_wart_item", "mcl_nether:netherbrick"},
	}
})

minetest.register_craft({
	output = "mcl_nether:nether_wart_block",
	recipe = {
		{"mcl_nether:nether_wart_item", "mcl_nether:nether_wart_item", "mcl_nether:nether_wart_item"},
		{"mcl_nether:nether_wart_item", "mcl_nether:nether_wart_item", "mcl_nether:nether_wart_item"},
		{"mcl_nether:nether_wart_item", "mcl_nether:nether_wart_item", "mcl_nether:nether_wart_item"},
	}
})

-- TODO register stonecutter recipe for chiseled nether brick when it is added
mcl_stonecutter.register_recipe("mcl_nether:quartz_block", "mcl_nether:quartz_chiseled")
mcl_stonecutter.register_recipe("mcl_nether:quartz_block", "mcl_nether:quartz_pillar")

dofile(minetest.get_modpath(minetest.get_current_modname()).."/nether_wart.lua")
dofile(minetest.get_modpath(minetest.get_current_modname()).."/lava.lua")

-- Keep legacy IDs readable, but make dimension-exclusive content unobtainable.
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
local function is_restricted(name)
	for _, prefix in ipairs(restricted_prefixes) do
		if name:sub(1, #prefix) == prefix then
			return true
		end
	end
	for _, itemname in ipairs(restricted_derived_items) do
		if name == itemname then
			return true
		end
	end
	return false
end

local function apply_restrictions()
	for name, def in pairs(minetest.registered_items) do
		if is_restricted(name) then
			local groups = table.copy(def.groups or {})
			groups.not_in_creative_inventory = 1
			groups.not_in_craft_guide = 1
			local override = {groups = groups}
			if minetest.registered_nodes[name] then
				override.drop = ""
				-- Enchantments use separate drop definitions. A blank ordinary
				-- drop alone does not make a legacy ore unobtainable.
				override._mcl_silk_touch_drop = false
				override._mcl_fortune_drop = false
				override._mcl_shears_drop = false
				override._vl_crushing_drop = false
			end
			minetest.override_item(name, override)
			-- This includes recipes registered by other mods, such as Nether blocks.
			minetest.clear_craft({output = name})
		end
	end

	-- Remove recipes for ordinary Overworld items that require Nether quartz.
	minetest.clear_craft({output = "mesecons_solarpanel:solar_panel_off"})
	minetest.clear_craft({output = "mcl_observers:observer_off"})
	minetest.clear_craft({output = "mcl_comparators:comparator_off_comp"})
	minetest.clear_craft({output = "mesecons_lightstone:lightstone_off"})
	minetest.clear_craft({output = "mcl_core:diorite"})
	minetest.clear_craft({recipe = {"mcl_core:diorite", "mcl_nether:quartz"}})

	-- The stonecutter uses its own recipe table, separate from Luanti crafts.
	for input, outputs in pairs(mcl_stonecutter.registered_recipes) do
		if is_restricted(input) then
			mcl_stonecutter.registered_recipes[input] = nil
		else
			for output in pairs(outputs) do
				if is_restricted(output) then
					outputs[output] = nil
				end
			end
		end
	end
end

-- Apply to this mod's registrations immediately so its tests and any early
-- consumers see the disabled legacy items. Reapply after all mods register to
-- catch derived blocks and recipes added by dependent mods.
apply_restrictions()
minetest.register_on_mods_loaded(apply_restrictions)
if vl_unittests.enabled then
	vl_unittests.test_final("final legacy restrictions cover all mod registrations", function()
		for name, def in pairs(minetest.registered_items) do
			if is_restricted(name) then
				assert(def.groups.not_in_creative_inventory == 1, name .. ": visible in creative")
				assert(def.groups.not_in_craft_guide == 1, name .. ": visible in craft guide")
				assert(not minetest.get_all_craft_recipes(name), name .. ": legacy recipe survived")
				if minetest.registered_nodes[name] then
					assert(def.drop == "", name .. ": normal drop survived")
					assert(not def._mcl_silk_touch_drop and not def._mcl_fortune_drop
						and not def._mcl_shears_drop and not def._vl_crushing_drop,
						name .. ": special tool drop survived")
				end
			end
		end
		for input, outputs in pairs(mcl_stonecutter.registered_recipes) do
			assert(not is_restricted(input), input .. ": legacy stonecutter input survived")
			for output in pairs(outputs) do
				assert(not is_restricted(output), output .. ": legacy stonecutter output survived")
			end
		end
	end)
end

local modpath = minetest.get_modpath(minetest.get_current_modname())
if vl_unittests.enabled then
	dofile(modpath .. "/tests.lua")
end
