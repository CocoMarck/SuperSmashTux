class_name Person
extends GravityBody3D

'''
Person
Objeto de persona. Tiene lo necesario para tener fisicas 2D en un mundo 3D.
- Puede correr, caminar, ir agachado, y saltar. 
- Tiene compatibilidad con mas de un salto.
- Puede agarrarse de plataformas.
- Atraviesa plataformas de un solo sentido, y se puede dejar caer de ellas.
- Recibe daño y tiene hp.
- Tiene flancos de input de movimiento para poder hacer acciones especiales. O limitar acciones.
'''

# Constantes de agarre de orillas y plataformas de un solo sentido en `GameBalance`.

# Propiedades publicas
@export var id: StringName = CharacterRegistry.STANDARD_ID # Por defecto, es Standard

@export_group("Horizontal Movement")
@export var walking_speed: int = 3
@export var running_speed: int = 8
@export var init_looking_at_right: bool = false

@export_group("Vertical Movement")
@export var jump_impulse: int = 10

@export_group("Health")
@export var hp :int = 100
@export var damage_percentage :float = 0

@export_group("Interval") # sounds effects
@export var walk_step_interval: float = 0.35
@export var run_step_interval: float = 0.32
@export var crouch_move_step_interval: float = 0.4

@export_group("SFX")
@export var stream_jump: AudioStreamRandomizer = preload("res://assets/audio/sfx/rand_jump.tres")
@export var stream_step: AudioStreamRandomizer = preload("res://assets/audio/sfx/rand_step.tres")
@export var stream_land: AudioStreamRandomizer = preload("res://assets/audio/sfx/rand_land.tres")
@export var stream_hit: AudioStreamRandomizer = preload("res://assets/audio/sfx/rand_hit.tres")

# Propiedades publicas no export
var block_move :bool = false

# Propiedades privadas | Intervals sounds effects
var _step_time: float = 0.0
var _was_stepping: bool = false

# Propiedades privadas | Coordenada Z segura. Para poder seguir jugando.
var _safe_z_coord : float = 0.0

# Essential character nodes
var _visual: Node3D
var _pivot: Node3D
var _skeleton3d: Skeleton3D
var _mesh_instance: MeshInstance3D
var _animation_player: AnimationPlayer
@onready var _audio_stream_player: AudioStreamPlayer3D = $AudioStreamPlayer3D

# `_target_velocity`, pertenece a `GravityBody3D`.

# Propiedades privadas | Saltos | Animación air jump
var _air_jump_time :float = 0
var _air_jump_duration :float = 0.5833
var _current_air_jump_anim :String = "air_jump"

# Propiedades privadas | Saltos | Como se elevo en eje y
var _rising_without_jumping: bool = false

# Propiedades privadas | Aceleración horizontal
var _ground_acceleration: float = 40.0
var _air_acceleration: float = 40.0
var _ground_friction: float = 100.0
var _knockback_friction: float = 20.0

# Propiedades privadas | Saltos | Múltiples saltos
var _max_jumps : int = 1
var _jump_count : int = 0

# Propiedades privadas | Bajar de plataforma, o bajar rápido.
var _down_count : int = 0
var _last_can_down_hard : bool = false
var _last_on_floor : bool = false

# Propiedadas privadas | Estados posición
var _direction: Vector3 = Vector3.ZERO
var _x_not_zero_value: float = 0.0
var _last_x_direction: float = 0.0

# Propiedades privadas | Multiplicadores.
var _fall_acceleration_multiplier: float = 1.0

# Propiedades privadas | Bloquear movimiento
var _horizontal_move: bool = true
var _allow_jump: bool = true

# Propiedades privadas | Daño
var _normal_damage_power :float = 35 # Este valor se cambiara segun el personaje. 50 Para 0.35 seconds de knockback, 35 para 0.5 seconds de knockback
var _knockback_direction :Vector3 = Vector3.ZERO
var _hitstun_time :float = 0.0
var _knockback_decay_time :float = 0.0
var _damage_degrees :float = 0.0
var _last_damage :float = 0.0
var _last_damage_percentage :float = 0.0
var _taking_damage_count : float = 0.0

# Propiedades privadas | Stun damage
var _heavy_hitstun_time: float = 0.0
var _heavy_hitstun_get_up_time: float = 0.0
var _heavy_hitstun_wait_to_get_up: bool = false

# Propiedades privadas | Stun hard move
var _hard_landing_time: float = 0.0

# Propiedeades privadas | Inmunidad
var _immunity_to_damage :bool = false
var _immunity_blink_time: float = 0.0

# Propiedades privadas | Grabbed
var grabbed:bool = false

# Propiedades privadas | Inputs
var _walk: bool = false

var _move_left: bool = false
var _move_right: bool = false
var _move_up: bool = false
var _move_down: bool = false

var _jump: bool = false

# Propiedades privadas | Knocket out
var _knockout_time: float = 0.0

# Propiedades privadas | Flancos de inputs
# Los flancos de input perminten ataques al same time de dos teclas.
var _was_jumping: bool = false
var _was_move_down: bool = false
var _down_pressed: bool = false
var _was_move_up: bool = false
var _up_pressed: bool = false
var _was_move_right: bool = false
var _right_pressed: bool = false
var _was_move_left: bool = false
var _left_pressed: bool = false

# Propiedades privadas buffer temporal
var _direction_buffer_timer: float = 0.0

# Propiedades privadas | Agarre de orillas.
var _hanging_ledge: GroundPlatform = null
var _hanging_right_side: bool = false
var _hang_position: Vector3 = Vector3.ZERO
var _ledge_release_count: float = 0.0

# Propiedades privadas | Plataformas de un solo sentido.
var _drop_through_count: float = 0.0
var _one_way_ignored: Dictionary = {}
var _last_floor_one_way: OneWayPlatform = null
var _one_way_coyote_count: float = 0.0

# NPC Things
var _last_frame : FrameMotionSignals = null

# Controller things
var _controller: PersonController3D

# Setter Getter | Controllers
var controller: PersonController3D:
	# Establecer controller, lo mete como hijo.
	get:
		return _controller
	set(value):
		if _controller == value: return
		if _controller and is_instance_valid(_controller):
			_controller.queue_free()
		_controller = value
		if not _controller.is_inside_tree():
			add_child(_controller)

