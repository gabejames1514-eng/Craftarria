extends CharacterBody3D

const INVENTORY_PATH = "user://little_worlds_inventory.json"
const SAVE_INDEX_PATH = "user://little_worlds_saves.json"
const DEFAULT_SLOT_ID = "world_1"
const DEFAULT_WORLD_SEED = 734251
const PLACEABLE_ITEMS = ["torch", "grass", "dirt", "stone", "sand", "wood", "leaves"]
const HOTBAR_ITEMS = [
	"copper_pickaxe", "copper_axe", "copper_sword", "torch",
	"grass", "dirt", "stone", "sand", "wood", "leaves"
]
const ITEM_NAMES = [
	"Copper Pickaxe", "Copper Axe", "Copper Shortsword", "Torch",
	"Grass", "Dirt", "Stone", "Sand", "Wood", "Leaves"
]
const ITEM_LABELS = [
	"Cu Pick", "Cu Axe", "Shortsword", "Torch",
	"Grass", "Dirt", "Stone", "Sand", "Wood", "Leaves"
]
const ITEM_COLORS = [
	Color(0.78, 0.51, 0.28),
	Color(0.72, 0.42, 0.23),
	Color(0.91, 0.66, 0.34),
	Color(0.96, 0.48, 0.12),
	Color(0.42, 0.62, 0.27),
	Color(0.49, 0.34, 0.24),
	Color(0.49, 0.54, 0.55),
	Color(0.78, 0.68, 0.43),
	Color(0.48, 0.31, 0.17),
	Color(0.25, 0.47, 0.27)
]
const ORE_TIERS = ["copper", "iron", "silver", "gold", "moonstone"]
const TOOL_FAMILIES = ["pickaxe", "axe", "sword"]
const TOOL_ITEMS = [
	"copper_pickaxe", "copper_axe", "copper_sword",
	"iron_pickaxe", "iron_axe", "iron_sword",
	"silver_pickaxe", "silver_axe", "silver_sword",
	"gold_pickaxe", "gold_axe", "gold_sword",
	"moonstone_pickaxe", "moonstone_axe", "moonstone_sword"
]
const ARMOR_ITEMS = [
	"copper_armor", "iron_armor", "silver_armor",
	"gold_armor", "moonstone_armor", "abyssal_armor"
]
const INVENTORY_ITEMS = [
	"copper_pickaxe", "copper_axe", "copper_sword", "torch",
	"iron_pickaxe", "iron_axe", "iron_sword",
	"silver_pickaxe", "silver_axe", "silver_sword",
	"gold_pickaxe", "gold_axe", "gold_sword",
	"moonstone_pickaxe", "moonstone_axe", "moonstone_sword",
	"grass", "dirt", "stone", "sand", "wood", "leaves",
	"snow", "moss", "mossy_stone",
	"copper_ore", "iron_ore", "gold_ore", "silver_ore", "moonstone_ore",
	"copper_ingot", "iron_ingot", "gold_ingot", "silver_ingot", "moonstone",
	"copper_armor", "iron_armor", "silver_armor", "gold_armor", "moonstone_armor",
	"abyssal_armor", "swift_charm", "healing_tonic",
	"slime_gel", "bat_wing", "spider_silk", "boar_tusk", "frost_shard", "guardian_core"
]
var CRAFT_RECIPES: Array[Dictionary] = [
	{
		"name": "Copper Ingot",
		"description": "Refine raw copper into a useful crafting material.",
		"costs": {"copper_ore": 3},
		"output": "copper_ingot",
		"output_name": "Copper Ingot",
		"amount": 1
	},
	{
		"name": "Abyssal Armor",
		"description": "Reinforce silver armor with a guardian core from the deepest caverns.",
		"costs": {"silver_armor": 1, "guardian_core": 1, "moonstone": 2},
		"output": "abyssal_armor",
		"output_name": "Abyssal Armor",
		"amount": 1
	},
	{
		"name": "Iron Ingot",
		"description": "Refine iron ore into strong crafting material.",
		"costs": {"iron_ore": 3},
		"output": "iron_ingot",
		"output_name": "Iron Ingot",
		"amount": 1
	},
	{
		"name": "Gold Ingot",
		"description": "Refine gold ore into a rare crafting material.",
		"costs": {"gold_ore": 3},
		"output": "gold_ingot",
		"output_name": "Gold Ingot",
		"amount": 1
	},
	{
		"name": "Silver Ingot",
		"description": "A bright alloy used to forge protective gear.",
		"costs": {"silver_ore": 3},
		"output": "silver_ingot",
		"output_name": "Silver Ingot",
		"amount": 1
	},
	{
		"name": "Moonstone",
		"description": "Polish a deep-earth gem into a useful charm component.",
		"costs": {"moonstone_ore": 2},
		"output": "moonstone",
		"output_name": "Moonstone",
		"amount": 1
	},
	{
		"name": "Copper Armor",
		"description": "A sturdy chest piece that reduces incoming damage.",
		"costs": {"copper_ingot": 4, "wood": 4},
		"output": "copper_armor",
		"output_name": "Copper Armor",
		"amount": 1
	},
	{
		"name": "Silver Armor",
		"description": "Strong armor forged from silver and rare moonstone.",
		"costs": {"silver_ingot": 6, "moonstone": 2},
		"output": "silver_armor",
		"output_name": "Silver Armor",
		"amount": 1
	},
	{
		"name": "Swift Charm",
		"description": "A crafted talisman that improves movement speed while carried.",
		"costs": {"boar_tusk": 1, "frost_shard": 1, "silver_ingot": 2},
		"output": "swift_charm",
		"output_name": "Swift Charm",
		"amount": 1
	},
	{
		"name": "Healing Tonics",
		"description": "Brew two tonics from slime gel and cave herbs. Press H to drink one.",
		"costs": {"slime_gel": 1, "leaves": 2},
		"output": "healing_tonic",
		"output_name": "Healing Tonics",
		"amount": 2
	},
	{
		"name": "Torches",
		"description": "Make four torches to light up dark caves.",
		"costs": {"wood": 1, "leaves": 1},
		"output": "torch",
		"output_name": "Torches",
		"amount": 4
	}
]
const LOOK_SENSITIVITY = 0.0022

var voxel_world: GridMap
var selected_item := 0
@onready var camera: Camera3D = $Camera3D
@onready var held_tool_root: Node3D = $Camera3D/HeldToolRoot
var hotbar_slots: Array[PanelContainer] = []
var hotbar_name_labels: Array[Label] = []
var hotbar_icon_swatches: Array[ColorRect] = []
var count_labels: Array[Label] = []
var health_hearts: Array[Label] = []
var armor_label: Label
var cave_depth_label: Label
var status_label: Label
var status_timer: Timer
var crafting_panel: Control
var selected_crafting_recipe := 0
var craft_buttons: Array[Button] = []
var craft_button_names: Array[Label] = []
var craft_button_statuses: Array[Label] = []
var craft_button_icons: Array[ColorRect] = []
var crafting_tabs: TabContainer
var inventory_content: Control
var crafting_content: Control
var inventory_grid: GridContainer
var inventory_summary: Label
var inventory_buttons: Array[Button] = []
var inventory_button_counts: Array[Label] = []
var inventory_button_icons: Array[ColorRect] = []
var save_content: Control
var save_list: VBoxContainer
var save_name_input: LineEdit
var save_selected_label: Label
var save_status_label: Label
var create_world_button: Button
var save_world_button: Button
var load_world_button: Button
var save_slot_buttons: Array[Button] = []
var save_slots: Array[Dictionary] = []
var active_slot_id := DEFAULT_SLOT_ID
var selected_save_id := DEFAULT_SLOT_ID
var inventory_save_path := INVENTORY_PATH
var next_slot_number := 2
var crafting_detail_title: Label
var crafting_detail_description: Label
var crafting_output_icon: ColorRect
var crafting_output_count: Label
var crafting_ingredients: VBoxContainer
var crafting_status: Label
var craft_action_button: Button
var inventory: Dictionary = {}
var health := 100
var recapture_after_crafting := false
var tool_attack_time := 0.0
var mining_impact_timer := 0.0
var mining_camera_shake := 0.0
var camera_bob_phase := 0.0
var camera_bob_strength := 0.0
var damage_knockback := Vector3.ZERO
var mining_active := false
var has_mining_target := false
var mining_target := Vector3i.ZERO
var mining_progress := 0.0
var mining_crack_stage := -1
var mining_warning := ""
var enemy_swing_delay := 0.0
var depth_refresh_timer := 0.0
var mine_sound_timer := 0.0
var audio_manager: Node


func _ready() -> void:
	collision_mask = 7
	audio_manager = get_tree().get_first_node_in_group("audio_manager")
	configure_default_input_actions()
	initialize_inventory()
	append_tiered_recipes()
	make_hud()
	initialize_save_slots()
	tree_exiting.connect(save_current_slot)
	update_held_tool()


