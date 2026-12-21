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
var wings: Array[MeshInstance3D] = []
var wing_sides: Array[int] = []
var legs: Array[MeshInstance3D] = []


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
			body_mesh = BoxMesh.new()
			(body_mesh as BoxMesh).size = Vector3(0.65, 0.35, 0.75)
			body_height = 0.5
			body_radius = 0.36

	body_material = StandardMaterial3D.new()
	body_material.albedo_color = body_color
	body_material.roughness = 0.9
	body_visual = MeshInstance3D.new()
	body_visual.mesh = body_mesh
	body_visual.material_override = body_material
	body_visual.position.y = body_height * 0.5
	base_visual_y = body_visual.position.y
	add_child(body_visual)
	if enemy_type == "slime" or enemy_type == "cave_slime":
		add_slime_face(enemy_type == "cave_slime")

	if enemy_type == "cave_bat":
		for side in [-1, 1]:
			var wing := MeshInstance3D.new()
			var wing_mesh := BoxMesh.new()
			wing_mesh.size = Vector3(0.42, 0.06, 0.34)
			wing.mesh = wing_mesh
			wing.material_override = body_material
			wing.position = Vector3(0.34 * side, body_height * 0.5, 0)
			add_child(wing)
			wings.append(wing)
			wing_sides.append(side)
	elif enemy_type == "cave_spider":
		for side in [-1, 1]:
			for leg_index in range(3):
				var leg := MeshInstance3D.new()
				var leg_mesh := BoxMesh.new()
				leg_mesh.size = Vector3(0.42, 0.08, 0.08)
				leg.mesh = leg_mesh
				leg.material_override = body_material
				leg.position = Vector3(0.36 * side, 0.18, (leg_index - 1) * 0.23)
				leg.rotation.y = side * 0.35
				add_child(leg)
				legs.append(leg)

	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = body_radius
	capsule.height = maxf(body_height, body_radius * 2.0)
	collision.shape = capsule
	collision.position.y = body_height * 0.5
	add_child(collision)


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
	if is_instance_valid(body_material):
		body_material.albedo_color = Color(1.0, 0.9, 0.82) if hit_flash > 0.0 else body_color

	if (enemy_type == "slime" or enemy_type == "cave_slime") and is_instance_valid(body_visual):
		var pulse := sin(animation_clock * 5.0)
		var squash := 0.07 if enemy_type == "slime" else 0.05
		body_visual.scale = Vector3(1.0 + pulse * squash, 1.0 - pulse * (squash + 0.02), 1.0 + pulse * squash)
		body_visual.position.y = base_visual_y + absf(pulse) * 0.035
	elif enemy_type == "cave_bat":
		for index in range(wings.size()):
			wings[index].rotation.z = wing_sides[index] * (0.25 + sin(animation_clock * 18.0 + index) * 0.7)
		body_visual.position.y = base_visual_y + sin(animation_clock * 6.0) * 0.06
	elif enemy_type == "cave_spider":
		for index in range(legs.size()):
			var side := -1.0 if index % 2 == 0 else 1.0
			legs[index].rotation.z = side * 0.25 + sin(animation_clock * 14.0 + index) * 0.2
		body_visual.position.y = base_visual_y + absf(sin(animation_clock * 10.0)) * 0.025

	if attack_animation > 0.0:
		body_visual.position.x = sin(attack_animation * 18.0) * 0.08
	else:
		body_visual.position.x = 0.0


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
