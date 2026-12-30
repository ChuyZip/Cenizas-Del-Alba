# boss_advanced.gd
extends CharacterBody2D

signal died
signal hp_changed(current: float, maximum: float)

@export var max_hp: float = 150.0
@export var speed: float = 70.0

var hp: float = 150.0
var state: String = "idle"
var player: Node2D = null
var attack_timer: float = 0.0

@onready var visual = $Visual

func _ready() -> void:
	add_to_group("boss")
	hp = max_hp
	player = get_tree().get_first_node_in_group("player")
	hp_changed.emit(hp, max_hp)

func _physics_process(delta: float) -> void:
	if not player or hp <= 0:
		return
	attack_timer -= delta
	var dist = global_position.distance_to(player.global_position)
	
	match state:
		"idle":
			if dist < 300:
				state = "chase"
		"chase":
			var dir = (player.global_position - global_position).normalized()
			velocity = dir * speed
			move_and_slide()
			if dist < 80 and attack_timer <= 0:
				state = "attack"
			elif dist > 400:
				state = "idle"
		"attack":
			velocity = Vector2.ZERO
			_perform_attack()
			attack_timer = 1.6
			state = "recover"
		"recover":
			if attack_timer <= 0:
				state = "chase"

func _perform_attack() -> void:
	if visual:
		visual.color = Color(1, 0.3, 0.2)
	if player and player.has_method("receive_hit"):
		var dist = global_position.distance_to(player.global_position)
		if dist < 100:
			player.receive_hit(14, global_position, 160)
	await get_tree().create_timer(0.3).timeout
	if visual:
		visual.color = Color(0.8, 0.22, 0.16)

func receive_hit(amount: float, from_pos: Vector2, knockback: float) -> void:
	hp = max(0, hp - amount)
	hp_changed.emit(hp, max_hp)
	print("Boss HP: ", int(hp))
	var dir = (global_position - from_pos).normalized()
	velocity = dir * knockback * 0.6
	if visual:
		visual.modulate = Color(2, 0.5, 0.5)
		await get_tree().create_timer(0.1).timeout
		visual.modulate = Color.WHITE
	if hp <= 0:
		died.emit()
		print("¡Boss derrotado!")
		queue_free()
