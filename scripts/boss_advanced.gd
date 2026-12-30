# boss_advanced.gd
extends CharacterBody2D

signal died
signal hp_changed(current: float, maximum: float)

@export var max_hp: float = 150.0
@export var speed: float = 70.0
@export var telegraph_duration: float = 0.5
@export var recover_duration: float = 1.1
@export var attack_damage: float = 14.0
@export var attack_range: float = 100.0

const BASE_COLOR := Color(0.8, 0.22, 0.16, 1)
const TELEGRAPH_COLOR := Color(1.0, 0.86, 0.22, 1)
const ATTACK_COLOR := Color(1.0, 0.28, 0.18, 1)
const HIT_FLASH := Color(2.2, 2.2, 2.2, 1)
const HIT_TINT := Color(2.0, 0.45, 0.45, 1)

var hp: float = 150.0
var state: String = "idle"
var player: Node2D = null
var attack_timer: float = 0.0
var _flash_id: int = 0

@onready var visual = $Visual

func _ready() -> void:
	add_to_group("boss")
	hp = max_hp
	player = get_tree().get_first_node_in_group("player")
	hp_changed.emit(hp, max_hp)
	_reset_visual()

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
				_begin_telegraph()
			elif dist > 400:
				state = "idle"
		"telegraph":
			velocity = velocity.lerp(Vector2.ZERO, 10.0 * delta)
			move_and_slide()
			if attack_timer <= 0.0:
				_perform_attack()
		"recover":
			velocity = velocity.lerp(Vector2.ZERO, 8.0 * delta)
			move_and_slide()
			if attack_timer <= 0.0:
				_reset_visual()
				state = "chase"

func _begin_telegraph() -> void:
	state = "telegraph"
	attack_timer = telegraph_duration
	velocity = Vector2.ZERO
	if visual:
		visual.color = TELEGRAPH_COLOR
		visual.scale = Vector2(1.18, 1.18)

func _perform_attack() -> void:
	state = "recover"
	attack_timer = recover_duration
	if visual:
		visual.color = ATTACK_COLOR
		visual.scale = Vector2.ONE
	if player and player.has_method("receive_hit"):
		var dist = global_position.distance_to(player.global_position)
		if dist < attack_range:
			player.receive_hit(attack_damage, global_position, 160)

func receive_hit(amount: float, from_pos: Vector2, knockback: float) -> void:
	if hp <= 0:
		return
	hp = max(0, hp - amount)
	hp_changed.emit(hp, max_hp)
	print("Boss HP: ", int(hp))
	var dir = (global_position - from_pos).normalized()
	velocity = dir * knockback * 0.6
	_flash_hit()
	if has_node("/root/CombatFeel"):
		CombatFeel.hit_stop()
	if hp <= 0:
		died.emit()
		print("¡Boss derrotado!")
		queue_free()

func _flash_hit() -> void:
	_flash_id += 1
	var flash_id := _flash_id
	if visual:
		visual.modulate = HIT_FLASH
	await get_tree().create_timer(0.05, true, false, true).timeout
	if flash_id != _flash_id or not is_instance_valid(self):
		return
	if visual:
		visual.modulate = HIT_TINT
	await get_tree().create_timer(0.1, true, false, true).timeout
	if flash_id != _flash_id or not is_instance_valid(self):
		return
	if visual:
		visual.modulate = Color.WHITE

func _reset_visual() -> void:
	if visual:
		visual.color = BASE_COLOR
		visual.scale = Vector2.ONE
		if _flash_id == 0:
			visual.modulate = Color.WHITE
