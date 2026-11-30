# UML — Arquitectura de código

> Mapa de clases del proyecto. Para la explicación de personajes ver [arquitectura-personajes.md](arquitectura-personajes.md); para el estado detallado ver [clase-person.md](clase-person.md), [clase-fighter.md](clase-fighter.md) y [clase-power-fighter.md](clase-power-fighter.md).

## Personajes

```
CharacterBody3D → GravityBody3D → Person → Fighter → PowerFighter
Rol (nodo hijo): PersonController3D → PlayerController / NpcController
```

## Diagrama

```mermaid
classDiagram
	direction TB

	CharacterBody3D <|-- GravityBody3D
	GravityBody3D <|-- Person
	Person <|-- Fighter
	Fighter <|-- PowerFighter

	PersonController3D <|-- PlayerController
	PersonController3D <|-- NpcController
	Person *-- PersonController3D : controller (hijo)

	Platform <|-- GroundPlatform
	Platform <|-- OneWayPlatform

	Person ..> GroundPlatform : se agarra
	Fighter ..> Attacks : usa
	Attacks *-- FightMove
	Fighter ..> Hitbox : crea
	PowerFighter ..> PowerAttacks : usa
	PowerAttacks *-- FightMove
	NpcController ..> Platform : detecta
	NpcController ..> Person : detecta
	Person ..> Hitbox : recibe daño
	PlayerController ..> PlayerInputMap : usa
	GlobalUtils o-- PlayerInputMap
	SpawnPoint ..> Person : instancia
	GameManager ..> SpawnPoint : usa
	GameManager o-- LivesManager
	LivesManager ..> Person : track / respawn
	GameManager o-- PersonSlots
	PersonSlots *-- PersonData
	GameManager ..> CameraFollow : crea, add_focus/remove_focus/shake
	GameManager o-- CameraFollow
	GameManager o-- MatchTime
	GameManager o-- MatchCountdown
	GameManager --> FightHud : set_hud
	GameManager ..> FightHud : person_spawned/match_ended
	FightHud ..> LivesManager : lives_changed/eliminated
	FightHud ..> MatchTime : time_changed
	FightHud ..> MatchCountdown : tick/finished
```

## Notas

- `GravityBody3D`: gravedad 2D + colisiones (normales y entre cuerpos) + medidas del cuerpo.
- `Person`: moverse, saltar, ledge grab, plataformas one-way (drop-through y coyote time), daño, `respawn()`.
- `Fighter`: ataques (15 `FightMove`), grab (con `HitboxGrab` y lanzamiento), shield (con defensa y roll).
- `PowerFighter`: doble salto y ataques de poder (`PowerAttacks`); el "tercer salto" es el ataque de poder hacia arriba (`jump_power`).
- Rol por composición: `PersonController3D` (nodo hijo) → `PlayerController` (teclado) / `NpcController` (IA propia + `Area3D` de detección). Ver [nota-power-fighter-controller.md](nota-power-fighter-controller.md).
- `GameManager` es **modular**: un concern por módulo en `scripts/match/`; la presentación recibe
  eventos o datos inyectados en vez de buscar estado ajeno. Ver [nota-game-manager-modular.md](nota-game-manager-modular.md).
- `GameManager` es el **nodo raíz del mapa**: cada mapa lo trae junto con `PlayArea`, `SpawnPoint1..4` y los nodos `LivesManager`, `MatchTime` y `MatchCountdown`. Las vidas las maneja `LivesManager`; el manager expone solo `person_spawned` y `match_ended`, y conecta las señales de los módulos directo al HUD.
- `GameManager` tiene un `PersonSlots` en memoria con un `PersonData` por slot. `PersonData` lleva `type: PersonType`, que decide la capa (`Person` / `Fighter` / `PowerFighter`) construida desde el prefab único. `CharacterMenu` lo llena antes de cambiar de escena; no hay respaldo si está vacío. Ver [nota-person-configurer.md](nota-person-configurer.md) y [nota-person-type-por-slot.md](nota-person-type-por-slot.md).
- El reloj vive en `MatchTime` y la cuenta inicial en `MatchCountdown`. `GameManager` los arranca, escucha sus señales y decide el fin de la partida. Ver [nota-match-time.md](nota-match-time.md) y [nota-match-countdown.md](nota-match-countdown.md).
- La migración de `GameManager` hacia `Person` quedó cerrada: `_persons` y `get_valid_persons()` son `Dictionary[int, Person]`, `person_slots` pasa `slot.type` al `SpawnPoint`, `get_winner() -> Person` y `_end_match(winner: Person)` son el cierre de la partida, y `_set_persons_frozen()` congela a los `Person`. `FightHud` registra `Person` por `person_spawned` y muestra escudo solo si es `Fighter`. La deuda real es que la selección normal solo produce `POWER_FIGHTER`; `MatchHUD` sigue en backlog. Ver [nota-person-type-por-slot.md](nota-person-type-por-slot.md) y [nota-fight-hud.md](nota-fight-hud.md).
- Señales-objeto: `VerticalForceSignals`, `MoveSignals`, `MoveStates`, `JumpSignals`, `MoveInput` (RefCounted en `scripts/helpers/frame`).
