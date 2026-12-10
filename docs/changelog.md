# Changelog

#### Orden de changelog:
- Arriba va lo listo.
- Abajo va lo que falta.
- Se ordena por mes.
- Se escribe al principio de cada punto un **FALTA** o **LISTO** según se requiera. Si no lo necesita, simplemente no escribirlo.
- Se pueden crear las categorías que se quieran, pero respetar los demás puntos.


## Resumen de lo listo (2026-08 a 2026-10)

> Nota histórica (`2026-08-19`): Apenas me di cuenta, pero gdscirpt no tiene para variables privadas. Pero weno, igual es bueno marcarlas como `_var_private`, ya que indica que eso no se toco fuera de la clase dueña. Es una forma de documentar.

### Personajes y combate
- Refactor de hitboxes **LISTO**: `AreaGravity3D`, `Hitbox`, `HitboxDamage` y `HitboxGrab`, con daño, knockback, debug y lifetime; varios hitboxes de daño por movimiento.
- Movimiento base de `Person` **LISTO**: caminar, correr, caminar agachado, salto y salto en el aire.
- Tercer salto de `PowerFighter` **LISTO**: animaciones para salto en piso y aire, con bloqueo de saltos hasta tocar el piso.
- Daño y stun **LISTO**: hitstun normal, heavy hitstun, knockout, mejoras de knockback/hitstun y bloqueo de inputs mientras dura el estado.
- Escudo de `Fighter` **LISTO**: blockstun, pushback, animación placeholder, sin regeneración mientras se rueda y sin gastar capacidad durante el blockstun.
- Ataques de `Fighter` **LISTO**: grab como ataque, ataques con salto, tres ataques neutrales en piso, cancelación de heavy hitstun en ataques aéreos y margen de error para inputs de dirección.
- Animaciones placeholder **LISTO**: knocked out, grabbed/grabbing y escudo.
- Animación de caída al piso **LISTO**: cooldown corto según la velocidad vertical previa, cancelable al recibir daño.
- Corrección de `Person` **LISTO**: bug al combinar mirar arriba/agacharse con movimiento horizontal.

### Arquitectura y refactor
- `Person._physics_process` modular **LISTO**: `Fighter` reutiliza el flujo sin reemplazarlo por completo.
- Funciones de estado **LISTO**: reemplazo de bools redundantes por funciones que consultan sus timers.
- `GravityBody3D` **LISTO**: ancho y alto públicos con `get_width()`/`get_height()`, y eliminación del helper legacy de media altura.
- Constantes de juego **LISTO**: duraciones de stun, efectos, movimientos compartidos y márgenes de perdón en `GameBalance`.
- One-way platforms **LISTO**: lógica movida de `GravityBody3D` a `Person`.
- Archivos **LISTO**: `gravity_body_3d.gd` movido a `characters/`, `area_gravity_3d.gd` movido a `combat/` y carpeta `physics/` eliminada.

### UI y escenas
- Menú principal **LISTO**: menú como escena principal, configuración de controles y regreso al menú desde el juego.
- Interfaz responsiva **LISTO**: menú, controles y HUD ajustables.
- Reorden de escenas/UI **LISTO**: `scenes/levels/`, `scenes/main.tscn` y pantallas de UI en `ui/`; `scripts/menu/` renombrado a `scripts/ui/`.

### Documentación y limpieza
- Limpieza de legacy **LISTO**: eliminación de scripts, escenas, prefabs, animaciones y notas históricas en desuso.
- Docs ordenados **LISTO**: reorganización por dominio (`arquitectura/`, `combate/`, `ia/`, `controles/`, `ui/`, `arte/`) y fusión de notas de controles.
- Scripts ordenados por dominio **LISTO**: `characters/`, `combat/`, `platforms/`, `match/`, `ui/`, y helpers en `combat/`, `frame/`, `input/`.

---

## Pendientes anteriores a noviembre de 2026

