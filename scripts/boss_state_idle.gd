# boss_state_idle.gd
extends "res://scripts/fsm_state.gd"

func enter() -> void:
	owner.velocity = Vector2.ZERO

func physics_update(_delta: float) -> void:
	if owner.player and owner.global_position.distance_to(owner.player.global_position) < 350:
		fsm.change_state("chase")
