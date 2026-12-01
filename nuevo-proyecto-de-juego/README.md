# Neo Strings

Juego de ritmo 2D en pixel art para **Godot 4.7** (GDScript), inspirado en
Guitar Hero / Clone Hero: cinco carriles, notas simples, acordes y notas largas,
puntuación con multiplicador, barra de energía, selección de canciones,
récords, resultados, reasignación de teclas y calibración de audio.

## Cómo ejecutarlo

1. Abre Godot 4.7, pulsa **Importar** y elige `project.godot` de esta carpeta.
2. Pulsa **F5** (o el botón ▶). Empieza en el menú principal.

Desde la terminal (sin abrir el editor):

```powershell
& "$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe" --path .
```

### Controles

| Carril | Color    | Tecla | Mando USB (Xbox / genérico) |
|--------|----------|-------|-----------------------------|
| 1      | Amarillo | D     | Y                           |
| 2      | Rojo     | F     | B                           |
| 3      | Azul     | J     | X                           |
| 4      | Verde    | K     | A                           |
| 5      | Naranja  | L     | LB                          |

En el mando, cada botón coincide con el color del carril. Esta asignación
también sirve para la mayoría de **guitarras USB**, cuyos trastes envían
A/B/X/Y/LB. El juego es de pulsar trastes, sin rasgueo.

| Acción                  | Teclado | Mando                     |
|-------------------------|---------|---------------------------|
| Navegar menús           | Flechas | Cruceta o stick izquierdo |
| Aceptar                 | ENTER   | A                         |
| Volver                  | ESC     | B                         |
| Pausa                   | ESC     | START                     |
| Grabar chart (selección)| R       | SELECT / BACK             |
| Pantalla completa       | F11     | -                         |

- Teclado y mando funcionan a la vez.

### Pantalla Controles (asignar teclas y botones)

Desde **Menú principal → Controles** puedes configurar estas acciones: los cinco
carriles, **Pausa** y **Grabar chart**.

- Cada acción admite **hasta 4 controles** a la vez: teclas, botones de mando,
  gatillos (LT/RT), sticks o la cruceta. Por ejemplo, el carril amarillo puede
  tener D, ESPACIO y el botón Y.

| Qué quieres hacer          | Cómo                                                              |
|----------------------------|-------------------------------------------------------------------|
| Elegir acción / control    | ▲▼ para la acción, ◄► para el control dentro de la fila           |
| **Añadir** un control nuevo| Ve a **+ AÑADIR**, pulsa ENTER / A y luego la tecla o el botón     |
| **Reemplazar** un control  | Elígelo, pulsa ENTER / A y luego el nuevo                         |
| **Borrar** un control      | Elígelo y pulsa SUPR / RETROCESO, o X en el mando                  |
| Cancelar una asignación    | ESC, o esperar 5 segundos (hay cuenta atrás)                      |
| Volver a lo de fábrica     | **RESTABLECER TODO**                                              |

Con el ratón: clic izquierdo para editar y clic derecho para borrar.

Reglas:
- Si asignas un control que ya usaba otra acción, **se mueve** a la nueva y un
  mensaje te lo indica.
- Un carril siempre conserva al menos un control.
- ESC, ENTER y F11 están reservadas. START no se puede usar en carriles.
- **ESC siempre pausa** (aparece como `ESC*`, fijo), para que nunca te quedes
  sin forma de salir.
- Los cambios se aplican al momento y se guardan en `user://settings.cfg`. La
  zona de prueba ilumina los botones al pulsar los carriles.
- Al conectar o desconectar un mando aparece un aviso. Si se desconecta durante
  una canción, el juego se pausa.
- Las letras bajo los botones de juego muestran las teclas o los botones del
  mando, según lo último que hayas usado.
- Los mandos los detecta Godot (XInput, DirectInput y la base de datos de mandos
  de SDL). Si el tuyo no aparece, comprueba en **Controles** que salga su nombre
  abajo.

## Mecánicas

