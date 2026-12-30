extends CharacterBody2D

signal died

@export var max_hp: float = 120.0
@export var attack_damage: float = 12.0
@export var attack_range: float = 70.0
@export var attack_cooldown: float = 1.4

var hp: float = 120.0
var can_attack: bool = true
var player: Node2D = null

@onready var health_bar = $HealthBar
@onready var visual = $Visual

func _ready() -> void:
	hp = max_hp
	if health_bar:
		health_bar.max_value = max_hp
		health_bar.set_value(hp)
	player = get_tree().get_first_node_in_group("player")

func _physics_process(_delta: float) -> void:
	if not player or hp <= 0:
		return
	var dist = global_position.distance_to(player.global_position)
	if dist < attack_range and can_attack:
		_do_attack()
	elif dist < 280:
		var dir = (player.global_position - global_position).normalized()
		velocity = dir * 60
		move_and_slide()
	else:
		velocity = Vector2.ZERO

func _do_attack() -> void:
	can_attack = false
	if visual:
		visual.color = Color(1, 0.4, 0.3)
	if player and player.has_method("receive_hit"):
		player.receive_hit(attack_damage, global_position, 140)
	await get_tree().create_timer(0.25).timeout
	if visual:
		visual.color = Color(0.78, 0.2, 0.16)
	await get_tree().create_timer(attack_cooldown).timeout
	can_attack = true

func receive_hit(amount: float, from_pos: Vector2, knockback: float) -> void:
	hp = max(0, hp - amount)
	if health_bar:
		health_bar.set_value(hp)
	var dir = (global_position - from_pos).normalized()
	velocity = dir * knockback * 0.5
	if visual:
		visual.modulate = Color(2, 0.6, 0.6)
		await get_tree().create_timer(0.08).timeout
		visual.modulate = Color.WHITE
	print("Boss HP: ", hp)
	if hp <= 0:
		died.emit()
		print("¡Boss derrotado!")
		queue_free()
