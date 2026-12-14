class_name TutorialRange
extends Node3D
## partida de entrenamiento aislada
## sin tocar las partidas del lobby


const PLAYER_SCENE: PackedScene = preload("res://scenes/match/player/player.tscn")
const MAIN_MENU: String = "res://ui/main_menu.tscn"
const FROZEN_TIME: float = 47.0

var module_index: int = 0
var finished: bool = false
var ready_for_tests: bool = false
var player: Player
var dummy: Player
var facility: TrainingFacility

var _local_id: int = 1
var _dummy_id: int = 2
var _saved_players: Array[Statics.PlayerData] = []
var _session: bool = false
var _actors: Node3D
var _hud: TutorialHud
var _advance_in: float = -1.0
var _freeze_timer: bool = false
var _frozen_time: float = FROZEN_TIME

var _prev_pos: Vector3 = Vector3.ZERO
var _last_yaw: float = 0.0
var _last_pitch: float = 0.0
var _dist: float = 0.0
var _yaw_travel: float = 0.0
var _pitch_travel: float = 0.0
var _freelook_max: float = 0.0
var _airborne: bool = false
var _climb_ok: bool = false
var _saw_classic: bool = false
var _saw_tung: bool = false
var _role_ready: bool = false
var _grapple_ok: bool = false
var _speed_ok: bool = false
var _dash_count: int = 0
var _was_dashing: bool = false
var _air_jump: bool = false
var _bomb_ok: bool = false
var _tag_ok: bool = false
var _life_ok: bool = false
var _void_fell: bool = false
var _void_ok: bool = false
var _pause_opened: bool = false
var _pause_closed: bool = false
var _spectator_ok: bool = false
var _saved_layer: int = 1
var _saved_mask: int = 1


func _ready() -> void:
	_open_session()
	facility = TrainingFacility.new()
	facility.name = "Facility"
	add_child(facility)
	facility.build()

	_actors = Node3D.new()
	_actors.name = "Actors"
	add_child(_actors)
	_spawn_actors()

	_hud = TutorialHud.new()
	add_child(_hud)
	_hud.bind_leave(leave_to_menu)

	var pause := PauseMenu.new()
	pause.exit_override = leave_to_menu
	add_child(pause)

	_connect_runtime()
	_begin_module()
	AudioManager.set_match_music_enabled(true)
	if not PauseMenu.is_open:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	ready_for_tests = true
	if OS.get_cmdline_user_args().has("--selftest"):
		var driver: Node = (load("res://tutorial/tutorial_selftest.gd") as GDScript).new()
		driver.name = "TutorialSelfTest"
		get_tree().root.add_child.call_deferred(driver)


func _exit_tree() -> void:
	_disconnect_runtime()
	_close_session()


func _unhandled_input(event: InputEvent) -> void:
	if finished or PauseMenu.is_open or _advance_in >= 0.0:
		return
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		if key.pressed and not key.echo and key.physical_keycode == KEY_R:
			_begin_module()
			get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if finished or current_id() != &"spectator":
		return
	if player == null or _find_spectator() == null:
		return
	if event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event as InputEventMouseButton
		if mouse.pressed and (
			mouse.button_index == MOUSE_BUTTON_LEFT
			or mouse.button_index == MOUSE_BUTTON_RIGHT
		):
			_spectator_ok = true


func _physics_process(delta: float) -> void:
	if not ready_for_tests or player == null or not is_instance_valid(player):
		return

	var should_advance: bool = false
	if _advance_in >= 0.0:
		_advance_in -= delta
		if _advance_in <= 0.0:
			_advance_in = -1.0
			should_advance = true
	elif not finished:
		_sample_motion()
		_enforce_bounds()
		_check_station()

	if should_advance:
		_advance()
	_apply_timer()


func current_id() -> StringName:
	if module_index < 0 or module_index >= TutorialCourse.count():
		return &"done"
	return TutorialCourse.IDS[module_index]


func leave_to_menu() -> void:
	PauseMenu.is_open = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_inside_tree():
		get_tree().change_scene_to_file(MAIN_MENU)


func aim_at(point: Vector3) -> void:
	if player == null:
		return
	_face_flat(point - player.global_position)
	_pitch_toward(point)
	_pitch_toward(point)


