from pathlib import Path
import re

REPO = Path(__file__).resolve().parents[1]


def tracked_game_files():
    return [
        path for path in REPO.rglob("*")
        if path.is_file() and ".git" not in path.parts
        and not any(part in {"node_modules", "vendor", "build", "dist"} for part in path.parts)
    ]


def test_vl_legacy_module_and_references_are_removed():
    assert not (REPO / "mods/CORE/vl_legacy").exists()
    matches = [
        f"{path.relative_to(REPO)}:{line_number}"
        for path in tracked_game_files()
        if path.suffix in {".lua", ".conf", ".md", ".txt"}
        for line_number, line in enumerate(path.read_text(errors="replace").splitlines(), 1)
        if "vl_legacy" in line
    ]
    assert matches == [], "vl_legacy references remain: " + ", ".join(matches)


def test_upstream_itemstack_conversions_are_removed():
    files = [
        REPO / "mods/ITEMS/vl_fireworks/rockets.lua",
        REPO / "mods/ITEMS/mcl_books/init.lua",
    ]
    for path in files:
        assert "register_item_conversion" not in path.read_text(), path.relative_to(REPO)


def test_sign_world_migration_is_removed():
    signs = REPO / "mods/ITEMS/mcl_signs"
    assert not (signs / "compat.lua").exists()
    assert '"compat"' not in (signs / "init.lua").read_text()


def test_shield_and_banner_pattern_migrations_are_removed():
    shields = REPO / "mods/ITEMS/mcl_shields"
    banners = REPO / "mods/ITEMS/mcl_banners"
    assert not (shields / "legacy_patterns.lua").exists()
    assert "import_legacy_pattern_layers" not in (shields / "patterns.lua").read_text()
    assert "register_pattern_migration" not in (banners / "init.lua").read_text()
    assert "migrate_pattern_layers" not in (banners / "init.lua").read_text()


def test_retained_mapgen_and_crafting_do_not_reference_removed_content():
    paths = [
        "mods/MAPGEN/mcl_terrain_features/geode.lua",
        "mods/ITEMS/mcl_campfires/register.lua",
        "mods/ITEMS/REDSTONE/mesecons_pressureplates/init.lua",
        "mods/ITEMS/REDSTONE/mesecons_button/init.lua",
        "mods/ITEMS/mcl_sculk/init.lua",
        "mods/ITEMS/mcl_lanterns/init.lua",
    ]
    for relative in paths:
        text = (REPO / relative).read_text()
        for namespace in ("mcl_nether:", "mcl_end:", "mcl_blackstone:", "mcl_crimson:"):
            assert namespace not in text, f"{relative} still references {namespace}"


def test_retained_creatures_and_ice_have_no_dimension_specific_branches():
    rover = (REPO / "mods/ENTITIES/mobs_mc/rover.lua").read_text()
    ice = (REPO / "mods/ITEMS/mcl_core/nodes_base.lua").read_text()
    assert 'dimension = "end"' not in rover
    assert "mg_end_min" not in rover and "mg_end_max" not in rover
    assert 'dim ~= "nether"' not in ice


def test_retired_entity_conversion_support_is_removed():
    mobs = REPO / "mods/ENTITIES/mcl_mobs"
    assert not (mobs / "compat.lua").exists()
    assert "compat.lua" not in (mobs / "init.lua").read_text()
    for path in [mobs / "init.lua", mobs / "api.lua", mobs / "api.txt"]:
        text = path.read_text()
        assert "register_conversion" not in text
        assert "_convert_to" not in text
        assert "strip_staticdata" not in text
    for path in [REPO / "mods/ENTITIES/mobs_mc/stalker.lua", REPO / "mods/ENTITIES/mobs_mc/rover.lua"]:
        assert "register_conversion" not in path.read_text()
        assert 'register_alias("mobs_mc:creeper"' not in path.read_text()


def test_item_frame_and_spawner_conversion_paths_are_removed():
    frames = REPO / "mods/ITEMS/mcl_itemframes"
    assert not (frames / "compat.lua").exists()
    assert "compat.lua" not in (frames / "init.lua").read_text()
    spawners = (REPO / "mods/ITEMS/mcl_mobspawners/init.lua").read_text()
    assert "_convert_to" not in spawners
    assert "convert_to" not in spawners