func configure_default_input_actions() -> void:
	add_default_key_action("move_left", KEY_A)
	add_default_key_action("move_right", KEY_D)
	add_default_key_action("move_forward", KEY_W)
	add_default_key_action("move_back", KEY_S)
	add_default_key_action("jump", KEY_SPACE)
	add_default_key_action("sprint", KEY_SHIFT)


func add_default_key_action(action_name: String, keycode: Key) -> void:
	if InputMap.has_action(action_name):
		return
	InputMap.add_action(action_name)
	var key_event := InputEventKey.new()
	key_event.physical_keycode = keycode
	InputMap.action_add_event(action_name, key_event)


func spawn_at(ground_height: int) -> void:
	var desired_spawn := Vector3(0, float(ground_height) + 0.53, 0)
	var desired_global_spawn := voxel_world.to_global(desired_spawn)
	var safe_spawn: Vector3 = voxel_world.call("find_safe_spawn_position", desired_global_spawn)
	global_position = safe_spawn


func initialize_inventory() -> void:
	inventory = make_starter_inventory()
	load_inventory()
	for tool in ["copper_pickaxe", "copper_axe", "copper_sword"]:
		inventory[tool] = maxi(1, int(inventory.get(tool, 1)))


func make_starter_inventory() -> Dictionary:
	var starter := {
		"grass": 4,
		"dirt": 12,
		"stone": 4,
		"sand": 4,
		"wood": 8,
		"leaves": 4,
		"torch": 4,
		"copper_pickaxe": 1,
		"copper_axe": 1,
		"copper_sword": 1,
		"slime_gel": 0,
		"bat_wing": 0,
		"spider_silk": 0,
		"boar_tusk": 0,
		"frost_shard": 0,
		"copper_ore": 0,
		"iron_ore": 0,
		"gold_ore": 0,
		"silver_ore": 0,
		"moonstone_ore": 0,
		"copper_ingot": 0,
		"iron_ingot": 0,
		"gold_ingot": 0,
		"silver_ingot": 0,
		"moonstone": 0,
		"copper_armor": 0,
		"iron_armor": 0,
		"silver_armor": 0,
		"gold_armor": 0,
		"moonstone_armor": 0,
		"abyssal_armor": 0,
		"swift_charm": 0,
		"healing_tonic": 0,
		"guardian_core": 0,
		"snow": 0,
		"moss": 0,
		"mossy_stone": 0
	}
	for tier in ORE_TIERS:
		for family in TOOL_FAMILIES:
			var tool := "%s_%s" % [tier, family]
			starter[tool] = 1 if tier == "copper" else 0
	return starter


func append_tiered_recipes() -> void:
	for tier_index in range(1, ORE_TIERS.size()):
		var tier: String = ORE_TIERS[tier_index]
		var material := "moonstone" if tier == "moonstone" else "%s_ingot" % tier
		for family in TOOL_FAMILIES:
			var output := "%s_%s" % [tier, family]
			var amount := 3 + tier_index
			if family == "sword":
				amount += 1
			var costs: Dictionary = {}
			costs[material] = amount
			if family in ["pickaxe", "axe"]:
				costs["wood"] = 2
			elif family == "sword":
				costs["wood"] = 1
			CRAFT_RECIPES.append({
				"name": "%s %s" % [tier.capitalize(), family.capitalize()],
				"description": "A tier %d %s for stronger mining and combat." % [tier_index + 1, family],
				"costs": costs,
				"output": output,
				"output_name": "%s %s" % [tier.capitalize(), family.capitalize()],
				"amount": 1
			})
		if tier == "silver":
			continue
		var armor_output := "%s_armor" % tier
		var armor_costs: Dictionary = {}
		armor_costs[material] = 8 + tier_index * 2
		armor_costs["wood"] = 2
		CRAFT_RECIPES.append({
			"name": "%s Armor" % tier.capitalize(),
			"description": "Protective armor forged from %s." % material.replace("_", " "),
			"costs": armor_costs,
			"output": armor_output,
			"output_name": "%s Armor" % tier.capitalize(),
			"amount": 1
		})


func load_inventory() -> void:
	var load_path := inventory_save_path
	if not FileAccess.file_exists(load_path) and active_slot_id == DEFAULT_SLOT_ID:
		load_path = INVENTORY_PATH
	if not FileAccess.file_exists(load_path):
		return
	var file := FileAccess.open(load_path, FileAccess.READ)
	if file == null:
		push_warning("Couldn't open the inventory save.")
		return
	var saved = JSON.parse_string(file.get_as_text())
	if not saved is Dictionary:
		push_warning("The inventory save is invalid; using starter supplies.")
		return
	for item in inventory:
		if saved.has(item):
			inventory[item] = maxi(0, int(saved[item]))


func save_inventory() -> bool:
	var file := FileAccess.open(inventory_save_path, FileAccess.WRITE)
	if file == null:
		push_warning("Couldn't save the inventory.")
		return false
	file.store_string(JSON.stringify(inventory))
	file.flush()
	return true


func make_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var help_label := Label.new()
	help_label.position = Vector2(22, 20)
	help_label.text = "CRAFTARRIA — SURVIVAL\nWASD move  ·  Mouse look  ·  Space jump  ·  Shift run\nHold left mine / attack  ·  Right place  ·  Scroll / 1–9, 0 select\nC craft  ·  I inventory  ·  K worlds  ·  H healing tonic"
	help_label.add_theme_color_override("font_color", Color(1, 1, 1))
	help_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	help_label.add_theme_constant_override("shadow_offset_x", 1)
	help_label.add_theme_constant_override("shadow_offset_y", 1)
	layer.add_child(help_label)

	var heart_row := HBoxContainer.new()
	heart_row.position = Vector2(22, 88)
	heart_row.add_theme_constant_override("separation", 0)
	layer.add_child(heart_row)
	for index in range(10):
		var heart := Label.new()
		heart.text = "♡"
		heart.add_theme_font_size_override("font_size", 25)
		heart.custom_minimum_size.x = 24
		heart.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
		heart_row.add_child(heart)
		health_hearts.append(heart)
	armor_label = Label.new()
	armor_label.position = Vector2(24, 119)
	armor_label.add_theme_font_size_override("font_size", 12)
	layer.add_child(armor_label)
	cave_depth_label = Label.new()
	cave_depth_label.position = Vector2(24, 138)
	cave_depth_label.add_theme_font_size_override("font_size", 11)
	cave_depth_label.add_theme_color_override("font_color", Color(0.75, 0.85, 0.88))
	layer.add_child(cave_depth_label)
	update_health_label()

	var crosshair := Label.new()
	crosshair.text = "+"
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-7, -15)
	crosshair.add_theme_font_size_override("font_size", 25)
	crosshair.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(crosshair)

	status_label = Label.new()
	status_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	status_label.position = Vector2(-180, -122)
	status_label.size = Vector2(360, 24)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.62))
	status_label.visible = false
	layer.add_child(status_label)
	status_timer = Timer.new()
	status_timer.one_shot = true
	status_timer.wait_time = 2.2
	status_timer.timeout.connect(_on_status_timeout)
	add_child(status_timer)

	var hotbar := PanelContainer.new()
	hotbar.anchor_left = 0.5
	hotbar.anchor_right = 0.5
	hotbar.anchor_top = 1.0
	hotbar.anchor_bottom = 1.0
	hotbar.offset_left = -390
	hotbar.offset_right = 390
	hotbar.offset_top = -101
	hotbar.offset_bottom = -8
	hotbar.add_theme_stylebox_override("panel", make_panel_style())
	layer.add_child(hotbar)

	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 4)
	hotbar.add_child(row)
	for index in range(HOTBAR_ITEMS.size()):
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(70, 83)
		slot.tooltip_text = get_item_display_name(get_hotbar_item(index))
		slot.add_theme_stylebox_override("panel", make_slot_style(index == selected_item))
		slot.gui_input.connect(_on_hotbar_slot_input.bind(index))
		row.add_child(slot)

		var content := VBoxContainer.new()
		content.alignment = BoxContainer.ALIGNMENT_CENTER
		content.add_theme_constant_override("separation", 1)
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(content)

		var number := Label.new()
		number.text = "0" if index == 9 else str(index + 1)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.add_theme_font_size_override("font_size", 9)
		number.add_theme_color_override("font_color", Color(0.88, 0.91, 0.88))
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(number)

		var swatch := ColorRect.new()
		swatch.custom_minimum_size = Vector2(20, 20)
		swatch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		swatch.color = ITEM_COLORS[index]
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(swatch)
		hotbar_icon_swatches.append(swatch)

		var item_name := Label.new()
		item_name.text = ITEM_LABELS[index]
		item_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		item_name.add_theme_font_size_override("font_size", 8)
		item_name.add_theme_color_override("font_color", Color(0.9, 0.92, 0.88))
		item_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(item_name)
		hotbar_name_labels.append(item_name)

		var count := Label.new()
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count.add_theme_font_size_override("font_size", 9)
		count.add_theme_color_override("font_color", Color(0.8, 0.88, 0.67))
		count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(count)
		count_labels.append(count)
		hotbar_slots.append(slot)
	update_hotbar()
	make_crafting_panel(layer)


