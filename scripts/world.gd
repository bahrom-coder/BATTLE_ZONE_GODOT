extends Node3D
class_name BZWorldBuilder

const PickupScript = preload("res://scripts/pickup.gd")
const MAP_HALF_SIZE := 760.0

var _noise := FastNoiseLite.new()
var _terrain_material: StandardMaterial3D
var _rng := RandomNumberGenerator.new()
var _enemy_spawns: Array[Vector3] = []
var _loot_spawns: Array[Vector3] = []
var _player_spawn := Vector3.ZERO

func generate_world() -> Dictionary:
	_rng.seed = 918273
	_noise.seed = 57391
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.frequency = 0.0032
	_noise.fractal_octaves = 4
	_noise.fractal_gain = 0.48
	_create_terrain()
	_create_roads_and_river()
	_create_settlement()
	_create_military_base()
	_create_checkpoints_and_warehouse()
	_create_natural_cover()
	_create_loot()
	return {"player_spawn": _player_spawn, "enemy_spawns": _enemy_spawns.duplicate(), "loot_spawns": _loot_spawns.duplicate()}

func height_at(x: float, z: float) -> float:
	var noise_height := _noise.get_noise_2d(x, z) * 25.0
	var rolling_hills := sin(x * 0.0055 + z * 0.002) * cos(z * 0.006) * 8.0
	var ridge_distance := absf(x - (390.0 + sin(z * 0.003) * 100.0))
	var ridge := maxf(0.0, 1.0 - ridge_distance / 170.0) * 48.0
	var river_center := 210.0 + sin(z * 0.006) * 36.0
	var river_depth := maxf(0.0, 1.0 - absf(x - river_center) / 34.0) * 13.0
	var town_flatten := maxf(0.0, 1.0 - Vector2(x, z).length() / 260.0)
	return noise_height * (1.0 - town_flatten * 0.72) + rolling_hills * (1.0 - town_flatten) + ridge - river_depth

func _create_terrain() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var divisions := 100
	var step := MAP_HALF_SIZE * 2.0 / divisions
	for zi in range(divisions):
		for xi in range(divisions):
			var x0 := -MAP_HALF_SIZE + float(xi) * step
			var z0 := -MAP_HALF_SIZE + float(zi) * step
			var a := Vector3(x0, height_at(x0, z0), z0)
			var b := Vector3(x0, height_at(x0, z0 + step), z0 + step)
			var c := Vector3(x0 + step, height_at(x0 + step, z0), z0)
			var d := Vector3(x0 + step, height_at(x0 + step, z0 + step), z0 + step)
			var shade := 0.92 + _noise.get_noise_2d(x0 * 1.8, z0 * 1.8) * 0.09
			tool.set_color(Color(0.37 * shade, 0.43 * shade, 0.30 * shade, 1.0))
			tool.add_vertex(a)
			tool.add_vertex(b)
			tool.add_vertex(c)
			tool.add_vertex(c)
			tool.add_vertex(b)
			tool.add_vertex(d)
	tool.generate_normals()
	var terrain_mesh := tool.commit()
	_terrain_material = StandardMaterial3D.new()
	_terrain_material.vertex_color_use_as_albedo = true
	_terrain_material.roughness = 1.0
	_terrain_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ground := StaticBody3D.new()
	ground.name = "CaliforniaPrototypeTerrain"
	ground.collision_layer = 1
	ground.collision_mask = 3
	var surface := MeshInstance3D.new()
	surface.mesh = terrain_mesh
	surface.material_override = _terrain_material
	ground.add_child(surface)
	var collision := CollisionShape3D.new()
	collision.name = "TerrainCollision"
	var terrain_collision := terrain_mesh.create_trimesh_shape() as ConcavePolygonShape3D
	terrain_collision.backface_collision = true
	collision.shape = terrain_collision
	ground.add_child(collision)
	add_child(ground)

