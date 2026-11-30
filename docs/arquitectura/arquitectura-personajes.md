# Arquitectura de personajes — `Person`, `Fighter` y `PowerFighter`

> Jerarquía real (aplicada) de los personajes. Reemplazó al viejo `Character` (ya borrado) con tres capas: `Person` (moverse y recibir daño), `Fighter` (dar trancazos) y `PowerFighter` (golpes con poder + doble salto). El mapa de clases completo vive en `docs/arquitectura/uml-arquitectura.md`.
>
> Fichas de estado para el futuro refactor: [clase-person.md](clase-person.md), [clase-fighter.md](clase-fighter.md) y [clase-power-fighter.md](clase-power-fighter.md).
>
> El **rol** (jugador/NPC) ya no es herencia: es un **nodo hijo** `PersonController3D` (`PlayerController` / `NpcController`). Ver [nota-power-fighter-controller.md](nota-power-fighter-controller.md).
>
> La **capa** (`Person` / `Fighter` / `PowerFighter`) la elige `PersonData.type` al armar la instancia desde un prefab único. Ver [nota-person-type-por-slot.md](nota-person-type-por-slot.md).

## Jerarquía

```
CharacterBody3D
└─ GravityBody3D        → física: gravedad 2D + colisiones normales y entre cuerpos
   └─ Person            → moverse, saltar, agarrarse de orillas, recibir daño, respawn
	  └─ Fighter        → trancazos (FightMove), protegerse, agarres
		 └─ PowerFighter → doble salto + ataques de poder (`PowerAttacks`)
			└─ (controller hijo: PersonController3D → PlayerController / NpcController)
```

> `Character` (la clase vieja) y `OldFightMove` ya se borraron del proyecto (quedan en el historial de git). `Player`, `NPC`, `player.gd` y `npc.gd` también se borraron con el refactor a controllers (2026-11-16).

---

## `GravityBody3D` — la física

Hijo de `CharacterBody3D`. No sabe pelear ni moverse: solo sabe de **gravedad 2D y colisiones**.

- **Gravedad 2D** (`_vertical_force(delta, multiplier = 1)`): imita gravedad en el eje Y, dentro de un mundo 3D. Devuelve `VerticalForceSignals` (`on_floor`, `on_ceiling`, `on_wall`, `air_count`, `force`).
- **Colisión con plataformas normales**: las de siempre, vía `move_and_slide()`.
- **Colisión entre cuerpos** (`_toggle_body_collisions`).
- **Medidas del cuerpo** (`get_width`, `get_height`, `_get_feet_position`, `_get_head_y`): derivadas del `$CollisionShape3D`.
- **No sabe de `OneWayPlatform`**: esa lógica vive en `Person` (ver abajo). Así la base queda limpia para cuerpos sin gameplay.
- Tiene un `_physics_process` default (gravedad + `move_and_slide()`) que sirve de ejemplo y de base para cuerpos sin gameplay (futuro ragdoll, por ejemplo).

## `Person` — el papá de todos

Hijo de `GravityBody3D`. Tiene los métodos y propiedades para **moverse y recibir daño**.

