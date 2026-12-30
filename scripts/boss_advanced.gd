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

@onready var visual = get_node_or_null("Visual")
@onready var sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")

func _ready() -> void:
	add_to_group("boss")
	hp = max_hp
	player = get_tree().get_first_node_in_group("player")
	_try_load_character_frames()
	_sync_fallback_visual()
	_play_anim("idle")
	hp_changed.emit(hp, max_hp)

func _physics_process(delta: float) -> void:
	if not player or hp <= 0:
		return
	attack_timer -= delta
	var dist = global_position.distance_to(player.global_position)
	
	match state:
		"idle":
			_play_anim("idle")
			if dist < 300:
				state = "chase"
		"chase":
			var dir = (player.global_position - global_position).normalized()
			velocity = dir * speed
			_face_dir(dir)
			_play_anim("walk")
			move_and_slide()
			if dist < 80 and attack_timer <= 0:
				state = "attack"
			elif dist > 400:
				state = "idle"
		"attack":
			velocity = Vector2.ZERO
			_face_dir((player.global_position - global_position).normalized())
			_play_anim("attack")
			_perform_attack()
			attack_timer = 1.6
			state = "recover"
		"recover":
			_play_anim("idle")
			if attack_timer <= 0:
				state = "chase"

func _perform_attack() -> void:
	_set_visual_tint(Color(1, 0.3, 0.2), Color(1.4, 0.45, 0.35))
	if player and player.has_method("receive_hit"):
		var dist = global_position.distance_to(player.global_position)
		if dist < 100:
			player.receive_hit(14, global_position, 160)
	await get_tree().create_timer(0.3).timeout
	_set_visual_tint(Color(0.8, 0.22, 0.16), Color.WHITE)

func receive_hit(amount: float, from_pos: Vector2, knockback: float) -> void:
	hp = max(0, hp - amount)
	hp_changed.emit(hp, max_hp)
	print("Boss HP: ", int(hp))
	var dir = (global_position - from_pos).normalized()
	velocity = dir * knockback * 0.6
	_flash_visual(Color(2, 0.5, 0.5))
	await get_tree().create_timer(0.1).timeout
	_flash_visual(Color.WHITE)
	if hp <= 0:
		died.emit()
		print("¡Boss derrotado!")
		queue_free()

func _try_load_character_frames() -> void:
	if sprite == null:
		return
	var path := "res://assets/characters/boss_frames.tres"
	if ResourceLoader.exists(path):
		var frames = load(path)
		if frames is SpriteFrames:
			sprite.sprite_frames = frames

func _sprite_has_texture() -> bool:
	if sprite == null or sprite.sprite_frames == null:
		return false
	for anim_name in sprite.sprite_frames.get_animation_names():
		var count := sprite.sprite_frames.get_frame_count(anim_name)
		for i in count:
			if sprite.sprite_frames.get_frame_texture(anim_name, i) != null:
				return true
	return false

func _sync_fallback_visual() -> void:
	if visual:
		visual.visible = not _sprite_has_texture()

func _play_anim(anim_name: String) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	if not sprite.sprite_frames.has_animation(anim_name):
		return
	if sprite.animation == anim_name and sprite.is_playing():
		return
	if sprite.sprite_frames.get_frame_count(anim_name) <= 0:
		sprite.animation = anim_name
		return
	sprite.play(anim_name)

func _face_dir(dir: Vector2) -> void:
	if sprite and dir.x != 0.0:
		sprite.flip_h = dir.x < 0.0

func _set_visual_tint(rect_color: Color, sprite_modulate: Color) -> void:
	if visual and visual.visible and "color" in visual:
		visual.color = rect_color
	if sprite:
		sprite.modulate = sprite_modulate

func _flash_visual(color: Color) -> void:
	if visual:
		visual.modulate = color
	if sprite:
		sprite.modulate = color
