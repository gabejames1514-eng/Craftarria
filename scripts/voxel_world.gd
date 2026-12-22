extends GridMap

signal generation_progress(completed: int, total: int)
signal generation_completed

const LEGACY_SAVE_PATH = "user://little_worlds_save.json"
const SAVE_PATH = "user://little_worlds_edits.json"
const DEFAULT_WORLD_SEED = 734251
const CHUNK_SIZE = 16
const STREAM_RADIUS = 2
const CHUNK_WORK_BUDGET_USEC = 2000
const CHUNK_WORK_CHECK_INTERVAL = 16
const SPAWN_RADIUS = 12
const WORLD_DEPTH = 72
const UPPER_CAVE_FLOOR = -32
const DEEP_CAVE_FLOOR = -52
const ENTRANCE_GRID_SIZE = 64
const ENTRANCE_TUNNEL_DEPTH = 34
const CAVE_ROOM_GRID_SIZE = 40
const LEGACY_WORLD_RADIUS = 10
const LEGACY_SAVE_LIMIT = 12
const BLOCK_TYPES = [
	"grass", "dirt", "stone", "sand", "wood", "leaves",
	"copper_ore", "iron_ore", "gold_ore", "snow", "moss",
	"silver_ore", "moonstone_ore", "mossy_stone", "bedrock"
]
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")

var blocks: Dictionary = {}
var item_ids: Dictionary = {}
var torches: Dictionary = {}
var world_edits: Dictionary = {}
var chunk_edits: Dictionary = {}
var active_slot_id := "world_1"
var world_seed := DEFAULT_WORLD_SEED
var world_save_path := "user://little_worlds_world_1.json"
var terrain_noise := FastNoiseLite.new()
var detail_noise := FastNoiseLite.new()
var biome_noise := FastNoiseLite.new()
var cave_noise := FastNoiseLite.new()
var cave_room_cache: Dictionary = {}
var entrance_cache: Dictionary = {}
var entrance_height_cache: Dictionary = {}
var ore_noise := FastNoiseLite.new()
var iron_noise := FastNoiseLite.new()
var gold_noise := FastNoiseLite.new()
var silver_noise := FastNoiseLite.new()
var moonstone_noise := FastNoiseLite.new()
var cave_crystal_materials: Array[StandardMaterial3D] = []
var mushroom_stem_material: StandardMaterial3D
var mushroom_cap_material: StandardMaterial3D
var crack_textures: Array[ImageTexture] = []
var crack_materials: Array[StandardMaterial3D] = []
var mining_overlay: MeshInstance3D
var mining_overlay_cell := Vector3i.ZERO
var save_timer: Timer
var loaded_chunks: Dictionary = {}
var generating_chunks: Dictionary = {}
var desired_chunks: Dictionary = {}
var chunk_cells: Dictionary = {}
var chunk_roots: Dictionary = {}
var stream_queue: Array[Vector2i] = []
var unload_queue: Array[Vector2i] = []
var unload_next := false
var current_player: CharacterBody3D
var last_stream_center := Vector2i(2147483647, 2147483647)
var stream_check_timer := 0.0
var active_chunk_root: Node3D
var generation_finished := false
var stream_operation_active := false
var bulk_generation_active := false
var safety_floor: StaticBody3D


func _ready() -> void:
	make_mesh_library()
	make_crack_textures()
	make_cave_decor_materials()
	make_safety_floor()
	save_timer = Timer.new()
	save_timer.one_shot = true
	save_timer.wait_time = 0.6
	save_timer.timeout.connect(save_world)
	add_child(save_timer)
	tree_exiting.connect(save_world)
	configure_world_noise()


func initialize_world(start_position: Vector3) -> void:
	generation_finished = false
	bulk_generation_active = true
	stream_operation_active = true
	desired_chunks.clear()
	var center := chunk_from_position(start_position)
	var chunks: Array[Vector2i] = []
	for x in range(center.x - STREAM_RADIUS, center.x + STREAM_RADIUS + 1):
		for z in range(center.y - STREAM_RADIUS, center.y + STREAM_RADIUS + 1):
			var chunk := Vector2i(x, z)
			chunks.append(chunk)
			desired_chunks[chunk] = true
	chunks.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a - center).length_squared() < (b - center).length_squared()
	)
	for index in range(chunks.size()):
		await generate_chunk(chunks[index])
		generation_progress.emit(index + 1, chunks.size())
	await load_saved_world()
	last_stream_center = center
	generation_finished = true
	generation_completed.emit()
	stream_operation_active = false
	bulk_generation_active = false


func chunk_from_position(position: Vector3) -> Vector2i:
	return Vector2i(
		floori(position.x / CHUNK_SIZE),
		floori(position.z / CHUNK_SIZE)
	)


func chunk_work_budget_exceeded(started_usec: int) -> bool:
	return Time.get_ticks_usec() - started_usec >= CHUNK_WORK_BUDGET_USEC


func _process(delta: float) -> void:
	if not is_instance_valid(current_player):
		return
	var player_local_position := to_local(current_player.global_position)
	safety_floor.position.x = player_local_position.x
	safety_floor.position.z = player_local_position.z
	if bulk_generation_active:
		return
	stream_check_timer -= delta
	if stream_check_timer <= 0.0:
		stream_check_timer = 0.2
		var center := chunk_from_position(current_player.global_position)
		if center != last_stream_center:
			update_streamed_chunks(center)
			last_stream_center = center
	if stream_operation_active:
		return
	if not unload_queue.is_empty() and (stream_queue.is_empty() or unload_next):
		var chunk_to_unload: Vector2i = unload_queue.pop_front()
		stream_operation_active = true
		await unload_chunk(chunk_to_unload)
		stream_operation_active = false
		unload_next = false
	elif not stream_queue.is_empty():
		var next_chunk: Vector2i = stream_queue.pop_front()
		if not loaded_chunks.has(next_chunk) and not generating_chunks.has(next_chunk):
			stream_operation_active = true
			await generate_chunk(next_chunk)
			stream_operation_active = false
		unload_next = true
	elif not unload_queue.is_empty():
		var chunk_to_unload: Vector2i = unload_queue.pop_front()
		stream_operation_active = true
		await unload_chunk(chunk_to_unload)
		stream_operation_active = false
		unload_next = false


func update_streamed_chunks(center: Vector2i) -> void:
	var desired: Dictionary = {}
	desired_chunks.clear()
	stream_queue.clear()
	unload_queue.clear()
	for x in range(center.x - STREAM_RADIUS, center.x + STREAM_RADIUS + 1):
		for z in range(center.y - STREAM_RADIUS, center.y + STREAM_RADIUS + 1):
			var chunk := Vector2i(x, z)
			desired[chunk] = true
			desired_chunks[chunk] = true
			if not loaded_chunks.has(chunk) and not generating_chunks.has(chunk) and not stream_queue.has(chunk):
				stream_queue.append(chunk)

	for chunk in loaded_chunks.keys():
		if not desired.has(chunk):
			unload_queue.append(chunk)

	stream_queue.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a - center).length_squared() < (b - center).length_squared()
	)


