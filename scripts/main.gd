extends Node3D

const PLAYER_SCENE = preload("res://scenes/player.tscn")
const WORLD_SCRIPT = preload("res://scripts/world.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
const ZONE_SCRIPT = preload("res://scripts/zone_controller.gd")
const HUD_SCRIPT = preload("res://scripts/hud.gd")
const BOT_COUNT := 12

var _player: Node3D
var _zone: Node3D
var _hud: CanvasLayer
var _remaining_enemies := BOT_COUNT
var _match_ended := false

func _ready() -> void:
	_build_atmosphere()
	var world: Node3D = WORLD_SCRIPT.new()
	world.name = "DryCreekWorld"
	add_child(world)
	var layout: Dictionary = world.call("generate_world")
	_player = PLAYER_SCENE.instantiate()
	_player.name = "Player"
	add_child(_player)
	_player.global_position = layout["player_spawn"]
	_player.add_to_group("player")
	_player.connect("player_died", _on_player_died)
	_spawn_enemies(layout["enemy_spawns"])
	_zone = ZONE_SCRIPT.new()
	_zone.name = "SafeZoneController"
	add_child(_zone)
	_zone.call("configure", _player, world)
	_hud = HUD_SCRIPT.new()
	_hud.name = "BattleHUD"
	add_child(_hud)
	_hud.call("configure", _player, _zone, _remaining_enemies)

func _process(_delta: float) -> void:
	if _match_ended:
		return
	if _remaining_enemies <= 0 and is_instance_valid(_player) and not bool(_player.get("is_dead")):
		_match_ended = true
		_hud.call("show_match_end", "AREA SECURED  •  VICTORY")

func _spawn_enemies(spawn_points: Array) -> void:
	for i in range(mini(BOT_COUNT, spawn_points.size())):
		var enemy: CharacterBody3D = ENEMY_SCRIPT.new()
		enemy.name = "Rival_%02d" % (i + 1)
		add_child(enemy)
		enemy.global_position = spawn_points[i]
		enemy.connect("died", _on_enemy_died)

func _on_enemy_died(_enemy: Node3D) -> void:
	_remaining_enemies = maxi(0, _remaining_enemies - 1)
	if is_instance_valid(_hud):
		_hud.call("set_enemies_remaining", _remaining_enemies)

func _on_player_died() -> void:
	if _match_ended:
		return
	_match_ended = true
	_hud.call("show_match_end", "ELIMINATED  •  Match over")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _build_atmosphere() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.18, 0.31, 0.43)
	sky_material.sky_horizon_color = Color(0.66, 0.70, 0.67)
	sky_material.ground_bottom_color = Color(0.18, 0.22, 0.19)
	sky_material.ground_horizon_color = Color(0.60, 0.63, 0.58)
	sky_material.sun_angle_max = 18.0
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.59, 0.65, 0.70)
	environment.ambient_light_energy = 0.62
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.61, 0.67, 0.66)
	environment.fog_density = 0.00034
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)
	var sun := DirectionalLight3D.new()
	sun.name = "CaliforniaAfternoonSun"
	sun.rotation = Vector3(deg_to_rad(-48.0), deg_to_rad(-32.0), deg_to_rad(8.0))
	sun.light_color = Color(1.0, 0.88, 0.69)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 260.0
	add_child(sun)
