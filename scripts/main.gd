extends Node3D

const WORLD_SCRIPT = preload("res://scripts/voxel_world.gd")
const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const SAVE_INDEX_PATH = "user://little_worlds_saves.json"
const DEFAULT_SLOT_ID = "world_1"
const DEFAULT_WORLD_SEED = 734251

var world_environment: WorldEnvironment
var sunlight: DirectionalLight3D
var menu_layer: CanvasLayer
var loading_layer: CanvasLayer
var loading_label: Label
var loading_bar: ProgressBar
var day_cycle := 0.25
var game_starting := false


func _ready() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.27, 0.55, 0.68)
	sky_material.sky_horizon_color = Color(0.75, 0.84, 0.78)
	sky_material.ground_bottom_color = Color(0.22, 0.3, 0.25)
	sky_material.ground_horizon_color = Color(0.65, 0.72, 0.64)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.79, 0.76)
	environment.ambient_light_energy = 0.5
	world_environment = WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)

	sunlight = DirectionalLight3D.new()
	sunlight.rotation_degrees = Vector3(-48, -32, 0)
	sunlight.light_color = Color(1.0, 0.91, 0.72)
	sunlight.light_energy = 1.1
	sunlight.shadow_enabled = true
	add_child(sunlight)

	make_main_menu()


func make_main_menu() -> void:
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 15
	add_child(menu_layer)

	var background := ColorRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.color = Color(0.025, 0.055, 0.06)
	menu_layer.add_child(background)

	var accent := ColorRect.new()
	accent.anchor_left = 0.0
	accent.anchor_top = 0.0
	accent.anchor_right = 0.012
	accent.anchor_bottom = 1.0
	accent.color = Color(0.64, 0.78, 0.39)
	menu_layer.add_child(accent)

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -270
	panel.offset_top = -270
	panel.offset_right = 270
	panel.offset_bottom = 270
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.055, 0.09, 0.09, 0.98)
	panel_style.border_color = Color(0.56, 0.69, 0.43, 0.72)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(16)
	panel.add_theme_stylebox_override("panel", panel_style)
	menu_layer.add_child(panel)

	var margins := MarginContainer.new()
	margins.add_theme_constant_override("margin_left", 38)
	margins.add_theme_constant_override("margin_top", 32)
	margins.add_theme_constant_override("margin_right", 38)
	margins.add_theme_constant_override("margin_bottom", 30)
	panel.add_child(margins)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	margins.add_child(content)

	var eyebrow := Label.new()
	eyebrow.text = "A PROCEDURAL SURVIVAL ADVENTURE"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_font_size_override("font_size", 12)
	eyebrow.add_theme_color_override("font_color", Color(0.67, 0.78, 0.57))
	content.add_child(eyebrow)

	var title := Label.new()
	title.text = "CRAFTARRIA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(0.91, 0.94, 0.79))
	content.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "DIG DEEP. BUILD BIG. SURVIVE."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color(0.72, 0.79, 0.73))
	content.add_child(subtitle)

	var separator := HSeparator.new()
	content.add_child(separator)

	var active_slot := read_active_slot()
	var world_label := Label.new()
	world_label.text = "READY TO EXPLORE   |   %s" % str(active_slot.get("name", "My World"))
	world_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	world_label.add_theme_font_size_override("font_size", 14)
	world_label.add_theme_color_override("font_color", Color(0.84, 0.88, 0.79))
	content.add_child(world_label)

	var continue_button := make_menu_button("CONTINUE", true)
	continue_button.pressed.connect(start_game)
	content.add_child(continue_button)

	var controls := Label.new()
	controls.text = "WASD  MOVE     SPACE  JUMP\nLEFT CLICK  MINE / ATTACK     RIGHT CLICK  PLACE\nC  CRAFT     I  INVENTORY     K  WORLD SAVES"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_theme_font_size_override("font_size", 12)
	controls.add_theme_color_override("font_color", Color(0.7, 0.76, 0.72))
	controls.add_theme_constant_override("line_spacing", 5)
	content.add_child(controls)

	var worlds_hint := Label.new()
	worlds_hint.text = "Create or load worlds after entering with K."
	worlds_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	worlds_hint.add_theme_font_size_override("font_size", 12)
	worlds_hint.add_theme_color_override("font_color", Color(0.55, 0.65, 0.61))
	content.add_child(worlds_hint)

	var quit_button := make_menu_button("QUIT GAME", false)
	quit_button.pressed.connect(quit_game)
	content.add_child(quit_button)


