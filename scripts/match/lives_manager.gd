class_name LivesManager
extends Node

'''
Manejo de vidas de la partida: descuenta al salir del `PlayArea`, respawnea con delay y elimina al que queda sin vidas. No consulta a otros módulos: el `GameManager` le inyecta el área y le registra cada peleador con `track()`. Avisa con señales.

Usa class Person, como clases con vidas a administrar. Esto permitirá administrar variantes de Person.
'''

# Señales
signal lives_changed(person: Person, lives: int)
signal eliminated(person: Person)
signal respawned(person: Person)
signal deaths_resolved(remaining: Array[Person]) 

# Propiedades publicas
@export_range(0.0, 5.0, 0.05) var respawn_delay: float = 1.0

# Propiedades privadas
var _person_parent: Node   # GameManager: Ahí cuelgan los peleadores. Puede ser otro nodo que tenga add child person.
var _play_area_bounds: AABB
var _lives: Dictionary[Person, int] = {}
var _respawn_position : Dictionary[Person, Vector3] = {}
var _death_position: Dictionary[Person, Vector3] = {}     # Futuro: Efectos de cámara.
var _active: bool = false
var _had_elimination_this_frame: bool = false

# Funciones | Configuración
func setup(person_parent: Node, play_area_bounds: AABB) -> void:
	'''
	Lo que necesita del mapa para poder trabajar.
	'''
	_person_parent = person_parent
	_play_area_bounds = play_area_bounds

func track(person: Person, max_lives: int, respawn_position: Vector3) -> void:
	'''
	Registra un peleador recién spawneado y su punto de reaparición
	'''
	_lives[person] = max_lives
	_respawn_position[person] = respawn_position

func start() -> void:
	'''
	Empieza a contar muertes (después de spawnear a todos).
	'''
	_active = true

func stop() -> void:
	_active = false

# Funcione obtener vidas
func get_lives(person: Person) -> int:
	return _lives.get(person, 0)

# Funciones | Muerte y respawn
func _is_out_of_bounds(position: Vector3) -> bool:
	return (
		_play_area_bounds.size != Vector3.ZERO and 
		not _play_area_bounds.has_point(position) )

func _handle_death(person: Person) -> void:
	_lives[person] -= 1
	lives_changed.emit(person, _lives[person])
	# Debug
	print(
		"%s: morido por la patria; le quedan %d" % 
		[_get_label(person), _lives[person]] )
	# Sin vidas: adiós
	if _lives[person] == 0:
		_had_elimination_this_frame = true
		eliminated.emit(person)
		person.queue_free()
		_forget(person)
		return
	# Guardar dónde cayó y sacarlo de la escene mientras espera.
	_death_position[person] = person.global_position
	if _person_parent != null:
		_person_parent.remove_child(person)
	# Respawn con delay
	if respawn_delay > 0.0:
		await get_tree().create_timer(respawn_delay).timeout
	# Reaparecer solo si sigue viva la instancia.
	if not is_instance_valid(person) or _person_parent == null:
		return
	_person_parent.add_child(person)
	person.respawn(_respawn_position[person])
	_death_position.erase(person)
	respawned.emit(person)

func _forget(person: Person) -> void:
	'''
	Olvida por completo a un peleador que ya no existe
	'''
	_lives.erase(person)
	_respawn_position.erase(person)
	_death_position.erase(person)

# Funciones | Utilidades
func _remaining_persons() -> Array[Person]:
	var remaining: Array[Person] = []
	for person in _lives.keys():
		remaining.append(person)
	return remaining

func _get_label(person: Person) -> String:
	'''
	Nombre legible del peleador, para los prints de debug.
	'''
	if person.controller is PlayerController:
		var player_id: int = person.controller.player_id
		return person.name + str(GlobalUtils.PlayerId.keys()[player_id])
	if person.controller is NpcController:
		var npc_id: int = person.controller.npc_id
		return person.name + str(GlobalUtils.NPCId.keys()[npc_id])
	return person.name

# Funciones | Procesamiento
func _physics_process(_delta: float) -> void:
	if not _active:
		return
	_had_elimination_this_frame = false
	for person in _lives.keys():
		# Si no es instancia valida olvidar por si algo lo liberó por fuera.
		if not is_instance_valid(person):
			_forget(person)
			continue
		# Recién spawneado o esperando respawn (fuera de árbol): se revisa cuando vuela
		if not person.is_inside_tree():
			continue
		if _is_out_of_bounds(person.global_position):
			_handle_death(person)
	# Fin de partida: ya con todas las caídas de este frame contadas.
	if _had_elimination_this_frame:
		deaths_resolved.emit( _remaining_persons() )