def test_unneeded_compatibility_aliases_and_migrations_are_removed():
    forbidden = {
        "mods/ITEMS/mcl_books/init.lua": ["get_metadata", "Backwards-compability with MCL2"],
        "mods/ITEMS/mcl_jukebox/init.lua": ["mcl_jukebox:record_1"],
        "mods/MAPGEN/mcl_dungeons/init.lua": ["mcl_jukebox:record_1\"", "mcl_jukebox:record_4\""],
        "mods/ITEMS/mcl_throwing/locale/template.txt": ["Ender Pearl", "ender_pearl.lua"],
        "mods/ITEMS/mcl_maps/colors.json": ["mcl_fences:nether_brick_fence"],
        "tools/colors.txt": ["mcl_fences:nether_brick_fence"],
        "mods/ENTITIES/mcl_minecarts/API.md": ["`legacy`", "ignore_neightbor_connections"],
        "mods/ITEMS/mcl_armor_stand/init.lua": ["3d_armor_stand:"],
        "mods/ITEMS/mcl_wool/init.lua": ["mcl_wool:dark_blue", "Backwards compatibility"],
        "mods/ITEMS/mcl_wool/README.txt": ["backward-compatible"],
        "mods/ITEMS/mcl_core/functions.lua": ["replace_legacy_dry_grass"],
        "mods/ITEMS/mcl_mushrooms/huge.lua": ["replace_legacy_mushroom_caps", "mushroom_block_cap_full"],
        "mods/ITEMS/vl_sus_stew/init.lua": ["mcl_sus_stew:"],
        "mods/PLAYER/mcl_cozy/init.lua": ["mcl_cozy.pos", "backwards compatibility w/ mcl_cozy"],
        "mods/PLAYER/mcl_spawn/init.lua": ["function mcl_spawn.set_spawn_pos"],
    }
    for relative, identifiers in forbidden.items():
        source = (REPO / relative).read_text()
        for identifier in identifiers:
            assert identifier not in source, f"{relative} retains {identifier}"


def test_retained_gameplay_has_no_unreachable_dimension_branches():
    paths_and_ids = {
        "mods/ENTITIES/mcl_falling_nodes/init.lua": ["mcl_portals:"],
        "mods/CORE/mcl_explosions/init.lua": ["mcl_end:crystal"],
        "mods/HUD/mcl_experience/bottle.lua": ["mcl_portals:"],
        "mods/ITEMS/mcl_buckets/fishbuckets.lua": ["mcl_portals:"],
        "mods/ITEMS/mcl_buckets/init.lua": ["mcl_portals:"],
        "mods/ITEMS/mcl_torches/api.lua": ["mcl_nether:", "mcl_end:", "mcl_portals:"],
        "mods/ITEMS/mcl_bamboo/bamboo_base.lua": ["mcl_nether:"],
        "mods/ITEMS/REDSTONE/mesecons_mvps/init.lua": ["mcl_portals:", "mcl_end:", "mcl_nether:"],
        "mods/ITEMS/REDSTONE/mesecons_noteblock/init.lua": ["mcl_nether:"],
        "mods/PLAYER/mcl_playerplus/init.lua": ["mcl_nether:", "mcl_portals:"],
        "mods/ENTITIES/mobs_mc/rover.lua": ["mcl_portals_particle"],
        "mods/ENTITIES/mobs_mc/villager.lua": ["mcl_portals_open_end_portal"],
        "mods/ITEMS/vl_hollow_logs/recipes.lua": ["mcl_crimson:"],
        "mods/ITEMS/vl_hollow_logs/API.md": ["mcl_crimson:"],
    }
    for relative, identifiers in paths_and_ids.items():
        source = (REPO / relative).read_text()
        for identifier in identifiers:
            assert identifier not in source, f"{relative} retains {identifier}"


def test_removed_dimension_trades_enchantment_and_dead_references():
    villager = (REPO / "mods/ENTITIES/mobs_mc/villager.lua").read_text()
    enchanting = (REPO / "mods/ITEMS/mcl_enchanting/enchantments.lua").read_text()
    playerplus = (REPO / "mods/PLAYER/mcl_playerplus/init.lua").read_text()
    mvps = (REPO / "mods/ITEMS/REDSTONE/mesecons_mvps/init.lua").read_text()
    geode = (REPO / "mods/MAPGEN/mcl_terrain_features/geode.lua").read_text()
    assert not re.search(r'"mcl_potions:[a-z_]+_arrow"', villager)
    assert '"mcl_bows:arrow"' in villager
    for source in (villager, enchanting, playerplus):
        assert "soul_speed" not in source
    assert '"swift_sneak"' in villager
    assert "mcl_chests:ender_chest" not in mvps
    assert "local calcite = {}" not in geode