func unload_chunk(chunk: Vector2i) -> void:
	if not loaded_chunks.has(chunk):
		return
	if chunk_cells.has(chunk):
		var cells: Array = chunk_cells[chunk].duplicate()
		var work_started_usec := Time.get_ticks_usec()
		for cell_index in range(cells.size()):
			var cell: Vector3i = cells[cell_index]
			if torches.has(cell):
				var torch: StaticBody3D = torches[cell]
				torch.queue_free()
				torches.erase(cell)
			blocks.erase(cell)
			set_cell_item(cell, GridMap.INVALID_CELL_ITEM)
			if (cell_index + 1) % CHUNK_WORK_CHECK_INTERVAL == 0:
				if chunk_work_budget_exceeded(work_started_usec):
					await get_tree().process_frame
					work_started_usec = Time.get_ticks_usec()
		chunk_cells.erase(chunk)
	if chunk_roots.has(chunk):
		var root: Node3D = chunk_roots[chunk]
		root.queue_free()
		chunk_roots.erase(chunk)
	loaded_chunks.erase(chunk)
	if desired_chunks.has(chunk) and not stream_queue.has(chunk):
		stream_queue.append(chunk)


func apply_chunk_edits(chunk: Vector2i) -> void:
	var edits: Dictionary = chunk_edits.get(chunk, {})
	var edit_keys: Array = edits.keys()
	var work_started_usec := Time.get_ticks_usec()
	var work_check_count := 0
	for key in edit_keys:
		work_check_count += 1
		if work_check_count >= CHUNK_WORK_CHECK_INTERVAL:
			work_check_count = 0
			if chunk_work_budget_exceeded(work_started_usec):
				await get_tree().process_frame
				work_started_usec = Time.get_ticks_usec()
		var coordinates: PackedStringArray = str(key).split(",")
		if coordinates.size() != 3:
			continue
		var cell := Vector3i(coordinates[0].to_int(), coordinates[1].to_int(), coordinates[2].to_int())
		var saved_type = edits[key]
		remove_block(cell)
		if saved_type == null:
			continue
		if str(saved_type) == "torch":
			add_torch(cell)
		elif BLOCK_TYPES.has(str(saved_type)):
			add_block(cell, str(saved_type))


func make_mesh_library() -> void:
	var colors := [
		Color(0.42, 0.62, 0.27),
		Color(0.49, 0.34, 0.24),
		Color(0.49, 0.54, 0.55),
		Color(0.78, 0.68, 0.43),
		Color(0.48, 0.31, 0.17),
		Color(0.25, 0.47, 0.27),
		Color(0.5, 0.55, 0.57),
		Color(0.49, 0.56, 0.64),
		Color(0.76, 0.61, 0.2),
		Color(0.84, 0.9, 0.94),
		Color(0.26, 0.46, 0.3),
		Color(0.67, 0.72, 0.77),
		Color(0.38, 0.72, 0.9),
		Color(0.34, 0.39, 0.34),
		Color(0.15, 0.17, 0.2)
	]
	var library := MeshLibrary.new()
	for item_id in range(BLOCK_TYPES.size()):
		var type: String = BLOCK_TYPES[item_id]
		var material := StandardMaterial3D.new()
		material.albedo_color = colors[item_id]
		material.albedo_texture = make_block_texture(type, colors[item_id], item_id + 1)
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		material.roughness = 1.0
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE
		mesh.material = material
		var shape := BoxShape3D.new()
		shape.size = Vector3.ONE
		library.create_item(item_id)
		library.set_item_name(item_id, type.capitalize())
		library.set_item_mesh(item_id, mesh)
		library.set_item_shapes(item_id, [shape, Transform3D.IDENTITY])
		item_ids[type] = item_id
	mesh_library = library
	cell_size = Vector3.ONE


func make_block_texture(type: String, base_color: Color, seed_value: int) -> ImageTexture:
	var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for y in range(16):
		for x in range(16):
			var shade := rng.randf_range(0.84, 1.12)
			match type:
				"grass":
					if rng.randf() < 0.1:
						shade *= 0.68
				"dirt":
					if rng.randf() < 0.12:
						shade *= 0.78
				"stone":
					if rng.randf() < 0.16:
						shade *= 0.68
				"sand":
					if rng.randf() < 0.14:
						shade *= 0.86
				"wood":
					if x % 4 == 0:
						shade *= 0.72
					elif x % 4 == 1:
						shade *= 0.94
				"leaves":
					if rng.randf() < 0.2:
						shade *= 0.68
				"snow":
					if rng.randf() < 0.12:
						shade *= 0.78
				"moss", "mossy_stone":
					if rng.randf() < 0.2:
						shade *= 0.72
				"bedrock":
					if rng.randf() < 0.28:
						shade *= 0.55
			var pixel_color := Color(
				clampf(base_color.r * shade, 0.0, 1.0),
				clampf(base_color.g * shade, 0.0, 1.0),
				clampf(base_color.b * shade, 0.0, 1.0)
			)
			if type == "copper_ore" and rng.randf() < 0.2:
				pixel_color = Color(0.75, rng.randf_range(0.3, 0.48), 0.18)
			elif type == "iron_ore" and rng.randf() < 0.2:
				pixel_color = Color(0.72, 0.79, 0.86)
			elif type == "gold_ore" and rng.randf() < 0.2:
				pixel_color = Color(0.98, rng.randf_range(0.68, 0.84), 0.16)
			elif type == "silver_ore" and rng.randf() < 0.22:
				pixel_color = Color(0.83, 0.87, 0.91)
			elif type == "moonstone_ore" and rng.randf() < 0.24:
				pixel_color = Color(0.34, rng.randf_range(0.68, 0.9), 1.0)
			image.set_pixel(x, y, pixel_color)
	return ImageTexture.create_from_image(image)


func make_safety_floor() -> void:
	var floor_body := StaticBody3D.new()
	floor_body.name = "FallSafetyFloor"
	floor_body.position.y = -float(WORLD_DEPTH) - 2.0
	floor_body.collision_layer = 2
	floor_body.collision_mask = 0
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(100000, 1, 100000)
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)
	add_child(floor_body)
	safety_floor = floor_body