func debug_state() -> String:
	if player == null or not is_instance_valid(player):
		return "sin jugador"
	var speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	return "mod=%s idx=%d pos=%s speed=%.1f floor=%s role=%s y=%.2f dash=%d grapple=%s slide=%s it=%d t=%.1f" % [
		current_id(),
		module_index,
		player.global_position,
		speed,
		player.is_on_floor(),
		Statics.get_role_name(player.role),
		player.global_position.y,
		_dash_count,
		player.grapple.is_pulling(),
		player.slide.active,
		TagGame.it_player_id,
		TagGame.time_left,
	]


func _open_session() -> void:
	_saved_players.clear()
	for entry: Statics.PlayerData in Game.instance.players:
		_saved_players.append(entry)
	Game.instance.players.clear()
	_local_id = multiplayer.get_unique_id()
	_dummy_id = _local_id + 1
	var local := Statics.PlayerData.new(
		_local_id, "Vos", 0, Statics.Role.NONE, CharacterCatalog.DEFAULT_ID
	)
	var rival := Statics.PlayerData.new(
		_dummy_id, "Rival", 1, Statics.Role.rapido, CharacterCatalog.DEFAULT_ID
	)
	Game.instance.add_player(local)
	Game.instance.add_player(rival)
	_session = true


func _close_session() -> void:
	if not _session:
		return
	_session = false
	PauseMenu.is_open = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	TagGame.stop_game()
	Game.instance.players.clear()
	for entry: Statics.PlayerData in _saved_players:
		Game.instance.players.append(entry)
	Game.instance.players_updated.emit()
	AudioManager.set_match_music_enabled(false)
	Game.instance.update_player_id()


func _spawn_actors() -> void:
	var local_data: Statics.PlayerData = Game.instance.get_player(_local_id)
	var dummy_data: Statics.PlayerData = Game.instance.get_player(_dummy_id)
	player = _spawn_actor(local_data)
	dummy = _spawn_actor(dummy_data)
	_saved_layer = player.collision_layer
	_saved_mask = player.collision_mask
	_move_dummy(Vector3(0.0, -40.0, 0.0))


func _spawn_actor(data: Statics.PlayerData) -> Player:
	var inst: Player = PLAYER_SCENE.instantiate() as Player
	inst.name = str(data.id)
	inst.set_multiplayer_authority(data.id)
	_actors.add_child(inst)
	inst.setup(data)
	data.inst = inst
	return inst


func _connect_runtime() -> void:
	player.climb.climb_started.connect(_on_climb_started)
	if not TagGame.it_changed.is_connected(_on_it_changed):
		TagGame.it_changed.connect(_on_it_changed)
	if not TagGame.life_lost.is_connected(_on_life_lost):
		TagGame.life_lost.connect(_on_life_lost)
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)
	var void_index: int = TutorialCourse.index_of(&"void")
	var void_area: Area3D = facility.rooms[void_index]["void_area"] as Area3D
	if void_area != null and void_area.has_signal("player_fell"):
		if not void_area.is_connected("player_fell", _on_void_fell):
			void_area.connect("player_fell", _on_void_fell)


func _disconnect_runtime() -> void:
	var tree: SceneTree = get_tree()
	if tree != null and tree.node_added.is_connected(_on_node_added):
		tree.node_added.disconnect(_on_node_added)
	if TagGame.it_changed.is_connected(_on_it_changed):
		TagGame.it_changed.disconnect(_on_it_changed)
	if TagGame.life_lost.is_connected(_on_life_lost):
		TagGame.life_lost.disconnect(_on_life_lost)


func _begin_module() -> void:
	_reset_flags()
	if player != null and is_instance_valid(player):
		_revive_player()
		_place_player(_room()["spawn"] as Vector3)
	_prepare_station(current_id())
	_hud.set_station(module_index, _objective(current_id()), _hint(current_id()))
	print("TUTORIAL_MODULE_BEGIN %s" % String(current_id()))
	if player != null:
		_prev_pos = player.global_position
		_last_yaw = player.rotation.y
		_last_pitch = player.base_camera_pitch
	if not finished and not PauseMenu.is_open:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _reset_flags() -> void:
	_dist = 0.0
	_yaw_travel = 0.0
	_pitch_travel = 0.0
	_freelook_max = 0.0
	_airborne = false
	_climb_ok = false
	_saw_classic = false
	_saw_tung = false
	_role_ready = false
	_grapple_ok = false
	_speed_ok = false
	_dash_count = 0
	_was_dashing = false
	_air_jump = false
	_bomb_ok = false
	_tag_ok = false
	_life_ok = false
	_void_fell = false
	_void_ok = false
	_pause_opened = false
	_pause_closed = false
	_spectator_ok = false


