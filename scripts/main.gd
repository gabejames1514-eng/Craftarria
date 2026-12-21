extends Node3D

const WORLD_SCRIPT = preload("res://scripts/voxel_world.gd")
const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const SAVE_INDEX_PATH = "user://little_worlds_saves.json"
const DEFAULT_SLOT_ID = "world_1"
const DEFAULT_WORLD_SEED = 734251

var world_environment: WorldEnvironment
var sunlight: DirectionalLight3D
var day_cycle := 0.25


func _ready() -> void:
	var active_slot := read_active_slot()
	var slot_id := str(active_slot.get("id", DEFAULT_SLOT_ID))
	var world_seed := int(active_slot.get("seed", DEFAULT_WORLD_SEED))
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

	var world := GridMap.new()
	world.name = "VoxelWorld"
	world.set_script(WORLD_SCRIPT)
	world.set("active_slot_id", slot_id)
	world.set("world_seed", world_seed)
	world.set("world_save_path", world_save_path(slot_id))
	add_child(world)

	var player := CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	player.set("voxel_world", world)
	player.set("active_slot_id", slot_id)
	player.set("inventory_save_path", inventory_save_path(slot_id))
	player.call("spawn_at", world.call("height_at", 0, 0))
	add_child(player)
	var saved_position = active_slot.get("player_position", [])
	if saved_position is Array and saved_position.size() == 3:
		player.position = Vector3(
			float(saved_position[0]),
			float(saved_position[1]),
			float(saved_position[2])
		)
	else:
		player.call("spawn_at", world.call("height_at", 0, 0))
	player.set("health", clampi(int(active_slot.get("health", 100)), 0, 100))
	player.call("update_health_label")
	world.call("spawn_enemies", player)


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
