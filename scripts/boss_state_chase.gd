# boss_state_chase.gd
extends "res://scripts/fsm_state.gd"

func physics_update(delta: float) -> void:
	if not owner.player:
		return
	var dist = owner.global_position.distance_to(owner.player.global_position)
	var dir = (owner.player.global_position - owner.global_position).normalized()
	owner.velocity = dir * owner.move_speed
	owner.move_and_slide()
	if dist < 100:
		fsm.change_state("telegraph")
	elif dist > 480:
		fsm.change_state("idle")
