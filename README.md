# Little Worlds

A small, native 3D block-building game made with Godot 4. It is a project folder,
not a browser game. The world is larger, blocks have procedural pixel textures,
and each saved world has a deterministic procedural seed that generates its terrain,
caves, ores, trees, decorations, and enemies. Falling off the terrain leads to a safe
landing instead of death or respawning.
The survival mode has caves, a day/night cycle, placeable torches, limited block
stacks, visible copper tools, progressive mining cracks, and three enemies:
slimes, cave bats, and cave spiders. Deep copper veins can be mined with the
copper pickaxe, alongside iron and gold ores deeper underground; all three can
be refined into ingots in the crafting menu. A separate
inventory screen lists tools, blocks, resources, and enemy drops. Sword
swings, enemy hit reactions, knockback, and enemy movement animations make
combat more responsive.
Caves now have connected chambers, winding tunnels, a surface sinkhole,
glowing mushrooms, crystal clusters, and hanging stalactites. Multiple slimes
roam the surface and caves; crystal-backed cave slimes are tougher and drop gel.
Torches are separate placeable props with their own light, not full block cubes.

## What you need

- Install **Godot 4.x** from [godotengine.org/download](https://godotengine.org/download/).
- Optional for editing in VS Code: install
  [Godot Tools](https://marketplace.visualstudio.com/items?itemName=geequlim.godot-tools)
  (`geequlim.godot-tools`) from the VS Code Extensions view.

The extension adds Godot language support to VS Code; the Godot app is still
needed to open and run the game.

## Run

1. Open Godot and import this folder by selecting `project.godot`.
2. Press **F5** to run the project (or open `main.tscn` and press **F6**).
3. Click inside the game to capture the mouse.

## Controls

- **W A S D** — move
- **Mouse** — look around
- **Space** — jump
- **Shift** — run
- **Hold left click** — mine a block; cracks show mining progress
- **Right click** — place the selected block
- **1 / 2 / 3** — copper pickaxe / axe / shortsword
- **4** — torch; **5–0** — block stacks
- **Mouse wheel** or click a hotbar slot — select an item
- **C** — open / close the crafting tab; select a recipe to see costs, then craft
- **I** — open / close your inventory; item counts are shown in slots, and clicking a hotbar item selects it
- **K** — open world saves; create named worlds, save, or load a selected world
- **Esc** — close a menu or release the mouse
- **Copper pickaxe** — mine stone and all ores; **copper axe** — mine wood
- **Copper shortsword** — attack enemies; copper armor reduces incoming damage
- **R** — recover with partial health if enemies knock you down (at the same spot)

Health is shown as hearts; ores, ingots, armor, and enemy drops are shown in
inventory slots. World saves keep their
own terrain seed, block edits, inventory, and player position in Godot's
per-user data folder and save automatically as you play and when you exit. Copy
this project folder to move the game; saves remain on the computer where they
were made.
