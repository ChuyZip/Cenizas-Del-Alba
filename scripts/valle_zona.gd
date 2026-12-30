extends Node2D

## Valle del Alba jugable sobre el concepto pintado.
## El suelo visible es la pintura, no el tileset de hierba y tierra.

const ESCALA := 2.0
const CELDA := 4
const MAPA_ANCHO := 1792
const MAPA_ALTO := 1008
const SPAWN := Vector2(360, 300)
const JEFE := Vector2(1300, 478)

@onready var suelo: Sprite2D = $Suelo
@onready var frente: Sprite2D = $Mundo/Frente
@onready var colisiones: Node2D = $Colisiones
@onready var jugador: CharacterBody2D = $Mundo/Player
@onready var jefe: CharacterBody2D = $Mundo/Boss

var _mascara: Image


func _ready() -> void:
	_preparar_suelo()
	_mascara = _cargar_mascara()
	_construir_colisiones()
	_colocar_actores()
	_limitar_camara()
	if _quiere_captura():
		_capturar.call_deferred()
	elif _quiere_prueba():
		_probar_juego.call_deferred()


func _preparar_suelo() -> void:
	suelo.centered = false
	suelo.scale = Vector2(ESCALA, ESCALA)
	suelo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	suelo.z_index = -20
	frente.centered = false
	frente.position = Vector2(0, 888.0 * ESCALA)
	frente.scale = Vector2(ESCALA, ESCALA)
	frente.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	frente.z_index = 0


func _cargar_mascara() -> Image:
	var textura: Texture2D = load("res://assets/valle/caminable.png")
	var imagen := textura.get_image()
	if imagen.is_compressed():
		imagen.decompress()
	imagen.convert(Image.FORMAT_L8)
	return imagen


func _celda_solida(cx: int, cy: int) -> bool:
	var x0 := cx * CELDA
	var y0 := cy * CELDA
	var x1 := mini(x0 + CELDA, _mascara.get_width())
	var y1 := mini(y0 + CELDA, _mascara.get_height())
	for y in range(y0, y1):
		for x in range(x0, x1):
			if _mascara.get_pixel(x, y).r < 0.5:
				return true
	return false


func _construir_colisiones() -> void:
	var columnas := int(ceil(float(MAPA_ANCHO) / float(CELDA)))
	var filas := int(ceil(float(MAPA_ALTO) / float(CELDA)))
	var solido: Array = []
	solido.resize(filas)
	for y in range(filas):
		var fila: Array = []
		fila.resize(columnas)
		for x in range(columnas):
			fila[x] = _celda_solida(x, y)
		solido[y] = fila

	var usado: Array = []
	usado.resize(filas)
	for y in range(filas):
		var fila_uso: Array = []
		fila_uso.resize(columnas)
		for x in range(columnas):
			fila_uso[x] = false
		usado[y] = fila_uso

	var cuerpo := StaticBody2D.new()
	cuerpo.name = "Terreno"
	cuerpo.collision_layer = 1
	cuerpo.collision_mask = 0
	colisiones.add_child(cuerpo)

	var piezas := 0
	for y in range(filas):
		for x in range(columnas):
			if usado[y][x] or not solido[y][x]:
				continue
			var ancho := 1
			while x + ancho < columnas and solido[y][x + ancho] and not usado[y][x + ancho]:
				ancho += 1
			var alto := 1
			var crece := true
			while y + alto < filas and crece:
				for dx in range(ancho):
					if not solido[y + alto][x + dx] or usado[y + alto][x + dx]:
						crece = false
						break
				if crece:
					alto += 1
			for dy in range(alto):
				for dx in range(ancho):
					usado[y + dy][x + dx] = true
			var forma := RectangleShape2D.new()
			forma.size = Vector2(ancho * CELDA * ESCALA, alto * CELDA * ESCALA)
			var nodo := CollisionShape2D.new()
			nodo.shape = forma
			nodo.position = Vector2(
				(x * CELDA + ancho * CELDA * 0.5) * ESCALA,
				(y * CELDA + alto * CELDA * 0.5) * ESCALA
			)
			cuerpo.add_child(nodo)
			piezas += 1
	print("Valle colisiones: ", piezas)


func _colocar_actores() -> void:
	jugador.position = SPAWN * ESCALA
	jefe.position = JEFE * ESCALA
	jugador.collision_layer = 1
	jugador.collision_mask = 1
	jefe.collision_layer = 1
	jefe.collision_mask = 1


func _limitar_camara() -> void:
	var camara := jugador.get_node_or_null("Camera2D") as Camera2D
	if camara == null:
		return
	camara.limit_left = 0
	camara.limit_top = 0
	camara.limit_right = int(MAPA_ANCHO * ESCALA)
	camara.limit_bottom = int(MAPA_ALTO * ESCALA)
	camara.limit_smoothed = true
	camara.position_smoothing_enabled = false


