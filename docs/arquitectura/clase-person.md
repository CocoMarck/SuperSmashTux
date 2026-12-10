# Clase: `Person`

> `Person` (`scripts/characters/person.gd:1`) es la capa base de los peleadores: hereda `GravityBody3D` (`person.gd:2`) y concentra movimiento 2D en mundo 3D, saltos, orillas, one-way platforms, daño recibido, stuns, audio de movimiento y el pipeline del frame. No decide ataques (`Fighter`) ni rol (lo decide un `PersonController3D` hijo).
>
> Verificado contra el working tree del 2026-12-04; incluye `rising without jumping`, el fix de orilla con `hanging` y `last_collider`.
>
> Rutas: `scripts/characters/person.gd`, `scripts/characters/gravity_body_3d.gd`, `scripts/characters/fighter.gd`, `scripts/characters/power_fighter.gd`, `scripts/match/person_configurer.gd`, `scripts/match/game_manager.gd`, `scripts/match/lives_manager.gd`, `scripts/match/spawn_point.gd`, `scripts/combat/hitbox_damage.gd`, `scripts/ui/fight_hud.gd`, `docs/arquitectura/arquitectura-personajes.md`, `docs/arquitectura/nota-person-configurer.md`, `docs/arquitectura/nota-person-type-por-slot.md`, `docs/combate/nota-knockback-acumulativo.md`, `docs/arte/audio.md`.

## Resumen

`Person` es concreta, no abstracta. Dueña de `_physics_process()` (`person.gd:1269`); `Fighter` y `PowerFighter` no lo reescriben, solo sobreescriben hooks. El cfg no vive aquí: `PersonConfigurer` aplica `@export` y setters desde `.person.cfg`, `.fighter.cfg` y `.power_fighter.cfg` a la instancia ya convertida en `Person`, `Fighter` o `PowerFighter` según `PersonData.type` (`person_configurer.gd:48-53`). Esta ficha describe el estado actual para refactor; la jerarquía sigue en [arquitectura-personajes.md](arquitectura-personajes.md) y los contratos de cfg en [nota-person-configurer.md](nota-person-configurer.md). La decisión de capa por slot está en [nota-person-type-por-slot.md](nota-person-type-por-slot.md).

## Superficie pública