def test_deleted_api_references_do_not_survive_in_other_mods():
    """Check every Lua mod, not only the file defining each deleted API."""
    removed = {
        "mcl_mobs": ("register_conversion", "strip_staticdata", "spawn_specific"),
        "mcl_banners": ("register_pattern_migration", "migrate_pattern_layers"),
        "mcl_shields": ("migrate_pattern_layers", "import_legacy_pattern_layers"),
        "mcl_dye": ("add_bone_meal_particle", "register_on_bone_meal_apply"),
        "mcl_bone_meal": ("register_on_bone_meal_apply", "bone_meal_callbacks"),
        "mcl_core": ("get_grass_block_type", "get_foliage_block_type", "get_water_block_type"),
        "mcl_compass": ("get_compass_image",),
        "mcl_spawn": ("set_spawn_pos",),
        "mcl_potions": (
            "strength_func", "leaping_func", "weakness_func", "swiftness_func",
            "slowness_func", "withering_func", "poison_func", "regeneration_func",
            "invisiblility_func", "water_breathing_func", "fire_resistance_func",
            "night_vision_func", "bad_omen_func",
        ),
    }
    patterns = [
        re.compile(r"\b" + re.escape(module) + r"\s*[.:]\s*" + re.escape(member) + r"\b")
        for module, members in removed.items()
        for member in members
    ]
    failures = []
    for path in (REPO / "mods").rglob("*.lua"):
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            if line.lstrip().startswith("--"):
                continue
            for pattern in patterns:
                if pattern.search(line):
                    failures.append(f"{path.relative_to(REPO)}:{number}: {line.strip()}")
                    break
    assert not failures, "Deleted API references:\n" + "\n".join(failures)


def test_removed_soul_speed_has_no_remaining_translation_entries():
    locale = REPO / "mods/ITEMS/mcl_enchanting/locale"
    for path in locale.iterdir():
        if path.suffix in {".tr", ".txt"}:
            source = path.read_text(encoding="utf-8")
            assert "Soul Speed=" not in source, path
            assert "Increases walking speed on soul sand" not in source, path


def test_removed_soul_speed_is_not_referenced_by_gameplay_or_loot():
    matches = [
        f"{path.relative_to(REPO)}:{line_number}"
        for path in (REPO / "mods").rglob("*.lua")
        for line_number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1)
        if "soul_speed" in line
    ]
    assert matches == [], "Removed Soul Speed references remain: " + ", ".join(matches)


def test_removed_wither_skeleton_head_has_no_live_lua_references():
    matches = []
    for path in (REPO / "mods").rglob("*.lua"):
        relative = path.relative_to(REPO)
        if relative.parts[:3] == ("mods", "CORE", "oak_content_audit"):
            continue
        for line_number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            if "mcl_heads:wither_skeleton" in line:
                matches.append(f"{relative}:{line_number}: {line.strip()}")
    assert not matches, "Removed wither skeleton head references remain:\n" + "\n".join(matches)


def schematic_palette(path):
    """Decode the uncompressed name table of a Luanti MTS v1-v4 schematic."""
    import struct

    data = path.read_bytes()
    assert data[:4] == b"MTSM", path
    version, x, y, z = struct.unpack_from(">4H", data, 4)
    assert 1 <= version <= 4 and min(x, y, z) > 0, path
    offset = 12 + (y if version >= 3 else 0)
    count, = struct.unpack_from(">H", data, offset)
    offset += 2
    names = []
    for _ in range(count):
        size, = struct.unpack_from(">H", data, offset)
        offset += 2
        assert offset + size <= len(data), path
        names.append(data[offset:offset + size].decode("utf-8"))
        offset += size
    assert offset < len(data), path
    return names


def test_active_schematics_do_not_reference_removed_dimensions():
    paths = sorted((REPO / "mods").rglob("*.mts"))
    assert paths, "No schematics found"
    retired = re.compile("^(?:mcl_(?:nether|end|blackstone|crimson|portals|beacons):|mcl_beds:respawn_anchor|mcl_chests:(?:ender_chest|.*_shulker_box)|mcl_campfires:soul_campfire|mcl_lanterns:soul_lantern|mcl_heads:wither_skeleton|mcl_flowerpots:flower_pot_(?:crimson_|warped_|wither_rose)|mcl_signs:(?:standing|wall)_sign_(?:crimson|warped)|mcl_stairs:(?:stair|slab)_(?:blackstone|nether_brick|red_nether_brick|crimson_hyphae_wood|warped_hyphae_wood|end_bricks|purpur_block|quartz_smooth|quartzblock)|mcl_walls:(?:endbricks|netherbrick|rednetherbrick)|mclx_fences:|mcl_fences:nether_brick_fence|mesecons_button:button_(?:crimson_hyphae_wood|warped_hyphae_wood|polished_blackstone)|mesecons_pressureplates:pressure_plate_(?:crimson_hyphae_wood|warped_hyphae_wood|polished_blackstone)|vl_hollow_logs:(?:stripped_)?(?:crimson|warped)_hyphae)")
    for path in paths:
        for name in schematic_palette(path):
            assert not retired.search(name), f"{path.relative_to(REPO)} retains {name}"