# Propiedades privadas | Offset animations
var _hanging_anim_offset: Vector3 = Vector3.ZERO

# Propiedades privadas | First frame of event
var _first_frame_of_damage: bool = false
var _first_frame_on_floor: bool = false
var _first_jump_frame: bool = false
var _first_frame_on_foot: bool = false # Lo usa hard landing, y el get up de la caida. Para game feel; hacer que el hard landing no le importe el `can_jump`, solo en primer frame levantado. (En el futoro se puede usar como estado init/spawn)


# Fuciones | Direccion
func _get_initial_facing() -> Vector3:
	'''
	Determinar hacia donde mira el character al iniciar, segun configuracion del editor.
	'''
	if init_looking_at_right:
		return Vector3.RIGHT
	else:
		return Vector3.LEFT

func _get_move_direction() -> Vector3:
	'''
	Obtener direccion de movimiento. Tambien sirve para voltear el character.
	'''
	var axis := 0.0
	if _horizontal_move == true:
		axis = ( float(int(_move_right) -int(_move_left)) )
	return Vector3(axis, 0.0, 0.0)

func _set_x_not_zero_value(p_direction: Vector3) -> void:
	'''
	Para saber en donde esta mirando el player.
	'''
	if p_direction.x != 0.0:
		_x_not_zero_value = p_direction.x
	elif _x_not_zero_value == 0.0:
		if init_looking_at_right:
			_x_not_zero_value = 1.0
		else:
			_x_not_zero_value = -1.0
		_last_x_direction = _x_not_zero_value

# Funciones | Apariencia 
func set_material( p_meterial: Material ) -> void:
	'''
	(Publica para que la agrege algun configurer)
	
	Establecer material al jugador. Aunque preferiblemente sea nomas color. Pero por ahora, asi está bien.

	Solo jala despues del ready. De agregarlo a una escena.
	'''
	_mesh_instance.material_override = p_meterial

func set_mesh( p_mesh: Mesh ) -> void:
	'''
	Establecer malla nueva. Solo jala despues del ready. De agregarlo a una escena.
	'''
	_mesh_instance.mesh = p_mesh


# Funciones | Respawn
func respawn(at_position: Vector3) -> void:
	'''
	Reaparecer limpio: posicion, velocidad, daño, saltos, ataque/hitbox en curso, agarre de
	orilla y orientacion inicial, todo se resetea.
	'''
	_horizontal_move = true
	_allow_jump = true
	global_position = at_position
	_target_velocity = Vector3.ZERO
	damage_percentage = 0.0
	_jump_count = 0
	_air_count = 0
	# Si el personaje se murio a medio ataque, poner _current_attack a null no libera el hitbox
	# ya lanzado (_spawned_hitbox, un Area3D hijo de $Pivot). Sin esta linea quedaria vivo y
	# podria dañar a quien este parado en el spawn apenas reaparece.
	_release_hanging_ledge()
	_drop_through_count = 0.0
	_one_way_coyote_count = 0.0
	_clean_heavy_hitstun_state()
	grabbed = false
	_knockout_time = 0.0
	_hitstun_time = 0.0
	_hard_landing_time = 0.0
	_clean_first_frame_of_event()
	_set_x_not_zero_value( _get_initial_facing() )
	
	
# Funciones | Agarre de orillas
func _release_hanging_ledge() -> void:
	'''
	Soltar la cornisa que traiamos agarrada y avisarle a la plataforma pa que quede libre pa otro.
	Aguanta que la plataforma ya no exista, asi que se puede llamar sin miedo.
	'''
	if _hanging_ledge != null and is_instance_valid(_hanging_ledge):
		_hanging_ledge.release_ledge(_hanging_right_side, self)
	_hanging_ledge = null

func _ledge_grab(
	delta: float, vertical_force_signals: VerticalForceSignals, move_signals: MoveSignals
) -> void:
	'''
	Agarre de orillas estilo Smash Bros. Deteccion puramente espacial: cada GroundPlatform expone
	una zona de agarre a cada lado (matematica de rangos, is_character_in_ledge_zone), aqui solo se
	pregunta "¿ando en esa zona?" + "¿vengo cayendo?". Sin heuristicas de historial.
	Colgado, arriba te subes con impulso y abajo te sueltas y caes.
	Corre despues de _move, asi que pisa lo que calculo sin pedirle permiso. _fight y _anim corren despues
	pero se salen temprano si andamos colgados, por eso no nos pisan de vuelta.
	
	Remplaza direccion horizontal.
	'''
	# Cooldown pa no re-agarrarnos solitos justo despues de soltarnos.
	if _ledge_release_count > 0.0:
		_ledge_release_count = max(_ledge_release_count - delta, 0.0)

	# Si ya andamos colgados, decidir que hacer.
	if _hanging_ledge != null:
		# Si la plataforma se esfumo, soltarse de volada.
		if not is_instance_valid(_hanging_ledge):
			_release_hanging_ledge()
			return

		# Determinar a donde se debe mirar mientras uno se cuelga pa irse a conocer a diosito.
		var inward := -1.0 if _hanging_right_side else 1.0

		if _up_pressed or _jump and _jump_count < _max_jumps:
			# Subirse de vuelta a la plataforma, puro impulso hacia arriba; si se mete o no ya es bronca del jugador.
			_target_velocity.y = jump_impulse
			_release_hanging_ledge()
			_ledge_release_count = GameBalance.LEDGE_RELEASE_TIME
			# Para move state
			_rising_without_jumping = false 
			_first_jump_frame = true
			return

		if _down_pressed:
			# Soltarse a proposito y empezar a caer.
			_target_velocity = Vector3.ZERO
			_target_velocity.y = -1.0
			_release_hanging_ledge()
			_ledge_release_count = GameBalance.LEDGE_RELEASE_TIME
			return

		# Nadamas quedarse ahi colgado, bien quietecito.
		_target_velocity = Vector3.ZERO
		global_position = _hang_position
		_air_count = 0
		_jump_count = 0
		# Voltearlo de cara a la orilla. _anim corre despues pero se sale temprano si andamos colgados, asi no lo voltea.
		move_signals.direction.x = inward
		return

	# No estamos colgados: checar si toca agarrarnos. Zona de agarre + venir cayendo, nada mas.
	if _ledge_release_count > 0.0:
		return
	if vertical_force_signals.on_floor:
		return
	if _target_velocity.y >= 0.0:
		return

	for platform in get_tree().get_nodes_in_group(Platform.GROUP_NAME):
		var ground := platform as GroundPlatform
		if ground == null or not is_instance_valid(ground):
			continue
		if not ground.has_ledges():
			continue

		for right_side in [true, false]:
			if not ground.is_character_in_ledge_zone(right_side, global_position):
				continue
			# Una cornisa, un personaje. Si ya hay alguien colgado de este lado, seguir buscando otra.
			if not ground.take_ledge(right_side, self):
				continue

			_hanging_ledge = ground
			_hanging_right_side = right_side
			var top_y := ground.get_top_y()
			var ledge_x := ground.get_ledge_x(right_side)
			var anchor_x := (ledge_x + GameBalance.LEDGE_HANG_OFFSET) if right_side else (ledge_x - GameBalance.LEDGE_HANG_OFFSET)
			var anchor_y := global_position.y - (_get_head_y() - top_y)
			_hang_position = Vector3(
				anchor_x+_hanging_anim_offset.x, 
				anchor_y+_hanging_anim_offset.y, 
				global_position.z+_hanging_anim_offset.z )
			_target_velocity = Vector3.ZERO
			return

