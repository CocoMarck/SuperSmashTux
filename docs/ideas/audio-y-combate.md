# Ideas: audio y combate

> IDEA / NO IMPLEMENTADO. Direcciones discutidas el 2026-11-25, registradas de forma superficial.
> No son contratos de datos ni comportamiento actual. Si algo se implementa, pasar a `LISTO` en
> [changelog.md](../changelog.md) y ajustar los docs correspondientes.

## Audio: banco fijo (LISTO base) y capa dinámica (IDEA)

- **`AudioBank3D` (LISTO, base)**: `scripts/helpers/audio_bank_3d.gd` es un `Node3D` que registra sus hijos `AudioStreamPlayer3D` por nombre de nodo y expone `play(name)` / `stop(name)`. Resuelve el corte por reasignar `stream` en un solo player y centraliza los SFX de personaje (`Person`/`Fighter`). Ver [audio.md](../arte/audio.md).
- **Idea pendiente (antes `AudioStreamLayerPlayer3D`)**: un contenedor dinámico que construya players bajo demanda, con API tipo `play_sound(type: StringName, at_position?)` para one-shots posicionales/simultáneos (varias voces sin pisarse).
- **Sigue faltando**: pool, cap, prioridades, gritos y mezcla por distancia/evento. No hay capa dinámica hoy; el banco actual es fijo (un player por llave/nombre).

## Tipo de hitbox

- Idea: agregar metadata de tipo a `HitboxMove` y propagarla al hitbox instanciado.
- Atributo `type: HitboxType` o `type: String`. Con este el objeto golpeado ejemplo `Person` detecta que `Hitbox` le dio, pos reproduce sonido relacionado con su `type`.

## Carga de ataques

- Idea: `FightMove` tendría un dato de carga; el contador vivo sería de `Fighter`, no del move compartido.
- Primer tap de ataque: empieza la carga. Otro input: cancela el estado, pero conserva lo acumulado.
- Segundo tap de ataque: dispara el ataque y reinicia la carga. Daño real reinicia; escudo que bloquea no.
- Estado: sin campo, sin HUD y sin efectos de carga definidos.

## Fuera de alcance

- No documentar aún nombres de gritos, cantidades, matriz completa, cap ni prioridades de players.
- No documentar efectos visuales de carga hasta que existan en código.