func _create_roads_and_river() -> void:
	var road_material := _material(Color(0.16, 0.18, 0.17), 0.98)
	_add_plane("DryCreekHighway", Vector3(0.0, height_at(0.0, -110.0) + 0.12, -110.0), Vector2(1500.0, 13.0), road_material)
	_add_plane("VillageRoad", Vector3(0.0, height_at(0.0, 28.0) + 0.10, 28.0), Vector2(670.0, 9.0), road_material)
	_add_plane("BaseAccessRoad", Vector3(-375.0, height_at(-375.0, 70.0) + 0.12, 70.0), Vector2(470.0, 10.0), road_material)
	_add_plane("EasternFarmRoad", Vector3(450.0, height_at(450.0, -260.0) + 0.10, -260.0), Vector2(540.0, 8.0), road_material)
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color(0.08, 0.25, 0.31, 0.88)
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_material.roughness = 0.24
	_add_plane("DryCreekWater", Vector3(205.0, -5.5, 0.0), Vector2(44.0, 1500.0), water_material)
	var bridge_y := height_at(205.0, 210.0) + 4.2
	_add_box(self, "ProBuilderStyleBridgeDeck", Vector3(205.0, bridge_y, 210.0), Vector3(112.0, 1.0, 15.0), Color(0.33, 0.34, 0.32), true)
	for side in [-1.0, 1.0]:
		for post_index in range(9):
			var px := 154.0 + post_index * 13.0
			_add_box(self, "BridgeGuardrail", Vector3(px, bridge_y + 1.1, 210.0 + side * 7.2), Vector3(0.38, 1.4, 0.38), Color(0.42, 0.43, 0.40), true)
		_add_box(self, "BridgeRail", Vector3(205.0, bridge_y + 1.42, 210.0 + side * 7.2), Vector3(112.0, 0.3, 0.28), Color(0.39, 0.41, 0.39), true)
	for x in [-230.0, 0.0, 230.0]:
		var y := height_at(x, -110.0)
		_add_box(self, "HighwayControlBarrier", Vector3(x, y + 0.65, -110.0), Vector3(1.0, 1.3, 11.0), Color(0.65, 0.52, 0.28), true)

func _create_settlement() -> void:
	var building_colors := [Color(0.58, 0.49, 0.37), Color(0.53, 0.54, 0.48), Color(0.46, 0.49, 0.45)]
	var points := [Vector2(-98, -85), Vector2(-52, -94), Vector2(22, -86), Vector2(82, -87), Vector2(-111, -35), Vector2(-60, -37), Vector2(26, -32), Vector2(95, -28), Vector2(-91, 42), Vector2(-32, 52), Vector2(48, 49), Vector2(103, 65), Vector2(-145, 100), Vector2(-74, 118), Vector2(3, 125), Vector2(76, 132), Vector2(135, 92)]
	for i in range(points.size()):
		var p: Vector2 = points[i]
		var pos := Vector3(p.x, height_at(p.x, p.y), p.y)
		_create_house("DryCreekHome_%02d" % i, pos, Vector2(17.0 + float(i % 3) * 1.8, 14.0 + float(i % 2) * 2.0), building_colors[i % building_colors.size()])
	for i in range(5):
		var x := 270.0 + float(i % 3) * 45.0
		var z := -350.0 + float(i / 3) * 50.0
		_create_house("RanchHouse_%02d" % i, Vector3(x, height_at(x, z), z), Vector2(18.0, 15.0), Color(0.55, 0.46, 0.34))
	for p in [Vector3(-360, 0, -90), Vector3(15, 0, 176), Vector3(338, 0, -335), Vector3(-205, 0, 335)]:
		var marker := Node3D.new()
		marker.name = "LootSpawnMarker"
		marker.position = Vector3(p.x, height_at(p.x, p.z), p.z)
		add_child(marker)
		_loot_spawns.append(marker.global_position)
	_player_spawn = Vector3(0.0, height_at(0.0, -4.0) + 0.10, -4.0)
	var player_marker := Node3D.new()
	player_marker.name = "PlayerSpawn"
	player_marker.position = _player_spawn
	add_child(player_marker)
	for i in range(12):
		var angle := TAU * float(i) / 12.0 + 0.22
		var radius := 210.0 + float(i % 4) * 42.0
		var x := cos(angle) * radius
		var z := sin(angle) * radius
		_enemy_spawns.append(Vector3(x, height_at(x, z) + 0.10, z))
	_add_label("DRY CREEK", Vector3(0, height_at(0, 165) + 7, 165), Color(0.90, 0.77, 0.47))
	_add_label("RANCH", Vector3(350, height_at(350, -390) + 7, -390), Color(0.84, 0.84, 0.74))

