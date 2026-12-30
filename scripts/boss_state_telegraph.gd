# boss_state_telegraph.gd
extends "res://scripts/fsm_state.gd"

var timer: float = 0.0

func enter() -> void:
	timer = 0.5
	owner.velocity = Vector2.ZERO
	if owner.visual:
		owner.visual.modulate = Color(1.5, 0.55, 0.3)

func physics_update(delta: float) -> void:
	timer -= delta
	if timer <= 0:
		fsm.change_state("attack")
