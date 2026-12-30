# boss_state_phase2.gd
extends "res://scripts/fsm_state.gd"

var timer: float = 0.0

func enter() -> void:
	timer = 0.0
	print("¡Segunda fase!")
	if owner.visual:
		owner.visual.color = Color(1, 0.35, 0.2)
		owner.visual.scale = Vector2(1.15, 1.15)
	owner.move_speed *= 1.4

func physics_update(delta: float) -> void:
	timer += delta
	if not owner.player:
		return
	var dist = owner.global_position.distance_to(owner.player.global_position)
	var dir = (owner.player.global_position - owner.global_position).normalized()
	owner.velocity = dir * owner.move_speed
	owner.move_and_slide()
	
	# Ataques más frecuentes
	if timer > 1.1 and dist < 120:
		timer = 0.0
		if owner.player.has_method("receive_hit"):
			owner.player.receive_hit(18, owner.global_position, 170)
		if owner.visual:
			owner.visual.modulate = Color(1.8, 0.4, 0.3)
			await owner.get_tree().create_timer(0.1).timeout
			if owner.visual:
				owner.visual.modulate = Color.WHITE