func _create_house(house_name: String, ground: Vector3, dimensions: Vector2, wall_color: Color) -> void:
	var width := dimensions.x
	var depth := dimensions.y
	var wall_height := 3.25
	var wall := _material(wall_color, 0.9)
	var roof := _material(Color(0.24, 0.25, 0.23), 0.95)
	_add_box(self, house_name + "_Floor", ground + Vector3(0, 0.12, 0), Vector3(width, 0.24, depth), Color(0.39, 0.37, 0.32), true)
	_add_box(self, house_name + "_BackWall", ground + Vector3(0, wall_height * 0.5, -depth * 0.5), Vector3(width, wall_height, 0.26), wall_color, true, wall)
	_add_box(self, house_name + "_LeftWall", ground + Vector3(-width * 0.5, wall_height * 0.5, 0), Vector3(0.26, wall_height, depth), wall_color, true, wall)
	_add_box(self, house_name + "_RightWall", ground + Vector3(width * 0.5, wall_height * 0.5, 0), Vector3(0.26, wall_height, depth), wall_color, true, wall)
	var door_width := 2.6
	_add_box(self, house_name + "_FrontLeft", ground + Vector3(-width * 0.25 - door_width * 0.25, wall_height * 0.5, depth * 0.5), Vector3(width * 0.5 - door_width * 0.5, wall_height, 0.26), wall_color, true, wall)
	_add_box(self, house_name + "_FrontRight", ground + Vector3(width * 0.25 + door_width * 0.25, wall_height * 0.5, depth * 0.5), Vector3(width * 0.5 - door_width * 0.5, wall_height, 0.26), wall_color, true, wall)
	_add_box(self, house_name + "_DoorLintel", ground + Vector3(0, wall_height - 0.25, depth * 0.5), Vector3(door_width, 0.5, 0.26), wall_color, true, wall)
	var roof_y := wall_height + width * 0.11
	_add_box(self, house_name + "_RoofLeft", ground + Vector3(-width * 0.25, roof_y, 0), Vector3(width * 0.59, 0.28, depth + 1.0), Color(0.24, 0.25, 0.23), true, roof, Vector3(0, 0, deg_to_rad(24)))
	_add_box(self, house_name + "_RoofRight", ground + Vector3(width * 0.25, roof_y, 0), Vector3(width * 0.59, 0.28, depth + 1.0), Color(0.24, 0.25, 0.23), true, roof, Vector3(0, 0, deg_to_rad(-24)))
	_add_box(self, house_name + "_Table", ground + Vector3(-2.3, 0.95, -1.2), Vector3(2.0, 1.7, 1.0), Color(0.32, 0.25, 0.17), true)

func _create_military_base() -> void:
	var base_x := -390.0
	var base_z := 270.0
	var y := height_at(base_x, base_z)
	_add_label("NORTH RANGE", Vector3(base_x, y + 8.0, base_z - 105.0), Color(0.78, 0.84, 0.69))
	_add_plane("NorthRangeMotorPool", Vector3(base_x, y + 0.08, base_z), Vector2(250.0, 190.0), _material(Color(0.28, 0.31, 0.28), 0.9))
	for i in range(4):
		var bx := base_x - 75.0 + float(i % 2) * 150.0
		var bz := base_z - 38.0 + float(i / 2) * 78.0
		_create_warehouse("MotorPoolHangar_%d" % i, Vector3(bx, height_at(bx, bz), bz), Vector3(49.0, 13.0, 34.0))
	for i in range(7):
		var x := base_x - 112.0 + float(i) * 36.0
		_add_box(self, "BaseConcreteBunker", Vector3(x, height_at(x, base_z + 120.0) + 1.8, base_z + 120.0), Vector3(21.0, 3.6, 14.0), Color(0.34, 0.37, 0.33), true)
	for x in [base_x - 120.0, base_x + 120.0]:
		_add_box(self, "WatchTower", Vector3(x, height_at(x, base_z) + 8.0, base_z), Vector3(5.0, 16.0, 5.0), Color(0.43, 0.45, 0.40), true)
	_add_box(self, "BaseGatePostLeft", Vector3(base_x - 19.0, height_at(base_x - 19.0, base_z - 113.0) + 3.0, base_z - 113.0), Vector3(5.0, 6.0, 5.0), Color(0.40, 0.42, 0.39), true)
	_add_box(self, "BaseGatePostRight", Vector3(base_x + 19.0, height_at(base_x + 19.0, base_z - 113.0) + 3.0, base_z - 113.0), Vector3(5.0, 6.0, 5.0), Color(0.40, 0.42, 0.39), true)
	_add_box(self, "BaseGateHeader", Vector3(base_x, y + 7.0, base_z - 113.0), Vector3(42.0, 1.5, 3.5), Color(0.38, 0.42, 0.38), true)

