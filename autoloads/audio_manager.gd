extends Node
## Central audio router: buses, music states, SFX pool, persistent volumes.
## Missing asset files are skipped silently (one warning per id).

const CONFIG_PATH: String = "user://audio.cfg"
const DANGER_TIME: float = 10.0
const POOL_2D_SIZE: int = 12
const POOL_3D_SIZE: int = 12

const BUS_MASTER: StringName = &"Master"
const BUS_MUSIC: StringName = &"Music"
const BUS_SFX: StringName = &"SFX"
const BUS_UI: StringName = &"UI"

const MUSIC_CATALOG: Dictionary = {
	&"menu": "res://assets/audio/music/menu.mp3",
	&"lobby": "res://assets/audio/music/lobby.ogg",
	&"match_calm": "res://assets/audio/music/match_calm.ogg",
	&"match_danger": "res://assets/audio/music/match_danger.ogg",
	&"podium": "res://assets/audio/music/podium.ogg",
}

const SFX_CATALOG: Dictionary = {
	&"ui_click": "res://assets/audio/ui/click.ogg",
	&"ui_back": "res://assets/audio/ui/back.ogg",
	&"ui_confirm": "res://assets/audio/ui/confirm.ogg",
	&"ui_countdown_tick": "res://assets/audio/ui/countdown_tick.ogg",
	&"jump": "res://assets/audio/sfx/player/jump.ogg",
	&"double_jump": "res://assets/audio/sfx/player/double_jump.ogg",
	&"land": "res://assets/audio/sfx/player/land.ogg",
	&"footstep": "res://assets/audio/sfx/player/footstep.ogg",
	&"slide": "res://assets/audio/sfx/player/slide.ogg",
	&"climb": "res://assets/audio/sfx/player/climb.ogg",
	&"sprint": "res://assets/audio/sfx/player/sprint.ogg",
	&"grapple_launch": "res://assets/audio/sfx/abilities/grapple_launch.ogg",
	&"grapple_release": "res://assets/audio/sfx/abilities/grapple_release.ogg",
	&"dash": "res://assets/audio/sfx/abilities/dash.ogg",
	&"bomb_launch": "res://assets/audio/sfx/abilities/bomb_launch.ogg",
	&"bomb_explode": "res://assets/audio/sfx/abilities/bomb_explode.ogg",
	&"tag_got": "res://assets/audio/sfx/tag/tag_got.ogg",
	&"tag_passed": "res://assets/audio/sfx/tag/tag_passed.ogg",
	&"heartbeat": "res://assets/audio/sfx/tag/heartbeat.ogg",
	&"void_fall": "res://assets/audio/sfx/world/void_fall.ogg",
	&"player_explode": "res://assets/audio/sfx/world/player_explode.ogg",
	&"life_lost": "res://assets/audio/stingers/life_lost.ogg",
	&"win": "res://assets/audio/stingers/win.ogg",
	&"lose": "res://assets/audio/stingers/lose.ogg",
}

var _stream_cache: Dictionary = {}
var _missing_warned: Dictionary = {}

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music_primary_a: bool = true
var _current_music_state: StringName = &""
var _match_music_enabled: bool = false
var _was_danger: bool = false
var _duck_tween: Tween
var _music_base_db: float = 0.0

var _pool_2d: Array[AudioStreamPlayer] = []
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _pool_2d_index: int = 0
var _pool_3d_index: int = 0

var _heartbeat_cooldown: float = 0.0
var _last_it_id: int = -1


func _ready() -> void:
	_ensure_buses()
	_build_music_players()
	_build_pools()
	load_settings()
	_connect_tag_game()


func _process(delta: float) -> void:
	if _heartbeat_cooldown > 0.0:
		_heartbeat_cooldown = maxf(_heartbeat_cooldown - delta, 0.0)
	_update_match_music_state()


func play_ui(id: StringName) -> void:
	_play_on_bus(id, BUS_UI, 0.0)


func play_sfx(id: StringName, pos: Vector3 = Vector3.ZERO, pitch_variance: float = 0.0) -> void:
	if pos != Vector3.ZERO:
		play_sfx_at(id, pos, pitch_variance)
		return
	_play_on_bus(id, BUS_SFX, pitch_variance)


func play_sfx_at(id: StringName, pos: Vector3, pitch_variance: float = 0.0) -> void:
	var stream: AudioStream = _get_stream(id, SFX_CATALOG)
	if stream == null:
		return
	var player: AudioStreamPlayer3D = _next_3d()
	player.stream = stream
	player.bus = String(BUS_SFX)
	player.pitch_scale = _pitch_with_variance(pitch_variance)
	player.global_position = pos
	player.play()


func play_sfx_attached(id: StringName, node: Node3D, pitch_variance: float = 0.0) -> void:
	if node == null or not is_instance_valid(node):
		play_sfx(id, Vector3.ZERO, pitch_variance)
		return
	play_sfx_at(id, node.global_position, pitch_variance)


