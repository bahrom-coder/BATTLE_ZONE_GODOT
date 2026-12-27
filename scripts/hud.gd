extends CanvasLayer
class_name BZHUD

var player: Node3D
var zone_controller: Node3D
var enemies_remaining := 0
var _root: Control
var _health_bar: ProgressBar
var _armor_bar: ProgressBar
var _stamina_bar: ProgressBar
var _ammo_label: Label
var _weapon_label: Label
var _status_label: Label
var _enemy_label: Label
var _center_notice: Label

func _ready() -> void:
	_build_interface()

func configure(owner: Node3D, zone: Node3D, enemy_count: int) -> void:
	player = owner
	zone_controller = zone
	enemies_remaining = enemy_count
	_refresh()

func set_enemies_remaining(amount: int) -> void:
	enemies_remaining = maxi(0, amount)
	_refresh()

func show_match_end(message: String) -> void:
	_center_notice.text = message
	_center_notice.visible = true

func _process(_delta: float) -> void:
	_refresh()

func _build_interface() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var left_panel := ColorRect.new()
	left_panel.color = Color(0.035, 0.045, 0.047, 0.78)
	left_panel.position = Vector2(28, 734)
	left_panel.size = Vector2(340, 137)
	_root.add_child(left_panel)
	_add_label("BATTLE ZONE  /  DRY CREEK", 15, Color(0.88, 0.76, 0.49), Vector2(44, 744), Vector2(290, 22))
	_add_label("HEALTH", 12, Color(0.77, 0.81, 0.78), Vector2(44, 775), Vector2(70, 18))
	_health_bar = _add_bar(Vector2(112, 775), Vector2(240, 16), Color(0.66, 0.25, 0.20))
	_add_label("ARMOR", 12, Color(0.77, 0.81, 0.78), Vector2(44, 800), Vector2(70, 18))
	_armor_bar = _add_bar(Vector2(112, 800), Vector2(240, 13), Color(0.24, 0.52, 0.68))
	_add_label("STAMINA", 12, Color(0.77, 0.81, 0.78), Vector2(44, 824), Vector2(70, 18))
	_stamina_bar = _add_bar(Vector2(112, 824), Vector2(240, 13), Color(0.68, 0.62, 0.30))
	_status_label = _add_label("Zone closes in 00:35", 18, Color(0.91, 0.94, 0.89), Vector2(0, 32), Vector2(460, 34))
	_status_label.anchor_left = 0.5
	_status_label.anchor_right = 0.5
	_status_label.position.x = -230
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_enemy_label = _add_label("12 HOSTILES", 16, Color(0.91, 0.67, 0.53), Vector2(1380, 34), Vector2(180, 28))
	_enemy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_weapon_label = _add_label("M4A1-S", 20, Color(0.92, 0.88, 0.75), Vector2(1320, 784), Vector2(230, 28))
	_weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ammo_label = _add_label("30 / 120", 26, Color(0.94, 0.94, 0.87), Vector2(1290, 817), Vector2(260, 42))
	_ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_add_label("WASD Move   SHIFT Sprint   C Crouch   SPACE Jump\nV View   RMB Aim   LMB Fire   R Reload   E Loot   Wheel Weapon", 13, Color(0.80, 0.84, 0.81), Vector2(28, 28), Vector2(545, 52))
	for offset in [Vector2(-1, -8), Vector2(-1, 4)]:
		var line := ColorRect.new()
		line.color = Color(0.96, 0.94, 0.81, 0.92)
		line.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		line.position = offset
		line.size = Vector2(2, 5)
		_root.add_child(line)
	var center_line := ColorRect.new()
	center_line.color = Color(0.96, 0.94, 0.81, 0.92)
	center_line.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	center_line.position = Vector2(4, -1)
	center_line.size = Vector2(5, 2)
	_root.add_child(center_line)
	var center_line_left := ColorRect.new()
	center_line_left.color = Color(0.96, 0.94, 0.81, 0.92)
	center_line_left.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	center_line_left.position = Vector2(-9, -1)
	center_line_left.size = Vector2(5, 2)
	_root.add_child(center_line_left)
	_center_notice = _add_label("", 34, Color(0.95, 0.78, 0.43), Vector2(0, 380), Vector2(650, 90))
	_center_notice.anchor_left = 0.5
	_center_notice.anchor_right = 0.5
	_center_notice.position.x = -325
	_center_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center_notice.visible = false

func _add_label(text: String, size: int, color: Color, position: Vector2, dimensions: Vector2) -> Label:
	var label := Label.new()
	label.text = text
	label.position = position
	label.size = dimensions
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	_root.add_child(label)
	return label

func _add_bar(position: Vector2, dimensions: Vector2, fill_color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = position
	bar.size = dimensions
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.show_percentage = false
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.12, 0.14, 0.14, 0.95)
	bar.add_theme_stylebox_override("background", background)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	bar.add_theme_stylebox_override("fill", fill)
	_root.add_child(bar)
	return bar

func _refresh() -> void:
	if not is_instance_valid(_root):
		return
	if is_instance_valid(player):
		_health_bar.value = float(player.get("health"))
		_armor_bar.value = float(player.get("armor"))
		_stamina_bar.value = float(player.get("stamina"))
		var weapons: Node = player.get_node_or_null("WeaponSystem")
		if is_instance_valid(weapons):
			_weapon_label.text = str(weapons.get_current_name()).to_upper().replace("_", "-")
			_ammo_label.text = "%d  /  %d%s" % [int(weapons.magazine), int(weapons.reserve), "  RELOADING" if weapons.reloading else ""]
	if is_instance_valid(zone_controller):
		_status_label.text = str(zone_controller.get_status())
	_enemy_label.text = "%d HOSTILES" % enemies_remaining