func _create_checkpoints_and_warehouse() -> void:
	for i in range(3):
		var x := -600.0 + float(i) * 560.0
		var z := -110.0 + (130.0 if i == 2 else 0.0)
		_add_box(self, "RoadCheckpointBooth", Vector3(x, height_at(x, z) + 1.5, z + 12.0), Vector3(9.0, 3.0, 8.0), Color(0.53, 0.51, 0.42), true)
		_add_box(self, "RoadCheckpointBarrier", Vector3(x + 14.0, height_at(x + 14.0, z) + 1.4, z), Vector3(1.0, 2.8, 11.0), Color(0.70, 0.54, 0.27), true)
	_create_warehouse("EastFreightDepot", Vector3(535.0, height_at(535.0, -422.0), -422.0), Vector3(78.0, 15.0, 48.0))
	for i in range(5):
		var x := 490.0 + float(i) * 23.0
		_add_box(self, "FreightContainer", Vector3(x, height_at(x, -363.0) + 2.0, -363.0), Vector3(18.0, 4.0, 8.0), [Color(0.35, 0.39, 0.34), Color(0.49, 0.31, 0.23), Color(0.30, 0.37, 0.40)][i % 3], true)

func _create_warehouse(warehouse_name: String, ground: Vector3, dimensions: Vector3) -> void:
	var w := dimensions.x
	var h := dimensions.y
	var d := dimensions.z
	var paint := _material(Color(0.42, 0.45, 0.42), 0.85)
	_add_box(self, warehouse_name + "_Floor", ground + Vector3(0, 0.15, 0), Vector3(w, 0.3, d), Color(0.36, 0.36, 0.33), true)
	_add_box(self, warehouse_name + "_Back", ground + Vector3(0, h * 0.5, -d * 0.5), Vector3(w, h, 0.4), Color(0.42, 0.45, 0.42), true, paint)
	_add_box(self, warehouse_name + "_SideL", ground + Vector3(-w * 0.5, h * 0.5, 0), Vector3(0.4, h, d), Color(0.42, 0.45, 0.42), true, paint)
	_add_box(self, warehouse_name + "_SideR", ground + Vector3(w * 0.5, h * 0.5, 0), Vector3(0.4, h, d), Color(0.42, 0.45, 0.42), true, paint)
	_add_box(self, warehouse_name + "_FrontLeft", ground + Vector3(-w * 0.33, h * 0.5, d * 0.5), Vector3(w * 0.34, h, 0.4), Color(0.42, 0.45, 0.42), true, paint)
	_add_box(self, warehouse_name + "_FrontRight", ground + Vector3(w * 0.33, h * 0.5, d * 0.5), Vector3(w * 0.34, h, 0.4), Color(0.42, 0.45, 0.42), true, paint)
	_add_box(self, warehouse_name + "_Roof", ground + Vector3(0, h + 0.25, 0), Vector3(w + 1.0, 0.5, d + 1.0), Color(0.25, 0.28, 0.27), true)

func _create_natural_cover() -> void:
	for i in range(220):
		var angle := _rng.randf_range(0.0, TAU)
		var radius := _rng.randf_range(260.0, 710.0)
		var x := cos(angle) * radius
		var z := sin(angle) * radius
		if absf(x - (210.0 + sin(z * 0.006) * 36.0)) < 34.0 or (Vector2(x, z).length() < 185.0):
			continue
		_create_tree(Vector3(x, height_at(x, z), z), _rng.randf_range(0.78, 1.45))
	for i in range(80):
		var x := _rng.randf_range(-700.0, 700.0)
		var z := _rng.randf_range(-700.0, 700.0)
		if Vector2(x, z).length() < 170.0:
			continue
		var rock := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = _rng.randf_range(1.2, 3.8)
		sphere.height = sphere.radius * 1.55
		rock.mesh = sphere
		rock.position = Vector3(x, height_at(x, z) + sphere.radius * 0.36, z)
		rock.scale = Vector3(_rng.randf_range(0.8, 1.5), _rng.randf_range(0.7, 1.1), _rng.randf_range(0.8, 1.4))
		rock.material_override = _material(Color(0.36, 0.38, 0.36), 1.0)
		add_child(rock)
		var blocker := StaticBody3D.new()
		blocker.position = rock.position
		var shape := CollisionShape3D.new()
		var sphere_shape := SphereShape3D.new()
		sphere_shape.radius = sphere.radius * 0.85
		shape.shape = sphere_shape
		blocker.add_child(shape)
		add_child(blocker)

