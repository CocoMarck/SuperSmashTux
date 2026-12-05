class_name Fighter
extends Person

# Constantes Shield en `GameBalance`

# Publicas export
@export_group("SFX")
@export var stream_attack: AudioStreamRandomizer = preload("res://assets/audio/sfx/rand_attack.tres")

# Publicas sin export
@export_group("Fight Moves")
@export var fight_moves_with_simple_sound: Array[StringName] = [ # Solo en first frame: suena stream attack.
	"neutral_attack1", "neutral_attack2", "neutral_attack3", "down_attack", "forward_attack",
	"up_attack", "heavy_up_attack", "heavy_down_attack", "heavy_side_attack", 
	"air_forward_attack", "air_back_attack", "air_up_attack", "air_down_attack"] 
@export var fight_moves_with_hitspawn_sound: Array[StringName] = [ 
	"dash_attack", "air_neutral_attack" ] # Para play de sound solo en spawn de cada hitbox, y probablemente se use otro stream.

# Propiedades privadas | Input
var _attack: bool = false
var _grab: bool = false
var _shield: bool = false

# Propiedades privadas | Flancos
var _was_shield: bool = false
var _shield_pressed: bool = false

# Propiedades privadas | Grab
var _grab_move_time: float = 0.0
var _grab_move_duration: float = 0.375#GameBalance.GRAB_MOVE_NORMAL_DURATION
var _wait_hitbox_grab: bool = false

# Propiedades privadas | Shield
var _shield_time: float = 0.0
var _shield_regeneration_time :float = 0.0
var _shield_regeneration_value :float = 0.5
var _shield_move_time: float = 0.0
var _allow_shield: bool = true

# Propiedades privadas | Shield rodar
var _roll: bool = false
var _roll_forward: bool = false
var _roll_backward: bool = false
var _roll_time: float = 0.0
var _roll_duration: float = 0.625
var _roll_speed: float = 3.0

var _shield_mesh_instance : MeshInstance3D
var _shield_sphere : SphereMesh
var _init_shield_radius : float
var _init_shield_height : float

# Propiedades privadas | shields stun
var _shield_blockstun_time : float = 0.0

# Propiedades privadas | Ataque
var _attack_count: float = 0.0
var _current_attack: FightMove = null
var _last_attack: FightMove = null
var _attack_jump_count :int = 0
var _having_to_detect_attack_jump: bool = false

