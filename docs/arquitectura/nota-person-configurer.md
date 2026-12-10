# Nota: Configuración de Person (PersonConfigurer)

> Cómo se separan tres decisiones independientes —quién controla, qué personaje es y qué capa de
> capacidad se construye—, qué hace `PersonConfigurer`, cómo lo usa `SpawnPoint` y cómo reparte
> `GameManager` las configuraciones.
> Verificado el 2026-11-07; actualizado el 2026-11-30 contra HEAD `916aa7c`. Rutas:
> `scripts/helpers/global_utils.gd`, `scripts/helpers/match/person_data.gd`,
> `scripts/helpers/characters/character_registry.gd`, `scripts/helpers/ui/character_catalog.gd`,
> `data/characters/identities.cfg`, `scripts/match/person_slots.gd`,
> `scripts/match/person_configurer.gd`, `scripts/helpers/characters/person_config.gd`,
> `scripts/helpers/characters/fighter_config.gd`,
> `scripts/helpers/characters/power_fighter_config.gd`, `data/characters/*.cfg`,
> `scripts/match/spawn_point.gd`, `scripts/match/game_manager.gd`,
> `scripts/match/match_time.gd`, `scripts/match/match_countdown.gd`,
> `scripts/ui/character_menu.gd`, `scripts/ui/match_menu.gd`, `scripts/ui/main_menu.gd`,
> `scripts/ui/fight_hud.gd`, `scripts/ui/components/character_menu/slot_card.gd`,
> `scripts/characters/person.gd`, `scripts/characters/fighter.gd`,
> `scripts/characters/power_fighter.gd`, `scripts/helpers/combat/attacks.gd`,
> `scripts/helpers/combat/power_attacks.gd`, `scripts/helpers/combat/fight_move.gd`.
> Fichas de estado de las clases: [Person](clase-person.md), [Fighter](clase-fighter.md) y [PowerFighter](clase-power-fighter.md).

## Resumen

La configuración de un peleador se parte en tres decisiones independientes:

- **`ControlType`**: quién lo controla (`PLAYER`, `NPC` o `NONE`). No dice nada del modelo ni de sus stats.
- **`config_id: StringName`**: qué personaje es (`&"standard"`, `&"tux"`, ...). No dice nada de quién lo controla.
- **`PersonType`**: `PERSON`, `FIGHTER` o `POWER_FIGHTER`. Define la capa de capacidad que se arma
  desde el prefab único; viaja en `PersonData.type` y no toca el controller. Detalle en
  [nota-person-type-por-slot.md](nota-person-type-por-slot.md).

Con eso, cualquier combinación es válida: un `PLAYER` con Tux, un `NPC` con Standard, un slot
`PERSON` con Tux, etc. `PersonConfigurer` es la clase que materializa esas tres decisiones:
`create(config_id, person_type, control_type) -> Person` instancia el prefab base, elige la capa,
aplica el modelo y los datos, y asigna el controller.

El `config_id` ya no es un enum: lo emite `CharacterRegistry` desde
`data/characters/identities.cfg` y lo consume `CharacterCatalog` en la selección.

---

## 1. `CharacterType` → `ControlType` + `config_id`

### Antes

`GlobalUtils` tenía un solo enum:

```gdscript
enum CharacterType { PLAYER, NPC }
```

Ese enum mezclaba dos decisiones distintas. Un `CharacterType.PLAYER` no solo decía "lo controla
el jugador", también arrastraba la idea de que el modelo era el único que existía. Agregar un
personaje nuevo (Tux) habría obligado a inventar valores como `PLAYER_TUX` o `NPC_TUX`,
multiplicando combinaciones y rompiendo el `match` de `SpawnPoint`.

Después vinieron dos enums (`ControlType` y `PowerFighterConfig`). Eso ya separaba rol de identidad,
pero seguía mal para escalar: cada personaje nuevo exigía tocar el enum y el `match` del configurador.

### Ahora

`scripts/helpers/global_utils.gd` conserva el enum de control y suma el de capacidad
(`global_utils.gd:5-6`):

```gdscript
enum ControlType { PLAYER, NPC, NONE }
enum PersonType { PERSON, FIGHTER, POWER_FIGHTER }
```

`PersonType` no reemplaza a `ControlType`: el primero define **qué se construye** y el segundo
**quién lo controla**. `PersonData` guarda ambos (`person_data.gd:4-5`). Ver
[nota-person-type-por-slot.md](nota-person-type-por-slot.md).

La identidad sale de tres piezas:

