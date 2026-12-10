class_name AudioBank3D
extends Node3D

'''
Audio bank 3d es un `Node3D` que almacena y maneja varios `AudioStreamPlayer3D`. Es un nodo 3d, para poder ser hijo de otro.
'''

# Diccionario Audios | Data/Cache
var _players_dict: Dictionary[String, AudioStreamPlayer3D] = {}

# Funcs debug
func _node_assert(node: Node3D) -> void:
	assert(node is AudioStreamPlayer3D, "Need `AudioStremPlayer3D`")

func _exists_assert(name: String) -> void:
	assert(exists(name), "Don't exists this audio")
	var node: Node3D = get_node(name)
	_node_assert(node)

# Funcs 3D data | No validan porque son privadas, las publicas son las que validan.
func _save_as_child(node: Node3D) -> void:
	if node in get_children():
		return
	add_child(node)

func _remove_as_child(node: Node3D) -> void:
	if node in get_children():
		node.queue_free()
		remove_child(node)

# Funcs full logic data.
func save(player: AudioStreamPlayer3D) -> void:
	_players_dict[player.name] = player
	_save_as_child(player)

func exists(name: String) -> bool:
	return name in _players_dict.keys()

func secure_players() -> void:
	# Asegura meter los hijos en la cache
	for node: Node3D in get_children(): 
		_node_assert(node)
		if not exists(node.name):
			save(node)

func get_player(name: String) -> AudioStreamPlayer3D:
	_exists_assert(name)
	return _players_dict[name]

func remove(name: String) -> void:
	_exists_assert(name)
	var player: AudioStreamPlayer3D = get_player(name)
	_remove_as_child(player)
	_players_dict.erase(name)

func names() -> Array[String]:
	return _players_dict.keys()

func audios() -> Array[AudioStreamPlayer3D]:
	return _players_dict.values()

func clear() -> void:
	for name: String in names():
		remove(name)

# Funcs safe audio play | Es safe porque valida.
func play(name: String) -> void:
	if exists(name): _players_dict[name].play()

func stop(name: String) -> void:
	if exists(name): _players_dict[name].stop()

# Remplazando funcs | Funciones heredadas
func _ready() -> void:
	secure_players()

func _init() -> void:
	pass