var attacks: Attacks = Attacks.new(
	# En el piso
	FightMove.new(
		{
			"name": &"neutral_attack1", "duration": 0.5, "speed": Vector3(0,0,0),
			"air_attack": false, "grab_attack": false,  "override_horizontal_move": true, 
			"override_vertical_move": false, "immortal": false,
			
			"hitboxes_moves": [
				HitboxMove.new({
					"id": 1, "damage": 10, "size": Vector3(0.5,0.5,0.5), 
					"position": Vector3(0.8,0.3,0), "direction": Vector3(0.25,0.3,0),
					"init_time_ratio": 0.6, "duration": 0.2
				})
			]
		}
	),
	FightMove.new(
		{
			"name": &"neutral_attack2", "duration": 0.5, "speed": Vector3(0.25,0,0),
			"air_attack": false, "grab_attack": false,  "override_horizontal_move": true, 
			"override_vertical_move": false, "immortal": false,
			
			"hitboxes_moves": [
				HitboxMove.new({
					"id": 1, "damage": 10, "size": Vector3(0.5,0.5,0.5), 
					"position": Vector3(1.0,0.3,0), "direction": Vector3(0.25,0.3,0),
					"init_time_ratio": 0.6, "duration": 0.2
				})
			]
		}
	),
	FightMove.new(
		{
			"name": &"neutral_attack3", "duration": 0.6667, "speed": Vector3(0.25,0,0),
			"air_attack": false, "grab_attack": false,  "override_horizontal_move": true, 
			"override_vertical_move": false, "immortal": false,
			
			"hitboxes_moves": [
				HitboxMove.new({
					"id": 1, "damage": 15, "size": Vector3(0.5,0.5,0.5), 
					"position": Vector3(0.8,0.1,0), "direction": Vector3(0.4,0.5,0),
					"init_time_ratio": 0.5, "duration": 0.2
				})
			]
		}
	),
	FightMove.new(
		{
			"name": &"down_attack", "duration": 0.5, "speed": Vector3(0,0,0),
			"air_attack": false, "grab_attack": false, "override_horizontal_move": true, 
			"override_vertical_move": false, "immortal": false,
			
			"hitboxes_moves": [
				HitboxMove.new({
					"id": 2, "damage": 8, "size": Vector3(0.5,0.5,0.5),
					"position": Vector3(1.0,-1.0,0), "direction": Vector3(0.25,0.75,0),
					"init_time_ratio": 0.5, "duration": 0.2
				})
			]
		}
	),
	FightMove.new(
		{
			"name": &"up_attack", "duration": 0.4583, "speed": Vector3(0,0,0),
			"air_attack": false, "grab_attack": false, "override_horizontal_move": true, 
			"override_vertical_move": false, "immortal": false,
			
			"hitboxes_moves": [
				HitboxMove.new({
					"id": 3, "damage": 7, "size": Vector3(0.5,0.5,0.5),
					"position": Vector3(0.3,0.9,0), "direction": Vector3(0.25,1.0,0),
					"init_time_ratio": 0.5, "duration": 0.2
				})
			]
		}
	),
	FightMove.new(
		{
			"name": &"dash_attack", "duration": 0.8333, "speed": Vector3(7,0,0),
			"air_attack": false, "grab_attack": false, "override_horizontal_move": true,
			"override_vertical_move": false, "immortal": false,
			
			"hitboxes_moves": [
				HitboxMove.new({
					"id": 4, "damage": 5, "size": Vector3(0.5,0.5,0.5), 
					"position": Vector3(0.8,-1.0,0), "direction": Vector3(0.5,0.8,0.0),
					"init_time_ratio": 0.2, "duration": 0.3
				})
			]
		}
	),
	FightMove.new(
		{
			"name": &"forward_attack", "duration": 0.4583, "speed": Vector3(0,0,0),
			"air_attack": false, "grab_attack": false, "override_horizontal_move": true,
			"override_vertical_move": false, "immortal": false,
			
			"hitboxes_moves": [
				HitboxMove.new({
					"id": 5, "damage": 6, "size": Vector3(0.5,0.5,1.0), 
					"position": Vector3(1.0,-0.2,0), "direction": Vector3(1.0,0.5,0),
					"init_time_ratio": 0.5, "duration": 0.1
				})
			]
		}
	),
	FightMove.new(
		{
			"name": &"heavy_side_attack", "duration": 0.7083, "speed": Vector3(0,0,0),
			"air_attack": false, "grab_attack": false, "override_horizontal_move": true,
			"override_vertical_move": false, "immortal": false,
			
			"hitboxes_moves": [
				HitboxMove.new({
					"id": 6, "damage": 20, "size": Vector3(0.5,0.5,0.5),
					"position": Vector3(0.8,0.1,0), "direction": Vector3(1,0.75,0),
					"init_time_ratio": 0.5, "duration": 0.2
				})
			]
		}
	),
	FightMove.new(
		{
			"name": &"heavy_up_attack", "duration": 0.5833, "speed": Vector3(0,0,0),
			"air_attack": false, "grab_attack": false, "override_horizontal_move": true,
			"override_vertical_move": false, "immortal": false,
			
			"hitboxes_moves": [
				HitboxMove.new({
					"id": 7, "damage": 20, "size": Vector3(0.5,0.5,0.5),
					"position": Vector3(0.1,0.8,0), "direction": Vector3(0.25,1.0,0),
					"init_time_ratio": 0.5, "duration": 0.2
				})
			]
		}
	),
	FightMove.new(
		{
			"name": &"heavy_down_attack", "duration": 0.625, "speed": Vector3(0,0,0),
			"air_attack": false, "grab_attack": false, "override_horizontal_move": true,
			"override_vertical_move": false, "immortal": false,
			
			"hitboxes_moves": [
				HitboxMove.new({
					"id": 8, "damage": 10, "size": Vector3(0.5,0.5,2.0),
					"position": Vector3(0.0,-1.0,0), "direction": Vector3(1,1,0),
					"init_time_ratio": 0.5, "duration": 0.2
				})
			]
		}
	),
	
	# En el aire
	FightMove.new(
		{
			"name": &"air_neutral_attack", "duration": 0.9167, "speed": Vector3(0,0,0),
			"air_attack": true, "grab_attack": false, "override_horizontal_move": false,
			"override_vertical_move": false, "immortal": false,
			
			"hitboxes_moves": [
				HitboxMove.new({
					"id": 9, "damage": 5, "size": Vector3(0.5,0.5,0.5),
					"position": Vector3(0.9, -0.9, 0), "direction": Vector3(1,-1,0),
					"init_time_ratio": 0.5, "duration": 0.2
				}),
				HitboxMove.new({
					"id": 10, "damage": 5, "size": Vector3(0.5,0.5,0.5),
					"position": Vector3(-0.9, -0.9, 0), "direction": Vector3(-1,-1,0),
					"init_time_ratio": 0.5, "duration": 0.2
				}),
				HitboxMove.new({
					"id": 11, "damage": 5, "size": Vector3(0.5,0.5,0.5),
					"position": Vector3(0.9, 0.5, 0), "direction": Vector3(1,1,0),
					"init_time_ratio": 0.5, "duration": 0.2
				}),
				HitboxMove.new({
					"id": 12, "damage": 5, "size": Vector3(0.5,0.5,0.5),
					"position": Vector3(-0.9, 0.5, 0), "direction": Vector3(-1,1,0),
					"init_time_ratio": 0.5, "duration": 0.2
				}),
			]
		}
	),
	FightMove.new(
		{
			"name": &"air_down_attack", "duration": 0.5, "speed": Vector3(0,0,0),
			"air_attack": true, "grab_attack": false, "override_horizontal_move": false,
			"override_vertical_move": false, "immortal": false,
			
			"hitboxes_moves": [
				HitboxMove.new({
					"id": 13, "damage": 20, "size": Vector3(0.5,0.5,0.5),
					"position": Vector3(0.1, -1.1, 0), "direction": Vector3(0.25,-1.0,0),
					"init_time_ratio": 0.5, "duration": 0.2
				})
			]
		}
	),
	FightMove.new(
		{
			"name": &"air_up_attack", "duration": 0.5833, "speed": Vector3(0,0,0),
			"air_attack": true, "grab_attack": false, "override_horizontal_move": false,
			"override_vertical_move": false, "immortal": false,
			
			"hitboxes_moves": [
				HitboxMove.new({
					"id": 14, "damage": 5, "size": Vector3(0.5,0.5,0.8),
					"position": Vector3(0.15, 0.8, 0), "direction": Vector3(0.5,1.25,0),
					"init_time_ratio": 0.5, "duration": 0.2
				})
			]
		}
	),
	FightMove.new(
		{
			"name": &"air_forward_attack", "duration": 0.6667, "speed": Vector3(0,0,0),
			"air_attack": true, "grab_attack": false, "override_horizontal_move": false,
			"override_vertical_move": false, "immortal": false,
			
			"hitboxes_moves": [
				HitboxMove.new({
					"id": 15, "damage": 10, "size": Vector3(0.5,0.5,0.9),
					"position": Vector3(0.75, 0.0, 0), "direction": Vector3(1.2,1,0),
					"init_time_ratio": 0.5, "duration": 0.2
				})
			]
		}
	),
	FightMove.new(
		{
			"name": &"air_back_attack", "duration": 0.5833, "speed": Vector3(0,0,0),
			"air_attack": true, "grab_attack": false, "override_horizontal_move": false,
			"override_vertical_move": false, "immortal": false,
			
			"hitboxes_moves": [
				HitboxMove.new({
					"id": 16, "damage": 10, "size": Vector3(0.5,0.5,0.5),
					"position": Vector3(-0.7, 0.0, 0), "direction": Vector3(-1.0,1,0),
					"init_time_ratio": 0.5, "duration": 0.2
				})
			]
		}
	),
)