def test_removed_soul_variants_are_not_registered_or_used_by_helpers():
    torches = (REPO / "mods/ITEMS/mcl_torches/api.lua").read_text()
    campfires = (REPO / "mods/ITEMS/mcl_campfires/register.lua").read_text()
    lanterns = (REPO / "mods/ITEMS/mcl_lanterns/register.lua").read_text()
    mvps = (REPO / "mods/ITEMS/REDSTONE/mesecons_mvps/init.lua").read_text()
    map_colors = (REPO / "mods/ITEMS/mcl_maps/colors.json").read_text()
    assert "soul_fire" not in torches and "flame_type" not in torches
    assert "soul" not in campfires and "soul" not in lanterns
    assert "mcl_campfires:soul_campfire" not in mvps
    for item in (
        "mcl_campfires:soul_campfire",
        "mcl_lanterns:soul_lantern",
        "mcl_flowerpots:flower_pot_crimson_fungus",
        "mcl_flowerpots:flower_pot_warped_fungus",
        "mesecons_button:button_crimson_hyphae_wood_off",
        "mesecons_pressureplates:pressure_plate_warped_hyphae_wood_off",
    ):
        assert item not in map_colors, item


def test_torch_construction_calls_particle_initializers():
    api = (REPO / "mods/ITEMS/mcl_torches/api.lua").read_text()
    registration = (REPO / "mods/ITEMS/mcl_torches/register.lua").read_text()
    assert "set_flames" not in api
    assert "flame_type" not in registration
    for orientation in ("floor", "wall"):
        assert re.search(
            r"on_construct\s*=\s*function\(pos\)\s*if def\.particles then\s*"
            + f"spawn_flames_{orientation}" + r"\(pos\)", api
        )


def test_cartography_contains_no_retired_dimension_nodes():
    import json

    retired = re.compile("^(?:mcl_(?:nether|end|blackstone|crimson|portals|beacons):|mcl_beds:respawn_anchor|mcl_chests:(?:ender_chest|.*_shulker_box)|mcl_campfires:soul_campfire|mcl_lanterns:soul_lantern|mcl_heads:wither_skeleton|mcl_flowerpots:flower_pot_(?:crimson_|warped_|wither_rose)|mcl_signs:(?:standing|wall)_sign_(?:crimson|warped)|mcl_stairs:(?:stair|slab)_(?:blackstone|nether_brick|red_nether_brick|crimson_hyphae_wood|warped_hyphae_wood|end_bricks|purpur_block|quartz_smooth|quartzblock)|mcl_walls:(?:endbricks|netherbrick|rednetherbrick)|mclx_fences:|mcl_fences:nether_brick_fence|mesecons_button:button_(?:crimson_hyphae_wood|warped_hyphae_wood|polished_blackstone)|mesecons_pressureplates:pressure_plate_(?:crimson_hyphae_wood|warped_hyphae_wood|polished_blackstone)|vl_hollow_logs:(?:stripped_)?(?:crimson|warped)_hyphae)")
    colors = json.loads((REPO / "mods/ITEMS/mcl_maps/colors.json").read_text())
    mapper = (REPO / "tools/colors.txt").read_text().splitlines()
    names = list(colors) + [
        line.split()[0] for line in mapper
        if line.strip() and not line.lstrip().startswith("#")
    ]
    assert not [name for name in names if retired.search(name)]

def test_legacy_armor_alias_file_and_loader_are_removed():
    armor = REPO / "mods/ITEMS/mcl_armor"
    assert not (armor / "alias.lua").exists()
    assert '"/alias.lua"' not in (armor / "init.lua").read_text()


def test_mapgen_ore_flag_is_independent_of_decoration_flag():
    source = (REPO / "mods/MAPGEN/mcl_mapgen_core/api.lua").read_text()
    assert re.search(r"elseif\s+ore\s+then\s+ore_used\s*=\s*true", source)
    assert not re.search(r"elseif\s+deco\s+then\s+ore_used\s*=\s*true", source)


def test_fall_trace_handles_zero_velocity():
    source = (REPO / "mods/PLAYER/mcl_playerplus/init.lua").read_text()
    assert "v_axis_max > 0 and vector.divide(velocity, v_axis_max) or vector.zero()" in source

def test_retired_gliding_has_no_active_lua_references():
    matches = []
    for path in (REPO / "mods").rglob("*.lua"):
        relative = path.relative_to(REPO)
        if relative.parts[:3] == ("mods", "CORE", "oak_content_audit"):
            continue
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            if line.lstrip().startswith("--"):
                continue
            if re.search(r"\belytra\b|elytra_|_elytra\b|ely_rocket", line, re.I):
                matches.append(f"{relative}:{number}: {line.strip()}")
    assert not matches, "Retired gliding references remain:\n" + "\n".join(matches)
    assert "mcl_elytra_" not in (REPO / "settingtypes.txt").read_text()
