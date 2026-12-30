extends Node2D

## Cómo abrir esta escena en Godot 4.3:
## 1. Abre el proyecto Cenizas Del Alba.
## 2. En el FileSystem, abre res://scenes/valle_del_alba.tscn
## 3. Pulsa Play Scene (F6). No hace falta cambiar la escena principal.
## WASD o flechas mueven al caminante. La cámara lo sigue.
## El camino y el claro de las ruinas se caminan. Ruinas, rocas, árbol grande y bordes chocan.


func _ready() -> void:
	print("Valle del Alba — abre res://scenes/valle_del_alba.tscn y pulsa F6.")
	print("WASD o flechas para caminar.")