### `2026-08-28`
> Aveces ando en modo automático, y pongo cosas redundantes

- Bug de ataque saltarín en orilla **LISTO (reevaluado 2026-11-30)**: el caso de "hacer ataque con salto mientras `_holding_onto_the_ledge()`" ya no aplica tal como se describió; ver la entrada de orillas en `2026-11-29/30`.
- Efecto visual al hacer movimientos especiales **FALTA**: Ejemplo: Moverse hacia abajo mas rápido. Al bajarse de plataforma.

- `process_sound` **FALTA**: modulo que obtiene señales, para reproducir sonidos, sonido de pasos, de daño recibido, y etc.
    - Contar tiempo al moverse en el piso o en el aire. (Solo cuando no se recibe daño)
    - Obtener señal frame uno al recibir daño.
    - Obtener señal frame uno al caer en el piso.
    - Obtener señal frame uno al saltar en el piso o en el aire.
    - Obtener señal frame uno al caer en cealing/techo o en wall.

- Bug **TESTEAR**: Por alguna extraña razón el `heavy_hitstun`, queda fijado de forma rara. Aun no identifico que lo deja siempre activo. hasta parece random. Ya lo cambie, párese jalar. El pedo era el flag/bool de wait heavy hitstun get up.

- Aceleración horizontal **TESTEAR**: al tener poca, si se mueve rapido, pero queda raro cuando se mueve en el aire aveces, ya que al ser poca, aveces se mueve muy rapido en el aire.

### `2026-09-28`
- **FALTA** `Person` `GravityBody3D` Arraglar **BUG**: Cuando se colisiona en position perfecta, mismo `x, y, z`, salen volando. Cuando saltan, hago que su colision desaparesca `_toggle_body_collisions`, si sucede que cuando caen, y tienen ambos bodys el mismo `x y z`, salen volando hacia arriba.

---
## `2026-11`

### LISTO

#### Audio / SFX (`2026-12-09`, working tree)
- AudioBank3D **LISTO** (`scripts/helpers/audio_bank_3d.gd`): nodo contenedor (`Node3D`) que registra sus hijos `AudioStreamPlayer3D` por nombre de nodo y expone `play/stop` seguros (si falta la llave, no truena). `Person`/`Fighter` reproducen SFX por llave (`step/jump/land/hit/attack`) en vez de `@export stream_*` + un solo `AudioStreamPlayer3D`; `prefabs/standard_power_fighter.tscn` define los players por nombre. Base en commit `287255b`; ajuste local: `_secure_players()` registra solo hijos `AudioStreamPlayer3D`.
- Docs de audio **LISTO**: `docs/arte/audio.md`, `clase-person.md`, `clase-fighter.md`, `nota-person-configurer.md`, `nota-person-type-por-slot.md` e `ideas/audio-y-combate.md` actualizados al contrato de `AudioBank3D` (llaves por nombre de nodo, sin SFX exportados).