func make_cave_decor_materials() -> void:
	for color in [Color(0.18, 0.88, 0.94), Color(0.38, 0.48, 1.0), Color(0.74, 0.36, 0.92)]:
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 1.2
		material.metallic = 0.2
		material.roughness = 0.24
		cave_crystal_materials.append(material)

	mushroom_stem_material = StandardMaterial3D.new()
	mushroom_stem_material.albedo_color = Color(0.69, 0.75, 0.65)
	mushroom_cap_material = StandardMaterial3D.new()
	mushroom_cap_material.albedo_color = Color(0.36, 0.78, 0.68)
	mushroom_cap_material.emission_enabled = true
	mushroom_cap_material.emission = Color(0.12, 0.42, 0.32)
	mushroom_cap_material.emission_energy_multiplier = 0.7


func make_crack_textures() -> void:
	var lines := [
		[Vector2i(16, 16), Vector2i(8, 4)],
		[Vector2i(16, 16), Vector2i(27, 8)],
		[Vector2i(8, 4), Vector2i(4, 12)],
		[Vector2i(16, 16), Vector2i(12, 29)],
		[Vector2i(27, 8), Vector2i(21, 14)],
		[Vector2i(12, 29), Vector2i(5, 25)],
		[Vector2i(21, 14), Vector2i(29, 22)],
		[Vector2i(16, 16), Vector2i(4, 20)]
	]
	for stage in range(5):
		var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		image.fill(Color(0, 0, 0, 0))
		for line_index in range(stage + 2):
			draw_crack_line(image, lines[line_index][0], lines[line_index][1])
		var texture := ImageTexture.create_from_image(image)
		crack_textures.append(texture)
		var material := StandardMaterial3D.new()
		material.albedo_texture = texture
		material.albedo_color = Color(1, 1, 1, 0.88)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		crack_materials.append(material)


func draw_crack_line(image: Image, start: Vector2i, finish: Vector2i) -> void:
	var steps: int = maxi(abs(finish.x - start.x), abs(finish.y - start.y))
	for step in range(steps + 1):
		var amount := float(step) / float(maxi(steps, 1))
		var x := roundi(lerpf(float(start.x), float(finish.x), amount))
		var y := roundi(lerpf(float(start.y), float(finish.y), amount))
		for offset_x in range(-1, 2):
			for offset_y in range(-1, 2):
				var px := x + offset_x
				var py := y + offset_y
				if px >= 0 and px < 32 and py >= 0 and py < 32:
					image.set_pixel(px, py, Color(0.025, 0.03, 0.025, 0.9))


func set_mining_overlay(cell: Vector3i, stage: int) -> void:
	if stage < 0:
		if is_instance_valid(mining_overlay):
			mining_overlay.queue_free()
		mining_overlay = null
		return
	if not is_instance_valid(mining_overlay):
		mining_overlay = MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(1.012, 1.012, 1.012)
		mining_overlay.mesh = mesh
		mining_overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mining_overlay)
	mining_overlay_cell = cell
	mining_overlay.position = map_to_local(cell)
	mining_overlay.material_override = crack_materials[clampi(stage, 0, crack_materials.size() - 1)]


func height_at(x: int, z: int) -> int:
	var large := terrain_noise.get_noise_2d(float(x), float(z))
	var detail := detail_noise.get_noise_2d(float(x), float(z))
	var height := 1.0 + large * 5.0 + detail * 1.4

	# Keep the world origin safe and level enough for the first landing.
	if abs(x) <= 4 and abs(z) <= 4:
		var blend := clampf((6.0 - sqrt(float(x * x + z * z))) / 6.0, 0.0, 1.0)
		height = lerpf(height, 2.0, blend)
	return int(floor(clampf(height, -3.0, 7.0)))


func find_safe_spawn_position(desired_global_position: Vector3) -> Vector3:
	var desired_local := to_local(desired_global_position)
	if is_safe_standing_position(desired_local):
		return to_global(desired_local)

	var origin_x := roundi(desired_local.x)
	var origin_z := roundi(desired_local.z)
	for radius in range(9):
		for offset_x in range(-radius, radius + 1):
			for offset_z in range(-radius, radius + 1):
				if maxi(abs(offset_x), abs(offset_z)) != radius:
					continue
				var x := origin_x + offset_x
				var z := origin_z + offset_z
				var candidate := Vector3(float(x), float(height_at(x, z)) + 0.53, float(z))
				if is_safe_standing_position(candidate):
					return to_global(candidate)
				for y in range(height_at(x, z) + 8, -WORLD_DEPTH, -1):
					if not blocks.has(Vector3i(x, y, z)):
						continue
					candidate.y = float(y) + 0.53
					if is_safe_standing_position(candidate):
						return to_global(candidate)

	var fallback := Vector3(
		float(origin_x),
		maxf(desired_local.y, float(height_at(origin_x, origin_z)) + 12.0),
		float(origin_z)
	)
	return to_global(fallback)


func is_safe_standing_position(local_position: Vector3) -> bool:
	var support_y := floori(local_position.y - 0.5)
	var support_cell := Vector3i(roundi(local_position.x), support_y, roundi(local_position.z))
	if not blocks.has(support_cell):
		return false

	var min_x := floori(local_position.x - 0.32 + 0.5)
	var max_x := floori(local_position.x + 0.32 + 0.5)
	var min_z := floori(local_position.z - 0.32 + 0.5)
	var max_z := floori(local_position.z + 0.32 + 0.5)
	var min_y := floori(local_position.y + 0.5)
	var max_y := floori(local_position.y + 1.8 + 0.5)
	for x in range(min_x, max_x + 1):
		for z in range(min_z, max_z + 1):
			for y in range(min_y, max_y + 1):
				var cell := Vector3i(x, y, z)
				if blocks.has(cell) or torches.has(cell):
					return false
	return true


func surface_type_at(x: int, z: int) -> String:
	var top := height_at(x, z)
	if top <= 0:
		return "sand"
	var biome := biome_noise.get_noise_2d(float(x), float(z))
	if biome < -0.5:
		return "snow"
	if biome > 0.55:
		return "moss"
	return "grass"


func cave_layer_name(y: float) -> String:
	if y > UPPER_CAVE_FLOOR:
		return "Upper Caverns"
	if y > DEEP_CAVE_FLOOR:
		return "Echoing Depths"
	return "Crystal Abyss"