# Propiedades privadas | Ataque neutral en el piso
var _neutral_combo_count :int = 0
var _neutral_combo_reset_time :float = 0.0
var _neutral_combo_reset_duration :float = 1.5
var _neutral_combo_attacks :Array[FightMove] # Este almacena limite de ataques neutrales en el piso.

# Propiedades privadas | Grabbing
var _grabbed_victim: Person = null
var _grabbing_cooldown_time = 0.0

# Propiedades privadas | Hitbox
var _spawned_hitboxes_damages: Array = []
var _spawned_hitbox_grab: HitboxGrab = null
var _spawned_hitbox_ids: Dictionary = {}

# Propiedades privadas | First frame of events
var _first_attack_frame: bool = false
var _first_frame_of_spawned_hitbox: bool = false

# Override funcs
func _false_inputs() -> void:
	super()
	_attack = false
	_grab = false
	#_shield = false # Este no. Se necesita para poder absorver golpe mientras se pone escudo.

# Funciones | hitbox de ataque.
func _spawn_hitboxes_damages(
	hitbox_move: HitboxMove, p_direction: Vector3,
) -> void:
	'''
	Spawn de hitbox por movimiento de ataque.
	Swap de ejes: el "adelante" (x) del FightMove cae en z del Pivot, y z en x invertido.
	Se indica posision y tamaño de hitbox.
	'''
	var fixed_position := Vector3(hitbox_move.position.z, hitbox_move.position.y, hitbox_move.position.x)
	var hitbox_damage : HitboxDamage = HitboxDamage.new({
		"id": hitbox_move.id,
		"position": fixed_position, 
		"size": hitbox_move.size, 
		"parent": self, 
		"damage": hitbox_move.damage,
		"direction": p_direction,
		"lifetime": hitbox_move.duration,
		"color": Color(1.0, 0.0, 1.0, 0.3),
		"use_gravity": hitbox_move.use_gravity,
		"fall_acceleration": hitbox_move.fall_acceleration,
		"bounce": hitbox_move.bounce,
		"speed": hitbox_move.speed,
		"bounce_impulse": hitbox_move.bounce_impulse,
	})
	_spawned_hitboxes_damages.append( hitbox_damage )
	if hitbox_damage.use_gravity == false:
		# Agregarlo como hijo.
		_pivot.add_child(hitbox_damage)
	else:
		# Con gravedad: Pasa aser nodo libre de la escena, para su movimiento.
		# No depende del pivot, se convierte la posición local del pivot al global.
		get_tree().current_scene.add_child(hitbox_damage)
		hitbox_damage.rotation_degrees.y = 90 # Alinearla lateral, no de frente.
		hitbox_damage.global_position = _pivot.to_global(fixed_position)

func _clear_hitboxes_damages() -> void:
	'''
	Eliminar el hitboxes activos, si existen.
	'''
	for hitbox_damage in _spawned_hitboxes_damages:
		if hitbox_damage != null:
			if hitbox_damage.use_gravity == false:
				hitbox_damage.queue_free()
				hitbox_damage = null
	_spawned_hitboxes_damages.clear()

func _clean_hitboxes_damages() -> void:
	var clean_hitboxes_damages :Array = []
	for hitbox_damage in _spawned_hitboxes_damages:
		if hitbox_damage != null:
			clean_hitboxes_damages.append(hitbox_damage)
	_spawned_hitboxes_damages = clean_hitboxes_damages
	
# Funciones | Ataques neutrales en el piso
func _get_neutral_combo_limit() -> int:
	return _neutral_combo_attacks.size()

