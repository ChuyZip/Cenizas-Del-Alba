@tool
extends EditorScript

## Recorta regiones de una hoja y las deja listas para AnimatedSprite2D.
##
## Cómo rellenar REGIONS (detalle en scripts/atlas_from_regions.md):
## 1. Abre la hoja y anota, en píxeles de la imagen original:
##    esquina superior izquierda (x, y) y tamaño (w = ancho, h = alto).
## 2. Añade un diccionario por frame. No inventes números: mídelos.
## 3. En Godot: abre este script → Archivo → Ejecutar (Ctrl+Shift+X).
## 4. Si REGIONS está vacío, el script no crea archivos.
##
## Campos de cada región:
##   name       nombre de archivo, sin extensión (obligatorio)
##   sheet      ruta res:// de la hoja (obligatorio)
##   x, y       esquina superior izquierda, en píxeles (obligatorio)
##   w, h       ancho y alto, en píxeles (obligatorio)
##   character  grupo para SpriteFrames (opcional; por defecto = name)
##   anim       idle | walk | attack | static (opcional; por defecto = static)
##   order      orden del frame dentro de la animación (opcional)
##
## También se aceptan alias: nombre, hoja, ancho, alto.
##
## Salida (solo si hay regiones válidas), en assets/characters/:
##   <name>.tres          AtlasTexture sobre el PNG limpio
##   <name>.png           recorte opaco (el JPEG no trae alfa)
##   <character>_frames.tres   SpriteFrames con idle / walk / attack
##
## Un solo pose (anim = static, o un único frame): se reutiliza en
## idle, walk y attack. Eso no es una animación real; solo evita
## frames vacíos en AnimatedSprite2D.
##
## Quetzalcóatl/faraón y samurái/dragón se solapan en x. El recorte
## rectangular incluye píxeles del vecino; _clean_boss_crop los tapa
## con fondo de la hoja. El AtlasTexture apunta al PNG limpio, no al JPEG.

const OUTPUT_DIR := "res://assets/characters/"
const SAVE_ATLAS := true
const SAVE_PNG := true
const SAVE_SPRITE_FRAMES := true

## Cajas medidas sobre assets/bosses.jpeg (2688x1512).
## El recorte cubre [x, x+w) x [y, y+h).
const REGIONS: Array = [
	{
		"name": "quetzalcoatl",
		"sheet": "res://assets/bosses.jpeg",
		"x": 51,
		"y": 408,
		"w": 505,
		"h": 722,
		"character": "quetzalcoatl",
		"anim": "static",
	},
	{
		"name": "faraon",
		"sheet": "res://assets/bosses.jpeg",
		"x": 517,
		"y": 377,
		"w": 551,
		"h": 734,
		"character": "faraon",
		"anim": "static",
	},
	{
		"name": "leviatan",
		"sheet": "res://assets/bosses.jpeg",
		"x": 1068,
		"y": 442,
		"w": 528,
		"h": 683,
		"character": "leviatan",
		"anim": "static",
	},
	{
		"name": "samurai",
		"sheet": "res://assets/bosses.jpeg",
		"x": 1602,
		"y": 464,
		"w": 487,
		"h": 665,
		"character": "samurai",
		"anim": "static",
	},
	{
		"name": "dragon",
		"sheet": "res://assets/bosses.jpeg",
		"x": 2061,
		"y": 492,
		"w": 601,
		"h": 642,
		"character": "dragon",
		"anim": "static",
	},
]