func _create_tree(pos: Vector3, scale_factor: float) -> void:
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.42 * scale_factor
	trunk_mesh.bottom_radius = 0.68 * scale_factor
	trunk_mesh.height = 5.6 * scale_factor
	trunk.mesh = trunk_mesh
	trunk.position = pos + Vector3(0, trunk_mesh.height * 0.5, 0)
	trunk.material_override = _material(Color(0.28, 0.22, 0.15), 1.0)
	add_child(trunk)
	var collision_body := StaticBody3D.new()
	collision_body.position = trunk.position
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.52 * scale_factor
	capsule.height = trunk_mesh.height
	collider.shape = capsule
	collision_body.add_child(collider)
	add_child(collision_body)
	for crown_index in range(3):
		var crown := MeshInstance3D.new()
		var foliage := SphereMesh.new()
		foliage.radius = 3.1 * scale_factor
		foliage.height = 5.2 * scale_factor
		crown.mesh = foliage
		crown.position = pos + Vector3(_rng.randf_range(-1.3, 1.3), 5.1 * scale_factor + crown_index * 1.0, _rng.randf_range(-1.0, 1.0))
		crown.scale = Vector3(1.0, 1.1, 1.0)
		crown.material_override = _material(Color(0.20 + _rng.randf_range(0.0, 0.08), 0.29 + _rng.randf_range(0.0, 0.1), 0.19), 1.0)
		add_child(crown)

func _create_loot() -> void:
	var loot_points := [Vector3(-10, 0, -1), Vector3(24, 0, -37), Vector3(-82, 0, 33), Vector3(-405, 0, 272), Vector3(-363, 0, 268), Vector3(535, 0, -422), Vector3(284, 0, -350), Vector3(-160, 0, 465), Vector3(632, 0, 158), Vector3(-584, 0, -385), Vector3(160, 0, -455), Vector3(44, 0, 400)]
	for i in range(loot_points.size()):
		var point: Vector3 = loot_points[i]
		var pickup := Area3D.new()
		pickup.set_script(PickupScript)
		pickup.kind = ["ammo", "health", "armor"][i % 3]
		pickup.amount = 45 if pickup.kind == "ammo" else 30
		pickup.position = Vector3(point.x, height_at(point.x, point.z) + 0.75, point.z)
		pickup.collision_layer = 4
		pickup.collision_mask = 0
		var glow := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.55
		mesh.bottom_radius = 0.72
		mesh.height = 0.75
		glow.mesh = mesh
		glow.material_override = _material({"ammo": Color(0.83, 0.66, 0.25), "health": Color(0.55, 0.74, 0.49), "armor": Color(0.33, 0.59, 0.72)}[pickup.kind], 0.65)
		pickup.add_child(glow)
		var area_shape := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 2.2
		area_shape.shape = sphere
		pickup.add_child(area_shape)
		add_child(pickup)

func _add_plane(object_name: String, position: Vector3, size: Vector2, material: Material) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = size
	var surface := MeshInstance3D.new()
	surface.name = object_name
	surface.mesh = plane
	surface.material_override = material
	surface.position = position
	add_child(surface)
	return surface

func _add_box(parent: Node3D, object_name: String, position: Vector3, size: Vector3, color: Color, collidable: bool, material: Material = null, rotation: Vector3 = Vector3.ZERO) -> Node3D:
	var holder := Node3D.new()
	holder.name = object_name
	holder.position = position
	holder.rotation = rotation
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = box_mesh
	mesh_instance.material_override = material if material != null else _material(color, 0.9)
	holder.add_child(mesh_instance)
	if collidable:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 3
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		shape.shape = box_shape
		body.add_child(shape)
		holder.add_child(body)
	parent.add_child(holder)
	return holder

func _add_label(text: String, position: Vector3, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = position
	label.font_size = 44
	label.pixel_size = 0.02
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = color
	add_child(label)

func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material