func _is_current_attack_in_neutral_combo():
	return _current_attack in _neutral_combo_attacks
	
func _neutral_combo_limit_reached() -> bool:
	return _neutral_combo_count > _get_neutral_combo_limit()-1

func _get_current_neutral_combo_move() -> FightMove:
	if _neutral_combo_limit_reached():
		return _neutral_combo_attacks[_neutral_combo_attacks.size()-1]
	else:
		var index :float = 0
		if _neutral_combo_count > 0:
			index = _neutral_combo_count
		return _neutral_combo_attacks[index]

# Funciones | Pelear
func _attack_jump_limit_reached() -> bool:
	return _attack_jump_count > 1
func _is_attack_jump(attack: FightMove) -> bool:
	return attack.jump_power > 0.0
func _is_last_attack_jump() -> bool:
	if _last_attack is FightMove:
		return _is_attack_jump(_last_attack)
	return false
func _can_attack():
	# No poder atacar si se esta haciendo ataque de salto.
	if _first_frame_on_floor:
		_having_to_detect_attack_jump = false
	return not (_having_to_detect_attack_jump and _is_last_attack_jump())

func _init_attack_by_move(direction_buffered: bool, states: MoveStates):
	if not _attack:
		return
	if states.neutral:
		_current_attack = _get_current_neutral_combo_move()
	elif (states.moving and not states.crouch_move) and direction_buffered:
		_current_attack = attacks.heavy_side
	elif states.walking:
		_current_attack = attacks.forward
	elif states.running:
		_current_attack = attacks.dash
	elif states.neutral_crouch and direction_buffered:
		_current_attack = attacks.heavy_down
	elif states.neutral_crouch or states.crouch_move:
		_current_attack = attacks.down
	elif states.neutral_up and direction_buffered:
		_current_attack = attacks.heavy_up
	elif states.neutral_up:
		_current_attack = attacks.up

	# Ataque en aire
	elif states.neutral_air:
		_current_attack = attacks.air_neutral
	elif states.air_down:
		_current_attack = attacks.air_down
	elif states.air_up:
		_current_attack = attacks.air_up
	elif states.air_forward:
		_current_attack = attacks.air_forward
	elif states.air_back:
		_current_attack = attacks.air_back

func _init_power_attack_by_move(direction_buffered: bool, states: MoveStates) -> void:
	# Hook super descarado para power fighter
	pass

func _process_attack(direction_buffered: bool, states: MoveStates) -> void:
	'''
	Función remplazable. La remplazara power fighter
	'''
	if not _can_attack():
		return
	_init_attack_by_move(direction_buffered, states)
	_init_power_attack_by_move(direction_buffered, states)

func _set_attack(states: MoveStates) -> void:
	'''
	Establecer ataque
	'''
	if _current_attack != null:
		return
	
	# Ataque en piso
	var direction_buffered :bool = _is_direction_buffer() # Margen de error de presión de direccion.
	_process_attack(direction_buffered, states)
	
	if _current_attack == null:
		return
	
	# Inicializar ataque
	_attack_count = 0 ## Contador de combo, si es que tiene.
	_spawned_hitbox_ids.clear() ## Cada que se pone direccion de ataque, poner el clear de los hitbox id spawneados. Para poder spawnear varios si es que se requiere
	_air_jump_time = 0 ## Quitar animacion de salto en el aire si es que existe.


func _cancel_attack(signals: VerticalForceSignals, states: MoveStates):
	# Verificar attack
	if _current_attack == null:
		return
	
	# Lo que pasa con ataques genericos
	if taking_damage() and signals.on_floor:
		# Cancelar ataque saltarin si esta recibiendo daño en el piso.
		# El if no describe eso, pero es por lo que se describe.
		_current_attack = null
	elif _grabbing() or grabbed:
		# Cancelar ataque si esta agarrando o siendo agarrado.
		_current_attack = null
	elif signals.on_floor and _current_attack.air_attack:
		# Cancelar ataque aerio si no esta en aire.
		_current_attack = null
	elif not _current_attack.air_attack:
		# Cancelar ataque en piso si esta en el aire
		if _current_attack.jump_power == 0 and not signals.on_floor:
			# Para poder hacer ataques saltarines.
			_current_attack = null
	else:
		_direction.x = 0
	if _current_attack == null:
		_clear_hitboxes_damages()

func _reset_neutral_combo_count(states: MoveStates) -> void:
	if (not states.neutral) or (_neutral_combo_reset_time <= 0):
		_neutral_combo_count = 0

func _tick_neutral_combo_reset(delta:float):
	if _neutral_combo_reset_time > 0:
		_neutral_combo_reset_time -= delta

func _process_neutral_combo(states: MoveStates) -> void:
	# Contar ataque neutral, solo en first frame.
	if (_current_attack in _neutral_combo_attacks):
		if _neutral_combo_limit_reached():
			_neutral_combo_count = 0
		if _first_attack_frame:
			_neutral_combo_count += 1
			_neutral_combo_reset_time = _neutral_combo_reset_duration
	else:
		_reset_neutral_combo_count(states)