- **Ventanas de precisión** (±): PERFECT 45 ms · GREAT 90 ms · GOOD 135 ms.
  Fuera de eso la nota es MISS. Valores en `scripts/core/judgement.gd`.
- **Puntos base**: 100 / 70 / 40 × multiplicador. Las notas largas suman
  25 puntos por pulso mantenido.
- **Multiplicador por combo**: sube cada 10 notas seguidas (×1 a ×4). El color
  de los bordes de la autopista lo indica.
- **Multiplicador bonus (notas ★)**: algunas notas brillan con un halo de
  colores y chispas que giran.
  - Cada una que aciertes sube el bonus un nivel: **×1 → ×2 → ×4**.
  - Cada nivel dura **12 s**. Al acabarse baja un nivel (×4 → ×2 → ×1); una
    barra en el HUD muestra el tiempo y parpadea cuando está por bajar.
  - Las notas bonus salen más o menos cada 10 s, así que si las encadenas
    mantienes ×4.
  - Fallar una nota rompe el combo pero no quita el bonus.
  - El **multiplicador total** es combo × bonus, con un **máximo de ×16**.
    Afecta a todos los puntos, también a los de las notas largas.
  - Con bonus activo, los bordes de la autopista y el número del multiplicador
    se vuelven arcoíris.
  - En resultados se ven las notas bonus conseguidas y el multiplicador máximo.
  - Duración y niveles: `BONUS_DURATION` y `BONUS_LEVELS` en
    `scripts/gameplay/score_manager.gd`.
- **Combo**: se reinicia al fallar una nota. Pulsar sin nota no rompe el combo,
  pero resta un poco de energía.
- **Energía**: sube al acertar y baja al fallar. Si llega a 0 pierdes, salvo que
  actives *Modo sin fallar*.
- **Rango**: SS (99 % + full combo), S ≥95, A ≥88, B ≥78, C ≥65, D ≥50, F.
- **Resultados**: puntuación, precisión, aciertos y fallos, mejor combo,
  PERFECT/GREAT/GOOD, notas largas, desfase medio (si vas adelantado o
  atrasado) y **registro de errores**, una línea de tiempo con cada fallo por
  carril.

## Resolución y pantalla

El juego se dibuja a **640x360** (pixel art) y se adapta solo al monitor de cada
PC (`scripts/autoload/display_manager.gd`).

- **En ventana** se abre al mayor tamaño que cabe en tu monitor y que sea
  múltiplo exacto de 640x360, centrado. Por ejemplo, en un monitor 1920x1080 la
  ventana es de 1280x720, porque 1920x1080 no cabe con la barra de tareas.
- **Pantalla completa** (F11 o Configuración) usa toda la resolución del
  monitor.
- Puedes **cambiar el tamaño de la ventana con el ratón**; la imagen se reajusta
  sola.

En **Configuración** hay dos opciones:

| Opción              | Valores                                                                                      |
|---------------------|----------------------------------------------------------------------------------------------|
| TAMAÑO DE VENTANA   | AUTO, 640x360, 1280x720, 1920x1080… (solo los que caben en tu monitor)                       |
| ESCALADO            | **AUTO** · **PÍXEL PERFECTO** (×2, ×3, ×4 exactos: píxeles nítidos, puede dejar bandas) · **AJUSTAR A PANTALLA** (escala decimal que llena más) |

Debajo de esas opciones se ven tu monitor, la ventana y la escala actual.

**AUTO** usa píxel perfecto si llena al menos el 90 % de la pantalla, y si no,
ajustar. En pantalla completa:

| Monitor   | Resultado                           |
|-----------|-------------------------------------|
| 1366x768  | ×2 píxel perfecto (casi lleno)      |
| 1600x900  | ×2.5 ajustado (lleno)               |
| 1920x1080 | ×3 exacto (lleno)                   |
| 2560x1440 | ×4 exacto (lleno)                   |
| 3840x2160 | ×6 exacto (lleno)                   |
| 1920x1200 / 1280x1024 | ×3 / ×2 con bandas arriba y abajo |
| 2560x1080 (ultrapanorámico) | ×3 con bandas a los lados |