| Símbolo | Línea orientativa | Quién lo usa | Nota |
|---|---|---|---|
| `id` (`@export`) | `person.gd:18` | `_apply_person_config()` (`person_configurer.gd:97`), `FightHUD._person_name()` (`fight_hud.gd:228-230`) | Identidad técnica. El prefab trae `&"standard"`. |
| `init_looking_at_right` (`@export`) | `person.gd:23` | `_get_initial_facing()` (`person.gd:194`), `SpawnPoint.spawn()` (`spawn_point.gd:7`, facing en `spawn_point.gd:29`) | Orientación inicial; también se reaplica en `respawn()`. |
| `walking_speed`, `running_speed`, `jump_impulse` (`@export`) | `person.gd:21-26` | `_apply_person_config()` (`person_configurer.gd:108-110`), `_move()` (`person.gd:549-587`) | Defaults 3 / 8 / 10. `jump_impulse` también se mete en `JumpSignals` (`person.gd:1039`). |
| `hp`, `damage_percentage` (`@export`) | `person.gd:29-30` | `set_damage()` (`person.gd:757`), `FightHUD` (`fight_hud.gd:194`), `GameManager` (`game_manager.gd:148-153`), `Fighter._shield_defence()` (`fighter.gd:744`) | `hp` baja con cada golpe; la HUD y el ranking leen el porcentaje. Muerte por `hp == 0` sigue pendiente. |
| `walk_step_interval`, `run_step_interval`, `crouch_move_step_interval` (`@export`) | `person.gd:33-35` | `_apply_person_config()` (`person_configurer.gd:111-113`), `_get_step_interval()` (`person.gd:1171`) | Cadencia de pasos; `0.0` significa "sin sonido de paso". |
| `_audio_bank: AudioBank3D` (`@onready`) | `person.gd:47` | `_movement_sounds()` (`person.gd:1186`) | Banco de SFX hijo (`$AudioBank3D`); reproduce por nombre de nodo: `step`, `jump`, `land`, `hit`. Sin `stream_*` exportados ni player único. Detalle en [audio.md](../arte/audio.md). |
| `block_move` | `person.gd:44` | Solo el comentario de `GameManager._set_persons_frozen()` (`game_manager.gd:179-187`) | Sin lectores reales. El congelamiento usa `process_mode`, no este flag. |
| `grabbed` | `person.gd:122` | `Fighter` (`fighter.gd:831-854`), `_block_inputs()` (`person.gd:451`), `_not_normal_move_anim()` (`person.gd:1116`) | Lo escribe `Fighter`; `Person` lo lee para inputs, animación y KO. |
| `controller` | `person.gd:171-181` | `create()` (`person_configurer.gd:55-62`), `SpawnPoint` (`spawn_point.gd:23`), `LivesManager` (`lives_manager.gd:108-112`) | El setter libera el controller anterior y mete el nuevo como hijo. Lo consume `_process_controller()` (`person.gd:1274`). `FightHud` ya no lo inspecciona: recibe `is_player` en `person_spawned`. |
| `last_collider` (heredado de `GravityBody3D`) | `gravity_body_3d.gd:25-27` | `NpcController.get_input()` (`npc_controller.gd:384-393`) | Último collider de `move_and_slide()`; se actualiza en `_set_last_collider()` (`gravity_body_3d.gd:139-145`) y `Person._build_frame()` lo refresca (`person.gd:1051`). Solo se escribe cuando el frame reporta piso/techo/pared. |
| `set_material()` | `person.gd:226` | Llamada comentada en `game_manager.gd:97` | Asigna `_mesh_instance.material_override` (`person.gd:234`); hoy nadie la invoca en caliente. |
| `set_mesh()` | `person.gd:236` | Sin llamadas; el cfg reemplaza el modelo en `_build_instance()` (`person_configurer.gd:74-89`) | Cambia `_mesh_instance.mesh` y depende de que `_ready()` ya haya resuelto nodos. |
| `respawn()` | `person.gd:243` | `_handle_death()` de `LivesManager` (`lives_manager.gd:87`) | Reinicia posición, `_target_velocity`, daño, saltos, `grabbed`, stuns, orilla y first frames (`person.gd:266`); además reengancha `_horizontal_move` y `_allow_jump` (`person.gd:248-249`). |
| `set_damage()` | `person.gd:757` | `HitboxDamage` (`hitbox_damage.gd:29`), `set_thrown_move()` (`person.gd:833`) | Si no hay inmunidad: baja hp, suma porcentaje y dispara knockback/hitstun vía `_set_damage_move()`. |
| `set_thrown_move()` | `person.gd:826` | `Fighter._grabbing_move()` (`fighter.gd:876`) | Limpia heavy, saca `grabbed`, llama `set_damage(damage)` sin dirección y luego sobrescribe `_knockback_direction`; fija hitstun base + heavy. |
| `set_momentum()` | `person.gd:1312` | `_apply_person_config()` (`person_configurer.gd:101-103`) | Cuatro floats: aceleración/fricción en piso, aceleración en aire y fricción de knockback. |
| `set_duration_of_anims()` | `person.gd:1320` | `_apply_person_config()` (`person_configurer.gd:100`) | Escribe `_air_jump_duration`. |
| `set_anim_offset()` | `person.gd:1323` | `_apply_person_config()` (`person_configurer.gd:106`) | Escribe `_hanging_anim_offset`, usado al anclar la orilla (`person.gd:359-361`). |

## Hooks y pipeline

Orden exacto de `_physics_process()` (`person.gd:1269-1308`):

```text
_process_controller(delta, _last_frame)   # person.gd:1284
_build_frame(delta)                       # person.gd:1287
_tick_frame(delta, frame)                 # person.gd:1288
_process_action(delta, frame)             # person.gd:1291
_process_damage(delta, frame)             # person.gd:1294
_cancel_action(frame)                     # person.gd:1297
_process_visual(frame)                    # person.gd:1300
_animate(delta, frame)                    # person.gd:1303
_process_first_frame_of_event(delta, frame) # person.gd:1306
_process_effects(delta)                   # person.gd:1309
_process_sound(delta, frame)              # person.gd:1312
_commit_frame(delta, frame)               # person.gd:1315
_last_frame = frame                       # person.gd:1318
```

