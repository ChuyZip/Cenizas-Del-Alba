# ash_bar.gd
extends Node

signal changed(current: float, maximum: float)

@export var max_ash: float = 100.0
var current: float = 0.0

func add(amount: float) -> void:
	current = min(max_ash, current + amount)
	changed.emit(current, max_ash)

func spend(amount: float) -> bool:
	if current < amount:
		return false
	current -= amount
	changed.emit(current, max_ash)
	return true

func get_percent() -> float:
	return current / max_ash if max_ash > 0 else 0.0