func _holding_onto_the_ledge() -> bool:
	return _hanging_ledge != null

func _ledge_grab_anim(delta) -> void:
	_pivot.position.y = -0.3
	_animation_player.play("hold_platform")

# Funciones | Plataformas de un solo sentido
func _get_floor_one_way() -> OneWayPlatform:
	'''
	Buscar en las colisiones del ultimo move_and_slide si topamos con alguna OneWayPlatform.
	Devuelve la primera que encuentre, o null si no hubo ninguna.
	'''
	for i in range(get_slide_collision_count()):
		var collision := get_slide_collision(i)
		var collider := collision.get_collider()
		if collider is OneWayPlatform:
			return collider as OneWayPlatform
	return null

func _one_way_platforms(delta: float, ignore: bool, on_floor: bool) -> void:
	'''
	Maneja las plataformas de un solo sentido, estilo Smash Bros: se atraviesan de abajo pa arriba,
	pero solidas al caer encima. Con tap de abajo estando parado en una, te dejas caer a proposito.
	'''
	# Plataforma de un solo sentido en la que estamos parados ahorita, si hay.
	var floor_one_way := _get_floor_one_way() if on_floor else null

	# Arrancar caida voluntaria si se hace tap de abajo estando parado sobre una plataforma de un solo sentido.
	if ignore and floor_one_way != null:
		_drop_through_count = GameBalance.DROP_THROUGH_TIME
		# Empujoncito hacia abajo pa despegarse y que no se re-enganche por el snap del piso.
		_target_velocity.y = min(_target_velocity.y, -1.0)

	# Temporizador de la caida voluntaria.
	if _drop_through_count > 0.0:
		_drop_through_count = max(_drop_through_count - delta, 0.0)

	# Coyote time: si nos salimos de la orilla caminando, la plataforma sigue solida un ratito,
	# pa que si regresamos de volada no nos caigamos como si nada.
	if _drop_through_count > 0.0:
		# Si se esta cayendo a proposito, cancelar el coyote, si no la plataforma se queda solida y el tap no sirve.
		_one_way_coyote_count = 0.0
	elif floor_one_way != null:
		_last_floor_one_way = floor_one_way
		_one_way_coyote_count = GameBalance.ONE_WAY_COYOTE_TIME
	else:
		_one_way_coyote_count = max(_one_way_coyote_count - delta, 0.0)

	var feet_position := _get_feet_position()

	# Recorrer todas las plataformas de un solo sentido y decidir si atravesarlas o no.
	for platform in get_tree().get_nodes_in_group(Platform.GROUP_NAME):
		var one_way := platform as OneWayPlatform
		if one_way == null or not is_instance_valid(one_way):
			continue

		# En coyote time nomas pa la plataforma en la que estabamos parados, no pa todas.
		var in_coyote := one_way == _last_floor_one_way and _one_way_coyote_count > 0.0
		var should_ignore := _drop_through_count > 0.0 \
			or _target_velocity.y > 0.0 \
			or (not one_way.is_above_surface(feet_position, GameBalance.ONE_WAY_MARGIN) and not in_coyote)

		# Solo llamar add/remove cuando el estado cambia de verdad, pa no hacerlo de a gratis cada frame.
		if _one_way_ignored.get(one_way, false) != should_ignore:
			if should_ignore:
				add_collision_exception_with(one_way)
			else:
				remove_collision_exception_with(one_way)
			_one_way_ignored[one_way] = should_ignore

	# Limpiar del cache las plataformas que ya no sean validas.
	for cached_platform in _one_way_ignored.keys():
		if not is_instance_valid(cached_platform):
			_one_way_ignored.erase(cached_platform)

	# Limpiar tambien la referencia de la ultima plataforma pisada, si ya no es valida.
	if _last_floor_one_way != null and not is_instance_valid(_last_floor_one_way):
		_last_floor_one_way = null
		_one_way_coyote_count = 0.0

# Funciones | Mover
func _is_direction_buffer() -> bool:
	return _direction_buffer_timer > 0

func _block_inputs() -> bool:
	return grabbed or _hitstun_active() or _knocked_out() or _hard_landing_active()

func _false_inputs() -> void:
	_move_left = false
	_move_right = false
	_move_down = false
	_move_up = false
	_jump = false
	_down_pressed = false
	_up_pressed = false
	_left_pressed = false
	_right_pressed = false

func taking_damage() -> bool:
	return _hitstun_active() or _heavy_hitstun_active()

func _can_down_hard() -> bool:
	return _down_count >= GameBalance.TIMES_PRESSING_DOWN