- **Moverse**: camina (`walking_speed`), corre (`running_speed`), camina agachado (crouch move), y salta (`jump_impulse`).
- **Multi-salto**: compatible con más de un salto, pero por defecto salta **una sola vez** (`_max_jumps = 1`). Los hijos lo cambian (`PowerFighter` pone 2).
- **Agarre de orillas** (`_ledge_grab`, `_hanging_ledge`, `_hang_position`): estilo Smash, solo `GroundPlatform` con esquinas tiene orillas agarrables. Colgado, arriba te subes con flecha (siempre) o con salto (si quedan saltos: `person.gd:307`), y abajo te sueltas. La subida es un salto sintético: el impulso lo aplica `_ledge_grab()`, pero se prenden `_first_jump_frame` y `_air_jump_time` para animación y SFX de salto (`person.gd:309-314`, `person.gd:700-701`, `person.gd:1204-1206`); el SFX es deseado. `hanging` viaja en `MoveStates` y `falling` lo excluye.
- **Vida y daño**: `hp` y `damage_percentage` (`@export`). Recibe golpes con `set_damage*`, knockback (`_damage_move`) y animación de daño (`_damage_anim`), incluyendo el giro "tumble" del cuerpo.
- **Respawn** (`respawn(at_position)`, `person.gd:240`): limpia posición, velocidad, daño, saltos, orilla agarrada y orientación, y reengancha `_horizontal_move`/`_allow_jump` (`person.gd:245-246`), para reaparecer como nuevo.
- **Identidad y nombre**: `Person` guarda solo `id: StringName` (`@export`; el prefab trae `&"standard"`). El texto visible ya no vive en el `.person.cfg`: sale de `data/characters/identities.cfg` vía `CharacterRegistry.display_name()`; `CharacterCatalog` solo arma `Entry` de UI con `config_id`, `display_name`, `glyph`, `is_random` y `model`. `FightHUD` resuelve el nombre con `CharacterRegistry.display_name(id)` (`fight_hud.gd:228-230`). Los datos de movimiento/modelo siguen en `PersonConfig` (`RefCounted`: `id`, `model`, `position_offset`, momentum, movimiento, salto, intervals y `air_jump_duration`) y los 15 ataques normales y las listas de sonido en `FighterConfig` (`RefCounted`: `fight_moves_with_simple_sound`, `fight_moves_with_hitspawn_sound`, `attacks: Attacks`) y los 6 power attacks en `PowerFighterConfig` (`RefCounted`: `power_attacks: PowerAttacks`), leídos por `PersonConfigurer` con `ConfigFile` sin validación, que aplica la capa según `PersonType`. **Deuda**: `PersonConfig.character_name` sigue declarado pero ya no se lee; `PersonConfigurer` hoy toma `person.id` de `PersonConfig.id` en vez del `config_id`. **No** declarar `var name` en `Person`: choca con `Node.name` de Godot.
- **Lineup por slot**: `PersonData` guarda `control`, `config_id`, `type: PersonType`, `lives` y los ids de jugador/NPC; `GameManager` los tiene en un `PersonSlots` (`person_slots`) y pasa `slot.type` al `SpawnPoint` para armar `Person`, `Fighter` o `PowerFighter` desde el prefab único. Ver [nota-person-configurer.md](nota-person-configurer.md) y [nota-person-type-por-slot.md](nota-person-type-por-slot.md).
- **Entrada por controller**: un nodo hijo `PersonController3D` decide los inputs. `Person` copia su `MoveInput` a sus bools vía `_collect_controller_input`. El controller **no accede al person**: recibe `delta` y el `FrameMotionSignals` del frame anterior (`_last_frame`) y devuelve su `MoveInput`. Ver [nota-power-fighter-controller.md](nota-power-fighter-controller.md).
- **Plataformas one-way** (`_one_way_platforms()`, `_get_floor_one_way()`, estado `_drop_through_count`, `_one_way_ignored`, `_last_floor_one_way`, `_one_way_coyote_count`): se atraviesan de abajo hacia arriba pero son sólidas al caer encima, con drop-through voluntario (tap abajo) y coyote time. Vive aquí y no en `GravityBody3D` porque depende del input (`_down_pressed`) y de Person; `Person` llama `_one_way_platforms(...)` justo antes de `_vertical_force(...)`.
- **Flancos de input**: `_up_pressed` / `_down_pressed` (con su memoria `_was_move_up` / `_was_move_down`) y `_was_jumping` para el salto. Sirven para drop-through y para acciones especiales simultáneas con dos teclas.
- **Disabled**: Estado en el cual esta incapacitado para moverse adecuadante el person (Solo puede moverse horizontalmente en el aire). Se desbloquea movimiento adecuado en el piso, por x tiempo, o porque se recibio input de moverse.
- **Knocked out**: Estado en cual esta inmobil el jugador por x cantidad de tiempo.