func play_music(state: StringName, fade_s: float = 0.6) -> void:
	if state == _current_music_state:
		return
	var path_id: StringName = state
	var stream: AudioStream = _get_stream(path_id, MUSIC_CATALOG)
	if stream == null:
		_current_music_state = state
		return

	var incoming: AudioStreamPlayer = _music_b if _music_primary_a else _music_a
	var outgoing: AudioStreamPlayer = _music_a if _music_primary_a else _music_b
	_music_primary_a = not _music_primary_a

	incoming.stream = stream
	incoming.volume_db = -40.0
	incoming.play()

	var fade: float = maxf(fade_s, 0.05)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(incoming, "volume_db", 0.0, fade)
	if outgoing.playing:
		tw.tween_property(outgoing, "volume_db", -40.0, fade)
		tw.chain().tween_callback(func() -> void:
			if outgoing != incoming:
				outgoing.stop()
		)
	_current_music_state = state


func play_stinger(id: StringName) -> void:
	_play_on_bus(id, BUS_MUSIC, 0.0)


func stop_music(fade_s: float = 0.4) -> void:
	_match_music_enabled = false
	_was_danger = false
	_current_music_state = &""
	var fade: float = maxf(fade_s, 0.05)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	for player: AudioStreamPlayer in [_music_a, _music_b]:
		if player.playing:
			tw.tween_property(player, "volume_db", -40.0, fade)
	tw.chain().tween_callback(func() -> void:
		_music_a.stop()
		_music_b.stop()
	)


func set_match_music_enabled(enabled: bool) -> void:
	_match_music_enabled = enabled
	_was_danger = false
	if enabled:
		play_music(&"match_calm")
	else:
		# Leaving match: caller usually switches to another state.
		pass


func set_bus_volume(bus: StringName, linear: float, persist: bool = true) -> void:
	_apply_bus_volume(bus, linear)
	if persist:
		save_settings()


func get_bus_volume(bus: StringName) -> float:
	if bus == BUS_MUSIC:
		return db_to_linear(_music_base_db)
	var idx: int = AudioServer.get_bus_index(String(bus))
	if idx < 0:
		return 1.0
	return db_to_linear(AudioServer.get_bus_volume_db(idx))


func load_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		_apply_bus_volume(BUS_MASTER, 1.0)
		_apply_bus_volume(BUS_MUSIC, 0.55)
		_apply_bus_volume(BUS_SFX, 0.8)
		_apply_bus_volume(BUS_UI, 0.75)
		return
	_apply_bus_volume(BUS_MASTER, float(cfg.get_value("volume", "master", 1.0)))
	_apply_bus_volume(BUS_MUSIC, float(cfg.get_value("volume", "music", 0.55)))
	_apply_bus_volume(BUS_SFX, float(cfg.get_value("volume", "sfx", 0.8)))
	_apply_bus_volume(BUS_UI, float(cfg.get_value("volume", "ui", 0.75)))


func save_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("volume", "master", get_bus_volume(BUS_MASTER))
	cfg.set_value("volume", "music", get_bus_volume(BUS_MUSIC))
	cfg.set_value("volume", "sfx", get_bus_volume(BUS_SFX))
	cfg.set_value("volume", "ui", get_bus_volume(BUS_UI))
	cfg.save(CONFIG_PATH)


func _apply_bus_volume(bus: StringName, linear: float) -> void:
	var idx: int = AudioServer.get_bus_index(String(bus))
	if idx < 0:
		return
	var clamped: float = clampf(linear, 0.0, 1.0)
	var db: float = linear_to_db(maxf(clamped, 0.0001))
	AudioServer.set_bus_volume_db(idx, db)
	if bus == BUS_MUSIC:
		_music_base_db = db


func duck_music(amount_db: float = 8.0, duration: float = 0.35) -> void:
	var idx: int = AudioServer.get_bus_index(String(BUS_MUSIC))
	if idx < 0:
		return
	if _duck_tween:
		_duck_tween.kill()
	var target: float = _music_base_db - amount_db
	_duck_tween = create_tween()
	_duck_tween.tween_method(
		func(v: float) -> void: AudioServer.set_bus_volume_db(idx, v),
		AudioServer.get_bus_volume_db(idx),
		target,
		0.12
	)
	_duck_tween.tween_interval(duration)
	_duck_tween.tween_method(
		func(v: float) -> void: AudioServer.set_bus_volume_db(idx, v),
		target,
		_music_base_db,
		0.35
	)


# ------------------------------------------------------------
# Internals
# ------------------------------------------------------------

func _ensure_buses() -> void:
	# default_bus_layout.tres should already define these; create if missing.
	for bus_name: String in ["Music", "SFX", "UI"]:
		if AudioServer.get_bus_index(bus_name) >= 0:
			continue
		AudioServer.add_bus()
		var idx: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")


func _build_music_players() -> void:
	_music_a = AudioStreamPlayer.new()
	_music_a.name = "MusicA"
	_music_a.bus = String(BUS_MUSIC)
	add_child(_music_a)
	_music_b = AudioStreamPlayer.new()
	_music_b.name = "MusicB"
	_music_b.bus = String(BUS_MUSIC)
	add_child(_music_b)