func _run() -> void:
	if REGIONS.is_empty():
		print("atlas_from_regions: REGIONS está vacío. No se creó ningún archivo.")
		print("Mide las regiones en la hoja y rellena REGIONS. Guía: res://scripts/atlas_from_regions.md")
		print("Hojas en el repo: res://assets/bosses.jpeg (2688x1512), res://assets/bioma.jpeg (2688x1512).")
		return

	var parsed: Array[Dictionary] = []
	var errors: PackedStringArray = []
	var seen_names: Dictionary = {}

	for i in REGIONS.size():
		var raw = REGIONS[i]
		if typeof(raw) != TYPE_DICTIONARY:
			errors.append("Región %d: se esperaba un diccionario." % i)
			continue
		var region := _normalize_region(raw, i, errors)
		if region.is_empty():
			continue
		var region_name: String = region["name"]
		if seen_names.has(region_name):
			errors.append("Nombre duplicado: %s" % region_name)
			continue
		seen_names[region_name] = true
		parsed.append(region)

	if not errors.is_empty():
		for msg in errors:
			push_error("atlas_from_regions: " + msg)
			print("ERROR: ", msg)
		print("No se escribió nada. Corrige REGIONS y vuelve a ejecutar.")
		return

	var images: Dictionary = {}
	var textures: Dictionary = {}
	for region in parsed:
		var sheet: String = region["sheet"]
		if images.has(sheet):
			continue
		var img := _load_sheet_image(sheet)
		if img == null:
			errors.append("No se pudo leer la hoja: %s" % sheet)
			continue
		images[sheet] = img
		textures[sheet] = _load_sheet_texture(sheet, img)
		print("Hoja %s: %dx%d px" % [sheet, img.get_width(), img.get_height()])

	if not errors.is_empty():
		for msg in errors:
			push_error("atlas_from_regions: " + msg)
			print("ERROR: ", msg)
		print("No se escribió nada.")
		return

	for region in parsed:
		var img: Image = images[region["sheet"]]
		var bounds_error := _check_bounds(region, img)
		if bounds_error != "":
			errors.append(bounds_error)

	if not errors.is_empty():
		for msg in errors:
			push_error("atlas_from_regions: " + msg)
			print("ERROR: ", msg)
		print("No se escribió nada. Las coordenadas deben caber en la hoja.")
		return

	var out_abs := ProjectSettings.globalize_path(OUTPUT_DIR)
	var mkdir_err := DirAccess.make_dir_recursive_absolute(out_abs)
	if mkdir_err != OK:
		push_error("atlas_from_regions: no se pudo crear %s" % OUTPUT_DIR)
		print("ERROR: no se pudo crear ", OUTPUT_DIR)
		return

	var frames_by_character: Dictionary = {}

	for region in parsed:
		var region_name: String = region["name"]
		var sheet: String = region["sheet"]
		var rect := Rect2i(region["x"], region["y"], region["w"], region["h"])
		var atlas_tex: Texture2D = null
		var crop: Image = images[sheet].get_region(rect)
		_clean_boss_crop(region_name, crop, rect, images[sheet])

		var png_path := OUTPUT_DIR + region_name + ".png"
		if SAVE_PNG or SAVE_ATLAS or SAVE_SPRITE_FRAMES:
			var png_err := crop.save_png(ProjectSettings.globalize_path(png_path))
			if png_err != OK:
				push_error("No se pudo guardar %s" % png_path)
				print("ERROR: no se pudo guardar ", png_path)
			else:
				print("PNG: ", png_path)

		if SAVE_ATLAS:
			var atlas := AtlasTexture.new()
			atlas.atlas = _texture_from_png(png_path, crop)
			atlas.region = Rect2(0, 0, crop.get_width(), crop.get_height())
			var atlas_path := OUTPUT_DIR + region_name + ".tres"
			var save_atlas_err := ResourceSaver.save(atlas, atlas_path)
			if save_atlas_err != OK:
				push_error("No se pudo guardar %s" % atlas_path)
				print("ERROR: no se pudo guardar ", atlas_path)
			else:
				print("AtlasTexture: ", atlas_path)
				atlas_tex = atlas

		if SAVE_SPRITE_FRAMES:
			var character: String = region["character"]
			if not frames_by_character.has(character):
				frames_by_character[character] = {
					"idle": [],
					"walk": [],
					"attack": [],
					"static": [],
				}
			var frame_tex: Texture2D = atlas_tex
			if frame_tex == null:
				frame_tex = ImageTexture.create_from_image(crop)
			frames_by_character[character][region["anim"]].append({
				"order": region["order"],
				"texture": frame_tex,
				"name": region_name,
			})

	if SAVE_SPRITE_FRAMES:
		for character in frames_by_character.keys():
			_save_sprite_frames(str(character), frames_by_character[character])

	_refresh_filesystem()
	print("Listo. Revisa ", OUTPUT_DIR, " y asigna los SpriteFrames o AtlasTexture a AnimatedSprite2D.")


