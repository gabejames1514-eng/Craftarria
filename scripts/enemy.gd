extends CharacterBody3D

var enemy_type := "slime"
var target: CharacterBody3D
var health := 35
var move_speed := 2.2
var attack_damage := 8
var attack_range := 1.4
var attack_delay := 0.0
var jump_delay := 0.0
var is_flying := false
var animation_clock := 0.0
var attack_animation := 0.0
var hit_flash := 0.0
var knockback_velocity := Vector3.ZERO
var dying := false
var body_visual: MeshInstance3D
var body_material: StandardMaterial3D
var body_color := Color.WHITE
var base_visual_y := 0.0
var wings: Array[Node3D] = []
var wing_sides: Array[int] = []
var legs: Array[MeshInstance3D] = []
var arms: Array[MeshInstance3D] = []
var wisp_tails: Array[MeshInstance3D] = []
var wisp_halo: MeshInstance3D


func setup(kind: String, player: CharacterBody3D) -> void:
	enemy_type = kind
	target = player
	collision_layer = 4
	collision_mask = 3
	add_to_group("enemies")

	var body_mesh: Mesh
	var body_height := 0.9
	var body_radius := 0.42
	match enemy_type:
		"slime":
			health = 45
			move_speed = 2.1
			attack_damage = 9
			body_color = Color(0.38, 0.77, 0.31)
			body_mesh = SphereMesh.new()
			(body_mesh as SphereMesh).radius = 0.52
			(body_mesh as SphereMesh).height = 0.82
			body_height = 0.82
			body_radius = 0.44
		"cave_slime":
			health = 62
			move_speed = 1.8
			attack_damage = 13
			body_color = Color(0.12, 0.52, 0.49)
			body_mesh = SphereMesh.new()
			(body_mesh as SphereMesh).radius = 0.6
			(body_mesh as SphereMesh).height = 1.02
			body_height = 1.02
			body_radius = 0.52
		"cave_bat":
			health = 24
			move_speed = 3.8
			attack_damage = 6
			attack_range = 1.5
			is_flying = true
			body_color = Color(0.47, 0.37, 0.68)
			body_mesh = SphereMesh.new()
			(body_mesh as SphereMesh).radius = 0.32
			(body_mesh as SphereMesh).height = 0.58
			body_height = 0.5
			body_radius = 0.3
		"cave_spider":
			health = 32
			move_speed = 2.8
			attack_damage = 12
			body_color = Color(0.22, 0.19, 0.24)
			body_mesh = SphereMesh.new()
			(body_mesh as SphereMesh).radius = 0.43
			(body_mesh as SphereMesh).height = 0.58
			body_height = 0.58
			body_radius = 0.4
		"forest_boar":
			health = 68
			move_speed = 3.0
			attack_damage = 14
			attack_range = 1.55
			body_color = Color(0.52, 0.29, 0.18)
			body_mesh = SphereMesh.new()
			(body_mesh as SphereMesh).radius = 0.5
			(body_mesh as SphereMesh).height = 0.8
			body_height = 0.76
			body_radius = 0.46
		"frost_wisp":
			health = 38
			move_speed = 3.2
			attack_damage = 10
			attack_range = 1.5
			is_flying = true
			body_color = Color(0.35, 0.78, 0.98)
			body_mesh = SphereMesh.new()
			(body_mesh as SphereMesh).radius = 0.38
			(body_mesh as SphereMesh).height = 0.76
			body_height = 0.76
			body_radius = 0.34
		"deep_guardian":
			health = 180
			move_speed = 1.65
			attack_damage = 23
			attack_range = 1.8
			body_color = Color(0.31, 0.34, 0.38)
			body_mesh = BoxMesh.new()
			(body_mesh as BoxMesh).size = Vector3(1.15, 1.4, 1.05)
			body_height = 1.4
			body_radius = 0.65

	body_material = StandardMaterial3D.new()
	body_material.albedo_color = body_color
	body_material.roughness = 0.9
	if enemy_type == "frost_wisp":
		body_material.emission_enabled = true
		body_material.emission = Color(0.08, 0.42, 0.72)
		body_material.emission_energy_multiplier = 1.1
	body_visual = $BodyVisual
	body_visual.mesh = body_mesh
	body_visual.material_override = body_material
	body_visual.position.y = body_height * 0.5
	base_visual_y = body_visual.position.y
	if enemy_type == "slime" or enemy_type == "cave_slime":
		add_slime_face(enemy_type == "cave_slime")
	add_enemy_model_details()

	var collision: CollisionShape3D = $CollisionShape3D
	var capsule := CapsuleShape3D.new()
	capsule.radius = body_radius
	capsule.height = maxf(body_height, body_radius * 2.0)
	collision.shape = capsule
	collision.position.y = body_height * 0.5


