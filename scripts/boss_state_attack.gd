# boss_state_attack.gd
extends "res://scripts/fsm_state.gd"

var timer: float = 0.0

func enter() -> void:
	timer = 0.2

func physics_update(delta: float) -> void:
	timer -= delta
	if timer <= 0:
		if owner.player and owner.global_position.distance_to(owner.player.global_position) < 115:
			if owner.player.has_method("receive_hit"):
				owner.player.receive_hit(16, owner.global_position, 150)
		fsm.change_state("recover")
