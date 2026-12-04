# Archivo de constantes, enumeraciones y utilidades estaticas globales del proyecto.
class_name GlobalUtils

# Enumeración de tipos de personaje que un SpawnPoint puede generar.
enum ControlType { PLAYER, NPC, NONE }
enum PersonType { PERSON, FIGHTER, POWER_FIGHTER }

# Enumeración de IDs posibles de jugadores.
enum PlayerId { PLAYER_1, PLAYER_2 }

# Enumeración de IDs posibles de NPCs.
enum NPCId { NPC_1, NPC_2, NPC_3, NPC_4 }

# Mapa de input de cada jugador, usado por Player para resolver sus controles segun su ID. Se construye una sola vez al cargar el script.
static var PLAYER_INPUT_MAPS: Dictionary[PlayerId, PlayerInputMap] = {
	PlayerId.PLAYER_1: PlayerInputMap.new(
		&"player1_move_left", &"player1_move_right", &"player1_move_up",
		&"player1_move_down", &"player1_jump", &"player1_attack", 
		&"player1_walk", &"player1_grab", &"player1_shield", &"player1_power_attack"
	),
	PlayerId.PLAYER_2: PlayerInputMap.new(
		&"player2_move_left", &"player2_move_right", &"player2_move_up",
		&"player2_move_down", &"player2_jump", &"player2_attack", 
		&"player2_walk", &"player2_grab", &"player2_shield", &"player2_power_attack"
	),
}
