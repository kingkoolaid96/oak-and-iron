# Rebrand validation checklist

Run this checklist before merging the rebrand into master, and repeat the relevant checks after incorporating master into the standalone launcher branch. Record the exact commit, Luanti version, OS, commands, logs and results. A check that was not run is not a pass.

## Static checks

- From the repository root, run `python3 tools/check_rebrand.py`.
- Parse all changed Lua source with the project's supported Lua tooling; run inherited unit tests using the pinned Luanti engine. Compare against master and investigate new failures.
- Confirm the registered mod names, dependency lists, item/entity IDs and persisted world settings have not been renamed as a branding operation.
- Regenerate the credits using `lua tools/generate_ingame_credits.lua`; review the diff for attribution consistency.
- In a disposable checkout, regenerate the new branding images with `python3 tools/generate_oak_and_iron_branding.py` using DejaVu Serif and FFmpeg; check transparency, sizing, readability, licensing and clean output.

## Game and save compatibility

1. Install this branch under `games/oak_and_iron` using the same pinned Luanti engine as the launcher. Confirm it appears as Oak & Iron. Verify `luanti --gameid list` lists `oak_and_iron`.
2. Create a fresh world using a fixed seed and mapgen. Check `world.mt` for `gameid = oak_and_iron`, and map metadata for the inherited `vl_world_version` and `vl_world_initial_version` values. Check `/ver` for separate public and mapgen versions.
3. On a separate installation of master, create a baseline world with the same seed, mapgen and settings. Compare representative generated chunks, structures and ores using equivalent coordinates and generation order. Do not compare raw database bytes.
4. Load a backed-up copy of a compatible existing world with the same game ID. Confirm that its existing `vl_world_version`, `vl_world_initial_version` and `vl_world_initial_luanti_version` values are preserved; generate new chunks and inspect boundaries. Never change these settings just to match the public version.
5. Mine/place blocks, craft tools, farm, fight mobs, use inventory and containers, save, exit, restart, and confirm persistence. Repeat in multiplayer with a dedicated server.
6. Test the Help and Creative Mode screens, `/announcements` and the release archive, including returning players with the old provider metadata. The provider API ID remains `voxelibre` internally; only Oak & Iron releases are shown by default. A new release may be shown once to returning players. Check credits and both new images, including an alternate locale.
7. Test the final combined launcher branch: create a world, close/reopen it, join a server, verify both branches use the same ID and resolve the `game.conf` merge in favor of separate public and mapgen versions.

## Migration

There is no validated automatic migration for worlds created with another game ID. Do not modify original saves or silently bypass the launcher's world-ID check. If migration is desired, document a separate tested procedure using a backup and isolated copy, with the source and target versions, existing mapgen metadata, mod dependencies, inventory, entities, and player state verified. Keep the original world available for rollback.

## Release gate

Do not merge or publish based solely on the static checks. Review runtime results, original attribution, free licenses and bundled dependency notices. Record outstanding issues and obtain maintainer approval.
