<p align="center"><img src="docs/img/logo.png" alt="Tehkan World Cup" width="420"></p>

<h1 align="center">Editor Tehkan World Cup</h1>

Editor web para personalizar el arcade **Tehkan World Cup** (1985) y jugarlo en MAME. Puedes cambiar los equipos y sus equipaciones, el estado del campo en cada partido, el balón, los controles y la pantalla de inicio. Al terminar te descargas un paquete listo para jugar.

Todo funciona en tu navegador: la ROM no se sube a ningún sitio y tus ROMs originales no se modifican.

![Cómo se usa](docs/img/flujo.svg)

> **Este repositorio no incluye ninguna ROM.** Necesitas tu propia copia de `tehkanwc.zip` (Tehkan World Cup, set 1 de MAME).

## Empezar en 1 minuto

1. Abre **`index.html`** en el navegador. Funciona sin conexión; con GitHub Pages también se puede usar desde una dirección web.
              https://jacaba1.github.io/editor-tehkanwc/
2. La primera vez, pulsa en el recuadro y elige tu `tehkanwc.zip` original. El editor comprueba que es la versión correcta y la recuerda para las siguientes veces.
3. Elige una plantilla (Mundial, Champions League, La Liga…) y cambia lo que quieras. Para cambiar un equipo, elígelo de la lista por liga y equipo.
4. En **5 · Descarga**, ponle un nombre a tu versión y pulsa **Descargar paquete para MAME**.
5. Descomprime el paquete en la carpeta de MAME (donde está `mame.exe`) y haz doble clic en `jugar_<nombre>.bat`.

La guía completa, con capturas de cada apartado, está en **[docs/GUIA.md](docs/GUIA.md)**.

## Qué se puede cambiar

| | Característica | Detalle |
|---|---|---|
| 👕 | **9 equipos** | Tu equipo (jugador 1), jugador 2 y los 7 rivales: nombre de 3 letras y color del nombre en el marcador. |
| 🎽 | **Equipaciones** | Camiseta lisa, con rayas verticales u horizontales o con banda diagonal (como mucho dos de estos tipos de franja en cada versión). También pantalón, medias, piel, pelo y la equipación del portero. |
| 🖼️ | **Fotos** | La foto de presentación de cada equipo y la foto de la pantalla de victoria salen con las equipaciones que elijas. |
| 🏅 | **Logo y copa** | Logo de título y copa del juego originales (World Cup), de la Champions League, de la Premier League o de la Liga española. |
| 🏆 | **Campeonato** | De 1 a 14 partidos, con el rival de cada uno a tu elección. Se pueden repetir rivales. |
| 🌧️ | **Campo** | En cada partido el campo puede estar normal, con lluvia (manchas de barro), con barro con charcos (manchas marrones y charcos azul claro), con nieve leve o completamente nevado. Tú decides dónde salen las manchas, cuántas hay y cuánto frenan. |
| 🌱 | **Césped** | En cada partido, césped corto (verde más claro, jugadores y balón un 10 % más rápidos), normal, alto (más oscuro, un 10 % más lentos) o muy alto (aún más oscuro, un 20 % más lentos), o seco (verde amarillento, un 15 % más rápidos). |
| 🤕 | **Resbalones** | Si el jugador con el balón pisa demasiado tiempo el barro, los charcos o la nieve leve, se cae deslizándose y pierde el balón. Se puede desactivar o elegir pocos, normales o muchos (en «Muchos» se resbalan a menudo). |
| ⚽ | **Balón** | Color del balón y de sus manchas, el mismo en todos los partidos o uno distinto en cada partido. |
| 🎮 | **Pase corto** | Toque rápido para pase raso, mantener para pase bombeado y mantener más para tiro fuerte. |
| ⚽ | **Largo del pase raso** | Normal, +10 %, +20 % o +30 % más largo. Solo cambia tus pases, no los de la máquina. |
| 🎯 | **Pase bombeado** | Más corto o más largo (de −50 % a +50 %, en pasos de 10), o que llegue más lejos cuanto más mantengas el botón. |
| 🌀 | **Tiros con efecto** | Tras chutar, mueve el control hacia un lado y el balón se curva. |
| 🦵 | **Entradas** | Cuando el rival tiene el balón, pulsa el botón y tu jugador se tira al suelo a por él. |
| 🤝 | **Juntos contra la máquina** | Dos personas en el mismo equipo contra la CPU, cada una con su futbolista. |
| 📋 | **Plantillas** | 14 plantillas listas: Eurocopa, Mundial, Champions League, las ligas de España (también con el Barcelona o el Atlético como jugador 1), Inglaterra, Francia, Italia, Alemania, Portugal, Brasil y Argentina. |
| 📚 | **Lista de equipos** | Unos 200 equipos con su equipación: eliges liga y equipo y se rellena solo. |
| 💾 | **Guardar y cargar** | Tus equipos se guardan en un archivo `.json` para seguir otro día. |

## Así queda en el juego

| Presentación de los equipos (rayas verticales del Barcelona, el Atlético y Racing) |
|---|
| ![Presentación](docs/img/juego_liga.png) |

| Campo con barro, nieve leve y campo nevado | Pantalla de victoria con la equipación elegida |
|---|---|
| ![Campo](docs/img/juego_campo.png) | ![Victoria](docs/img/juego_victoria.png) |

**Barro con charcos y césped corto, nieve leve con césped muy alto, y un jugador que se resbala en el barro:**

![Charcos, césped y resbalones](docs/img/juego_charcos.png)

**Los jugadores en el campo**, con rayas verticales, rayas horizontales y banda diagonal:

![Rayas en los jugadores](docs/img/juego_rayas.png)

## Controles nuevos

![Pase corto](docs/img/controles.svg)

![Tiros con efecto](docs/img/efecto.png)

![Juntos contra la máquina](docs/img/juntos.svg)

## Requisitos

- Un navegador actual: Chrome, Edge, Firefox o Safari.
- MAME, en cualquier versión reciente.
- La ROM original `tehkanwc.zip`.

MAME avisa de que el checksum no coincide. Es normal: pulsa una tecla y el juego arranca. Por eso hay que abrirlo con el `.bat`, porque el menú de MAME no deja arrancar ROMs modificadas.

## Para desarrolladores

`index.html` es el editor completo en un solo archivo y se genera con:

```
python3 src/build.py
```

El código fuente, el código Z80 que se añade al juego y las herramientas de prueba están explicados en **[docs/TECNICO.md](docs/TECNICO.md)**.

## Aviso legal

Tehkan World Cup es © 1985 Tehkan Ltd. (actual Koei Tecmo). Este proyecto no está afiliado con ellos. No distribuye ninguna ROM ni datos del juego: el editor solo modifica la copia que tú cargas, dentro de tu navegador. El logotipo y el nombre Tehkan World Cup pertenecen a sus propietarios y se usan solo para identificar el juego.

**Uso responsable.** Usa este editor solo con una copia de la ROM que tengas derecho a usar según las leyes de tu país. Este repositorio no incluye ni enlaza ROMs.
