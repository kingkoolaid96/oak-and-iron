from pathlib import Path

REPO = Path(__file__).resolve().parents[1]




def test_deprecated_compass_image_wrapper_is_removed():
    source = (REPO / "mods/ITEMS/mcl_compass/init.lua").read_text()
    api = (REPO / "mods/ITEMS/mcl_compass/API.md").read_text()
    assert "function mcl_compass.get_compass_image" not in source
    assert "get_compass_image" not in api


def test_deprecated_potion_effect_wrappers_are_removed():
    source = (REPO / "mods/ITEMS/mcl_potions/functions.lua").read_text()
    api = (REPO / "mods/ITEMS/mcl_potions/API.md").read_text()
    wrappers = [
        "strength_func", "leaping_func", "weakness_func", "swiftness_func",
        "slowness_func", "withering_func", "poison_func", "regeneration_func",
        "invisiblility_func", "water_breathing_func", "fire_resistance_func",
        "night_vision_func", "bad_omen_func",
    ]
    for wrapper in wrappers:
        assert f"mcl_potions.{wrapper}" not in source
        assert f"mcl_potions.{wrapper}" not in api


def test_unused_deprecated_bonemeal_and_core_api_shims_are_removed():
    dye = (REPO / "mods/ITEMS/mcl_dye/init.lua").read_text()
    bonemeal = (REPO / "mods/ITEMS/mcl_bone_meal/init.lua").read_text()
    core = (REPO / "mods/ITEMS/mcl_core/functions.lua").read_text()
    for name in ("mcl_dye.add_bone_meal_particle", "mcl_dye.register_on_bone_meal_apply"):
        assert name not in dye
    for name in ("mcl_bone_meal.bone_meal_callbacks", "mcl_bone_meal.register_on_bone_meal_apply", "legacy_apply_bone_meal"):
        assert name not in bonemeal
    for name in ("mcl_core.get_grass_block_type", "mcl_core.get_foliage_block_type", "mcl_core.get_water_block_type"):
        assert name not in core


def test_deprecated_mob_spawn_specific_wrapper_is_removed():
    source = (REPO / "mods/ENTITIES/mcl_mobs/spawning.lua").read_text()
    assert "function mcl_mobs:spawn_specific" not in source
    assert "---@deprecated" not in source
