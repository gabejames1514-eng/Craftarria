# Craftarria

A small, native 3D block-building game made with Godot 4. It is a project folder,
not a browser game. Each saved world has a deterministic seed and streams endless
16×16 terrain chunks across a five-by-five chunk area around you; distant chunks
unload and regenerate from the same seed, while your block edits persist. Procedural terrain includes rolling
landscapes, snowy and mossy biomes, caves, ore veins, ruins, trees, glowing
mushrooms, crystals, and stalactites.

Survival features include a day/night cycle, placeable torches, crafting, healing
tonics, and recognizable creatures such as slimes, winged cave bats, eight-legged
spiders, tusked forest boars, glowing frost wisps, and the armored Deep Guardian.
Copper, iron, silver, gold, and moonstone support matching pickaxes, axes, swords,
and armor; stronger tools mine faster and unlock deeper ores, while better armor
reduces more damage. The Swift Charm increases movement speed, and tonics restore
health. Enemies have distinct movement and attack animations. A loading screen
tracks initial terrain generation. Falling below the world leads to a safe
landing instead of death or respawning.

Caves open to the surface through scattered, sloping entrances and lead into
twisting passages and small chambers rather than broad horizontal voids. Bedrock
is at depth 72, four times its former depth. The three increasingly dangerous
tiers are the Upper Caverns, the Echoing Depths, and the Crystal Abyss, with ores
and the Deep Guardian growing more formidable farther down. Depth and cave layer
are shown on the HUD; a Guardian Core can be used to craft Abyssal Armor.
Unbreakable bedrock seals the bottom.

## What you need

- Install **Godot 4.x** from [godotengine.org/download](https://godotengine.org/download/).
- Optional for editing in VS Code: install
  [Godot Tools](https://marketplace.visualstudio.com/items?itemName=geequlim.godot-tools)
  (`geequlim.godot-tools`) from the VS Code Extensions view.

The extension adds Godot language support to VS Code; the Godot app is still
needed to open and run the game.

## Editing the game

Core objects are reusable Godot scenes in `scenes/`: edit the title screen in
`main_menu.tscn`, player camera and collider in `player.tscn`, enemy body and
collider in `enemy.tscn`, the procedural world node in `voxel_world.tscn`, and
lighting in `world_environment.tscn`. Sound streams and effect volume are
editable on `audio_manager.tscn`; replace its WAV files or adjust the manager
in the Inspector. Original effects are included for UI clicks, mining, block
break/place, jumping, and combat. Scripts remain responsible for gameplay and
procedural terrain, so you can adjust scene layout, UI, and 3D properties in
Godot without changing those systems.

## Run

1. Open Godot and import this folder by selecting `project.godot`.
2. Press **F5** to run the project (or open `main.tscn` and press **F6**).
3. Choose **Continue** on the title screen to enter your active world.
4. Click inside the game to capture the mouse.

## Controls

- **W A S D** — move
- **Mouse** — look around
- **Space** — jump (the default `jump` action)
- **Shift** — run (the default `sprint` action)
- **Hold left click** — continuously mine blocks as you aim at them; cracks,
  impact particles, and tool feedback show mining progress and block breaks
- **Right click** — place the selected block
- **1 / 2 / 3** — best owned pickaxe / axe / sword
- **4** — torch; **5–0** — block stacks
- **Mouse wheel** or click a hotbar slot — select an item
- **C** — open / close the crafting tab; select a recipe to see costs, then craft
- **H** — drink a healing tonic
- **I** — open / close your inventory; item counts are shown in slots, and clicking a hotbar item selects it
- **K** — open world saves; create named worlds, save, or load a selected world
- **Esc** — close a menu or release the mouse
- **Pickaxe tiers** — copper mines copper and iron; iron reaches silver, silver
  reaches gold, and gold reaches moonstone
- **Axe** — mine wood faster as you upgrade; **swords** — attack enemies
- **Armor** — automatically equips your strongest owned set
- **R** — recover with partial health if enemies knock you down (at the same spot)

Health is shown as hearts; ores, ingots, armor, and enemy drops are shown in
inventory slots. World saves keep their
own terrain seed, block edits, inventory, and player position in Godot's
per-user data folder and save automatically as you play and when you exit. Copy
this project folder to move the game; saves remain on the computer where they
were made.