| Pieza | Archivo | Qué hace |
|---|---|---|
| `identities.cfg` | `data/characters/identities.cfg` | Manifiesto global: cada sección es un id `snake_case` y `name` es el texto visible. `standard` no aparece: está hardcoded en el registry. |
| `CharacterRegistry` | `scripts/helpers/characters/character_registry.gd` | Lee el manifiesto, valida ids, expone `playable_ids()` / `display_name()` y resuelve rutas `.person.cfg`, `.fighter.cfg` y `.power_fighter.cfg`. |
| `CharacterCatalog` | `scripts/helpers/ui/character_catalog.gd` | Ordena el roster para la UI. `Entry` trae `config_id`, `display_name`, `glyph`, `is_random` y `model`. |

`standard` es especial: siempre existe y no tiene cfg. Los demás ids deben estar en `identities.cfg`
y tener su `.person.cfg`, su `.fighter.cfg` y su `.power_fighter.cfg`. El catálogo también arma una
entrada de selección aleatoria que es solo de UI: se resuelve en `CharacterMenu` antes de llenar
`PersonData`, así que el configurador nunca recibe un id no jugable.

> **Invariante**: `standard` es el personaje base/dummy de dependencia, **jugable**, hardcodeado a
> propósito. No tiene entrada en `identities.cfg` ni archivos `.person.cfg`, `.fighter.cfg` o
> `.power_fighter.cfg`: su id y su modelo viven en `CharacterRegistry` y en
> `standard_power_fighter.tscn`.
> Su moveset y sus defaults viven en `scripts/characters/fighter.gd`,
> `scripts/characters/power_fighter.gd` y el prefab base. Nada de eso sale de cfg. Ajustar los
> `@export` del prefab es solo temporal. No migrarlo a cfg "por higiene": solo se cambia con una
> decisión explícita de diseño. Por eso `PersonConfigurer.create()` no aplica configs a
> `standard` y lo deja con el prefab base; el `PersonType` del slot puede cambiar la capa, pero no
> inventa cfg para este id.

### Por qué importa

- **Combinaciones libres**: `PLAYER + tux` y `NPC + standard` funcionan sin tocar enums ni duplicar clases.
- **Crecimiento limpio**: agregar personaje es una sección en `identities.cfg` + su `.person.cfg`
  + su `.fighter.cfg` + su `.power_fighter.cfg`. No se toca `ControlType` ni `PersonType`.
- **Nombre visible separado**: `display_name` sale del registry; el `config_id` técnico queda estable.
- **Capacidad por slot**: `PersonType` elige `Person`, `Fighter` o `PowerFighter` sobre el mismo prefab,
  sin duplicar controllers ni escenas.
- **Responsabilidad clara**: rol, identidad y capacidad se deciden por separado.

---

## 2. `PersonConfigurer`

Vive en `scripts/match/person_configurer.gd`. Es una clase utilitaria (no es un nodo) con métodos
estáticos. Concentra el "cómo se arma un personaje de una config" a partir de un prefab único.

### `create(config_id, person_type, control_type)`

```gdscript
static func create(
	config_id: StringName,
	person_type: GlobalUtils.PersonType, control_type: GlobalUtils.ControlType ) -> Person:
```

Flujo real, en orden:

1. Instancia el prefab base `res://prefabs/standard_power_fighter.tscn` (`person_configurer.gd:13`).
2. Pregunta `CharacterRegistry.has_person_config(config_id)`, `has_fighter_config(config_id)` y
   `has_power_fighter_config(config_id)`. Si hay, resuelve las rutas con `person_config_path()`,
   `fighter_config_path()` y `power_fighter_config_path()`, y carga cada una con su
   `load_*_config()`.
   - `standard`: no carga cfg; se queda el prefab base con sus defaults.
3. Si hay config de persona, `_build_instance()` reemplaza el modelo visual (`:34-36`).
4. Construye la capa según `person_type` (`:39-45`):
   - `PERSON`: `_power_fighter_prefab_to_person()` quita `Visual/ShieldMeshInstance3D` y hace
     `set_script(Person)` (`:68-72`).
   - `FIGHTER`: hace `set_script(Fighter)` (`:42-43`).
   - `POWER_FIGHTER`: no toca el script (`:44-45`).
5. Aplica configs por capa (`:48-53`): `.person.cfg` siempre que exista; `.fighter.cfg` solo si
   `prefab is Fighter` (incluye `POWER_FIGHTER`, por herencia); `.power_fighter.cfg` solo si
   `prefab is PowerFighter`.
   - `_apply_fighter_config()` asigna listas de sonido y `fighter.attacks` desde `FighterConfig`.
   - `_apply_power_fighter_config()` asigna `power_attacks` desde `PowerFighterConfig`. Ya no hay
     `_apply_tux_attacks()`.
6. Asigna el **controller** según el control con un `match` (`:55-62`):
   - `ControlType.PLAYER`: `prefab.controller = PlayerController.new()`.
   - `ControlType.NPC`: `prefab.controller = NpcController.new()`.
   - `ControlType.NONE`: `pass`.
