# Nota: Detección generalista con AABB para NPC

> **Estado: implementado parcial (2026-12-04).** La propuesta original buscaba una detección
> generalista; hoy el `NpcController` ya usa AABB para recovery y giro de orilla, pero el camino
> principal sigue tipado a `Platform`. Falta generalizar de verdad.

## Objetivo

Mejorar la detección de objetos del NPC para considerar sus bordes reales (AABB) en lugar de solo
el centro. La idea original era hacerlo **generalista** (sin acoplarlo a `Platform`), siguiendo la
filosofía de `_get_nodes_positions()` para poder extenderlo a otros objetos (Fighters, hitboxes,
etc.) en el futuro.

## Estado actual

- `scripts/controllers/npc_controller.gd` guarda las plataformas en
  `_detected_platforms: Array[Platform]` y las personas en `_detected_persons: Array[Person]`.
- `_get_nodes_aabbs()` existe como helper generalista: recibe `Array[Node3D]`, salta al padre y
  solo pide `has_method("get_aabb_global")`. Hoy **no es el camino principal** del recovery.
- `_get_platfrom_recovery_target(platform: Platform)` sí usa el AABB de la plataforma:
  `platform.get_aabb_global()`, margen `minf(0.35, aabb.size.x * 0.5)`, clamp de la X actual dentro
  del AABB y `Y = aabb.end.y`.
- `_get_nearest_platform_position()` elige la plataforma más cercana comparando la distancia 2D
  (`Vector2(delta.x, delta.y).length_squared()`) contra cada target de recovery.
- El giro de orilla vive en `get_input()`: solo con `on_floor`, lee `_person.last_collider`; si es
  `Platform`, calcula su AABB y voltea con `_invert_horizontal_move()` cuando la X está a menos de
  `1.0` del borde y el NPC va hacia ese borde.
- `scripts/platforms/platform.gd` expone `get_aabb_global()` (`platform.gd:61`), que devuelve un
  `AABB` global respetando rotación y escala de su `BoxShape3D`.

## Problema

Usar únicamente `global_position` (centro) pierde información sobre los bordes del objeto. Para
tomar decisiones de aterrizaje más precisas durante el recovery, y para no caerse caminando,
conviene conocer el área real de la plataforma.

## Propuesta original vs implementación

| Punto | Propuesta original | Implementación actual |
|---|---|---|
| Obtener AABBs | Helpers generalistas con `has_method("get_aabb_global")` | `_get_nodes_aabbs()` existe, pero el recovery va directo a `Platform.get_aabb_global()` |
| Elegir borde | Borde accesible según `_pin_right`/`_pin_left` | Clamp de la X actual dentro del AABB con margen fijo |
| Recovery | Reemplazar el target por lógica AABB | Implementado con `_get_platfrom_recovery_target()` |
| Acoplamiento | Sin acoplarse a `Platform` | `_detected_platforms` y recovery siguen tipados a `Platform` |
| Giro de orilla | No estaba en la propuesta | Implementado con `_person.last_collider` y AABB |

## Pendiente

- **Generalizar el camino principal**: usar `_get_nodes_aabbs()` (o equivalente) para recovery y
  giro, sin que `_detected_platforms` sea la única fuente.
- **Tunear el margen de orilla**: el `1.0` es fijo; dar más margen a `Person`/`Fighter` de un solo
  salto y menos a `PowerFighter`.
- **Corregir el doble giro**: los dos `if` del bloque de orilla son independientes y pueden voltear
  dos veces en plataformas angostas; debería ser `elif`.
- **Extender AABB a otros objetos**: personas, hitboxes o cualquier nodo con `get_aabb_global()`.

## Notas técnicas

- `get_aabb_global()` calcula un AABB axis-aligned en coordenadas globales, respetando rotación y
  escala. Es suficiente incluso para plataformas inclinadas (`Roof`).
- Se usa distancia 2D (`x,y`) para evitar sesgos por Z.
- El recovery usa `global_position.z` para el target, así que no cambia la profundidad del NPC.
- El giro de orilla depende de `last_collider`, que se actualiza con la última colisión de
  `move_and_slide()` cuando hay piso/techo/pared; por eso solo se consulta con `on_floor`.

## Veredicto

Implementado parcial. El AABB ya mejora recovery y evita caídas caminando, pero la parte
generalista sigue pendiente y el acoplamiento a `Platform` continúa en el camino principal.