`_build_frame()` (`person.gd:1037`) corre one-way → `_vertical_force()` → `_move()` → `_get_move_states()`, reafirma `move_states.hanging` y refresca `last_collider` con `_set_last_collider()` (`person.gd:1042-1051`). `_commit_frame()` (`person.gd:1150`) empuja bodies, copia `_target_velocity` a `velocity`, hace `move_and_slide()` y fija la Z. `_last_frame` (`person.gd:164`) se asigna al final del `_physics_process()` (`person.gd:1318`) para que lo lea el controller en el próximo frame.

Hooks overridables por `Fighter`:

- `_false_inputs()` (`person.gd:454`) → `fighter.gd:329`, y `power_fighter.gd:133` suma `_power_attack = false`.
- `_reset_counts_by_impact()` (`person.gd:1048`) → `fighter.gd:909`.
- `_reset_counts_by_move_state()` (`person.gd:1054`) → `fighter.gd:913`.
- `_process_action()` (`person.gd:1221`) → `fighter.gd:920`; además `Fighter` recalcula `_horizontal_move` / `_allow_jump` en cada frame (`fighter.gd:963-972`).
- `_cancel_action()` (`person.gd:1227`) → `fighter.gd:985`.
- `_process_visual()` (`person.gd:1233`) → `fighter.gd:1043`.
- `_attack_sounds()` (`person.gd:1239`) → `fighter.gd:1046`.
- `_need_another_middle_stun()` (`person.gd:1243`) → `fighter.gd:1005` (blockstun de escudo).
- `_not_normal_move_anim()` (`person.gd:1104`) → `fighter.gd:1011`.
- `_clean_first_frame_of_event()` (`person.gd:1247`) → `fighter.gd:1057`.
- `_collect_controller_input()` (`person.gd:1255-1262`) copia dirección, `_walk` y `_jump`; `Fighter` lo sobreescribe (`fighter.gd:1062-1072`) para agregar `attack` / `grab` / `shield` y `PowerFighter` (`power_fighter.gd:155-166`) para sumar `power_attack`.

`_process_stun()` (`person.gd:1074`) está centralizado en `Person` y `Fighter` ya no lo sobrescribe: el punto de extensión es `_need_another_middle_stun()` (`person.gd:1243`). Entra con `_first_frame_on_foot = false` (`person.gd:1079`); hitstun y hard landing cortan con `return` (`person.gd:1082`, `person.gd:1089`), igual que el hook de middle stun cuando devuelve `true` (`person.gd:1085-1086`). Heavy hitstun ya **no** tiene `return` propio: sigue de frente al hook y al hard landing (`person.gd:1083-1089`). `Fighter` puede cancelar heavy hitstun en aire con un air attack si hay `air_count` suficiente (`fighter.gd:996-1000`).

## Estado interno y game feel