7. Retorna un `Person` ya configurado.

> **Deuda de identidad**: hoy `person.id` se toma de `person_config.id` (`person_configurer.gd:97`),
> que todavía se lee del `[identity]` del `.cfg`. La decisión es que el id canónico sea el
> `config_id`; cuando se implemente, `_apply_person_config()` dejará de depender de
> `PersonConfig.id`. Hoy funciona porque ambos valores coinciden (`&"tux"`).

> Antes se usaba `set_script()` para el **rol** (`player.gd`/`npc.gd`), que borraba los `@export` del
> prefab; el rol pasó a un nodo hijo y [nota-power-fighter-controller.md](nota-power-fighter-controller.md)
> documentó que "ya no hay `set_script`". En HEAD `set_script()` volvió, pero **solo para
> capacidad/capa** (`Person`/`Fighter`), no para rol: la afirmación histórica queda matizada y,
> si se lee en global, contradicha. Ver [nota-person-type-por-slot.md](nota-person-type-por-slot.md).
> Los SFX ya no dependen de `@export` (van por `AudioBank3D` + nombre de nodo); el riesgo al
> cambiar capa es de escena: faltar `AudioBank3D` o una llave esperada. `_build_instance()` corre
> antes de asignar el controller para que el modelo ya esté listo; `_apply_person_config()` y
> `_apply_fighter_config()` corren después para llamar setters del personaje. `_ready()` corre
> hasta el `add_child()` que hace `GameManager`, con todo ya aplicado.

### Config de persona desde archivo `.cfg`

`create()` ya no toma el modelo de una constante: para un `config_id` no-standard resuelve la ruta
con `CharacterRegistry.person_config_path()` (por ejemplo
`res://data/characters/tux.person.cfg`), lee el `.cfg` con `ConfigFile` y obtiene un
`PersonConfig`. `CharacterCatalog` usa el mismo loader del registry para sacar el `model` del
preview de selección. Hoy la única función que parsea `.person.cfg` es
`CharacterRegistry.load_person_config()`; no existe un `_load_person()` separado en el configurer.
La sección `[anim_offset]` es parte del contrato: el loader la lee sin validar y el configurer la
aplica con `set_anim_offset()`.

`scripts/helpers/characters/person_config.gd`:

```gdscript
class_name PersonConfig
extends RefCounted

# Identity
var id: StringName
var character_name: StringName
var model: String
var position_offset: Vector3

# Momentum
var ground_acceleration: float
var ground_friction: float
var air_acceleration: float
var knockback_friction: float

# Horizontal movement
var walking_speed: int
var running_speed: int

# Vartical movement
var jump_impulse: int

# Intervals
var walk_step_interval: float
var run_step_interval: float
var crouch_move_step_interval: float

# Duration of anims
var air_jump_duration: float

# Offset of anims
var hanging_anim_offset: Vector3
```

El prefab sigue siendo `res://prefabs/standard_power_fighter.tscn`. Lo que sale del cfg es el
modelo (`load(config.model)`), el offset de la malla (`mesh.position = config.position_offset`)
y datos de persona: id, momentum, movimiento, salto, intervals, duración de anims y offset de
colgamiento. `character_name` sigue declarado en `PersonConfig` pero ya no se lee del cfg: deuda
pendiente de borrar. Las plantillas base viven en `data/templates/`: `name.person.cfg`,
`name.fighter.cfg` y `name.power_fighter.cfg`.

Ejemplo (`data/characters/tux.person.cfg`):

```ini
[identity]
id = "tux"
model = "res://assets/models/tux/tux_fighter.glb" ; Ruta `res://assets/models/<id>/<modelo>.glb`. Remplaza malla del `prefab`
position_offset = Vector3(0.0,-1.2,0.0)
; textures_dir = "res://assets/models/tux/"   ; opcional, recomendado (pendiente: no se usa todavía)
; materials_dir = "res://materials/tux/"        ; opcional (pendiente: no se usa todavía)

[momentum]
ground_acceleration = 30.0
ground_friction = 50.0
air_acceleration = 20.0
knockback_friction = 20.0

[horizontal_movement]
walking_speed = 3
running_speed = 8

[vertical_movement]
jump_impulse = 10

[interval]
walk_step_interval = 0.35
run_step_interval = 0.25
crouch_move_step_interval = 0.32

[duration_of_anims]
air_jump_duration = 0.5

