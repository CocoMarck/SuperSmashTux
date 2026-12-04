# Nota: bounds/AABB específicos

> **Regla de arquitectura.** La obtención de bounds/AABB se implementa en el script que es dueño del área o del `CollisionShape3D`. No se delega en `GlobalUtils` ni en una utilidad global genérica.

Aplica a plataformas, áreas de juego, cámaras y cualquier módulo que necesite una caja global.

## Por qué

- **Mantenimiento local.** El dueño sabe qué nodo y qué shape usa. Si cambia `PlayArea`, se toca `GameManager`; si cambia `camera_area`, se toca `CameraFollow`; si cambia una plataforma, se toca `Platform`.
- **Debug local.** El `assert` y el mensaje viven junto al nodo que falla, no en un helper compartido que tiene que adivinar el contexto.
- **Menos indirección.** Se evita pasar por una utilidad general que atiende varios tipos de shape y varios casos de fallo.
- **Rendimiento marginal.** La ganancia no es la razón principal: el cálculo es casi el mismo. Lo que se evita es la indirección y las ramas de compatibilidad de una utilidad genérica.

## Contrato

- Si el área se define con `BoxShape3D`, el dueño lo valida con `assert`.
- No hay fallback silencioso a `AABB()` vacío ni a `Vector3.ONE`.
- Si falta el nodo o el shape, debe tronar en debug con un mensaje del dueño.
- La escala global sale de `collision_shape.global_basis.get_scale()`.
- El AABB no representa rotación. Para superficies inclinadas se usa la normal, como en `Platform.is_above_surface()`.

## Aplicación actual

| Dueño | Helper | Uso |
|---|---|---|
| `Platform` | `get_aabb_global()` | AABB de la plataforma; usa el getter `_box`. |
| `GameManager` | `_get_play_area_bounds()` | Límites de `PlayArea` para `LivesManager` y depuración. |
| `CameraFollow` | `_get_camera_area_bounds()` | Límites de `camera_area` para encuadre y zoom. |

Los tres cálculos son parecidos. Esa repetición es intencional y pequeña: cada dueño puede cambiar su área sin arrastrar a los demás.

## Qué NO hacer

- No volver a meter `get_box_bounds()` o `get_first_collision_shape()` en `GlobalUtils` para bounds.
- No crear un helper global con `if` para todos los tipos de shape.
- No disfrazar una escena mal armada devolviendo un AABB vacío.
- No compartir un helper si los dueños no tienen exactamente la misma semántica de origen, escala, rotación y fallback.

`GlobalUtils` sigue siendo el lugar de enums, IDs, constantes e `PLAYER_INPUT_MAPS`; no de geometría de áreas.

## Excepción

Se puede factorizar dentro de un mismo dueño o entre clones del mismo contrato, pero no como utilidad global. Antes de compartir, confirmar que ambos quieren el mismo comportamiento.