- **Movimiento/salto**: aceleraciones y fricciones `person.gd:73-76`; `_max_jumps` / `_jump_count` `person.gd:79-80`; `_air_jump_time` (`person.gd:64`) se inicializa en `_move_anim()` desde `_first_jump_frame` (`person.gd:700-701`) y se descuenta al reproducir la anim de salto (`person.gd:717-732`); `states.jumping` nace de `_air_jump_time > 0` (`person.gd:638`) y, mientras `velocity.y > 0`, lo decide `not _rising_without_jumping` (`person.gd:639-641`, antes `_jump_count > 0`); `_set_jumps_to_max()` ya no resetea el timer (`person.gd:692-693`). `rising` y `falling` limpian ese timer (`person.gd:733-738`): el `= 0` en `falling` lo restaura el fix del 2026-11-30 después de que el commit `4d71e15` lo quitara, para que `jumping` no se quede pegado al caer. `states.rising` es velocidad Y positiva y, sin salto contado, reproduce `air_rising` (`person.gd:733-735`). Compuertas `_horizontal_move` / `_allow_jump` `person.gd:96-97`; dirección y facing `person.gd:88-90` (`_set_x_not_zero_value()` en `person.gd:212`).
- **`_rising_without_jumping`**: privado en `person.gd:69`. Se prende en `_set_damage_move()` cuando `_knockback_direction.y > 0` (`person.gd:811`) y se limpia en dos caminos: un `_first_jump_frame` real en `_move()` (`person.gd:589-593`) y la subida de orilla en `_ledge_grab()` (`person.gd:307-314`). Con `velocity.y > 0`, `_get_move_states()` invierte ese flag para separar "subo por salto" de "subo por golpe" (`person.gd:639-641`): el golpe hacia arriba cae en `air_rising` y el salto conserva la anim de salto. Es estado de animación/game feel, no de física ni de conteo de saltos; `_jump_count` sigue mandando en la física y en `JumpSignals`. El ataque saltarín de `PowerFighter` quedó validado con este contrato (`2026-11-28`).
- **Flancos de input y buffer**: `_walk`, `_move_*`, `_jump` `person.gd:125-132`; memoria `_was_*` y flancos `_down_pressed` / `_up_pressed` / `_left_pressed` / `_right_pressed` `person.gd:139-147`; `_direction_buffer_timer` `person.gd:150`. El cálculo vive en `_move()` (`person.gd:482-506`) y `GameBalance.INPUT_BUFFER_WINDOW`.
- **Ledges**: `_hanging_ledge`, `_hanging_right_side`, `_hang_position`, `_ledge_release_count` `person.gd:152-155`; `_hanging_anim_offset` `person.gd:183`; soltar `person.gd:271`; agarrar por zona espacial `person.gd:280-370`. Colgado, arriba te subes con `if _up_pressed or _jump and _jump_count < _max_jumps` (`person.gd:307`): o sea `_up_pressed or (_jump and _jump_count < _max_jumps)`; la flecha arriba siempre sirve y el botón de salto solo si quedan saltos. La subida es un salto sintético: `_ledge_grab()` pone el impulso y fuerza `_rising_without_jumping = false` y `_first_jump_frame = true` (`person.gd:309-314`), así que `_move_anim()` arma `_air_jump_time` y `_movement_sounds()` reproduce `jump` vía `_audio_bank` el mismo frame (`person.gd:700-701`, `person.gd:1213-1215`), sin pasar por `_move()`. El SFX es deseado y confirmado por el dev. `_get_move_states()` calcula `hanging` (`person.gd:633`), `falling` lo excluye (`person.gd:643`) y lo mete en el diccionario (`person.gd:689`); `_build_frame()` lo reafirma para el frame (`person.gd:1047`). La IA lee `_last_frame`, asignado al final del ciclo (`person.gd:1314`), así que ve `hanging` con un frame de retraso: detalle no obvio si se mira el recovery de `NpcController`.
- **One-way platforms**: `_drop_through_count`, `_one_way_ignored`, `_last_floor_one_way`, `_one_way_coyote_count` `person.gd:159-162`; resolución en `_one_way_platforms()` (`person.gd:385-444`).
- **Daño / hitstun / heavy / KO / grabbed**: `_normal_damage_power`, `_knockback_direction`, `_hitstun_time`, `_knockback_decay_time`, `_damage_degrees`, `_last_damage`, `_last_damage_percentage`, `_taking_damage_count` `person.gd:100-107`; `_heavy_hitstun_*` `person.gd:110-112`; `_knockout_time` `person.gd:135`; `grabbed` `person.gd:122`; inmunidad y parpadeo `person.gd:118-119`. `_set_damage_move()` también decide `_rising_without_jumping` con la dirección del knockback (`person.gd:805`). El knockback hoy se reinicia por golpe; ver [nota-knockback-acumulativo.md](../combate/nota-knockback-acumulativo.md).
- **Hard landing**: `_hard_landing_time` `person.gd:115`, active check `person.gd:845`, descuento `person.gd:848`, detección por fuerza/tiempo de caída en `_move()` `person.gd:596-614`.
- **`_first_frame_on_floor`**: declarado en `person.gd:187`. Se calcula en `_process_first_frame_of_event()` cuando el último `air_count` era positivo, ya se está `on_floor` y no se está recibiendo daño (`person.gd:1173-1177`); también se prende al terminar hitstun (`person.gd:882`). Lo consume el SFX de aterrizaje (`land`, `person.gd:1208-1210`) y el gate de ataque saltarín de `Fighter` (`fighter.gd:417-421`). Se limpia en `_clean_first_frame_of_event()` (`person.gd:1261-1266`).
- **`_first_frame_on_foot`**: declarado en `person.gd:189`. Se prende al terminar (o cancelarse fuera del piso) el hard landing en `_apply_hard_landing()` (`person.gd:856`) y al completar el get-up del heavy hitstun en `_heavy_hitstun_get_up_move()` (`person.gd:924`). Se consulta en `can_jump`, dentro de `_move()` (`person.gd:494`), y se limpia al entrar a `_process_stun()` (`person.gd:1094`) y en `_clean_first_frame_of_event()` (`person.gd:1261-1266`). Su propósito es de game feel: si el jugador traía el input de salto sostenido durante el stun o el aterrizaje, ese frame no debe leerse como flanco nuevo apenas se levanta; el frame siguiente ya puede saltar con el mismo botón. **No es sinónimo de `_first_frame_on_floor` ni de `_rising_without_jumping`**.
- **Audio**: `_audio_bank` `person.gd:47`, `_step_time` / `_was_stepping` `person.gd:50-51`, `_get_step_interval()` `person.gd:1180-1184`, `_movement_sounds()` `person.gd:1186-1224`, `_process_sound()` `person.gd:1226-1232`. Los first frames de daño y piso se calculan en `_process_first_frame_of_event()` (`person.gd:1167-1177`), pero `_first_jump_frame` vive en `_move()` (`person.gd:591`) y también lo prende la subida de orilla (`person.gd:316`); en ambos casos reproduce `jump` (`person.gd:1213-1215`) y limpia `_rising_without_jumping` (`person.gd:315`, `person.gd:595`).