[anim_offset]
hanging_anim_offset = Vector3(0.0,-0.2,0.0)
```

`ConfigFile` es formato INI: secciones y keys sin espacios, `load()`/`save()` y comentarios con `;`
(que se pierden al guardar). Referencia:
[class_configfile](https://docs.godotengine.org/en/4.7/classes/class_configfile.html).

> **Sin validación**: si falta el cfg o una key, revienta a propósito ("No validar nada, el crash es
> bueno. Data mala, crash por mal educado. GG."). Es la decisión actual del código, no un descuido.

### Config de fighter desde archivo `.cfg`

`FighterConfig` es un `RefCounted` mínimo:

```gdscript
class_name FighterConfig
extends RefCounted

var fight_moves_with_simple_sound: Array[StringName]
var fight_moves_with_hitspawn_sound: Array[StringName]
var attacks: Attacks
```

`CharacterRegistry.load_fighter_config()` crea `Attacks`, lee 15 secciones y muta cada `FightMove`
en su lugar. El nombre de la sección **ya es el clip de animación**: `_fight_move()` deriva
`StringName(p_name)` (`character_registry.gd:163-176`) y la key `name` salió del cfg. Las secciones
son: `neutral_attack1`, `neutral_attack2`, `neutral_attack3`, `dash_attack`, `up_attack`,
`down_attack`, `forward_attack`, `heavy_side_attack`, `heavy_down_attack`, `heavy_up_attack`,
`air_neutral_attack`, `air_forward_attack`, `air_back_attack`, `air_up_attack` y `air_down_attack`.
`data/characters/tux.fighter.cfg` y `data/templates/name.fighter.cfg` están alineados con ese
contrato. Igual que en `.person.cfg`: no hay validación, data mala revienta.

Existe `PowerFighterConfig` (`scripts/helpers/characters/power_fighter_config.gd`) con
`power_attacks: PowerAttacks`, y su archivo es `<id>.power_fighter.cfg`, cargado por
`CharacterRegistry.load_power_fighter_config()`. `data/templates/name.power_fighter.cfg` es la
plantilla activa, no una huérfana. `FighterConfig` sigue cubriendo ataques normales y listas de
sonido; la separación ya no está diferida.

`Person` guarda solo `id` (`person.gd:18`): es la identidad técnica. El texto visible ya no vive en
el `.person.cfg`: sale de `data/characters/identities.cfg` vía `CharacterRegistry.display_name()`.
`CharacterCatalog` solo arma las entradas de selección. `FightHud` resuelve el nombre con
`CharacterRegistry.display_name(person.id)` (`fight_hud.gd:228-230`), no con
`CharacterCatalog.get_entry_by_config_id()`: el catálogo no trae personajes ocultos. `PersonConfig.character_name`
queda como campo muerto por limpiar. El HUD ya no filtra `PowerFighter`: registra cualquier `Person`
por `person_spawned` y pide escudo solo si es `Fighter`. Ver [nota-fight-hud.md](nota-fight-hud.md).

> `data/templates/name.person.cfg` ya usa secciones válidas (`[horizontal_movement]`,
> `[vertical_movement]` y `[interval]`); es la base para copiar configs nuevas.

### `_build_instance()`

Reemplaza el modelo visual del prefab por el que dice la config de persona:

```gdscript
static func _build_instance(power_fighter: Node3D, config: PersonConfig) -> void:
	var visual = power_fighter.get_child(0)
	var asset = visual.get_child(0)

	var loaded_model = load(config.model)
	var new_asset = loaded_model.instantiate()
	var pivot = new_asset.get_child(0)
	var skeleton = pivot.get_child(0)
	var mesh = skeleton.get_child(0)
	mesh.position = config.position_offset

	visual.add_child(new_asset)
	visual.move_child(new_asset, 0)

	visual.remove_child(asset)
	asset.queue_free()
```

- El hijo `0` de la raíz es `Visual`; el hijo `0` de `Visual` es el modelo importado actual.
- El nuevo modelo se agrega y se mueve al índice `0` para conservar el contrato que espera
  `Person._ready()` (el modelo es el primer hijo de `Visual`, `ShieldMeshInstance3D` queda aparte).
- `mesh.position = config.position_offset` reemplaza el viejo `mesh.position.y = -1.2` quemado en
  el código: la calibración visual ahora vive en el cfg (`Vector3(0.0,-1.2,0.0)` para Tux).
- El modelo viejo se saca de `Visual` y se libera.

### `_apply_person_config()`, `_apply_fighter_config()` y `_apply_power_fighter_config()`

Firmas actuales:

```gdscript
static func _apply_person_config(
	person: Person, person_config: PersonConfig) -> void:

static func _apply_fighter_config(
	fighter: Fighter, fighter_config: FighterConfig) -> void:

static func _apply_power_fighter_config(
	power_fighter: PowerFighter, power_fighter_config: PowerFighterConfig) -> void:
