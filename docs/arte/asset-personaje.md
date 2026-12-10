# Asset de Personaje (contrato visual)

> Estructura esperada para los assets de personaje y cómo se instancian dentro de un `CharacterBody3D`. **Aplicar esta convención al crear assets nuevos.**

## Estructura del asset (escena instanciable)

```
Node3D               # Raíz del asset = el "contrato" del modelo
    Pivot            # Node3D: aquí viven volteos y spin del personaje
        Skeleton3D
            MeshInstance3D
    AnimationPlayer
```

Tiene que estar en este orden. Da igual el nombre.

1. Primero el pivot/contenedor del esqueleto, despues el esqueleto, adentro del esqueleto su malla.
2. La animación.

Ejemplo en blender:
```
metarig <-- Pivot
    Animación <-- AnimationPlayer
    Pose
    metarig <-- Esqueleto
    tux_fighter <-- Malla
```

## Uso dentro de un personaje

```
CharacterBody3D      # script Person/Fighter
    CollisionShape3D
    Visual           
        (Instancia del asset) # Index 0
        ShieldMeshInstance3D  # Index 1
```
> Respetar los index.

## Reglas

- **OPCIONAL nombres fijos, pero solo dentro del modelo.** `Pivot`, `Skeleton3D`/`MeshInstance3D` y `AnimationPlayer` deben llamarse igual en todos los assets — eso es lo que exportas de Blender y no cambia. El nodo que Godot pone automáticamente al instanciar el `.glb` (el hijo directo de `Visual`, con el nombre del archivo del modelo, ej. `standard_character_a_pose`) **no** se puede renombrar ni reparentar (ni arrastrando en el editor con "Editable Children", ni por script — Godot no lo permite). Por eso `person.gd` no asume ese nombre: en `_ready()` toma `_visual.get_child(0)` (lo que sea que haya ahí) y desde ese nodo navega por ruta fija hacia `Pivot`, `Pivot/Skeleton3D/MeshInstance3D` y `AnimationPlayer`. Así cualquier modelo nuevo funciona sin tocar código, sin importar cómo se llame su archivo `.glb`.
- **`MeshInstance3D` siempre con material placeholder.** La malla debe traer un slot de material (un gris cualquiera sirve). Sin material se ve invisible/blanco de más y no hay dónde asignar uno después.
- **Muy recomendado no meter texturas ni materiales finales en el `.glb`.** Lo ideal es dejar un material placeholder en el modelo y resolver textura/material fuera del GLB. Embeberlos en el `.glb` es opcional, pero no recomendado (hincha el archivo y complica el flujo).
- **Texturas externas recomendadas.** Guardar las texturas en `assets/models/<id>/` junto al modelo. La ruta/carpeta se podrá declarar después en `.person.cfg` (`[identity] textures_dir`), pendiente de implementación.
- **Materiales externos (pendiente).** Si algún personaje necesita materiales propios fuera del GLB, la carpeta se podrá declarar después en `.person.cfg` (`[identity] materials_dir`); por ahora no hay código que lo consuma.
- **`Skeleton3D` sí va en el asset, pero solo lo tocan las animaciones.** Las animaciones animan los huesos; **no se usa desde código** (ningún script accede a `Skeleton3D`).
- **El `Pivot` vive dentro del asset** para que volteos, rotación de daño (spin) y animaciones viajen juntos con el modelo.
- **El `.glb` se instancia, nunca se embebe.** Dentro de `Visual` va una instancia del `.glb` (arrastrado desde el panel de archivos), no una copia pegada a mano del mesh/skin/animaciones. Embeber duplica esos datos binarios como texto dentro del `.tscn` del prefab lo que afecta el tamaño del archivo y el rendimiento.

---

## Cómo agregar un personaje nuevo

