# System.Crash() · build jugable 1.0

Roguelite de plataformas y disparos en 360° para Godot 4.7. El edificio se corrompe, la IA lo reconstruye y el programador vuelve a empezar cada vez que muere.

## Cómo jugar

```bash
godot --path . 
```

También se puede abrir el proyecto desde el editor de Godot 4.7 y ejecutar `scenes/ui/main_menu.tscn`.

La build Linux exportada está en `build/linux/SystemCrash.x86_64`.

### Controles

| Acción | Teclado / ratón |
| --- | --- |
| Mover | `A` / `D` o flechas |
| Saltar / doble salto | `Espacio`, `Z` o flecha arriba |
| Agacharse | `S` o flecha abajo |
| Disparar | clic izquierdo o `J` |
| Dash | `Shift` o `K` |
| Interactuar / comprar | `E` |
| Pausa | `Esc` |

## Contenido

- Prólogo jugable sin combate: exploración de la oficina y primera conversación con la IA antes de que se revele.
- Mundo abierto continuo: los cuatro sectores (oficina, ciudad, data center y kernel) viven en una sola escena de 64.000 px. Se camina de una sala a otra sin portales ni pantallas de carga.
- 36 salas conectadas por pasillos físicos, con puertas, entregas y compuertas de seguridad. Cada sector tiene una recepción-refugio, cinco salas de combate, tienda, tesoro y secreto. La compuerta del despacho se abre al limpiar cuatro salas; la del siguiente sector, al derrotar a todos sus jefes.
- Interiores reales dibujados por código: recepción, open space con escritorios y monitores, archivo, mercado, imprenta, servidores, baños con inodoros y lavabos, cocina y sala de juntas. Muros, suelos y entrepisos tienen colisión sólida; mesas, sillas, plantas y estanterías usan colisión de un solo sentido: se puede saltar por debajo y aterrizar arriba.
- Cinco tipos de sala: combate, tesoro, tienda, secreto y jefe. Los secretos están detrás de paredes agrietadas que se rompen a tiros.
- Enemigos de la IA: virus, centinelas, cargadores, divisores, francotiradores, orbitadores, generadores, drones explosivos, centinelas de rayo y blindados. No son robots: son procesos con forma.
- Dificultad adaptativa y modos NORMAL / DIFÍCIL / PESADILLA. La amenaza mide daño, cadencia, malware, arma, personaje e integridad. Los modos altos aceleran y mejoran la puntería enemiga, y añaden uno o dos jefes extra por sector.
- Cuatro jefes con dos fases: Administrador de Tareas, El Enjambre, Firewall y Singularidad. En DIFÍCIL y PESADILLA se encadenan jefes extra en el mismo despacho.
- Seis personajes jugables y cuatro armas. Los nuevos fichajes y armas se alquilan por una partida con datos residuales; los desbloqueos antiguos del perfil se conservan.
- Diez bugs/malware con sinergias: aimbot, dash que atraviesa paredes, rastro tóxico, i-frames, multi-threading, explosiones, perforación, drenaje, escudo e imán.
- Integridad y barra de corrupción en lugar de corazones. Al perder integridad el sprite del jugador pierde piezas y se corrompe; caer fuera del mapa cuesta integridad y devuelve al acceso del sector. Récords, secretos, bugs descubiertos y finales quedan en el perfil local.
- Combate con peso: retroceso del arma y de la cámara, fogonazo, capa de graves en los SFX y EQ de graves en el bus de efectos. Las balas atraviesan muros y muebles, pierden daño con la distancia y se desintegran al llegar a su alcance. El railgun y la SMG tienen más alcance y abren más la cámara; la escopeta pierde daño rápido.
- Movimiento frenético: más velocidad, salto más alto, dash-parpadeo y cámara contextual que se aleja al saltar o hacer dash y se acerca al agacharse.
- Centinelas de rayo con contador visible: la línea de aviso se llena, un anillo rodea al jugador y una cuenta atrás marca el disparo aunque el enemigo esté fuera de cámara. Los blindados tienen armadura y aguantan más proyectiles.
- Agacharse desliza, baja la hitbox para esquivar disparos a la altura del torso y reduce la dispersión del arma.
- Más enemigos por sala y con cadencias más cortas; el jugador compensa con cadencia, movilidad y parpadeo.
- Cinemáticas pregrabadas en `.ogv` (intro de archivo, transición a ciudad, data center, kernel y dos finales), generadas con Python y ffmpeg.
- Arte de fondos, iconos y variantes de personaje generado con Python/Pillow a partir del sprite original del protagonista. La silueta y el diseño del personaje se mantienen en gameplay, menú, iconos y cinemáticas.
- Sprite del dron de datos y arte del jefe El Enjambre generados con Gemini usando el sprite del juego como referencia de estilo. Hoja de referencia del personaje y arsenal en `art/reference/player_arsenal_reference.png` para futuras tandas de sprites.
- SFX sintetizados con Python: disparos con cuerpo, impactos pop, explosiones y UI. Sin cuadradas de 8 bits.
- Música CC0 de OpenGameArt para menú, oficina, ciudad, data center, kernel y jefe; loops CC0 de servidores, ventiladores, refrigerante y ambiente. Créditos en `audio/music/LICENSE.txt` y `audio/ambience/LICENSE.txt`.

## Estructura

```
scripts/autoload/     GameState (perfil + run) y AudioManager
scripts/game/         mundo abierto, plano de sectores, arte de salas, enemigos, jefes, tienda, secretos
scripts/player/       movimiento, cámara contextual, corrupción y disparo
scripts/ui/           menú, HUD, cinemáticas y pantalla final
art/bg/               fondos por mundo y arte del menú
art/cinematics/       videos .ogv
audio/                música y efectos
tests/                pruebas headless y capturas
tools/                generadores Python de arte, audio y video
```

## Regenerar arte, audio y cinemáticas

Requiere Python 3 con Pillow y `ffmpeg` con libtheora/libvorbis.

```bash
python3 tools/make_art.py
python3 tools/make_audio.py
python3 tools/make_cinematics.py
```

El sprite original del protagonista se reutiliza como fuente; no se redibuja. Las variantes de personaje conservan la silueta y solo cambian la paleta.

## Pruebas

```bash
./tools/run_tests.sh
```

Las pruebas cubren estado de partida, compras, bugs, personajes, armas, mundo abierto sin portales, compuertas físicas, dificultad adaptativa, flujo de combate/jefe/tienda/tesoro/secreto, oleadas, movimiento y carga de recursos.

## Créditos

Diseño, programación y dirección: proyecto System.Crash(). El sprite del protagonista proviene del arte original del proyecto; fondos, iconos, variantes, audio y videos se generaron por código para esta build.
