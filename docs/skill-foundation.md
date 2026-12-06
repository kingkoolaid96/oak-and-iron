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

Normal hold-to-dig controls, tool-tier requirements, base drops, Fortune, Silk Touch and tool wear remain in place. Skill changes only pickaxe dig speed and the grade of extracted ore. No skill-based drop quantity, durability or harvest-tier change is introduced.

- Speed multiplier: 1 + (level - 1) / 99, from 1x at level 1 to 2x at level 100. Applied to pickaxe dig groups only, after existing enchantment and potion calculations; other capabilities are preserved. The wielded tool's cached modifier is refreshed for its current holder on punch and a 0.1-second check; an excessive cached bonus blocks a dig until refreshed.
- Quality: one server-side integer grade per qualifying ore block, calculated before skill gain. The midpoint is round(0.8 * mining level + 0.2 * (pickaxe tier * 20)). Two independent uniform integer rolls in midpoint ±10 (clamped to 1–100) are averaged and rounded down, favouring the middle. All units from a block share the grade. Existing harvest requirements still apply. The pickaxe's existing material/harvest tier (wood 1, gold 2, stone 3, iron 4, diamond 5) stands in for future crafted-tool quality. These values are provisional.
- Extracted coal, raw copper/iron/gold, lapis, redstone, emerald and diamond carry oak_quality:value ItemStack metadata and a visible tooltip. Silk Touch blocks are not graded. Ordinary stacking remains exact-match only; players may explicitly blend graded stacks of the same item using /mixore. No conversion or smelting quality propagation is implemented yet.
- Manual blending: type /mixore to list graded main-inventory slots, then /mixore <source slot> <destination slot>. Transfer only as many units as fit; the remaining source retains its original grade. Destination quality is the count-weighted average, rounded down to hundredths to prevent quality creation through repeated rounding. Different item types, ungraded ores, conflicting metadata and full destinations are rejected. There is no automatic blending and no inventory GUI yet. Existing whole-number quality metadata stays readable.
- Difficulty: coal 5; stone/sandstone 10; granite/andesite/diorite 15; copper/tuff 20; deepslate 25; iron 35; lapis 40; redstone 50; gold 55; obsidian 65; emerald 75; diamond 85. Deepslate ore variants add 5. All values are provisional.
- XP is awarded after node removal, only for supported natural blocks mined directly by a noncreative player using a pickaxe capable of harvesting the block. Player-placed eligible blocks and stone/obsidian created by the lava-cooling ABM are marked with node metadata and excluded from XP and grade. Indirect mining and non-player drops are excluded. This is a practical first-pass provenance check, not a complete mapgen origin database: blocks placed before the pilot or by other mods without placement callbacks cannot always be distinguished. Test fresh worlds.
- Tool capability caching uses the existing item metadata mechanism. Multiplayer transfer, rapid switching, enchantments and potion interactions require live playtesting. Existing smelting and compression recipes may discard grades; metallurgy and quality-aware crafting will address that separately.

Nine additional Lua tests cover speed scope, actual harvest tiers, grade serialization and stack splitting, actual engine dig time/wear invariants, cache removal, quality roll bounds, weighted blending, capacity and metadata validation, and selected-slot inventory changes. Real player reconnect/restart, protected digs, place/dig loops, normal/enchanted pickaxes, item transfer and actual quality drops must still be exercised in-game.
