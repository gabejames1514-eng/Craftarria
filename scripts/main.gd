extends Node3D

const WORLD_SCENE = preload("res://scenes/voxel_world.tscn")
const PLAYER_SCENE = preload("res://scenes/player.tscn")
const ENVIRONMENT_SCENE = preload("res://scenes/world_environment.tscn")
const MENU_SCENE = preload("res://scenes/main_menu.tscn")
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
	var environment_root := ENVIRONMENT_SCENE.instantiate() as Node3D
	world_environment = environment_root.get_node("WorldEnvironment") as WorldEnvironment
	sunlight = environment_root.get_node("Sunlight") as DirectionalLight3D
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
	world_environment.environment = environment
	add_child(environment_root)

	make_main_menu()


func make_main_menu() -> void:
	menu_layer = MENU_SCENE.instantiate() as CanvasLayer
	menu_layer.set("world_name", str(read_active_slot().get("name", "My World")))
	menu_layer.connect("continue_requested", Callable(self, "start_game"))
	menu_layer.connect("quit_requested", Callable(self, "quit_game"))
	menu_layer.layer = 15
	add_child(menu_layer)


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
	var world := WORLD_SCENE.instantiate() as GridMap
	world.set("active_slot_id", slot_id)
	world.set("world_seed", world_seed)
	world.set("world_save_path", world_save_path(slot_id))
	add_child(world)
	world.connect("generation_progress", Callable(self, "_on_generation_progress"))
	world.call("initialize_world", start_position)
	while not bool(world.get("generation_finished")):
		await get_tree().process_frame

	var player := PLAYER_SCENE.instantiate() as CharacterBody3D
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