func configure_world_noise() -> void:
	var seed_offset := world_seed - DEFAULT_WORLD_SEED
	cave_room_cache.clear()
	entrance_cache.clear()
	entrance_height_cache.clear()
	terrain_noise.seed = 314159 + seed_offset
	terrain_noise.frequency = 0.025
	terrain_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	terrain_noise.fractal_octaves = 4
	detail_noise.seed = 271828 + seed_offset
	detail_noise.frequency = 0.09
	detail_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	detail_noise.fractal_octaves = 3
	biome_noise.seed = 161803 + seed_offset
	biome_noise.frequency = 0.018
	biome_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	biome_noise.fractal_octaves = 3
	cave_noise.seed = 19873 + seed_offset
	cave_noise.frequency = 0.075
	cave_noise.fractal_octaves = 2
	ore_noise.seed = 48291 + seed_offset
	ore_noise.frequency = 0.18
	ore_noise.fractal_octaves = 1
	iron_noise.seed = 73109 + seed_offset
	iron_noise.frequency = 0.22
	iron_noise.fractal_octaves = 1
	gold_noise.seed = 94117 + seed_offset
	gold_noise.frequency = 0.24
	gold_noise.fractal_octaves = 1
	silver_noise.seed = 28571 + seed_offset
	silver_noise.frequency = 0.21
	silver_noise.fractal_octaves = 2
	moonstone_noise.seed = 61979 + seed_offset
	moonstone_noise.frequency = 0.27
	moonstone_noise.fractal_octaves = 1


func generate_world() -> void:
	var center := chunk_from_position(
		current_player.global_position if is_instance_valid(current_player) else Vector3.ZERO
	)
	bulk_generation_active = true
	desired_chunks.clear()
	stream_queue.clear()
	unload_queue.clear()
	var chunks: Array[Vector2i] = []
	for chunk_x in range(center.x - STREAM_RADIUS, center.x + STREAM_RADIUS + 1):
		for chunk_z in range(center.y - STREAM_RADIUS, center.y + STREAM_RADIUS + 1):
			var chunk := Vector2i(chunk_x, chunk_z)
			desired_chunks[chunk] = true
			chunks.append(chunk)
	chunks.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a - center).length_squared() < (b - center).length_squared()
	)
	for chunk in chunks:
		await generate_chunk(chunk)
	last_stream_center = center
	stream_queue.clear()
	bulk_generation_active = false


func generate_chunk(chunk: Vector2i) -> void:
	if loaded_chunks.has(chunk) or generating_chunks.has(chunk):
		return
	generating_chunks[chunk] = true
	chunk_cells[chunk] = []
	var root := Node3D.new()
	root.name = "Chunk_%d_%d" % [chunk.x, chunk.y]
	add_child(root)
	chunk_roots[chunk] = root
	active_chunk_root = root
	var min_x := chunk.x * CHUNK_SIZE
	var min_z := chunk.y * CHUNK_SIZE
	var work_started_usec := Time.get_ticks_usec()
	var work_check_count := 0
	for x in range(min_x, min_x + CHUNK_SIZE):
		for z in range(min_z, min_z + CHUNK_SIZE):
			var top := height_at(x, z)
			for y in range(-WORLD_DEPTH, top + 1):
				work_check_count += 1
				if work_check_count >= CHUNK_WORK_CHECK_INTERVAL:
					work_check_count = 0
					if chunk_work_budget_exceeded(work_started_usec):
						await get_tree().process_frame
						work_started_usec = Time.get_ticks_usec()
				if is_cave_space(x, y, z, top):
					continue
				var type := "stone"
				if y == -WORLD_DEPTH:
					type = "bedrock"
				elif y == top:
					type = surface_type_at(x, z)
				elif y >= top - 2:
					type = "dirt"
				elif y <= -4:
					if y <= -60 and moonstone_noise.get_noise_3d(float(x), float(y), float(z)) > 0.62:
						type = "moonstone_ore"
					elif y <= -52 and gold_noise.get_noise_3d(float(x), float(y), float(z)) > 0.59:
						type = "gold_ore"
					elif y <= -40 and silver_noise.get_noise_3d(float(x), float(y), float(z)) > 0.55:
						type = "silver_ore"
					elif y <= -28 and iron_noise.get_noise_3d(float(x), float(y), float(z)) > 0.54:
						type = "iron_ore"
					elif y <= -12 and ore_noise.get_noise_3d(float(x), float(y), float(z)) > 0.54:
						type = "copper_ore"
				add_block(Vector3i(x, y, z), type)

	for x in range(min_x + 3, min_x + CHUNK_SIZE - 3, 5):
		for z in range(min_z + 3, min_z + CHUNK_SIZE - 3, 5):
			var tree_rng := RandomNumberGenerator.new()
			tree_rng.seed = world_seed + x * 73856093 + z * 19349663
			var tree_x := x + tree_rng.randi_range(-1, 1)
			var tree_z := z + tree_rng.randi_range(-1, 1)
			if (abs(tree_x) <= 4 and abs(tree_z) <= 4) or is_near_cave_entrance(tree_x, tree_z) or surface_type_at(tree_x, tree_z) != "grass":
				continue
			if tree_rng.randf() < 0.48:
				make_tree(tree_x, tree_z)

	var chunk_rng := RandomNumberGenerator.new()
	chunk_rng.seed = world_seed + chunk.x * 83492791 + chunk.y * 297121507
	generate_ruins(chunk, chunk_rng)
	generate_cave_entrances(chunk)
	await decorate_caves(chunk, chunk_rng)
	await apply_chunk_edits(chunk)
	loaded_chunks[chunk] = true
	generating_chunks.erase(chunk)
	if not desired_chunks.has(chunk) and not unload_queue.has(chunk):
		unload_queue.append(chunk)
	active_chunk_root = null


func generate_ruins(chunk: Vector2i, rng: RandomNumberGenerator) -> void:
	if rng.randf() > 0.16:
		return
	var min_x := chunk.x * CHUNK_SIZE
	var min_z := chunk.y * CHUNK_SIZE
	var x := rng.randi_range(min_x + 4, min_x + CHUNK_SIZE - 5)
	var z := rng.randi_range(min_z + 4, min_z + CHUNK_SIZE - 5)
	if (abs(x) < 9 and abs(z) < 9) or surface_type_at(x, z) == "snow":
		return
	var base := height_at(x, z) + 1
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var on_edge: bool = abs(dx) == 2 or abs(dz) == 2
			if not on_edge and (dx + dz) % 2 != 0:
				continue
			var height := 1
			if on_edge and (dx == -2 or dz == 2) and rng.randf() < 0.65:
				height = rng.randi_range(2, 4)
			for dy in range(height):
				var cell := Vector3i(x + dx, base + dy, z + dz)
				if not blocks.has(cell):
					add_block(cell, "mossy_stone")


func is_cave_space(x: int, y: int, z: int, surface_height: int) -> bool:
	if y <= -WORLD_DEPTH + 1:
		return false
	if is_cave_entrance_space(x, y, z):
		return true
	if y >= surface_height - 3:
		return false
	var warped_x := float(x) + cave_noise.get_noise_2d(float(z), float(y)) * 2.2
	var warped_z := float(z) + cave_noise.get_noise_2d(float(y), float(x)) * 2.2
	var winding_tunnel := absf(cave_noise.get_noise_3d(warped_x, float(y), warped_z)) < 0.105
	return winding_tunnel or is_cave_chamber(x, y, z)