func make_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.11, 0.12, 0.9)
	style.set_border_width_all(1)
	style.border_color = Color(0.75, 0.83, 0.78, 0.4)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(6)
	return style


func make_slot_style(active: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.75, 0.9, 0.56, 0.2) if active else Color(0.16, 0.21, 0.21, 0.94)
	style.set_border_width_all(2 if active else 1)
	style.border_color = Color(0.82, 0.94, 0.56) if active else Color(0.72, 0.79, 0.75, 0.45)
	style.set_corner_radius_all(7)
	style.set_content_margin_all(4)
	return style


func update_hotbar() -> void:
	for index in range(HOTBAR_ITEMS.size()):
		var item := get_hotbar_item(index)
		hotbar_slots[index].add_theme_stylebox_override("panel", make_slot_style(index == selected_item))
		hotbar_slots[index].tooltip_text = get_item_display_name(item)
		hotbar_name_labels[index].text = get_hotbar_short_name(index, item)
		hotbar_icon_swatches[index].color = get_item_color(item)
		count_labels[index].text = str(inventory.get(item, 0))
	update_health_label()
	update_crafting_buttons()


func get_hotbar_item(index: int) -> String:
	if index < TOOL_FAMILIES.size():
		return get_best_tool(TOOL_FAMILIES[index])
	return HOTBAR_ITEMS[index]


func get_selected_hotbar_item() -> String:
	return get_hotbar_item(selected_item)


func get_best_tool(family: String) -> String:
	for tier_index in range(ORE_TIERS.size() - 1, -1, -1):
		var item := "%s_%s" % [ORE_TIERS[tier_index], family]
		if int(inventory.get(item, 0)) > 0:
			return item
	return "copper_%s" % family


func get_tool_family(item: String) -> String:
	return item.get_slice("_", 1)


func get_tool_tier(item: String) -> int:
	return maxi(ORE_TIERS.find(item.get_slice("_", 0)), 0)


func hotbar_index_for_item(item: String) -> int:
	if TOOL_ITEMS.has(item):
		return TOOL_FAMILIES.find(get_tool_family(item))
	return HOTBAR_ITEMS.find(item)


func get_hotbar_short_name(index: int, item: String) -> String:
	if index >= TOOL_FAMILIES.size():
		return ITEM_LABELS[index]
	var material_abbreviations: Array[String] = ["Cu", "Fe", "Ag", "Au", "Moon"]
	var family_abbreviations: Array[String] = ["Pick", "Axe", "Sword"]
	var material_abbreviation := material_abbreviations[get_tool_tier(item)]
	var family_abbreviation := family_abbreviations[index]
	return "%s %s" % [material_abbreviation, family_abbreviation]


func get_tier_color(tier: String) -> Color:
	match tier:
		"copper":
			return Color(0.78, 0.43, 0.24)
		"iron":
			return Color(0.61, 0.67, 0.74)
		"silver":
			return Color(0.83, 0.88, 0.94)
		"gold":
			return Color(0.96, 0.75, 0.2)
		"moonstone":
			return Color(0.4, 0.75, 0.98)
	return Color(0.4, 0.42, 0.46)


func get_best_armor() -> String:
	for tier in ["abyssal", "moonstone", "gold", "silver", "iron", "copper"]:
		var item := "%s_armor" % tier
		if int(inventory.get(item, 0)) > 0:
			return item
	return ""


func select_hotbar_item(index: int) -> void:
	selected_item = posmod(index, HOTBAR_ITEMS.size())
	update_hotbar()
	update_held_tool()
	if mining_active:
		stop_mining()


func update_held_tool() -> void:
	for child in held_tool_root.get_children():
		child.queue_free()
	var selected := get_selected_hotbar_item()
	held_tool_root.visible = TOOL_ITEMS.has(selected)
	if not held_tool_root.visible:
		return

	var metal_color := get_tier_color(selected.get_slice("_", 0))
	var metal := StandardMaterial3D.new()
	metal.albedo_color = metal_color.darkened(0.2)
	metal.metallic = 0.72
	metal.roughness = 0.28
	var metal_light := StandardMaterial3D.new()
	metal_light.albedo_color = metal_color.lightened(0.2)
	metal_light.metallic = 0.68
	metal_light.roughness = 0.24
	var metal_shadow := StandardMaterial3D.new()
	metal_shadow.albedo_color = metal_color.darkened(0.45)
	metal_shadow.metallic = 0.55
	metal_shadow.roughness = 0.38
	var handle := StandardMaterial3D.new()
	handle.albedo_color = Color(0.3, 0.16, 0.08)
	handle.roughness = 0.9
	held_tool_root.rotation = Vector3(deg_to_rad(-12), deg_to_rad(-14), deg_to_rad(-32))
	add_tool_part(Vector3(0.055, 0.48, 0.055), Vector3(0, -0.06, 0), handle)
	add_tool_part(Vector3(0.075, 0.13, 0.07), Vector3(0, -0.23, 0), metal_shadow)

	match get_tool_family(selected):
		"pickaxe":
			add_tool_part(Vector3(0.28, 0.07, 0.085), Vector3(0, 0.19, 0), metal_shadow)
			add_tool_part(Vector3(0.32, 0.045, 0.09), Vector3(0, 0.22, 0), metal_light)
			add_tool_part(Vector3(0.1, 0.2, 0.085), Vector3(-0.17, 0.2, 0), metal, Vector3(0, 0, 0.62))
			add_tool_part(Vector3(0.1, 0.2, 0.085), Vector3(0.17, 0.2, 0), metal, Vector3(0, 0, -0.62))
			add_tool_part(Vector3(0.1, 0.09, 0.095), Vector3(0, 0.18, -0.005), metal_shadow)
		"axe":
			add_tool_part(Vector3(0.11, 0.16, 0.09), Vector3(-0.06, 0.2, 0), metal_shadow, Vector3(0, 0, -0.3))
			add_tool_part(Vector3(0.16, 0.23, 0.09), Vector3(0.03, 0.2, 0), metal, Vector3(0, 0, 0.18))
			add_tool_part(Vector3(0.1, 0.19, 0.095), Vector3(0.13, 0.16, 0), metal_light, Vector3(0, 0, 0.38))
			add_tool_part(Vector3(0.07, 0.1, 0.1), Vector3(0, 0.1, 0), metal_shadow)
		"sword":
			add_tool_part(Vector3(0.09, 0.2, 0.045), Vector3(0, 0.19, 0), metal_shadow)
			add_tool_part(Vector3(0.07, 0.19, 0.04), Vector3(0, 0.36, 0), metal)
			add_tool_part(Vector3(0.045, 0.11, 0.035), Vector3(0, 0.5, 0), metal_light, Vector3(0, 0, -0.18))
			add_tool_part(Vector3(0.1, 0.16, 0.055), Vector3(0, 0.07, 0), metal_light)
			add_tool_part(Vector3(0.19, 0.045, 0.075), Vector3(0, -0.035, 0), metal_shadow)
			add_tool_part(Vector3(0.065, 0.08, 0.06), Vector3(0, -0.14, 0), handle)


func add_tool_part(size: Vector3, part_position: Vector3, material: Material, part_rotation: Vector3 = Vector3.ZERO) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.material_override = material
	part.position = part_position
	part.rotation = part_rotation
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	held_tool_root.add_child(part)


func update_health_label() -> void:
	for index in range(health_hearts.size()):
		var heart_health := health - index * 10
		var heart := health_hearts[index]
		if heart_health >= 10:
			heart.text = "♥"
			heart.add_theme_color_override("font_color", Color(0.95, 0.25, 0.3))
		elif heart_health > 0:
			heart.text = "♥"
			heart.add_theme_color_override("font_color", Color(1.0, 0.57, 0.32))
		else:
			heart.text = "♡"
			heart.add_theme_color_override("font_color", Color(0.62, 0.68, 0.67))
	var armor := get_best_armor()
	armor_label.text = "Armor: %s" % armor.get_slice("_", 0) if not armor.is_empty() else "Armor: none"


func show_message(message: String) -> void:
	status_label.text = message
	status_label.visible = true
	status_timer.start()


func _on_status_timeout() -> void:
	status_label.visible = false


