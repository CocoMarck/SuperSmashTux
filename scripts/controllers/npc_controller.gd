class_name NpcController
extends PersonController3D

'''
No player controller. El parent de controller, debe ser un `Person`.

# Recovery
- Cuando el NPC detecta esta en el aire y detecta una plataforma cercana, intentara llegar a ella.

- Objetos. Detectar posiciones, primeramente el x y z base, Pero tambien el de la otra punta, el x y z, mas las dimensiones del objeto. Así se contempla de mejor manera la realidad de las posiciones disponibles.
'''

# NPC Enums
enum NPCIntention { # Intención de NPC
	IDLE, RUN, WALK, CROUCH, TURBO_JUMP, SINGLE_JUMP, DOUBLE_JUMP
}

# Identificación del NPC, en orden de aparición (NPC_1, NPC_2...). Para etiquetas y debug.
@export var npc_id: GlobalUtils.NPCId

# NPC
var _try_recovery = false
var _npc_horizontal_move = true
var _pin_left = false
var _pin_right = false
var _pin_down = false
var _pin_walk = false

# Rango de vista del NPC.
# Debug: muestra/oculta la caja verde del área de detección.
@export var show_detection_area : bool = true:
	set(value):
		show_detection_area = value
		if _detection_mesh:
			_detection_mesh.visible = value

var _detection_mesh : MeshInstance3D
var _detection_area : Area3D
var _detection_counter : float = 0
var _detection_interval: float = 0.1

# Detección de objetos
var _detected_platforms : Array[Platform] = []
var _detected_persons : Array[Person] = []

# Timer cambio de dirección horizontal aleatoria.
var _invert_horizontal_direction_intervals : Array[float] = [8.0, 4.0, 5.0]
var _count_invert_horizontal_direction : float = 0.0

# Timer cambio de velocidad aleatoria.
var _change_speed_intervals: Array[float] = [5.0, 4.0, 3.0]
var _count_change_speed : float = 0.0
var _speeds : Array[NPCIntention] = [
	NPCIntention.IDLE, NPCIntention.RUN, NPCIntention.WALK, NPCIntention.CROUCH]

# Timer saltos aleatoreos
var _jump_intervals : Array[float] = [8.0, 5.5, 4.2]

# Saltos interminables
var _turbo_jump: bool = false
var _count_jump_frames: int = 0

# Getter privado | El papa de controller, debe ser objeto tipo `Person`.
var _person: Person:
	get:
		return self.get_parent()

# Funciones | Detección de objetos
func _check_nearby_objects(delta: float) -> void:
	# Solo checar si esta en el intervalo
	_detection_counter += delta
	if _detection_counter < _detection_interval:
		return
	_detection_counter = 0
	
	# Obtener bodies
	var bodies := _detection_area.get_overlapping_bodies()

	# Agregar lo que se detecte
	_detected_platforms.clear()
	_detected_persons.clear()
	for body in bodies:
		#print("Detectado: ", body.name)
		if (
			is_instance_valid(body) and (body is Platform) ):
			_detected_platforms.append(body)
		if (
			is_instance_valid(body) and (body is Person) ):
			_detected_persons.append(body)

# Funciones | Normalizar datos | AABB
func _get_nodes_aabbs(nodes: Array[Node3D]) -> Array[AABB]:
	'''
	Obtener AABB's, tienen que tener el método `get_aabb_global`. Porque cada nodo tiene una forma especificas de obtenerlo.
	'''
	var aabbs: Array[AABB] = []
	for node in nodes:
		if node == self.get_parent():
			continue
		if node.has_method("get_aabb_global"):
			aabbs.append( node.get_aabb_global() )
	return aabbs

func _get_aabb_positions(aabb: AABB) -> Array[Vector3]:
	var positions: Array[Vector3] = []
	var center: Vector3 = aabb.get_center()
	positions.append_array([
		center,
		
	
		Vector3(aabb.position.x, center.y, center.z), # left
		Vector3(aabb.end.x, center.y, center.z), # right

		Vector3(center.x, aabb.end.y, center.z), # top
		Vector3(center.x, aabb.position.y, center.z), # bottom

		Vector3(aabb.position.x, aabb.end.y, center.z), # top left
		Vector3(aabb.end.x, aabb.end.y, center.z), # top right
		
		Vector3(aabb.position.x, aabb.position.y, center.z), # bottom left
		Vector3(aabb.end.x, aabb.position.y, center.z), # bottom right
	])
	return positions