func _normalize_region(raw: Dictionary, index: int, errors: PackedStringArray) -> Dictionary:
	var region_name := str(raw.get("name", raw.get("nombre", ""))).strip_edges()
	var sheet := str(raw.get("sheet", raw.get("hoja", ""))).strip_edges()
	if region_name.is_empty():
		errors.append("Región %d: falta name/nombre." % index)
		return {}
	if not _is_safe_name(region_name):
		errors.append("Región %d: name inválido (%s). Usa letras, números, _ o -." % [index, region_name])
		return {}
	if sheet.is_empty():
		errors.append("Región %d (%s): falta sheet/hoja." % [index, region_name])
		return {}
	if not sheet.begins_with("res://"):
		sheet = "res://" + sheet.lstrip("/")

	if not _has_number(raw, "x") or not _has_number(raw, "y"):
		errors.append("Región %d (%s): faltan x e y." % [index, region_name])
		return {}
	var w_value = _first_number(raw, ["w", "width", "ancho"])
	var h_value = _first_number(raw, ["h", "height", "alto"])
	if w_value == null or h_value == null:
		errors.append("Región %d (%s): faltan w/ancho y h/alto." % [index, region_name])
		return {}

	var x := int(raw["x"])
	var y := int(raw["y"])
	var w := int(w_value)
	var h := int(h_value)
	if w <= 0 or h <= 0:
		errors.append("Región %d (%s): w y h deben ser mayores que 0." % [index, region_name])
		return {}
	if x < 0 or y < 0:
		errors.append("Región %d (%s): x e y no pueden ser negativos." % [index, region_name])
		return {}

	var character := str(raw.get("character", raw.get("personaje", region_name))).strip_edges()
	if character.is_empty():
		character = region_name
	if not _is_safe_name(character):
		errors.append("Región %d (%s): character inválido (%s)." % [index, region_name, character])
		return {}

	var anim := str(raw.get("anim", raw.get("animacion", "static"))).strip_edges().to_lower()
	if anim == "":
		anim = "static"
	if anim not in ["idle", "walk", "attack", "static"]:
		errors.append("Región %d (%s): anim debe ser idle, walk, attack o static." % [index, region_name])
		return {}

	var order := index
	if raw.has("order"):
		order = int(raw["order"])
	elif raw.has("orden"):
		order = int(raw["orden"])

	return {
		"name": region_name,
		"sheet": sheet,
		"x": x,
		"y": y,
		"w": w,
		"h": h,
		"character": character,
		"anim": anim,
		"order": order,
	}


func _check_bounds(region: Dictionary, img: Image) -> String:
	var x: int = region["x"]
	var y: int = region["y"]
	var w: int = region["w"]
	var h: int = region["h"]
	if x + w > img.get_width() or y + h > img.get_height():
		return "Región %s: (%d,%d)+(%d,%d) se sale de %s (%dx%d)." % [
			region["name"], x, y, w, h, region["sheet"], img.get_width(), img.get_height()
		]
	return ""


func _load_sheet_image(sheet: String) -> Image:
	var img := Image.new()
	var abs_path := ProjectSettings.globalize_path(sheet)
	if img.load(abs_path) == OK:
		return img
	var tex = load(sheet)
	if tex is Texture2D:
		var from_tex: Image = tex.get_image()
		if from_tex:
			if from_tex.is_compressed():
				from_tex.decompress()
			return from_tex
	return null


func _load_sheet_texture(sheet: String, img: Image) -> Texture2D:
	var tex = load(sheet)
	if tex is Texture2D:
		return tex
	print("Aviso: %s no está importada como textura; se usa ImageTexture temporal para el AtlasTexture." % sheet)
	return ImageTexture.create_from_image(img)


func _texture_from_png(png_path: String, crop: Image) -> Texture2D:
	var tex = load(png_path)
	if tex is Texture2D:
		return tex
	return ImageTexture.create_from_image(crop)


## Tapa píxeles del vecino dentro de las columnas compartidas.
## Leviatán no comparte columnas con faraón ni con samurái.
func _clean_boss_crop(region_name: String, crop: Image, rect: Rect2i, sheet: Image) -> void:
	var blocked: Dictionary = {}
	match region_name:
		"quetzalcoatl":
			_collect_overlap_content(sheet, blocked, 517, 555, rect.position.y, 739)
		"faraon":
			_collect_overlap_content(sheet, blocked, 517, 555, 740, 999)
		"samurai":
			var smoke := _flood_sheet(sheet, _smoke_pred, 2055, 2088, 1045, 1128)
			var ember := _flood_sheet(sheet, _ember_pred, 2070, 2088, 805, 830)
			_mark_dilated(sheet, blocked, smoke, 2054, 2088, 1044, 1128)
			_mark_dilated(sheet, blocked, ember, 2068, 2088, 803, 832)
		"dragon":
			var sword := _flood_sheet(sheet, _sword_pred, 2061, 2090, 490, 530)
			var pink := _flood_sheet(sheet, _pink_pred, 2061, 2095, 560, 920)
			var pommel := _flood_sheet(sheet, _pommel_pred, 2061, 2080, 870, 915)
			_mark_dilated(sheet, blocked, sword, 2061, 2092, 490, 532)
			_mark_dilated(sheet, blocked, pink, 2061, 2098, 560, 922)
			_mark_dilated(sheet, blocked, pommel, 2061, 2082, 868, 917)
		_:
			return

	for key in blocked.keys():
		var sx: int = key.x
		var sy: int = key.y
		if sx < rect.position.x or sy < rect.position.y:
			continue
		if sx >= rect.position.x + rect.size.x or sy >= rect.position.y + rect.size.y:
			continue
		var fill := _local_bg(sheet, sx, sy, blocked)
		crop.set_pixel(sx - rect.position.x, sy - rect.position.y, fill)


