# camera_follow.gd
extends Camera2D

@export var follow_speed: float = 4.0
@export var look_ahead: float = 40.0

var target: Node2D = null

func _ready() -> void:
	target = get_parent()

func _process(delta: float) -> void:
	if not target:
		return
	var desired = target.global_position
	if target.has_method("get") and "facing" in target:
		desired += target.facing * look_ahead
	global_position = global_position.lerp(desired, follow_speed * delta)
