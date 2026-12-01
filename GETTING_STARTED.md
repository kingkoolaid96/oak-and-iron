# Getting Started

## Installation

Oak & Iron is an early-development game for the [Luanti](https://www.luanti.org/) engine. For now, install it from the project's [GitHub repository](https://github.com/kingkoolaid96/oak-and-iron); it is not yet available from Luanti's online content browser.

1. Install and open Luanti.
2. Download the Oak & Iron source archive from GitHub and extract it.
3. Rename the extracted folder to `oak_and_iron`, then place it (the folder containing `game.conf`) in Luanti's `games` directory. If needed, consult Luanti's documentation for the location of its user data directory on your operating system.
4. Restart Luanti, open **Start Game**, select **Oak & Iron**, create a world, and start playing.

### Game identity and existing worlds

The stable internal game ID is `oak_and_iron` (underscores). The GitHub repository name uses hyphens, but the installed game directory and standalone launcher must use the internal ID. Luanti records that ID in each world's `world.mt`.

For worlds already created under another ID, keep the original installation and world intact. Back up the entire world and test on a separate copy. Do not blindly edit `world.mt` or force an old world to load. Migration from `oak-and-iron`, VoxeLibre or MineClone IDs requires validation of the source version, mod set, map-generator metadata, and saved data; there is no supported automatic migration yet. New worlds should be created under `oak_and_iron`.

## How to play

### Basic controls

Oak & Iron uses Luanti's control scheme. Depending on your platform, the keys or buttons for actions may vary. Open **Settings → Controls** to inspect and adjust them. The **Aux1** or **Special** action is assigned to sprinting.

### Starting out

- Punch a tree and collect its trunk blocks.
- Place a trunk in the 2×2 crafting grid to make planks.
- Arrange four planks in a 2×2 shape to make a crafting table.
- Use the table for a 3×3 crafting grid and consult the crafting guide for recipes.
- Craft a wooden pickaxe to dig stone and collect cobblestone.
- Try different tools and continue exploring, building, and crafting.

### Farming

- Find seeds and craft a hoe.
- Use the hoe on dirt or similar blocks to create farmland.
- Plant seeds on farmland and give them light to grow. Nearby water keeps farmland wet and speeds growth.
- Harvest mature crops for food and seeds.

### Cooking and smelting

- Craft a furnace with eight cobblestone blocks.
- Put a cookable or smeltable item in the upper slot and fuel (such as coal) in the lower slot.
- Check the crafting guide for fuel and recipe details. A blast furnace smelts metal faster; a smoker cooks food faster.

### Additional help

Open the **Help** menu from your inventory for in-game information about gameplay, blocks, and items.

### Special items

The barrier (`mcl_core:barrier`) is useful in creative mode and for adventure-map builders, but is not available through the creative inventory. Use `/giveme mcl_core:barrier` and consult in-game help for details.
