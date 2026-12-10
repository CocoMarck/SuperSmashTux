# Nota: PersonType por slot (un prefab para Person / Fighter / PowerFighter)

> Verificado contra HEAD `916aa7c` el 2026-11-30. Rutas: `scripts/helpers/global_utils.gd`,
> `scripts/helpers/match/person_data.gd`, `scripts/ui/character_menu.gd`, `scripts/ui/main_menu.gd`,
> `scripts/match/person_slots.gd`, `scripts/match/game_manager.gd`, `scripts/match/spawn_point.gd`,
> `scripts/match/person_configurer.gd`, `prefabs/standard_power_fighter.tscn`,
> `scripts/match/lives_manager.gd`, `scripts/ui/fight_hud.gd`.

## Decisión

`GlobalUtils.PersonType { PERSON, FIGHTER, POWER_FIGHTER }` vive en `scripts/helpers/global_utils.gd:6`.
El tipo viaja en `PersonData.type` (`scripts/helpers/match/person_data.gd:4`), no en el prefab ni en el
controller.

Las tres decisiones de un slot van separadas:

| Dato | Archivo | Qué responde |
|---|---|---|
| `PersonData.control` (`person_data.gd:5`) | `GlobalUtils.ControlType` | Quién controla: `PLAYER`, `NPC` o `NONE`. |
| `PersonData.config_id` (`person_data.gd:6`) | `CharacterRegistry` / `CharacterCatalog` | Qué personaje es: `standard`, `tux`, ... |
| `PersonData.type` (`person_data.gd:4`) | `GlobalUtils.PersonType` | Qué capa de capacidad se construye: `Person`, `Fighter` o `PowerFighter`. |

El prefab `prefabs/standard_power_fighter.tscn` es la única base. La capa final se decide al armar la
instancia, no al guardar la selección ni al crear el controller.

## Flujo real

```mermaid
flowchart LR
    UI[CharacterMenu / main_menu debug] -->|PersonData.type| MM[MatchMenu / debug]
    MM -->|slot: PersonData| SLOTS[PersonSlots]
    SLOTS --> GM[GameManager]
    GM -->|slot.config_id + slot.type + slot.control| SP[SpawnPoint.spawn]
    SP -->|config_id, person_type, control_type| PC[PersonConfigurer.create]
    PC --> OUT[Person / Fighter / PowerFighter]
```

1. La UI o el debug crean el `PersonData`: `CharacterMenu` (`scripts/ui/character_menu.gd:296-297`)
   fija `data.type = GlobalUtils.PersonType.POWER_FIGHTER` y `MatchMenu._start_match()` lo guarda con
   `level.person_slots.set_slot()` (`scripts/ui/match_menu.gd:285-296`). El debug de
   `main_menu.gd:45-59` usa `FIGHTER` para el slot 2 y `POWER_FIGHTER` para el slot 3; el slot de NPC
   queda armado pero con el `set_slot()` comentado (`main_menu.gd:61-67`).
2. `PersonSlots.set_slot()` (`scripts/match/person_slots.gd:11-17`) guarda ese `PersonData` por id de
   slot. No interpreta el tipo: solo valida que el `config_id` sea jugable.
3. `GameManager._spawn_all_persons()` (`scripts/match/game_manager.gd:69-98`) lee cada slot y llama
   al `SpawnPoint` con `slot.config_id`, `slot.type`, `slot.control`, `slot.player_id` y `slot.npc_id`.
   Después registra el `Person` en `_persons`, lo pasa a `LivesManager.track()`, lo agrega al árbol,
   emite `person_spawned` y lo registra como focus de la cámara.
4. `SpawnPoint.spawn()` (`scripts/match/spawn_point.gd:7-19`) delega en
   `PersonConfigurer.create(config_id, person_type, control_type)` y después asigna el id del
   controller, la orientación inicial y la posición del marcador.
5. `PersonConfigurer.create()` (`scripts/match/person_configurer.gd:8-64`) instancia el prefab, elige
   la capa con `person_type`, aplica las configs que correspondan, asigna el controller y devuelve un
   `Person`.

## Construcción con prefab único

El prefab trae `script = power_fighter.gd` en la raíz (`prefabs/standard_power_fighter.tscn:4,19-20`).
`PersonConfigurer.create()` parte de ahí y solo cambia el script cuando la capa lo pide:

| `person_type` | Dónde | Resultado |
|---|---|---|
| `PERSON` | `_power_fighter_prefab_to_person()` (`person_configurer.gd:68-72`) | Quita `Visual/ShieldMeshInstance3D` y hace `set_script(Person)`. |
| `FIGHTER` | `person_configurer.gd:42-43` | Hace `set_script(Fighter)`. |
| `POWER_FIGHTER` | `person_configurer.gd:44-45` | No toca el script; se queda con `PowerFighter`. |

El orden importa: `_build_instance()` corre primero (`person_configurer.gd:34-36`), luego viene el
cambio de capa (`:39-45`) y recién después se aplican las configs (`:48-53`) y el controller
(`:55-62`). Así los chequeos `is Fighter` y `is PowerFighter` ven la clase ya convertida.

## Config por capa e invariante

- `.person.cfg`: se carga siempre que exista (`person_configurer.gd:19,24-26,48-49`).
- `.fighter.cfg`: se aplica solo si `prefab is Fighter` (`:27-29,50-51`). Como `PowerFighter` hereda
  `Fighter`, eso incluye también al slot `POWER_FIGHTER`.
- `.power_fighter.cfg`: se aplica solo si `prefab is PowerFighter` (`:30-32,52-53`).