#### Cierre de migración a `Person`, HUD directo y orillas (`2026-11-29/30`)
- Rename de la base de partida `PowerFighter` → `Person` **LISTO**: `GameManager`, `LivesManager`, `SpawnPoint`, `PersonConfigurer` y `FightHud` trabajan con `Person`; `get_winner()`, `_end_match()` y `_set_persons_frozen()` ya no tipan `PowerFighter`. Las señales y los diccionarios de winner también quedaron en `Person` (`2026-11-29/30`).
- Señales de `GameManager` reducidas **LISTO**: solo quedan `person_spawned(person, slot, is_player, max_lives)` y `match_ended(winner: Person)`; vidas, tiempo y cuenta regresiva se conectan directo desde `LivesManager`, `MatchTime` y `MatchCountdown` (`2026-11-29/30`, `4d71e15`).
- `FightHud` **LISTO**: se inyecta con `set_hud()`, ya no depende de `_game_manager`, toma `is_player` del signal, resuelve el nombre con `CharacterRegistry.display_name(person.id)` y pide escudo solo si `person is Fighter`. Se borró el fallback que descubría peleadores a mano y el filtro `PowerFighter` (`2026-11-29/30`, `4d71e15`).
- Debug con `FIGHTER` **LISTO**: la partida de debug arma un slot `PersonType.FIGHTER`; el productor real en la selección sigue pendiente (`2026-11-30`).
- Ledge grab y `hanging` **LISTO**: subir de orilla usa `_up_pressed or (_jump and _jump_count < _max_jumps)`; la flecha arriba siempre sirve y el salto solo si quedan saltos. La subida es salto sintético (`_first_jump_frame`, `_rising_without_jumping = false`) con anim y SFX de salto, aunque el impulso lo ponga `_ledge_grab()`; el SFX es deseado. `_get_move_states()` calcula `hanging`, `falling` lo excluye y `_build_frame()` lo reafirma para la IA (que lo ve un frame tarde por `_last_frame`) (`2026-11-29/30`).
- `_air_jump_time` **LISTO**: `_move_anim()` vuelve a ponerlo en `0` en `falling` (el commit `4d71e15` lo había quitado) y `rising` también lo limpia; `states.jumping` nace de `_air_jump_time > 0`, así que el timer no se queda pegado al caer (`2026-11-30`).
- Bug visual de ataque saltarín en orilla **LISTO (reevaluado)**: la entrada vieja del `2026-08-28` ya no aplica tal como estaba escrita; con `hanging` separado de `falling`, `Fighter` cancela el ataque mientras sigue colgado y la subida usa el salto sintético con anim/SFX esperados (`2026-11-30`).

#### Vidas y slots sobre `Person` (`2026-11-28`, commits `e714c23` y `97e41da`)
- `LivesManager` **LISTO**: administra `Person` en vez de `PowerFighter`: señales, diccionarios, `track()`/`get_lives()` y el respawn trabajan con `Person`, para futuros modos de juego (`2026-11-28`, `e714c23`).
- `PersonConfigurer` **LISTO**: reemplaza a `PowerFighterConfigurer`; instancia el prefab base, aplica las configs por capa, asigna el controller y devuelve un `Person` ya armado (`2026-11-28`, `97e41da`).
- `PersonData` / `PersonSlots` **LISTO**: reemplazan a `PowerFighterData` / `PowerFighterSlots`; el dato de un slot lleva `config_id`, `control`, `type`, `lives` e ids, y `person_slots` lo guarda por slot (`2026-11-28`, `97e41da`).
- `PersonType` por slot **LISTO**: `GlobalUtils` suma `PERSON`, `FIGHTER` y `POWER_FIGHTER`; el tipo viaja en `PersonData` y decide qué capa construye el configurer desde un prefab único, sin duplicar controllers ni escenas (`2026-11-28`, `97e41da`). Detalle en [nota-person-type-por-slot.md](arquitectura/nota-person-type-por-slot.md).
- `SpawnPoint` y `GameManager` **LISTO**: el spawn devuelve `Person` y el manager pasa `config_id`, `type`, `control` e ids de cada slot; las deudas de naming y winner se cerraron el 29/30 con la migración total a `Person` (`2026-11-28`, `97e41da`; cierre en `4d71e15`).

#### Lógica de `Person` / `Fighter` (`2026-11-28`, commit `97e41da`)
- `Fighter._collect_controller_input()` **LISTO**: la capa de combate ya copia `attack`, `grab` y `shield` del `MoveInput` además de los 6 flags base; `PowerFighter` remata `power_attack` para completar los 10 (`2026-11-28`).
- Animación de salto y rising **LISTO**: se eliminó `_allow_jump_anim`; `states.jumping` arranca con `_air_jump_time` y, mientras `velocity.y > 0`, lo decide `not _rising_without_jumping`. Ese flag se prende con knockback hacia arriba y se limpia al saltar de verdad, así que el ascenso por golpe usa `air_rising` sin disfrazarse de salto; el ataque saltarín de `PowerFighter` quedó validado (`2026-11-28`).
- Respawn y reenganche de movimiento **LISTO**: `respawn()` reactiva `_horizontal_move` y `_allow_jump`; hard landing, hitstun y get-up de heavy hitstun vuelven a activar `_horizontal_move`, y el hitstun marca `_first_frame_on_floor` (`2026-11-28`).
- Heavy hitstun y ataques aéreos **LISTO (parcial)**: `_process_stun()` ya no hace `return` justo después de `_apply_heavy_hitstun()`, para no cortar la evaluación siguiente de stun/escudo y la cancelación en aire; queda validar ese flujo (`2026-11-28`).

