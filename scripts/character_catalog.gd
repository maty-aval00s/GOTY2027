class_name CharacterCatalog
extends RefCounted
## Central registry for character choices available to every player.

const DEFAULT_ID: StringName = &"classic"

const DEFINITIONS: Array = [
	preload("res://characters/classic.tres"),
	preload("res://characters/tung_tung_sahur.tres"),
]


static func get_all() -> Array[CharacterDefinition]:
	var result: Array[CharacterDefinition] = []
	for definition: CharacterDefinition in DEFINITIONS:
		result.append(definition)
	return result


static func get_by_id(character_id: StringName) -> CharacterDefinition:
	for definition: CharacterDefinition in DEFINITIONS:
		if definition.id == character_id:
			return definition
	return DEFINITIONS[0] as CharacterDefinition


static func contains_id(character_id: StringName) -> bool:
	for definition: CharacterDefinition in DEFINITIONS:
		if definition.id == character_id:
			return true
	return false
