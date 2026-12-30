# boss_advanced.gd
extends CharacterBody2D

signal died
signal hp_changed(current: float, maximum: float)

@export var max_hp: float = 150.0
@export var speed: float = 70.0
@export var display_name: String = "Quetzalcoatl Ancestral"

var hp: float = 150.0
var state: String = "idle"
var player: Node2D = null
var attack_timer: float = 0.0
var facing: Vector2 = Vector2.LEFT

@onready var visual = get_node_or_null("Visual")
@onready var directional: Node2D = get_node_or_null("DirectionalSprite")

func _ready() -> void:
	add_to_group("boss")
	hp = max_hp
	player = get_tree().get_first_node_in_group("player")
	_face_player()
	_apply_pose("idle")
	hp_changed.emit(hp, max_hp)

func _physics_process(delta: float) -> void:
	if not player or hp <= 0:
		return
	attack_timer -= delta
	var dist = global_position.distance_to(player.global_position)
	
	match state:
		"idle":
			_face_player()
			_apply_pose("idle")
			if dist < 300:
				state = "chase"
		"chase":
			var dir = (player.global_position - global_position).normalized()
			facing = dir
			if directional and directional.has_method("set_facing"):
				directional.set_facing(facing)
			_apply_pose("walk")
			velocity = dir * speed
			move_and_slide()
			if dist < 80 and attack_timer <= 0:
				state = "attack"
			elif dist > 400:
				state = "idle"
		"attack":
			velocity = Vector2.ZERO
			_face_player()
			_apply_pose("attack")
			_perform_attack()
			attack_timer = 1.6
			state = "recover"
		"recover":
			_face_player()
			if directional and directional.has_method("is_attack_playing") and directional.is_attack_playing():
				_apply_pose("attack")
			else:
				_apply_pose("idle")
			if attack_timer <= 0:
				state = "chase"

func _perform_attack() -> void:
	_set_visual_color(Color(1, 0.3, 0.2))
	if player and player.has_method("receive_hit"):
		var dist = global_position.distance_to(player.global_position)
		if dist < 100:
			player.receive_hit(14, global_position, 160)
	await get_tree().create_timer(0.3).timeout
	if visual and "color" in visual:
		visual.color = Color(0.8, 0.22, 0.16)
	elif directional:
		directional.modulate = Color.WHITE

func receive_hit(amount: float, from_pos: Vector2, knockback: float) -> void:
	hp = max(0, hp - amount)
	hp_changed.emit(hp, max_hp)
	print("Boss HP: ", int(hp))
	var dir = (global_position - from_pos).normalized()
	velocity = dir * knockback * 0.6
	_set_visual_modulate(Color(2, 0.5, 0.5))
	await get_tree().create_timer(0.1).timeout
	_set_visual_modulate(Color.WHITE)
	if hp <= 0:
		died.emit()
		print("¡Boss derrotado!")
		queue_free()

func _face_player() -> void:
	if not player:
		return
	var to_player := player.global_position - global_position
	if to_player.length_squared() < 0.0001:
		return
	facing = to_player.normalized()
	if directional and directional.has_method("set_facing"):
		directional.set_facing(facing)

func _apply_pose(pose: String) -> void:
	if directional and directional.has_method("set_pose"):
		directional.set_pose(pose)

func _set_visual_color(color: Color) -> void:
	if visual and "color" in visual:
		visual.color = color
	elif directional:
		directional.modulate = color

func _set_visual_modulate(color: Color) -> void:
	if visual:
		visual.modulate = color
	if directional:
		directional.modulate = color