func cave_entrance_at(grid_x: int, grid_z: int) -> Vector2i:
	var grid_cell := Vector2i(grid_x, grid_z)
	if entrance_cache.has(grid_cell):
		var cached_entrance: Vector2i = entrance_cache[grid_cell]
		return cached_entrance
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + grid_x * 73856093 + grid_z * 19349663
	var offset_x := rng.randi_range(0, 3) * CHUNK_SIZE + rng.randi_range(3, 12)
	var offset_z := rng.randi_range(0, 1) * CHUNK_SIZE + rng.randi_range(3, 12)
	if grid_x == 0 and grid_z == 0:
		offset_x = rng.randi_range(10, 12)
		offset_z = rng.randi_range(8, 12)
	var entrance := Vector2i(
		grid_x * ENTRANCE_GRID_SIZE + offset_x,
		grid_z * ENTRANCE_GRID_SIZE + offset_z
	)
	entrance_cache[grid_cell] = entrance
	return entrance


func is_cave_entrance_space(x: int, y: int, z: int) -> bool:
	if y < -ENTRANCE_TUNNEL_DEPTH - 8:
		return false
	var grid_x := floori(float(x) / float(ENTRANCE_GRID_SIZE))
	var grid_z := floori(float(z) / float(ENTRANCE_GRID_SIZE))
	var entrance := cave_entrance_at(grid_x, grid_z)
	var surface_y := cave_entrance_surface(grid_x, grid_z)
	var depth := surface_y - y
	if depth < 0 or depth > ENTRANCE_TUNNEL_DEPTH:
		return false
	var path_x := float(entrance.x) + sin(float(depth) * 0.17) * 1.1
	var path_z := float(entrance.y) + float(depth) * 0.55
	var dx := float(x) - path_x
	var dz := float(z) - path_z
	if dx * dx / 3.24 + dz * dz / 3.24 <= 1.0:
		return true
	var chamber_y := float(surface_y) - 32.0
	var chamber_x := float(entrance.x) + sin(32.0 * 0.17) * 1.1
	var chamber_z := float(entrance.y) + 32.0 * 0.55
	var chamber_dx := (float(x) - chamber_x) / 3.2
	var chamber_dy := (float(y) - chamber_y) / 2.3
	var chamber_dz := (float(z) - chamber_z) / 3.2
	return chamber_dx * chamber_dx + chamber_dy * chamber_dy + chamber_dz * chamber_dz <= 1.0


func cave_entrance_surface(grid_x: int, grid_z: int) -> int:
	var grid_cell := Vector2i(grid_x, grid_z)
	if not entrance_height_cache.has(grid_cell):
		var entrance := cave_entrance_at(grid_x, grid_z)
		entrance_height_cache[grid_cell] = height_at(entrance.x, entrance.y)
	var surface_y: int = entrance_height_cache[grid_cell]
	return surface_y


func is_near_cave_entrance(x: int, z: int) -> bool:
	var grid_x := floori(float(x) / float(ENTRANCE_GRID_SIZE))
	var grid_z := floori(float(z) / float(ENTRANCE_GRID_SIZE))
	var entrance := cave_entrance_at(grid_x, grid_z)
	return Vector2(float(x - entrance.x), float(z - entrance.y)).length_squared() < 25.0


func is_cave_chamber(x: int, y: int, z: int) -> bool:
	var layer := 0
	var layer_centers: Array[float] = [-18.0, -42.0, -62.0]
	if y <= DEEP_CAVE_FLOOR:
		layer = 2
	elif y <= UPPER_CAVE_FLOOR:
		layer = 1
	var outside_room_band := (
		(layer == 0 and (y < -25 or y > -11))
		or (layer == 1 and (y < -49 or y > -35))
		or (layer == 2 and (y < -69 or y > -55))
	)
	if outside_room_band:
		return false
	var grid_x := floori(float(x) / float(CAVE_ROOM_GRID_SIZE))
	var grid_z := floori(float(z) / float(CAVE_ROOM_GRID_SIZE))
	for room_x in range(grid_x - 1, grid_x + 2):
		for room_z in range(grid_z - 1, grid_z + 2):
			var room_key := Vector3i(room_x, layer, room_z)
			if not cave_room_cache.has(room_key):
				var rng := RandomNumberGenerator.new()
				rng.seed = world_seed + room_x * 83492791 + room_z * 297121507 + layer * 104729
				cave_room_cache[room_key] = [
					float(room_x * CAVE_ROOM_GRID_SIZE + rng.randi_range(8, CAVE_ROOM_GRID_SIZE - 8)),
					layer_centers[layer] + float(rng.randi_range(-4, 4)),
					float(room_z * CAVE_ROOM_GRID_SIZE + rng.randi_range(8, CAVE_ROOM_GRID_SIZE - 8)),
					rng.randf_range(4.0, 6.0),
					rng.randf_range(2.0, 3.0),
					rng.randf_range(4.0, 6.0)
				]
			var room: Array = cave_room_cache[room_key]
			var normalized_x := (float(x) - float(room[0])) / float(room[3])
			var normalized_y := (float(y) - float(room[1])) / float(room[4])
			var normalized_z := (float(z) - float(room[2])) / float(room[5])
			if normalized_x * normalized_x + normalized_y * normalized_y + normalized_z * normalized_z <= 1.0:
				return true
	return false


func generate_cave_entrances(chunk: Vector2i) -> void:
	var min_x := chunk.x * CHUNK_SIZE
	var min_z := chunk.y * CHUNK_SIZE
	var first_grid_x := floori(float(min_x) / float(ENTRANCE_GRID_SIZE))
	var first_grid_z := floori(float(min_z) / float(ENTRANCE_GRID_SIZE))
	var last_grid_x := floori(float(min_x + CHUNK_SIZE - 1) / float(ENTRANCE_GRID_SIZE))
	var last_grid_z := floori(float(min_z + CHUNK_SIZE - 1) / float(ENTRANCE_GRID_SIZE))
	for grid_x in range(first_grid_x, last_grid_x + 1):
		for grid_z in range(first_grid_z, last_grid_z + 1):
			var entrance := cave_entrance_at(grid_x, grid_z)
			if chunk_from_position(Vector3(entrance.x, 0, entrance.y)) != chunk:
				continue
			var ground_y := height_at(entrance.x, entrance.y)
			for side in [-1, 1]:
				for height in range(2):
					add_block(Vector3i(entrance.x + side * 2, ground_y + 1 + height, entrance.y), "mossy_stone")
			for offset_x in range(-1, 2):
				add_block(Vector3i(entrance.x + offset_x, ground_y + 2, entrance.y), "mossy_stone")
	if cave_room_cache.size() > 256:
		cave_room_cache.clear()
	if entrance_cache.size() > 128:
		entrance_cache.clear()
		entrance_height_cache.clear()