func make_crafting_panel(layer: CanvasLayer) -> void:
	crafting_panel = Control.new()
	crafting_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crafting_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	crafting_panel.visible = false
	layer.add_child(crafting_panel)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.015, 0.025, 0.03, 0.8)
	backdrop.gui_input.connect(_on_crafting_backdrop_input)
	crafting_panel.add_child(backdrop)

	var window := PanelContainer.new()
	window.anchor_left = 0.5
	window.anchor_right = 0.5
	window.anchor_top = 0.5
	window.anchor_bottom = 0.5
	window.offset_left = -410
	window.offset_right = 410
	window.offset_top = -270
	window.offset_bottom = 270
	window.add_theme_stylebox_override("panel", make_crafting_card_style())
	crafting_panel.add_child(window)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	window.add_child(layout)
	var header := HBoxContainer.new()
	layout.add_child(header)
	var title_stack := VBoxContainer.new()
	title_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_stack)
	var title := Label.new()
	title.text = "CRAFTARRIA"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.92, 0.84, 0.61))
	title_stack.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Gather resources. Make useful things."
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color(0.72, 0.79, 0.75))
	title_stack.add_child(subtitle)
	var close_button := Button.new()
	close_button.text = "X"
	close_button.custom_minimum_size = Vector2(42, 42)
	close_button.tooltip_text = "Close (Esc)"
	close_button.pressed.connect(close_game_panel)
	header.add_child(close_button)

	crafting_tabs = TabContainer.new()
	crafting_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(crafting_tabs)
	crafting_content = HBoxContainer.new()
	crafting_content.name = "Crafting"
	crafting_content.add_theme_constant_override("separation", 12)
	crafting_tabs.add_child(crafting_content)
	inventory_content = VBoxContainer.new()
	inventory_content.name = "Inventory"
	inventory_content.add_theme_constant_override("separation", 10)
	crafting_tabs.add_child(inventory_content)

	var recipe_card := PanelContainer.new()
	recipe_card.custom_minimum_size = Vector2(250, 390)
	recipe_card.add_theme_stylebox_override("panel", make_crafting_card_style())
	crafting_content.add_child(recipe_card)
	var recipe_layout := VBoxContainer.new()
	recipe_layout.add_theme_constant_override("separation", 8)
	recipe_card.add_child(recipe_layout)
	var recipe_heading := Label.new()
	recipe_heading.text = "RECIPES"
	recipe_heading.add_theme_font_size_override("font_size", 14)
	recipe_heading.add_theme_color_override("font_color", Color(0.84, 0.87, 0.78))
	recipe_layout.add_child(recipe_heading)
	var recipe_scroll := ScrollContainer.new()
	recipe_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	recipe_layout.add_child(recipe_scroll)
	var recipe_list := VBoxContainer.new()
	recipe_list.add_theme_constant_override("separation", 7)
	recipe_scroll.add_child(recipe_list)
	for index in range(CRAFT_RECIPES.size()):
		var recipe: Dictionary = CRAFT_RECIPES[index]
		var button := Button.new()
		button.custom_minimum_size = Vector2(218, 66)
		button.pressed.connect(select_crafting_recipe.bind(index))
		var button_content := HBoxContainer.new()
		button_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		button_content.add_theme_constant_override("separation", 8)
		button_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(button_content)
		var icon := ColorRect.new()
		icon.custom_minimum_size = Vector2(32, 32)
		icon.color = get_item_color(recipe["output"])
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button_content.add_child(icon)
		var button_text := VBoxContainer.new()
		button_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button_text.alignment = BoxContainer.ALIGNMENT_CENTER
		button_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button_content.add_child(button_text)
		var button_name := Label.new()
		button_name.add_theme_font_size_override("font_size", 13)
		button_name.add_theme_color_override("font_color", Color(0.94, 0.95, 0.88))
		button_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button_text.add_child(button_name)
		var button_status := Label.new()
		button_status.add_theme_font_size_override("font_size", 11)
		button_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button_text.add_child(button_status)
		recipe_list.add_child(button)
		craft_buttons.append(button)
		craft_button_names.append(button_name)
		craft_button_statuses.append(button_status)
		craft_button_icons.append(icon)

	var detail_card := PanelContainer.new()
	detail_card.custom_minimum_size = Vector2(490, 390)
	detail_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_card.add_theme_stylebox_override("panel", make_crafting_card_style())
	crafting_content.add_child(detail_card)
	var detail_layout := VBoxContainer.new()
	detail_layout.add_theme_constant_override("separation", 12)
	detail_card.add_child(detail_layout)
	var output_row := HBoxContainer.new()
	output_row.add_theme_constant_override("separation", 14)
	detail_layout.add_child(output_row)
	crafting_output_icon = ColorRect.new()
	crafting_output_icon.custom_minimum_size = Vector2(72, 72)
	output_row.add_child(crafting_output_icon)
	var output_text := VBoxContainer.new()
	output_text.alignment = BoxContainer.ALIGNMENT_CENTER
	output_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	output_row.add_child(output_text)
	crafting_detail_title = Label.new()
	crafting_detail_title.add_theme_font_size_override("font_size", 22)
	crafting_detail_title.add_theme_color_override("font_color", Color(0.95, 0.88, 0.65))
	output_text.add_child(crafting_detail_title)
	crafting_output_count = Label.new()
	crafting_output_count.add_theme_font_size_override("font_size", 13)
	crafting_output_count.add_theme_color_override("font_color", Color(0.75, 0.82, 0.76))
	output_text.add_child(crafting_output_count)
	crafting_detail_description = Label.new()
	crafting_detail_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	crafting_detail_description.custom_minimum_size.y = 42
	crafting_detail_description.add_theme_color_override("font_color", Color(0.79, 0.83, 0.78))
	detail_layout.add_child(crafting_detail_description)
	var materials_heading := Label.new()
	materials_heading.text = "REQUIRED MATERIALS"
	materials_heading.add_theme_font_size_override("font_size", 13)
	materials_heading.add_theme_color_override("font_color", Color(0.84, 0.87, 0.78))
	detail_layout.add_child(materials_heading)
	crafting_ingredients = VBoxContainer.new()
	crafting_ingredients.add_theme_constant_override("separation", 6)
	detail_layout.add_child(crafting_ingredients)
	var detail_spacer := Control.new()
	detail_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_layout.add_child(detail_spacer)
	crafting_status = Label.new()
	crafting_status.add_theme_font_size_override("font_size", 12)
	detail_layout.add_child(crafting_status)
	craft_action_button = Button.new()
	craft_action_button.custom_minimum_size.y = 50
	craft_action_button.add_theme_font_size_override("font_size", 16)
	craft_action_button.pressed.connect(craft_selected_item)
	detail_layout.add_child(craft_action_button)

	var inventory_header := HBoxContainer.new()
	inventory_content.add_child(inventory_header)
	var inventory_title := Label.new()
	inventory_title.text = "YOUR ITEMS"
	inventory_title.add_theme_font_size_override("font_size", 14)
	inventory_title.add_theme_color_override("font_color", Color(0.84, 0.87, 0.78))
	inventory_header.add_child(inventory_title)
	inventory_summary = Label.new()
	inventory_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	inventory_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inventory_summary.add_theme_color_override("font_color", Color(0.75, 0.82, 0.76))
	inventory_header.add_child(inventory_summary)
	var inventory_scroll := ScrollContainer.new()
	inventory_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inventory_content.add_child(inventory_scroll)
	inventory_grid = GridContainer.new()
	inventory_grid.columns = 8
	inventory_grid.add_theme_constant_override("h_separation", 8)
	inventory_grid.add_theme_constant_override("v_separation", 8)
	inventory_scroll.add_child(inventory_grid)
	for item in INVENTORY_ITEMS:
		var button := Button.new()
		button.custom_minimum_size = Vector2(82, 78)
		button.tooltip_text = "%s\nClick to select if it is on your hotbar." % get_item_display_name(item)
		button.pressed.connect(select_inventory_item.bind(item))
		var item_layout := VBoxContainer.new()
		item_layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		item_layout.alignment = BoxContainer.ALIGNMENT_CENTER
		item_layout.add_theme_constant_override("separation", 4)
		item_layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(item_layout)
		var item_icon := ColorRect.new()
		item_icon.custom_minimum_size = Vector2(36, 36)
		item_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		item_icon.color = get_item_color(item)
		item_icon.tooltip_text = get_item_display_name(item)
		item_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item_layout.add_child(item_icon)
		var item_count := Label.new()
		item_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		item_count.add_theme_font_size_override("font_size", 12)
		item_count.add_theme_color_override("font_color", Color(0.8, 0.9, 0.62))
		item_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item_layout.add_child(item_count)
		inventory_grid.add_child(button)
		inventory_buttons.append(button)
		inventory_button_counts.append(item_count)
		inventory_button_icons.append(item_icon)

	save_content = VBoxContainer.new()
	save_content.name = "World Saves"
	save_content.add_theme_constant_override("separation", 12)
	crafting_tabs.add_child(save_content)
	var saves_heading := Label.new()
	saves_heading.text = "YOUR WORLDS"
	saves_heading.add_theme_font_size_override("font_size", 16)
	saves_heading.add_theme_color_override("font_color", Color(0.92, 0.84, 0.61))
	save_content.add_child(saves_heading)
	var create_row := HBoxContainer.new()
	create_row.add_theme_constant_override("separation", 8)
	save_content.add_child(create_row)
	save_name_input = LineEdit.new()
	save_name_input.placeholder_text = "Name your new world"
	save_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	create_row.add_child(save_name_input)
	create_world_button = Button.new()
	create_world_button.text = "Create New World"
	create_world_button.pressed.connect(create_new_world)
	create_row.add_child(create_world_button)
	var save_scroll := ScrollContainer.new()
	save_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	save_content.add_child(save_scroll)
	save_list = VBoxContainer.new()
	save_list.add_theme_constant_override("separation", 6)
	save_scroll.add_child(save_list)
	save_selected_label = Label.new()
	save_selected_label.add_theme_color_override("font_color", Color(0.78, 0.85, 0.75))
	save_content.add_child(save_selected_label)
	var save_actions := HBoxContainer.new()
	save_actions.add_theme_constant_override("separation", 8)
	save_content.add_child(save_actions)
	save_world_button = Button.new()
	save_world_button.text = "Save Current World"
	save_world_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_world_button.pressed.connect(save_now_pressed)
	save_actions.add_child(save_world_button)
	load_world_button = Button.new()
	load_world_button.text = "Load Selected World"
	load_world_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	load_world_button.pressed.connect(load_selected_world)
	save_actions.add_child(load_world_button)
	save_status_label = Label.new()
	save_status_label.add_theme_color_override("font_color", Color(0.76, 0.91, 0.54))
	save_content.add_child(save_status_label)

	update_crafting_buttons()
	update_inventory_ui()


