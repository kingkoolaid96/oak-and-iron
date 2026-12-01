# Contributing to Oak & Iron

Oak & Iron is an independent, early-development, free/libre medieval fantasy sandbox RPG for Luanti. It is currently maintained as a one-person project with AI assistance. The game's direction and planned systems are described in [README.md](README.md).

## Project channels

Use the [Oak & Iron repository](https://github.com/kingkoolaid96/oak-and-iron), its [issues](https://github.com/kingkoolaid96/oak-and-iron/issues) and [pull requests](https://github.com/kingkoolaid96/oak-and-iron/pulls). Upstream communities are independent projects, not Oak & Iron support channels.

## Development workflow

- Start from current `master` and create a focused development branch.
- Keep changes scoped and reviewable; use descriptive commits and a draft pull request for work in progress.
- Test against a pinned compatible Luanti version. Report exact game commit, engine version, platform, reproduction steps and relevant logs.
- For significant changes, test singleplayer and multiplayer, new worlds and existing compatible world copies. Never experiment on the only copy of a save.
- Merge only after review and successful relevant regression tests.

## Compatibility and identity

Public-facing branding is Oak & Iron. Preserve inherited technical identifiers, filenames with functional references, registered nodes/items/entities, mod dependencies, settings, storage keys and map-generation compatibility unless a deliberate technical change includes migration and tests. The internal game ID is `oak_and_iron`; public version numbering is separate from inherited map-generator versioning.

## 100% FOSS

This is a permanent project requirement. Code, art, models, textures, music, sounds, build tools and distributed dependencies must be freely licensed. New game code uses GPL-3.0-or-later unless a compatible component license is explicitly documented. Original art may use CC0, CC BY or CC BY-SA as appropriate; preserve upstream licenses and attribution for derivative works. Do not import proprietary game assets or resources without verified permission.

For each new third-party asset or dependency, document the source, author, license/version, modifications and required notices. Include editable/source forms where relevant. Preserve original copyright notices, licenses, credits and project history. Do not confuse independent branding with authorship of inherited work.

See [LEGAL.md](LEGAL.md), [CREDITS.md](CREDITS.md), [API.md](API.md), [TEXTURES.md](TEXTURES.md) and [MODELS.md](MODELS.md).
