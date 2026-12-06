# Oak & Iron skill foundation

Status: mining pilot. Eligible natural blocks now award mining XP. Crafting and combat skills are not integrated. Open the read-only skill overview with /skills while online.

## Rules (initial tuning, subject to playtesting)

- Every registered skill starts at level 1 and independently caps at 100.
- There is no aggregate skill cap, decay, class restriction or spendable XP pool.
- XP is an integer stored in the player's Luanti metadata, namespaced by stable skill ID; the engine handles player save/load. There is no separate database or upstream-save migration.
- XP needed to reach level L is 10 * (L - 1) * L; thus level 2 requires 20 XP and mastery requires 99,000 XP.
- Difficulty is an integer from 1 to 100. A confirmed completed action at equal difficulty awards 5 XP; more challenging actions award up to 10 XP and easier actions award less. Actions 20 or more levels below the skill yield no XP.
- Optional success probability is 0.5 + (level - difficulty)/100, clamped to 5–95%. Gameplay modules decide when a roll is appropriate; do not roll for all mining actions by default.
- These curves are provisional, not a calibrated estimate of hours to mastery.

## Integration contract

Declare oak_skills as a dependency in the gameplay mod's mod.conf. Register stable IDs and labels during mod load with oak_skills.register_skill("carpentry", {label = "Carpentry"}). Mining is already registered by the foundation.

Use oak_skills.get(player, id) for a fresh snapshot (id, label, level, cumulative xp, progress toward next level, required XP for that level). oak_skills.list(player) returns a sorted array of snapshots. At mastery progress and required are both zero. oak_skills.get_success_chance(player, id, difficulty) returns a probability without changing state.

After a validated action completes, call oak_skills.record_action(player, id, difficulty), which returns the updated snapshot and actual awarded XP. Gameplay code must derive difficulty from authoritative server rules, check privileges/protection, reject creative-mode and automated gains where appropriate, ensure exactly one award per completed action and prevent place/dig or other repeatable exploit loops. The core cannot distinguish real actions from bogus server-side calls. Never award based solely on a client message, a timer, or an attempted action.

## Testing and next milestone

The mod registers tests in vl_unittests, which the existing headless CI runs. Tests cover thresholds, progress, isolation, mocked metadata persistence, caps, challenge, invalid inputs and registry integrity. A real player reconnect and server restart test remains necessary.

## Mining pilot

Normal hold-to-dig controls, tool-tier requirements, base drops, Fortune, Silk Touch and tool wear remain in place. Skill currently changes only pickaxe dig speed and awards mining XP. No skill-based drop quantity, durability or harvest-tier change is introduced.

- Speed multiplier: 1 + (level - 1) / 99, from 1x at level 1 to 2x at level 100. Applied to pickaxe dig groups only, after existing enchantment and potion calculations; other capabilities are preserved. The wielded tool's cached modifier is refreshed for its current holder on punch and a 0.1-second check; an excessive cached bonus blocks a dig until refreshed.
- Difficulty: coal 5; stone/sandstone 10; granite/andesite/diorite 15; copper/tuff 20; deepslate 25; iron 35; lapis 40; redstone 50; gold 55; obsidian 65; emerald 75; diamond 85. Deepslate ore variants add 5. All values are provisional.
- XP is awarded after node removal, only for supported natural blocks mined directly by a noncreative player using a pickaxe capable of harvesting the block. Player-placed eligible blocks and stone/obsidian created by the lava-cooling ABM are marked with node metadata and excluded from XP. Indirect mining and non-player drops are excluded. This is a practical first-pass provenance check, not a complete mapgen origin database: blocks placed before the pilot or by other mods without placement callbacks cannot always be distinguished. Test fresh worlds.
- Tool capability caching uses the existing item metadata mechanism. Multiplayer transfer, rapid switching, enchantments and potion interactions require live playtesting.

Four mining Lua tests cover speed scope, actual harvest tiers, actual engine dig time/wear invariants, and cache removal. Real player reconnect/restart, protected digs, place/dig loops, normal/enchanted pickaxes, item transfer and actual drops must still be exercised in-game.

## Settled design direction (not yet implemented)

Use distinct material tiers rather than numerical item quality. Ordinary ore stacks use existing item identity and stacking rules. Future material access requirements and equipment tiers need a separate design decision before implementation. Smithing will encompass smelting, alloying, forging and repair; no separate metallurgy skill is planned. Experimental worlds containing items from the discarded quality prototype are not migration targets; use a fresh test world.
