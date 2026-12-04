class_name Statics
extends Node


const MAX_CLIENTS: int = 3
const PORT: int = 5409 # Number between 1024 and 65535.

## Shared match shell; LevelManager picks the level geometry.
const ARENA_SCENE_PATH: String = "res://scenes/match/match.tscn"


enum Role {
	NONE,
	gancho,
	rapido,
	doble_vida,
	doble_salto,
}


static func get_role_name(role: Role) -> String:
	match role:
		Role.NONE:
			return "None"
		Role.gancho:
			return "gancho"
		Role.rapido:
			return "rapido"
		Role.doble_vida:
			return "doble vida"
		Role.doble_salto:
			return "doble salto"
	return "Unknown"


class PlayerData:
	var id: int
	var name: String
	# Position relative to other players
	var index: int = -1
	var role: Role
	var character_id: StringName = CharacterCatalog.DEFAULT_ID
	var vote: bool = false
	var inst: Player
	
	func _init(
		new_id: int,
		new_name: String,
		new_index: int = -1,
		new_role: Role = Role.NONE,
		new_character_id: StringName = CharacterCatalog.DEFAULT_ID
	) -> void:
		id = new_id
		name = new_name
		index = new_index
		role = new_role
		character_id = new_character_id
	
	func _to_string() -> String:
		return "Player: {id: %d, name: %s, index: %d, role: %d}" % [id, name, index, Statics.get_role_name(role)]
	
	func to_dict() -> Dictionary:
		return {
			"id": id,
			"name": name,
			"index": index,
			"role": role,
			"character_id": String(character_id),
			"vote": vote
		}
	
	static func from_dict(data: Dictionary) -> PlayerData:
		var player: PlayerData = PlayerData.new(
			data.id,
			data.name,
			data.index,
			data.role,
			StringName(data.get("character_id", CharacterCatalog.DEFAULT_ID))
		)
		player.vote = data.vote
		return player
	
	func update(player_data: PlayerData) -> void:
		if id != player_data.id:
			return
		name = player_data.name
		index = player_data.index
		role = player_data.role
		character_id = player_data.character_id
		vote = player_data.vote