1. **En Blender**: modelar y armar el rig con el nodo raíz llamado `Pivot`, con la malla/esqueleto colgando de ahí (ver reglas de escala y orientación en `docs/arte/nota-modelos-animaciones.md`). Animar con los nombres exactos que usa el código — ver la sección [Animaciones](#animaciones) más abajo para la lista completa por contexto (piso/aire, Person/Fighter/PowerFighter).
2. **Exportar a `.glb`** y copiarlo a `assets/models/<id>/` (ahí mismo van las texturas externas, si lleva).
3. **Crear el prefab** (`.tscn` nuevo en `prefabs/`) con esta estructura:
   ```
   CharacterBody3D      # raíz, sin script propio (se asigna en runtime desde spawn_point.gd)
       CollisionShape3D
       Visual            # Node3D, con el transform de corrección de escala/orientación del modelo
           <instancia del .glb>   # arrastrar el .glb desde el panel de archivos hasta Visual
   ```
   Al arrastrar el `.glb` sobre `Visual`, Godot genera el `ext_resource`/`instance=` solo — no hay que escribir nada a mano ni renombrar el nodo instanciado.
4. **No hace falta tocar `person.gd`, `fighter.gd` ni `power_fighter.gd`.** Son genéricos: mientras el modelo respete los nombres fijos de la regla anterior, el personaje nuevo funciona sin cambios de código.

---

## Animaciones
- Nombres de animaciones. Estos no se cambian y se espera que se tengan todas las anims, o no si, posiblemente sucederá crash. 
- Las animaciones que no especifiquen que son cíclicas, no lo son.
- Las animaciones que no especifiquen frames, pueden tener frames libres.
- **Muy recomendado** animaciones inician en frame `0`.
- FPS de animación: `60`. Es estándar, y blender lo usa por defecto.
- No aplicar simetría en ninguna dimensión.

#### Lógica de prefix
Todo nombre que no tenga prefijo `air_`, sucede en el piso. Ejemplo `rising`, conceptualmente se puede entender que sucede si o si en el aire, pero también puedes elevarte en el piso, por lo que poner `air_rising` tiene sentido.

### En el piso

#### Person
01. `idle`: Parado sin moverse. Animación cíclica.
02. `run`: Correr. Animación cíclica.
03. `walk`: Caminar. Animación cíclica.
04. `look_up`: Mirar arriba. Animación cíclica.
05. `crouch`: Agacharse sin moverse. Animación cíclica.
06. `crouch_walk`: Movimiento agachado. Animación cíclica.
07. `hurt`: Recibiendo daño en el piso.
08. `knockdown`: Tumbado en el piso. Lleva a estado al person. Animación cíclica.
09. `inpact_front`: Colisión de frente en cualquier lado.
10. `impact_back`: Colisión de espaldas en cualquier lado.
11. `turn`: Dar vuelta. (Saltando no puede dar vuelta). **8 frames**.
12. `hold_platform`: Agarrarse de plataforma. Animación cíclica.
13. `knocked_out`: Noqueado. Animación cíclica.
14. `neutral_jump`: Sin moverse, solo saltar. Animación cíclica.
15. `moving_jump`: Moviéndose, y saltar. Animación cíclica.
16. `grabbed`: Siendo agarrado. Animación cíclica.
17. `land`: Caída en el piso. `18 frames`, `0.3 segundos`.

#### Fighter
18. `neutral_attack1`: Cuando no se mueve y esta parado. (Concepto empezando en idle, y terminando en idle.).
19. `neutral_attack2`: Lo mismo que `neutral_attack1`.
20. `neutral_attack3`: Lo mismo que `neutral_attack1`.
21. `down_attack`: Cuando esta agachado y sin moverse.
22. `dash_attack`: Corriendo y atacar.
23. `forward_attack`: Caminando y attack.
24. `up_attack`: Sin moverse, y presionar ataque arriba.
25. `heavy_side_attack`: Cuando se presiona al mismo tiempo ataque y der o izq.
26. `heavy_up_attack`: Sin moverse, y presionar al mismo tiempo ataque y arriba.
27. `heavy_down_attack`: Sin moverse, y presionar al mismo tiempo ataque y abajo.
28. `pickup`: Agarrar item.
29. `grab`: Intentar agarrar a alguien.
30. `grabbing`: Agarrando a alguien. Animación cíclica.
31. `guard`: Animación de defensa. Protección. Animación cíclica.
32. `roll_forward`: `guard`, y luego vuelta adelante estilo parkur. `15 frames`.
33. `roll_backward`: `guard`, y luego vuelta atrás estilo parkur. `15 frames`.
34. `throw_forward`: `grabbing` y luego arrojar victima al frente.
35. `throw_backward`: `grabbing` y luego arrojar victima hacia atrás.


#### PowerFighter
36. `power_attack`: Proyectil, ráfaga de energía, o carga de ataque.
37. `up_power_attack`: Poder hacia arriba que da propulsión. Puede hacer daño o no.
38. `down_power_attack`: Poder hacia abajo, puede ser ataque o no.

### En el aire
#### Person
39. `air_rising`: Elevándose en el aire sin saltar. Por un golpe, por un trampolín, etc. Animación cíclica.
40. `air_jump`: Salto en el aire neutral.
41. `air_back_jump`: Salto en el aire de espaldas.
42. `air_forward_jump`: Salto en el aire de frente.
43. `air_hurt`: Daño recibido en el aire.
44. `air_fall`: Cayendo normal, sin stun ni nada. Animación cíclica.

#### Fighter
45. `air_neutral_attack`: En el aire, sin moverse y atacar.
46. `air_back_attack`: En el aire moviéndose de espaldas y atacar.
47. `air_forward_attack`: En el aire moviéndose de frente y atacar.
48. `air_down_attack`: En el aire y atacar presionando abajo. Ya sea moviéndose o no.
49. `air_up_attack`: En el aire y atacar presionando arriba. Ya sea moviéndose o no.

#### PowerFighter
50. `air_up_power_attack`: Lo mismo que power up. Pero animación en el aire.
51. `air_down_power_attack`: Lo mismo que power down. Pero animación en el aire.
52. `air_power_attack`: Proyectil, ráfaga de energía, o carga de ataque.