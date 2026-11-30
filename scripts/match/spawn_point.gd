class_name SpawnPoint
extends Marker3D

# Propiedades publicas del script.
@export var init_looking_at_right: bool = false

func spawn(
	config_id: StringName, 
	person_type: GlobalUtils.PersonType, control_type: GlobalUtils.ControlType,
	player_id: GlobalUtils.PlayerId, npc_id: GlobalUtils.NPCId
) -> Person:
	'''
	Instanciar un personaje en este punto, con el tipo e ID que indique quien llama
	(normalmente el GameManager). El add_child es diferido, pero la referencia que se
	devuelve ya es valida de inmediato, se puede guardar aunque el nodo todavia no
	ande metido en el arbol.
	'''
	var person: Person = PersonConfigurer.create(
		config_id, person_type, control_type )
	
	match control_type:
		# El Player resuelve sus inputs y material según su ID.
		GlobalUtils.ControlType.PLAYER:
			person.controller.player_id = player_id
		# El NPC solo guarda su ID para identificarse.
		GlobalUtils.ControlType.NPC:
			person.controller.npc_id = npc_id

	# Configurar dirección de vista del personaje.
	person.init_looking_at_right = init_looking_at_right

	# Posicionar al personaje en este punto de spawn, como hijo directo de la escena.
	person.position = global_position
	return person