func _prepare_station(id: StringName) -> void:
	_move_dummy(Vector3(0.0, -40.0, 0.0))
	match id:
		&"gancho", &"rapido", &"doble_salto", &"bomb":
			_apply_role(Statics.Role.NONE)
		&"tag":
			_apply_role(Statics.Role.doble_vida)
			_ensure_round(true)
			_move_dummy(_point("dummy", Vector3.ZERO))
		&"extra_life":
			_arm_extra_life()
		&"void":
			_freeze_timer = true
			_frozen_time = FROZEN_TIME
			TagGame.time_left = FROZEN_TIME
			TagGame.request_tag_by_map(_dummy_id)
		&"spectator":
			_arm_spectator()
		_:
			pass


func _check_station() -> void:
	if _advance_in >= 0.0 or finished or player == null:
		return
	var id: StringName = current_id()
	_poll_role_pad(id)

	match id:
		&"move":
			if _dist >= 6.0 and _overlaps("beacon"):
				_complete()
		&"camera":
			if _yaw_travel >= 1.6 and _pitch_travel >= 0.28:
				_complete()
		&"freelook":
			if _freelook_max >= 0.45:
				_complete()
		&"jump":
			if not player.is_on_floor():
				_airborne = true
			if _airborne and player.is_on_floor() and _overlaps("landing"):
				_complete()
		&"sprint":
			if _sprinting_fast(18.0) and _overlaps("sprint"):
				_complete()
		&"slide":
			if player.slide.active and _overlaps("slide"):
				_complete()
		&"climb":
			if _climb_ok and not player.climb.is_climbing and player.global_position.y > 0.85:
				_complete()
		&"pause":
			if PauseMenu.is_open:
				_pause_opened = true
			elif _pause_opened:
				_pause_closed = true
			if _pause_opened and _pause_closed:
				_complete()
		&"character":
			_poll_characters()
		&"gancho":
			if player.grapple.is_pulling():
				_grapple_ok = true
			if _role_ready and _grapple_ok and _on_grapple_deck():
				_complete()
			elif player.global_position.y > 4.3 and not _grapple_ok:
				_place_player(_room()["spawn"] as Vector3)
		&"rapido":
			_poll_rapido()
		&"doble_salto":
			if _role_ready and Input.is_action_just_pressed("jump") and not player.is_on_floor():
				_air_jump = true
			if _role_ready and _air_jump and player.is_on_floor() and player.global_position.y > 5.3:
				_complete()
		&"bomb":
			if _role_ready and _bomb_ok:
				_complete()
		&"tag":
			if _tag_ok:
				_complete()
		&"extra_life":
			if _life_ok:
				_complete()
		&"void":
			if _void_ok:
				_complete()
		&"spectator":
			if _spectator_ok:
				_complete()


func _poll_role_pad(id: StringName) -> void:
	if _role_ready or not _needs_pad(id):
		return
	if not _overlaps("pedestal"):
		return
	_apply_role(_pad_role(id))
	_role_ready = true
	_hud.set_objective(_exercise_line(id))


func _poll_characters() -> void:
	if _overlaps("classic") and not _saw_classic:
		_apply_character(&"classic")
		_saw_classic = true
	if _overlaps("tung") and not _saw_tung:
		_apply_character(&"tung_tung_sahur")
		_saw_tung = true
	if _saw_classic and _saw_tung:
		_complete()
		return
	if _saw_classic:
		_hud.set_objective("Ahora el pedestal de Tung Tung Sahur.")
	elif _saw_tung:
		_hud.set_objective("Ahora el pedestal Classic.")