func add_enemy_model_details() -> void:
	match enemy_type:
		"forest_boar":
			add_boar_details()
		"cave_bat":
			add_bat_details()
		"cave_spider":
			add_spider_details()
		"frost_wisp":
			add_wisp_details()
		"deep_guardian":
			add_guardian_details()


func add_boar_details() -> void:
	body_visual.scale = Vector3(1.15, 0.85, 1.45)
	var head_material := make_part_material(Color(0.61, 0.35, 0.21))
	var muzzle_material := make_part_material(Color(0.72, 0.47, 0.32))
	var tusk_material := make_part_material(Color(0.96, 0.85, 0.6))
	var eye_material := make_part_material(Color(0.06, 0.035, 0.025))
	add_sphere_part(body_visual, 0.29, 0.5, head_material, Vector3(0, 0.08, -0.5), Vector3(1.0, 0.95, 1.15))
	add_sphere_part(body_visual, 0.18, 0.32, muzzle_material, Vector3(0, -0.01, -0.77), Vector3(1.25, 0.78, 0.9))
	for side in [-1, 1]:
		add_cone_part(body_visual, 0.105, 0.015, 0.22, tusk_material, Vector3(0.19 * side, -0.08, -0.75), Vector3(0, 0, deg_to_rad(20 * side)))
		add_sphere_part(body_visual, 0.055, 0.11, eye_material, Vector3(0.19 * side, 0.16, -0.66), Vector3.ONE)
		add_cone_part(body_visual, 0.11, 0.015, 0.19, head_material, Vector3(0.2 * side, 0.31, -0.43), Vector3(0, 0, deg_to_rad(-20 * side)))
	for side in [-1, 1]:
		for front in [-1, 1]:
			var leg_mesh := BoxMesh.new()
			leg_mesh.size = Vector3(0.17, 0.38, 0.2)
			var leg := add_model_part(body_visual, leg_mesh, body_material, Vector3(0.27 * side, -0.28, 0.29 * front))
			legs.append(leg)


func add_bat_details() -> void:
	var membrane_material := make_part_material(Color(0.24, 0.16, 0.35, 0.88))
	membrane_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	membrane_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bone_material := make_part_material(Color(0.64, 0.53, 0.76))
	var eye_material := make_glowing_material(Color(0.95, 0.18, 0.27), Color(0.7, 0.04, 0.08), 1.5)
	for side in [-1, 1]:
		var wing := Node3D.new()
		wing.position = Vector3(0.2 * side, 0.03, 0.02)
		body_visual.add_child(wing)
		var membrane := PlaneMesh.new()
		membrane.size = Vector2(0.78, 0.52)
		add_model_part(wing, membrane, membrane_material, Vector3(0.22 * side, 0, 0))
		var spar_mesh := BoxMesh.new()
		spar_mesh.size = Vector3(0.62, 0.035, 0.035)
		for finger in range(3):
			var spar := add_model_part(wing, spar_mesh, bone_material, Vector3(0.27 * side, 0, (finger - 1) * 0.13))
			spar.rotation.y = deg_to_rad(float((finger - 1) * 12))
		var ear_mesh := CylinderMesh.new()
		ear_mesh.top_radius = 0.005
		ear_mesh.bottom_radius = 0.09
		ear_mesh.height = 0.25
		var ear := add_model_part(body_visual, ear_mesh, body_material, Vector3(0.16 * side, 0.3, -0.03))
		ear.rotation.z = deg_to_rad(12 * side)
		add_sphere_part(body_visual, 0.045, 0.09, eye_material, Vector3(0.1 * side, 0.08, -0.27), Vector3.ONE)
		wings.append(wing)
		wing_sides.append(side)


func add_spider_details() -> void:
	body_visual.scale = Vector3(1.0, 0.8, 1.25)
	var head_material := make_part_material(Color(0.31, 0.27, 0.33))
	var eye_material := make_glowing_material(Color(0.96, 0.12, 0.17), Color(0.7, 0.02, 0.04), 1.3)
	var fang_material := make_part_material(Color(0.78, 0.76, 0.72))
	add_sphere_part(body_visual, 0.25, 0.38, head_material, Vector3(0, 0.03, -0.4), Vector3(1.0, 0.85, 1.15))
	for side in [-1, 1]:
		for eye_index in range(2):
			add_sphere_part(body_visual, 0.055, 0.11, eye_material, Vector3(0.12 * side, 0.1 + eye_index * 0.06, -0.59), Vector3.ONE)
		add_cone_part(body_visual, 0.075, 0.008, 0.18, fang_material, Vector3(0.13 * side, -0.12, -0.55), Vector3(deg_to_rad(20), 0, deg_to_rad(-18 * side)))
		for leg_index in range(4):
			var leg_mesh := BoxMesh.new()
			leg_mesh.size = Vector3(0.42, 0.075, 0.075)
			var z_offset := (leg_index - 1.5) * 0.19
			var leg := add_model_part(body_visual, leg_mesh, body_material, Vector3(0.37 * side, -0.06, z_offset))
			leg.rotation.y = deg_to_rad(24 * side * (1 if leg_index < 2 else -1))
			legs.append(leg)


