extends CharacterBody2D

## Caminante de prueba del Valle del Alba.
## WASD o flechas. No usa el paperdoll ni las animaciones del jugador.

@export var speed: float = 220.0

var facing: Vector2 = Vector2.DOWN


func _physics_process(_delta: float) -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir == Vector2.ZERO:
		dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = dir * speed
	if dir != Vector2.ZERO:
		facing = dir.normalized()
	move_and_slide()