func make_crafting_card_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.085, 0.12, 0.12, 0.98)
	style.set_border_width_all(1)
	style.border_color = Color(0.7, 0.8, 0.72, 0.27)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(12)
	return style


func make_crafting_list_style(selected: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.25, 0.31, 0.23, 0.96) if selected else Color(0.13, 0.18, 0.18, 0.96)
	style.set_border_width_all(2 if selected else 1)
	style.border_color = Color(0.82, 0.9, 0.57, 0.92) if selected else Color(0.63, 0.72, 0.67, 0.3)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(7)
	return style


func can_craft_recipe(recipe_index: int) -> bool:
	var recipe: Dictionary = CRAFT_RECIPES[recipe_index]
	if is_unique_equipment(str(recipe["output"])) and int(inventory.get(recipe["output"], 0)) > 0:
		return false
	for ingredient in recipe["costs"]:
		if int(inventory.get(ingredient, 0)) < int(recipe["costs"][ingredient]):
			return false
	return true


func recipe_status(recipe_index: int) -> String:
	var recipe: Dictionary = CRAFT_RECIPES[recipe_index]
	if is_unique_equipment(str(recipe["output"])) and int(inventory.get(recipe["output"], 0)) > 0:
		return "Already crafted"
	return "Ready to craft" if can_craft_recipe(recipe_index) else "Need materials"


func is_unique_equipment(item: String) -> bool:
	return TOOL_ITEMS.has(item) or ARMOR_ITEMS.has(item) or item == "swift_charm"


func update_crafting_buttons() -> void:
	for index in range(craft_buttons.size()):
		var recipe: Dictionary = CRAFT_RECIPES[index]
		craft_button_names[index].text = "%s  x%d" % [recipe["name"], int(recipe["amount"])]
		craft_button_statuses[index].text = recipe_status(index)
		craft_button_statuses[index].add_theme_color_override(
			"font_color",
			Color(0.76, 0.91, 0.54) if can_craft_recipe(index) else Color(0.77, 0.65, 0.58)
		)
		craft_button_icons[index].color = get_item_color(recipe["output"])
		craft_buttons[index].add_theme_stylebox_override(
			"normal",
			make_crafting_list_style(index == selected_crafting_recipe)
		)
		craft_buttons[index].add_theme_stylebox_override("hover", make_crafting_list_style(true))
	if is_instance_valid(crafting_detail_title):
		update_crafting_detail()
	update_inventory_ui()


func update_crafting_detail() -> void:
	if selected_crafting_recipe < 0 or selected_crafting_recipe >= CRAFT_RECIPES.size():
		return
	var recipe: Dictionary = CRAFT_RECIPES[selected_crafting_recipe]
	crafting_detail_title.text = recipe["output_name"]
	crafting_detail_description.text = recipe["description"]
	crafting_output_icon.color = get_item_color(recipe["output"])
	crafting_output_count.text = "In inventory: %d" % int(inventory.get(recipe["output"], 0))
	for child in crafting_ingredients.get_children():
		child.queue_free()
	for ingredient in recipe["costs"]:
		var required: int = int(recipe["costs"][ingredient])
		var owned: int = int(inventory.get(ingredient, 0))
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 32
		crafting_ingredients.add_child(row)
		var icon := ColorRect.new()
		icon.custom_minimum_size = Vector2(22, 22)
		icon.color = get_item_color(ingredient)
		row.add_child(icon)
		var name_label := Label.new()
		name_label.text = get_item_display_name(ingredient)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.add_theme_color_override("font_color", Color(0.89, 0.91, 0.85))
		row.add_child(name_label)
		var count_label := Label.new()
		count_label.text = "%d / %d" % [owned, required]
		count_label.add_theme_color_override(
			"font_color",
			Color(0.76, 0.91, 0.54) if owned >= required else Color(1.0, 0.58, 0.48)
		)
		row.add_child(count_label)
	var craftable := can_craft_recipe(selected_crafting_recipe)
	craft_action_button.disabled = not craftable
	craft_action_button.text = "Craft %s x%d" % [recipe["output_name"], int(recipe["amount"])]
	if recipe_status(selected_crafting_recipe) == "Already crafted":
		craft_action_button.text = "Already crafted"
		crafting_status.text = "This equipment is automatically active while carried."
		crafting_status.add_theme_color_override("font_color", Color(0.84, 0.87, 0.7))
	elif craftable:
		crafting_status.text = "You have everything needed."
		crafting_status.add_theme_color_override("font_color", Color(0.76, 0.91, 0.54))
	else:
		crafting_status.text = "Collect the missing materials to craft this recipe."
		crafting_status.add_theme_color_override("font_color", Color(1.0, 0.68, 0.55))


func update_inventory_ui() -> void:
	if not is_instance_valid(inventory_summary):
		return
	for index in range(INVENTORY_ITEMS.size()):
		var item: String = INVENTORY_ITEMS[index]
		inventory_button_counts[index].text = "x%d" % int(inventory.get(item, 0))
		inventory_button_icons[index].color = get_item_color(item)
		var hotbar_index := hotbar_index_for_item(item)
		var selected := hotbar_index == selected_item
		inventory_buttons[index].add_theme_stylebox_override(
			"normal",
			make_crafting_list_style(selected)
		)
		inventory_buttons[index].add_theme_stylebox_override("hover", make_crafting_list_style(true))
	inventory_summary.text = "Click a tool or placeable slot to select it. Armor and charms activate automatically."


func get_item_display_name(item: String) -> String:
	if TOOL_ITEMS.has(item) and item != "copper_pickaxe" and item != "copper_axe" and item != "copper_sword":
		return "%s %s" % [
			String(item.get_slice("_", 0)).capitalize(),
			String(item.get_slice("_", 1)).capitalize()
		]
	if ARMOR_ITEMS.has(item) and item != "copper_armor" and item != "silver_armor" and item != "abyssal_armor":
		return "%s Armor" % String(item.get_slice("_", 0)).capitalize()
	var hotbar_index := HOTBAR_ITEMS.find(item)
	if hotbar_index >= 0:
		return ITEM_NAMES[hotbar_index]
	match item:
		"copper_ore":
			return "Copper Ore"
		"copper_ingot":
			return "Copper Ingot"
		"iron_ore":
			return "Iron Ore"
		"gold_ore":
			return "Gold Ore"
		"silver_ore":
			return "Silver Ore"
		"moonstone_ore":
			return "Moonstone Ore"
		"iron_ingot":
			return "Iron Ingot"
		"gold_ingot":
			return "Gold Ingot"
		"silver_ingot":
			return "Silver Ingot"
		"moonstone":
			return "Moonstone"
		"copper_armor":
			return "Copper Armor"
		"silver_armor":
			return "Silver Armor"
		"abyssal_armor":
			return "Abyssal Armor"
		"swift_charm":
			return "Swift Charm"
		"healing_tonic":
			return "Healing Tonic"
		"slime_gel":
			return "Slime Gel"
		"bat_wing":
			return "Bat Wing"
		"spider_silk":
			return "Spider Silk"
		"boar_tusk":
			return "Boar Tusk"
		"frost_shard":
			return "Frost Shard"
		"guardian_core":
			return "Guardian Core"
	return item.replace("_", " ").capitalize()