func _fight_move(delta: float, signals: VerticalForceSignals, states: MoveStates) -> void:
	'''
	Este evento sobrepasa el move. 
	'''
	# Establecer ataque si es que se puede.
	_set_attack(states)
	
	# Cancelar o no ataque
	_cancel_attack(signals, states)
	
	# Reiniciar conteo de saltitos
	if signals.on_floor:
		_attack_jump_count = 0

	# Paso la prueba
	if _current_attack == null:
		return
		
	# Necesarios
	var is_attack_jump :bool = _is_attack_jump(_current_attack)
	var allow_attack_jump: bool = not states.hanging
	if is_attack_jump and not allow_attack_jump:
		_current_attack = null
		# No permitir ataque saltarin cuando se esta sosteniendo
		return
	_first_attack_frame = _attack_count == 0
	
	# Sobrescribir movimiento a al atacar. Modo normal
	if not is_attack_jump:
		if _current_attack.override_horizontal_move:
			_target_velocity.x = _current_attack.speed.x * _last_x_direction
			# Antes se usaba `_x_not_zero_value`, pero no era lo correcto.
		if _current_attack.override_vertical_move:
			_target_velocity.y = _current_attack.speed.y
	
	# Lo que pasa cuando el movimiento de ataque es de salto
	if is_attack_jump:
		# Contar saltos
		if _first_attack_frame:
			_attack_jump_count += 1
		# Determinar limite
		if _attack_jump_limit_reached():
			_attack_count = _current_attack.duration
		else:
			if _current_attack.override_horizontal_move:
				_target_velocity.x = _current_attack.speed.x * _last_x_direction
			if _first_attack_frame:
				# Saltar solo una vez. Y Poner los saltos al maximo.
				print(_current_attack.jump_power)
				_target_velocity.y = _current_attack.jump_power
				_set_jumps_to_max()
				# Forzar direccion de movimiento de salto.
				if _move_left:
					_direction.x = -1
				elif _move_right:
					_direction.x = 1
				if _direction.x != 0:
					# Esto forza la visual, y pone las direcciones de mane de edecuada.
					_last_x_direction = _direction.x
					_x_not_zero_value = _direction.x
					_looking_at_direction( _direction ) 
				# Cancelar solo heavy stun si esta en el aire.
				if not signals.on_floor:
					_clean_heavy_hitstun_state()
	
	# Finalizar ataque.
	if _attack_count >= _current_attack.duration:
		_current_attack = null
	else:
		_attack_count += delta
	
	_process_neutral_combo(states)

	# Verificar que no sea null
	if _current_attack == null:
		return
	
	# Hitbox. Asegurarsee de solo spawnear uno.
	# Basado en la duracion del ataque, es lo que dura el hitbox de damage.
	for hitbox_move in _current_attack.hitboxes_moves:
		var time_ratio = _current_attack.get_time_ratio(hitbox_move.init_time_ratio)
		var hitbox_time = _attack_count-delta
		if hitbox_time >= time_ratio:
			_clean_hitboxes_damages()
			var direction = Vector3(0,0,0)
			direction.x = hitbox_move.direction.x * _last_x_direction
			direction.y = hitbox_move.direction.y * 0.1
			if hitbox_time < time_ratio+hitbox_move.duration:
				# Solo spawnear hitbox si no esta repetido. Se hace con id.
				if not _spawned_hitbox_ids.has(hitbox_move.id):
					_spawned_hitbox_ids[hitbox_move.id] = true
					_spawn_hitboxes_damages( hitbox_move, direction )
					_first_frame_of_spawned_hitbox = true

	# Establecer ultimo ataque
	if _first_attack_frame:
		_having_to_detect_attack_jump = is_attack_jump
		_last_attack = _current_attack
		print(_current_attack.name) # Debug

func _attack_anim(delta:float) -> void:
	if _current_attack.name != &"":
		_animation_player.play(_current_attack.name)
	else:
		_animation_player.stop()

func _attacking() -> bool:
	return _current_attack != null

# Funciones | Agarre
func _waiting_grab_move() -> bool:
	return _grab_move_time > 0

func _grab_move(delta: float, signals: VerticalForceSignals) -> void:
	if signals.on_floor:
		if _grab:
			if _grab_move_time <= 0.0:
				_grab_move_time = _grab_move_duration
				_wait_hitbox_grab = true
	else:
		_grab_move_time = 0.0
	
	if _grab_move_time > 0.0:
		_grab_move_time -= delta
		
		if _grab_move_time <= _grab_move_duration*0.5 and _wait_hitbox_grab:
			_wait_hitbox_grab = false
			var hitbox = HitboxGrab.new({
				"parent": self, 
				"position": Vector3(0,0,1.0),
				"size": Vector3(0.5,0.5,1.0),
				"color": Color(0.5, 0.0, 1.0, 0.4),
				"lifetime": 0.1,
				"direction": Vector3.ZERO,
			})
			_pivot.add_child(hitbox)

# Funciones | Shield
func _waiting_shield_move(signals: VerticalForceSignals) -> bool:
	return (
		_shield_move_time > 0 and signals.on_floor and _shield and 
		not _hard_landing_active())

func _shield_blockstun_active() -> bool:
	return _shield_blockstun_time > 0