func decorate_caves(chunk: Vector2i, rng: RandomNumberGenerator) -> void:
	var min_x := chunk.x * CHUNK_SIZE
	var min_z := chunk.y * CHUNK_SIZE
	var work_started_usec := Time.get_ticks_usec()
	var work_check_count := 0
	for x in range(min_x, min_x + CHUNK_SIZE, 2):
		for z in range(min_z, min_z + CHUNK_SIZE, 2):
			for y in range(-WORLD_DEPTH + 2, -3):
				work_check_count += 1
				if work_check_count >= CHUNK_WORK_CHECK_INTERVAL:
					work_check_count = 0
					if chunk_work_budget_exceeded(work_started_usec):
						await get_tree().process_frame
						work_started_usec = Time.get_ticks_usec()
				var cell := Vector3i(x, y, z)
				if is_cave_entrance_space(x, y, z) or blocks.has(cell) or not blocks.has(cell + Vector3i.DOWN):
					continue
				var has_headroom := not blocks.has(cell + Vector3i.UP) and not blocks.has(cell + Vector3i.UP * 2)
				if has_headroom and rng.randf() < 0.009:
					add_cave_crystals(cell, rng)
				elif blocks.has(cell + Vector3i.UP) and rng.randf() < 0.012:
					add_cave_stalactite(cell, rng)
				elif has_headroom and rng.randf() < 0.005:
					add_glow_mushroom(cell)


func add_cave_crystals(cell: Vector3i, rng: RandomNumberGenerator) -> void:
	var cluster := Node3D.new()
	cluster.name = "CaveCrystalCluster"
	cluster.position = map_to_local(cell)
	active_chunk_root.add_child(cluster)
	for index in range(3):
		var height := rng.randf_range(0.34, 0.72)
		var crystal_mesh := CylinderMesh.new()
		crystal_mesh.top_radius = 0.015
		crystal_mesh.bottom_radius = rng.randf_range(0.08, 0.14)
		crystal_mesh.height = height
		crystal_mesh.radial_segments = 5
		var crystal := MeshInstance3D.new()
		crystal.mesh = crystal_mesh
		crystal.material_override = cave_crystal_materials[rng.randi_range(0, cave_crystal_materials.size() - 1)]
		crystal.position = Vector3(rng.randf_range(-0.2, 0.2), -0.5 + height * 0.5, rng.randf_range(-0.2, 0.2))
		crystal.rotation.z = rng.randf_range(-0.18, 0.18)
		cluster.add_child(crystal)


func add_cave_stalactite(cell: Vector3i, rng: RandomNumberGenerator) -> void:
	var height := rng.randf_range(0.32, 0.58)
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = rng.randf_range(0.11, 0.18)
	mesh.height = height
	mesh.radial_segments = 6
	var stalactite := MeshInstance3D.new()
	stalactite.name = "CaveStalactite"
	stalactite.mesh = mesh
	stalactite.material_override = cave_crystal_materials[1]
	stalactite.position = map_to_local(cell) + Vector3(0, 0.5 - height * 0.5, 0)
	stalactite.rotation.z = PI
	active_chunk_root.add_child(stalactite)


func add_glow_mushroom(cell: Vector3i) -> void:
	var mushroom := Node3D.new()
	mushroom.name = "GlowMushroom"
	mushroom.position = map_to_local(cell)
	active_chunk_root.add_child(mushroom)
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.045
	stem_mesh.bottom_radius = 0.065
	stem_mesh.height = 0.28
	var stem := MeshInstance3D.new()
	stem.mesh = stem_mesh
	stem.material_override = mushroom_stem_material
	stem.position.y = -0.36
	mushroom.add_child(stem)
	var cap_mesh := SphereMesh.new()
	cap_mesh.radius = 0.16
	cap_mesh.height = 0.13
	var cap := MeshInstance3D.new()
	cap.mesh = cap_mesh
	cap.material_override = mushroom_cap_material
	cap.position.y = -0.19
	mushroom.add_child(cap)


func make_tree(x: int, z: int) -> void:
	var base := height_at(x, z) + 1
	for y_offset in range(3):
		add_block(Vector3i(x, base + y_offset, z), "wood")
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			for dy in range(1, 4):
				if abs(dx) + abs(dz) + maxi(0, dy - 2) > 3:
					continue
				var cell := Vector3i(x + dx, base + dy, z + dz)
				if not blocks.has(cell):
					add_block(cell, "leaves")


func add_block(cell: Vector3i, type: String) -> void:
	if blocks.has(cell) or not item_ids.has(type):
		return
	set_cell_item(cell, item_ids[type])
	blocks[cell] = type
	var owner_chunk := chunk_from_position(Vector3(cell.x, 0, cell.z))
	if not chunk_cells.has(owner_chunk):
		chunk_cells[owner_chunk] = []
	chunk_cells[owner_chunk].append(cell)


func add_torch(cell: Vector3i) -> bool:
	if blocks.has(cell) or torches.has(cell):
		return false
	var torch := StaticBody3D.new()
	torch.name = "PlacedTorch"
	torch.position = map_to_local(cell)
	torch.collision_layer = 1
	torch.collision_mask = 0
	torch.add_to_group("placed_torches")
	torch.set_meta("grid_position", cell)

	var wood_material := StandardMaterial3D.new()
	wood_material.albedo_color = Color(0.32, 0.18, 0.09)
	var shaft := MeshInstance3D.new()
	var shaft_mesh := BoxMesh.new()
	shaft_mesh.size = Vector3(0.1, 0.48, 0.1)
	shaft.mesh = shaft_mesh
	shaft.material_override = wood_material
	shaft.position.y = -0.22
	torch.add_child(shaft)

	var flame_material := StandardMaterial3D.new()
	flame_material.albedo_color = Color(1.0, 0.38, 0.08)
	flame_material.emission_enabled = true
	flame_material.emission = Color(1.0, 0.28, 0.04)
	flame_material.emission_energy_multiplier = 2.2
	var flame := MeshInstance3D.new()
	var flame_mesh := SphereMesh.new()
	flame_mesh.radius = 0.11
	flame_mesh.height = 0.25
	flame.mesh = flame_mesh
	flame.material_override = flame_material
	flame.position.y = 0.08
	torch.add_child(flame)

	var light := OmniLight3D.new()
	light.position.y = 0.12
	light.light_color = Color(1.0, 0.58, 0.27)
	light.light_energy = 1.6
	light.omni_range = 9.0
	torch.add_child(light)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.2, 0.7, 0.2)
	collision.shape = shape
	collision.position.y = -0.08
	torch.add_child(collision)
	add_child(torch)
	torches[cell] = torch
	var owner_chunk := chunk_from_position(Vector3(cell.x, 0, cell.z))
	if not chunk_cells.has(owner_chunk):
		chunk_cells[owner_chunk] = []
	chunk_cells[owner_chunk].append(cell)
	return true