func _collect_overlap_content(sheet: Image, blocked: Dictionary, x0: int, x1: int, y0: int, y1: int) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if x < 0 or y < 0 or x >= sheet.get_width() or y >= sheet.get_height():
				continue
			if not _is_sheet_bg(sheet.get_pixel(x, y)):
				blocked[Vector2i(x, y)] = true


func _flood_sheet(sheet: Image, pred: Callable, x0: int, x1: int, y0: int, y1: int) -> Array[Vector2i]:
	var seen: Dictionary = {}
	var queue: Array[Vector2i] = []
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var start := Vector2i(x, y)
			if pred.call(x, y, sheet.get_pixel(x, y)):
				seen[start] = true
				queue.append(start)
	var points: Array[Vector2i] = []
	var head := 0
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		points.append(cur)
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if dx == 0 and dy == 0:
					continue
				var nxt := Vector2i(cur.x + dx, cur.y + dy)
				if nxt.x < x0 or nxt.x > x1 or nxt.y < y0 or nxt.y > y1:
					continue
				if seen.has(nxt):
					continue
				if pred.call(nxt.x, nxt.y, sheet.get_pixel(nxt.x, nxt.y)):
					seen[nxt] = true
					queue.append(nxt)
	return points


func _mark_dilated(sheet: Image, blocked: Dictionary, points: Array[Vector2i], x0: int, x1: int, y0: int, y1: int) -> void:
	for p in points:
		blocked[p] = true
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var nx := p.x + dx
				var ny := p.y + dy
				if nx < x0 or nx > x1 or ny < y0 or ny > y1:
					continue
				if not _is_sheet_bg(sheet.get_pixel(nx, ny)):
					blocked[Vector2i(nx, ny)] = true


func _local_bg(sheet: Image, x: int, y: int, blocked: Dictionary) -> Color:
	for rad in range(1, 12):
		var cols: Array[Vector3i] = []
		for dy in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var nx := x + dx
				var ny := y + dy
				if nx < 0 or ny < 0 or nx >= sheet.get_width() or ny >= sheet.get_height():
					continue
				if blocked.has(Vector2i(nx, ny)):
					continue
				var c := sheet.get_pixel(nx, ny)
				if not _is_sheet_bg(c):
					continue
				var rgb := _rgb8(c)
				if max(rgb.x, max(rgb.y, rgb.z)) <= 58:
					cols.append(rgb)
		if not cols.is_empty():
			cols.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
				if a.x != b.x:
					return a.x < b.x
				if a.y != b.y:
					return a.y < b.y
				return a.z < b.z
			)
			var mid: Vector3i = cols[cols.size() / 2]
			return Color(mid.x / 255.0, mid.y / 255.0, mid.z / 255.0)
	return Color(40.0 / 255.0, 45.0 / 255.0, 51.0 / 255.0)


func _rgb8(c: Color) -> Vector3i:
	return Vector3i(int(round(c.r * 255.0)), int(round(c.g * 255.0)), int(round(c.b * 255.0)))


func _is_sheet_bg(c: Color) -> bool:
	var rgb := _rgb8(c)
	var r := rgb.x
	var g := rgb.y
	var b := rgb.z
	if max(r, max(g, b)) <= 58 and abs(r - 40) <= 18 and abs(g - 45) <= 18 and abs(b - 51) <= 18:
		return true
	if abs(r - g) <= 8 and abs(g - b) <= 10 and abs(r - b) <= 12:
		var mean := int((r + g + b) / 3)
		if mean >= 58 and mean <= 92:
			return true
	return false


func _sword_pred(x: int, y: int, c: Color) -> bool:
	if y < 490 or y > 530 or x < 2061 or x > 2090:
		return false
	if _is_sheet_bg(c):
		return false
	var rgb := _rgb8(c)
	return rgb.y > rgb.x + 3 and rgb.z > rgb.x + 3 and rgb.z > 48