func _shield_regeneration(delta: float, signals: VerticalForceSignals) -> void:
	'''
	Regenera el escudo, solo si no esta usando escudo, haciendo ataque, o anda rodando.
	'''
	if _with_shield(signals) or _rolling() or _attacking():
		return

	# Regenerar solo en el piso, y cuando no ruede, y cuando no se use escudo.
	if signals.on_floor:
		if _shield_regeneration_time <= 0.0:
			_shield_time += _shield_regeneration_value
			
		if _shield_regeneration_time <= 0:
			_shield_regeneration_time = GameBalance.SHIELD_REGENERATION_DURATION
			
		_shield_regeneration_time -= delta
	if _shield_time >= GameBalance.SHIELD_DURATION:
		_shield_time = GameBalance.SHIELD_DURATION

func _shield_move(delta: float, signals: VerticalForceSignals) -> void:
	'''
	- Cuenta la anim de hacer el shield. 
	- Pone el shield, y le resta capacidad de uso, hasta cero.
	- Resetera espera de shield dependiendo de si recibio daño, esta atacando, o no esta en el aire.
	'''
	if _shield_pressed:
		_shield_move_time = GameBalance.SHIELD_MOVE_DURATION
	
	# Esperar animacion de shield. Reniciar tiempo si es que se necesita. Por arquitectura no puede hacer "grabbing" mientras se quiere usar el escudo.
	if _waiting_shield_move(signals):
		if not signals.on_floor or taking_damage() or _attacking() or grabbed:
			_shield_move_time = GameBalance.SHIELD_MOVE_DURATION
		else:
			_shield_move_time -= delta

	# Cancelar escudo: 
	# Que este activado el escudo. Que este en el piso. Que no este atacando.
	if (
		(
			_waiting_shield_move(signals) or
			( not ( (_shield or _shield_blockstun_active()) and _allow_shield ) )
		) or not signals.on_floor or _attacking()
	):
		return 
	
	# Tiene que estar en el piso
	if _shield_time > 0.0:
		# Blockstun time
		if _shield_blockstun_active():
			_shield_blockstun_time -= delta
		else:
			# Solo restar tiempo si no esta bloqueado por stun.
			_shield_time -= delta
	if _shield_time <= 0.0:
		# Daño por exceso de uso de escudo.
		# Aca se puede regenerar por completo el escudo, ya que igual no se puede usar por tener KO. Una vez te quiten el KO, podras usar escudito.
		_shield_blockstun_time = 0.0
		_shield_time = GameBalance.SHIELD_DURATION*0.5 #0.0
		_knockout_time = GameBalance.KNOCKOUT_DURATION
	else:
		# Rodar
		_roll = _left_pressed or _right_pressed

func _shield_defence() -> void:
	'''
	Defensa de ataques locos. Anular daño.
	'''
	if taking_damage():
		_hitstun_time = 0.0
		_clean_heavy_hitstun_state()
		_ignore_last_damage()
		_shield_time -= (GameBalance.SHIELD_DURATION*_last_damage_percentage)
		_shield_blockstun_time = GameBalance.SHIELD_STUN_DURATION

func _apply_shield_pushback(delta):
	'''
	PushBack de shield
	Por arquietectura, el pushback no puede suceder si esta rodando. Porque no se puede rodar cuadno esta acitvo el shield blockstun.
	'''
	if (
		_shield_blockstun_time >= GameBalance.SHIELD_STUN_DURATION*0.25
	):
		# Shield pushback
		var accel := _normal_damage_power * 1
		_target_velocity.x += (_knockback_direction.x * accel * delta)

func get_shield_ratio() -> float:
	'''
	Capacidad restante del escudo, de 0.0 (vacio) a 1.0 (lleno). Para mostrarla en el HUD.
	'''
	return clampf(_shield_time / GameBalance.SHIELD_DURATION, 0.0, 1.0)

func _with_shield(signals: VerticalForceSignals) -> bool:
	'''
	Con escudo cuando: El tiempo de escudo no es cero. Esta en el piso. No esta atacando. No esta esperando esperando movimiento para poner escudo. No esta procesando caida fuerte.
	'''
	return (
		(_shield_time > 0) and 
		(
			(_shield or _shield_blockstun_active()) and _allow_shield and signals.on_floor and not _attacking()
		) and (not _waiting_shield_move(signals)) and not _hard_landing_active()
	)

# Funciones | Shield rodar
func _rolling() -> bool:
	return _roll_backward or _roll_forward

func _roll_move(delta: float, signals: VerticalForceSignals) -> void:
	if _roll and (_allow_shield) and (not _shield_blockstun_active()):
		if _roll_time <= 0:
			if _left_pressed and _last_x_direction == 1:
				_roll_backward = true
				_roll_forward = false
			elif _right_pressed and _last_x_direction == -1:
				_roll_backward = true
				_roll_forward = false
			elif _left_pressed or _right_pressed:
				_roll_backward = false
				_roll_forward = true
			# Solo armar el timer y cobrar si realmente se activo una direccion.
			if _roll_forward or _roll_backward:
				_roll_time = _roll_duration
				_shield_time -= GameBalance.SHIELD_DURATION * GameBalance.ROLL_SHIELD_COST_RATIO # Costo de usar rodada.
	if signals.on_floor == false:
		_roll_time = 0
	if _rolling():
		_immunity_to_damage = true
		_immunity_to_body_collide = true
		if _roll_backward:
			_target_velocity.x = _roll_speed * (_last_x_direction*-1)
		elif _roll_forward:
			_target_velocity.x = _roll_speed * _last_x_direction
		if _roll_time <= 0:
			_roll = false
			_roll_forward = false
			_roll_backward = false
			_immunity_to_damage = false
			_immunity_to_body_collide = false
		_roll_time -= delta