`standard` sigue sin cfg a propósito (`person_configurer.gd:4`). No es un descuido: es la base/dummy
jugable y sus defaults viven en el prefab y en el código. La invariante completa está en
[nota-person-configurer.md](nota-person-configurer.md).

## Por qué

El rol `PLAYER`/`NPC` sigue siendo composición: `ControlType` decide qué controller se crea y el setter
`controller` lo agrega como hijo (`person_configurer.gd:55-62`, `spawn_point.gd:21-27`). Eso no cambió.

Lo que cambió es que `set_script()` volvió, pero **solo para capacidad/capa**, no para rol. En
[nota-power-fighter-controller.md](nota-power-fighter-controller.md) la frase "ya no hay `set_script`"
es correcta si se lee acotada al rol de jugador/NPC y al riesgo histórico con los `@export`. En el HEAD
actual esa afirmación queda matizada (y contradicha si se lee en global): `PersonConfigurer.create()`
sí usa `set_script` para `PERSON` y `FIGHTER`. El detalle y la deuda de los `@export` están en la nota
nueva de configuración y en la sección de deudas de abajo.

## Aguas abajo

- `LivesManager` ya administra `Person`: la documentación del módulo lo dice (`lives_manager.gd:7`), sus
  señales son `Person` (`:11-14`), sus diccionarios usan `Person` como llave (`:22-24`) y
  `track()` / `get_lives()` / `_handle_death()` trabajan con `Person` (`:36-41`, `:53`, `:62`).
- `GameManager` ya cerró la migración: `_persons` y `get_valid_persons()` son
  `Dictionary[int, Person]` (`game_manager.gd:33,107-117`), `_spawn_all_persons()` reemplazó al viejo
  spawn (`:69-98`), `_set_persons_frozen()` congela a los `Person` (`:179-187`), y
  `get_winner() -> Person` y `_end_match(winner: Person)` cierran la partida (`:167-176`,
  `:194-205`). Sus únicas señales son `person_spawned(...)` y `match_ended(...)` (`:58-59`); ya no
  hay `get_lives()` en el manager.
- `FightHud` registra cualquier `Person` por `person_spawned`, sin descubrir hijos ni filtrar
  `PowerFighter` (`fight_hud.gd:98-133`, `:232-233`). `is_player` viene del signal, el nombre sale de
  `CharacterRegistry.display_name(person.id)` (`:228-230`) y el escudo solo se pide si
  `person is Fighter` (`:156-159`). Ver [nota-fight-hud.md](nota-fight-hud.md).

## FALTA / deudas

- **Selección normal con `FIGHTER`/`PERSON`**: manager y HUD ya los aceptan; `CharacterMenu` sigue
  fijando `POWER_FIGHTER` (`character_menu.gd:297`). El debug ya ejerce `FIGHTER` con el NPC
  comentado (`main_menu.gd:45-67`), pero la selección normal no ofrece esas capas.
- **`MatchHUD`**: sigue en backlog; hoy `GameManager._connect_hud_signals()` conecta las señales al
  `FightHud` (`game_manager.gd:246-262`). Ver [nota-fight-hud.md](nota-fight-hud.md).
- **Riesgo `set_script` + escena de audio**: `set_script` recrea el `script_instance` (sigue
  aplicándose para `PERSON`/`FIGHTER`), pero los SFX ya no dependen de `@export`: `Person`/`Fighter`
  usan `AudioBank3D` por nombre de nodo (`person.gd:47`, `fighter.gd:1061-1068`). El riesgo real es de
  escena/prefab: que falte el nodo `AudioBank3D` o una llave esperada (`step/jump/land/hit/attack`).
- **Flags `_first_frame_on_floor` vs `_first_frame_on_foot`**: no son sinónimos. `floor` se calcula en
  `_process_first_frame_of_event()` (`person.gd:1152-1155`) y se usa para el sonido de aterrizaje
  (`:1186-1188`) y el castigo de ataque saltarín en `Fighter` (`fighter.gd:417-421`). `foot` se marca y
  se resetea en stun/get up (`person.gd:841,867,908,1072,1242`) y bloquea el salto (`person.gd:485`).
  Falta decidir si se consolidan o si se documenta la diferencia como contrato.
- **Validar `_process_stun()` sin `return` tras heavy hitstun**: en HEAD `_apply_heavy_hitstun()`
  corre seguido de las etapas de middle stun y hard landing (`person.gd:1076-1082`); los `return`
  están en hitstun normal (`:1075`), middle stun (`:1079`) y hard landing (`:1082`). Falta confirmar
  que ese flujo siga siendo el deseado al mover hooks, no darlo por bug abierto.
- **`GravityBody3D.set_collision_shape()` sin llamadas**: está definido en
  `scripts/characters/gravity_body_3d.gd:112-115`, pero nadie lo invoca. Definir si se usa para
  personalizar colisiones por capa o si se elimina.

## Ver también

- [nota-person-configurer.md](nota-person-configurer.md): decisiones de configuración y contrato de `.cfg`.
- [nota-power-fighter-controller.md](nota-power-fighter-controller.md): rol por composición y el riesgo histórico de `set_script`.
- [clase-person.md](clase-person.md): superficie y pipeline de `Person`.
- [nota-fight-hud.md](nota-fight-hud.md): contrato del HUD con `Person`, `Fighter` y `PowerFighter`.
- [uml-arquitectura.md](uml-arquitectura.md): jerarquía `Person` → `Fighter` → `PowerFighter`.