func add_wisp_details() -> void:
	var eye_material := make_glowing_material(Color(0.03, 0.1, 0.2), Color(0.0, 0.03, 0.12), 0.8)
	var aura_material := make_glowing_material(Color(0.25, 0.87, 1.0, 0.6), Color(0.03, 0.42, 0.78), 1.4)
	for side in [-1, 1]:
		add_sphere_part(body_visual, 0.065, 0.13, eye_material, Vector3(0.12 * side, 0.05, -0.3), Vector3.ONE)
	var halo := TorusMesh.new()
	halo.inner_radius = 0.27
	halo.outer_radius = 0.32
	wisp_halo = add_model_part(body_visual, halo, aura_material, Vector3(0, 0.2, 0), Vector3.ONE, Vector3(deg_to_rad(72), 0, 0))
	wisp_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for index in range(3):
		var tail := CylinderMesh.new()
		tail.top_radius = 0.01
		tail.bottom_radius = 0.11 - index * 0.02
		tail.height = 0.42 - index * 0.04
		var tail_part := add_model_part(body_visual, tail, body_material, Vector3((index - 1) * 0.17, -0.35, 0.04))
		tail_part.rotation.z = deg_to_rad((index - 1) * 18)
		wisp_tails.append(tail_part)


func add_guardian_details() -> void:
	var plate_material := make_part_material(Color(0.43, 0.47, 0.52))
	var dark_material := make_part_material(Color(0.19, 0.22, 0.27))
	var core_material := make_glowing_material(Color(0.22, 0.93, 1.0), Color(0.04, 0.62, 0.9), 2.2)
	var eye_material := make_glowing_material(Color(1.0, 0.43, 0.12), Color(0.9, 0.13, 0.02), 1.4)
	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(0.64, 0.58, 0.62)
	add_model_part(body_visual, head_mesh, plate_material, Vector3(0, 0.91, -0.05))
	for side in [-1, 1]:
		add_sphere_part(body_visual, 0.065, 0.13, eye_material, Vector3(0.17 * side, 0.96, -0.37), Vector3.ONE)
		var shoulder_mesh := BoxMesh.new()
		shoulder_mesh.size = Vector3(0.45, 0.4, 0.48)
		add_model_part(body_visual, shoulder_mesh, plate_material, Vector3(0.68 * side, 0.4, 0))
		var arm_mesh := BoxMesh.new()
		arm_mesh.size = Vector3(0.31, 0.72, 0.34)
		var arm := add_model_part(body_visual, arm_mesh, dark_material, Vector3(0.77 * side, -0.13, 0.02))
		arms.append(arm)
		var leg_mesh := BoxMesh.new()
		leg_mesh.size = Vector3(0.34, 0.54, 0.38)
		add_model_part(body_visual, leg_mesh, dark_material, Vector3(0.34 * side, -0.87, 0.02))
		add_cone_part(body_visual, 0.16, 0.01, 0.32, plate_material, Vector3(0.53 * side, 0.7, 0.08), Vector3(0, 0, deg_to_rad(-16 * side)))
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.19
	core_mesh.height = 0.38
	add_model_part(body_visual, core_mesh, core_material, Vector3(0, 0.18, -0.55))


func make_part_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	return material


func make_glowing_material(color: Color, emission: Color, energy: float) -> StandardMaterial3D:
	var material := make_part_material(color)
	material.emission_enabled = true
	material.emission = emission
	material.emission_energy_multiplier = energy
	return material


func add_sphere_part(parent: Node3D, radius: float, height: float, material: Material, part_position: Vector3, part_scale: Vector3) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height
	return add_model_part(parent, mesh, material, part_position, part_scale)


func add_cone_part(parent: Node3D, bottom_radius: float, top_radius: float, height: float, material: Material, part_position: Vector3, part_rotation: Vector3) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom_radius
	mesh.top_radius = top_radius
	mesh.height = height
	mesh.radial_segments = 6
	return add_model_part(parent, mesh, material, part_position, Vector3.ONE, part_rotation)


