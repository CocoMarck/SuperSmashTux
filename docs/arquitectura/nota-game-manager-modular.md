# Nota: GameManager modular

> **Regla de arquitectura.** El `GameManager` **no debe ser un monolito**. Cada concern de la partida
> vive en su propio módulo, dentro de `scripts/match/`. Este documento define qué módulos existen,
> cuáles faltan, y cómo se hablan entre ellos.

Reemplaza la idea vieja de "un manager que hace todo" (su nota se eliminó; queda en el historial de git).

## `GameManager` es el mapa

`GameManager` es el script del **nodo raíz de cada mapa** (`Main` en `map1.tscn`), no un autoload ni un manager global. Cada mapa lo trae y debe incluir: `PlayArea` (`Area3D` con caja), `SpawnPoint1..4`, un nodo `LivesManager`, un nodo `MatchTime` y un nodo `MatchCountdown`. Los módulos de partida cuelgan de él.

## El problema que resuelve

El `GameManager` original (`OldGameManager`, ya eliminado del repo; se puede recuperar del historial de git) mezclaba en un solo archivo:

- las **reglas** de la partida (vidas, muertes, respawn, lineup)
- la **geometría del mapa** (dónde está el play area, dónde los spawn points)
- la **cámara** (le exponía `get_play_area_bounds()`, `get_pending_respawn_positions()` e
  `is_shake_active()` para que la cámara viniera a preguntarle)

Esa última parte es la que importa: la cámara **dependía** del manager, y el manager tenía que
mantener un estado artificial (`_shake_end_time_msec`, un diccionario de posiciones de muerte)
**solo para poder responderle**. Un efecto de cámara no es una regla de juego, pero el manager
tenía que saber de-effects para que la cámara pudiera preguntar.

## La regla

**Un módulo, un concern. La presentación se avisa con señales, no va a buscar estado ajeno.**

- El manager **arma** los módulos y les inyecta lo que necesitan. No es dueño de su estado.
- Los módulos de presentación (**cámara, HUD, sonido, comentarista**) no consultan al manager ni
  recorren el árbol para encontrar peleadores: reciben eventos o datos inyectados.
- El manager sí consulta lo mínimo para aplicar reglas: `LivesManager.get_lives()` para desempatar y
  el límite de `MatchTime` al inyectar el HUD.
- Lo que es **regla** vive en el manager.

La prueba de que un módulo está bien separado: se le puede quitar y **las reglas de la partida no
cambian**. Nada de reglas depende de que la cámara exista.

## Módulos que existen (en `scripts/match/`)

| Módulo | `class_name` | Concern | Estado |
|---|---|---|---|
| Reglas de partida | `GameManager` | lineup, spawn, fin, cámara y orquestación de la cuenta inicial y el reloj | **LISTO** |
| Datos de lineup | `PersonSlots` | datos por slot: control, `config_id`, `type` (`PersonType`), vidas y `player_id` | **LISTO** |
| Vidas | `LivesManager` | vidas, muerte por salir del `PlayArea`, respawn y eliminación | **LISTO** |
| Reloj | `MatchTime` | tiempo límite o transcurrido; avisa cada segundo y al agotarse | **LISTO** |
| Cuenta inicial | `MatchCountdown` | 3-2-1 previo a la pelea; no congela ni muestra letrero | **LISTO** |
| Encuadre | `CameraFollow` | sigue a los peleadores por focus explícito, zoom y temblor que pide el manager | **LISTO** |
| Colocación | `SpawnPoint` | instancia peleadores configurados | **LISTO** |
| Config de persona | `PersonConfig` | `RefCounted` con identidad, model/offset, momentum, movimiento, salto, intervals y `air_jump_duration` | **LISTO** |
| Registro de personajes | `CharacterRegistry` | helper (no nodo): lee `identities.cfg`, valida ids y expone `playable_ids()` / `display_name()` | **LISTO** |
| Catálogo de selección | `CharacterCatalog` | helper (no nodo): arma `Entry` con `config_id`, nombre, glifo, modelo y flag de selección | **LISTO** |
| Armado | `PersonConfigurer` | recibe `config_id`, `person_type` y `control_type`; arma la capa `Person`/`Fighter`/`PowerFighter` desde el prefab único, lee `.person.cfg`, `.fighter.cfg` y `.power_fighter.cfg` con `ConfigFile` (sin validación) y aplica la config; Tux ya no tiene overrides hardcodeados | **LISTO** |