# Funciones | Normalizar datos | Vector3
func _get_nodes_positions(nodes: Array[Node3D]) -> Array[Vector3]:
	'''
	Obtener posiciones de nodos. Solo si no son el propio nodo del Papa, que seria el NPC.
	'''
	var positions :Array[Vector3] = []
	for obj in nodes:
		if obj == self.get_parent():
			continue
		positions.append(obj.global_position)
	return positions

func _get_position_average_difference(position1: Vector3, position2: Vector3) -> float:
	'''Obtener diferencia entre dos posiciones'''
	# Saber cual es la pos max, y cual es la min
	var max_position :Vector3 = Vector3(
		max(position1.x, position2.x), max(position1.y, position2.y), max(position1.z, position2.z) )
	var min_position :Vector3 = Vector3(
		min(position1.x, position2.x), min(position1.y, position2.y), min(position1.z, position2.z) )
	
	# Obtener diferencia promedio. Si no hay diferencia, retornar cero, para no dividir cero.
	var x_difference :float = max_position.x - min_position.x
	var y_difference :float = max_position.y - min_position.y
	var z_difference :float = max_position.z - min_position.z
	var addition :float = (x_difference + y_difference + z_difference)
	if addition <= 0.0:
		return 0.0
	return (addition) / 3

func _get_nearest_position(positions: Array[Vector3]) -> Vector3:
	'''
	Determina con el global position, la diferencia promedio entre varias posiciones. Y retorna la posición mas cercana.
	'''
	# Sin posiciones, retornar la propia, así la dirección resultante es cero.
	# Evita que min() de un array vacío retorne null y truene al asignarlo a float.
	if positions.is_empty():
		return global_position

	# Obtener diferencias
	var average_differences :Array[float] = []
	for position in positions:
		var difference :float = _get_position_average_difference(global_position, position)
		average_differences.append(difference)
	
	var index_nearest_position: int = 0
	var min_difference :float = average_differences.min()
	for index in range(0, average_differences.size()):
		if average_differences[index] == min_difference:
			index_nearest_position = index
			break
	
	# Retornar la posición mas cercana
	return positions[index_nearest_position]

func _get_very_close_position(positions: Array[Vector3], close_difference: float=0.5) -> Vector3:
	'''
	Obtiene una posición si esta muy cercana, y la retorna, de lo contrario un Vector3.ZERO.
	'''
	# Obtener diferencias
	var average_differences :Array[float] = []
	for position in positions:
		var difference :float = _get_position_average_difference(global_position, position)
		average_differences.append(difference)
	
	var index_nearest_position: int = 0
	var min_difference :float = 0.0
	if average_differences.size() != 0:
		min_difference = average_differences.min()
	for index in range(0, average_differences.size()):
		if average_differences[index] == min_difference:
			index_nearest_position = index
			break
	
	# Posición mas cercana
	if (min_difference <= close_difference) and (min_difference > 0.0):
		return positions[index_nearest_position]
	else:
		return Vector3.ZERO

# Funciones | Detección por tipo de objeto | Platfrom
func _get_platfrom_recovery_target(platform: Platform) -> Vector3:
	var aabb: AABB = platform.get_aabb_global()
	var margin: float = minf(0.35, aabb.size.x * 0.5)
	return Vector3(
		clampf(global_position.x, aabb.position.x + margin, aabb.end.x - margin),
		aabb.end.y, global_position.z)

func _get_nearest_platform_position() -> Vector3:
	'''
	Obtener la posición de la plataforma mas cercana.
	'''
	var best_target: Vector3 = global_position
	var best_distance: float = INF
	for platform: Platform in _detected_platforms:
		var target: Vector3 = _get_platfrom_recovery_target(platform)
		var delta: Vector3 = target -global_position
		var distance: float = Vector2(delta.x, delta.y).length_squared()
		if distance < best_distance:
			best_distance = distance
			best_target = target
	return best_target

# Funciones | Normalizar datos | Person
func _get_nearest_person_position() -> Vector3:
	'''
	Obtener la posición del Person/Fighter/PowerFighter con la diferencia positiva mas baja, con respecto al NPC.
	'''
	var nodes : Array[Node3D] = []
	for node in _detected_persons:
		nodes.append( node as Node3D )
	var positions :Array[Vector3] = _get_nodes_positions(nodes)

	# Obtener la diferencia positiva mas baja
	return _get_nearest_position(positions)