func _build_pools() -> void:
	for i: int in POOL_2D_SIZE:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.name = "SFX2D_%d" % i
		p.bus = String(BUS_SFX)
		add_child(p)
		_pool_2d.append(p)
	for i: int in POOL_3D_SIZE:
		var p3: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		p3.name = "SFX3D_%d" % i
		p3.bus = String(BUS_SFX)
		p3.unit_size = 12.0
		p3.max_distance = 55.0
		p3.attenuation_filter_cutoff_hz = 5000.0
		add_child(p3)
		_pool_3d.append(p3)


func _connect_tag_game() -> void:
	if not TagGame.it_changed.is_connected(_on_it_changed):
		TagGame.it_changed.connect(_on_it_changed)
	if not TagGame.player_exploded.is_connected(_on_player_exploded):
		TagGame.player_exploded.connect(_on_player_exploded)
	if not TagGame.game_over.is_connected(_on_game_over):
		TagGame.game_over.connect(_on_game_over)
	if not TagGame.life_lost.is_connected(_on_life_lost):
		TagGame.life_lost.connect(_on_life_lost)


func _on_it_changed(player_id: int, _remaining: float) -> void:
	if not TagGame.game_active:
		_last_it_id = player_id
		return
	var local_id: int = multiplayer.get_unique_id()
	if player_id == local_id:
		play_sfx(&"tag_got")
		duck_music(6.0, 0.25)
	elif _last_it_id == local_id and player_id != local_id:
		play_sfx(&"tag_passed")
	_last_it_id = player_id
	_was_danger = false


func _on_player_exploded(player_id: int) -> void:
	duck_music(10.0, 0.45)
	var pos: Vector3 = Vector3.ZERO
	var pdata: Statics.PlayerData = Game.instance.get_player(player_id)
	if pdata != null and pdata.inst != null and is_instance_valid(pdata.inst):
		pos = pdata.inst.global_position
		play_sfx_at(&"player_explode", pos)
	else:
		play_sfx(&"player_explode")


func _on_game_over(winner_id: int) -> void:
	_match_music_enabled = false
	var local_id: int = multiplayer.get_unique_id()
	if winner_id == local_id:
		play_stinger(&"win")
	else:
		play_stinger(&"lose")


func _on_life_lost(player_id: int) -> void:
	if player_id == multiplayer.get_unique_id():
		play_stinger(&"life_lost")
		duck_music(7.0, 0.3)


func _update_match_music_state() -> void:
	if not _match_music_enabled or not TagGame.game_active:
		return
	var local_id: int = multiplayer.get_unique_id()
	var is_it: bool = TagGame.it_player_id == local_id
	var danger: bool = is_it and TagGame.time_left <= DANGER_TIME
	if danger and not _was_danger:
		play_music(&"match_danger", 0.35)
		_was_danger = true
	elif not danger and _was_danger:
		play_music(&"match_calm", 0.5)
		_was_danger = false

	if danger and _heartbeat_cooldown <= 0.0:
		play_ui(&"heartbeat")
		_heartbeat_cooldown = 0.55 if TagGame.time_left > 5.0 else 0.35


func _play_on_bus(id: StringName, bus: StringName, pitch_variance: float) -> void:
	var stream: AudioStream = _get_stream(id, SFX_CATALOG)
	if stream == null:
		return
	var player: AudioStreamPlayer = _next_2d()
	player.stream = stream
	player.bus = String(bus)
	player.pitch_scale = _pitch_with_variance(pitch_variance)
	player.volume_db = 0.0
	player.play()


func _next_2d() -> AudioStreamPlayer:
	var player: AudioStreamPlayer = _pool_2d[_pool_2d_index]
	_pool_2d_index = (_pool_2d_index + 1) % _pool_2d.size()
	return player


func _next_3d() -> AudioStreamPlayer3D:
	var player: AudioStreamPlayer3D = _pool_3d[_pool_3d_index]
	_pool_3d_index = (_pool_3d_index + 1) % _pool_3d.size()
	return player


func _pitch_with_variance(variance: float) -> float:
	if variance <= 0.0:
		return 1.0
	return 1.0 + randf_range(-variance, variance)


func _get_stream(id: StringName, catalog: Dictionary) -> AudioStream:
	if _stream_cache.has(id):
		return _stream_cache[id] as AudioStream
	if not catalog.has(id):
		_warn_missing(id)
		return null
	var path: String = String(catalog[id])
	if not ResourceLoader.exists(path):
		_warn_missing(id)
		_stream_cache[id] = null
		return null
	var stream: AudioStream = load(path) as AudioStream
	if stream != null and catalog == MUSIC_CATALOG:
		stream = stream.duplicate()
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		elif stream is AudioStreamWAV:
			var wav: AudioStreamWAV = stream as AudioStreamWAV
			var bytes_per_frame: int = 2 * (2 if wav.stereo else 1)
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(wav.data.size() / maxi(bytes_per_frame, 1))
	_stream_cache[id] = stream
	return stream


func _warn_missing(id: StringName) -> void:
	if _missing_warned.has(id):
		return
	_missing_warned[id] = true
	push_warning("AudioManager: missing asset for '%s'" % String(id))