## Invariantes

- **`$CollisionShape3D`**: lo exige `GravityBody3D._ready()` (`gravity_body_3d.gd:118-121`). De ahí salen `get_width()`, `get_height()`, `_get_feet_position()` y `_get_head_y()` (`gravity_body_3d.gd:24-41`, `gravity_body_3d.gd:104-109`).
- **`_target_velocity`**: pertenece a `GravityBody3D` (`gravity_body_3d.gd:14`). `Person` la escribe en `_move()` (`person.gd:571`), `_apply_hitstun()` (`person.gd:863-868`), `respawn()` (`person.gd:250`) y `_commit_frame()` (`person.gd:1150`); `velocity` solo se asigna en el commit (`person.gd:1150`).
- **`last_collider`**: vive en `GravityBody3D` (`gravity_body_3d.gd:22`) y se expone con getter (`gravity_body_3d.gd:25-27`). `_set_last_collider()` (`gravity_body_3d.gd:139-145`) solo lo escribe si el frame reporta piso/techo/pared y hay una colisión de `move_and_slide()`; usa la última. `Person._build_frame()` lo refresca (`person.gd:1051`) y `NpcController` lo consume para el giro de orilla (`npc_controller.gd:384-393`). Como el controller lee `_last_frame`, el valor puede venir del frame anterior.
- **Z segura**: `_safe_z_coord` (`person.gd:51`) se captura en `_ready()` (`person.gd:1019`) y se fuerza en `_ensure_safe_z_coord()` (`person.gd:981`), llamado desde `_commit_frame()` (`person.gd:1158`).
- **Jerarquía del modelo**: `Visual → get_child(0) → Pivot → Skeleton3D → MeshInstance3D`, con `AnimationPlayer` hijo del modelo (`person.gd:1015-1020`). `_build_instance()` (`person_configurer.gd:74-89`) depende del mismo orden. Contrato en [asset-personaje.md](../arte/asset-personaje.md).
- **`standard` sin cfg**: es base/dummy a propósito; no migrar sus defaults a cfg "por higiene". Detalle y invariante completa en [nota-person-configurer.md](nota-person-configurer.md). El tipo del slot puede cambiar la capa sin inventar cfg; ver [nota-person-type-por-slot.md](nota-person-type-por-slot.md).

## Deudas / puntos de refactor

