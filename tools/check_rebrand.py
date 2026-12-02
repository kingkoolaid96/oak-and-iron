#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Focused static rebrand invariants. Does not execute Luanti."""
from pathlib import Path
import re
import struct

ROOT = Path(__file__).resolve().parents[1]

def read(path):
    return (ROOT / path).read_text(encoding="utf-8")

def require(condition, message):
    if not condition:
        raise SystemExit("FAIL: " + message)

def main():
    config = dict(tuple(part.strip() for part in line.split("=", 1))
                  for line in read("game.conf").splitlines()
                  if "=" in line and not line.lstrip().startswith("#"))
    require(config.get("title") == "Oak & Iron", "public game title")
    require(bool(re.fullmatch(r"\d+\.\d+\.\d+(?:[-+].+)?", config.get("version", ""))),
            "public game version")
    require(bool(config.get("mapgen_version")), "separate mapgen version")
    require(config["version"] != config["mapgen_version"], "public and mapgen versions must be independent")
    versioning = read("mods/CORE/mcl_init/versioning.lua")
    for key in ("vl_world_version", "vl_world_initial_version", "vl_world_initial_luanti_version"):
        require(key in versioning, "missing persisted setting " + key)
    require('game_config:get("mapgen_version")' in versioning, "mapgen version is not read")
    require('core.set_mapgen_setting("vl_world_version", mapgen_version_str, true)' in versioning,
            "new world initialization must use mapgen version")
    for guide in ("GETTING_STARTED.md", "HOW_TO_PLAY.md"):
        require("Rename the extracted folder to `oak_and_iron`" in read(guide),
                guide + " does not use canonical game ID")
    launcher = ROOT / "launcher" / "main.py"
    if launcher.exists():
        require('GAME_ID = "oak_and_iron"' in launcher.read_text(encoding="utf-8"),
                "launcher game ID mismatch")
    for path in ("CREDITS.md", "mods/HUD/mcl_credits/people.lua"):
        credits = read(path)
        for text in ("davedevils", "Wuzzy", "Creator of MineClone", "Creator of VoxeLibre",
                     "Oak & Iron development", "Upstream VoxeLibre maintainer"):
            require(text in credits, path + " missing " + text)
    announcement = read("mods/HUD/vl_announcements/oak_and_iron.lua")
    require('id = "voxelibre"' in announcement and
            'register_announcement("voxelibre",' in announcement,
            "inherited announcement provider ID changed")
    require('name = "Oak & Iron"' in announcement, "announcement display name")
    require('dofile(modpath .. "/oak_and_iron.lua")' in read("mods/HUD/vl_announcements/init.lua"),
            "new announcement file not loaded")
    require(not (ROOT / "mods/HUD/vl_announcements/voxelibre.lua").exists(),
            "historical announcement script should not be loaded")
    require((ROOT / "docs/upstream/voxelibre-announcements.lua").is_file(),
            "historical announcement script missing")
    for filename in ("menu/icon.png", "menu/header.png", "menu/header.1.png",
                     "menu/header.2.png", "menu/header.3.png", "menu/HeaderTemplate.png",
                     "textures/oak_and_iron_icon.png", "textures/oak_and_iron_logo.png"):
        data = (ROOT / filename).read_bytes()
        require(data[:8] == b"\x89PNG\r\n\x1a\n" and data[12:16] == b"IHDR",
                filename + " invalid PNG header")
        width, height = struct.unpack(">II", data[16:24])
        require(width > 0 and height > 0, filename + " invalid dimensions")
        require(filename in read("LEGAL.md"), filename + " missing license notice")
    print("PASS: focused static rebrand invariants (not runtime tests)")

if __name__ == "__main__":
    main()
