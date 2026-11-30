# Nota: MatchTime — reloj de la partida

> Implementado en `scripts/match/match_time.gd` como nodo hijo del mapa.
> Reemplaza el nombre `MatchClock` de notas anteriores. Verificado el 2026-11-30 contra HEAD `916aa7c`.

## Responsabilidad

`MatchTime` es un módulo `Node` que **solo** cuenta el tiempo de la partida. No conoce vidas, daño
ni ganador. `GameManager` lo configura, lo arranca, escucha `time_out` y decide el ganador. El HUD
escucha `time_changed` directo del módulo.

Separación de responsabilidades:

- `MatchTime`: cuánto falta o cuánto ha pasado, y avisar cuando se acaba el límite.
- `GameManager`: cuándo arranca, cuándo se detiene y quién gana; además pasa la configuración al HUD.
- `FightHud`: pinta el número que recibe en `mm:ss`, con el límite que le pasa `set_hud()`.
- `LivesManager`: sigue siendo la fuente de las vidas restantes.
- `MatchCountdown`: es otro módulo; el 3-2-1 previo no es parte del reloj.

## API real

- `@export_range(0, 99, 1) time_limit_minutes: int = 0`: límite en minutos. `0` significa **sin
  límite**, no “reloj apagado”.
- `setup()`: reinicia el reloj con el límite actual y emite el segundo inicial para que el HUD pueda
  pintarlo. No lo arranca.
- `start()` / `stop()`: controlan si el reloj avanza.
- Señales:
  - `time_changed(seconds: int)`: segundo entero actual. Con límite son segundos **restantes**; sin
    límite son segundos **transcurridos**.
  - `time_out`: se emite una sola vez cuando el límite llega a cero.

Comportamiento en `_process(delta)`:

- Si `time_limit_minutes > 0`, descuenta el tiempo y emite con `ceili()` para que el HUD muestre
  `03:00`, `02:59`, etc. Al llegar a cero emite `time_out` y se detiene.
- Si `time_limit_minutes == 0`, acumula el tiempo y emite con `floori()`, como cronómetro hacia
  arriba.

Es `_process`, no `_physics_process`, porque no depende de colisiones ni de un `delta` fijo de
física.

## Flujo real

```mermaid
flowchart LR
    MM[MatchMenu] -->|set_time_limit| GM[GameManager]
    MM -->|set_hud(hud)| GM
    GM -->|setup| MT[MatchTime]
    GM -->|setup(time_limit_minutes)| HUD[FightHud]
    CD[MatchCountdown] -->|finished| GM
    GM -->|start tras el letrero| MT
    MT -->|time_changed| HUD
    MT -->|time_out| GM
    GM -->|get_winner| END[match_ended]
```

## Integración

- `MatchTime` vive como nodo hijo del mapa (`MatchTime` en `map1.tscn`), igual que `LivesManager` y
  `MatchCountdown`.
- `MatchMenu._start_match()` arma el nivel y el HUD: llama `level.set_time_limit(TIME_OPTIONS[time_index])`
  y `level.set_hud(hud)` antes de cambiar de escena (`scripts/ui/match_menu.gd:291-292`).
- `GameManager.set_time_limit(minutes)` aplica el valor al nodo `MatchTime`. El manager ya no expone
  `time_limit_minutes` como propiedad propia.
- `GameManager.set_hud(hud)` guarda el HUD, llama `hud.setup($MatchTime.time_limit_minutes)` y copia
  `fight_sign_seconds`. El HUD guarda el límite como `_match_time_limit_minutes` para colorear el
  cronómetro. Después, `_connect_hud_signals()` conecta `MatchTime.time_changed` directo a
  `FightHud.on_time_changed()`.
- `GameManager._ready()` conecta solo `time_out` y llama `MatchTime.setup()` para dejar pintado el
  tiempo inicial.
- El reloj no arranca hasta que termina la cuenta inicial y el letrero de ¡PELEA!, en
  `GameManager._on_countdown_finished()`. Si hubo cuenta, los peleadores estuvieron congelados
  durante la espera.
- `GameManager._end_match()` detiene el reloj, congela al ganador y emite `match_ended`.
- `FightHud` formatea el número recibido con el límite que le pasó `set_hud()`; no necesita saber si
  es restante o transcurrido.

## Fin de partida por tiempo

Cuando `MatchTime` emite `time_out`, `GameManager._on_time_out()` cierra la partida con
`_end_match(get_winner())`. El ganador se decide así:

1. Solo cuentan los peleadores con instancia válida y al menos una vida restante.
2. Gana quien tenga **más vidas restantes** (`LivesManager.get_lives()`).
3. Si empatan en vidas, gana quien tenga **menor `damage_percentage`**.
4. Si siguen empatados, `get_winner()` devuelve `null` y `match_ended(null)` representa un empate.

`get_valid_persons()` devuelve una copia filtrada del roster para no exponer referencias muertas.
`get_winner()` y `_determine_the_winner()` son públicos para que el HUD pueda consultar al ganador
actual si lo necesita.

## Casos límite

- `time_limit_minutes == 0` no desactiva el reloj: cuenta hacia arriba.
- `setup()` emite el segundo inicial aunque el reloj todavía no esté corriendo.
- `time_out` se emite una sola vez; después de eso el reloj queda detenido.
- No hay sudden death ni reglas extra de desempate: si vidas y daño empatan, es empate.
- Abrir `map1.tscn` directo deja la partida sin peleadores porque `PersonSlots` está vacío; el
  reloj no sustituye el lineup.

## Ver también

- [nota-match-countdown.md](nota-match-countdown.md): el 3-2-1 previo a la pelea.
- [nota-game-manager-modular.md](nota-game-manager-modular.md): módulos de la partida y
  responsabilidades.
- [nota-person-configurer.md](nota-person-configurer.md): cómo se llena el lineup por slot antes de
  cambiar de escena.