- `block_move` (`person.gd:44`) no lo lee nadie; `GameManager` lo menciona solo para decir que no lo usa (`game_manager.gd:182`). Decidir si se elimina o se integra en `_block_inputs()` (`person.gd:451`).
- Comparaciones float exactas: `_air_count == delta` (`person.gd:530`) y `_taking_damage_count == delta` (`person.gd:1158`). Con `delta` variable son frágiles; mejor contador explícito o `is_zero_approx()`.
- `_false_inputs()` (`person.gd:454-463`) limpia dirección, `_jump` y flancos, pero no limpia `_walk` (lo escribe `_collect_controller_input()` en `person.gd:1261`). El copiado de input ya está repartido entre `Person` (`person.gd:1255-1262`), `Fighter` (`fighter.gd:1062-1072`, agrega `_attack` / `_grab` / `_shield`) y `PowerFighter` (`power_fighter.gd:155-166`, agrega `_power_attack`); falta una única lista de inputs a copiar y cancelar.
- Caída rápida aplicada un frame después: `_build_frame()` consume `_fall_acceleration_multiplier` y `_last_can_down_hard` en `_one_way_platforms()` / `_vertical_force()` (`person.gd:1032-1035`), pero ambos se calculan en `_move()`, que corre después (`person.gd:524-537`). El empujoncito de drop-through y la gravedad x2 llegan un frame tarde.
- `_push_bodies_apart()` (`person.gd:976-1000`) muta `collider.position.x` ajeno; el propio doc lo tilda de "muy tosco" (`person.gd:979`) y propone un `set_push_move` público (`person.gd:981`).
- Prints de debug: `_movement_sounds()` (`person.gd:1223-1224`) y el cálculo de hard landing (`person.gd:619-621`); además `HitboxDamage` (`hitbox_damage.gd:28`). [audio.md](../arte/audio.md) ya lo marca como known issue.
- Centralización de first frames incompleta: `_process_first_frame_of_event()` (`person.gd:1167`) calcula daño y piso; `_first_jump_frame` se reparte entre `_move()` (`person.gd:591`) y la subida de orilla (`person.gd:316`), y en ambos caminos gobierna la salida de `_rising_without_jumping` (`person.gd:315`, `person.gd:595`, `person.gd:813`) y el SFX `jump` (`person.gd:1213-1215`); `_first_frame_on_foot` se reparte entre hard landing, get-up y `_process_stun()` (`person.gd:856`, `person.gd:924`, `person.gd:1094`). Además `_clean_first_frame_of_event()` (`person.gd:1261`) solo se llama desde `respawn()` (`person.gd:268`), aunque su doc diga que se usa en `_process_first_frame_of_event()`; `Fighter` mantiene los suyos en `fighter.gd:325-326`.
- **`_first_frame_on_floor` vs `_first_frame_on_foot`**: no son sinónimos y conviene decidir si se consolidan o si se documenta la diferencia como contrato. Detalle compartido en [nota-person-type-por-slot.md](nota-person-type-por-slot.md).
- **Validar `_process_stun()` sin `return` en heavy hitstun**: el corte ya no está después de `_apply_heavy_hitstun()` (`person.gd:1083-1089`). Confirmar que caer al hook de middle stun y al hard landing siga siendo el comportamiento deseado antes de mover hooks.
- **`GravityBody3D.set_collision_shape()` sin llamadas**: existe en `gravity_body_3d.gd:112-116`, pero nadie lo invoca. Definir si se usa para personalizar colisiones por capa o si se elimina.

## Ver también

- [clase-fighter.md](clase-fighter.md) — ficha de estado de `Fighter`, el primer consumidor de hooks.
- [clase-power-fighter.md](clase-power-fighter.md) — ficha de estado de `PowerFighter`, doble salto y power attacks.
- [arquitectura-personajes.md](arquitectura-personajes.md) — jerarquía `Person` / `Fighter` / `PowerFighter`.
- [nota-person-configurer.md](nota-person-configurer.md) — contratos de `.cfg`, `standard` sin cfg y orden de nodos.
- [nota-person-type-por-slot.md](nota-person-type-por-slot.md) — `PersonType` por slot, capa desde el prefab único y deudas aguas abajo.
- [nota-knockback-acumulativo.md](../combate/nota-knockback-acumulativo.md) — deuda del reset de knockback en `set_damage()`.
- [audio.md](../arte/audio.md) — SFX placeholders, prioridad de streams y print pendiente.
- [nota-power-fighter-controller.md](nota-power-fighter-controller.md) — rol por nodo hijo y uso de `_last_frame`.
- [asset-personaje.md](../arte/asset-personaje.md) — contrato de nodos del `.glb`.
- [uml-arquitectura.md](uml-arquitectura.md) — mapa de clases completo.
