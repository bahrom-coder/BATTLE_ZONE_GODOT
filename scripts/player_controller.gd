extends CharacterBody3D
class_name BZPlayerController

signal health_changed(health: float, armor: float, stamina: float)
signal player_died

const WALK_SPEED := 6.2
const SPRINT_SPEED := 9.2
const CROUCH_SPEED := 3.2
const JUMP_VELOCITY := 5.2
const MOUSE_SENSITIVITY := 0.0022

@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var body_mesh: MeshInstance3D = $BodyMesh
@onready var weapon_socket: Node3D = $CameraPivot/WeaponSocket
@onready var weapon_system: Node = $WeaponSystem

var health := 100.0
var armor := 0.0
var stamina := 100.0
var is_aiming := false
var is_crouching := false
var first_person := false
var is_dead := false
var _standing_height := 1.8
var _crouching_height := 1.15
var _base_fov := 70.0
var _spawn_ground_checked := false

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	floor_snap_length = 0.45
	weapon_system.configure(self, camera, weapon_socket)
	_apply_view_mode()
	health_changed.emit(health, armor, stamina)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		camera_pivot.rotation.x = clampf(camera_pivot.rotation.x - event.relative.y * MOUSE_SENSITIVITY, deg_to_rad(-72.0), deg_to_rad(65.0))
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event.is_action_pressed("toggle_view"):
		first_person = not first_person
		_apply_view_mode()
	if event.is_action_pressed("reload"):
		weapon_system.reload()
	if event.is_action_pressed("interact"):
		_try_interact()
	if event.is_action_pressed("weapon_next"):
		weapon_system.cycle_weapon(1)
	if event.is_action_pressed("weapon_previous"):
		weapon_system.cycle_weapon(-1)
	if event is InputEventKey and event.pressed and not event.echo:
		var slot := int(event.physical_keycode) - KEY_1
		if slot >= 0 and slot < 9:
			weapon_system.equip(slot)

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if not _spawn_ground_checked:
		_spawn_ground_checked = _snap_to_ground()
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var local_direction := Vector3(input_vector.x, 0.0, input_vector.y)
	var move_direction := (global_basis * local_direction).normalized()
	is_crouching = Input.is_action_pressed("crouch")
	is_aiming = Input.is_action_pressed("aim")
	_update_stance()
	var wants_sprint := Input.is_action_pressed("sprint") and input_vector.y < -0.2 and not is_crouching and not is_aiming and stamina > 0.0
	var target_speed := CROUCH_SPEED if is_crouching else (SPRINT_SPEED if wants_sprint else WALK_SPEED)
	if wants_sprint:
		stamina = maxf(0.0, stamina - 24.0 * delta)
	else:
		stamina = minf(100.0, stamina + 14.0 * delta)
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	elif Input.is_action_just_pressed("jump") and not is_crouching:
		velocity.y = JUMP_VELOCITY
	if move_direction.length_squared() > 0.001:
		velocity.x = move_direction.x * target_speed
		velocity.z = move_direction.z * target_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, target_speed * 7.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, target_speed * 7.0 * delta)
	move_and_slide()
	var target_fov := 52.0 if is_aiming else _base_fov
	camera.fov = lerpf(camera.fov, target_fov, 9.0 * delta)
	if Input.is_action_pressed("fire"):
		weapon_system.fire()
	health_changed.emit(health, armor, stamina)

func _update_stance() -> void:
	var capsule := collision_shape.shape as CapsuleShape3D
	if capsule == null:
		return
	var desired_height := _crouching_height if is_crouching else _standing_height
	capsule.height = desired_height
	collision_shape.position.y = desired_height * 0.5
	body_mesh.position.y = desired_height * 0.5
	body_mesh.scale.y = desired_height / _standing_height
	camera_pivot.position.y = 1.50 if is_crouching else 1.58

func _snap_to_ground() -> bool:
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 2.0, global_position - Vector3.UP * 8.0)
	query.collision_mask = 1
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	global_position.y = float(hit.position.y) + 0.06
	velocity.y = 0.0
	return true

func _apply_view_mode() -> void:
	if not is_instance_valid(spring_arm):
		return
	spring_arm.spring_length = 0.06 if first_person else 4.2
	body_mesh.visible = not first_person
	weapon_socket.position = Vector3(0.24, -0.20, -0.43) if first_person else Vector3(0.30, -0.25, -0.65)
	_base_fov = 76.0 if first_person else 70.0
	camera.fov = _base_fov

func take_damage(amount: float, _source: Object = null) -> void:
	if is_dead or amount <= 0.0:
		return
	var blocked := minf(armor, amount * 0.55)
	armor -= blocked
	health = maxf(0.0, health - (amount - blocked))
	health_changed.emit(health, armor, stamina)
	if health <= 0.0:
		is_dead = true
		player_died.emit()

func heal(amount: float) -> void:
	health = minf(100.0, health + maxf(0.0, amount))
	health_changed.emit(health, armor, stamina)

func add_armor(amount: float) -> void:
	armor = minf(100.0, armor + maxf(0.0, amount))
	health_changed.emit(health, armor, stamina)

func add_ammo(amount: int) -> void:
	weapon_system.add_reserve(amount)

func _try_interact() -> void:
	var from := camera.global_position
	var to := from + (-camera.global_basis.z) * 4.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = 4
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var target: Object = hit.get("collider")
		if target is Node and target.has_method("interact"):
			target.interact(self)
