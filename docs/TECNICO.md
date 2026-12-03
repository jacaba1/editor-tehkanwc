# Documentación técnica

Cómo está hecho el editor y qué cambia en la ROM, para quien quiera modificarlo o ampliarlo.

[← Volver al inicio](../README.md)

## Estructura del repositorio

```
index.html            editor completo en un solo archivo (generado; es lo que usa la gente)
src/
  page.html           interfaz (HTML + CSS + JS de la página)
  core.js             motor: lee la ROM, aplica los cambios y genera el zip (sin dependencias)
  presets.js          plantillas y lista de equipos (generado desde el Excel)
  build.py            une todo en index.html
  *.asm               código Z80 que se añade al juego
  mk_templates.py     ensambla los .asm y genera los .hex
  code_*.hex          código Z80 ya ensamblado (lo usa build.py)
  header_logo.webp    logotipo de la cabecera de la página
  grass.png           césped del fondo de la página (16x32, sacado de una captura del juego)
  brands.json         logos y copas de la Champions, la Premier y la Liga (de tools/logo_copa/build_brand.py)
  vic_chars.json      cambios en los gráficos de la pantalla de victoria (XOR, sin datos de la ROM)
  vic_shirt.json      posiciones de las camisetas en esa pantalla
  photo_tiles.txt     tiles de la foto de presentación
tools/
  wbuild.js           genera una ROM desde la línea de órdenes (Node)
  plantillas/         Excel de plantillas y equipaciones, y gen_presets.py que crea src/presets.js
  logo_copa/          conversión de las imágenes de logo y copa a parches de la ROM
  victoria/           análisis de la pantalla de victoria
  pruebas/            scripts Lua de MAME usados para probar
docs/                 esta documentación y sus imágenes
```

## Compilar

```
python3 src/build.py                      # genera index.html
```

Solo hace falta ensamblar el código Z80 si cambias algún `.asm`. Necesitas `z80asm`; en Debian o Ubuntu está en el paquete `z80asm`:

```
cd src && python3 mk_templates.py         # regenera code_template3.hex, code_weather.hex y code_coop.hex
```

`mk_templates.py` muestra las direcciones y desplazamientos de las etiquetas. Si cambian, hay que actualizar las constantes de `core.js` (`OTAB_OFF`, `SPRATE_OFF`, `SPOWN_OFF`, `CCHK`…).

Las plantillas y la lista de equipos se editan en `tools/plantillas/plantillas_tehkan.xlsx` (hojas «Plantillas» y «Equipaciones»). Después de guardarlo en Excel, que calcula las fórmulas, ejecuta:

```
python3 tools/plantillas/gen_presets.py tools/plantillas/plantillas_tehkan.xlsx src/presets.js
python3 src/build.py
```

Para generar una ROM sin navegador, pon los archivos originales sin comprimir en `rom/`, que está excluida del repositorio, y ejecuta:

```
python3 src/build.py
node tools/wbuild.js liga salida/tehkanwc '{}'
```

## Cómo funciona

`core.js` expone `TehkanCore.build(files, cfg)`. Recibe los archivos de la ROM y la configuración (el mismo objeto que se guarda en el `.json`) y devuelve los archivos modificados. La página solo se encarga de la interfaz, de las vistas previas y de leer y escribir los zip.

### Hardware

| CPU | ROM | Notas |
|---|---|---|
| Principal | `twc-1` + `twc-2` + `twc-3` (0000-BFFF) | Sin hueco libre útil. |
| Secundaria | `twc-4` | Libre de 0x5024 a 0x7FFF: ahí va el código nuevo. |
| Gráficos | `twc-12` (caracteres), `twc-7/8` (sprites), `twc-9/11` (fondo) | |

Paletas en formato xBGR444 big-endian. La RAM compartida está en C800-CFFF. La CPU principal mantiene la secundaria en reset entre partidos.

### Qué cambia cada opción

