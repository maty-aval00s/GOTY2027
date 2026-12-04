extends Node3D

@export var player_scene: PackedScene
@onready var level_root: Node3D = $LevelRoot
@onready var players: Node3D = $Players
@onready var fallback_spawns: Node3D = $SpawnPoints

var spawn_points: Node3D


func _ready() -> void:
	AudioManager.set_match_music_enabled(true)
	_load_selected_level()
	if not TagGame.game_over.is_connected(_on_game_over):
		TagGame.game_over.connect(_on_game_over)
	_spawn_players()
	add_child(PauseMenu.new())
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		TagGame.start_game()


func _load_selected_level() -> void:
	var path: String = LevelManager.get_selected_path()
	if path.is_empty():
		push_error("Match: no level selected")
		return

	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		push_error("Match: failed to load level %s" % path)
		return

	var level: Node = packed.instantiate()
	level_root.add_child(level)

	if level.has_node("SpawnPoints"):
		spawn_points = level.get_node("SpawnPoints") as Node3D
	else:
		spawn_points = fallback_spawns


func _spawn_players() -> void:
	if spawn_points == null or spawn_points.get_child_count() == 0:
		spawn_points = fallback_spawns

	for i: int in Game.instance.players.size():
		var player_data: Statics.PlayerData = Game.instance.players[i]
		var player_inst: Player = player_scene.instantiate()
		player_inst.name = str(player_data.id)
		players.add_child(player_inst)
		player_data.inst = player_inst
		player_inst.setup(player_data)
		var spawn_point: Node3D = spawn_points.get_child(i % spawn_points.get_child_count())
		player_inst.global_position = spawn_point.global_position


func _on_game_over(_winner_id: int) -> void:
	if not is_inside_tree():
		return
	# Diferido: cambia de escena al final del frame, cuando ya terminó la física.
	get_tree().change_scene_to_file.call_deferred("res://ui/game_over.tscn")


func _exit_tree() -> void:
	AudioManager.set_match_music_enabled(false)
	TagGame.stop_game()
	if TagGame.game_over.is_connected(_on_game_over):
		TagGame.game_over.disconnect(_on_game_over)