func _tiene_arg(nombre: String) -> bool:
	var args := OS.get_cmdline_user_args()
	args.append_array(OS.get_cmdline_args())
	return args.has(nombre) or args.has("--" + nombre)


func _quiere_captura() -> bool:
	return _tiene_arg("captura")


func _quiere_prueba() -> bool:
	return _tiene_arg("prueba")


func _punto_caminable(punto: Vector2) -> bool:
	var x := clampi(int(punto.x), 0, _mascara.get_width() - 1)
	var y := clampi(int(punto.y), 0, _mascara.get_height() - 1)
	return _mascara.get_pixel(x, y).r >= 0.5


func _probar_juego() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var fallos: PackedStringArray = []
	if not _punto_caminable(SPAWN):
		fallos.append("spawn bloqueado")
	if not _punto_caminable(JEFE):
		fallos.append("jefe bloqueado")
	if _punto_caminable(Vector2(190, 260)):
		fallos.append("roble caminable")
	if _punto_caminable(Vector2(380, 220)):
		fallos.append("cabana caminable")
	if _punto_caminable(Vector2(1320, 890)):
		fallos.append("agua caminable")
	if _punto_caminable(Vector2(1188, 498)):
		fallos.append("columna caminable")

	var inicio := jugador.global_position
	await _mantener("move_right", 36)
	await _mantener("move_down", 24)
	var avance_camino := jugador.global_position.distance_to(inicio)
	_soltar_movimiento()

	# Desde el camino, empujar hacia la cabaña. El cuerpo no debe entrar en ella.
	jugador.global_position = Vector2(360, 300) * ESCALA
	await get_tree().physics_frame
	await _mantener("move_up", 50)
	var dentro_cabana := jugador.global_position.y < 250.0 * ESCALA
	var cabana_y := jugador.global_position.y
	_soltar_movimiento()

	# El agua del estanque tampoco se atraviesa.
	jugador.global_position = Vector2(1090, 910) * ESCALA
	await get_tree().physics_frame
	await _mantener("move_right", 40)
	var dentro_agua := jugador.global_position.x > 1180.0 * ESCALA
	_soltar_movimiento()

	print("prueba avance_camino=", avance_camino, " cabana_y=", cabana_y, " agua_x=", jugador.global_position.x)
	if avance_camino < 40.0:
		fallos.append("el camino no se camina")
	if dentro_cabana:
		fallos.append("atraviesa la cabana")
	if dentro_agua:
		fallos.append("atraviesa el agua")

	if fallos.is_empty():
		print("PRUEBA_VALLE_OK")
		get_tree().quit(0)
	else:
		print("PRUEBA_VALLE_FALLO: ", ", ".join(fallos))
		get_tree().quit(1)


func _mantener(accion: String, cuadros: int) -> void:
	Input.action_press(accion)
	for _i in range(cuadros):
		await get_tree().physics_frame
	Input.action_release(accion)


func _soltar_movimiento() -> void:
	for accion in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(accion)
	jugador.velocity = Vector2.ZERO


func _capturar() -> void:
	var camara := jugador.get_node("Camera2D") as Camera2D
	camara.set_process(false)
	var destino := "/cursor/stores/bc-5fa9223d-5141-4a5e-bc9d-32c55b1673eb/media"
	DirAccess.make_dir_recursive_absolute(destino)
	var tomas := [
		["valle-cabana", SPAWN * ESCALA, 1.35],
		["valle-cruce", Vector2(740, 570) * ESCALA, 1.35],
		["valle-ruinas", Vector2(1280, 470) * ESCALA, 1.35],
		["valle-estanque", Vector2(1180, 860) * ESCALA, 1.35],
		["valle-zona-completa", Vector2(MAPA_ANCHO, MAPA_ALTO), 720.0 / (MAPA_ALTO * ESCALA)],
	]
	for toma in tomas:
		var centro: Vector2 = toma[1]
		if toma[0] == "valle-zona-completa":
			centro = Vector2(MAPA_ANCHO * ESCALA * 0.5, MAPA_ALTO * ESCALA * 0.5)
			jugador.visible = true
		camara.zoom = Vector2(toma[2], toma[2])
		camara.global_position = centro
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var foto := get_viewport().get_texture().get_image()
		var ruta := "%s/%s.png" % [destino, toma[0]]
		var error := foto.save_png(ruta)
		print("captura ", ruta, " ", error, " ", foto.get_width(), "x", foto.get_height())
	get_tree().quit(0)