func _poll_rapido() -> void:
	if not _role_ready:
		return
	var dashing: bool = player.dash.is_dashing()
	if dashing and not _was_dashing:
		_dash_count += 1
	_was_dashing = dashing
	if _sprinting_fast(23.0) and not dashing and _overlaps("speed"):
		_speed_ok = true
	if _speed_ok and _dash_count >= 2:
		_complete()
	elif _speed_ok:
		_hud.set_objective("Haz dash dos veces. Mira las cargas abajo a la izquierda.")
	else:
		_hud.set_objective("Cruza la franja mientras corres. Rápido va más fuerte.")


func _sample_motion() -> void:
	var step: float = _prev_pos.distance_to(player.global_position)
	if step < 1.25:
		_dist += step
	_prev_pos = player.global_position
	_yaw_travel += absf(wrapf(player.rotation.y - _last_yaw, -PI, PI))
	_last_yaw = player.rotation.y
	_pitch_travel += absf(player.base_camera_pitch - _last_pitch)
	_last_pitch = player.base_camera_pitch
	_freelook_max = maxf(_freelook_max, absf(player.free_look_yaw))
	if not player.is_on_floor():
		_airborne = true


func _enforce_bounds() -> void:
	if _find_spectator() != null:
		return
	var pos: Vector3 = player.global_position
	var id: StringName = current_id()
	if id == &"void":
		if pos.y < -12.0:
			_place_player(_point("respawn", _room()["spawn"] as Vector3))
			return
	elif pos.y < -1.2 or pos.y > 12.0:
		_place_player(_room()["spawn"] as Vector3)
		return

	var limit_x: float = (module_index + 1) * TrainingFacility.CELL - 1.2
	var changed: bool = false
	if pos.x > limit_x:
		pos.x = limit_x
		player.velocity.x = minf(player.velocity.x, 0.0)
		changed = true
	if absf(pos.z) > 7.05:
		pos.z = clampf(pos.z, -7.05, 7.05)
		changed = true
	if changed:
		player.global_position = pos


func _apply_timer() -> void:
	if _freeze_timer and TagGame.game_active:
		TagGame.time_left = _frozen_time


func _complete() -> void:
	if _advance_in >= 0.0 or finished:
		return
	_advance_in = 0.65
	_hud.flash("LISTO")
	AudioManager.play_ui(&"ui_confirm")
	var gate: Node = _room().get("gate") as Node
	if gate != null and is_instance_valid(gate):
		gate.queue_free()
		_room()["gate"] = null
	print("TUTORIAL_MODULE_OK %s" % String(current_id()))


func _advance() -> void:
	if module_index + 1 >= TutorialCourse.count():
		_finish()
		return
	module_index += 1
	_begin_module()


func _finish() -> void:
	finished = true
	_freeze_timer = true
	_frozen_time = FROZEN_TIME
	if TagGame.game_active:
		TagGame.time_left = FROZEN_TIME
	_revive_player()
	_hud.show_finale()
	print("TUTORIAL_FINISHED")


func _ensure_round(freeze: bool) -> void:
	if not TagGame.game_active:
		TagGame.start_game()
	if freeze:
		_freeze_timer = true
		_frozen_time = FROZEN_TIME
		TagGame.time_left = FROZEN_TIME
	TagGame.request_tag_by_map(_local_id)


func _arm_extra_life() -> void:
	_apply_role(Statics.Role.doble_vida)
	TagGame.stop_game()
	TagGame.start_game()
	TagGame.request_tag_by_map(_local_id)
	TagGame.time_left = 3.4
	_freeze_timer = false


func _arm_spectator() -> void:
	_revive_player()
	_apply_role(Statics.Role.rapido)
	TagGame.stop_game()
	TagGame.start_game()
	TagGame.request_tag_by_map(_local_id)
	TagGame.time_left = 3.2
	_freeze_timer = false
	_move_dummy(_point("dummy", Vector3.ZERO))


func _apply_role(role: Statics.Role) -> void:
	var data: Statics.PlayerData = Game.instance.get_player(_local_id)
	if data != null:
		data.role = role
	Game.instance.set_current_player_role(role)
	if player != null:
		player.role = role
		player._refresh_role_label()


func _apply_character(character_id: StringName) -> void:
	var data: Statics.PlayerData = Game.instance.get_player(_local_id)
	if data != null:
		data.character_id = character_id
	Game.instance.set_current_player_character(character_id)
	if player != null and player.player_visuals != null:
		player.player_visuals.apply_character(character_id)