```

- **`_apply_person_config()`**: aplica datos generales desde `PersonConfig` a cualquier `Person`. Hoy hace:
  - **Identidad**: `person.id = person_config.id` (`person_configurer.gd:97`). **FALTA**: usar el
    `config_id` recibido en `create()` como fuente canónica; así se puede borrar `id` del
    `.person.cfg` y el campo `character_name` de `PersonConfig`. `Person` guarda solo ese `id`.
  - **Anim/momentum**: `set_duration_of_anims(person_config.air_jump_duration)` y `set_momentum(...)`.
  - **Offset de anims**: `set_anim_offset(person_config.hanging_anim_offset)`, desde `[anim_offset]`.
  - **Movimiento**: `jump_impulse`, `walking_speed`, `running_speed`.
  - **Intervals**: `walk_step_interval`, `run_step_interval`, `crouch_move_step_interval`.
- **`_apply_fighter_config()`**: asigna `fight_moves_with_simple_sound`,
  `fight_moves_with_hitspawn_sound` y `fighter.attacks = fighter_config.attacks`. No valida cada
  `FightMove`: si el cfg está mal, se revienta a propósito.
- **`_apply_power_fighter_config()`**: asigna
  `power_fighter.power_attacks = power_fighter_config.power_attacks`. Ya no existe
  `_apply_tux_attacks()`.

> `standard` mantiene sus defaults en code/prefab y no pasa por cfg. En Tux, los power attacks
> salen de `tux.power_fighter.cfg`; las listas de sonido salen de `tux.fighter.cfg`. Sigue abierta
> la decisión de arquitectura de audio: ver [audio-y-combate.md](../ideas/audio-y-combate.md).

### Contrato de nodos del modelo

`Person._ready()` ya no busca nombres (`"Pivot"`), ahora resuelve por posición
(`scripts/characters/person.gd:1009-1014`):

```gdscript
var model_root: Node3D = _visual.get_child(0)
_pivot = model_root.get_child(0)            # Pivot
_skeleton3d = _pivot.get_child(0)           # Pivot/Skeleton3D
_mesh_instance = _skeleton3d.get_child(0)   # Pivot/Skeleton3D/MeshInstance3D
_animation_player = model_root.get_node("AnimationPlayer")
```

Por eso todo `.glb` de personaje debe respetar este orden, sin importar los nombres:
`Pivot` → `Skeleton3D` → `MeshInstance3D`, con el `AnimationPlayer` como hijo del modelo. Está
documentado en [asset-personaje.md](../arte/asset-personaje.md). `_build_instance` depende de ese
mismo orden (`new_asset.get_child(0).get_child(0).get_child(0)`).

### Cómo lo usa `SpawnPoint`

`SpawnPoint.spawn()` quedó delgado: ya no preloadea el prefab, los scripts ni los assets. Pasa el
`person_type` del slot al configurador y remata detalles de spawn (`spawn_point.gd:7-19`):

```gdscript
func spawn(
	config_id: StringName,
	person_type: GlobalUtils.PersonType, control_type: GlobalUtils.ControlType,
	player_id: GlobalUtils.PlayerId, npc_id: GlobalUtils.NPCId
) -> Person:
	var power_fighter: Person = PersonConfigurer.create(
		config_id, person_type, control_type )

	match control_type:
		GlobalUtils.ControlType.PLAYER:
			power_fighter.controller.player_id = player_id
		GlobalUtils.ControlType.NPC:
			power_fighter.controller.npc_id = npc_id

	power_fighter.init_looking_at_right = init_looking_at_right
	power_fighter.position = global_position
	return power_fighter
```

Responsabilidades resultantes:

- `PersonConfigurer`: **qué** es (modelo + capa de capacidad + controller asignado).
- `SpawnPoint`: **dónde** aparece (posición del marcador), orientación inicial y el id del controller
  según `control_type`. `player_id` y `npc_id` viajan en `PersonData` (`person_data.gd:9-11`).

### Material y rutas de assets (estado actual)

`Person.set_material()` existe y escribe `_mesh_instance.material_override`
(`scripts/characters/person.gd:222-230`), pero la llamada en `GameManager` sigue comentada
(`game_manager.gd:102`). Consecuencia: se conserva el material que trae el `.glb` (la textura de
Tux) y el color por slot queda ignorado. El viejo `_set_material()` con `pass` ya no está en HEAD;
la decisión de ver Tux con su textura se mantiene. Reactivar el `material_override` volvería a
pintar al peleador de un color sólido y taparía la textura.

Convención acordada (2026-12-06): el `.glb` se mantiene como está (malla + esqueleto + animaciones).
**Muy recomendado** no meter texturas/materiales finales en el GLB; usar material placeholder.
Texturas externas en `assets/models/<id>/` son lo recomendado. El `.person.cfg` podrá declarar
`textures_dir` y `materials_dir` en `[identity]` como campos opcionales; por ahora son solo
documentación (no hay loader ni `PersonConfig` que los lea).

### Configuración fina de movimientos

`Fighter` expone su catálogo de ataques como `attacks` (`Attacks`, 15 `FightMove`) y `PowerFighter`
expone `power_attacks` (`PowerAttacks`, 6 `FightMove`). Ambos son **públicos**: el configurador
puede entrar directo a cada slot y ajustar sus valores.

`FightMove.name` tiene **getter y setter** (`scripts/helpers/combat/fight_move.gd:27-32`): el setter
existe para que `CharacterRegistry.load_fighter_config()` pueda asignar el nombre leído de cada
sección del `.fighter.cfg`.

```gdscript
var _name: StringName
var name: StringName:
	get:
		return _name
	set(value):
		_name = value
