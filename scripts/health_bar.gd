# health_bar.gd
extends Node2D

@export var max_value: float = 100.0
@export var bar_width: float = 40.0
@export var bar_height: float = 5.0
@export var offset: Vector2 = Vector2(0, -36)

var current: float = 100.0

func _ready() -> void:
	current = max_value

func set_value(value: float) -> void:
	current = clamp(value, 0, max_value)
	queue_redraw()

func _draw() -> void:
	var pos = offset - Vector2(bar_width * 0.5, 0)
	draw_rect(Rect2(pos, Vector2(bar_width, bar_height)), Color(0.15, 0.15, 0.15))
	var fill = bar_width * (current / max_value)
	var col = Color(0.85, 0.2, 0.2) if current / max_value < 0.3 else Color(0.3, 0.8, 0.3)
	draw_rect(Rect2(pos, Vector2(fill, bar_height)), col)