`GameManager` también spawnea a los peleadores. El lineup sale de `person_slots`
(`PersonSlots`), que llena `CharacterMenu` antes de cambiar de escena. Cada `PersonData` incluye
`type: PersonType`, que decide la capa a construir. **No hay respaldo**: si un slot no existe, no se
spawnea. Abrir `map1.tscn` directo desde el editor deja la partida sin peleadores.

> Resto temporal: `scripts/helpers/match_setup_legacy.gd` (`MatchSetupLegacy`) sigue en el repo, pero
> no lo referencia nadie. No forma parte del flujo y se puede borrar.

`GameManager` instancia la `CameraFollow` desde el prefab `prefabs/camera_follow.tscn` (igual que
`SpawnPoint` hace con los peleadores), le asigna el `PlayArea` como `camera_area` antes del `add_child`,
y la cuelga de sí mismo. El fov y la distancia inicial se ajustan en la `Camera3D` hija del prefab.
La cámara **ya no tiene** referencia al manager, y el mapa quedó sin nodos de cámara: la cámara
depende solo de `camera_area` y del focus que le manda el manager.

## `LivesManager` — vidas, respawn y eliminación

Vive en `scripts/match/lives_manager.gd` y es un **nodo hijo del mapa** (`LivesManager` en
`map1.tscn`). El `GameManager` lo toma con `$LivesManager`.

- **Configuración fija**: solo `respawn_delay` (`@export` del nodo).
- **Datos por partida**: el `GameManager` los inyecta. `setup(person_parent, play_area_bounds)` le pasa el padre y el área; `track(person, max_lives, respawn_position)` registra a cada peleador recién spawneado. Las vidas salen de `PersonData.lives`; el `GameManager` llama `track(person, slot.lives, ...)`. Ya no existe `lives_per_character`.
- **Ciclo**: `start()` empieza a revisar salidas del `PlayArea`; `stop()` lo detiene al terminar la partida.
- **Señales**: `lives_changed`, `eliminated` (antes del `queue_free`), `respawned` y `deaths_resolved(remaining)`. Siguen con nombres del pasado, pero en el flujo de vidas tipan y emiten `Person`.
- **Consulta**: `get_lives(person) -> int` expone las vidas restantes para que `GameManager` pueda desempatar al agotarse el tiempo. Los diccionarios internos (`_lives`, `_respawn_position`, `_death_position`) usan `Person` como llave.

El `GameManager` expone solo `person_spawned(person, slot, is_player, max_lives)` y
`match_ended(winner: Person)`. En `_connect_hud_signals()` conecta directo al HUD las señales de
`LivesManager`, `MatchTime` y `MatchCountdown`; no reemite nada y ya no tiene señales
`lives_changed`, `person_eliminated`, `countdown_tick`, `fight_announced`, `match_started` ni
`match_time_changed`. Con `deaths_resolved` decide el fin de la partida. Los peleadores siguen siendo
**hijos directos del `GameManager`**, pero nadie los descubre por el árbol: la cámara recibe
`add_focus()` / `remove_focus()` y el HUD registra cada `Person` con `person_spawned`.
`LivesManager` solo los saca del árbol y los vuelve a meter durante el respawn.

## `MatchTime` — reloj de la partida

Vive en `scripts/match/match_time.gd` y es un **nodo hijo del mapa** (`MatchTime` en `map1.tscn`).
El `GameManager` lo toma con `$MatchTime`, lo configura y escucha sus señales.

- **Configuración**: `@export time_limit_minutes` (`0` = sin límite).
- **Ciclo**: `setup()` reinicia y pinta el tiempo inicial; `start()` / `stop()` controlan si avanza.
- **Señales**: `time_changed(seconds)` y `time_out` (una sola vez).
- **Semántica**: con límite, `time_changed` emite segundos **restantes**; sin límite, segundos
  **transcurridos**. El HUD solo formatea lo que recibe.
- **Arranque**: `GameManager` no lo arranca hasta que termina `MatchCountdown` y el letrero de
  ¡PELEA!. `_end_match()` lo detiene.

El fin por tiempo no vive en `MatchTime`: cuando llega `time_out`, `GameManager` consulta
`LivesManager.get_lives(person)` y el daño de los peleadores para decidir al ganador. Ver
[nota-match-time.md](nota-match-time.md).

## `MatchCountdown` — cuenta inicial

Vive en `scripts/match/match_countdown.gd` y es un **nodo hijo del mapa**
(`MatchCountdown` en `map1.tscn`). El `GameManager` lo toma con `$MatchCountdown`.