```

Los demás campos (`duration`, `speed`, `jump_power`, `hitboxes_moves`, etc.) siguen públicos.
`direction` está comentado en la clase (`#var direction: Vector3 # NO SE USA`), así que no es parte
del contrato. Ojo: `name` es el clip que `_attack_anim()` reproduce
(`scripts/characters/fighter.gd:628-632`), así que cfg mal escrito = animación que no existe.

Ejemplo de uso desde el configurador:

```gdscript
var move := power_fighter.attacks.neutral1
move.name = &"idle"
move.duration = 0.4
move.hitboxes_moves[0].damage = 12
```

#### Límites actuales

- `attacks` y `power_attacks` son contenedores públicos, así que se puede reemplazar un slot
  completo por otro `FightMove` o por `null`. Hoy no hay validación de nombre.
- Si se quisiera blindar eso, harían falta setters por slot con validación o slots de solo lectura.
  No es el caso hoy.

#### Combo neutral

`_neutral_combo_attacks` se llena en `_ready()` (`scripts/characters/fighter.gd:905`) con las
referencias de `attacks.neutral1/2/3`. Mutar esos `FightMove` en sitio es seguro: el combo apunta a
los mismos objetos. Si algún día se reemplaza un `FightMove` del combo después de `_ready()`, habría
que refrescar el arreglo.

#### Fuera de alcance por ahora

- Validar en `_ready()` que existan todos los clips en el `AnimationPlayer`.
- Setters por slot para reemplazar movimientos completos con validación de nombre.

---

## 3. Cómo asigna el `GameManager` las configuraciones

### Estado actual

La selección de personaje (`ui/character_menu.tscn`, `scripts/ui/character_menu.gd`) ya no usa un
`MatchSetup` estático. `CharacterMenu._open_match_menu()` crea un `PersonData` por slot ocupado y
fija `data.type = GlobalUtils.PersonType.POWER_FIGHTER` (`character_menu.gd:296-297`); se lo pasa a
`MatchMenu`, y `MatchMenu._start_match()` lo guarda en el `PersonSlots` del nivel recién instanciado
(`match_menu.gd:285-296`). El debug de `main_menu.gd:45-67` arma sus slots a mano con `FIGHTER` y
`POWER_FIGHTER`; el slot de NPC queda con el `set_slot()` comentado.

```gdscript
var data: PersonData = PersonData.new()
data.type = GlobalUtils.PersonType.POWER_FIGHTER
...
level.person_slots.set_slot(slot, data)
get_tree().change_scene_to_node(level)
```

`PersonData` lleva `type`, `control`, `config_id`, `lives`, `player_id` y `npc_id`
(`person_data.gd:4-11`). `GameManager` crea `person_slots` como `PersonSlots.new()`
(`game_manager.gd:49`) y `_spawn_all_persons()` recorre `SpawnPoint1..4` (`game_manager.gd:69-98`).
Para cada slot:

- Si `person_slots.has_slot(i)` es `false`, no se spawnea nada.
- Si existe, `get_slot(i)` devuelve su `PersonData`.
- `SpawnPoint.spawn()` recibe `config_id`, `slot.type`, `control`, `player_id` y `npc_id`
  (`game_manager.gd:84-85`).
- `LivesManager.track()` recibe un `Person` y las vidas de `data.lives`.
- El `Person` se guarda en `_persons`, se agrega al árbol y se avisa con `person_spawned`.

No hay respaldo de "2 Player + 2 NPC". Abrir `map1.tscn` directo desde el editor deja la partida sin
peleadores porque `PersonSlots` está vacío.

### Implementación

El `GameManager` **no decide** qué personaje es cada quién: **recibe** una lista de configuraciones,
una por slot, y se limita a pasarlas a `SpawnPoint.spawn()`.

La fuente natural de esa lista es la **GUI de selección de personaje** entre el menú principal y la
partida. Cada jugador elige su personaje (y en el futuro su color/skin); los slots de NPC se asignan
desde la misma selección.

Flujo actual:

