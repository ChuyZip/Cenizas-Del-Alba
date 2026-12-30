# audio_simple.gd
extends Node

var hit_sound: AudioStream
var dodge_sound: AudioStream

func _ready() -> void:
	# Sonidos generados simples (puedes reemplazarlos por archivos reales)
	hit_sound = _make_beep(440, 0.08)
	dodge_sound = _make_beep(220, 0.12)

func play_hit() -> void:
	_play(hit_sound)

func play_dodge() -> void:
	_play(dodge_sound)

func _play(stream: AudioStream) -> void:
	var p = AudioStreamPlayer.new()
	p.stream = stream
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

func _make_beep(freq: float, duration: float) -> AudioStream:
	var gen = AudioStreamGenerator.new()
	gen.mix_rate = 22050
	gen.buffer_length = duration
	return gen