func _get_very_close_person_position() -> Vector3:
	'''
	Obtiene la pos de un person muy cercano, de lo contrario nada.
	'''
	var nodes : Array[Node3D] = []
	for node in _detected_persons:
		nodes.append( node as Node3D )
	var positions :Array[Vector3] = _get_nodes_positions(nodes)

	return _get_very_close_position(positions, 0.4)

# Otros, sin categoria por ahora.
func _directional_orientation_relative_to_oneself(target_position: Vector3) -> Vector3:
	'''
	Dirección de posición, relativa a la posición del NPC.
	'''
	var direction :Vector3 = Vector3.ZERO
	if global_position.x > target_position.x:
		direction.x = -1.0
	elif global_position.x < target_position.x:
		direction.x = 1.0
	if global_position.y > target_position.y:
		direction.y = -1.0
	elif global_position.y < target_position.y:
		direction.y = 1.0
	return direction

# Funciones | Cambios aleatoreos, para que no sea predecible
func _get_random_directional_interval() -> float:
	return _invert_horizontal_direction_intervals[
		randi() %_invert_horizontal_direction_intervals.size() ]

func _get_random_speed_interval() -> float:
	return _change_speed_intervals[ randi() %_change_speed_intervals.size() ]

func _get_random_speed_state() -> NPCIntention:
	return _speeds[ randi() %_speeds.size() ]

# Funciones movimiento AI
func _invert_horizontal_move():
	if _pin_left:
		_pin_right = true
		_pin_left = false
	elif _pin_right:
		_pin_left = true
		_pin_right = false

func _random_horizontal_move(delta: float):
	# Movimiento horizontal aleatoreo
	if not _pin_right and not _pin_left:	
		# Para evitar que se deje de mover jajaj.
		var true_false :Array[bool] = [true, false]
		if true_false[ randi() %true_false.size() ]:
			_pin_left = true
		else:
			_pin_right = true
	if _count_invert_horizontal_direction >= _get_random_directional_interval():
		_count_invert_horizontal_direction = 0.0
		_invert_horizontal_move()
				
	_count_invert_horizontal_direction += delta

func _random_speed_move(delta: float):
	if _count_change_speed >= _get_random_speed_interval():
		_count_change_speed = 0.0
		var state :NPCIntention = _get_random_speed_state()
		_npc_horizontal_move = true
		_pin_down = false
		_pin_walk = false
		match state:
			NPCIntention.IDLE:
				_npc_horizontal_move = false
			NPCIntention.RUN:
				_pin_walk = false
			NPCIntention.WALK:
				_pin_walk = true
			NPCIntention.CROUCH:
				_pin_down = true
	_count_change_speed += delta

func _calcule_max_jump_height_frames(fall_acceleration: float, impulse: float) -> int:
	'''
	> Basado en funcionamiento de GravityBody3D

	Cada que esta en el aire, se acumula el fall aceleración, imitando la gravedad. Si no esta en el aire no se acumula. 

	Por lo que se debe determinar hasta cuando se alcanza la altura maxima de un salto dependiendo de la fuerza de gravedad, y el impulso.

	Es un aproximado de, porque no recive delta, ya que delta depende de que el calculo, se haga en tiempo de juego, y así no sirve.
	
	Se espera que el fall acceleration, no sea mayor que impulse, o si no no jala. Se espera algo asi de paremetros: 0.4, 10.

	De hecho es hasta realista, porque ni el jugador sabe el tiempo exacto para saltar.
	'''
	var frames :int = 0
	var vertical_force: float = -impulse
	var is_zero :bool = vertical_force < fall_acceleration
	while is_zero:
		vertical_force += fall_acceleration
		is_zero = vertical_force < fall_acceleration
		frames += 1
	return frames

