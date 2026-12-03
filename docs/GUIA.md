# Guía del editor

Antes de empezar cargas la ROM original una sola vez. Después el editor tiene cinco apartados, que puedes hacer en el orden que quieras.

[← Volver al inicio](../README.md)

---

## Antes de empezar: carga la ROM original

![Carga la ROM](img/editor_rom.png)

Pulsa en el recuadro o arrastra tu `tehkanwc.zip` encima.

- Tiene que ser la ROM **original**, el set `tehkanwc` de MAME (Tehkan World Cup, set 1). El editor comprueba los archivos y avisa si alguno no coincide.
- La ROM no sale de tu ordenador: se lee y se modifica dentro del navegador.
- El navegador la recuerda. La próxima vez que abras el editor, este paso no aparece y empiezas directamente en las plantillas. Para usar otra ROM, pulsa **cambiar ROM**, arriba junto al título.

---

## 1 · Empieza desde una plantilla

![Plantillas](img/editor_plantilla.png)

| Plantilla | Jugador 1 | Jugador 2 | Rivales (el último es la final) |
|---|---|---|---|
| **Original** | RED | BLU | SCO, ENG, BRA, FRA, NED, ARG, FRG |
| **Eurocopa** | España | Italia | Croacia, Bélgica, Países Bajos, Portugal, Italia, Francia, Alemania |
| **Mundial** | España | Brasil | Marruecos, Portugal, Uruguay, Inglaterra, Brasil, Alemania, Argentina |
| **Champions League** | Real Madrid | PSG | Sporting CP, Dortmund, Inter, Manchester City, Juventus, Bayern, PSG |
| **La Liga (ESP)** | Real Madrid | Barcelona | Getafe, Celta, Villarreal, Real Sociedad, Betis, Atlético, Barcelona |
| **La Liga (ESP) - Barcelona** | Barcelona | Real Madrid | Getafe, Celta, Villarreal, Real Sociedad, Betis, Atlético, Real Madrid |
| **La Liga (ESP) - Atlético de Madrid** | Atlético | Barcelona | Getafe, Celta, Villarreal, Real Sociedad, Betis, Real Madrid, Barcelona |
| **Premier League (ENG)** | Liverpool | Manchester City | Newcastle, Tottenham, Manchester United, Aston Villa, Chelsea, Arsenal, Manchester City |
| **Ligue 1 (FRA)** | PSG | Marsella | Le Havre, Lyon, Rennes, Nantes, Lille, Marsella, Mónaco |
| **Serie A (ITA)** | Juventus | Milan | Atalanta, Fiorentina, Atalanta, Milan, Roma, Napoli, Inter |
| **Bundesliga (GER)** | Bayern | Dortmund | Stuttgart, Eintracht, Wolfsburgo, Werder Bremen, Leipzig, Leverkusen, Dortmund |
| **Liga Portuguesa (POR)** | Oporto | Benfica | Rio Ave, Estrela da Amadora, Estoril, Vitória Guimarães, Braga, Sporting CP, Benfica |
| **Liga Brasileña (BRA)** | Flamengo | Corinthians | Santos, Grêmio, Internacional, Atlético Mineiro, São Paulo, Fluminense, Palmeiras |
| **Liga Argentina (ARG)** | Boca Juniors | River Plate | Racing, Estudiantes, San Lorenzo, Newell's, Rosario Central, Independiente, River Plate |

La plantilla reemplaza **todos** los equipos. Después puedes cambiar cualquier cosa. Las plantillas salen de [tools/plantillas/plantillas_tehkan.xlsx](../tools/plantillas/plantillas_tehkan.xlsx).

---

## 2 · Edita los equipos

![Edita los equipos](img/editor_equipos.png)

Arriba hay una pestaña por equipo: **Jugador 1** (tu equipo en el campeonato), **Jugador 2** (el rival en el modo de 2 jugadores) y los **Rivales 1 a 7**. Los cuadraditos de cada pestaña muestran sus colores.

| Campo | Qué hace |
|---|---|
| **Elegir de la lista** | Primero eliges la liga o grupo y después el equipo. Rellena de golpe el nombre, el color del nombre y la equipación (también la del portero). Hay unos 200 equipos: las ligas de las plantillas, otros clubes de la Champions, las 10 mejores selecciones de Europa y del resto del mundo, y los equipos originales del juego. |
| **Nombre** | Tres letras (A-Z). Salen en el marcador, en la presentación y en el resultado final. |
| **Color del nombre** | Color de las letras en el marcador. |
| **Camiseta** | Color principal y dibujo: lisa, rayas verticales, rayas horizontales o banda diagonal. |
| **Color rayas / Color banda** | Segundo color de la camiseta. Solo aparece si eliges un dibujo. |
| **Pantalón, Medias** | Colores. El botón «original» deja el color que traía el juego. |
| **Piel, Pelo** | Si no los tocas, se quedan como en el original. |
| **Portero** | Camiseta, pantalón y medias del portero. Si no los cambias, el pantalón y las medias son los del equipo. |
| **Colores originales de este equipo** | Deshace los cambios de ese equipo. |

