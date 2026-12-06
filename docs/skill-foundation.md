# Oak & Iron skill foundation

Status: foundation preview. Mining is registered, but no actual mining, crafting or combat action awards XP yet. Existing gameplay is unchanged. Open the read-only skill overview with /skills while online.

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

Next: integrate mining as a vertical slice. Define eligible natural nodes and server-derived difficulty, decide how tool tier and skill affect effectiveness, prevent artificial resource grinding, verify actual node removal, and test both successful and rejected actions. Item quality and the rest of the skills follow after this pilot is validated.
