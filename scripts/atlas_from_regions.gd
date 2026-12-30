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
##   <name>.tres          AtlasTexture
##   <name>.png           recorte opaco (el JPEG no trae alfa)
##   <character>_frames.tres   SpriteFrames con idle / walk / attack
##
## Un solo pose (anim = static, o un único frame): se reutiliza en
## idle, walk y attack. Eso no es una animación real; solo evita
## frames vacíos en AnimatedSprite2D.

const OUTPUT_DIR := "res://assets/characters/"
const SAVE_ATLAS := true
const SAVE_PNG := true
const SAVE_SPRITE_FRAMES := true

## Lista de regiones. Déjala vacía hasta tener coordenadas medidas.
## Ejemplo de forma (w/h en 0 se rechazan a propósito; no ejecutar así):
## {
##     "name": "boss_ejemplo_idle_0",
##     "sheet": "res://assets/bosses.jpeg",
##     "x": 0,
##     "y": 0,
##     "w": 0,
##     "h": 0,
##     "character": "boss_ejemplo",
##     "anim": "idle",
## }
const REGIONS: Array = []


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

		if SAVE_ATLAS:
			var atlas := AtlasTexture.new()
			atlas.atlas = textures[sheet]
			atlas.region = Rect2(rect.position, rect.size)
			var atlas_path := OUTPUT_DIR + region_name + ".tres"
			var save_atlas_err := ResourceSaver.save(atlas, atlas_path)
			if save_atlas_err != OK:
				push_error("No se pudo guardar %s" % atlas_path)
				print("ERROR: no se pudo guardar ", atlas_path)
			else:
				print("AtlasTexture: ", atlas_path)
				atlas_tex = atlas

		if SAVE_PNG:
			var crop: Image = images[sheet].get_region(rect)
			var png_path := OUTPUT_DIR + region_name + ".png"
			var png_err := crop.save_png(ProjectSettings.globalize_path(png_path))
			if png_err != OK:
				push_error("No se pudo guardar %s" % png_path)
				print("ERROR: no se pudo guardar ", png_path)
			else:
				print("PNG: ", png_path)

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
				var crop_img: Image = images[sheet].get_region(rect)
				frame_tex = ImageTexture.create_from_image(crop_img)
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