func _roll_anim() -> void:
	if _roll_backward:
		_animation_player.play("roll_backward")
	elif _roll_forward:
		_animation_player.play("roll_forward")

# Funciones grabbing
func grabbing_person(p_person: Person, p_hitbox_grab: HitboxGrab) -> void:
	'''
	Señal de agarre por `HitboxGrab` spawneado.
	- Bloquear inputs de victima.
	'''
	_grabbed_victim = p_person
	_spawned_hitbox_grab = p_hitbox_grab
	if (
		_grabbed_victim.is_immune_to_damage() == false and 
		_grabbed_victim.taking_damage() == false and
		_grabbed_victim.grabbed == false and
		_grabbed_victim.is_on_floor() == true
	):
		# Configurar
		print("Grabbing: ", p_person.name)
		_grabbed_victim.grabbed = true
		_grabbed_victim.position.x = (
			(position.x) + ( 
				(get_width()*0.5 + _grabbed_victim.get_width()) * 
				_last_x_direction
			)
		)
	else:
		#_clear_grabbing()
		_spawned_hitbox_grab.queue_free()
		_spawned_hitbox_grab = null
		_grabbed_victim = null

func _grabbing() -> bool:
	return _spawned_hitbox_grab != null

func _clear_grabbing():
	if _grabbed_victim != null:
		_grabbed_victim.grabbed = false
		_grabbed_victim = null
		_grabbing_cooldown_time = GameBalance.GRABBING_COOLDOWN_DURATION
	if _grabbing():
		_spawned_hitbox_grab.queue_free()

func _grabbing_move(signals: VerticalForceSignals) -> void:
	'''
	Movimientos agarrando vicitma. Y cancelacion de grabbing.
	'''
	if _grabbed_victim == null:
		return
	if _grabbing():
		if (
			(not signals.on_floor) or taking_damage() or grabbed or
			(not _grabbed_victim.grabbed) or (not _grabbed_victim.is_on_floor())
		):
			_clear_grabbing()
		if (_move_left or _move_right):
			var x_direction = 1
			if _move_left:
				x_direction = -1
			_grabbed_victim.set_thrown_move(
				10, Vector3(x_direction*1.25, 0.075, 0)
			)
			_clear_grabbing()
	else:
		_clear_grabbing()

func _visual_shield(frame: FrameMotionSignals) -> void:
	# Visual | Escudo, para meterselo al remplazado `process_visual` de `Person`.
	var with_shield = _with_shield(frame.vertical_force_signals)
	_shield_mesh_instance.visible = with_shield
	if with_shield:
		var porcent :float = get_shield_ratio()
		_shield_sphere.radius = _init_shield_radius * porcent
		_shield_sphere.height = _init_shield_height * porcent

# Funciones | Init
func _ready() -> void:
	super()
	# Duplicar mesh instance, para evitar bugs visuales.
	# Tamaño de shield de inicio
	_shield_mesh_instance = _visual.get_node("ShieldMeshInstance3D")
	_shield_mesh_instance.visible = false
	_shield_sphere = _shield_mesh_instance.mesh.duplicate()
	_shield_mesh_instance.mesh = _shield_sphere
	_init_shield_radius = _shield_sphere.radius
	_init_shield_height = _shield_sphere.height
	_shield_time = GameBalance.SHIELD_DURATION
	# Ataques
	_neutral_combo_attacks = [attacks.neutral1, attacks.neutral2, attacks.neutral3]


# Funciones | Dependencias del physics process | Remplazando funciones | Person Hooks
func _reset_counts_by_impact() -> void:
	# Reiniciar contador de ataques saltarines
	_attack_jump_count = 0

func _reset_counts_by_move_state(delta: float, move_states: MoveStates) -> void:
	'''
	Resetiar contadores por estado. Es para que fighter lo sobrescriba.
	'''
	_reset_neutral_combo_count(move_states)
	_tick_neutral_combo_reset(delta)