func _pink_pred(x: int, y: int, c: Color) -> bool:
	if x < 2061 or x > 2095 or y < 560 or y > 920:
		return false
	if _is_sheet_bg(c):
		return false
	var rgb := _rgb8(c)
	var r := rgb.x
	var g := rgb.y
	var b := rgb.z
	return r > 70 and b > 55 and r > g + 4 and b > g - 20 and b > 50 and not (b < 70 and g > b + 15 and r > 120)


func _pommel_pred(x: int, y: int, c: Color) -> bool:
	if x < 2061 or x > 2080 or y < 870 or y > 915:
		return false
	if _is_sheet_bg(c):
		return false
	var rgb := _rgb8(c)
	return rgb.x > 60 and rgb.y > 35 and rgb.z < 80 and rgb.x > rgb.z + 10 and rgb.y + 5 >= rgb.z


func _smoke_pred(x: int, y: int, c: Color) -> bool:
	if x < 2055 or x > 2088 or y < 1045 or y > 1128:
		return false
	if _is_sheet_bg(c):
		return false
	var rgb := _rgb8(c)
	if rgb.x > 120 and rgb.z > 80 and rgb.x > rgb.y + 10:
		return false
	return max(rgb.x, max(rgb.y, rgb.z)) < 130 and abs(rgb.x - rgb.y) < 35


func _ember_pred(x: int, y: int, c: Color) -> bool:
	if x < 2070 or x > 2088 or y < 805 or y > 830:
		return false
	if _is_sheet_bg(c):
		return false
	var rgb := _rgb8(c)
	return rgb.x > 90 and rgb.y > 40 and rgb.z < 80 and rgb.x > rgb.z + 20


func _save_sprite_frames(character: String, groups: Dictionary) -> void:
	var idle_frames: Array = _sorted_textures(groups["idle"])
	var walk_frames: Array = _sorted_textures(groups["walk"])
	var attack_frames: Array = _sorted_textures(groups["attack"])
	var static_frames: Array = _sorted_textures(groups["static"])

	if idle_frames.is_empty() and walk_frames.is_empty() and attack_frames.is_empty():
		idle_frames = static_frames.duplicate()
		walk_frames = static_frames.duplicate()
		attack_frames = static_frames.duplicate()
		print("%s: un solo pose; idle/walk/attack reutilizan el frame estático." % character)
	else:
		if idle_frames.is_empty() and not static_frames.is_empty():
			idle_frames = static_frames.duplicate()
		if walk_frames.is_empty():
			walk_frames = idle_frames.duplicate()
		if attack_frames.is_empty():
			attack_frames = idle_frames.duplicate()

	var sprite_frames := SpriteFrames.new()
	if sprite_frames.has_animation("default"):
		sprite_frames.remove_animation("default")

	_add_animation(sprite_frames, "idle", idle_frames, true, 5.0)
	_add_animation(sprite_frames, "walk", walk_frames, true, 8.0)
	_add_animation(sprite_frames, "attack", attack_frames, false, 12.0)

	var path := OUTPUT_DIR + character + "_frames.tres"
	var err := ResourceSaver.save(sprite_frames, path)
	if err != OK:
		push_error("No se pudo guardar %s" % path)
		print("ERROR: no se pudo guardar ", path)
	else:
		print("SpriteFrames: ", path)


func _add_animation(sprite_frames: SpriteFrames, anim_name: String, textures: Array, loop: bool, speed: float) -> void:
	sprite_frames.add_animation(anim_name)
	sprite_frames.set_animation_loop(anim_name, loop)
	sprite_frames.set_animation_speed(anim_name, speed)
	for tex in textures:
		sprite_frames.add_frame(anim_name, tex)


func _sorted_textures(entries: Array) -> Array:
	var copy: Array = entries.duplicate()
	copy.sort_custom(func(a, b): return int(a["order"]) < int(b["order"]))
	var textures: Array = []
	for entry in copy:
		textures.append(entry["texture"])
	return textures


func _refresh_filesystem() -> void:
	if not Engine.is_editor_hint():
		return
	if not Engine.has_singleton("EditorInterface"):
		return
	var editor_interface = Engine.get_singleton("EditorInterface")
	if editor_interface and editor_interface.has_method("get_resource_filesystem"):
		editor_interface.get_resource_filesystem().scan()


func _is_safe_name(value: String) -> bool:
	var regex := RegEx.new()
	regex.compile("^[A-Za-z0-9_-]+$")
	return regex.search(value) != null


func _has_number(raw: Dictionary, key: String) -> bool:
	if not raw.has(key):
		return false
	var value = raw[key]
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT


func _first_number(raw: Dictionary, keys: Array) -> Variant:
	for key in keys:
		if _has_number(raw, str(key)):
			return raw[key]
	return null
