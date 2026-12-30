# Recorte de regiones (`atlas_from_regions.gd`)

Herramienta de editor para Godot 4.3. A partir de una lista de regiones medidas, crea recortes en `assets/characters/` listos para `AnimatedSprite2D`.

`REGIONS` ya trae las cinco cajas de `assets/bosses.jpeg`. Los PNG, `AtlasTexture` y `SpriteFrames` de esos bosses están en `assets/characters/`.

`scripts/generate_atlas.gd` es un script anterior con regiones fijas. Esos números no se midieron en esta pasada; no los uses como referencia.

## Hojas del repo

| Archivo | Tamaño | Contenido |
|---|---|---|
| `assets/bosses.jpeg` | 2688×1512 | Cinco bosses en fila, un pose cada uno. Sin frames de idle/walk/attack. |
| `assets/bioma.jpeg` | 2688×1512 | Tiles y props de cuatro biomas. No hay personajes. |
| `assets/tiles/tile_000.png` … `tile_047.png` | 64×64 | Tiles ya extraídos. No hace falta repetirlos. |

No hay hoja del jugador ni otras imágenes de personajes en el repo.

Origen de coordenadas: esquina superior izquierda de la hoja, `x` hacia la derecha, `y` hacia abajo, en píxeles de la imagen original (no de la vista escalada).

## Cajas de los bosses

El recorte cubre `[x, x+w)` × `[y, y+h)`. El último píxel incluido es `(x+w-1, y+h-1)`.

| Nombre | x | y | w | h | Efectos dentro de la caja |
|---|---|---|---|---|---|
| quetzalcoatl | 51 | 408 | 505 | 722 | Cresta, setas, raíces y el extremo de la cola. |
| faraon | 517 | 377 | 551 | 734 | Rayos del báculo, arena, tela y remolino. |
| leviatan | 1068 | 442 | 528 | 683 | Cuernos, coral, agua y salpicadura. |
| samurai | 1602 | 464 | 487 | 665 | Cuernos, katana, fuego rosado y pétalos. |
| dragon | 2061 | 492 | 601 | 642 | Alas, cadenas, humo, brasas y lava. |

Quetzalcóatl y faraón comparten las columnas `x=517…555`. Samurái y dragón comparten `x=2061…2088`. Un rectángulo solo no separa esas figuras: el script tapa los píxeles del vecino con fondo de la hoja y deja el `AtlasTexture` apuntando al PNG limpio. Si el `AtlasTexture` apuntara al JPEG, el vecino seguiría viéndose.

Vista previa de los cinco recortes: `assets/characters/bosses_preview.png`.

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
{
	"name": "quetzalcoatl",
	"sheet": "res://assets/bosses.jpeg",
	"x": 51,
	"y": 408,
	"w": 505,
	"h": 722,
	"character": "quetzalcoatl",
	"anim": "static",
}
```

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

Cada boss de `bosses.jpeg` es una sola ilustración. Con un frame `static` (o un solo `idle`) el script crea `<character>_frames.tres` con `idle`, `walk` y `attack` usando ese mismo frame. Sirve para que `AnimatedSprite2D` no quede vacío. No sustituye sprites de caminar o atacar.

### Varios frames

Añade un diccionario por frame, mismo `character`, `anim` = `idle` / `walk` / `attack`, y `order` 0, 1, 2…

No hay hoja del jugador en el repo. No se inventó un recorte de jugador.

## Cómo ejecutar

1. Abre el proyecto en Godot 4.3.
2. Abre `scripts/atlas_from_regions.gd`.
3. Archivo → Ejecutar (Ctrl+Shift+X). Es un `EditorScript`.
4. Si `REGIONS` está vacío, no se crea ningún archivo.
5. Si hay un error de medida o de hoja, no se escribe ningún archivo.
6. Volver a ejecutar reescribe los PNG de `REGIONS`. En los bosses con solape, el script vuelve a tapar al vecino.
7. Si el dock de archivos no se actualiza, recarga el proyecto o pulsa Reimportar.

## Qué se genera

Con regiones válidas, en `assets/characters/`:

- `<name>.png` — recorte. El JPEG no tiene transparencia: el fondo oscuro de la hoja se queda.
- `<name>.tres` — `AtlasTexture` sobre ese PNG, región completa del recorte.
- `<character>_frames.tres` — `SpriteFrames` con `idle` (bucle, 5 fps), `walk` (bucle, 8 fps) y `attack` (sin bucle, 12 fps).

Archivos actuales:

- `assets/characters/quetzalcoatl.png`, `.tres`, `_frames.tres`
- `assets/characters/faraon.png`, `.tres`, `_frames.tres`
- `assets/characters/leviatan.png`, `.tres`, `_frames.tres`
- `assets/characters/samurai.png`, `.tres`, `_frames.tres`
- `assets/characters/dragon.png`, `.tres`, `_frames.tres`

Uso en escena: en `AnimatedSprite2D`, asigna `Sprite Frames` = `<character>_frames.tres`. Un `Sprite2D` puede usar el `AtlasTexture` o el PNG.

`player.tscn` ya espera animaciones `idle`, `walk` y `attack`. Este script no modifica esa escena ni los scripts de combate.