| Opción | Cambios |
|---|---|
| Equipaciones | Paletas de sprites de cada equipo y del portero; paletas de las fotos de presentación. Las rayas se dibujan en los sprites y en los tiles de la foto. |
| Pantalla de victoria | Paletas de caracteres 9-13 (solo se usan ahí). El pantalón compartía el blanco con el muro, así que se redibujan 49 caracteres para separarlo. Las camisetas de rayas se redibujan en 106 caracteres. |
| Nombres | Textos de la ROM y glifos girados del marcador en `twc-12`. |
| Pase corto | Cambia la decisión de pase, globo o tiro según el tiempo pulsado. |
| Largo del pase raso | El pase raso humano (main 65D1 y 65E3) toma la velocidad de la tabla 663F según la componente del control (0..13 tras normalizar). Se copia una tabla de 16 entradas escalada por √(1+p) en main 10B3-10D2 (copia en ROM de la paleta de fondo 14, que no se usa) y se cambian los dos `ld hl,663Fh`. Como el balón frena a ritmo constante, la distancia crece con el cuadrado de la velocidad: medido en MAME, 86 → 94 / 103 / 111 píxeles (+9 / +20 / +29 %). Los pases de la CPU usan la tabla original. |
| Pase bombeado | La velocidad vertical del globo humano (main 66EC, 108 en el original) se lee de un byte de RAM libre (C5F0). Lo escribe un código de 13 bytes en main 6548, que aprovecha el hueco que deja el pase corto: `V = A − r·S`, donde r son los frames que faltaban para el tiro fuerte al soltar el botón. Con S = 0 la fuerza es fija. |
| Efecto | Rutina en RAM compartida que curva la velocidad del balón tras el tiro. |
| Entradas | Pone al jugador humano en el estado de entrada que usa la CPU. |
| Campo y balón | Código en la CPU secundaria (en 7a00; en 5408 queda un salto) que pinta barro, charcos y nieve por partido, frena al balón y al jugador y cambia la paleta del balón. Los charcos de agua usan la paleta 13 del fondo, libre durante los partidos; `BLUET` (7e00, 32 bytes por partido) dice qué bloques de 4×4 tiles son agua. El césped (bits 4-6 de cada byte de `WCFG`: 0 corto, 1 normal, 2 alto, 3 muy alto, 4 seco) cambia los verdes de las paletas 0 y 11, empuja o frena el balón cuando rueda y multiplica la velocidad de los 22 jugadores (×1,094, ×1,141, ×0,906 o ×0,781; en el seco el balón recibe además el empuje del corto cada dos fotogramas) cada vez que el juego la cambia y se mantiene dos fotogramas (copias en la RAM de la secundaria, C250-C2FF; las variables del campo van en C300-C304, porque C241-C247 son del modo «Juntos»). Los resbalones cuentan los fotogramas del jugador con el balón sobre una mancha (la cuenta solo vuelve a cero cuando el balón queda suelto: 40, 24 o 12 fotogramas) y lo ponen en el estado de entrada (6) ya iniciado. El balón de cada partido (15 × 7 colores en `BALLT`, sub 5310) se copia cada fotograma a la paleta 6 de sprites (DAC2), según el partido en juego. |
| Campeonato | Contador de partidos y tabla de rivales propia; la secundaria indica el rival a la principal. |
| Juntos | Diez puntos de lectura del mando cambiados para que dos jugadores del mismo equipo sean humanos; la CPU secundaria elige el futbolista del segundo jugador y dibuja su cursor. |
| Logo y copa | Logo de título: tiles de fondo 0x300-0x3FF (el juego nunca los muestra), paleta 13 del fondo y registros de filas nuevos en la ROM secundaria (lista en 5040, filas en 5600; el puntero de la lista está en 4958). Logo pequeño: tiles 0x1B0-0x1FF y 0x135-0x139, mapas en main 285A y sub 4D9F (pantallas de la copa y de victoria). Copa: los tiles de la copa original (0x181-0x1DD), mapas de 4×20 en main BCC7 y sub 4D91, paleta 12 del fondo (el texto de esa pantalla conserva los colores 1 y 15). |

## Pruebas

Las pruebas se hicieron con MAME 0.264 sin pantalla (`-video none`) y scripts Lua (`-autoboot_script`). Las ROMs modificadas necesitan `skip_warnings 1` en `ui.ini`.

| Script | Qué comprueba |
|---|---|
| `vic.lua` | Fuerza ganar la final y saca capturas de la pantalla de victoria (con `"matches":{"n":1}`). |
| `champ2.lua` | Recorre el campeonato ganando cada partido y registra el rival y el campo de cada uno. |
| `slip.lua` | Resbalones: cuándo se caen los jugadores y su estado. |
| `roll.lua`, `fric.lua`, `pspeed.lua` | Velocidad del balón y de los jugadores según el césped. |
| `stabc.lua`, `stabs.lua`, `stabt.lua` | Estabilidad del modo «Juntos»: jugadores perdidos, saltos del balón y robos entre compañeros. |
| `coopt.lua` | Dirección del segundo jugador. |
| `fgscan.lua`, `codescan.lua` | Qué paletas y caracteres usa cada pantalla. |

Ejemplo:

```
OUTD=$PWD mame tehkanwc -rompath salida -video none -sound none -nothrottle -autoboot_script tools/pruebas/vic.lua
```
