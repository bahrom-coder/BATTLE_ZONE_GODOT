extends Area3D
class_name BZPickup

@export_enum("ammo", "health", "armor") var kind := "ammo"
@export var amount := 30

func _ready() -> void:
	add_to_group("loot")
	monitoring = false

func interact(player: Node) -> void:
	if not is_instance_valid(player):
		return
	match kind:
		"ammo":
			if player.has_method("add_ammo"):
				player.add_ammo(amount)
		"health":
			if player.has_method("heal"):
				player.heal(amount)
		"armor":
			if player.has_method("add_armor"):
				player.add_armor(amount)
	queue_free()
