# fsm_state.gd
# Clase base para estados
class_name FSMState
extends RefCounted

var fsm: Node = null
var owner: Node = null

func enter() -> void:
	pass

func exit() -> void:
	pass

func update(delta: float) -> void:
	pass

func physics_update(delta: float) -> void:
	pass
