extends GridMap

const LEGACY_SAVE_PATH = "user://little_worlds_save.json"
const SAVE_PATH = "user://little_worlds_edits.json"
const DEFAULT_WORLD_SEED = 734251
const WORLD_RADIUS = 32
const WORLD_DEPTH = 18
const LEGACY_WORLD_RADIUS = 10
const LEGACY_SAVE_LIMIT = 12
const BLOCK_TYPES = [
	"grass", "dirt", "stone", "sand", "wood", "leaves",
	"copper_ore", "iron_ore", "gold_ore"
]
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")

var blocks: Dictionary = {}
var item_ids: Dictionary = {}
var torches: Dictionary = {}
var world_edits: Dictionary = {}
var active_slot_id := "world_1"
var world_seed := DEFAULT_WORLD_SEED
var world_save_path := "user://little_worlds_world_1.json"
var terrain_noise := FastNoiseLite.new()
var detail_noise := FastNoiseLite.new()
var biome_noise := FastNoiseLite.new()
var cave_noise := FastNoiseLite.new()
var ore_noise := FastNoiseLite.new()
var iron_noise := FastNoiseLite.new()
var gold_noise := FastNoiseLite.new()
var entrance_x := 5.0
var entrance_z := 0.0
var cave_crystal_materials: Array[StandardMaterial3D] = []
var mushroom_stem_material: StandardMaterial3D
var mushroom_cap_material: StandardMaterial3D
var crack_textures: Array[ImageTexture] = []
var crack_materials: Array[StandardMaterial3D] = []
var mining_overlay: MeshInstance3D
var mining_overlay_cell := Vector3i.ZERO
var save_timer: Timer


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
	generate_world()
	load_saved_world()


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
		Color(0.76, 0.61, 0.2)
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
			image.set_pixel(x, y, pixel_color)
	return ImageTexture.create_from_image(image)


func make_safety_floor() -> void:
	var floor_body := StaticBody3D.new()
	floor_body.name = "FallSafetyFloor"
	floor_body.position.y = -20.5
	floor_body.collision_layer = 2
	floor_body.collision_mask = 0
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(512, 1, 512)
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)
	add_child(floor_body)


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


func surface_type_at(x: int, z: int) -> String:
	var top := height_at(x, z)
	if top <= 0:
		return "sand"
	var biome := biome_noise.get_noise_2d(float(x), float(z))
	if biome > 0.48:
		return "dirt"
	return "grass"


func configure_world_noise() -> void:
	var seed_offset := world_seed - DEFAULT_WORLD_SEED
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
	cave_noise.frequency = 0.09
	cave_noise.fractal_octaves = 3
	ore_noise.seed = 48291 + seed_offset
	ore_noise.frequency = 0.18
	ore_noise.fractal_octaves = 1
	iron_noise.seed = 73109 + seed_offset
	iron_noise.frequency = 0.22
	iron_noise.fractal_octaves = 1
	gold_noise.seed = 94117 + seed_offset
	gold_noise.frequency = 0.24
	gold_noise.fractal_octaves = 1
	var entrance_rng := RandomNumberGenerator.new()
	entrance_rng.seed = world_seed
	entrance_x = float(entrance_rng.randi_range(-20, 20))
	entrance_z = float(entrance_rng.randi_range(-20, 20))


func generate_world() -> void:
	for x in range(-WORLD_RADIUS, WORLD_RADIUS + 1):
		for z in range(-WORLD_RADIUS, WORLD_RADIUS + 1):
			var top := height_at(x, z)
			for y in range(-WORLD_DEPTH, top + 1):
				if is_cave_space(x, y, z, top):
					continue
				var type := "stone"
				if y == top:
					type = surface_type_at(x, z)
				elif y >= top - 2:
					type = "dirt"
				elif y <= -4:
					if y <= -11 and gold_noise.get_noise_3d(float(x), float(y), float(z)) > 0.61:
						type = "gold_ore"
					elif y <= -6 and iron_noise.get_noise_3d(float(x), float(y), float(z)) > 0.57:
						type = "iron_ore"
					elif ore_noise.get_noise_3d(float(x), float(y), float(z)) > 0.62:
						type = "copper_ore"
				add_block(Vector3i(x, y, z), type)

	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed
	for x in range(-WORLD_RADIUS + 3, WORLD_RADIUS - 2, 5):
		for z in range(-WORLD_RADIUS + 3, WORLD_RADIUS - 2, 5):
			if abs(x) <= 4 and abs(z) <= 4:
				continue
			var tree_x := x + rng.randi_range(-1, 1)
			var tree_z := z + rng.randi_range(-1, 1)
			if surface_type_at(tree_x, tree_z) != "grass":
				continue
			if rng.randf() < 0.48:
				make_tree(tree_x, tree_z)
	decorate_caves()


func is_cave_space(x: int, y: int, z: int, surface_height: int) -> bool:
	var entrance_dx := float(x) - entrance_x
	var entrance_dz := float(z) - entrance_z
	var entrance_distance := entrance_dx * entrance_dx + entrance_dz * entrance_dz
	if entrance_distance < 4.0 and y >= -7:
		return true
	if y >= surface_height - 3 or y <= -WORLD_DEPTH + 1:
		return false
	var warped_x := float(x) + cave_noise.get_noise_2d(float(z), float(y)) * 3.0
	var warped_z := float(z) + cave_noise.get_noise_2d(float(y), float(x)) * 3.0
	var noise_cave := absf(cave_noise.get_noise_3d(warped_x, float(y), warped_z)) < 0.13
	var large_room := absf(cave_noise.get_noise_3d(warped_x * 0.55, float(y) * 0.8, warped_z * 0.55)) < 0.07
	return noise_cave or large_room