> Nota de naming (`2026-11-28`): las entradas fechadas antes del 28 conservan `PowerFighterSlots`, `PowerFighterData` y `PowerFighterConfigurer` como historia; quedan superadas por la migración a `Person`.

#### Modularización de `GameManager`
- Vidas, tiempo de partida y conteo inicial como módulos separados: `LivesManager`, `MatchTime` y `MatchCountdown` (`2026-11-08`).
- `PowerFighterSlots` (usa `PowerFighterData`) define quién pelea, sus vidas y su tipo; reemplaza `MatchSlots` (`2026-11-09`).

#### Controladores por composición
> Refactor del `2026-11-15` al `2026-11-16` (commits `6c4c4ec`, `70891cd`, `b2cb0a6`). El rol deja de ser herencia (`Player`/`NPC extends PowerFighter`) y pasa a ser un nodo hijo. Detalle en `docs/arquitectura/nota-power-fighter-controller.md` y `docs/ia/nota-ai-npc.md`.

- `PersonController3D`: base `Node3D` que solo decide inputs con `get_input(delta, frame) -> MoveInput` y un `MoveInput` reutilizado. No conoce a `Person`/`Fighter`/`PowerFighter`.
- `MoveInput`: `RefCounted` con los 10 flags (`move_left/right/up/down`, `jump`, `walk`, `attack`, `grab`, `shield`, `power_attack`).
- `PlayerController`: lee `Input` con `player_input_map` según `player_id`; reemplazó a `player.gd` en partida.
- `NpcController`: trae la `Area3D` de detección, los helpers, los timers y la IA de `npc.gd`. `get_input()` arranca con `reset_input()` y lee `frame.jump_signals` y `frame.move_states.hanging`.
- `Person`: propiedad `controller` con setter que hace `add_child`; `_physics_process` llama `_process_controller(delta, _last_frame)`. Los hooks `_collect_input`/`_process_ai` se borraron.
- `PowerFighter`: `_collect_controller_input` copia los 10 campos (la base copia 6: movimiento + salto + caminar).
- `PowerFighterConfigurer`: `PLAYER` -> `PlayerController.new()`, `NPC` -> `NpcController.new()`, `NONE` -> `pass`. Sin `POWER_FIGHTER_SCRIPT`.
- `SpawnPoint`, `LivesManager` y `FightHUD`: `player_id`/`is Player` migrados al controller.
- `standard_power_fighter.tscn`: root con `script = power_fighter.gd`, para que los `@export` sobrevivan sin `set_script`.
- `main_menu.gd`: slot de NPC de debug agregado.
- Prueba en partida 1 player + 1 NPC: movimiento, recovery, vagabundeo y ataque por cercanía.

#### Frame y señales
- `JumpSignals`: `RefCounted` con `count`, `max`, `impulse` y `fall_acceleration`; cuelga de `FrameMotionSignals` y lo llena `Person._build_frame`.
- `PersonController3D.reset_input()`: baja los 10 flags del `MoveInput` reutilizado para que nada quede pegado entre frames.
- Orilla en el frame: `holding_onto_the_ledge` salió de `FrameMotionSignals` y ahora vive en `MoveStates.hanging` (lo llena `Person._build_frame`, lo lee `NpcController`).

