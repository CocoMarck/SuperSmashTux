class_name PersonConfigurer

# Constantes prefab
# Este es el standard prefab. Es la base/dummy. Sin cfg, ni build especial, por diseño. No "arreglar" cargando un `cfg` o algo asi. Los cambios finales del moveset van en code.
const POWER_FIGHTER_PREFAB = preload("res://prefabs/standard_power_fighter.tscn")

# Funciones
static func create( 
	config_id: StringName, 
	person_type: GlobalUtils.PersonType, control_type: GlobalUtils.ControlType ) -> Person:

	# Preparar instancia
	var prefab: PowerFighter = POWER_FIGHTER_PREFAB.instantiate()
	var person_config: PersonConfig
	var fighter_config: FighterConfig
	var power_fighter_config: PowerFighterConfig

	# Obtener configs
	var has_person_config: bool = CharacterRegistry.has_person_config(config_id)
	var has_fighter_config: bool = CharacterRegistry.has_fighter_config(config_id)
	var has_power_fighter_config: bool = CharacterRegistry.has_power_fighter_config(config_id)
	
	# Establecer configs
	if has_person_config:
		person_config = CharacterRegistry.load_person_config(
			CharacterRegistry.person_config_path(config_id) )
	if has_fighter_config:
		fighter_config = CharacterRegistry.load_fighter_config(
			CharacterRegistry.fighter_config_path(config_id) )
	if has_power_fighter_config:
		power_fighter_config = CharacterRegistry.load_power_fighter_config(
			CharacterRegistry.power_fighter_config_path(config_id) )
	
	# Construir instancia solo si existe person. `<id>.person.cfg` es el requisito mínimo para un nuevo personaje.
	if has_person_config:
		_build_instance(prefab, person_config)
		
	# Construir tipo de peleador
	if person_type == GlobalUtils.PersonType.PERSON:
		# Eliminar el escudo ya que no necesita esa madre.
		_power_fighter_prefab_to_person(prefab)
	elif person_type == GlobalUtils.PersonType.FIGHTER:
		prefab.set_script(Fighter)
	# Da igual el prefab es power fighter
	#elif person_type == GlobalUtils.PersonType.POWER_FIGHTER: pass
	
	# Establecer configuración al personaje
	if has_person_config:
		_apply_person_config(prefab, person_config)
	if has_fighter_config and (prefab is Fighter):
		_apply_fighter_config(prefab, fighter_config)
	if has_power_fighter_config and (prefab is PowerFighter):
		_apply_power_fighter_config(prefab, power_fighter_config)

	# Establecer tipo de control
	match control_type:
		GlobalUtils.ControlType.PLAYER:
			prefab.controller = PlayerController.new()
		GlobalUtils.ControlType.NPC:
			prefab.controller = NpcController.new()
		GlobalUtils.ControlType.NONE:
			pass
	
	return prefab
	

# Construir instancia
static func _power_fighter_prefab_to_person(prefab: PowerFighter) -> void:
	var visual: Node3D = prefab.get_node("Visual")
	var shield: MeshInstance3D = visual.get_node("ShieldMeshInstance3D")
	shield.queue_free()
	prefab.set_script(Person)

static func _build_instance(node3d: Node3D, config: PersonConfig) -> void:
	var visual = node3d.get_child(0)
	var asset = visual.get_child(0)

	var loaded_model = load(config.model)
	var new_asset = loaded_model.instantiate()
	var pivot = new_asset.get_child(0)
	var skeleton = pivot.get_child(0)
	var mesh = skeleton.get_child(0) 
	mesh.position = config.position_offset

	visual.add_child(new_asset)
	visual.move_child(new_asset, 0)

	visual.remove_child(asset)
	asset.queue_free()

# Aplicar configuración
static func _apply_person_config(
	person: Person, person_config: PersonConfig) -> void:
	'''
	Movimiento e identidad desde `<id>.person.cfg`. Aplica a cualquier personaje.
	'''
	person.id = person_config.id
	
	# Person config
	person.fall_acceleration = person_config.fall_acceleration
	person.set_duration_of_anims(person_config.air_jump_duration)
	person.set_momentum(
		person_config.ground_acceleration, person_config.ground_friction, 
		person_config.air_acceleration, person_config.knockback_friction)
	# ^
	# | ground_acceleration, ground_friction, air_acceleration, knockback_friction
	person.set_anim_offset(person_config.hanging_anim_offset)

	person.jump_impulse = person_config.jump_impulse
	person.walking_speed = person_config.walking_speed
	person.running_speed = person_config.running_speed
	person.walk_step_interval = person_config.walk_step_interval
	person.run_step_interval = person_config.run_step_interval
	person.crouch_move_step_interval = person_config.crouch_move_step_interval

static func _apply_fighter_config(
	fighter: Fighter, fighter_config: FighterConfig) -> void:
	'''
	Aca se podria validar cada ataque (por motivos debug, o protejer el juego), pero creo que es mejor crash si esta mal el `FightMove`.
	'''
	# Fight moves
	fighter.fight_moves_with_simple_sound = fighter_config.fight_moves_with_simple_sound
	fighter.fight_moves_with_hitspawn_sound = fighter_config.fight_moves_with_hitspawn_sound
	
	# Attacks
	fighter.attacks = fighter_config.attacks

static func _apply_power_fighter_config(
	power_fighter: PowerFighter, power_fighter_config: PowerFighterConfig) -> void:
	'''
	'''
	power_fighter.power_attacks = power_fighter_config.power_attacks
