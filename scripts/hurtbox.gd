# hurtbox.gd
# Hurtbox optimizada
extends Area2D

signal damaged(amount: float)

@export var enabled: bool = true

func _ready() -> void:
	monitoring = false
	monitorable = true
	collision_layer = 4
	collision_mask = 0

func set_enabled(value: bool) -> void:
	enabled = value
	monitorable = value

func receive_hit(amount: float, from_pos: Vector2, knockback: float) -> void:
	if not enabled:
		return
	damaged.emit(amount)
	var parent = get_parent()
	if parent and parent.has_method("receive_hit"):
		parent.receive_hit(amount, from_pos, knockback)