#### Person y limpieza
- `player.gd`, `player_legacy.gd` y `npc.gd` eliminados.
- `Person`: fuera `@export material`/`mesh` y `_get_default_material()`; `_set_material`/`_set_mesh` pasaron a `set_material`/`set_mesh` y ahora sí aplican. `GameManager` ya no asigna material.
- `Person`: hard landing con duración escalada y bloqueo de inputs, y animación de cooldown al caer en el piso (`2026-11-12`).

#### Identidad y configuración de personajes
- `Person.id` **LISTO**: `StringName` en vez de `character_name`; el prefab trae `id = &"standard"` y `HitboxDamage` loguea `body.id` (`2026-11-20`).
- `PersonConfig` **LISTO**: `RefCounted` con `id`, `model`, `position_offset`; momentum (`ground_acceleration`, `ground_friction`, `air_acceleration`, `knockback_friction`); `walking_speed`, `running_speed`, `jump_impulse`; `walk_step_interval`, `run_step_interval`, `crouch_move_step_interval` y `air_jump_duration`. El campo `character_name` sigue en la clase como deuda, pero ya no se lee del cfg (`2026-11-21`).
- `identities.cfg` **LISTO**: manifiesto global en `data/characters/identities.cfg`; la sección es el id y `name` es el texto visible. Hoy trae `[tux]`; `standard` no vive en el archivo (`2026-11-21`).
- `CharacterRegistry` **LISTO**: helper que valida ids `snake_case`, expone `playable_ids()`, `display_name()`, rutas de `.person.cfg` y carga configs con `ConfigFile` sin validación a propósito. `standard` y su nombre quedan hardcoded porque no tienen cfg (`2026-11-21`).
- `CharacterCatalog` **LISTO**: reemplaza al enum `PowerFighterConfig`. `Entry` usa `config_id: StringName`, `display_name`, `glyph` y `model`; los nombres vienen del registry (`2026-11-21`).
- `config_id` **LISTO**: `PowerFighterData`, `PowerFighterSlots`, `GameManager`, `SpawnPoint`, `PowerFighterConfigurer` y `CharacterMenu` migrados de enum a `config_id: StringName` (`2026-11-21`).
- `FightHUD` **LISTO**: resuelve el nombre con `CharacterCatalog.get_entry_by_config_id(power_fighter.id)`; dejó de mostrar el id crudo (`2026-11-21`).
- `CharacterMenu` **LISTO**: tablas y datos por `entry.config_id`; el preview de `SlotCard` ya no tiene el offset/hardcodeo de Tux (`2026-11-21`).
- `tux.person.cfg` y plantillas **LISTO**: `character_name` salió del cfg; quedan `[identity]`, `[momentum]`, `[horizontal_movement]`, `[vertical_movement]`, `[interval]`, `[duration_of_anims]` y `[anim_offset]` (`2026-11-21`).
- Movimiento desde cfg **LISTO**: `_apply_person_config()` aplica momentum, velocidades, `jump_impulse`, intervalos de pasos y `air_jump_duration`; `_build_instance()` toma `model` y `position_offset` del cfg (`2026-11-21`).
- Offset de colgamiento **LISTO**: `hanging_anim_offset` se lee de `[anim_offset]` en `.person.cfg`, vive en `PersonConfig` y lo aplica `PowerFighterConfigurer` con `set_anim_offset()`; antes estaba quemado en el configurer (`2026-11-22`).
- `FighterConfig` **LISTO**: los 15 ataques normales salen de `data/characters/tux.fighter.cfg`, con loader único en `CharacterRegistry` y asignación directa vía `_apply_fighter_config()`; la plantilla `data/templates/name.fighter.cfg` quedó alineada con el loader (`2026-11-23`).
- Config de peleador **LISTO**: `FighterConfig` cubre fighter y `PowerFighterConfig` cubre power attacks; la separación dejó de estar diferida (`2026-11-23`, actualizado `2026-11-25`).