En monitores que no son 16:9 quedan bandas, porque la imagen siempre mantiene
la proporción del juego.

## Sincronización musical

`scripts/gameplay/rhythm_manager.gd` es el reloj del juego. El tiempo **sale de la
posición real del audio**, no de temporizadores:

```
t = playback_position + time_since_last_mix - output_latency - desfase_usuario
```

- Para dibujar, ese tiempo se suaviza con el reloj del sistema y nunca retrocede,
  así las notas se mueven sin tirones.
- Para juzgar cada pulsación se recalcula en el instante exacto del evento
  (`precise_time()`).
- Cada nota se coloca en cada frame con `y = hit_y - (nota.time - t) * velocidad`,
  por lo que no se desincroniza aunque baje el FPS.
- Antes de la música hay una cuenta atrás (3, 2, 1) con tiempo negativo.

Si notas las notas adelantadas o atrasadas respecto al sonido, usa
**Configuración → Calibrar desfase**: pulsa al ritmo del metrónomo y se guarda tu
desfase.

## Añadir canciones (sin tocar código)

Crea una carpeta por canción en `res://songs/` (incluidas en el juego) o en
`user://songs/` (en Windows: `%APPDATA%\Godot\app_userdata\Neo Strings\songs\`):

```
songs/mi_cancion/
├── song.json
├── audio.ogg          (OGG, WAV o MP3)
├── easy.json
├── medium.json
├── hard.json
└── expert.json
```

**song.json**

```json
{
	"title": "Mi Canción",
	"artist": "Mi Banda",
	"genre": "Rock",
	"charter": "Yo",
	"bpm": 140,
	"offset": 0.0,
	"duration": 185.0,
	"preview_start": 45.0,
	"audio": "audio.ogg",
	"difficulties": {
		"easy":   { "chart": "easy.json",   "level": 2 },
		"medium": { "chart": "medium.json", "level": 4 },
		"hard":   { "chart": "hard.json",   "level": 6 },
		"expert": { "chart": "expert.json", "level": 8 }
	}
}
```

- `offset`: segundo en el que cae el pulso 0 (solo se usa con notas escritas en
  pulsos).
- `preview_start`: segundo desde el que suena la vista previa.
- `level`: de 1 a 10, aparece como barra en la selección.
- Basta con que exista una dificultad.

### Formato de chart

```json
{
	"notes": [
		{ "time": 2.50, "lane": 0 },
		{ "time": 3.00, "lane": 1 },
		{ "time": 3.00, "lane": 3 },
		{ "time": 4.00, "lane": 2, "length": 1.5 },
		{ "beat": 16, "lane": 4 },
		{ "beat": 18, "lane": 0, "length_beats": 2 }
	]
}
```

- `lane`: 0 = amarillo, 1 = rojo, 2 = azul, 3 = verde, 4 = naranja.
- Tiempo en segundos (`time`) **o** en pulsos (`beat`, con el BPM y el `offset`
  de song.json).
- Para una nota larga añade `length` (segundos) o `length_beats` (pulsos).
- Varias notas con el mismo tiempo forman un **acorde**.
- **Notas bonus**: añade `"bonus": true` a una nota. Si el chart no marca
  ninguna, el juego las coloca solo: una nota suelta cada ~10 s, siempre las
  mismas. Puedes cambiar ese intervalo con `"bonus_interval": 15` en la raíz del
  chart, o desactivarlas con `"auto_bonus": false`.
- El orden de las notas en el archivo no importa.

### Crear charts jugando (modo grabación)

1. En la selección de canción, pulsa **R**.
2. Toca la canción con tus teclas. Si mantienes una tecla más de 0,25 s, se
   graba como nota larga. Los tiempos se ajustan a semicorcheas según el BPM.
3. Al terminar, la pantalla de resultados muestra la ruta del JSON grabado (en
   `user://charts/`).
4. Copia ese archivo a la carpeta de la canción y enlázalo en `song.json`. Luego
   puedes retocarlo a mano.

### Exportar el juego

En **Proyecto → Exportar → Recursos**, añade `*.json` en *Filtros para exportar
archivos que no son recursos*; si no, los charts no se incluyen.

## Estructura

```
res://
├── project.godot            640x360, escalado entero, filtro nearest
├── scenes/
│   ├── main_menu/           menú principal, créditos
│   ├── song_select/         selección de canciones
│   ├── gameplay/            juego, nota, botón, HUD, pausa
│   ├── results/             resultados
│   ├── settings/            configuración, controles, calibración
│   └── common/              fondo de escenario reutilizable
├── scripts/
│   ├── autoload/            singletons
│   │   ├── game_manager.gd      estado global, transiciones, música de menú
│   │   ├── song_manager.gd      descubre y carga canciones, charts y audio
│   │   ├── input_manager.gd     acciones de carril y reasignación
│   │   ├── settings_manager.gd  configuración persistente y buses de audio
│   │   ├── save_manager.gd      récords (user://records.json)
│   │   └── sfx.gd               efectos de sonido con pool
│   ├── core/                datos: NoteData, ChartData, SongData, Judgement, LaneColors
│   ├── gameplay/            rhythm_manager, note_manager, score_manager,
│   │                        gameplay, highway, fret, note, hud, stage_background, pause_menu
│   └── ui/                  menús, menú arcade reutilizable, barras, línea de errores
├── assets/                  sprites, fondos, efectos, fuente bitmap, audio, tema
├── songs/                   canciones de demostración
└── tools/
    ├── generate_assets.gd   genera todo el arte, la fuente, los sonidos y las canciones demo
    ├── autotest.gd          prueba automática (recorre pantallas y juega una canción)
    └── autotest_driver.gd
```

**Flujo de un frame de juego** (`gameplay.gd`): `RhythmManager.update()` →
`NoteManager.update(t)` (aparición, fallos, notas largas, posiciones) → autopista,
fondo y HUD. La entrada (`_input`) llama a `NoteManager.try_hit()` /
`release()`. Los resultados llegan por señales a `ScoreManager` y al HUD.

## Herramientas

Para regenerar los assets (por ejemplo, después de cambiar colores o sprites en
el generador):

```powershell
& "$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --script res://tools/generate_assets.gd
```

Con `-- --only=gfx`, `-- --only=sfx` o `-- --only=songs` generas solo una parte.
Si regeneras las canciones demo, **se sobrescriben** sus charts.

El juego trae **33 canciones de demostración** (3 originales + 30 de la lista
`EXTRA_SONGS` del generador). Cada una combina tempo (88 a 180 BPM), escala
(menor, dórica, frigia, armónica, mayor, mixolidia), progresión de acordes,
estilo de batería (*four*, *half*, *break*, *disco*), bajo (*eighths*, *octaves*,
*gallop*, *synth*) y onda del lead (*square*, *saw*, *tri*, *sine*).

- Para crear más, añade una fila a `EXTRA_SONGS`.
- `-- --only=songs --song=<id>` genera solo esa canción.
- `-- --only=songs --extra` genera solo las 30 adicionales.
- Las canciones ocupan unos 97 MB porque son WAV sin comprimir; Godot las
  comprime al importarlas y exportarlas.

Prueba automática (abre una ventana, juega *Neon Pulse* en experto fallando
1 de cada 23 notas a propósito y guarda capturas en `user://autotest/`):

```powershell
& "$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --path . --script res://tools/autotest.gd
```

## Ideas para ampliar

- Sustituir los sprites generados por arte dibujado a mano: mismos nombres y
  tamaños en `assets/`.
- Soporte de mando: añadir eventos `InputEventJoypadButton` en `InputManager`.
- *Star power* / overdrive, HOPOs (notas sin rasgueo) y editor visual de charts.
- Importar charts `.chart` de Clone Hero con un conversor a este JSON.