- **Configuración**: `@export countdown_seconds` (`0` pasa directo a la pelea).
- **Ciclo**: `has_wait()`, `start()` y `stop()`.
- **Señales**: `tick(seconds_left)` y `finished`.
- **Límite de responsabilidad**: solo cuenta. **No** congela peleadores, **no** muestra el letrero
  de ¡PELEA! y **no** arranca el reloj; eso lo hace `GameManager`.

El letrero y su duración viven en `GameManager.fight_sign_seconds`. `GameManager` también decide si
congela a los peleadores durante la cuenta. Ver
[nota-match-countdown.md](nota-match-countdown.md).

## `PersonSlots` — lineup por slot

`PersonData` (`scripts/helpers/match/person_data.gd`) es un `RefCounted` con los datos de un
slot: `control`, `config_id`, `type` (`PersonType`), `lives` y `player_id` (y `npc_id`).

`PersonSlots` (`scripts/match/person_slots.gd`) es un `Node` que guarda un
`Dictionary[int, PersonData]`. El `GameManager` lo instancia con `PersonSlots.new()` como
propiedad (`person_slots`); **no** se cuelga del árbol.

- `set_slot(id, data)`: valida que sea `PersonData` y que `config_id` pase
  `CharacterRegistry.is_playable()`. Ya no hay enum `PowerFighterConfig` ni `CONFIG_OPTIONS`.
- `get_slot(id)`: devuelve los datos; si el slot no existe, falla a propósito.
- `has_slot(id)`: dice si ese slot está ocupado.
- `get_slots()`: devuelve el diccionario completo. A diferencia de una lista compactada, conserva el
  id de cada slot.

`CharacterMenu` y el debug de `MainMenu` escriben con `set_slot(i, data)`; `GameManager._spawn_all_persons()`
lee con `has_slot(i)` + `get_slot(i)` y pasa `slot.type` al `SpawnPoint`. `FightHud` ya registra
cualquier `Person` por `person_spawned` y muestra escudo solo si la instancia es `Fighter`. La deuda
real está aguas arriba: la selección normal siempre emite `POWER_FIGHTER`. Ver
[nota-person-type-por-slot.md](nota-person-type-por-slot.md).

## Módulos que faltan

### `CameraManager` — pendiente

La cámara ya no busca al manager ni conecta `lives_changed`: `GameManager` la crea desde el prefab,
le asigna `camera_area`, la cuelga de sí mismo y le pasa los peleadores con `add_focus(person)` al
spawnear y `remove_focus(person)` al eliminar. Cuando muere alguien, el manager llama
`_camera_follow.shake(shake_duration_ms)` desde `_on_lives_changed()`; el manager sabe cuánto dura
el efecto, y la cámara decide cómo se ve (`shake_strength` es export suyo).

Lo que queda: `CameraFollow` todavía mezcla **encuadre** (seguir focus, rect, distancia) y
**efectos** (el temblor). Si los efectos crecen (flash, zoom dramático al último KO), conviene
sacarlos a un `CameraManager` que reciba las mismas órdenes, sin tocar el manager.

Ya no hay dependencia implícita por el árbol: la cámara no recorre hermanos ni busca peleadores. El
focus es explícito, y ese contrato `add_focus` / `remove_focus` es la costura a conservar.

También falta recuperar lo que se perdió al simplificar: **encuadrar el punto de muerte** mientras
el peleador espera su respawn (`get_pending_respawn_positions()` del manager viejo, eliminado). Hoy
`LivesManager` guarda `_death_position` (posición donde cayó cada peleador), pero todavía no lo usa
nadie; es el dato que necesita el efecto de cámara.

### `TalkerManager` — pendiente (el comentarista)

El comentarista es el consumidor más claro del principio, porque **no toca las reglas**: solo
observa y comenta. Debería ser un módulo que escucha eventos de la partida y decide qué decir.

Eventos que le sirven (el `GameManager` emite `person_spawned` / `match_ended` y conecta las señales
de los módulos al HUD; el comentarista tendría que escuchar a quien corresponda):

- muerte de alguien (y a quién le quedan cuántas vidas)
- último KO de la partida
- alguien con daño alto
- combos largos
- inicio y fin de partida

Nada de esto debe requerir que el `GameManager` sepa que existe un comentarista. El manager
emitiría una señal de muerte (por ejemplo `death_occurred(...)`, nombre ilustrativo, no existe aún); el `TalkerManager` decide si habla.

### `EffectsManager` — pendiente

Aplica el mismo criterio que el comentarista, pero a efectos visuales: ragdoll al morir, destellos
de golpe, partículas de impacto.

Y aquí hay una decisión de diseño que sigue abierta: **¿quién dispara el efecto?** Hay dos
posturas y el proyecto aún no ha elegido:

- **El manager dispara**: el manager sabe que alguien murió y pide el ragdoll. Simple, pero
  entonces el manager vuelve a saber de-effects.
- **El objeto vivo dispara**: el `PowerFighter` detecta su propia muerte y se reemplaza por un
  ragdoll. El manager solo lleva las vidas. Más fiel al principio, pero reparte la decisión.

Ojo: hoy nadie detecta su propia muerte. La muerte sigue siendo **salirse del `PlayArea`**, y la
muerte por `hp == 0` (que es la que dispararía el ragdoll) sigue pendiente.

### Otros que probablemente hagan falta

- **`MatchHUD`** (backlog): puente entre las reglas y el `FightHud`, para sacar del manager el
  contrato de conexiones. Hoy las señales se conectan en `GameManager._connect_hud_signals()`.
- **`GameSpeed`**: cámara lenta o freeze al dar un golpe killer.
- **Nombre visible en HUD/menu (decisión actual)**: `Person` guarda solo `id`; el texto visible vive en `data/characters/identities.cfg` y sale por `CharacterRegistry.display_name()`. `CharacterCatalog` solo arma las entradas de selección de UI. `FightHud` resuelve el nombre con `CharacterRegistry.display_name(person.id)` (`fight_hud.gd:228-230`). `character_name` ya salió del `.person.cfg` y solo queda como campo muerto en `PersonConfig`. No declarar `var name` en `Person` porque choca con `Node.name`.
- **`ScoreManager`** o similar: quién va ganando, para el HUD.
- **`AudioManager`**: sonidos de golpe, muerte, KO. Mismo patrón que el comentarista.

### Estado actual: migración cerrada en manager y HUD

`GameManager` ya opera sobre `Person` en todo el flujo: `_persons` y `get_valid_persons()` son
`Dictionary[int, Person]`, `_spawn_all_persons()` reemplazó al viejo spawn, `_set_persons_frozen()`
congela a los `Person`, `get_winner() -> Person` devuelve al ganador y `_end_match(winner: Person)`
cierra la partida. Ya no existe `get_lives()` en el manager: las vidas las consulta `LivesManager`.
Sus únicas señales son `person_spawned(person, slot, is_player, max_lives)` y
`match_ended(winner: Person)`.

`FightHud` ya no busca al manager ni filtra `PowerFighter`: registra cada `Person` por
`person_spawned`, usa `is_player` del signal, muestra escudo solo si `person is Fighter` y resuelve
el nombre con `CharacterRegistry.display_name(person.id)`. El contrato completo está en
[nota-fight-hud.md](nota-fight-hud.md).

Lo que queda es de **selección/backlog**, no de tipado: la selección normal solo produce
`POWER_FIGHTER`, el debug usa `FIGHTER` y `POWER_FIGHTER` con el NPC comentado, y `MatchHUD` sigue
en backlog. Ver [nota-person-type-por-slot.md](nota-person-type-por-slot.md).

## Cómo se documenta la modularidad

- Un módulo por concern, un archivo, un `class_name` sin prefijo.
- Las carpetas de módulos van en `scripts/match/`. Lo que ya no se usa se **elimina del repo**
  (queda en el historial de git). Antes se archivaba en `scripts/legacy/` con prefijo `Old*`
  (`OldGameManager`, `OldCameraFollow`, `OldSpawnPoint`), pero esa carpeta ya no existe.
- Cuando un módulo se elimina, su nota en `docs/` se elimina también (queda en el historial de git).
- El diagrama de clases de `docs/arquitectura/uml-arquitectura.md` es la fuente de verdad de qué módulos
  existen hoy. La lista de "módulos que faltan" de esta nota es el backlog, no el estado.

## Lo que NO se debe hacer

- **Meter reglas de juego en un módulo de presentación.** Si el `CameraFollow` necesita saber
  cuántas vidas le quedan a alguien para hacer un efecto, es señal mal puesta: el evento
  debería llevar ese dato, no el módulo ir a buscarlo.
- **Que un módulo le guarde estado a otro** para que otro pueda preguntar (el patrón
  `_shake_end_time_msec` del manager viejo). Si un módulo necesita guardar algo, lo guarda
  para sí mismo, y avisa.
- **Un `GameManager` que crece.** Si le estás agregando una sección nueva, probablemente es un
  módulo nuevo.
- **No delegar bounds/AABB a una utilidad global.** `GameManager` y `CameraFollow` calculan sus
  propios límites; ver [nota-bounds-aabb.md](nota-bounds-aabb.md).
