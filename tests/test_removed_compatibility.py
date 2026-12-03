from pathlib import Path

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
    import re

    assert not re.search(r'"mcl_potions:[a-z_]+_arrow"', villager)
    assert '"mcl_bows:arrow"' in villager
    for source in (villager, enchanting, playerplus):
        assert "soul_speed" not in source
    assert '"swift_sneak"' in villager
    assert "mcl_chests:ender_chest" not in mvps
    assert "local calcite = {}" not in geode
