# Oak & Iron — Game Design

Living design document. Last updated: 2026-12-01.

This records agreed design decisions, not a list of implemented features. Tentative ideas and unresolved details are identified separately.

## Direction

- Make and have fun. The Rule of Fun comes first; realism and depth only matter if they make the game enjoyable.
- A persistent, self-hosted, low-fantasy medieval voxel sandbox RPG.
- Wurm Online and Wurm Unlimited are the primary inspirations; Vintage Story is a lesser inspiration for crafting and survival, and BitCraft Online is a reference for skill organization and economy.
- No mandatory storyline, quest progression, final boss or victory condition.
- Build on VoxeLibre and Luanti using integrated Lua gameplay modules. Preserve upstream licenses, attribution and contributor credits.
- Oak & Iron is a one-person development project with heavy AI assistance.
- No slogan.

## Development approach

Keep the game playable throughout development so the maintainer and friends can invest in a persistent world as features are added. Prefer incremental changes and avoid unnecessary engine modifications.

Initial milestones:
1. Establish Oak & Iron's identity and verify the game runs.
2. Remove the End, Nether, Ender Dragon, Wither, associated portals and exclusive endgame content, including the game-completion sequence. Resolve dependencies and retain original contributor credits.
3. Establish a permanent playable world, separate testing environment and backups.
4. Implement persistent use-based skills; develop other gameplay systems incrementally.

Avoid planned world wipes. Test updates before deployment, back up world and player data, and preserve progress through compatible updates and data migrations wherever practicable.

## Skills

The current list is exactly 14 skills. Prefer broad parent skills over niche skills. Do not add or merge skills without an explicit design decision.

| Gathering | Crafting | General |
| --- | --- | --- |
| Mining | Smithing | Scholar |
| Forestry | Carpentry | Cooking |
| Foraging | Masonry | |
| Fishing | Tailoring | |
| Farming | Leatherworking | |
| Animal Husbandry | Butchering | |

### Progression

- Skills improve through practical use.
- Each individual skill caps at 100.
- No total character skill cap.
- No skill decay.
- Progression becomes increasingly difficult at higher levels.
- Reaching 100 should represent several months to potentially a year of dedicated play.
- Specialization emerges from investment of time rather than artificial restrictions.

### Skill scope

- Smithing encompasses metal tool, weapon and armor craftsmanship, including structural fittings.
- Carpentry encompasses woodworking, bowmaking, fletching, wooden buildings, furniture, carts, wagons and shipbuilding.
- Masonry encompasses stonecutting, stone buildings, foundations, brickwork and fortifications.
- Construction is a gameplay activity, not a separate skill; wooden and stone construction use Carpentry and Masonry respectively.
- Farming includes herbal cultivation.
- Animal Husbandry includes taming, breeding and animal care; it remains separate from Farming.
- Scholar focuses primarily on enchanting, alongside maps, books, almanacs and recipes. Enchanting should fit the low-fantasy setting; exact mechanics are TBD. Foraging is its primary gathering counterpart, with other materials supplied as needed.
- Hunting, sailing and lockpicking are activities, not separate skills.

## Craftsmanship and construction

Item quality, material quality and item improvement are planned systems. Exact formulas and quality ranges are TBD.

### Housing and vehicles

- Proper housing should be more attractive and useful than makeshift shelters built by stacking ordinary blocks. Retain basic voxel block placement.
- Use modular structural framing and progressive assembly to allow creative layouts within a controlled building process. Wooden and stone components use Carpentry and Masonry respectively.
- Houses, carts, wagons and vessels do not require craftable blueprint items. A construction layout or frame is a building interface, not a Scholar-produced prerequisite.
- Relevant skill, material quality and tool quality should influence available components and finished quality. Exact building rules and housing benefits are TBD.
- Preserve the existing rule against automatic building decay.

### Shipbuilding

Shipbuilding is part of Carpentry. Its depth comes from physically watching a project take shape, not complicated engineering interfaces.

- A ship under construction is a persistent physical object in the world.
- Players add components over time, such as framework, planks, deck, rigging and sails, as appropriate to the vessel.
- The unfinished model visibly changes as components are added.
- Construction can be resumed across play sessions.
- Novices can build modest fishing boats; masters can build impressive large vessels that take days of work.
- Cooperative construction is a desired feature.
- Vessel types, requirements and component lists are TBD.

## Carry weight and durability

- Items have weight; excessive carried weight reduces mobility.
- Carts, pack animals and ships provide meaningful transportation capacity.
- Tools and equipment deteriorate meaningfully through use, making maintenance and repair worthwhile.
- Higher-quality craftsmanship should improve durability.
- No passive equipment decay or automatic building decay.
- Food spoilage with generous timers is planned; timing is TBD.

## Property and abandonment

- Active player property is protected from unauthorized destruction.
- A configurable server inactivity threshold determines when an inactive player's belongings become destructible by others.
- The threshold is based on elapsed time since the owner last logged in, and login resets it.
- Abandoned buildings, vessels and other belongings can be dismantled or destroyed by other players.
- Property does not automatically disappear or decay when abandoned.
- Default threshold, ownership rules and protection implementation are TBD.

## Lockpicking

- Lockpicking is an activity, not a character skill.
- Success probability is determined by lockpick quality, not character skill.
- Smithing governs crafted lockpick quality.
- Lockpicks deteriorate through use.
- Lockpicking cannot bypass active property protection; abandoned property and eligible world-generated locks can be picked.
- Exact probability and durability formulas are TBD.

## Exploration and world-generated objects

- Generate discoverable chests, vehicles and boats of varying sizes (where applicable), quality and value.
- Chests may be locked or unlocked and contain loot of varying value.
- Discovered vehicles and vessels may be usable, repairable or salvageable depending on condition.
- Include procedurally generated dungeons with varying layouts, sizes and difficulty, low-fantasy hostile creatures and valuable loot.
- Exploration and dungeons remain optional, not mandatory character progression.
- Balance generated rewards so that discoveries feel worthwhile without undermining player craftsmanship.
- Spawn rates, loot tables and dungeon generation details are TBD.

## Other future considerations

- A native character selection system allowing multiple independent characters under one account. Separate Luanti accounts are sufficient initially.
- Restrained magic and supernatural content; detailed enchanting mechanics under Scholar are TBD.
- Reevaluate inherited achievements, experience, redstone and other Minecraft-inspired mechanics after the initial sandbox cleanup.
- Economy, settlements, additional crafting depth and other gameplay details will be developed as the game evolves.