**Pipeline `_physics_process`** (vive en `Person`; los hijos no lo reescriben, sobreescriben los hooks `_process_*`). Cada hook es `pass` en `Person` salvo donde se indica:

```
_process_controller(delta, _last_frame)  # input del controller (PlayerController / NpcController)
frame = _build_frame(delta)              # gravedad + _move + _get_move_states
_tick_frame(delta, frame)                # orillas, cooldowns, dirección
_process_action(delta, frame)            # Fighter: ataque, shield, grab
_process_damage(delta, frame)            # stuns, knockout
_cancel_action(frame)                    # Fighter
_process_visual(frame)                   # Fighter
_animate(delta, frame)
_process_effects(delta)
_commit_frame(delta, frame)              # empuje, velocity, move_and_slide()
_last_frame = frame                      # lo lee el controller el próximo frame
```

Por qué `_process_controller` va **antes** de construir el frame: el controller solo setea los mismos bools que el humano (`_move_left`, `_jump`, `_attack`...), y esos se consumen en el mismo `_physics_process`. Lee el frame anterior (`_last_frame`) para saber si estaba en el piso, colgado, etc.

**Pendiente**: morir cuando `hp` llega a 0 (ragdoll + respawn por KO). Hoy la muerte real la detecta `LivesManager` (módulo del `GameManager`) cuando alguien se sale del área jugable.

> **Estado de la migración**: el `GameManager` guarda `_persons` y `get_valid_persons()` como `Dictionary[int, Person]`, usa `person_slots` y pasa `slot.type` al `SpawnPoint`. Sus señales son solo `person_spawned(person, slot, is_player, max_lives)` y `match_ended(winner: Person)`; `get_winner() -> Person`, `_end_match(winner: Person)` y `_set_persons_frozen()` también trabajan con `Person` (`game_manager.gd:58-59`, `:167`, `:179`, `:194`). El HUD se inyecta con `set_hud()` y se conecta directo a `LivesManager`, `MatchTime` y `MatchCountdown` (`game_manager.gd:246-271`); `FightHud` toma `is_player` del signal, no inspecciona `controller`, y pide escudo solo si `person is Fighter` (`fight_hud.gd:112`, `:156-159`). Siguen pendientes `MatchHUD` y un productor real de `PersonType.FIGHTER` en la selección (el debug no cuenta). Ver [nota-person-type-por-slot.md](nota-person-type-por-slot.md).

## `Fighter` — el que pelea

Hijo de `Person`. Salta una sola vez (hereda `_max_jumps = 1`). Tiene los métodos para **dar trancazos, protegerse y agarrar**.

- **Dar trancazos**: catálogo `attacks` (`Attacks`, 15 `FightMove`). `_fight_move()` elige el ataque según el estado de movimiento, lo sostiene mientras dure y spawnea/cierra el hitbox. `_spawn_hitbox(p_size, p_position, p_damage, p_direction)` crea un `Hitbox` como hijo del `Pivot`.
- **Protegerse** (`_shield_move`, `_with_shield()`, `_shield_defence()`): escudo con durabilidad (`_shield_time` vs `GameBalance.SHIELD_DURATION`) que **sí anula el daño** y se desgasta según el golpe, con blockstun, pushback y regeneración. Desde el escudo se puede rodar (`_roll_move`).
- **Agarres** (`_grab_move`, `grabbing_person()`, `_grabbing_move()`): en el piso spawnea un `HitboxGrab`; si conecta, la víctima queda `grabbed` y, al presionar izquierda/derecha, se le lanza con `set_thrown_move()`.

## `PowerFighter` — el que tiene poderes

