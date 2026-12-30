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

const HIT_FLASH := Color(2.2, 2.2, 2.2, 1)
const HIT_TINT := Color(1.8, 0.45, 0.45, 1)

var hp: float = 100.0
var can_attack: bool = true
var is_dodging: bool = false
var facing: Vector2 = Vector2.RIGHT
var invincible: bool = false
var _flash_id: int = 0

@onready var sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")
@onready var hitbox: Area2D = get_node_or_null("Hitbox")
@onready var ash: Node = get_node_or_null("AshBar")
@onready var visual: CanvasItem = get_node_or_null("Visual")

func _ready() -> void:
	add_to_group("player")
	hp = max_hp
	if hitbox:
		hitbox.owner_node = self
		if hitbox.has_signal("hit") and not hitbox.hit.is_connected(_on_hitbox_hit):
			hitbox.hit.connect(_on_hitbox_hit)
		if "damage" in hitbox:
			hitbox.damage = attack_damage
	# Animaciones por defecto (placeholder)
	if sprite and sprite.sprite_frames:
		if sprite.sprite_frames.has_animation("idle"):
			sprite.play("idle")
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
		if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("walk"):
			if sprite.animation != "walk":
				sprite.play("walk")
	else:
		if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("idle"):
			if sprite.animation != "idle":
				sprite.play("idle")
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
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("attack"):
		sprite.play("attack")
	if hitbox and hitbox.has_method("activate"):
		hitbox.activate()
	await get_tree().create_timer(0.35).timeout
	can_attack = true
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("idle"):
		sprite.play("idle")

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
	_flash_hit()
	if has_node("/root/CombatFeel"):
		CombatFeel.hit_stop()
	if hp <= 0:
		died.emit()
		print("Jugador derrotado")

func _flash_hit() -> void:
	_flash_id += 1
	var flash_id := _flash_id
	modulate = HIT_FLASH
	if visual:
		visual.modulate = HIT_FLASH
	await get_tree().create_timer(0.05, true, false, true).timeout
	if flash_id != _flash_id or not is_instance_valid(self):
		return
	modulate = HIT_TINT
	if visual:
		visual.modulate = HIT_TINT
	await get_tree().create_timer(0.1, true, false, true).timeout
	if flash_id != _flash_id or not is_instance_valid(self):
		return
	modulate = Color.WHITE
	if visual:
		visual.modulate = Color.WHITE