# Funciones remplazadas
func get_input(delta: float, frame: FrameMotionSignals) -> MoveInput:
	reset_input()
	_turbo_jump = false

	# Detectar objetos mas que entraron al area y trabajar con ello.
	_check_nearby_objects(delta)

	# Validar que existan datos para el NPC
	if frame == null:
		return _input

	# Mover NPC
	if (
		(not frame.vertical_force_signals.on_floor or frame.move_states.hanging) and
		not _try_recovery):
		_try_recovery = true
	if (
		_try_recovery and frame.vertical_force_signals.on_floor and
		not frame.move_states.hanging):
		_try_recovery = false

	if (
		(_try_recovery and _detected_platforms.size() > 0) or 
		frame.move_states.hanging):
		var nearest_platform_position: Vector3 = _get_nearest_platform_position()
		var direction: Vector3 = _directional_orientation_relative_to_oneself(
			nearest_platform_position)
		if direction.x == 1.0:
			_pin_left = false
			_pin_right = true
		elif direction.x == -1.0:
			_pin_left = true
			_pin_right = false
		if direction.y == 1.0 or frame.move_states.hanging:
			_input.jump = true # Asegurar salto primerizo
			_turbo_jump = true
		#print("Posición de plataforma mas cercana: ", nearest_platform_position)
		#print("Orientación a plataforma mas cercana: ", direction)
	
	# Voltear usando AABB cuando este cerca de la orilla.
	if frame.vertical_force_signals.on_floor:
		var collider: Object = _person.last_collider
		if collider is Platform:
			# Es plataforma, determinar con su aabb si esta cerca de la derecha, o de le izquierd, gg. Dependiendo si esta corriendo, caminando (su vel horizontal), meterle un tipo de offset.
			var aabb: AABB = collider.get_aabb_global()
			var position: Vector3 = global_position
			if position.x >= aabb.end.x-1.0 and _pin_right:
				_invert_horizontal_move()
			if position.x <= aabb.position.x+1.0 and _pin_left:
				_invert_horizontal_move()
	
	# Cambio de direccion y velocidad aleatorio.
	if not _try_recovery:
		_random_horizontal_move(delta)
		_random_speed_move(delta)
	
	# Ataque si esta muy cerca algun Person.
	if _detected_persons.size() != 0 and not _try_recovery:
		if _get_very_close_person_position() != Vector3.ZERO:
			# Forzar estar paradito
			_pin_left = false
			_pin_right = false
			# Atacar
			_input.attack = true
	
	# Commit movimiento horizonal
	if _npc_horizontal_move or _try_recovery:
		# Mover, ya sea izq o der. No ambos.
		if not (_pin_left and _pin_right):
			_input.move_left = _pin_left
			_input.move_right = _pin_right

	# Commit movimiento vertical
	if _turbo_jump:
		# Salto en el piso.
		if frame.vertical_force_signals.on_floor or frame.move_states.hanging:#and frame.jump_signals.count == 0:
			_input.jump = true
			_count_jump_frames = 0
		# Los demas saltos
		var reached_max_jumps :bool = frame.jump_signals.count >= frame.jump_signals.max
		if _input.jump == false or reached_max_jumps:
			var frames :int = _calcule_max_jump_height_frames(frame.jump_signals.fall_acceleration*delta, frame.jump_signals.impulse)
			#var short_time_in_the_air :bool = frame.vertical_force_signals.air_count <= delta
			#print(frames)
			if (_count_jump_frames >= frames):
				if reached_max_jumps:
					_input.move_up = true
					_input.power_attack = true
					_count_jump_frames = 0
				else:
					_input.jump = true
					_count_jump_frames = 0
		# Contar frames de salto. Solo en el aire.
		_count_jump_frames += 1
	else:
		_count_jump_frames = 0 # Reset de conteo de saltos en el aire
	_input.move_down = _pin_down and not _try_recovery # Pioridad a recovery

	# Commit velocidad
	if not _try_recovery:
		if _pin_walk:
			_input.walk = true
	
	return _input

# Inicializar area de detección/vista de NPC
func _ready():
	super()
	
	_random_horizontal_move(0.0)

	# Instanciar Detection area
	_detection_area = Area3D.new()
	_detection_area.name = "DetectionArea"
	add_child(_detection_area)

	# Detection area | collision shape
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(16.0, 9.0, 0.5)

	collision.shape = box
	_detection_area.add_child(collision)

	# Detection area | Lo visible
	var mesh_instance := MeshInstance3D.new()

	var mesh := BoxMesh.new()
	mesh.size = box.size

	mesh_instance.mesh = mesh
	mesh_instance.visible = show_detection_area
	_detection_mesh = mesh_instance
	_detection_area.add_child(mesh_instance)

	# Detection area | Material
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.5, 1.0, 0.5, 0.05)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	mesh_instance.material_override = material