func _place_player(pos: Vector3) -> void:
	if player == null:
		return
	player.velocity = Vector3.ZERO
	if player.grapple.is_pulling():
		player.grapple.cancel()
	if player.dash.is_dashing():
		player.dash.cancel(player)
	if player.slide.active:
		player.slide.stop()
		player.stop_slide_animation()
	player.climb.cancel()
	player.global_position = pos
	_face_flat(Vector3.RIGHT)
	player.base_camera_pitch = -0.12
	player.free_look_pitch = 0.0
	player.free_look_yaw = 0.0
	player._apply_camera_rotation()
	_prev_pos = pos


func _face_flat(direction: Vector3) -> void:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		flat = Vector3.RIGHT
	player.look_at(player.global_position + flat.normalized(), Vector3.UP)
	player.rotation.x = 0.0
	player.rotation.z = 0.0


func _pitch_toward(point: Vector3) -> void:
	var from: Vector3 = player.camera_3d.global_position
	var dir: Vector3 = point - from
	if dir.length_squared() < 0.0001:
		return
	dir = dir.normalized()
	var horizontal: float = Vector2(dir.x, dir.z).length()
	player.base_camera_pitch = atan2(dir.y, maxf(horizontal, 0.001))
	player.free_look_pitch = 0.0
	player.free_look_yaw = 0.0
	player._apply_camera_rotation()


func _find_spectator() -> SpectatorCamera:
	if player == null or not is_instance_valid(player):
		return null
	for child: Node in player.get_children():
		if child is SpectatorCamera:
			return child as SpectatorCamera
	return null


func _move_dummy(at: Vector3) -> void:
	if dummy == null or not is_instance_valid(dummy):
		return
	dummy.global_position = at
	dummy._target_position = at
	dummy._prev_position = at
	dummy.velocity = Vector3.ZERO
	dummy.visible = at.y > -5.0


func _revive_player() -> void:
	if player == null or not is_instance_valid(player):
		return
	var spec: SpectatorCamera = _find_spectator()
	if spec != null:
		spec.set_process(false)
		spec.set_process_input(false)
		for cam: Node in spec.find_children("", "Camera3D", true, false):
			(cam as Camera3D).current = false
		spec.queue_free()
	player.visible = true
	player.set_physics_process(true)
	player.set_process(true)
	player.set_process_input(true)
	player.collision_layer = _saved_layer
	player.collision_mask = _saved_mask
	var shape: CollisionShape3D = player.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if shape != null:
		shape.disabled = false
	if player.tag_zone != null:
		player.tag_zone.monitoring = true
		player.tag_zone.monitorable = true
	player.camera_3d.current = true
	if player.get_node_or_null("Crosshair") == null:
		player._add_crosshair()


func _on_climb_started(_duration: float) -> void:
	if current_id() == &"climb":
		_climb_ok = true


func _on_it_changed(player_id: int, remaining: float) -> void:
	if current_id() == &"tag" and player_id == _dummy_id and remaining > 35.0:
		_tag_ok = true
	if current_id() == &"void" and _void_fell and player_id == _local_id:
		_void_ok = true


func _on_life_lost(player_id: int) -> void:
	if player_id != _local_id or current_id() != &"extra_life":
		return
	_life_ok = true
	_freeze_timer = true
	_frozen_time = FROZEN_TIME
	TagGame.time_left = FROZEN_TIME


func _on_void_fell(body: Player) -> void:
	if body != player or current_id() != &"void":
		return
	_void_fell = true
	AudioManager.play_sfx_attached(&"void_fall", player)
	TagGame.request_tag_by_map(_local_id)
	_place_player(_point("respawn", _room()["spawn"] as Vector3))


func _on_node_added(node: Node) -> void:
	if node is BombProjectile:
		var bomb: BombProjectile = node as BombProjectile
		if not bomb.impacted.is_connected(_on_bomb_impact):
			bomb.impacted.connect(_on_bomb_impact)


func _on_bomb_impact(point: Vector3) -> void:
	if current_id() != &"bomb" or not _role_ready:
		return
	if point.distance_to(_point("aim", Vector3.ZERO)) <= 6.5:
		_bomb_ok = true