```mermaid
flowchart LR
    MM[Menú principal] --> CS[GUI de selección de personaje]
    CS -->|PersonData por slot| STORE[(PersonSlots)]
    STORE --> GM[GameManager]
    GM -->|spawn config_id, slot.type, control_type, ids| SP[SpawnPoint]
    SP --> PFC[PersonConfigurer.create]
    PFC --> PF[Person / Fighter / PowerFighter]
```

Pasos implementados:

1. **Guardar la selección**: `CharacterMenu` crea el `PersonData` con su `type` y `config_id`, y
   `MatchMenu` lo guarda con `level.person_slots.set_slot(slot, data)` antes de cambiar de escena.
2. **`GameManager` lee la config por slot**: usa `has_slot(i)` y `get_slot(i)`.
3. **`SpawnPoint.spawn(config_id, person_type, control_type, player_id, npc_id)`** recibe y delega.
   No necesita saber de dónde salió el id.
4. **La GUI no conoce `PersonConfigurer`**: produce `PersonData` con un `config_id` jugable y un
   `PersonType`. El configurador se encarga del resto.

`PersonSlots.set_slot()` valida que `config_id` esté en `CharacterRegistry.is_playable()`
(`person_slots.gd:11-17`) y que el dato no sea `null`; el `assert` dice
`Need PersonData, not null.` (`person_slots.gd:13`). Para agregar un personaje nuevo hay que darlo de
alta en `identities.cfg` (y crear su `.person.cfg`); ya no hay enum ni `CONFIG_OPTIONS` que tocar.

El tiempo de partida también sale de la selección: `MatchMenu._start_match()` llama
`level.set_time_limit(TIME_OPTIONS[time_index])` antes de cambiar de escena (`match_menu.gd:291`).
`GameManager` lo aplica al nodo `MatchTime`; la cuenta inicial la maneja `MatchCountdown` y el
letrero de ¡PELEA! queda en `GameManager`. Ver [nota-match-time.md](nota-match-time.md) y
[nota-match-countdown.md](nota-match-countdown.md). Las vidas sí se aplican desde
`PersonData.lives` (`match_menu.gd:294`).

### Qué falta decidir

- **NPCs**: ya se eligen desde la selección; no hay respaldo aleatorio.
- **Material/tinte por slot**: con la textura de Tux conservada, hoy no hay color por jugador. Si se
  quiere distinguir jugadores con Tux, habría que definir un material que tiña sin tapar la textura,
  y decidir si eso vive en la config del personaje o se queda como color por slot.
- **Id canónico (FALTA)**: hoy `person.id` sigue viniendo de `PersonConfig.id` del `.cfg`; debe pasar
  a tomarse del `config_id` para borrar `id` del cfg y `character_name` de la clase.
- **Tipado aguas abajo (LISTO)**: `GameManager` y `FightHud` trabajan con `Person`; el HUD pide
  escudo solo si es `Fighter`. Lo que falta es que la selección normal produzca capas distintas de
  `POWER_FIGHTER` y que `MatchHUD` salga del backlog. Detalle en
  [nota-person-type-por-slot.md](nota-person-type-por-slot.md) y [nota-fight-hud.md](nota-fight-hud.md).
- **Ataques normales por cfg (LISTO)**: `FighterConfig`/`tux.fighter.cfg` cargan los 15 ataques
  normales y `_apply_fighter_config()` los aplica cuando `prefab is Fighter` (también en
  `POWER_FIGHTER`, por herencia).
- **Power attacks por cfg (LISTO)**: `PowerFighterConfig`/`tux.power_fighter.cfg` cargan los 6 power
  attacks y `_apply_power_fighter_config()` los aplica cuando `prefab is PowerFighter`. `standard`
  mantiene defaults en code/prefab.

---

## Archivos involucrados