func remove_block(cell: Vector3i) -> void:
	if torches.has(cell):
		var torch: StaticBody3D = torches[cell]
		torch.queue_free()
		torches.erase(cell)
	if not blocks.has(cell):
		return
	blocks.erase(cell)
	set_cell_item(cell, GridMap.INVALID_CELL_ITEM)


func get_block_type(cell: Vector3i) -> String:
	if torches.has(cell):
		return "torch"
	return str(blocks.get(cell, ""))


func break_block(cell: Vector3i) -> String:
	var type := get_block_type(cell)
	if type.is_empty():
		return ""
	spawn_block_break_effect(cell, type)
	remove_block(cell)
	store_world_edit(cell, null)
	schedule_save()
	return type


func spawn_block_break_effect(cell: Vector3i, type: String) -> void:
	var color := get_block_break_color(type)
	var particle_material := StandardMaterial3D.new()
	particle_material.albedo_color = color
	particle_material.roughness = 1.0
	var particle_mesh := BoxMesh.new()
	particle_mesh.size = Vector3(0.16, 0.16, 0.16)
	particle_mesh.material = particle_material
	var particles := CPUParticles3D.new()
	particles.name = "BlockBreakParticles"
	particles.amount = 12
	particles.lifetime = 0.45
	particles.explosiveness = 1.0
	particles.one_shot = true
	particles.direction = Vector3.UP
	particles.spread = 180.0
	particles.initial_velocity_min = 1.5
	particles.initial_velocity_max = 3.2
	particles.gravity = Vector3(0, -8.0, 0)
	particles.scale_amount_min = 0.65
	particles.scale_amount_max = 1.2
	particles.angular_velocity_min = -8.0
	particles.angular_velocity_max = 8.0
	particles.mesh = particle_mesh
	particles.position = map_to_local(cell)
	particles.finished.connect(particles.queue_free)
	particles.emitting = false
	add_child(particles)
	particles.emitting = true


func get_block_break_color(type: String) -> Color:
	match type:
		"grass", "moss":
			return Color(0.38, 0.62, 0.28)
		"dirt":
			return Color(0.48, 0.32, 0.22)
		"stone", "mossy_stone":
			return Color(0.5, 0.54, 0.56)
		"sand":
			return Color(0.79, 0.69, 0.46)
		"wood":
			return Color(0.47, 0.3, 0.17)
		"leaves":
			return Color(0.27, 0.48, 0.26)
		"snow":
			return Color(0.86, 0.92, 0.97)
		"copper_ore":
			return Color(0.8, 0.48, 0.22)
		"iron_ore":
			return Color(0.63, 0.68, 0.73)
		"silver_ore":
			return Color(0.82, 0.87, 0.92)
		"gold_ore":
			return Color(0.95, 0.72, 0.2)
		"moonstone_ore":
			return Color(0.42, 0.75, 0.98)
		_:
			return Color(0.5, 0.54, 0.56)


func place_block(cell: Vector3i, type: String) -> bool:
	if blocks.has(cell) or torches.has(cell):
		return false
	if type == "torch":
		if not add_torch(cell):
			return false
	elif BLOCK_TYPES.has(type):
		add_block(cell, type)
	else:
		return false
	store_world_edit(cell, type)
	schedule_save()
	return true


func edit_key(cell: Vector3i) -> String:
	return "%d,%d,%d" % [cell.x, cell.y, cell.z]


func store_world_edit(cell: Vector3i, type: Variant) -> void:
	var key := edit_key(cell)
	var chunk := chunk_from_position(Vector3(cell.x, 0, cell.z))
	world_edits[key] = type
	if not chunk_edits.has(chunk):
		chunk_edits[chunk] = {}
	var edits: Dictionary = chunk_edits[chunk]
	edits[key] = type


func schedule_save() -> void:
	if is_instance_valid(save_timer):
		save_timer.start()
	else:
		save_world()


func spawn_enemies(player: CharacterBody3D) -> void:
	current_player = player
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 104729
	var origin_x := roundi(player.global_position.x)
	var origin_z := roundi(player.global_position.z)

	for index in range(6):
		var x := origin_x + rng.randi_range(-SPAWN_RADIUS, SPAWN_RADIUS)
		var z := origin_z + rng.randi_range(-SPAWN_RADIUS, SPAWN_RADIUS)
		if abs(x - origin_x) <= 6 and abs(z - origin_z) <= 6:
			x = origin_x + (12 if x >= origin_x else -12)
		var surface_position := Vector3(
			float(x),
			float(height_at(x, z)) + 0.53,
			float(z)
		)
		var kind := "forest_boar" if index == 0 else "slime"
		if surface_type_at(x, z) == "snow" and index == 1:
			kind = "frost_wisp"
		add_enemy(kind, surface_position, player)

	var cave_spawns: Array[Dictionary] = [
		{"type": "cave_slime", "top": -3, "bottom": UPPER_CAVE_FLOOR + 1, "height": 0.0},
		{"type": "cave_spider", "top": UPPER_CAVE_FLOOR, "bottom": DEEP_CAVE_FLOOR + 1, "height": 0.0},
		{"type": "cave_bat", "top": UPPER_CAVE_FLOOR, "bottom": DEEP_CAVE_FLOOR + 1, "height": 1.6},
		{"type": "deep_guardian", "top": DEEP_CAVE_FLOOR, "bottom": -WORLD_DEPTH + 1, "height": 0.0},
		{"type": "frost_wisp", "top": DEEP_CAVE_FLOOR, "bottom": -WORLD_DEPTH + 1, "height": 1.2}
	]
	for spawn in cave_spawns:
		var found_floor := Vector3(0, 1000.0, 0)
		for attempt in range(60):
			var x := origin_x + rng.randi_range(-SPAWN_RADIUS, SPAWN_RADIUS)
			var z := origin_z + rng.randi_range(-SPAWN_RADIUS, SPAWN_RADIUS)
			found_floor = find_cave_floor(
				x,
				z,
				int(spawn["top"]),
				int(spawn["bottom"])
			)
			if found_floor.y < 0.0:
				break
		if found_floor.y >= 0.0:
			continue
		found_floor.y += float(spawn["height"])
		add_enemy(str(spawn["type"]), found_floor, player)


func find_cave_floor(x: int, z: int, top_y: int = -2, bottom_y: int = -WORLD_DEPTH + 1) -> Vector3:
	for y in range(top_y, bottom_y - 1, -1):
		var cell := Vector3i(x, y, z)
		if blocks.has(cell) or not blocks.has(cell + Vector3i.DOWN):
			continue
		if blocks.has(cell + Vector3i.UP) or blocks.has(cell + Vector3i.UP * 2):
			continue
		return Vector3(float(x), float(y) - 0.47, float(z))
	return Vector3(float(x), 1000.0, float(z))


