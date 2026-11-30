# Nota: FightHud — contrato del HUD de partida

> Verificado contra HEAD `916aa7c` el 2026-11-30. Rutas: `scripts/match/game_manager.gd`,
> `scripts/ui/fight_hud.gd`, `scripts/ui/main_menu.gd`, `scripts/ui/match_menu.gd`,
> `scripts/match/lives_manager.gd`, `scripts/match/match_time.gd`,
> `scripts/match/match_countdown.gd`, `scripts/helpers/characters/character_registry.gd`.

## Responsabilidad

`FightHud` es un `CanvasLayer` que **pinta** la partida: placa por peleador (daño, vidas y escudo),
etiqueta flotante, mini cámara para peleadores fuera de pantalla, cuenta regresiva, letrero de
¡PELEA!, cronómetro y ventana final.

No busca al `GameManager`, no descubre peleadores y no decide reglas. Recibe lo que necesita por
`setup()` y por señales. Su `_ready()` está vacío (`fight_hud.gd:60-61`): cuando el HUD corre, el
manager ya lo inyectó; las conexiones llegan después, en el `_ready()` del manager.

## Inyección

`GameManager.set_hud(hud: FightHud)` (`game_manager.gd:264-271`) es la entrada:

1. Si ya había un HUD, lo suelta con `queue_free()`.
2. Guarda la referencia en `_fight_hud`.
3. Llama `hud.setup($MatchTime.time_limit_minutes)`.
4. Copia `fight_sign_seconds` del manager al HUD.
5. Hace `add_child(_fight_hud)`.

`main_menu.gd:41-42` y `match_menu.gd:289-292` instancian el HUD y llaman
`level.set_hud(hud)`; ninguno hace `add_child()` manual. `GameManager._connect_hud_signals()`
(`game_manager.gd:246-262`), llamado desde su `_ready()` (`game_manager.gd:283`), conecta las
señales con el HUD ya colgado del nivel.

```mermaid
flowchart LR
    MM[MainMenu / MatchMenu] -->|set_hud| GM[GameManager]
    GM -->|setup / fight_sign_seconds| HUD[FightHud]
    GM -->|add_child| HUD
    GM -->|person_spawned / match_ended| HUD
    LM[LivesManager] -->|lives_changed / eliminated| HUD
    MT[MatchTime] -->|time_changed| HUD
    CD[MatchCountdown] -->|tick / finished| HUD
```

## Señales que consume

El `GameManager` expone solo dos señales de alto nivel: `person_spawned(person: Person, slot: int,
is_player: bool, max_lives: int)` y `match_ended(winner: Person)` (`game_manager.gd:58-59`). El resto
se conecta directo desde los módulos; el manager **no reemite** nada.

| Origen | Señal | Handler del HUD | Efecto |
|---|---|---|---|
| `GameManager` | `person_spawned(person, slot, is_player, max_lives)` | `on_person_spawned` | Crea o actualiza la entrada del `Person`, con `is_player` del signal. |
| `GameManager` | `match_ended(winner: Person)` | `on_match_ended` | Muestra ganador con su etiqueta y nombre; si `winner` es `null`, muestra empate. |
| `LivesManager` | `lives_changed(person, lives)` | `on_lives_changed` | Actualiza las vidas en la placa. |
| `LivesManager` | `eliminated(person)` | `on_person_eliminated` | Marca al peleador fuera, pone vidas en cero y libera etiqueta y mini cámara. |
| `MatchTime` | `time_changed(seconds)` | `on_time_changed` | Pinta `mm:ss` y el color según el límite recibido en `setup()`. |
| `MatchCountdown` | `tick(seconds_left)` | `on_countdown_tick` | Muestra el número de la cuenta. |
| `MatchCountdown` | `finished` | `on_countdown_finished` | Oculta la cuenta y muestra ¡PELEA! si `fight_sign_seconds > 0`. |

`on_match_started()` existe (`fight_hud.gd:265-266`), pero hoy nadie lo conecta.

## Registro por `Person`

`_entries` es un `Dictionary` con `Person` como llave (`fight_hud.gd:45`). Cada `PersonEntry`
guarda slot, `is_player`, etiqueta/color por `KernelPalette`, nombre, vidas y sus nodos de UI.

- El nombre sale de `CharacterRegistry.display_name(person.id)` (`fight_hud.gd:228-230`), no del
  catálogo: el catálogo no trae personajes ocultos.
- No hay filtro por clase: cualquier `Person` puede registrarse, venga de `PERSON`, `FIGHTER` o
  `POWER_FIGHTER`.
- El daño se lee de `person.damage_percentage`. El escudo solo se pide si
  `person is Fighter`; si no lo es, se muestra en cero (`fight_hud.gd:154-159`).
- Si la instancia se liberó o salió del árbol para respawnear, se ocultan etiqueta y mini cámara
  (`fight_hud.gd:150-153`, `fight_hud.gd:221-225`).

## Lo que NO hace

- No busca `GameManager` en `_ready()`, no tiene `_game_manager` y no recorre hijos para encontrar
  peleadores. No existe `_discover_fighters`.
- No filtra `PowerFighter` ni exige que el roster traiga un `PowerFighter`.
- No reemite `lives_changed`, `eliminated`, `time_changed`, `tick` ni `finished`. Esos eventos
  llegan directo al HUD desde su dueño.
- No administra vidas, reloj, cuenta regresiva ni fin de partida; elige qué pintar con lo que le
  mandan. `GameManager` decide el ganador y emite `match_ended`.
- No decide el slot de un peleador: `slot` e `is_player` vienen en `person_spawned`.
- No agrega el HUD al manager: lo hace `set_hud()`.
- No consulta `CharacterCatalog` para el nombre visible; usa `CharacterRegistry`.

Esc y Enter con la ventana final a la vista regresan al menú principal (`fight_hud.gd:63-76`). Eso
es navegación de UI, no una regla de la partida.

## Deuda

- `on_match_started()` quedó como handler suelto, sin conexión actual.
- Un `MatchHUD` como puente entre reglas y presentación sigue en backlog; hoy el cableado vive en
  `GameManager._connect_hud_signals()`.
- La selección normal sigue produciendo solo `POWER_FIGHTER` (`character_menu.gd:297`), aunque el
  HUD ya acepta `Person` y `Fighter`. El debug usa `FIGHTER` y `POWER_FIGHTER`, con el NPC
  comentado. Ver [nota-person-type-por-slot.md](nota-person-type-por-slot.md).

## Ver también

- [nota-game-manager-modular.md](nota-game-manager-modular.md): módulos de la partida y quién
  emite cada señal.
- [nota-match-time.md](nota-match-time.md): semántica de segundos restantes y transcurridos.
- [nota-match-countdown.md](nota-match-countdown.md): el 3-2-1 previo a la pelea.
- [uml-arquitectura.md](uml-arquitectura.md): relaciones entre `GameManager`, `FightHud` y módulos.