func _process_action(delta: float, frame: FrameMotionSignals) -> void:
	'''
	Movimientos de ataque, cancelacion de ataques etc.
	'''
	# Cancelar salto por ataque heavy arriba.
	if _is_direction_buffer() and _attack and frame.move_signals.on_floor:
		_target_velocity.y = 0

	# Fight and Defence moves
	## No permitir grab y shield.
	if _grabbing_cooldown_time > 0:
		_grabbing_cooldown_time -= delta
	if _shield or _with_shield(frame.vertical_force_signals) or _grabbing() or _grabbing_cooldown_time > 0:
		_grab = false
	if _grab or _waiting_grab_move() or _grabbing():
		_shield = false
	# Flanco de input shield
	_shield_pressed = _shield and not _was_shield
	_was_shield = _shield
	## No permitir hacer agarre o escudo cuando se ataca.
	if not _attacking():
		_grab_move(delta, frame.vertical_force_signals)
	_shield_move(delta, frame.vertical_force_signals)
	_shield_regeneration(delta, frame.vertical_force_signals)
	var with_shield = _with_shield(frame.vertical_force_signals)
	var grab_or_shield = (
		_waiting_grab_move() or with_shield
	)
	_first_attack_frame = false
	_first_frame_of_spawned_hitbox = false
	if grab_or_shield or _rolling():
		# Anular ataque si se hace grab, escudo, o rueda.
		_current_attack = null
	else:
		# Solo permitir atacar cuando no se hace grab o se pone escudo
		_fight_move(delta, frame.vertical_force_signals, frame.move_states)
	
	# Grabbing move
	_grabbing_move(frame.vertical_force_signals)
	
	# Bloqueo de direccion por movimiento de inputs.
	# Mejor bloquiar la direccion en un solo lado.
	_horizontal_move = true
	_allow_jump = true
	if _attacking():
		_allow_jump = false
		# Si este en el piso y da trancazos, no permitir inputs de movimiento horizontal.
		if _current_attack.air_attack == false:
			_horizontal_move = false
	elif _waiting_grab_move() or with_shield or _rolling() or _grabbing() or _waiting_shield_move(frame.vertical_force_signals):
		_horizontal_move = false
		_allow_jump = false
		
	# Defensa | Recibir ataques en escudo. Rodar.
	if with_shield:
		_shield_defence()
	else:
		_shield_blockstun_time = 0
	_roll_move(delta, frame.vertical_force_signals)

	# Reiniciar contador de saltos hechos con ataque
	if _holding_onto_the_ledge():
		_attack_jump_count = 0

func _cancel_action(frame: FrameMotionSignals) -> void:
	# Anular ataque, grab, y shield
	_allow_shield = true and not grabbed
	if (
		taking_damage() or _holding_onto_the_ledge() or _rolling() or _grabbing() or _knocked_out()
	):
		_grab_move_time = 0.0
		_allow_shield = false
		
		# Cancelar ataque
		# Solo cancelar heavy hitsun, cuando esta en el aire.
		if (
			_heavy_hitstun_active() and _attacking() and not frame.vertical_force_signals.on_floor
		):
			if _current_attack.air_attack and frame.vertical_force_signals.air_count >= GameBalance.ABLE_TO_ATTACK_WITH_HITSTUN_DURATION:
				_clean_heavy_hitstun_state()
		else:
			_current_attack = null

	# Borrar hitbox damages cuando no existe ataque. Al ultimo para asegurar que se borren.
	if _current_attack == null:
		_clear_hitboxes_damages()
		
		# Forzar poder usar otra vez ataque saltarin. El ataque actual es nulo, esta reciviendo daño, el ultimo ataque era saltarin, y esta en el aire.
		if (
			taking_damage() and _is_last_attack_jump() and 
			not frame.vertical_force_signals.on_floor):
			_last_attack = null # El reinicio de conteo de ataques saltarines, lo reinicia person con su hook `_reset_counts_by_impact()`

func _need_another_middle_stun(delta: float, frame: FrameMotionSignals) -> bool:
	if _shield_blockstun_active():
		_apply_shield_pushback(delta)
		return true
	return false

func _not_normal_move_anim(delta: float, frame: FrameMotionSignals) -> bool:
	var not_normal = true
	if _hitstun_active():
		_hitstun_anim(delta, frame.vertical_force_signals)
	elif _heavy_hitstun_active():
		_heavy_hitstun_anim(delta, frame.vertical_force_signals)
	elif _knocked_out():
		_animation_player.play("knocked_out")
	elif grabbed:
		_animation_player.play("hurt")
	elif _hard_landing_active():
		_animation_player.play("crouch")
	elif _holding_onto_the_ledge():
		_ledge_grab_anim(delta)
	elif _attacking():
		_attack_anim(delta)
	elif _rolling():
		_roll_anim()
	elif _waiting_grab_move():
		_animation_player.play("grab")
	elif _waiting_shield_move(frame.vertical_force_signals):
		_animation_player.play("grab")
	elif _with_shield(frame.vertical_force_signals): 
		_animation_player.play("guard")
	elif _grabbing():
		_animation_player.play("grab")
		_animation_player.pause()
		_animation_player.seek(_animation_player.current_animation_length*0.5, true)
	else:
		not_normal = false
	return not_normal

func _process_visual(frame: FrameMotionSignals) -> void:
	_visual_shield(frame)

func _attack_sounds(delta, frame: FrameMotionSignals) -> void:
	if _attacking():
		if _first_attack_frame:
			if _current_attack.name in fight_moves_with_simple_sound:
				_audio_stream_player.stream = stream_attack
				_audio_stream_player.play()
		if _first_frame_of_spawned_hitbox:
			if _current_attack.name in fight_moves_with_hitspawn_sound:
				_audio_stream_player.stream = stream_attack
				_audio_stream_player.play()

func _clean_first_frame_of_event() -> void:
	super()
	_first_frame_of_spawned_hitbox = false
	_first_attack_frame = false

func _collect_controller_input(delta: float, frame: FrameMotionSignals) -> void:
	var input :MoveInput = _controller.get_input(delta, frame)
	_move_left = input.move_left
	_move_right = input.move_right
	_move_up = input.move_up
	_move_down = input.move_down
	_walk = input.walk
	_jump = input.jump
	_attack = input.attack
	_grab = input.grab
	_shield = input.shield

# _physics_process, vive en `Person`

# Configuración pública