Hijo de `Fighter`. Tiene **doble salto** (`_max_jumps = 2`, aplicado en `_init()`) y un catálogo `power_attacks` (`PowerAttacks`, 6 `FightMove`: `standard`, `down`, `up` y sus versiones `air_*`), activado con el bool `_power_attack`.

**"Tercer salto"**: no es un salto del contador `_jump_count`. Es el ataque de poder hacia arriba (`up` / `air_up`, con `jump_power: 12.0`): `Fighter._fight_move()` aplica ese `jump_power` a `_target_velocity.y`. Cuando se agotan los saltos, el `NpcController` lo dispara (`_input.move_up` + `_input.power_attack`) para recuperarse.

**Pendiente**: un poder propio por personaje; `standard` usa los defaults de `power_fighter.gd`, pero Tux ya overridea los 6 desde `tux.power_fighter.cfg`.

---

## Controllers (rol)

El rol vive en un **nodo hijo**, no en herencia. Base común `PersonController3D` (`Node3D`), que expone `get_input(delta, frame) -> MoveInput` y un `MoveInput` reutilizado:

| Clase | Rol | Estado |
|---|---|---|
| `PlayerController` | Lee `input_map` (`player1_*` / `player2_*`), incluye `walk`, `grab` y `shield` | Jugador real |
| `NpcController` | IA propia; arma su `Area3D` de detección | NPC |

## `NpcController` — la IA

Nodo hijo de `PersonController3D` (`scripts/controllers/npc_controller.gd`). No toca el gameplay: escribe los mismos flags en su `MoveInput`, así hereda ataques, escudo y saltos sin cambios. Antes era `NPC` (hijo de `PowerFighter`), ya borrado.

- **Detección**: un `Area3D` hijo (`DetectionArea`, caja 16x9x0.5) revisado cada 0.1 s. Guarda `Platform` y `Person` cercanos (`_detected_platforms`, `_detected_persons`).
- **Recovery**: si está en el aire o colgado de una orilla (`frame.move_states.hanging`, con un frame de retraso porque el controller lee `_last_frame`), apunta a la plataforma más cercana (`_get_nearest_platform_position`), se mueve hacia ella y, si está por encima, activa `_turbo_jump`: salta en el piso, vuelve a saltar al llegar a la altura máxima estimada (`_calcule_max_jump_height_frames`, con `frame.jump_signals.impulse` / `.fall_acceleration`) y, agotados los saltos (`frame.jump_signals.count` / `.max`), usa el ataque de poder hacia arriba (el "tercer salto").
- **Vagabundeo**: fuera del recovery, cambia dirección y velocidad (idle/run/walk/crouch) por temporizadores aleatorios.
- **Ataque**: si hay un `Person` muy cerca (`_get_very_close_person_position`, diferencia promedio XYZ <= 0.4), se queda quieto y ataca.

Detalle y por qué en [../ia/nota-ai-npc.md](../ia/nota-ai-npc.md); plan de mejora de detección en [../ia/nota-npc-aabb-deteccion.md](../ia/nota-npc-aabb-deteccion.md).

## Estado

| Pieza | Person | Fighter | PowerFighter |
|---|---|---|---|
| Moverse / saltar / agacharse | ✅ | — | — |
| Ledge grab | ✅ | — | — |
| Recibir daño + knockback | ✅ | — | — |
| `respawn(at_position)` | ✅ | — | — |
| Trancazos (15 `FightMove`) | — | ✅ | — |
| Grab box + lanzar (throw) | — | ✅ | — |
| Shield (bloquear golpes) + roll | — | ✅ | — |
| Doble salto | — | — | ✅ |
| Ataques de poder (6 `FightMove`) + "tercer salto" (`up`) | — | — | ✅ |
| Poder propio por personaje | — | — | 🕓 |
| Muerte por `hp == 0` (ragdoll) | 🕓 (planeado) | — | — |
| Rol por controller (`PlayerController` / `NpcController`) | ✅ (nodo hijo `PersonController3D`) | — | — |