func decorate_caves() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 613807
	for x in range(-WORLD_RADIUS + 2, WORLD_RADIUS - 1, 2):
		for z in range(-WORLD_RADIUS + 2, WORLD_RADIUS - 1, 2):
			for y in range(-WORLD_DEPTH + 2, -3):
				var cell := Vector3i(x, y, z)
				if blocks.has(cell) or not blocks.has(cell + Vector3i.DOWN):
					continue
				var has_headroom := not blocks.has(cell + Vector3i.UP) and not blocks.has(cell + Vector3i.UP * 2)
				if has_headroom and rng.randf() < 0.035:
					add_cave_crystals(cell, rng)
				elif blocks.has(cell + Vector3i.UP) and rng.randf() < 0.045:
					add_cave_stalactite(cell, rng)
				elif has_headroom and rng.randf() < 0.018:
					add_glow_mushroom(cell)


func add_cave_crystals(cell: Vector3i, rng: RandomNumberGenerator) -> void:
	var cluster := Node3D.new()
	cluster.name = "CaveCrystalCluster"
	cluster.position = map_to_local(cell)
	add_child(cluster)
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
	add_child(stalactite)


func add_glow_mushroom(cell: Vector3i) -> void:
	var mushroom := Node3D.new()
	mushroom.name = "GlowMushroom"
	mushroom.position = map_to_local(cell)
	add_child(mushroom)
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
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.28, 0.9, 0.68)
	glow.light_energy = 0.45
	glow.omni_range = 3.5
	glow.position.y = -0.12
	mushroom.add_child(glow)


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
	remove_block(cell)
	world_edits[edit_key(cell)] = null
	schedule_save()
	return type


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
	world_edits[edit_key(cell)] = type
	schedule_save()
	return true


func edit_key(cell: Vector3i) -> String:
	return "%d,%d,%d" % [cell.x, cell.y, cell.z]


func schedule_save() -> void:
	if is_instance_valid(save_timer):
		save_timer.start()
	else:
		save_world()


func spawn_enemies(player: CharacterBody3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 104729

	for index in range(5):
		var x := rng.randi_range(-WORLD_RADIUS + 8, WORLD_RADIUS - 8)
		var z := rng.randi_range(-WORLD_RADIUS + 8, WORLD_RADIUS - 8)
		if abs(x) <= 6 and abs(z) <= 6:
			x += 12
		var surface_position := Vector3(
			float(x),
			float(height_at(x, z)) + 0.53,
			float(z)
		)
		add_enemy("slime", surface_position, player)

	var cave_types := ["cave_slime", "cave_slime", "cave_bat", "cave_spider"]
	for index in range(cave_types.size()):
		var found_floor := Vector3(0, 1000.0, 0)
		for attempt in range(60):
			var x := rng.randi_range(-WORLD_RADIUS + 4, WORLD_RADIUS - 4)
			var z := rng.randi_range(-WORLD_RADIUS + 4, WORLD_RADIUS - 4)
			found_floor = find_cave_floor(x, z)
			if found_floor.y < 0.0:
				break
		if found_floor.y >= 0.0:
			continue
		if cave_types[index] == "cave_bat":
			found_floor.y += 1.6
		add_enemy(cave_types[index], found_floor, player)


func find_cave_floor(x: int, z: int) -> Vector3:
	for y in range(-2, -WORLD_DEPTH + 1, -1):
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
		load_world_edits()
		return
	if active_slot_id == "world_1" and FileAccess.file_exists(SAVE_PATH):
		load_world_edits_from(SAVE_PATH)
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
	load_world_edits_from(world_save_path)


func load_world_edits_from(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("Couldn't open the world edit save.")
		return
	var data = JSON.parse_string(file.get_as_text())
	if not data is Dictionary:
		push_warning("The world edit save is invalid; using a fresh world.")
		return
	for saved_key in data:
		var coordinates: PackedStringArray = str(saved_key).split(",")
		if coordinates.size() != 3 or not coordinates[0].is_valid_int() or not coordinates[1].is_valid_int() or not coordinates[2].is_valid_int():
			push_warning("Skipped invalid saved world coordinate.")
			continue
		var cell := Vector3i(coordinates[0].to_int(), coordinates[1].to_int(), coordinates[2].to_int())
		var saved_type = data[saved_key]
		if saved_type == null:
			remove_block(cell)
			world_edits[str(saved_key)] = null
		elif str(saved_type) == "torch":
			remove_block(cell)
			add_torch(cell)
			world_edits[str(saved_key)] = "torch"
		elif BLOCK_TYPES.has(str(saved_type)):
			if blocks.has(cell):
				remove_block(cell)
			add_block(cell, str(saved_type))
			world_edits[str(saved_key)] = str(saved_type)


func calculate_world_edits(baseline: Dictionary) -> void:
	world_edits.clear()
	for cell in baseline:
		if not blocks.has(cell):
			world_edits[edit_key(cell)] = null
		elif blocks[cell] != baseline[cell]:
			world_edits[edit_key(cell)] = blocks[cell]
	for cell in blocks:
		if not baseline.has(cell):
			world_edits[edit_key(cell)] = blocks[cell]
	for cell in torches:
		world_edits[edit_key(cell)] = "torch"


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
	reset_for_slot(slot_id, seed_value)
	generate_world()
	save_now()


func load_slot(slot_id: String, seed_value: int) -> void:
	reset_for_slot(slot_id, seed_value)
	generate_world()
	if FileAccess.file_exists(world_save_path):
		load_world_edits()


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
	mining_overlay = null
	active_slot_id = slot_id
	world_seed = seed_value
	world_save_path = "user://little_worlds_%s_world.json" % active_slot_id
	configure_world_noise()