func get_item_color(item: String) -> Color:
	if TOOL_ITEMS.has(item):
		return get_tier_color(item.get_slice("_", 0))
	if ARMOR_ITEMS.has(item):
		return get_tier_color(item.get_slice("_", 0))
	var hotbar_index := HOTBAR_ITEMS.find(item)
	if hotbar_index >= 0:
		return ITEM_COLORS[hotbar_index]
	match item:
		"copper_ore":
			return Color(0.79, 0.46, 0.2)
		"copper_ingot":
			return Color(0.91, 0.59, 0.27)
		"iron_ore":
			return Color(0.49, 0.56, 0.64)
		"gold_ore":
			return Color(0.92, 0.72, 0.2)
		"silver_ore":
			return Color(0.77, 0.82, 0.88)
		"moonstone_ore":
			return Color(0.35, 0.72, 0.94)
		"iron_ingot":
			return Color(0.68, 0.74, 0.81)
		"gold_ingot":
			return Color(0.98, 0.78, 0.24)
		"silver_ingot":
			return Color(0.83, 0.88, 0.94)
		"moonstone":
			return Color(0.46, 0.8, 1.0)
		"copper_armor":
			return Color(0.72, 0.37, 0.22)
		"silver_armor":
			return Color(0.77, 0.83, 0.9)
		"abyssal_armor":
			return Color(0.38, 0.42, 0.58)
		"swift_charm":
			return Color(0.4, 0.87, 0.79)
		"healing_tonic":
			return Color(0.92, 0.32, 0.38)
		"slime_gel":
			return Color(0.53, 0.83, 0.36)
		"bat_wing":
			return Color(0.55, 0.45, 0.75)
		"spider_silk":
			return Color(0.78, 0.78, 0.82)
		"boar_tusk":
			return Color(0.86, 0.78, 0.59)
		"frost_shard":
			return Color(0.46, 0.83, 1.0)
		"guardian_core":
			return Color(0.33, 0.28, 0.48)
		"snow":
			return Color(0.84, 0.9, 0.94)
		"moss", "mossy_stone":
			return Color(0.3, 0.5, 0.33)
	return Color(0.7, 0.7, 0.7)


func select_crafting_recipe(index: int) -> void:
	selected_crafting_recipe = index
	update_crafting_buttons()


func craft_selected_item() -> void:
	craft_item(selected_crafting_recipe)


func craft_item(recipe_index: int) -> void:
	if not can_craft_recipe(recipe_index):
		update_crafting_buttons()
		return
	var recipe: Dictionary = CRAFT_RECIPES[recipe_index]
	for ingredient in recipe["costs"]:
		inventory[ingredient] = int(inventory[ingredient]) - int(recipe["costs"][ingredient])
	var output: String = recipe["output"]
	inventory[output] = int(inventory.get(output, 0)) + int(recipe["amount"])
	save_inventory()
	update_hotbar()
	update_held_tool()
	show_message("Crafted %s." % recipe["output_name"])


func select_inventory_item(item: String) -> void:
	var hotbar_index := hotbar_index_for_item(item)
	if hotbar_index >= 0:
		select_hotbar_item(hotbar_index)
		if TOOL_ITEMS.has(item):
			inventory_summary.text = "Best owned %s selected." % get_tool_family(item)
		else:
			inventory_summary.text = "%s selected in your hotbar." % get_item_display_name(item)
	elif ARMOR_ITEMS.has(item) and int(inventory.get(item, 0)) > 0:
		inventory_summary.text = "%s is equipped if it is your strongest armor." % get_item_display_name(item)
	elif item == "swift_charm" and int(inventory.get(item, 0)) > 0:
		inventory_summary.text = "Swift Charm is active and increases movement speed."
	elif item == "healing_tonic":
		inventory_summary.text = "Press H to drink a healing tonic."
	else:
		inventory_summary.text = "Use the Crafting tab to turn materials into useful items."


func open_game_panel(tab_index: int) -> void:
	if not crafting_panel.visible:
		recapture_after_crafting = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		crafting_panel.visible = true
		stop_mining()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	crafting_tabs.current_tab = tab_index


func close_game_panel() -> void:
	crafting_panel.visible = false
	if recapture_after_crafting:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	recapture_after_crafting = false


func toggle_crafting() -> void:
	if crafting_panel.visible and crafting_tabs.current_tab == 0:
		close_game_panel()
	else:
		open_game_panel(0)


func toggle_inventory() -> void:
	if crafting_panel.visible and crafting_tabs.current_tab == 1:
		close_game_panel()
	else:
		open_game_panel(1)


func _on_crafting_backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		close_game_panel()
		get_viewport().set_input_as_handled()


func initialize_save_slots() -> void:
	if FileAccess.file_exists(SAVE_INDEX_PATH):
		var file := FileAccess.open(SAVE_INDEX_PATH, FileAccess.READ)
		if file == null:
			push_warning("Couldn't open the world save index.")
		else:
			var data = JSON.parse_string(file.get_as_text())
			if data is Dictionary and data.get("slots", []) is Array:
				next_slot_number = maxi(2, int(data.get("next_id", 2)))
				for saved_slot in data["slots"]:
					if not saved_slot is Dictionary:
						continue
					var slot_id := str(saved_slot.get("id", ""))
					var slot_name := str(saved_slot.get("name", "")).strip_edges()
					if is_valid_slot_id(slot_id) and not slot_name.is_empty() and find_save_slot_index(slot_id) < 0:
						save_slots.append(saved_slot)
						var slot_number := int(slot_id.trim_prefix("world_"))
						next_slot_number = maxi(next_slot_number, slot_number + 1)
			else:
				push_warning("The world save index is invalid; creating a default slot.")
	else:
		save_slots.append({
			"id": DEFAULT_SLOT_ID,
			"name": "My World",
			"seed": DEFAULT_WORLD_SEED,
			"player_position": [position.x, position.y, position.z],
			"health": health
		})

	if save_slots.is_empty():
		save_slots.append({
			"id": DEFAULT_SLOT_ID,
			"name": "My World",
			"seed": DEFAULT_WORLD_SEED,
			"player_position": [position.x, position.y, position.z],
			"health": health
		})
	if find_save_slot_index(active_slot_id) < 0:
		var current_seed := int(voxel_world.get("world_seed"))
		save_slots.append({
			"id": active_slot_id,
			"name": "My World",
			"seed": current_seed,
			"player_position": [position.x, position.y, position.z],
			"health": health
		})
	selected_save_id = active_slot_id
	refresh_save_list()
	save_slot_index()
	save_inventory()


func is_valid_slot_id(slot_id: String) -> bool:
	return slot_id.begins_with("world_") and slot_id.trim_prefix("world_").is_valid_int()


func world_path_for_slot(slot_id: String) -> String:
	return "user://little_worlds_%s_world.json" % slot_id


func inventory_path_for_slot(slot_id: String) -> String:
	return "user://little_worlds_%s_inventory.json" % slot_id


func find_save_slot_index(slot_id: String) -> int:
	for index in range(save_slots.size()):
		if str(save_slots[index].get("id", "")) == slot_id:
			return index
	return -1


