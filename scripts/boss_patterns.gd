# boss_patterns.gd
extends CharacterBody2D

signal died

@export var max_hp: float = 180.0
@export var speed: float = 65.0

var hp: float = 180.0
var state: String = "idle"
var player: Node2D = null
var cooldown: float = 0.0
var pattern_index: int = 0

@onready var visual = $Visual

func _ready() -> void:
	hp = max_hp
	player = get_tree().get_first_node_in_group("player")

func _physics_process(delta: float) -> void:
	if not player or hp <= 0:
		return
	cooldown -= delta
	var dist = global_position.distance_to(player.global_position)
	
	match state:
		"idle":
			if dist < 320:
				state = "decide"
		"decide":
			if cooldown <= 0:
				_choose_pattern(dist)
		"chase":
			var dir = (player.global_position - global_position).normalized()
			velocity = dir * speed
			move_and_slide()
			if dist < 90:
				state = "decide"
		"recover":
			velocity = velocity.lerp(Vector2.ZERO, 4 * delta)
			move_and_slide()
			if cooldown <= 0:
				state = "decide"

func _choose_pattern(dist: float) -> void:
	pattern_index = (pattern_index + 1) % 3
	match pattern_index:
		0:
			if dist < 110:
				_slash()
			else:
				state = "chase"
		1:
			_charge()
		2:
			_area_slam()

func _slash() -> void:
	state = "attack"
	cooldown = 1.4
	if visual:
		visual.color = Color(1, 0.35, 0.25)
	await get_tree().create_timer(0.18).timeout
	if player and global_position.distance_to(player.global_position) < 100:
		if player.has_method("receive_hit"):
			player.receive_hit(16, global_position, 140)
	if visual:
		visual.color = Color(0.8, 0.22, 0.16)
	state = "recover"

func _charge() -> void:
	state = "attack"
	cooldown = 1.8
	if not player:
		return
	var dir = (player.global_position - global_position).normalized()
	if visual:
		visual.color = Color(1, 0.5, 0.2)
	velocity = dir * 280
	await get_tree().create_timer(0.45).timeout
	velocity = Vector2.ZERO
	if visual:
		visual.color = Color(0.8, 0.22, 0.16)
	state = "recover"

func _area_slam() -> void:
	state = "attack"
	cooldown = 2.0
	if visual:
		visual.scale = Vector2(1.3, 1.3)
		visual.color = Color(1, 0.25, 0.15)
	await get_tree().create_timer(0.35).timeout
	if player and global_position.distance_to(player.global_position) < 130:
		if player.has_method("receive_hit"):
			player.receive_hit(12, global_position, 200)
	if visual:
		visual.scale = Vector2.ONE
		visual.color = Color(0.8, 0.22, 0.16)
	state = "recover"

func receive_hit(amount: float, from_pos: Vector2, knockback: float) -> void:
	hp = max(0, hp - amount)
	print("Boss HP: ", int(hp))
	velocity = (global_position - from_pos).normalized() * knockback * 0.5
	if visual:
		visual.modulate = Color(2.2, 0.4, 0.4)
		await get_tree().create_timer(0.08).timeout
		visual.modulate = Color.WHITE
	if hp <= 0:
		died.emit()
		print("¡Boss derrotado!")
		queue_free()