func add_model_part(parent: Node3D, mesh: Mesh, material: Material, part_position: Vector3, part_scale: Vector3 = Vector3.ONE, part_rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = part_position
	part.scale = part_scale
	part.rotation = part_rotation
	parent.add_child(part)
	return part


func add_slime_face(cave_variant: bool) -> void:
	var eye_material := StandardMaterial3D.new()
	eye_material.albedo_color = Color(0.045, 0.07, 0.055)
	var highlight_material := StandardMaterial3D.new()
	highlight_material.albedo_color = Color(0.9, 1.0, 0.84)
	var mouth_material := StandardMaterial3D.new()
	mouth_material.albedo_color = Color(0.08, 0.14, 0.09)
	for side in [-1, 1]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.075 if not cave_variant else 0.085
		eye_mesh.height = eye_mesh.radius * 2.0
		eye.mesh = eye_mesh
		eye.material_override = eye_material
		eye.position = Vector3(0.16 * side, 0.08, -0.39 if not cave_variant else -0.45)
		body_visual.add_child(eye)
		var highlight := MeshInstance3D.new()
		var highlight_mesh := SphereMesh.new()
		highlight_mesh.radius = 0.025
		highlight_mesh.height = 0.05
		highlight.mesh = highlight_mesh
		highlight.material_override = highlight_material
		highlight.position = eye.position + Vector3(-0.02, 0.025, -0.055)
		body_visual.add_child(highlight)

	var mouth := MeshInstance3D.new()
	var mouth_mesh := BoxMesh.new()
	mouth_mesh.size = Vector3(0.14, 0.025, 0.025)
	mouth.mesh = mouth_mesh
	mouth.material_override = mouth_material
	mouth.position = Vector3(0, -0.12, -0.42 if not cave_variant else -0.48)
	body_visual.add_child(mouth)

	if cave_variant:
		var crystal_material := StandardMaterial3D.new()
		crystal_material.albedo_color = Color(0.28, 0.92, 0.82)
		crystal_material.emission_enabled = true
		crystal_material.emission = Color(0.08, 0.5, 0.44)
		crystal_material.emission_energy_multiplier = 1.1
		for index in range(3):
			var spike_mesh := CylinderMesh.new()
			spike_mesh.top_radius = 0.01
			spike_mesh.bottom_radius = 0.1 if index == 1 else 0.075
			spike_mesh.height = 0.28 if index == 1 else 0.21
			spike_mesh.radial_segments = 5
			var spike := MeshInstance3D.new()
			spike.mesh = spike_mesh
			spike.material_override = crystal_material
			spike.position = Vector3((index - 1) * 0.25, 0.42, 0.11)
			body_visual.add_child(spike)


func _process(delta: float) -> void:
	animation_clock += delta
	attack_animation = maxf(0.0, attack_animation - delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	var movement_amount := clampf(Vector2(velocity.x, velocity.z).length() / maxf(move_speed, 0.1), 0.0, 1.0)
	if is_instance_valid(body_material):
		body_material.albedo_color = Color(1.0, 0.9, 0.82) if hit_flash > 0.0 else body_color
		if enemy_type == "frost_wisp":
			body_material.emission_energy_multiplier = 0.8 + (sin(animation_clock * 3.5) + 1.0) * 0.25

	if (enemy_type == "slime" or enemy_type == "cave_slime") and is_instance_valid(body_visual):
		var pulse := sin(animation_clock * 5.0)
		var squash := 0.07 if enemy_type == "slime" else 0.05
		body_visual.scale = Vector3(1.0 + pulse * squash, 1.0 - pulse * (squash + 0.02), 1.0 + pulse * squash)
		body_visual.position.y = base_visual_y + absf(pulse) * 0.035
	elif enemy_type == "cave_bat":
		for index in range(wings.size()):
			var flap_rate := 16.0 + movement_amount * 8.0
			wings[index].rotation.z = wing_sides[index] * (0.35 + sin(animation_clock * flap_rate + index) * 0.78)
		body_visual.position.y = base_visual_y + sin(animation_clock * 6.0) * 0.06
		body_visual.rotation.z = sin(animation_clock * 4.0) * 0.06 * movement_amount
	elif enemy_type == "cave_spider":
		for index in range(legs.size()):
			var side := -1.0 if index % 2 == 0 else 1.0
			var gait_phase := animation_clock * (9.0 + movement_amount * 8.0) + float(index % 4) * PI * 0.5
			legs[index].rotation.z = side * 0.25 + sin(gait_phase) * (0.08 + movement_amount * 0.34)
		body_visual.position.y = base_visual_y + absf(sin(animation_clock * 10.0)) * 0.025
	elif enemy_type == "forest_boar":
		var stride := sin(animation_clock * 11.0) * movement_amount * 0.42
		for index in range(legs.size()):
			legs[index].rotation.x = stride if index % 2 == 0 else -stride
		body_visual.position.y = base_visual_y + sin(animation_clock * 5.0) * 0.012 + absf(stride) * 0.05
		body_visual.rotation.z = sin(animation_clock * 11.0) * movement_amount * 0.035
	elif enemy_type == "frost_wisp":
		body_visual.position.y = base_visual_y + sin(animation_clock * 3.5) * 0.12
		if is_instance_valid(wisp_halo):
			wisp_halo.rotation.y += delta * 1.8
		for index in range(wisp_tails.size()):
			wisp_tails[index].rotation.z = sin(animation_clock * 4.0 + index) * 0.2 + float(index - 1) * 0.18
	elif enemy_type == "deep_guardian":
		body_visual.position.y = base_visual_y + sin(animation_clock * 1.8) * 0.025
		for index in range(arms.size()):
			var attack_lift := clampf(attack_animation / 0.28, 0.0, 1.0) * 0.62
			arms[index].rotation.x = sin(animation_clock * 1.8 + index * PI) * 0.035 - attack_lift

	var attack_weight := clampf(attack_animation / 0.28, 0.0, 1.0)
	body_visual.position.x = sin(animation_clock * 18.0) * attack_weight * 0.08
	body_visual.position.z = -attack_weight * 0.1
	body_visual.rotation.x = attack_weight * 0.22


func _physics_process(delta: float) -> void:
	if dying or not is_instance_valid(target):
		return
	attack_delay = maxf(0.0, attack_delay - delta)
	jump_delay = maxf(0.0, jump_delay - delta)
	knockback_velocity = knockback_velocity.move_toward(Vector3.ZERO, delta * 9.0)

	var offset := target.global_position - global_position
	var distance := offset.length()
	if distance > 20.0:
		if not is_flying:
			velocity.y -= 20.0 * delta
			move_and_slide()
		return

	var horizontal := Vector3(offset.x, 0, offset.z)
	if horizontal.length_squared() > 0.01:
		horizontal = horizontal.normalized()
		rotation.y = atan2(-horizontal.x, -horizontal.z)

	if is_flying:
		var desired_height := target.global_position.y + 0.8
		velocity.y = clampf((desired_height - global_position.y) * 1.6, -3.0, 3.0)
		if distance > attack_range * 0.8:
			velocity.x = horizontal.x * move_speed + knockback_velocity.x
			velocity.z = horizontal.z * move_speed + knockback_velocity.z
		else:
			velocity.x = knockback_velocity.x
			velocity.z = knockback_velocity.z
	else:
		if not is_on_floor():
			velocity.y -= 20.0 * delta
		elif (enemy_type == "slime" or enemy_type == "cave_slime") and jump_delay <= 0.0 and distance < 10.0:
			velocity.y = 4.2 if enemy_type == "slime" else 3.8
			jump_delay = 1.8
		if distance > attack_range * 0.8:
			velocity.x = horizontal.x * move_speed + knockback_velocity.x
			velocity.z = horizontal.z * move_speed + knockback_velocity.z
		else:
			velocity.x = knockback_velocity.x
			velocity.z = knockback_velocity.z
	move_and_slide()

	if distance <= attack_range and attack_delay <= 0.0:
		target.call("take_damage", attack_damage, global_position)
		attack_delay = 1.25
		attack_animation = 0.28


func take_hit(damage: int, hit_from: Vector3 = Vector3.ZERO) -> int:
	if dying:
		return health
	var audio_manager := get_tree().get_first_node_in_group("audio_manager")
	if is_instance_valid(audio_manager):
		audio_manager.call("play_world_sound", "enemy_hit", global_position)
	health -= damage
	hit_flash = 0.18
	attack_animation = 0.16
	var push := global_position - hit_from
	push.y = 0
	if push.length_squared() > 0.01:
		knockback_velocity = push.normalized() * 4.5
	velocity.y = 2.2
	if health <= 0:
		dying = true
		collision_layer = 0
		collision_mask = 0
		if is_instance_valid(target):
			target.call("enemy_defeated", enemy_type)
		var tween := create_tween()
		tween.tween_property(self, "scale", Vector3.ZERO, 0.2)
		tween.tween_callback(queue_free)
	return maxi(health, 0)
