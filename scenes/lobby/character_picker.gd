class_name CharacterPicker
extends Button
## Per-player character picker used in the waiting lobby.

signal menu_opened

var _menu: PopupMenu


func _ready() -> void:
	text = "CHARACTER"
	_menu = PopupMenu.new()
	_menu.name = "CharacterMenu"
	add_child(_menu)
	var definitions: Array[CharacterDefinition] = CharacterCatalog.get_all()
	for index: int in definitions.size():
		var definition: CharacterDefinition = definitions[index]
		_menu.add_item(definition.display_name, index)
	_menu.id_pressed.connect(_on_character_selected)
	pressed.connect(_open_menu)
	Game.instance.player_updated.connect(_on_player_updated)
	_update_label()
	

func close_menu() -> void:
	if is_instance_valid(_menu):
		_menu.hide()


func _open_menu() -> void:
	AudioManager.play_ui(&"ui_click")
	menu_opened.emit()
	_menu.position = Vector2i(get_global_rect().position + Vector2(0.0, size.y))
	_menu.popup()


func _on_character_selected(index: int) -> void:
	var definitions: Array[CharacterDefinition] = CharacterCatalog.get_all()
	if index < 0 or index >= definitions.size():
		return
	AudioManager.play_ui(&"ui_confirm")
	Game.instance.set_current_player_character(definitions[index].id)


func _on_player_updated(player_id: int) -> void:
	if player_id == multiplayer.get_unique_id():
		_update_label()


func _update_label() -> void:
	var player: Statics.PlayerData = Game.instance.get_current_player()
	if player == null:
		return
	var definition: CharacterDefinition = CharacterCatalog.get_by_id(player.character_id)
	text = "CHARACTER: %s" % definition.display_name.to_upper()