func _move(delta: float, signals: VerticalForceSignals) -> MoveSignals:
	'''
	Movimientos.
	Retorna señales de movimientos.
	'''
	# Quitar estado de grabbed si recibe daño.
	if taking_damage():
		grabbed = false

	# Variables | Salto y moverse horizontalmente
	var want_jump: bool = false
	var can_jump: bool = false
	if _block_inputs():
		_false_inputs()
	else:
		# Flancos Salto
		want_jump = (_jump or _move_up) # <--- El move up se usara para ataques hacia arriba.
		can_jump = (want_jump and _allow_jump) and not _was_jumping and not _first_frame_on_foot

		# Flancos down, up right, left
		_down_pressed = _move_down and not _was_move_down
		_up_pressed = _move_up and not _was_move_up
		_left_pressed = _move_left and not _was_move_left
		_right_pressed = _move_right and not _was_move_right
	
	_was_jumping = want_jump
	_was_move_down = _move_down
	_was_move_up = _move_up
	_was_move_left = _move_left
	_was_move_right = _move_right

	# Margen de error para flancos de input
	if _is_direction_buffer():
		_direction_buffer_timer -= delta
	else:
		if (_down_pressed or _up_pressed or _left_pressed or _right_pressed):
			_direction_buffer_timer = GameBalance.INPUT_BUFFER_WINDOW
			

	# Variables | Direccion de movimiento horizontal
	# Solo actualizar direccion en el piso.
	_direction = _get_move_direction()

	# En caida | Descender o no mas rapido. Traspasar one way platform o no.
	if _down_pressed: # Contar veces precinando abajo.
		_down_count += 1
	
	if signals.on_floor:
		_fall_acceleration_multiplier = 1
		# Resetear conteo por first frame on floor
		if _last_on_floor == false:
			_down_count = 0
		_last_on_floor = true
	else:
		if _can_down_hard():
			_fall_acceleration_multiplier = 2
		if can_jump:
			_fall_acceleration_multiplier = 1
		_last_on_floor = false
		# Resetear conteo por first frame en el aire.
		if _air_count == delta:
			_down_count = 0
	
	# Reiniciar conteo `can_down_hard`. Establecer ultimo estado de bajada rapida.
	_last_can_down_hard = false
	if _can_down_hard():
		_down_count = 0
		_last_can_down_hard = true
	
	# En el piso
	if signals.on_floor:
		#  No aceptar saltos infinitos.
		_jump_count = 0
		_x_not_zero_value = _last_x_direction # Forzar dirección. Para cuando cae del air de espaldas.
	else:
		if _max_jumps == 1.0:
			_set_jumps_to_max()

	# Cambiador de velocidad segun sea el caso.
	var speed : int = running_speed
	var speed_multiplier := 1.0
	if _walk:
		speed = walking_speed
	if signals.on_floor:
		if _move_down and not _move_up:
			speed = walking_speed
			speed_multiplier = 0.8
	else:
		if _last_x_direction != _direction.x:
			speed_multiplier = 0.8

	# Velocidad horizontal
	var target_speed: float = _direction.x * (speed*speed_multiplier)
	var accel: float = _air_acceleration
	if _hitstun_active():
		accel = _knockback_friction
	elif signals.on_floor:
		if _direction.x == 0.0:
			accel = _ground_friction
		else:
			accel = _ground_acceleration
	_target_velocity.x = move_toward(_target_velocity.x, target_speed, accel*delta)
	
	# Forzar el no saltar porque esta stuneado en el piso.
	# eL _hitsut_active no lo necesita, porque remplaza direcatmente el movimiento: La `func _move`.
	if _heavy_hitstun_active():
		if signals.on_floor:
			can_jump = false 
		else:
			if signals.air_count >= GameBalance.AIR_COUNT_AIR_CONTROL_THRESHOLD:
				pass
			else:
				can_jump = false 

	# Salto | Aplicar salto normal o doble salto segun sea el caso.
	_first_jump_frame = can_jump and _jump_count < _max_jumps
	if _first_jump_frame:
		_target_velocity.y = jump_impulse
		_clean_heavy_hitstun_state() # Cancelar heavy hitstun si es que hay.
		_rising_without_jumping = false
		if signals.air_count > 0:
			_set_jumps_to_max()
		else:
			_jump_count += 1
	
	# Hard landing, lag por caida alta: solo si esta suficiente tiempo en el aire, y la fuerza de aceleración es alta.
	var one_second_fall_force: float = get_aprox_fall_acceleration_per_frame(
			delta, int(Engine.get_frames_per_second() ) )
	var min_heavy_fall_force: float = one_second_fall_force*0.3
	var max_heavy_fall_force: float = one_second_fall_force*0.6
	if (
		signals.on_floor and 
		signals.last_force <= -min_heavy_fall_force and
		signals.last_air_count >= GameBalance.AIR_COUNT_HARD_LANDING_THRESHOLD):
		# Porcentaje de cercania de la fuerza de aceleración, entre lo la fuerza alta minima, y máxima.
		var weight :float = clampf( 
			inverse_lerp(
				min_heavy_fall_force, max_heavy_fall_force, signals.last_force*-1),
			0.0, 1.0 )
		# Entre `0-1`. Si es cero lo min, si es 1 lo max.
		_hard_landing_time = lerpf(
			GameBalance.HARD_LANDING_MIN_DURATION, 
			GameBalance.HARD_LANDING_MAX_DURATION, weight)
		print( 
			"Weight %s, Last force %s, Hard landing time %s" %[weight, signals.last_force, _hard_landing_time] )
	
	# Retornar
	return MoveSignals.new(
		_direction, 
		_target_velocity, 
		signals.on_floor
	)

