extends CharacterBody2D

signal hit_landed
signal dodged
signal ash_changed(current: float, maximum: float)
signal hp_changed(current: float, maximum: float)
signal died

@export var speed: float = 200.0
@export var attack_damage: float = 16.0
@export var attack_cooldown: float = 0.4
@export var max_hp: float = 100.0

var hp: float = 100.0
var can_attack: bool = true
var is_dodging: bool = false
var facing: Vector2 = Vector2.RIGHT
var invincible: bool = false

@onready var sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")
@onready var hitbox: Area2D = get_node_or_null("Hitbox")
@onready var ash: Node = get_node_or_null("AshBar")
@onready var fallback_visual: CanvasItem = get_node_or_null("Visual")

func _ready() -> void:
	add_to_group("player")
	hp = max_hp
	if hitbox:
		hitbox.owner_node = self
		if hitbox.has_signal("hit") and not hitbox.hit.is_connected(_on_hitbox_hit):
			hitbox.hit.connect(_on_hitbox_hit)
		if "damage" in hitbox:
			hitbox.damage = attack_damage
	_try_load_character_frames()
	_sync_fallback_visual()
	# Animaciones por defecto (placeholder o frames vacíos)
	_play_anim("idle")
	hp_changed.emit(hp, max_hp)

func _physics_process(_delta: float) -> void:
	if hp <= 0:
		velocity = Vector2.ZERO
		return
	if is_dodging:
		move_and_slide()
		return
	var dir = _read_move_dir()
	velocity = dir * speed
	if dir != Vector2.ZERO:
		facing = dir.normalized()
		if sprite:
			sprite.flip_h = facing.x < 0
		if hitbox:
			hitbox.position = facing * 26
		if sprite and sprite.animation != "walk":
			_play_anim("walk")
	else:
		if sprite and sprite.animation != "idle":
			_play_anim("idle")
	move_and_slide()

func _read_move_dir() -> Vector2:
	var dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir == Vector2.ZERO:
		dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	return dir

func _unhandled_input(event: InputEvent) -> void:
	if hp <= 0:
		return
	if event.is_action_pressed("attack") and can_attack and not is_dodging:
		_attack()
	elif event.is_action_pressed("dodge") and not is_dodging:
		_dodge()

func _attack() -> void:
	can_attack = false
	_play_anim("attack")
	if hitbox and hitbox.has_method("activate"):
		hitbox.activate()
	await get_tree().create_timer(0.35).timeout
	can_attack = true
	_play_anim("idle")

func _on_hitbox_hit(_target: Node) -> void:
	hit_landed.emit()
	if ash:
		ash.add(10)
		ash_changed.emit(ash.current, ash.max_ash)

func _dodge() -> void:
	is_dodging = true
	invincible = true
	dodged.emit()
	if ash:
		ash.add(14)
		ash_changed.emit(ash.current, ash.max_ash)
	var dir = facing if facing != Vector2.ZERO else Vector2.RIGHT
	velocity = dir * speed * 2.8
	modulate.a = 0.5
	await get_tree().create_timer(0.18).timeout
	velocity = Vector2.ZERO
	modulate.a = 1.0
	invincible = false
	is_dodging = false

func receive_hit(amount: float, from_pos: Vector2, knockback: float) -> void:
	if invincible or hp <= 0:
		return
	hp = max(0.0, hp - amount)
	hp_changed.emit(hp, max_hp)
	print("Player HP: ", int(hp))
	var dir = (global_position - from_pos).normalized()
	velocity = dir * knockback
	modulate = Color(1.6, 0.5, 0.5)
	await get_tree().create_timer(0.1).timeout
	modulate = Color.WHITE
	if hp <= 0:
		died.emit()
		print("Jugador derrotado")

func _try_load_character_frames() -> void:
	# Cuando existan recortes reales, el editor puede asignarlos aquí.
	if sprite == null:
		return
	var path := "res://assets/characters/player_frames.tres"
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
	if fallback_visual:
		fallback_visual.visible = not _sprite_has_texture()

func _play_anim(anim_name: String) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	if not sprite.sprite_frames.has_animation(anim_name):
		return
	if sprite.sprite_frames.get_frame_count(anim_name) <= 0:
		sprite.animation = anim_name
		return
	sprite.play(anim_name)