func _on_grapple_deck() -> bool:
	if not (_room()["points"] as Dictionary).has("wall_x"):
		return false
	var wall_x: float = _room()["points"]["wall_x"] as float
	var pos: Vector3 = player.global_position
	return pos.y > 4.6 and pos.x > wall_x - 4.8 and pos.x < wall_x + 1.2


func _sprinting_fast(minimum: float) -> bool:
	var speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	return Input.is_action_pressed("sprint") and player.is_on_floor() and speed >= minimum


func _overlaps(key: String) -> bool:
	var zones: Dictionary = _room()["zones"] as Dictionary
	if not zones.has(key):
		return false
	var area: Area3D = zones[key] as Area3D
	return area != null and is_instance_valid(area) and area.overlaps_body(player)


func _room() -> Dictionary:
	return facility.rooms[module_index]


func _point(key: String, fallback: Vector3) -> Vector3:
	var points: Dictionary = _room()["points"] as Dictionary
	if not points.has(key):
		return fallback
	return points[key] as Vector3


func _needs_pad(id: StringName) -> bool:
	return id == &"gancho" or id == &"rapido" or id == &"doble_salto" or id == &"bomb"


func _pad_role(id: StringName) -> Statics.Role:
	match id:
		&"gancho":
			return Statics.Role.gancho
		&"rapido":
			return Statics.Role.rapido
		&"doble_salto":
			return Statics.Role.doble_salto
		_:
			return Statics.Role.doble_vida


func _objective(id: StringName) -> String:
	if _needs_pad(id):
		return "Pisa el pedestal para equipar el rol."
	return _exercise_line(id)


func _exercise_line(id: StringName) -> String:
	match id:
		&"move":
			return "Llega hasta la meta dorada."
		&"camera":
			return "Gira la cámara a los lados y hacia arriba."
		&"freelook":
			return "Mantén Alt y mueve el mouse sin girar el cuerpo."
		&"jump":
			return "Salta el hueco y cae del otro lado."
		&"sprint":
			return "Cruza la franja mientras corres."
		&"slide":
			return "Deslízate por la franja cian."
		&"climb":
			return "Sube el borde dorado."
		&"pause":
			return "Abre la pausa y vuelve al entrenamiento."
		&"character":
			return "Pisa el pedestal Classic y el de Tung Tung Sahur."
		&"gancho":
			return "Engancha la pared dorada y sube a la plataforma."
		&"rapido":
			return "Cruza la franja corriendo y haz dash dos veces."
		&"doble_salto":
			return "Llega arriba con un segundo salto en el aire."
		&"bomb":
			return "Lanza la bomba contra la pared del fondo."
		&"tag":
			return "Toca al rival para pasarle la bomba."
		&"extra_life":
			return "Quédate con la bomba hasta que explote."
		&"void":
			return "Cae al vacío."
		&"spectator":
			return "Cuando explotes, cambia de jugador con un clic."
		_:
			return ""


func _hint(id: StringName) -> String:
	match id:
		&"move":
			return InputPrompts.move_keys()
		&"camera":
			return "Mouse"
		&"freelook":
			return "Alt + mouse"
		&"jump":
			return InputPrompts.action_label(&"jump")
		&"sprint":
			return InputPrompts.action_label(&"sprint")
		&"slide":
			return "%s mientras te mueves" % InputPrompts.action_label(&"crouch")
		&"climb":
			return "Camina contra el borde"
		&"pause":
			return "Esc, después Continuar"
		&"character":
			return "Classic es el modelo base. Tung Tung lo reemplaza."
		&"gancho":
			return InputPrompts.action_label(&"grapple")
		&"rapido":
			return "%s corre    %s dash" % [
				InputPrompts.action_label(&"sprint"),
				InputPrompts.action_label(&"dash"),
			]
		&"doble_salto":
			return "%s otra vez en el aire" % InputPrompts.action_label(&"jump")
		&"bomb":
			return InputPrompts.action_label(&"bomb")
		&"tag":
			return "El tiempo de arriba no vuelve a empezar"
		&"extra_life":
			return "La primera explosión no te elimina"
		&"void":
			return "En Sky islands el vacío te deja la bomba"
		&"spectator":
			return "Clic izquierdo o derecho"
		_:
			return ""
