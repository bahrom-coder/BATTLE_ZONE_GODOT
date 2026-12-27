extends CharacterBody3D
class_name BZEnemy

signal died(enemy: Node3D)

var health := 100.0
var move_speed := 3.7
var attack_range := 190.0
var _target: Node3D
var _think_timer := 0.0
var _shot_timer := 1.0
var _wander_direction := Vector3.ZERO
var _body_mesh: MeshInstance3D
var _hit_material: StandardMaterial3D
var _base_material: StandardMaterial3D

func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 2
	collision_mask = 3
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.42
	capsule_shape.height = 1.8
	var collider := CollisionShape3D.new()
	collider.position.y = 0.9
	collider.shape = capsule_shape
	add_child(collider)
	_body_mesh = MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.42
	mesh.height = 1.8
	_body_mesh.mesh = mesh
	_body_mesh.position.y = 0.9
	_base_material = StandardMaterial3D.new()
	_base_material.albedo_color = Color(0.36, 0.32, 0.25)
	_base_material.roughness = 0.9
	_body_mesh.material_override = _base_material
	add_child(_body_mesh)
	_hit_material = StandardMaterial3D.new()
	_hit_material.albedo_color = Color(0.85, 0.35, 0.24)
	_hit_material.roughness = 0.8
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.22
	head_mesh.height = 0.44
	head.mesh = head_mesh
	head.position = Vector3(0, 1.88, 0)
	head.material_override = _base_material
	add_child(head)
	_shot_timer = randf_range(0.8, 2.5)

func _physics_process(delta: float) -> void:
	if health <= 0.0:
		return
	_think_timer -= delta
	if _think_timer <= 0.0:
		_think_timer = 0.3
		_find_player()
	var direction := Vector3.ZERO
	if is_instance_valid(_target):
		var offset := _target.global_position - global_position
		var distance := offset.length()
		var flat_offset := Vector3(offset.x, 0.0, offset.z)
		if flat_offset.length_squared() > 0.01:
			var face_angle := atan2(-flat_offset.x, -flat_offset.z)
			rotation.y = lerp_angle(rotation.y, face_angle, 4.5 * delta)
		if distance > 18.0 and distance < 330.0:
			direction = flat_offset.normalized()
		_shot_timer -= delta
		if distance < attack_range and _shot_timer <= 0.0 and _has_line_of_sight():
			_shot_timer = randf_range(1.3, 2.4)
			_target.take_damage(randf_range(6.0, 10.0), self)
	else:
		_shot_timer = maxf(_shot_timer, 0.5)
		if randf() < 0.006:
			_wander_direction = Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)).normalized()
		direction = _wander_direction * 0.35
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = -0.25
	velocity.x = move_toward(velocity.x, direction.x * move_speed, 8.0 * delta)
	velocity.z = move_toward(velocity.z, direction.z * move_speed, 8.0 * delta)
	move_and_slide()

func _find_player() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node3D:
		_target = players[0] as Node3D

func _has_line_of_sight() -> bool:
	if not is_instance_valid(_target):
		return false
	var start := global_position + Vector3(0, 1.48, 0)
	var end := _target.global_position + Vector3(0, 1.25, 0)
	var query := PhysicsRayQueryParameters3D.create(start, end)
	query.collision_mask = 3
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.get("collider") == _target

func take_damage(amount: float, _source: Object = null) -> void:
	if amount <= 0.0 or health <= 0.0:
		return
	health = maxf(0.0, health - amount)
	if is_instance_valid(_body_mesh):
		_body_mesh.material_override = _hit_material
		_flash_back()
	if health <= 0.0:
		died.emit(self)
		queue_free()

func _flash_back() -> void:
	await get_tree().create_timer(0.12).timeout
	if is_instance_valid(_body_mesh) and health > 0.0:
		_body_mesh.material_override = _base_material