#### Audio y cfg de peleador (`2026-11-24`)
- SFX de ataque **LISTO (parcial)**: `Fighter` implementa `_attack_sounds()` con `stream_attack` y las listas `fight_moves_with_simple_sound` / `fight_moves_with_hitspawn_sound`; `Person::_process_sound()` corre `_movement_sounds()` y luego el hook. Known issue vigente: hit suena al spawnear y escudo suena hit aunque bloquee (`2026-11-24`, actualizado `2026-11-25`).
- Secciones `*_attack` renombradas en fighter cfg **LISTO**: la sección es la anim y ya no se lee `name`; `CharacterRegistry._fight_move()` arma `name` desde la key de sección (`2026-11-24`).
- `set_damage(dmg, dir)` **LISTO**: entrada única de daño en `Person`; `HitboxDamage` ya manda daño + dirección y el primer frame de daño dispara el SFX de golpe (`2026-11-24`).

#### Registry, configurer y audio (`2026-11-25`)
- `PowerFighterConfig` **LISTO**: existe `scripts/helpers/characters/power_fighter_config.gd`, `CharacterRegistry.load_power_fighter_config()` lee `<id>.power_fighter.cfg` y `PowerFighterConfigurer` aplica `power_attacks` sin overrides de Tux (`2026-11-25`).
- Tux sin hardcode **LISTO**: usa `.person.cfg`, `.fighter.cfg` y `.power_fighter.cfg`; `standard` sigue siendo base/dummy sin cfg, con defaults en prefab/code (`2026-11-25`).
- `[fight_moves]` **LISTO**: `FighterConfig` trae `fight_moves_with_simple_sound` y `fight_moves_with_hitspawn_sound`; el prefab ya no guarda esos defaults y `tux.fighter.cfg` es la fuente (`2026-11-25`).
- SFX de power attacks **LISTO (parcial)**: en Tux suenan cuatro al spawnear (`down`, `up`, `air_down`, `air_up`); siguen mudos `power_attack` y `air_power_attack` (`2026-11-25`).
- Ideas de audio y combate **IDEA / NO IMPLEMENTADO**: `AudioStreamLayerPlayer3D`, tipo de hitbox y carga de ataques registrados en [docs/ideas/audio-y-combate.md](ideas/audio-y-combate.md) (`2026-11-25`).

#### Fichas de estado de clases (`2026-11-26`)
- `Person`, `Fighter` y `PowerFighter` **LISTO**: fichas nuevas en [clase-person.md](arquitectura/clase-person.md), [clase-fighter.md](arquitectura/clase-fighter.md) y [clase-power-fighter.md](arquitectura/clase-power-fighter.md), con hooks, estado interno, invariantes y deudas de refactor; enlaces cruzados mínimos.

- `Platform` **LISTO (código)**: usa `$CollisionShape3D` fijo, exige `BoxShape3D` con `assert` y calcula su AABB directo sin `GlobalUtils`; el getter `_box` centraliza el cast. `GameManager` y `CameraFollow` ya calculan sus bounds con helpers propios (`2026-12-02`).
    - La validación de tipo no busca evitar crash: busca afirmar la arquitectura y avisa con `assert` que no se meta geometría no soportada.

- Regla de bounds/AABB **DOCUMENTADO**: cada dueño del área calcula su AABB/bounds de forma específica; no se delega en utilidades globales. Motivo: mantenimiento/debug local, menos indirección y rendimiento marginal; ver [nota-bounds-aabb.md](arquitectura/nota-bounds-aabb.md) (`2026-12-04`).

### FALTA / en progreso

#### `2026-12`