# Funciones | Estados de movimiento
func _get_move_states(signals: MoveSignals) -> MoveStates:
	'''
	Obtener estados de movimiento, basado en las señales de movimiento.
    Sirve para animar, o para otras cosas.
	'''
	var hanging = _holding_onto_the_ledge()

	# Movimiento normal
	var moving = signals.direction.x != 0.0
	
	var jumping: bool = _air_jump_time > 0
	var rising: bool = signals.velocity.y > 0
	if rising:
		jumping = not _rising_without_jumping
	
	var falling = not (jumping or rising) and not signals.on_floor and not hanging

	# En el piso o en el aire
	var neutral := false
	var walking := false
	var running := false
	var neutral_up := false
	var neutral_crouch := false
	var crouch_move := false

	var neutral_air := false
	var air_move := false
	var air_up := false
	var air_down := false
	var air_forward := false
	var air_back := false

	if signals.on_floor:
		# En el piso
		neutral = not moving and (not _move_up and not _move_down)
		neutral_up = not moving and _move_up and not _move_down
		neutral_crouch = not moving and _move_down and not _move_up
		crouch_move = moving and _move_down and not _move_up
		walking = _walk and moving and not crouch_move
		running = moving and not walking and not crouch_move
	
	else:
		# En el aire
		neutral_air = not moving and (not _move_up and not _move_down)
		air_move = moving
		air_up = _move_up and not _move_down
		air_down = _move_down and not _move_up
		air_forward = moving and (signals.direction.x == _last_x_direction)
		air_back = moving and (signals.direction.x != _last_x_direction)

	return MoveStates.new({
		"walking": walking, "moving": moving,
		"jumping": jumping, "rising": rising, "falling": falling,
		
		"neutral": neutral, "neutral_up": neutral_up, 
		"neutral_crouch": neutral_crouch,
		"running": running, "crouch_move": crouch_move,

		"neutral_air": neutral_air,
		"air_move": air_move, "air_up": air_up, "air_down": air_down,
		"air_forward": air_forward, "air_back": air_back, 
		"hanging": hanging
	})
	
func _set_jumps_to_max() -> void:
	_jump_count = _max_jumps

func _move_anim(delta:float, states: MoveStates) -> void:
	'''
	Animaciones
	'''
	# Init tiempo de anim
	if _first_jump_frame:
		_air_jump_time = _air_jump_duration

	# En el piso
	if states.neutral_up:
		_animation_player.play("look_up")
	elif states.neutral_crouch:
		_animation_player.play("crouch")
	elif states.crouch_move:
		_animation_player.play("crouch_walk")
	elif states.neutral:
		_animation_player.play("idle")
	elif states.walking:
		_animation_player.play("walk")
	elif states.running:
		_animation_player.play("run")
	# En el aire
	elif states.jumping:
		# Animacion de salto en el aire.
		if _air_jump_time == _air_jump_duration:
			# Actualizar anim de segundo satlo segun el caso.
			if _jump_count > 1:
				_current_air_jump_anim = "air_jump"
				if states.air_forward:
					_current_air_jump_anim = "air_forward_jump"
				elif states.air_back:
					_current_air_jump_anim = "air_back_jump"
			else:
				_current_air_jump_anim = "neutral_jump"
				if states.moving:
					_current_air_jump_anim = "moving_jump"
		_animation_player.play(_current_air_jump_anim)
		_air_jump_time -= delta
	elif states.rising:
		_animation_player.play("air_rising")
		_air_jump_time = 0
	elif states.falling:
		_animation_player.play("air_fall")
		_air_jump_time = 0
	else:
		_animation_player.play("idle")

func _looking_at_direction(direction: Vector3 ) -> void:
	_pivot.basis = Basis.looking_at(direction)
	_pivot.rotate_x( 0 )

func _set_pivot_direction(signals: MoveSignals) -> void:
	'''
	Cambiar direccion
	- Cuando este en el piso y se mueve a la izquierda o derecha
	- Cuando se agarre de un ledge.
	'''
	if (signals.on_floor and (_move_left or _move_right)) or _holding_onto_the_ledge():
		_looking_at_direction(
			Vector3(_x_not_zero_value, signals.direction.y, signals.direction.z)
		)
		_pivot.rotate_x( 0 )
		_last_x_direction = _x_not_zero_value

# Funciones | Damage recibido
func set_damage(damage: int=0, direction: Vector3 =Vector3.ZERO) -> void:
	if not _immunity_to_damage:
		_set_damage_hp(damage)
		_set_damage_percentage(damage)
		_set_damage_move(damage, direction)


func _set_damage_hp(damage:int):
	hp -= damage
	_last_damage = damage

func _set_damage_percentage(damage:int) -> void:
	_last_damage_percentage = damage*0.01
	damage_percentage += _last_damage_percentage

func _ignore_last_damage() -> void:
	if damage_percentage > 0:
		damage_percentage -= _last_damage_percentage
	if hp < 100:
		hp += _last_damage

func _clean_heavy_hitstun_state():
	# Limpiar estado de hitstun time. Dejarlo todo en cero.
	# Para asegurar no estar en heavy hitsun state eterno.
	_heavy_hitstun_time = 0
	_heavy_hitstun_get_up_time = 0
	_heavy_hitstun_wait_to_get_up = false

func _get_hitstun_time_by_damage_porcentage(damage: int) -> float:
	# Tiempo adicional basado en porcentaje de daño.
	return (damage * damage_percentage)*0.02

func _get_hitstun_time(damage:int) ->float:
	var time :float = GameBalance.BASE_HITSTUN_DURATION + _get_hitstun_time_by_damage_porcentage(damage)
	if time >= GameBalance.MAX_HITSTUN_DURATION:
		time = GameBalance.MAX_HITSTUN_DURATION
	return time

func _set_damage_move(damage:int, direction:Vector3) -> void:
	'''
	Recibir un trancazo

	Establecer movimiento por golpe. 
	Y establecer si el golpe te quito saltos o no.
	'''
	_taking_damage_count = 0
	_knockback_direction = direction
	_hitstun_time = _get_hitstun_time(damage)
	_knockback_decay_time = 0.0

	# Elevandose sin saltar, sino por knockback. (Si es demaciado pequeño el valor ni se elevara, pero esta bien dejarlo así).
	_rising_without_jumping = _knockback_direction.y > 0

	# Heavy hitstun. Cuando entra.
	_clean_heavy_hitstun_state()
	#if damage >= hp*GameBalance.STUN_DAMAGE_THRESHOLD: # Antes usando hp, pero es demaciado, mejor que de igual eso.
	if damage >= 100*GameBalance.STUN_DAMAGE_THRESHOLD:
		# Movimiento stun solo si se hace el porcentaje de daño indicado.
		_heavy_hitstun_time = GameBalance.STUN_DURATION_ON_FLOOR
	
	# No poder saltar. Y cancelar salto
	if not is_on_floor():
		# Al recibir trancasos en el aire, ya no poder saltar.
		# Si bien en realidad simplemente solo se puede poner el maximo de saltos sin este if, porque cuando estas en el piso se reinicia el conteo de saltos. 
		# Lo que pasa que estando en el piso y recibes un golpe que te manda a volar, si deberias poder saltar.
		#_set_jumps_to_max() # Mejor no, demasiado castigo.
		_target_velocity.y = 0 # Cancelar velocidad vertical