func save_slot_index() -> bool:
	var file := FileAccess.open(SAVE_INDEX_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Couldn't save the world save index.")
		return false
	file.store_string(JSON.stringify({
		"active_slot": active_slot_id,
		"next_id": next_slot_number,
		"slots": save_slots
	}))
	file.flush()
	return true


func save_current_slot() -> bool:
	var slot_index := find_save_slot_index(active_slot_id)
	if slot_index < 0:
		push_warning("Couldn't save: the active world slot is missing.")
		return false
	var world_saved: bool = voxel_world.call("save_now")
	var inventory_saved := save_inventory()
	var slot: Dictionary = save_slots[slot_index]
	slot["seed"] = int(voxel_world.get("world_seed"))
	slot["player_position"] = [position.x, position.y, position.z]
	slot["health"] = health
	save_slots[slot_index] = slot
	var index_saved := save_slot_index()
	return world_saved and inventory_saved and index_saved


func refresh_save_list() -> void:
	if not is_instance_valid(save_list):
		return
	for child in save_list.get_children():
		child.queue_free()
	save_slot_buttons.clear()
	for slot in save_slots:
		var slot_id: String = str(slot.get("id", ""))
		var label: String = str(slot.get("name", slot_id))
		if slot_id == active_slot_id:
			label += "  (ACTIVE)"
		var button := Button.new()
		button.text = label
		button.custom_minimum_size.y = 42
		button.pressed.connect(select_save_slot.bind(slot_id))
		button.add_theme_stylebox_override(
			"normal",
			make_crafting_list_style(slot_id == selected_save_id)
		)
		button.add_theme_stylebox_override("hover", make_crafting_list_style(true))
		save_list.add_child(button)
		save_slot_buttons.append(button)
	update_save_selection()


func update_save_selection() -> void:
	var slot_index := find_save_slot_index(selected_save_id)
	if slot_index < 0:
		save_selected_label.text = "Select a world to load."
		load_world_button.disabled = true
		return
	var slot: Dictionary = save_slots[slot_index]
	save_selected_label.text = "Selected: %s  ·  Seed %d" % [
		str(slot.get("name", selected_save_id)),
		int(slot.get("seed", DEFAULT_WORLD_SEED))
	]
	load_world_button.disabled = selected_save_id == active_slot_id


func select_save_slot(slot_id: String) -> void:
	selected_save_id = slot_id
	refresh_save_list()


func save_now_pressed() -> void:
	if save_current_slot():
		save_status_label.text = "Saved %s." % slot_name_for_id(active_slot_id)
	else:
		save_status_label.text = "Save failed. Check the Godot output for details."


func slot_name_for_id(slot_id: String) -> String:
	var slot_index := find_save_slot_index(slot_id)
	if slot_index < 0:
		return slot_id
	return str(save_slots[slot_index].get("name", slot_id))


func create_new_world() -> void:
	if not save_current_slot():
		save_status_label.text = "Could not save the current world; no new world was created."
		return
	var slot_name := save_name_input.text.strip_edges()
	if slot_name.is_empty():
		slot_name = "World %d" % next_slot_number
	var slot_id := "world_%d" % next_slot_number
	next_slot_number += 1
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var seed_value := rng.randi_range(1, 2147483647)
	save_slots.append({
		"id": slot_id,
		"name": slot_name,
		"seed": seed_value,
		"player_position": [],
		"health": 100
	})
	active_slot_id = slot_id
	selected_save_id = slot_id
	inventory_save_path = inventory_path_for_slot(slot_id)
	position = Vector3.ZERO
	await voxel_world.call("start_new_slot", slot_id, seed_value)
	inventory = make_starter_inventory()
	health = 100
	velocity = Vector3.ZERO
	spawn_at(int(voxel_world.call("height_at", 0, 0)))
	for tool in ["copper_pickaxe", "copper_axe", "copper_sword"]:
		inventory[tool] = 1
	save_inventory()
	voxel_world.call("spawn_enemies", self)
	save_current_slot()
	save_name_input.clear()
	update_hotbar()
	update_held_tool()
	refresh_save_list()
	save_status_label.text = "Created and entered %s." % slot_name


func load_selected_world() -> void:
	var slot_index := find_save_slot_index(selected_save_id)
	if slot_index < 0 or selected_save_id == active_slot_id:
		return
	if not save_current_slot():
		save_status_label.text = "Could not save the current world; load cancelled."
		return
	var slot: Dictionary = save_slots[slot_index]
	active_slot_id = str(slot["id"])
	inventory_save_path = inventory_path_for_slot(active_slot_id)
	var saved_position = slot.get("player_position", [])
	var desired_position := Vector3.ZERO
	if saved_position is Array and saved_position.size() == 3:
		desired_position = Vector3(float(saved_position[0]), float(saved_position[1]), float(saved_position[2]))
	position = desired_position
	await voxel_world.call("load_slot", active_slot_id, int(slot.get("seed", DEFAULT_WORLD_SEED)))
	inventory = make_starter_inventory()
	load_inventory()
	for tool in ["copper_pickaxe", "copper_axe", "copper_sword"]:
		inventory[tool] = maxi(1, int(inventory.get(tool, 1)))
	health = clampi(int(slot.get("health", 100)), 0, 100)
	if saved_position is Array and saved_position.size() == 3:
		var safe_spawn: Vector3 = voxel_world.call("find_safe_spawn_position", desired_position)
		global_position = safe_spawn
	else:
		spawn_at(int(voxel_world.call("height_at", 0, 0)))
	velocity = Vector3.ZERO
	voxel_world.call("spawn_enemies", self)
	save_slot_index()
	update_hotbar()
	update_held_tool()
	refresh_save_list()
	save_status_label.text = "Loaded %s." % str(slot.get("name", active_slot_id))


func toggle_world_saves() -> void:
	if crafting_panel.visible and crafting_tabs.current_tab == 2:
		close_game_panel()
	else:
		open_game_panel(2)


func _on_hotbar_slot_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		select_hotbar_item(index)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if crafting_panel.visible:
				crafting_panel.visible = false
				recapture_after_crafting = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.keycode == KEY_C:
			toggle_crafting()
		elif event.keycode == KEY_I:
			toggle_inventory()
		elif event.keycode == KEY_K:
			toggle_world_saves()
		elif event.keycode == KEY_H:
			drink_healing_tonic()
		elif event.keycode >= KEY_1 and event.keycode <= KEY_9:
			select_hotbar_item(event.keycode - KEY_1)
		elif event.keycode == KEY_0:
			select_hotbar_item(9)
		elif event.keycode == KEY_R and health <= 0:
			health = 60
			show_message("Back on your feet — right where you fell.")
			update_health_label()

	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			select_hotbar_item(selected_item - 1)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			select_hotbar_item(selected_item + 1)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
					return
				mining_active = true
				mining_warning = ""
			else:
				stop_mining()
		elif event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			place_target()

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * LOOK_SENSITIVITY)
		camera.rotate_x(-event.relative.y * LOOK_SENSITIVITY)
		camera.rotation.x = clampf(camera.rotation.x, deg_to_rad(-85), deg_to_rad(85))


func _process(delta: float) -> void:
	depth_refresh_timer -= delta
	if depth_refresh_timer <= 0.0:
		depth_refresh_timer = 0.5
		if position.y < -2.0:
			cave_depth_label.text = "%s  ·  Depth %dm" % [
				str(voxel_world.call("cave_layer_name", position.y)),
				roundi(-position.y)
			]
		else:
			cave_depth_label.text = "Surface"
	enemy_swing_delay = maxf(0.0, enemy_swing_delay - delta)
	tool_attack_time = maxf(0.0, tool_attack_time - delta)
	mining_impact_timer = maxf(0.0, mining_impact_timer - delta)
	mining_camera_shake = maxf(0.0, mining_camera_shake - delta * 0.18)
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var bob_target := clampf(horizontal_speed / 7.0, 0.0, 1.0) if is_on_floor() and health > 0 else 0.0
	camera_bob_strength = move_toward(camera_bob_strength, bob_target, delta * 8.0)
	camera_bob_phase += delta * (15.0 if Input.is_action_pressed("sprint") else 11.0)
	var shake_phase := float(Time.get_ticks_msec()) * 0.07
	camera.position = Vector3(
		sin(shake_phase) * mining_camera_shake + sin(camera_bob_phase * 0.5) * camera_bob_strength * 0.035,
		1.62 + absf(cos(shake_phase)) * mining_camera_shake * 0.5 + sin(camera_bob_phase) * camera_bob_strength * 0.06,
		0
	)
	camera.rotation.z = sin(camera_bob_phase * 0.5) * camera_bob_strength * 0.012
	if is_instance_valid(held_tool_root) and held_tool_root.visible:
		if get_tool_family(get_selected_hotbar_item()) == "sword" and tool_attack_time > 0.0:
			var progress := 1.0 - tool_attack_time / 0.28
			var swing := sin(progress * PI)
			held_tool_root.rotation = Vector3(
				deg_to_rad(-12) - swing * 0.72,
				deg_to_rad(-14) + swing * 0.22,
				deg_to_rad(-32) + swing * 0.85
			)
		elif mining_impact_timer > 0.0:
			var impact_progress := 1.0 - mining_impact_timer / 0.16
			var impact_swing := sin(impact_progress * PI)
			held_tool_root.rotation = Vector3(
				deg_to_rad(-12) - impact_swing * 0.62,
				deg_to_rad(-14),
				deg_to_rad(-32) + impact_swing * 0.78
			)
		elif mining_active:
			var swing := sin(float(Time.get_ticks_msec()) * 0.035) * 0.23
			held_tool_root.rotation = Vector3(deg_to_rad(-12) + swing, deg_to_rad(-14), deg_to_rad(-32) + swing)
		else:
			held_tool_root.rotation = Vector3(deg_to_rad(-12), deg_to_rad(-14), deg_to_rad(-32))


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	elif health > 0 and Input.is_action_pressed("jump"):
		velocity.y = 7.0
		if is_instance_valid(audio_manager):
			audio_manager.call("play_world_sound", "jump", global_position)

	damage_knockback = damage_knockback.move_toward(Vector3.ZERO, delta * 10.0)
	if crafting_panel.visible:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	if health <= 0:
		velocity.x = 0
		velocity.z = 0
		move_and_slide()
		if mining_active:
			update_mining(delta)
		return

	var input_direction := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_direction.x, 0, input_direction.y)).normalized()
	var speed := 7.0 if Input.is_action_pressed("sprint") else 4.5
	if int(inventory.get("swift_charm", 0)) > 0:
		speed += 1.5
	velocity.x = direction.x * speed + damage_knockback.x
	velocity.z = direction.z * speed + damage_knockback.z
	move_and_slide()
	if mining_active:
		update_mining(delta)


func take_damage(amount: int, attacker_position: Vector3 = Vector3.ZERO) -> void:
	if health <= 0:
		return
	if is_instance_valid(audio_manager):
		audio_manager.call("play_world_sound", "player_damage", global_position)
	var armor := 0
	match get_best_armor().get_slice("_", 0):
		"copper":
			armor = 3
		"iron":
			armor = 4
		"silver":
			armor = 6
		"gold":
			armor = 8
		"moonstone":
			armor = 10
		"abyssal":
			armor = 12
	health = maxi(0, health - maxi(1, amount - armor))
	if attacker_position != Vector3.ZERO:
		var knockback := global_position - attacker_position
		knockback.y = 0
		if knockback.length_squared() > 0.01:
			knockback = knockback.normalized()
			damage_knockback += knockback * 4.0
			velocity.y = maxf(velocity.y, 2.0)
	update_health_label()
	if health == 0:
		stop_mining()
		show_message("Down! Press R to recover here; you won't be teleported.")


