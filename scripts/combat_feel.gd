# Hit-stop breve al conectar un golpe. El timer ignora time_scale
# para que el juego retome el ritmo y no se quede congelado.
extends Node

const DURATION := 0.08
const TIME_SCALE := 0.05

var _busy: bool = false

func hit_stop(duration: float = DURATION) -> void:
	if _busy:
		return
	_busy = true
	Engine.time_scale = TIME_SCALE
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_busy = false

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	_busy = false
