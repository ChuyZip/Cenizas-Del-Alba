@tool
extends EditorScript

## CÓMO USAR (versión fácil):
## 1. Abre tu hoja de bosses en Godot (doble clic en bosses.jpeg)
## 2. Pasa el mouse sobre la imagen. Abajo a la derecha verás las coordenadas (x, y)
## 3. Anota la esquina superior izquierda y el tamaño aproximado de cada personaje
## 4. Pega los números abajo en "regions"
## 5. Ejecuta este script (Archivo → Ejecutar)

func _run() -> void:
	var sheet = load("res://assets/bosses.jpeg")
	if not sheet:
		print("ERROR: No se encontró res://assets/bosses.jpeg")
		return
	
	# ====== EDITA AQUÍ ======
	# name = nombre del archivo que se va a crear
	# x, y = esquina superior izquierda del personaje
	# w, h = ancho y alto del recorte
	var regions = [
		{"name": "boss_quetzalcoatl", "x": 50,  "y": 200, "w": 160, "h": 200},
		{"name": "boss_pharaoh",      "x": 300, "y": 180, "w": 140, "h": 220},
		{"name": "boss_leviathan",    "x": 520, "y": 190, "w": 180, "h": 200},
		{"name": "boss_samurai",      "x": 760, "y": 160, "w": 130, "h": 230},
		{"name": "boss_dragon",       "x": 960, "y": 150, "w": 200, "h": 240},
	]
	# ========================
	
	var dir = "res://assets/characters/"
	DirAccess.make_dir_recursive_absolute(dir)
	
	for r in regions:
		var atlas = AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(r.x, r.y, r.w, r.h)
		var path = dir + r.name + ".tres"
		ResourceSaver.save(atlas, path)
		print("✓ Creado: ", path)
	
	print("\nListo. Ve a assets/characters/ y arrastra los .tres a tus Sprite2D")
