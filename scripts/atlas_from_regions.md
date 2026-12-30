# Recorte de regiones (`atlas_from_regions.gd`)

Herramienta de editor para Godot 4.3. A partir de una lista de regiones medidas, crea recortes en `assets/characters/` listos para `AnimatedSprite2D`.

Este archivo no incluye coordenadas de recorte. Las figuras de `assets/bosses.jpeg` se distinguen a ojo, pero los brillos, arena, agua, pétalos y humo se meten en los huecos entre personajes. Hasta medir cada caja con criterio (qué efectos entran y dónde corta), no hay regiones de ejemplo.

`scripts/generate_atlas.gd` es un script anterior con regiones fijas. Esos números no se midieron en esta pasada; no los uses como referencia.

## Hojas del repo

| Archivo | Tamaño | Contenido |
|---|---|---|
| `assets/bosses.jpeg` | 2688×1512 | Cinco bosses en fila, un pose cada uno. Sin frames de idle/walk/attack. |
| `assets/bioma.jpeg` | 2688×1512 | Tiles y props de cuatro biomas. No hay personajes. |
| `assets/tiles/tile_000.png` … `tile_047.png` | 64×64 | Tiles ya extraídos. No hace falta repetirlos. |

No hay hoja del jugador ni otras imágenes de personajes en el repo.

Origen de coordenadas: esquina superior izquierda de la hoja, `x` hacia la derecha, `y` hacia abajo, en píxeles de la imagen original (no de la vista escalada).

## Cómo medir una región

1. Abre la hoja en un editor que muestre píxeles (Aseprite, GIMP, Photoshop, o el inspector de Godot).
2. Anota la esquina superior izquierda `(x, y)` del recorte.
3. Anota ancho `w` y alto `h`. El recorte cubre `[x, x+w)` × `[y, y+h)`.
4. Decide si el recorte incluye efectos (arena, fuego, salpicadura, humo, cadenas). Si un efecto se acerca al vecino, deja un margen de fondo o recorta el efecto; no metas píxeles del otro personaje.
5. Comprueba que `x + w` ≤ 2688 y `y + h` ≤ 1512.

En Godot 4, al previsualizar la textura el inspector muestra el tamaño. Para leer `x, y` con el ratón, usa un editor de imagen: Godot no siempre enseña la coordenada del píxel bajo el cursor.

## Cómo rellenar `REGIONS`

Edita `scripts/atlas_from_regions.gd`. Cada frame es un diccionario:

```gdscript
const REGIONS: Array = [
	{
		"name": "boss_ejemplo_idle_0",
		"sheet": "res://assets/bosses.jpeg",
		"x": 0,
		"y": 0,
		"w": 0,
		"h": 0,
		"character": "boss_ejemplo",
		"anim": "idle",
		"order": 0,
	},
]
```

Ese ejemplo no se puede ejecutar: `w` y `h` en 0 se rechazan. Sustituye los ceros por medidas reales.

| Campo | Obligatorio | Notas |
|---|---|---|
| `name` | sí | Nombre de archivo, sin extensión. Letras, números, `_` o `-`. |
| `sheet` | sí | `res://assets/bosses.jpeg` u otra hoja. |
| `x`, `y` | sí | Esquina superior izquierda. |
| `w`, `h` | sí | Ancho y alto. Alias: `ancho`, `alto`, `width`, `height`. |
| `character` | no | Agrupa frames en `<character>_frames.tres`. Por defecto = `name`. |
| `anim` | no | `idle`, `walk`, `attack` o `static`. Por defecto = `static`. |
| `order` | no | Orden del frame. Por defecto, el orden de la lista. |

Alias en español: `nombre`, `hoja`, `personaje`, `animacion`, `orden`.

### Un pose (caso actual de los bosses)

Cada boss de `bosses.jpeg` es una sola ilustración. Con un frame `static` (o un solo `idle`):

```gdscript
{
	"name": "boss_ejemplo_static",
	"sheet": "res://assets/bosses.jpeg",
	"x": 0,
	"y": 0,
	"w": 0,
	"h": 0,
	"character": "boss_ejemplo",
	"anim": "static",
}
```

El script crea `boss_ejemplo_frames.tres` con `idle`, `walk` y `attack` usando ese mismo frame. Sirve para que `AnimatedSprite2D` no quede vacío. No sustituye sprites de caminar o atacar.

### Varios frames

Añade un diccionario por frame, mismo `character`, `anim` = `idle` / `walk` / `attack`, y `order` 0, 1, 2…

Nombres claros: `jugador_idle_0`, `jugador_walk_0`, `boss_samurai_static`.

## Cómo ejecutar

1. Abre el proyecto en Godot 4.3.
2. Abre `scripts/atlas_from_regions.gd`.
3. Archivo → Ejecutar (Ctrl+Shift+X). Es un `EditorScript`.
4. Si `REGIONS` está vacío, no se crea `assets/characters/`.
5. Si hay un error de medida o de hoja, no se escribe ningún archivo.
6. Si el dock de archivos no se actualiza, recarga el proyecto o pulsa Reimportar.

## Qué se genera

Con regiones válidas, en `assets/characters/`:

- `<name>.tres` — `AtlasTexture` sobre la hoja original.
- `<name>.png` — recorte. El JPEG no tiene transparencia: el fondo oscuro de la hoja se queda.
- `<character>_frames.tres` — `SpriteFrames` con `idle` (bucle, 5 fps), `walk` (bucle, 8 fps) y `attack` (sin bucle, 12 fps).

Uso en escena: en `AnimatedSprite2D`, asigna `Sprite Frames` = `<character>_frames.tres`. Un `Sprite2D` puede usar el `AtlasTexture` o el PNG.

`player.tscn` ya espera animaciones `idle`, `walk` y `attack`. Este script no modifica esa escena ni los scripts de combate.

## Qué falta para recortar

Chuy tiene que indicar, por cada figura que quiera usar:

- hoja de origen
- `x`, `y`, `w`, `h`
- si el recorte incluye los efectos alrededor del personaje
- nombre de archivo / personaje

Figuras distinguibles en `bosses.jpeg`, de izquierda a derecha, sin caja en píxeles todavía:

1. Serpiente emplumada enroscada en una estatua de piedra, con setas.
2. Momia faraón con báculo solar y arena.
3. Dragón marino con coral, gemas y agua.
4. Samurái de armadura roja, katana y fuego rosado.
5. Dragón encadenado con lava y humo.

No hay coordenadas del jugador: no existe su hoja en el repo.
