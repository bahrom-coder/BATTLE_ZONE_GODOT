extends Node
class_name BZWeaponSystem

signal weapon_changed(weapon_name: String, weapon_data: Dictionary)
signal ammo_changed(magazine: int, reserve: int)
signal reload_state_changed(reloading: bool)

const MODEL_DIR := "res://assets/weapons/models/"
const TEXTURE_DIR := "res://assets/weapons/textures/"
const WEAPONS := [
	{"name":"ak-47","damage":29.0,"rpm":600.0,"recoil":1.35,"mag":30,"reserve":120,"range":260.0},
	{"name":"aug","damage":25.0,"rpm":650.0,"recoil":1.05,"mag":30,"reserve":120,"range":280.0},
	{"name":"awp","damage":92.0,"rpm":42.0,"recoil":2.80,"mag":5,"reserve":30,"range":500.0},
	{"name":"bizon","damage":21.0,"rpm":750.0,"recoil":0.95,"mag":64,"reserve":192,"range":150.0},
	{"name":"cz_75","damage":20.0,"rpm":400.0,"recoil":0.70,"mag":12,"reserve":60,"range":90.0},
	{"name":"desert_eagle","damage":48.0,"rpm":180.0,"recoil":1.80,"mag":7,"reserve":42,"range":120.0},
	{"name":"dual_berettas","damage":18.0,"rpm":500.0,"recoil":0.80,"mag":30,"reserve":120,"range":85.0},
	{"name":"famas","damage":24.0,"rpm":900.0,"recoil":1.20,"mag":25,"reserve":125,"range":220.0},
	{"name":"five-seven","damage":22.0,"rpm":400.0,"recoil":0.65,"mag":20,"reserve":100,"range":110.0},
	{"name":"g3sg1","damage":43.0,"rpm":240.0,"recoil":1.65,"mag":20,"reserve":80,"range":360.0},
	{"name":"galil_ar","damage":26.0,"rpm":680.0,"recoil":1.15,"mag":35,"reserve":140,"range":240.0},
	{"name":"glock-18","damage":19.0,"rpm":450.0,"recoil":0.72,"mag":20,"reserve":120,"range":95.0},
	{"name":"m249","damage":27.0,"rpm":780.0,"recoil":1.55,"mag":100,"reserve":200,"range":270.0},
	{"name":"m4a1_s","damage":25.0,"rpm":700.0,"recoil":1.00,"mag":30,"reserve":120,"range":270.0},
	{"name":"m4a4","damage":26.0,"rpm":690.0,"recoil":1.08,"mag":30,"reserve":120,"range":265.0},
	{"name":"mac-10","damage":19.0,"rpm":950.0,"recoil":1.25,"mag":30,"reserve":150,"range":115.0},
	{"name":"mag-7","damage":12.0,"rpm":75.0,"recoil":2.10,"mag":5,"reserve":40,"range":55.0},
	{"name":"mp5sd","damage":21.0,"rpm":750.0,"recoil":0.78,"mag":30,"reserve":120,"range":145.0},
	{"name":"mp7","damage":20.0,"rpm":800.0,"recoil":0.82,"mag":30,"reserve":120,"range":150.0},
	{"name":"mp9","damage":19.0,"rpm":850.0,"recoil":0.88,"mag":30,"reserve":120,"range":130.0},
	{"name":"negev","damage":24.0,"rpm":820.0,"recoil":1.70,"mag":150,"reserve":300,"range":240.0},
	{"name":"nova","damage":11.0,"rpm":70.0,"recoil":2.00,"mag":8,"reserve":48,"range":50.0},
	{"name":"p2000","damage":20.0,"rpm":350.0,"recoil":0.62,"mag":13,"reserve":65,"range":100.0},
	{"name":"p250","damage":24.0,"rpm":300.0,"recoil":0.80,"mag":13,"reserve":65,"range":105.0},
	{"name":"p90","damage":20.0,"rpm":850.0,"recoil":0.90,"mag":50,"reserve":150,"range":170.0},
	{"name":"revolver","damage":55.0,"rpm":120.0,"recoil":2.00,"mag":8,"reserve":48,"range":130.0},
	{"name":"sawed-off","damage":13.0,"rpm":60.0,"recoil":2.20,"mag":2,"reserve":32,"range":42.0},
	{"name":"scar-20","damage":41.0,"rpm":240.0,"recoil":1.55,"mag":20,"reserve":80,"range":370.0},
	{"name":"sg_553","damage":27.0,"rpm":660.0,"recoil":1.10,"mag":30,"reserve":120,"range":270.0},
	{"name":"ssg_08","damage":68.0,"rpm":55.0,"recoil":2.25,"mag":10,"reserve":50,"range":420.0},
	{"name":"tec-9","damage":19.0,"rpm":450.0,"recoil":0.90,"mag":18,"reserve":90,"range":95.0},
	{"name":"ump-45","damage":24.0,"rpm":600.0,"recoil":0.90,"mag":25,"reserve":125,"range":155.0},
	{"name":"usp-s","damage":22.0,"rpm":300.0,"recoil":0.58,"mag":12,"reserve":60,"range":105.0},
	{"name":"xm1014","damage":10.0,"rpm":120.0,"recoil":1.90,"mag":7,"reserve":42,"range":58.0}
]