func make_menu_button(button_text: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = button_text
	button.custom_minimum_size = Vector2(0, 52 if primary else 42)
	button.add_theme_font_size_override("font_size", 16 if primary else 13)
	button.add_theme_color_override("font_color", Color(0.95, 0.96, 0.88))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_stylebox_override(
		"normal",
		make_menu_button_style(Color(0.28, 0.4, 0.23) if primary else Color(0.12, 0.17, 0.16))
	)
	button.add_theme_stylebox_override(
		"hover",
		make_menu_button_style(Color(0.38, 0.52, 0.29) if primary else Color(0.19, 0.26, 0.22))
	)
	button.add_theme_stylebox_override("pressed", make_menu_button_style(Color(0.2, 0.3, 0.18)))
	return button


func make_menu_button_style(background_color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background_color
	style.border_color = Color(0.69, 0.8, 0.53, 0.65)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(8)
	return style


func quit_game() -> void:
	get_tree().quit()


func start_game() -> void:
	if game_starting:
		return
	game_starting = true
	menu_layer.queue_free()
	var active_slot := read_active_slot()
	var slot_id := str(active_slot.get("id", DEFAULT_SLOT_ID))
	var world_seed := int(active_slot.get("seed", DEFAULT_WORLD_SEED))
	var saved_position = active_slot.get("player_position", [])
	var start_position := Vector3.ZERO
	if saved_position is Array and saved_position.size() == 3:
		start_position = Vector3(
			float(saved_position[0]),
			float(saved_position[1]),
			float(saved_position[2])
		)
	make_loading_screen()
	await get_tree().process_frame
	var world := GridMap.new()
	world.name = "VoxelWorld"
	world.set_script(WORLD_SCRIPT)
	world.set("active_slot_id", slot_id)
	world.set("world_seed", world_seed)
	world.set("world_save_path", world_save_path(slot_id))
	add_child(world)
	world.connect("generation_progress", Callable(self, "_on_generation_progress"))
	world.call("initialize_world", start_position)
	while not bool(world.get("generation_finished")):
		await get_tree().process_frame

	var player := CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	player.set("voxel_world", world)
	player.set("active_slot_id", slot_id)
	player.set("inventory_save_path", inventory_save_path(slot_id))
	add_child(player)
	if saved_position is Array and saved_position.size() == 3:
		var desired_spawn := Vector3(
			float(saved_position[0]),
			float(saved_position[1]),
			float(saved_position[2])
		)
		var safe_spawn: Vector3 = world.call("find_safe_spawn_position", desired_spawn)
		player.global_position = safe_spawn
	else:
		player.call("spawn_at", world.call("height_at", 0, 0))
	player.set("health", clampi(int(active_slot.get("health", 100)), 0, 100))
	player.call("update_health_label")
	world.call("spawn_enemies", player)
	loading_layer.queue_free()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func make_loading_screen() -> void:
	loading_layer = CanvasLayer.new()
	loading_layer.layer = 20
	add_child(loading_layer)
	var background := ColorRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.color = Color(0.035, 0.07, 0.08)
	loading_layer.add_child(background)

	var title := Label.new()
	title.text = "CRAFTARRIA"
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	title.position = Vector2(-210, -70)
	title.size = Vector2(420, 42)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.84, 0.91, 0.69))
	loading_layer.add_child(title)

	loading_label = Label.new()
	loading_label.text = "Preparing your world..."
	loading_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	loading_label.position = Vector2(-210, -12)
	loading_label.size = Vector2(420, 28)
	loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_label.add_theme_color_override("font_color", Color(0.82, 0.87, 0.83))
	loading_layer.add_child(loading_label)

	loading_bar = ProgressBar.new()
	loading_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	loading_bar.position = Vector2(-180, 28)
	loading_bar.size = Vector2(360, 18)
	loading_bar.show_percentage = false
	loading_bar.max_value = 1.0
	loading_layer.add_child(loading_bar)


func _on_generation_progress(completed: int, total: int) -> void:
	loading_bar.value = float(completed) / float(maxi(total, 1))
	loading_label.text = "Generating nearby terrain... %d / %d" % [completed, total]


func read_active_slot() -> Dictionary:
	var default_slot := {
		"id": DEFAULT_SLOT_ID,
		"name": "My World",
		"seed": DEFAULT_WORLD_SEED
	}
	if not FileAccess.file_exists(SAVE_INDEX_PATH):
		return default_slot
	var file := FileAccess.open(SAVE_INDEX_PATH, FileAccess.READ)
	if file == null:
		push_warning("Couldn't open the world save index; starting the default world.")
		return default_slot
	var save_data = JSON.parse_string(file.get_as_text())
	if not save_data is Dictionary or not save_data.get("slots", []) is Array:
		push_warning("The world save index is invalid; starting the default world.")
		return default_slot
	var active_id := str(save_data.get("active_slot", DEFAULT_SLOT_ID))
	for slot in save_data["slots"]:
		if slot is Dictionary and str(slot.get("id", "")) == active_id:
			if not is_valid_slot_id(active_id):
				break
			return slot
	push_warning("The active world save is missing; starting the default world.")
	return default_slot


func is_valid_slot_id(slot_id: String) -> bool:
	return slot_id.begins_with("world_") and slot_id.trim_prefix("world_").is_valid_int()


func world_save_path(slot_id: String) -> String:
	return "user://little_worlds_%s_world.json" % slot_id


func inventory_save_path(slot_id: String) -> String:
	return "user://little_worlds_%s_inventory.json" % slot_id


func _process(delta: float) -> void:
	day_cycle = fposmod(day_cycle + delta / 240.0, 1.0)
	var sun_height := sin(day_cycle * TAU)
	var daylight := clampf((sun_height + 0.12) / 0.72, 0.0, 1.0)
	sunlight.rotation_degrees = Vector3(-sun_height * 80.0, -32, 0)
	sunlight.light_energy = 0.03 + daylight * 1.1
	world_environment.environment.ambient_light_energy = 0.08 + daylight * 0.42
