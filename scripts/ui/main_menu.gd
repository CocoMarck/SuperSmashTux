class_name MainMenu
extends CanvasLayer

# Menú principal: Start abre la selección de personaje y Controls el menú de controles.

# Constantes
const CHARACTER_MENU_SCENE := "res://ui/character_menu.tscn"
const CONTROLS_MENU_SCENE := "res://ui/controls_menu.tscn"

# Constantes DEBUG. No deben estar aquí, pero por debug lo están.
const LEVEL_SCENE := "res://scenes/levels/map1.tscn"
const FIGHT_HUD_SCENE := "res://ui/fight_hud.tscn"

# Propiedades privadas | Nodos
@onready var _start_button: Button = %ButtonStart
@onready var _controls_button: Button = %ButtonControls

# Funciones | Callbacks
func _ready() -> void:
	#_start_button.pressed.connect( _start_debug_match ) # Debug
	_start_button.pressed.connect(_open_scene.bind(CHARACTER_MENU_SCENE))
	_controls_button.pressed.connect(_open_scene.bind(CONTROLS_MENU_SCENE))

# Funciones
func _open_scene(scene_path: String) -> void:
	get_tree().change_scene_to_file(scene_path)

func _start_debug_match() -> void:
	# Para probar el juego de manera rápida
	var lives: int = 2

	# Instanciar
	var level: GameManager = load(LEVEL_SCENE).instantiate()
	
	# Configurar
	level.fight_sign_seconds = 0.0
	level.set_time_limit(0)
	level.set_countdown_seconds(0)

	# Agregar hud
	var fight_hud: FightHud = load(FIGHT_HUD_SCENE).instantiate()
	level.set_hud( fight_hud )

	# Agregar información de peleadores
	var data_p1 : PersonData = PersonData.new()
	data_p1.lives = lives
	data_p1.type = GlobalUtils.PersonType.POWER_FIGHTER
	data_p1.config_id = "tux"
	data_p1.control = GlobalUtils.ControlType.PLAYER
	data_p1.player_id = GlobalUtils.PlayerId.PLAYER_1
	level.person_slots.set_slot(2, data_p1)
	
	var data_p2 : PersonData = PersonData.new()
	data_p2.lives = lives
	data_p2.type = GlobalUtils.PersonType.POWER_FIGHTER
	data_p2.config_id = CharacterRegistry.STANDARD_ID
	data_p2.control = GlobalUtils.ControlType.PLAYER
	data_p2.player_id = GlobalUtils.PlayerId.PLAYER_2
	level.person_slots.set_slot(3, data_p2)

	var data_p3 : PersonData = PersonData.new()
	data_p3.type = GlobalUtils.PersonType.POWER_FIGHTER
	data_p3.lives = lives
	data_p3.config_id = "tux"
	data_p3.control = GlobalUtils.ControlType.NPC
	data_p3.npc_id = GlobalUtils.NPCId.NPC_1
	#level.person_slots.set_slot(0, data_p3)

	get_tree().change_scene_to_node(level)
