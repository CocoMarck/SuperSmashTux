class_name AudioBank3D
extends Node3D

'''
Audio bank 3d es un `Node3D` que almacena y maneja varios `AudioStreamPlayer3D`. Es un nodo 3d, para poder ser hijo de otro.
'''

# Diccionario Audios | Data/Cache
var _players_dict: Dictionary[StringName, AudioStreamPlayer3D] = {}

# Funcs debug
func _exists_assert(name: StringName) -> void:
	assert(exists(name), "Don't exists this audio")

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

func exists(name: StringName) -> bool:
	return name in _players_dict.keys()

func _secure_players() -> void:
	# Asegura meter los hijos en la cache
	for node: Node3D in get_children(): 
		if node is AudioStreamPlayer3D and not exists(node.name):
			save(node)

func get_player(name: StringName) -> AudioStreamPlayer3D:
	_exists_assert(name)
	return _players_dict[name]

func remove(name: StringName) -> void:
	_exists_assert(name)
	var player: AudioStreamPlayer3D = get_player(name)
	_remove_as_child(player)
	_players_dict.erase(name)

func names() -> Array[StringName]:
	return _players_dict.keys()

func audios() -> Array[AudioStreamPlayer3D]:
	return _players_dict.values()

func clear() -> void:
	for name: StringName in names():
		remove(name)

# Funcs safe audio play | Es safe porque valida.
func play(name: StringName) -> void:
	if exists(name): _players_dict[name].play()

func stop(name: StringName) -> void:
	if exists(name): _players_dict[name].stop()

# Remplazando funcs | Funciones heredadas
func _ready() -> void:
	_secure_players()

func _init() -> void:
	pass