var player: CharacterBody3D
var camera: Camera3D
var weapon_socket: Node3D
var current_index := 13
var magazine := 30
var reserve := 120
var reloading := false
var _reload_token := 0
var _next_shot_time := 0.0
var _weapon_visual: Node3D
var _texture_files: Dictionary = {}

func configure(owner: CharacterBody3D, view_camera: Camera3D, socket: Node3D) -> void:
	player = owner
	camera = view_camera
	weapon_socket = socket
	_index_textures()
	equip(current_index)

func get_current_data() -> Dictionary:
	return WEAPONS[current_index]

func get_current_name() -> String:
	return str(get_current_data()["name"])

func fire() -> void:
	if reloading or magazine <= 0 or not is_instance_valid(camera):
		if magazine <= 0 and reserve > 0:
			reload()
		return
	var data: Dictionary = get_current_data()
	var now := Time.get_ticks_msec() * 0.001
	if now < _next_shot_time:
		return
	_next_shot_time = now + 60.0 / float(data["rpm"])
	magazine -= 1
	ammo_changed.emit(magazine, reserve)
	var origin := camera.global_position
	var direction := -camera.global_basis.z
	var spread := float(data["recoil"]) * (0.00075 if player.get("is_aiming") else 0.0016)
	direction = (direction + Vector3(randf_range(-spread, spread), randf_range(-spread, spread), randf_range(-spread, spread))).normalized()
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * float(data["range"]))
	query.collision_mask = 3
	query.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var target: Object = hit.get("collider")
		while target != null:
			if target.has_method("take_damage"):
				target.take_damage(float(data["damage"]), player)
				break
			target = target.get_parent() if target is Node else null

func reload() -> void:
	if reloading or magazine >= int(get_current_data()["mag"]) or reserve <= 0:
		return
	reloading = true
	_reload_token += 1
	var token := _reload_token
	reload_state_changed.emit(true)
	await get_tree().create_timer(1.65).timeout
	if not is_inside_tree() or token != _reload_token:
		return
	var needed: int = int(get_current_data()["mag"]) - magazine
	var loaded: int = mini(needed, reserve)
	magazine += loaded
	reserve -= loaded
	reloading = false
	reload_state_changed.emit(false)
	ammo_changed.emit(magazine, reserve)

func add_reserve(amount: int) -> void:
	reserve += maxi(0, amount)
	ammo_changed.emit(magazine, reserve)

func cycle_weapon(step: int) -> void:
	equip(posmod(current_index + step, WEAPONS.size()))

func equip(index: int) -> void:
	current_index = posmod(index, WEAPONS.size())
	_reload_token += 1
	reloading = false
	magazine = int(get_current_data()["mag"])
	reserve = int(get_current_data()["reserve"])
	if is_instance_valid(_weapon_visual):
		_weapon_visual.queue_free()
	_weapon_visual = null
	var model_path := MODEL_DIR + str(get_current_data()["name"]) + ".obj"
	if ResourceLoader.exists(model_path) and is_instance_valid(weapon_socket):
		var loaded: Resource = load(model_path)
		var mesh: Mesh = loaded as Mesh
		if mesh == null and loaded is PackedScene:
			var model_root: Node = (loaded as PackedScene).instantiate()
			mesh = _find_mesh(model_root)
			if mesh != null:
				model_root.queue_free()
		if mesh != null:
			var bounds := mesh.get_aabb()
			var largest: float = maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
			var scale_value: float = 0.72 / maxf(largest, 0.001)
			_weapon_visual = Node3D.new()
			_weapon_visual.name = "HeldWeapon"
			var mesh_node := MeshInstance3D.new()
			mesh_node.mesh = mesh
			mesh_node.position = -(bounds.position + bounds.size * 0.5) * scale_value
			mesh_node.scale = Vector3.ONE * scale_value
			var material := StandardMaterial3D.new()
			var texture_path: String = str(_texture_files.get(_normalize(str(get_current_data()["name"])), ""))
			if not texture_path.is_empty():
				material.albedo_texture = load(texture_path) as Texture2D
			material.roughness = 0.68
			mesh_node.material_override = material
			_weapon_visual.add_child(mesh_node)
			weapon_socket.add_child(_weapon_visual)
	weapon_changed.emit(get_current_name(), get_current_data())
	ammo_changed.emit(magazine, reserve)

func _find_mesh(root: Node) -> Mesh:
	if root is MeshInstance3D:
		return (root as MeshInstance3D).mesh
	for child in root.get_children():
		var found := _find_mesh(child)
		if found != null:
			return found
	return null

func _index_textures() -> void:
	var directory := DirAccess.open(TEXTURE_DIR)
	if directory == null:
		return
	for file_name in directory.get_files():
		if file_name.get_extension().to_lower() == "tga":
			_texture_files[_normalize(file_name.get_basename())] = TEXTURE_DIR + file_name

func _normalize(value: String) -> String:
	return value.to_lower().replace("_", "-").replace(" ", "-")