A la derecha ves cómo queda: los jugadores en el campo, el portero, la foto de presentación y el nombre en el marcador.

Límites del juego original:

- En una misma versión puede haber como mucho **dos tipos de dibujo distintos**. Por ejemplo, rayas verticales y banda sí, pero no las tres a la vez. El editor lo recuerda con un aviso encima de los equipos, y si eliges un tercer tipo la camiseta queda lisa.
- En la **foto de presentación** solo se ven las rayas verticales. Los demás dibujos salen lisos.
- En la **foto de la pantalla de victoria** se ven las rayas verticales y las horizontales. La banda diagonal sale lisa.

---

## 3 · Campeonato, balón y campo

![Campeonato, balón y campo](img/editor_campo.png)

### Balón
Elige el color del **balón general** y el de sus manchas. La vista previa lo muestra en todos sus tamaños. Es el balón de todos los partidos, salvo los que tengan uno propio.

En la lista de partidos, a la derecha de cada fila, hay dos colores más: el balón y las manchas de **ese partido**. Al cambiarlos, ese partido usa su propio balón y aparece el botón «General» para volver al balón general.

### Partidos del campeonato
- Elige cuántos partidos tiene el campeonato, de **1 a 14**. El último es siempre la final.
- En cada partido eliges el **rival**. Puedes repetir equipos.
- La fila **2 jugadores** es el campo del partido uno contra otro.

### Estado del campo
Cada partido puede tener su propio campo:

| Estado | Qué pasa |
|---|---|
| **Normal** | Césped normal. |
| **Lluvia (barro)** | Manchas de barro marrón claro. Eliges **dónde** salen (repartidas, en las áreas, en el centro, por las bandas, o áreas y centro) y **cuántas** (de muy pocas a muchísimas). |
| **Barro con charcos** | Manchas de barro marrón y charcos de agua azul claro, con las mismas opciones que la lluvia y sus propios ajustes («Charcos»). |
| **Nieve leve** | Manchas de nieve, con las mismas opciones que la lluvia. |
| **Campo nevado** | Todo el campo cubierto de nieve. |

Al lado del estado eliges el **césped** de ese partido:

| Césped | Qué pasa |
|---|---|
| **Corto** | Verde más claro. Los jugadores corren un 10 % más rápido y el balón rueda alrededor de un 10 % más lejos. |
| **Normal** | Como en el original. |
| **Seco** | Verde amarillento. Los jugadores corren un 15 % más rápido y el balón rueda bastante más lejos que en el corto. |
| **Alto** | Verde más oscuro. Los jugadores van un 10 % más lentos y el balón rueda un 10 % menos. |
| **Muy alto** | Verde aún más oscuro. Los jugadores van un 20 % más lentos y el balón rueda un 20 % menos. |

Los balones por alto no cambian. En el campo nevado no se ve el color del césped, pero sí cuenta para la velocidad.

La vista de la derecha muestra el campo del partido que estás cambiando.

![El campo en el juego](img/juego_campo.png)

![Charcos, césped y resbalones](img/juego_charcos.png)

### Barro, charcos y nieve
- **Conducir**: cuánto más lento va el jugador que lleva el balón al pisar barro, charcos o nieve. El máximo es un 35 %.
- **Balón**: cuánta velocidad pierde el balón al rodar por encima en medio segundo.
- **Se pierde el balón** (barro y charcos): si entras conduciendo en una mancha, se te escapa el balón.
- **Resbalones**: si el jugador que lleva el balón se queda demasiado tiempo pisando barro, charcos o nieve leve, se resbala: cae al suelo deslizándose, como en una entrada, y pierde el balón. El tiempo se va sumando mientras siga con el balón, aunque salga de la mancha y vuelva a entrar. Con «Pocos» tiene que pisar más tiempo; con «Muchos», muy poco. En el campo nevado no hay resbalones.
- En el campo nevado, los efectos de la nieve se aplican en todo el campo.

---

## 4 · Opciones

![Opciones](img/editor_opciones.png)

### Logo y copa
Elige qué logo y qué copa salen en el juego:

| Opción | Qué cambia |
|---|---|
| **Originales (World Cup)** | Nada: el logo «Tehkan World Cup» y la copa del Mundial, como en el original. |
| **Champions League** | Logo «Tehkan Champions League» y la copa de la Champions. |
| **Premier League** | Logo «Tehkan Premier League» y la copa de la Premier. |
| **Liga española (LaLiga)** | Logo «Tehkan LaLiga Cup» y la copa de la Liga. |