func add_enemy(kind: String, spawn_position: Vector3, player: CharacterBody3D) -> void:
	var enemy: CharacterBody3D = CharacterBody3D.new()
	enemy.set_script(ENEMY_SCRIPT)
	enemy.call("setup", kind, player)
	enemy.position = spawn_position
	add_child(enemy)


func load_saved_world() -> void:
	if FileAccess.file_exists(world_save_path):
		await load_world_edits()
		return
	if active_slot_id == "world_1" and FileAccess.file_exists(SAVE_PATH):
		await load_world_edits_from(SAVE_PATH)
		save_world()
		return
	if active_slot_id != "world_1":
		return
	if not FileAccess.file_exists(LEGACY_SAVE_PATH):
		return
	var legacy_file := FileAccess.open(LEGACY_SAVE_PATH, FileAccess.READ)
	if legacy_file == null:
		push_warning("Couldn't open the legacy world save.")
		return
	var data = JSON.parse_string(legacy_file.get_as_text())
	if not data is Array:
		push_warning("The legacy world save is invalid; using a fresh world.")
		return

	var baseline: Dictionary = blocks.duplicate()
	var saved_extent := 0
	var saved_min_y := 2147483647
	for entry in data:
		if entry is Dictionary:
			saved_extent = maxi(saved_extent, maxi(
				abs(int(entry.get("x", 0))),
				abs(int(entry.get("z", 0)))
			))
			saved_min_y = mini(saved_min_y, int(entry.get("y", 0)))
	var is_legacy_save := saved_extent <= LEGACY_SAVE_LIMIT
	var is_shallow_save := not is_legacy_save and saved_min_y >= -2
	if is_legacy_save:
		for cell in get_used_cells():
			if abs(cell.x) <= LEGACY_WORLD_RADIUS and abs(cell.z) <= LEGACY_WORLD_RADIUS:
				remove_block(cell)
	elif is_shallow_save:
		for cell in get_used_cells():
			if cell.y >= -2:
				remove_block(cell)
	else:
		for torch in torches.values():
			(torch as StaticBody3D).queue_free()
		torches.clear()
		clear()
		blocks.clear()

	for entry in data:
		if not entry is Dictionary:
			push_warning("Skipped invalid saved block data.")
			continue
		var type: String = str(entry.get("type", ""))
		if not BLOCK_TYPES.has(type) and type != "torch":
			continue
		var cell := Vector3i(int(entry.get("x", 0)), int(entry.get("y", 0)), int(entry.get("z", 0)))
		if (is_legacy_save or is_shallow_save) and (blocks.has(cell) or torches.has(cell)):
			remove_block(cell)
		if type == "torch":
			add_torch(cell)
		else:
			add_block(cell, type)
	calculate_world_edits(baseline)
	save_world()


func load_world_edits() -> void:
	await load_world_edits_from(world_save_path)


func load_world_edits_from(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("Couldn't open the world edit save.")
		return
	var data = JSON.parse_string(file.get_as_text())
	if not data is Dictionary:
		push_warning("The world edit save is invalid; using a fresh world.")
		return
	world_edits.clear()
	chunk_edits.clear()
	var work_started_usec := Time.get_ticks_usec()
	var work_check_count := 0
	for saved_key in data:
		work_check_count += 1
		if work_check_count >= CHUNK_WORK_CHECK_INTERVAL:
			work_check_count = 0
			if chunk_work_budget_exceeded(work_started_usec):
				await get_tree().process_frame
				work_started_usec = Time.get_ticks_usec()
		var coordinates: PackedStringArray = str(saved_key).split(",")
		if coordinates.size() != 3 or not coordinates[0].is_valid_int() or not coordinates[1].is_valid_int() or not coordinates[2].is_valid_int():
			push_warning("Skipped invalid saved world coordinate.")
			continue
		var saved_type = data[saved_key]
		if saved_type == null or str(saved_type) == "torch" or BLOCK_TYPES.has(str(saved_type)):
			store_world_edit(
				Vector3i(coordinates[0].to_int(), coordinates[1].to_int(), coordinates[2].to_int()),
				saved_type
			)
	for chunk in loaded_chunks:
		await apply_chunk_edits(chunk)


func calculate_world_edits(baseline: Dictionary) -> void:
	world_edits.clear()
	chunk_edits.clear()
	for cell in baseline:
		if not blocks.has(cell):
			store_world_edit(cell, null)
		elif blocks[cell] != baseline[cell]:
			store_world_edit(cell, blocks[cell])
	for cell in blocks:
		if not baseline.has(cell):
			store_world_edit(cell, blocks[cell])
	for cell in torches:
		store_world_edit(cell, "torch")


func save_world() -> void:
	var file := FileAccess.open(world_save_path, FileAccess.WRITE)
	if file == null:
		push_warning("Couldn't save the world.")
		return
	file.store_string(JSON.stringify(world_edits))


func save_now() -> bool:
	if is_instance_valid(save_timer):
		save_timer.stop()
	var file := FileAccess.open(world_save_path, FileAccess.WRITE)
	if file == null:
		push_warning("Couldn't save the world.")
		return false
	file.store_string(JSON.stringify(world_edits))
	file.flush()
	return true


func start_new_slot(slot_id: String, seed_value: int) -> void:
	bulk_generation_active = true
	while stream_operation_active:
		await get_tree().process_frame
	reset_for_slot(slot_id, seed_value)
	await generate_world()
	save_now()


func load_slot(slot_id: String, seed_value: int) -> void:
	bulk_generation_active = true
	while stream_operation_active:
		await get_tree().process_frame
	reset_for_slot(slot_id, seed_value)
	await generate_world()
	if FileAccess.file_exists(world_save_path):
		bulk_generation_active = true
		await load_world_edits()
		bulk_generation_active = false


func reset_for_slot(slot_id: String, seed_value: int) -> void:
	if is_instance_valid(save_timer):
		save_timer.stop()
	for child in get_children():
		if child == save_timer or child.name == "FallSafetyFloor":
			continue
		remove_child(child)
		child.queue_free()
	clear()
	blocks.clear()
	torches.clear()
	world_edits.clear()
	chunk_edits.clear()
	loaded_chunks.clear()
	generating_chunks.clear()
	desired_chunks.clear()
	chunk_cells.clear()
	chunk_roots.clear()
	stream_queue.clear()
	unload_queue.clear()
	unload_next = false
	stream_operation_active = false
	last_stream_center = Vector2i(2147483647, 2147483647)
	active_chunk_root = null
	mining_overlay = null
	active_slot_id = slot_id
	world_seed = seed_value
	world_save_path = "user://little_worlds_%s_world.json" % active_slot_id
	configure_world_noise()