| Archivo | Cambio |
|---|---|
| `scripts/helpers/global_utils.gd` | Conserva `ControlType` y suma `PersonType` (`global_utils.gd:5-6`); el enum de configuraciones y `CONFIG_OPTIONS` desaparecieron |
| `scripts/helpers/characters/character_registry.gd` | Nuevo: lee `identities.cfg`, valida ids y expone `is_playable()` / `playable_ids()` / `display_name()` / rutas de `.person.cfg`, `.fighter.cfg` y `.power_fighter.cfg` |
| `scripts/helpers/ui/character_catalog.gd` | Nuevo: `Entry` con `config_id`, `display_name`, `glyph`, `is_random` y `model`; reemplaza al enum en la selección |
| `data/characters/identities.cfg` | Nuevo: manifiesto global; hoy solo `[tux] name = "Tux"` |
| `scripts/helpers/match/person_data.gd` | Datos de un slot: `type`, `control`, `config_id`, `lives`, `player_id` y `npc_id` |
| `scripts/match/person_slots.gd` | Guarda `PersonData` por id de slot, valida `config_id` con `CharacterRegistry.is_playable()` y usa el `assert` `Need PersonData, not null.` |
| `scripts/match/person_configurer.gd` | `create(config_id, person_type, control_type) -> Person`; carga configs por capa y usa `set_script` para `PERSON`/`Fighter`; deuda: `id` vía `PersonConfig.id` |
| `scripts/helpers/characters/person_config.gd` | `RefCounted` con identidad, model/offset, momentum, movimiento, salto, intervals, `air_jump_duration` y `hanging_anim_offset`; `character_name` es campo muerto |
| `scripts/helpers/characters/fighter_config.gd` | `RefCounted` con `fight_moves_with_simple_sound`, `fight_moves_with_hitspawn_sound` y `attacks: Attacks` |
| `scripts/helpers/characters/power_fighter_config.gd` | `RefCounted` con `power_attacks: PowerAttacks` |
| `scripts/match/spawn_point.gd` | `spawn(config_id, person_type, control_type, player_id, npc_id) -> Person`: delega, posiciona y asigna ids al controller |
| `scripts/match/game_manager.gd` | Lee `person_slots` con `has_slot`/`get_slot`, pasa `slot.config_id` y `slot.type` a `spawn()` y emite `person_spawned` / `match_ended` con `Person`; sin respaldo |
| `scripts/ui/character_menu.gd` | Crea `PersonData` con `entry.config_id` y `type = POWER_FIGHTER` (`character_menu.gd:296-297`) y lo entrega a `MatchMenu` |
| `scripts/ui/match_menu.gd` | Guarda cada `PersonData` en `level.person_slots`, aplica `lives`, instancia el HUD y llama `level.set_hud(hud)` (`match_menu.gd:289-297`) |
| `scripts/ui/main_menu.gd` | Debug: arma slots con `FIGHTER` y `POWER_FIGHTER`, con el NPC comentado (`main_menu.gd:45-67`) |
| `scripts/ui/fight_hud.gd` | Resuelve el nombre con `CharacterRegistry.display_name(person.id)` (`fight_hud.gd:228-230`), registra `Person` por `person_spawned` y pide escudo solo si es `Fighter` |
| `scripts/ui/components/character_menu/slot_card.gd` | Preview genérico por `Entry.model`; fuera el offset/hardcodeo de Tux |
| `scripts/characters/person.gd` | Resuelve nodos esenciales por índice; `_skeleton3d`; guarda solo `id` |
| `scripts/characters/fighter.gd` | `attacks` público; ya no tiene `set_attacks()` |
| `scripts/characters/power_fighter.gd` | `power_attacks` público; ya no tiene `set_power_attacks()` |
| `scripts/helpers/combat/fight_move.gd` | `name` con getter y setter; el setter lo usa el loader de `.fighter.cfg` |
| `data/characters/tux.person.cfg` | Config de Tux sin `character_name`, con `[identity]`, `[momentum]`, `[horizontal_movement]`, `[vertical_movement]`, `[interval]`, `[duration_of_anims]` y `[anim_offset]` |
| `data/characters/tux.fighter.cfg` | Config de Tux con `[fight_moves]` y las 15 secciones de ataques normales que pide el loader |
| `data/templates/name.person.cfg` | Plantilla de persona con secciones válidas para `ConfigFile`, incluida `[anim_offset]` |
| `data/templates/name.fighter.cfg` | Plantilla de ataques fighter alineada con el loader (15 secciones, `air_back`) |
| `data/characters/tux.power_fighter.cfg` | Config de Tux con los 6 power attacks |
| `data/templates/name.power_fighter.cfg` | Plantilla activa de power attacks |
| `docs/arte/asset-personaje.md` | Documenta el orden obligatorio de nodos del modelo |

## Ver también

- [nota-person-type-por-slot.md](nota-person-type-por-slot.md): por qué el tipo viaja en `PersonData` y cómo se construye cada capa desde el prefab único.
- [nota-fight-hud.md](nota-fight-hud.md): inyección del HUD y contrato de señales con `Person`.
- [asset-personaje.md](../arte/asset-personaje.md): contrato de nodos y nombres de animación.
- [nota-escalabilidad-personajes.md](nota-escalabilidad-personajes.md): problemas de escalar el roster.
- [nota-game-manager-modular.md](nota-game-manager-modular.md): módulos de la partida y responsabilidades.
- [nota-match-time.md](nota-match-time.md): reloj de la partida y fin por tiempo.
- [nota-match-countdown.md](nota-match-countdown.md): cuenta regresiva previa a la pelea.
- [audio-y-combate.md](../ideas/audio-y-combate.md): ideas no implementadas de audio, hitbox y carga.
