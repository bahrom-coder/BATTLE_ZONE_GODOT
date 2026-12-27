extends Node3D
class_name BZZoneController

const PHASES := [
	{"wait":35.0,"shrink":62.0,"radius":530.0},
	{"wait":16.0,"shrink":58.0,"radius":370.0},
	{"wait":12.0,"shrink":50.0,"radius":240.0},
	{"wait":8.0,"shrink":42.0,"radius":135.0},
	{"wait":6.0,"shrink":38.0,"radius":62.0}
]

var player: Node3D
var world_builder: Node3D
var center := Vector2.ZERO
var radius := 730.0
var phase_index := 0
var _phase_clock := 0.0
var _phase_start_radius := 730.0
var _damage_clock := 0.0
var _ring: MeshInstance3D

func _ready() -> void:
	_build_ring()

func configure(owner: Node3D, builder: Node3D) -> void:
	player = owner
	world_builder = builder

func _process(delta: float) -> void:
	if phase_index < PHASES.size():
		var phase: Dictionary = PHASES[phase_index]
		_phase_clock += delta
		var active_time := float(phase["wait"]) + float(phase["shrink"])
		if _phase_clock <= float(phase["wait"]):
			pass
		else:
			var progress := clampf((_phase_clock - float(phase["wait"])) / float(phase["shrink"]), 0.0, 1.0)
			radius = lerpf(_phase_start_radius, float(phase["radius"]), progress)
			_update_ring()
		if _phase_clock >= active_time:
			radius = float(phase["radius"])
			_phase_start_radius = radius
			_phase_clock = 0.0
			phase_index += 1
			_update_ring()
	_damage_clock += delta
	if _damage_clock >= 1.0:
		var elapsed := _damage_clock
		_damage_clock = 0.0
		_apply_outside_damage(elapsed)

func get_status() -> String:
	if phase_index >= PHASES.size():
		return "Final zone • %.0f m" % radius
	var phase: Dictionary = PHASES[phase_index]
	var remaining: float
	if _phase_clock < float(phase["wait"]):
		remaining = float(phase["wait"]) - _phase_clock
		return "Zone closes in %02d:%02d" % [int(remaining) / 60, int(remaining) % 60]
	remaining = float(phase["shrink"]) - (_phase_clock - float(phase["wait"]))
	return "Zone shrinking • %02d:%02d" % [int(maxf(remaining, 0.0)) / 60, int(maxf(remaining, 0.0)) % 60]

func _apply_outside_damage(delta: float) -> void:
	if is_instance_valid(player) and not player.get("is_dead"):
		if _distance_from_center(player.global_position) > radius and player.has_method("take_damage"):
			player.take_damage(5.5 * delta, self)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy is Node3D and _distance_from_center(enemy.global_position) > radius and enemy.has_method("take_damage"):
			enemy.take_damage(7.0 * delta, self)

func _distance_from_center(position: Vector3) -> float:
	return Vector2(position.x - center.x, position.z - center.y).length()

func _build_ring() -> void:
	_ring = MeshInstance3D.new()
	_ring.name = "SafeZoneBoundary"
	var torus := TorusMesh.new()
	torus.outer_radius = radius
	torus.inner_radius = radius - 1.2
	torus.rings = 192
	torus.ring_segments = 8
	_ring.mesh = torus
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.18, 0.72, 0.93, 0.86)
	material.emission_enabled = true
	material.emission = Color(0.08, 0.44, 0.75)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring.material_override = material
	add_child(_ring)
	_update_ring()

func _update_ring() -> void:
	if not is_instance_valid(_ring):
		return
	var torus := _ring.mesh as TorusMesh
	torus.outer_radius = radius
	torus.inner_radius = maxf(1.0, radius - 1.2)
	var y := 4.0
	if is_instance_valid(world_builder) and world_builder.has_method("height_at"):
		y += world_builder.height_at(center.x, center.y)
	_ring.position = Vector3(center.x, y, center.y)