func enemy_defeated(enemy_type: String) -> void:
	var drops := {
		"slime": "slime_gel",
		"cave_slime": "slime_gel",
		"cave_bat": "bat_wing",
		"cave_spider": "spider_silk",
		"forest_boar": "boar_tusk",
		"frost_wisp": "frost_shard",
		"deep_guardian": "guardian_core"
	}
	var drop: String = drops.get(enemy_type, "")
	if not drop.is_empty():
		inventory[drop] = int(inventory.get(drop, 0)) + 1
		save_inventory()
		update_hotbar()
	show_message("%s defeated!" % enemy_type.replace("_", " ").capitalize())


func drink_healing_tonic() -> void:
	if health <= 0:
		show_message("Press R to recover before using a tonic.")
		return
	if int(inventory.get("healing_tonic", 0)) <= 0:
		show_message("You don't have a healing tonic.")
		return
	if health >= 100:
		show_message("You're already at full health.")
		return
	inventory["healing_tonic"] = int(inventory["healing_tonic"]) - 1
	health = mini(100, health + 35)
	save_inventory()
	update_hotbar()
	update_health_label()
	show_message("Healing tonic restored your strength.")


func get_aim_result() -> Dictionary:
	var origin := camera.global_position
	var destination := origin - camera.global_transform.basis.z * 6.0
	var query := PhysicsRayQueryParameters3D.create(origin, destination)
	query.exclude = [get_rid()]
	query.collision_mask = 5
	return get_world_3d().direct_space_state.intersect_ray(query)


func cell_from_hit(result: Dictionary) -> Vector3i:
	var local_hit: Vector3 = voxel_world.to_local(result.get("position"))
	var local_normal: Vector3 = voxel_world.global_transform.basis.inverse() * result.get("normal")
	return voxel_world.local_to_map(local_hit - local_normal * 0.51)


func get_mining_duration(block_type: String) -> float:
	var item := get_selected_hotbar_item()
	var family := get_tool_family(item)
	var tier := get_tool_tier(item)
	if block_type == "bedrock":
		return 0.0
	if block_type in [
		"stone", "copper_ore", "iron_ore", "gold_ore",
		"silver_ore", "moonstone_ore", "mossy_stone"
	]:
		if family != "pickaxe" or tier < required_pickaxe_tier(block_type):
			return 0.0
		var base_duration := 0.65
		match block_type:
			"copper_ore":
				base_duration = 0.9
			"iron_ore":
				base_duration = 1.15
			"gold_ore":
				base_duration = 1.45
			"silver_ore":
				base_duration = 1.3
			"moonstone_ore":
				base_duration = 1.7
			"mossy_stone":
				base_duration = 0.85
		return maxf(0.28, base_duration * (1.0 - float(tier) * 0.12))
	if block_type == "wood":
		return maxf(0.22, 0.55 - float(tier) * 0.07) if family == "axe" else 0.0
	if family == "sword":
		return 0.0
	if family == "pickaxe" or family == "axe":
		return 0.35
	return 0.75 if block_type != "torch" else 0.3


func required_pickaxe_tier(block_type: String) -> int:
	var ore_tier := ORE_TIERS.find(block_type.trim_suffix("_ore"))
	if ore_tier < 0:
		return 0
	return maxi(ore_tier - 1, 0)


func update_mining(delta: float) -> void:
	mine_sound_timer = maxf(0.0, mine_sound_timer - delta)
	var result := get_aim_result()
	if result.is_empty():
		clear_mining_overlay()
		return

	var collider = result.get("collider")
	if collider is Node and collider.is_in_group("enemies"):
		clear_mining_overlay()
		var selected_tool := get_selected_hotbar_item()
		if get_tool_family(selected_tool) == "sword":
			if enemy_swing_delay <= 0.0:
				var damage := 25 + get_tool_tier(selected_tool) * 10
				var remaining_health: int = collider.call("take_hit", damage, global_position)
				tool_attack_time = 0.28
				enemy_swing_delay = maxf(0.22, 0.45 - float(get_tool_tier(selected_tool)) * 0.045)
				if remaining_health > 0:
					show_message("Hit! Enemy health: %d" % remaining_health)
		elif enemy_swing_delay <= 0.0:
			show_message("Equip a sword to attack.")
			enemy_swing_delay = 1.0
		return

	var target_cell: Vector3i
	if collider is Node and collider.is_in_group("placed_torches"):
		target_cell = collider.get_meta("grid_position")
	else:
		target_cell = cell_from_hit(result)
	var target_type: String = voxel_world.call("get_block_type", target_cell)
	if target_type.is_empty():
		clear_mining_overlay()
		return
	var duration := get_mining_duration(target_type)
	if duration <= 0.0:
		var warning := "You need a pickaxe for stone."
		if target_type == "bedrock":
			warning = "Bedrock cannot be mined."
		elif target_type in ["copper_ore", "iron_ore", "gold_ore", "silver_ore", "moonstone_ore"]:
			var needed_tier := required_pickaxe_tier(target_type)
			var needed_material := String(ORE_TIERS[needed_tier]).capitalize()
			var article := "an" if needed_material == "Iron" else "a"
			warning = "You need %s %s Pickaxe for this ore." % [article, needed_material]
		elif target_type == "wood":
			warning = "You need an axe for wood."
		elif get_tool_family(get_selected_hotbar_item()) == "sword":
			warning = "Swords are for enemies, not mining."
		if warning != mining_warning:
			show_message(warning)
			mining_warning = warning
		clear_mining_overlay()
		return
	mining_warning = ""
	if mine_sound_timer <= 0.0:
		if is_instance_valid(audio_manager):
			audio_manager.call("play_world_sound", "mine_tap", global_position)
		mine_sound_timer = 0.34
	if not has_mining_target or target_cell != mining_target:
		clear_mining_overlay()
		mining_target = target_cell
		mining_progress = 0.0
		mining_crack_stage = -1
		has_mining_target = true
	mining_progress += delta
	var next_stage := clampi(floori(mining_progress / duration * 5.0), 0, 4)
	if target_type == "torch":
		mining_crack_stage = -1
	elif next_stage != mining_crack_stage:
		mining_crack_stage = next_stage
		voxel_world.call("set_mining_overlay", mining_target, mining_crack_stage)
	if mining_progress >= duration:
		var mined_type: String = voxel_world.call("break_block", mining_target)
		if not mined_type.is_empty() and is_instance_valid(audio_manager):
			var break_position: Vector3 = voxel_world.to_global(voxel_world.map_to_local(mining_target))
			audio_manager.call("play_world_sound", "block_break", break_position)
		if not mined_type.is_empty() and inventory.has(mined_type):
			mining_impact_timer = 0.16
			mining_camera_shake = 0.045
			inventory[mined_type] = int(inventory[mined_type]) + 1
			save_inventory()
			update_hotbar()
			show_message("+1 %s" % mined_type.replace("_", " ").capitalize())
		clear_mining_overlay()


func clear_mining_overlay() -> void:
	if has_mining_target and mining_crack_stage >= 0:
		voxel_world.call("set_mining_overlay", mining_target, -1)
	mining_progress = 0.0
	mining_crack_stage = -1
	has_mining_target = false


func stop_mining() -> void:
	mining_active = false
	clear_mining_overlay()
	mining_warning = ""


func place_target() -> void:
	var result := get_aim_result()
	if result.is_empty():
		return
	var collider = result.get("collider")
	if collider is Node and collider.is_in_group("enemies"):
		return
	var target_cell: Vector3i
	if collider is Node and collider.is_in_group("placed_torches"):
		target_cell = collider.get_meta("grid_position")
	else:
		target_cell = cell_from_hit(result)
	if str(voxel_world.call("get_block_type", target_cell)).is_empty():
		return
	var item := get_selected_hotbar_item()
	if not PLACEABLE_ITEMS.has(item):
		show_message("Select a block stack to place.")
		return
	var count := int(inventory.get(item, 0))
	if count <= 0:
		show_message("You're out of %s." % ITEM_NAMES[selected_item].to_lower())
		return
	var local_normal: Vector3 = voxel_world.global_transform.basis.inverse() * result.get("normal")
	var normal_cell := Vector3i(roundi(local_normal.x), roundi(local_normal.y), roundi(local_normal.z))
	var cell := target_cell + normal_cell
	var feet_cell_y := floori(position.y + 0.5)
	if absf(position.x - cell.x) < 0.8 and absf(position.z - cell.z) < 0.8 and cell.y >= feet_cell_y and cell.y <= feet_cell_y + 1:
		show_message("There's no room for a block there.")
		return
	if voxel_world.call("place_block", cell, item):
		if is_instance_valid(audio_manager):
			var place_position: Vector3 = voxel_world.to_global(voxel_world.map_to_local(cell))
			audio_manager.call("play_world_sound", "block_place", place_position)
		inventory[item] = count - 1
		save_inventory()
		update_hotbar()
