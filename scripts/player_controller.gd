extends CharacterBody2D

signal hit_landed
signal dodged
signal ash_changed(current: float, maximum: float)

@export var speed: float = 200.0
@export var attack_damage: float = 16.0
@export var attack_cooldown: float = 0.4

var can_attack: bool = true
var is_dodging: bool = false
var facing: Vector2 = Vector2.RIGHT
var invincible: bool = false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hitbox: Area2D = $Hitbox
@onready var ash: Node = $AshBar

func _ready() -> void:
	add_to_group("player")
	if hitbox:
		hitbox.owner_node = self
	# Animaciones por defecto (placeholder)
	if sprite and sprite.sprite_frames:
		if sprite.sprite_frames.has_animation("idle"):
			sprite.play("idle")

func _physics_process(_delta: float) -> void:
	if is_dodging:
		move_and_slide()
		return
	var dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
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

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("attack") and can_attack and not is_dodging:
		_attack()
	elif event.is_action_pressed("dodge") and not is_dodging:
		_dodge()

func _attack() -> void:
	can_attack = false
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("attack"):
		sprite.play("attack")
	if hitbox:
		hitbox.activate()
		hit_landed.emit()
	if ash:
		ash.add(10)
		ash_changed.emit(ash.current, ash.max_ash)
	await get_tree().create_timer(0.35).timeout
	can_attack = true
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("idle"):
		sprite.play("idle")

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
	if invincible:
		return
	var dir = (global_position - from_pos).normalized()
	velocity = dir * knockback
	modulate = Color(1.6, 0.5, 0.5)
	await get_tree().create_timer(0.1).timeout
	modulate = Color.WHITE