func set_thrown_move(damage: int, direction: Vector3) -> void:
	'''
	Movimiento estando arrojado
	'''
	if not _immunity_to_damage:
		_clean_heavy_hitstun_state()
		grabbed = false
		set_damage(damage)
		_knockback_direction = direction
		_hitstun_time = GameBalance.BASE_HITSTUN_DURATION
		_heavy_hitstun_time = GameBalance.STUN_DURATION_ON_FLOOR

func is_immune_to_damage() -> bool:
	'''
	Es para no poder modificar a lo loco inmunidad de damage.
	'''
	return _immunity_to_damage

# Funcioens | Hard landing
func _hard_landing_active() -> bool:
	return _hard_landing_time > 0.0

func _apply_hard_landing(delta: float, signals: VerticalForceSignals) -> void:
	_hard_landing_time -= delta
	if _hard_landing_time <= 0.0 or not signals.on_floor:
		_first_frame_on_foot = true
		_hard_landing_time = 0.0
		_horizontal_move = true # Por si acaso

# Funciones | Hitstun
func _hitstun_active() -> bool:
	return _hitstun_time > 0

func _apply_hitstun(delta: float) -> void:
	_hitstun_time -= delta
	# Tiempo de movimiento de knockback
	if _knockback_decay_time < GameBalance.KNOCKBACK_DECAY_TIME:
		var accel := _normal_damage_power * damage_percentage
		_target_velocity.x += (
			_knockback_direction.x * accel * delta
		)
		_target_velocity.y += (
			_knockback_direction.y * (accel*10) * delta
		)
	_knockback_decay_time += delta
	# Restablecer
	if _hitstun_time <= 0.0:
		_ledge_release_count = 0.0 # Para poder agarrarse
		_pivot.rotation_degrees.x = 0
		_knockback_decay_time = 0.0 # Para reiniciar tiempo de movimiento de knockback
		_horizontal_move = true
		_first_frame_on_floor = true
	
func _hitstun_anim(delta: float, signals: VerticalForceSignals) -> void:
	if (
		signals.air_count < GameBalance.AIR_COUNT_HITSTUN_AIR_ANIM_THRESHOLD or signals.on_floor):
		_damage_degrees = 0
		if _taking_damage_count >= 0.4: # Mucho tiempo en el piso.
			_animation_player.play("knocked_out")
		elif _first_frame_of_damage:
			_animation_player.play("hurt")
	else:
		_animation_player.play("air_hurt")
		_damage_degrees += ((_normal_damage_power*damage_percentage)*8 )*delta
	_pivot.rotation_degrees.x = _damage_degrees

# Funciones | Heavy hitstun
func _heavy_hitstun_active() -> bool:
	return _heavy_hitstun_time > 0 or _heavy_hitstun_wait_to_get_up

func _apply_heavy_hitstun(delta: float, signals: VerticalForceSignals) -> void:
	_horizontal_move = false
	if signals.on_floor:
		_heavy_hitstun_time -= delta
	else:
		# Solo poder reiniciar tiempo de caida, si no esta levantandose.
		if not _heavy_hitstun_wait_to_get_up:
			_heavy_hitstun_time = GameBalance.STUN_DURATION_ON_FLOOR
		# Solo poder moverse si esta medio segundo en el aire.
		if signals.air_count >= GameBalance.AIR_COUNT_AIR_CONTROL_THRESHOLD:
			_horizontal_move = true
	_heavy_hitstun_get_up_move(delta, signals)

func _heavy_hitstun_get_up_move(delta: float, signals: VerticalForceSignals):
	# Animacion inmune de levantarse.
	if _heavy_hitstun_time <= 0:
		# Si no esta en el piso, no esta en espera de animacion de leventarse.
		if signals.on_floor == false:
			_heavy_hitstun_get_up_time = 0.0
		
		# Acrivar inmunidad
		_immunity_to_damage = true
		if (_heavy_hitstun_get_up_time <= 0.0):
			_first_frame_on_foot = true
			_pivot.rotation_degrees.x = 0
			_immunity_to_damage = false
			_ledge_release_count = 0.0 # Para poder agarrarse
			_heavy_hitstun_wait_to_get_up = false
			_horizontal_move = true
		_heavy_hitstun_get_up_time -= delta
	else:
		if signals.on_floor:
			_heavy_hitstun_get_up_time = GameBalance.STUN_GETUP_NEUTRAL_DURATION
			_heavy_hitstun_wait_to_get_up = true
			if _move_left or _move_right:
				_heavy_hitstun_time = 0.0 # Esto solo cancela stun
			
func _heavy_hitstun_anim(delta: float, signals: VerticalForceSignals) -> void:
	if  _heavy_hitstun_time <= 0.0:
		_damage_degrees = 0
		_animation_player.play("idle")
	elif (
		(signals.air_count < GameBalance.AIR_COUNT_HITSTUN_AIR_ANIM_THRESHOLD) or 
		signals.on_floor):
		_damage_degrees = 0
		_animation_player.play("knockdown")
	else:
		_animation_player.play("air_hurt")
		_damage_degrees += ((_normal_damage_power*damage_percentage)*8 )*delta
	_pivot.rotation_degrees.x = _damage_degrees


# Funciones | Knocket out
func _knocked_out():
	return _knockout_time > 0.0

func _apply_knockout(delta: float, signals: VerticalForceSignals) -> void:
	if (
		not signals.on_floor or taking_damage() or grabbed
	):
		_knockout_time = 0.0
	else:
		_knockout_time -= delta
	
# Funciones | Animacion
func _reset_visual_values():
	_pivot.position.y = 0
	_pivot.position.x = 0
	_pivot.position.z = 0
	_pivot.rotation_degrees.z = 0
	_pivot.rotation_degrees.x = 0