Debajo del selector se ve una captura de ejemplo de la opción elegida. El logo grande sale en la pantalla de título; el pequeño, en la pantalla de la copa y en la de victoria. La copa sale en la pantalla de presentación («World Football Championship»). La copita que levantan los jugadores en el dibujo de victoria sigue siendo la original.

![Champions League: título, copa y victoria](img/logo_champions.png)

![Premier League: título, copa y victoria](img/logo_premier.png)

![Liga española: título, copa y victoria](img/logo_laliga.png)

### Pase corto
![Pase corto](img/controles.svg)

### Largo del pase raso
Solo funciona con el pase corto activado. Cambia cuánto llega el balón con el toque rápido.

| Opción | Qué pasa |
|---|---|
| **Normal** | Como el original. |
| **+10 % / +20 % / +30 %** | El balón sale más fuerte y rueda más lejos: un 10, 20 o 30 % más de distancia. |

Solo cambia tus pases. Los pases de la máquina siguen igual. Se suma al efecto del césped (el corto ya hace que el balón ruede más).

### Pase bombeado
Solo funciona con el pase corto activado.

| Opción | Qué pasa |
|---|---|
| **−50 % … +50 %** | Todos los pases bombeados van más cortos o más largos que en el original. «Normal» es como el original. |
| **Según lo que mantengas el botón** | Si sueltas el botón justo cuando sale el pase bombeado, el balón llega un 40 % más corto. Cuanto más lo aguantes, más lejos llega, hasta un 40 % más largo. Si lo mantienes más todavía, ya es tiro fuerte. |

El balón sube más alto y está más tiempo en el aire, por eso llega más lejos. La velocidad hacia delante no cambia.

### Entradas
Cuando el rival tiene el balón, pulsa el botón y tu jugador se tira al suelo a por él.

### Tiros con efecto
Justo después de un tiro o de un pase bombeado, mueve el control hacia un lado y el balón se curva hacia ese lado. Si no lo mueves, sale recto. Hay cuatro niveles: sin efecto, suave, normal y fuerte.

![Trayectorias con efecto](img/efecto.png)

### Botón de 2 jugadores
![Juntos contra la máquina](img/juntos.svg)

- **Uno contra otro (original)**: el botón de 2 jugadores es un partido entre dos personas.
- **Juntos contra la máquina**: el botón de 2 jugadores empieza el campeonato con los dos mandos en tu equipo. Cada mando lleva a un futbolista distinto, y el del segundo jugador también tiene su cursor. Si uno le pasa el balón al futbolista del otro, cada uno sigue con el suyo. Los compañeros pueden quitarse el balón al chocar. El botón de 1 jugador funciona como siempre.

---

## 5 · Descarga

![Descarga](img/editor_descarga.png)

| Botón | Qué descarga |
|---|---|
| **Descargar paquete para MAME (.zip)** | Todo lo necesario para jugar: `jugar_<nombre>.bat`, `LEEME_<nombre>.txt` y la carpeta `tehkan_<nombre>/` con la ROM modificada. |
| **Solo tehkanwc.zip** | Solo la ROM modificada, para usarla a tu manera. |
| **Guardar mis equipos (.json)** | Guarda todo lo que has configurado en un archivo. |
| **Cargar equipos (.json)** | Recupera un archivo guardado antes. |

**Nombre de la versión** se usa en los nombres de los archivos. Así puedes tener varias versiones a la vez, por ejemplo `jugar_liga.bat` y `jugar_mundial.bat`.

### Cómo jugar
1. Descomprime el paquete **dentro de la carpeta de MAME**, donde está `mame.exe`.
2. Haz doble clic en `jugar_<nombre>.bat`. Usa su propia carpeta `tehkan_<nombre>` y no toca tu `roms\tehkanwc.zip`.
3. MAME avisa de que el checksum es incorrecto. Es normal: pulsa una tecla y el juego arranca.
4. No lo abras desde el menú de MAME, porque ahí rechaza las ROMs modificadas.

En Linux o macOS no se usa el `.bat`. Ejecuta el mismo comando desde la carpeta de MAME:

```
mame tehkanwc -rompath "tehkan_<nombre>;roms" -skip_gameinfo
```

---

## Preguntas frecuentes

**El editor dice que la ROM no es la original.** El editor solo acepta el set `tehkanwc` original. Otros sets del juego o ROMs ya modificadas no valen.

**¿Puedo jugar 4 personas?** No. La máquina solo tiene dos controles.

**He cambiado la ROM y en MAME sigue igual.** Comprueba que lo abres con el `.bat` del paquete nuevo y no desde el menú de MAME.
