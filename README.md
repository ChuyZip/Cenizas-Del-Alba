# 🔥 Cenizas del Alba — 2D Action/JRPG Technical Prototype

![Godot Engine](https://img.shields.io/badge/Godot-4.x-478CBF?style=for-the-badge&logo=godot-engine&logoColor=white)
![GDScript](https://img.shields.io/badge/GDScript-Typed-355570?style=for-the-badge)
![Python](https://img.shields.io/badge/Python-Asset_Pipeline-3776AB?style=for-the-badge&logo=python&logoColor=white)
![Status](https://img.shields.io/badge/Status-Vertical_Slice-success?style=for-the-badge)

**Cenizas del Alba** es un *Vertical Slice* (prototipo técnico jugable) de un RPG 2D de fantasía oscura desarrollado en **Godot 4**. El proyecto combina exploración top-down/isométrica con encuentros de combate contra jefes multifase, respaldado por un *pipeline* automatizado en Python para el procesamiento y recorte de *sprite sheets* en estilo pixel-art de 16/32 bits.

> 💡 **Propósito del repositorio:** Demostración de arquitectura modular en Godot 4, diseño de sistemas de combate responsivo (*Game Feel*), máquinas de estados finitos (`FSM`) para IA de jefes y automatización de herramientas de arte técnico (*Technical Art*).

---

## 🎮 Demostración Visual

| Exploración y Atmósfera | Combate y Parry | Transición a Fase 2 |
| :---: | :---: | :---: |
| ![Bioma](docs/preview_bioma.gif) | ![Combate](docs/preview_combat.gif) | ![Fase 2](docs/preview_phase2.gif) |

---

## ✨ Características Técnicas Implementadas

### 1. Sistema de Combate y *Game Feel* ("Juice")
* **Mecánicas Defensivas Activas:** Esquiva con ventanas de invulnerabilidad (*i-frames*) y sistema de bloqueo/*Parry* direccional que incrementa la barra de aturdimiento (*Stagger*) del enemigo.
* **Retroalimentación de Impacto:** Implementación de *Hit-Stop* (congelación breve de *frames* en golpes críticos), *Hit-Flash* mediante *shaders* personalizados, números de daño flotantes dinámicos y *Camera Shake* desacoplado.
* **Progresión y Clases:** Base arquitectónica para el protagonista (**Chuy**) y múltiples arquetipos de combate (*Wanderer, Guardian, Alchemist, Rune Dancer, Brawler*, entre otros).

### 2. Arquitectura de Jefes Multifase (`BossBase` + `FSM`)
* **Máquina de Estados Finitos:** Control limpio de estados (`IDLE`, `MOVE_OR_TELEPORT`, `TELEGRAPH`, `ATTACK_MELEE`, `ATTACK_RANGED`, `STAGGERED`, `PHASE_2_TRANSITION`, `DEATH`).
* **Telegraphing & Patrones:** Avisos visuales claros antes de ejecutar ataques pesados, invocación de proyectiles independientes y peligros de área en el suelo (`HazardAoE`).
* **Diseño Basado en Recursos (`Resource`):** Configuración desacoplada mediante `BossData.tres`, permitiendo escalar estadísticas, paletas y comportamiento de los 10 jefes temáticos (ej. *Quetzalcoatl Ancestral*, *Daimyo Espectral del Cerezo Rojo*, *Dragón de Obsidiana*, *Fenrir de Escarcha*).

### 3. Pipeline Automatizado de Sprites (`tools/slice_sprites.py`)
* Script en **Python (`Pillow` + `NumPy`)** diseñado para eliminar fondos *chroma* (`#FF00FF`) con tolerancia de bordes y detectar *sprites* mediante componentes conectados (*bounding boxes*).
* Ordenamiento automático por fila y columna para exportar cuadros alineados y listos para importar en `AnimatedSprite2D` con filtrado `Nearest` sin desenfoque.

### 4. Iluminación 2D y Dirección de Arte
* Jerarquía visual calibrada entre fondos ilustrados de alta resolución (`assets/fondos/`) y personajes pixel-art mediante modulación de color, sombras de contacto, `CanvasModulate`, `PointLight2D` y sistemas de partículas (`GPUParticles2D`) para cenizas y brasas ambientales.

---

## 📂 Estructura del Proyecto

```text
Cenizas-Del-Alba/
├── assets/
│   ├── bosses/          # Sprite sheets procesados y recortados por jefe
│   ├── fondos/          # Escenarios divididos por arenas/, biomas/ y tiendas/
│   ├── pixellab/        # Sprites direccionales (4 y 8 direcciones) para exploración
│   └── raw_sheets/      # Hojas originales sin procesar (entrada del pipeline)
├── scenes/              # Escenas modulares (.tscn): jugador, jefes, proyectiles, UI
├── scripts/             # Lógica en GDScript 4 con tipado estático estricto
├── tools/
│   └── slice_sprites.py # Herramienta CLI en Python para limpieza y recorte de sprites
└── project.godot       # Configuración del motor y renderizado pixel-perfect