# Funciones | Efectos
func immunity_effect(delta: float) -> void:
	if not _immunity_to_damage:
		_immunity_blink_time = 0.0
		_mesh_instance.visible = true
		return
	_immunity_blink_time += delta
	_mesh_instance.visible = fmod(_immunity_blink_time, 0.1) < 0.05 # Pa que parpede

# Funciones mover bodys
func _ensure_safe_z_coord():
	# Asegurar pos Z segura.	
	if global_position.z != _safe_z_coord:
		global_position.z = _safe_z_coord

func _push_bodies_apart(delta: float, states: MoveStates) -> void:
	'''
	Empujar. 
	Por ahora es muy tosco, pero jala. Y se remplaza directamente el position de lo colisionado, por lo que puede dar bugasos.
	
	IMPORTANTE: Hacer un public `set_push_move` con: `_push_active`, y un `_push_move`.
	'''
	for i in range(get_slide_collision_count()):
		var collision := get_slide_collision(i)
		var collider := collision.get_collider()

		if collider == self or not collider is GravityBody3D:
			continue
		
		# Obtener la normal de la colisión (desde dónde viene el golpe)
		if states.moving:
			# Cambiar esto a como dice IMPORTANTE
			var current_speed := walking_speed
			if states.running:
				current_speed = running_speed
			
			# Dirección de empje desde los centros
			var push_dir_x := signf(collider.global_position.x -global_position.x)
			if not is_zero_approx(push_dir_x):
				collider.position.x += push_dir_x * current_speed * delta


# Funciones | Inicializar
func _ready() -> void:
	'''
	Inicializar el character, con sus colorines, materiales etc.
	'''
	super()
	_safe_z_coord = global_position.z

	# Essentail nodes
	# El hijo de Visual es la raiz del .glb importado; su nombre depende del
	# archivo fuente (ej. "standard_character_a_pose"), asi que se toma
	# dinamico en vez de hardcodearlo, y se navega desde ahi.
	_visual = get_node("Visual")
	var model_root: Node3D = _visual.get_child(0)
	_pivot = model_root.get_child(0) # Pivot
	_skeleton3d = _pivot.get_child(0) # Pivot/Skeleton3D
	_mesh_instance = _skeleton3d.get_child(0) # Pivot/Skeleton3D/MeshInstance3D
	_animation_player = model_root.get_node("AnimationPlayer")

	# Direccion
	_pivot.basis = Basis.looking_at(_get_initial_facing())


# Funciones | dependencias del physics process
func _build_frame(delta: float) -> FrameMotionSignals:
	'''
	Agrupa gravity move states.
	'''
	# Las plataformas de un solo sentido se resuelven antes de la gravedad y las colisiones entre bodies.
	_one_way_platforms(
		delta, (_last_can_down_hard and _heavy_hitstun_active() == false), is_on_floor()
	)
	var vertical_force_signals = _vertical_force(delta, _fall_acceleration_multiplier)
	var move_signals = _move(delta, vertical_force_signals)
	var move_states = _get_move_states(move_signals)
	var jump_signals = JumpSignals.new(
		_jump_count, _max_jumps, jump_impulse, fall_acceleration)
	move_states.hanging = _holding_onto_the_ledge() # Update para AI, probablemente no se necesite.
	_set_last_collider(vertical_force_signals)
	return FrameMotionSignals.new({
		"vertical_force_signals": vertical_force_signals,
		"move_signals": move_signals, "move_states": move_states,
		"jump_signals": jump_signals
	})

func _reset_counts_by_impact() -> void:
	'''
	Resetear contadores por impacto. Es para que fighter lo sobrescriba.
	'''
	pass

func _reset_counts_by_move_state(delta: float, move_states: MoveStates) -> void:
	'''
	Resetiar contadores por estado. Es para que fighter lo sobrescriba.
	'''
	pass

func _tick_frame(delta: float, frame: FrameMotionSignals) -> void:
	'''
	Necestia Hook: Ledges, cooldowns, transiciones. Para jalar con fighter.
	'''
	_reset_counts_by_move_state(delta, frame.move_states)
	if taking_damage():
		# Forzar soltarse de ledge. Y bloquiar agarrarse del ledge.
		_release_hanging_ledge()
		_ledge_release_count = GameBalance.LEDGE_RELEASE_TIME
		_reset_counts_by_impact() # Es para que fighter lo sobreescriba
		_hard_landing_time = 0.0 # Cancelar stun por caida alta.
	_ledge_grab(delta, frame.vertical_force_signals, frame.move_signals)
	_set_x_not_zero_value(frame.move_signals.direction)

func _process_stun(delta: float, frame: FrameMotionSignals) -> void:
	'''
	Se hace referencia a stuns normales. NO los que no te dan efectos locos. Como invertirte los inputs o algo asi. Funcion remplazable por fighter.
	- Se puede hacer esto menos HOOK para fighter, haciendo una función con lo que va en medio, y usar solo `if`, no `elif`.
	'''
	_first_frame_on_foot = false
	if _hitstun_active():
		_apply_hitstun(delta)
		return
	if _heavy_hitstun_active():
		_apply_heavy_hitstun(delta, frame.vertical_force_signals)
	if _need_another_middle_stun(delta, frame):
		return
	if _hard_landing_active():
		_apply_hard_landing(delta, frame.vertical_force_signals)
		return

func _process_damage(delta: float, frame: FrameMotionSignals) -> void:
	'''
	Procesar movimientos de daño, stuneos, activar cooldowns, etc.
	'''
	_process_stun(delta, frame)
	if _knocked_out():
		_apply_knockout(delta, frame.vertical_force_signals)
	
	# Contar recibimiento de daño.
	if taking_damage():
		_taking_damage_count += delta


func _not_normal_move_anim(delta: float, frame: FrameMotionSignals) -> bool:
	'''
	Estas tienen que ser animaciones, pero no las de movimiento normal.
	Función sobreescribible, para fighter.
	'''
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
	else:
		not_normal = false
	return not_normal

func _animate(delta: float, frame: FrameMotionSignals) -> void:
	'''
	Animaciones.
	Hook: Extender ramas de anim.
	'''
	_reset_visual_values()
	if _not_normal_move_anim(delta, frame) == false:
		_move_anim(delta, frame.move_states)
	if not (taking_damage()):
		_set_pivot_direction(frame.move_signals)