- Assets de personaje **DOCUMENTADO**: se mantiene un `.glb` único (malla + esqueleto + animaciones + `AnimationPlayer`); se recomienda no embeber texturas/materiales finales y usar material placeholder. Texturas externas en `assets/models/<id>/`; `[identity]` podrá llevar `textures_dir` y `materials_dir` opcionales (pendientes de implementación) (`2026-12-06`).
- `NpcController` giro en orilla **LISTO (código)**: usa `_person.last_collider` y, si es `Platform`, su AABB para voltear antes de caer; solo aplica en piso y con umbral fijo de `1.0`. El recovery apunta a `_get_platfrom_recovery_target()`, que hace clamp dentro del AABB con margen `0.35`. Falta tunear el margen por tipo de personaje y queda como known issue el doble `if` que puede voltear dos veces en plataformas angostas (`2026-12-04`).
- Detección AABB **LISTO (parcial)**: ya se usa para recovery y giro del `NpcController`; falta generalizarla a otros nodos y quitar el tipado directo a `Platform` del camino principal (`2026-12-04`).
- `GravityBody3D` / `Person` `last_collider` **LISTO**: `last_collider` expone la última colisión de `move_and_slide()` cuando hay piso/techo/pared; `Person._build_frame()` lo refresca cada frame y `NpcController` lo consume para el giro (`2026-12-04`).
- `Fighter` ataque saltarín **LISTO**: `_clear_hitboxes_damages()` corre al final de `_cancel_action()` cuando no hay ataque activo; si te pegan en el aire y el último ataque era saltarín, `_last_attack` se anula para permitir reintentarlo. El contador `_attack_jump_count` sigue reiniciándose por `_reset_counts_by_impact()` (`2026-12-04`).

#### `2026-11`

- `PersonType.FIGHTER` **LISTO**: el configurer sabe construirlo y el debug ya lo usa.
- `PersonConfigurer` **KNOWN ISSUE**: `set_script()` para `PERSON`/`FIGHTER` desde el prefab de `PowerFighter` recrea el `script_instance` y puede reiniciar los `@export` de SFX; verificar audio y exportados después del cambio de capa (`2026-11-28`).
- `Person` / `Fighter` **KNOWN ISSUE**: conviven pares de first frame (`_first_frame_on_floor` vs `_first_frame_on_foot`, y `_first_attack_frame` vs `_first_frame_of_spawned_hitbox`); decidir si se consolidan o se documentan como contrato (`2026-11-28`).
- `Person._process_stun()` **KNOWN ISSUE**: confirmar que el flujo sin el `return` inmediato tras `_apply_heavy_hitstun()` siga siendo el deseado al mover hooks (`2026-11-28`).
- `GravityBody3D.set_collision_shape()` **FALTA**: quedó sin llamadas; definir si se usa para colisiones por capa o si se elimina (`2026-11-28`).

- `GameManager` **FALTA**: módulo de velocidad de juego (cámara lenta, freeze al golpe killer).
- `GameManager` **FALTA**: `MatchHUD`, puente entre las reglas y el `FightHud` para sacar el contrato de señales del manager.

- SFX de movimiento **EN PROGRESO**: bandera `_first_jump_frame` (en `_move` y en la subida de orilla) ya dispara el sonido de salto sin inferirlo de `last_force <= 0`; `_process_sound()` asigna `stream_*` y hace `play()`, pero sigue con `print` de placeholder. Falta decidir players fijos vs `AudioStreamLayerPlayer3D`. Ya hay 18 `.wav` y 5 randomizers; `whip_01/02/03.wav` son placeholders sin uso.

- Audio centralizado y carga de ataques **IDEA / NO IMPLEMENTADO**: ver [docs/ideas/audio-y-combate.md](ideas/audio-y-combate.md) (`2026-11-25`).

- Heavy hitstun **KNOWN ISSUE / TUNEO**: el umbral actual no es una decisión fija; puede migrar a porcentaje de daño o a una propiedad dedicada para hitstun acumulativo (`2026-11-24`).

- UI full inglés **FALTA**: la UI ya trae textos en inglés sueltos (`Start`, `Controls`, `Back to menu`), pero siguen muchos literales en español en `.gd` y `.tscn` (`2026-11-21`).