func _process_effects(delta) -> void:
	immunity_effect(delta)

func _commit_frame(delta, frame) -> void:
	'''
	Procesar todo.
	Push + Velocity + Move and slide + Reset de first frames
	'''
	_push_bodies_apart(delta, frame.move_states)
	velocity = _target_velocity
	move_and_slide()
	_ensure_safe_z_coord()


# Funciones | First frame of event
func _process_first_frame_of_event(delta: float, frame: FrameMotionSignals) -> void:
	'''
	Aqui se determinan algunos first frame (NO TODOS), otros no porque la arquitectura, o la lógica no lo permiten. Pero la intención es que esten todos.

	Pero tener esta func, creo que es buena practica. Así logramos tenerlo un poco mas ordenado.
	'''
	_first_frame_of_damage = _taking_damage_count == delta
	_first_frame_on_floor = (
		frame.vertical_force_signals.last_air_count > 0 and 
		frame.vertical_force_signals.on_floor and
		not taking_damage() )

# Fucniones | Sonido
func _get_step_interval(states: MoveStates) -> float:
	if states.walking: 			return walk_step_interval
	elif states.running: 		return run_step_interval
	elif states.crouch_move: 	return crouch_move_step_interval
	else:						return 0.0

func _movement_sounds(delta: float, frame: FrameMotionSignals) -> void:
	var stepping: bool = (
			frame.move_states.walking or frame.move_states.running or 
			frame.move_states.crouch_move)
	var sound_name: String = ""
	
	# on floor movimiento horizontal
	if not stepping:
		_step_time = 0.0
		_was_stepping = false
	else:
		if not _was_stepping:
			_was_stepping = true
			_step_time = 0.0
		_step_time -= delta
		if _step_time <= 0.0:
			_step_time = _get_step_interval(frame.move_states)
			if _step_time > 0:
				_audio_stream_player.stream = stream_step
				sound_name = ("Sonido de paso. Intervalo de %s" %_step_time)

	# caida en el piso
	if _first_frame_on_floor:
		_audio_stream_player.stream = stream_land
		sound_name = "Sonido caida en piso"
	
	# salto
	if _first_jump_frame:
		_audio_stream_player.stream = stream_jump
		sound_name = "Sonido de salto"
	
	# primer frame de hitstun
	if _first_frame_of_damage:
		_audio_stream_player.stream = stream_hit
		sound_name = "Sonido de hit"
	
	# Reproducir
	if not sound_name == "":
		print(sound_name)
		_audio_stream_player.play()

func _process_sound(delta:float, frame: FrameMotionSignals) -> void:
	'''
	- first frame on floor, solo se usa cuando no se esta recibiendo daño (porque repite mucho el sonido en mini saltos imperseptibles).
	- stepping: Solo cuando se esta en el piso moviendose.
	'''
	_movement_sounds(delta, frame)
	_attack_sounds(delta, frame)

# Funciones | Remplazables | Hooks
func _process_action(delta: float, frame: FrameMotionSignals) -> void:
	'''
	Acciones especiales. Esta func la sobrescribira fighter.
	'''
	pass

func _cancel_action(frame: FrameMotionSignals) -> void:
	'''
	Cancelar Acciones especiales. Esta func la sobrescribira fighter.
	'''
	pass

func _process_visual(frame: FrameMotionSignals) -> void:
	'''
	Renderiza componentes visuales, dependiendo de inputs, contadores, si tiene agarrado un item, etc. Por defecto no hace nada. Lo remplazara fighter.
	'''
	pass

func _attack_sounds(delta: float, frame: FrameMotionSignals) -> void:
	# Función remplazable para Fighter/PowerFighter
	return

func _need_another_middle_stun(delta: float, frame: FrameMotionSignals) -> bool:
	# Hook para `Fighter`, se usa en `process_stun`
	return false
	
func _clean_first_frame_of_event() -> void:
	# Remplazable para `Fighter`, se usa en `process_frist_frame_of_event`.
	_first_frame_on_foot = false
	_first_frame_of_damage = false
	_first_jump_frame = false
	_first_frame_on_floor = false

# Controller | Functions
func _collect_controller_input(delta: float, frame: FrameMotionSignals) -> void:
	var input :MoveInput = _controller.get_input(delta, frame)
	_move_left = input.move_left
	_move_right = input.move_right
	_move_up = input.move_up
	_move_down = input.move_down
	_walk = input.walk
	_jump = input.jump

func _process_controller(delta: float, frame: FrameMotionSignals) -> void:
	if _controller is PersonController3D:
		_collect_controller_input(delta, frame)

# Funciones | Procesar
func _physics_process(delta: float) -> void:
	'''
	Funcion de procesamiento de fisicas.
    Este puede ser remplazado segun se necesite.
	'''
	_process_controller(delta, _last_frame)
	
	# Normal move
	var frame = _build_frame(delta)
	_tick_frame(delta, frame)

	# Action move | Por defecto no hace nada
	_process_action(delta, frame)

	# Damage move
	_process_damage(delta, frame)

	# Cancel action | Por defecto no hace nada
	_cancel_action(frame)

	# Visual | Por defecto no hace nada
	_process_visual(frame)

	# Animation
	_animate(delta, frame)

	# First frame of events
	_process_first_frame_of_event(delta, frame)

	# Effects
	_process_effects(delta)

	# Sound
	_process_sound(delta, frame)

	# Cometer cambios.
	_commit_frame(delta, frame)

	# Para la AI (Al ultimo por si alguna func se le ocurre remplazar cosas del `frame` construido)
	_last_frame = frame


# Configuración publica
func set_momentum(
	ground_acceleration: float, ground_friction: float, air_acceleration: float,
	knockback_friction: float) -> void:
	_ground_acceleration = ground_acceleration
	_air_acceleration = air_acceleration
	_ground_friction = ground_friction
	_knockback_friction = knockback_friction

func set_duration_of_anims(air_jump_duration: float) -> void:
	_air_jump_duration = air_jump_duration

func set_anim_offset(hanging_anim_offset: Vector3) -> void:
	_hanging_anim_offset = hanging_anim_offset
