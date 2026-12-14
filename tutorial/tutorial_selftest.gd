extends Node
## recorre el entrenamiento con el input real y falla si una estación no se cierra


var _failed: bool = false
var _reason: String = ""


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var code: int = 0
	_check_static()
	if _failed:
		_finish(1)
		return

	var range: TutorialRange = null
	for _i: int in 180:
		await get_tree().process_frame
		range = get_tree().current_scene as TutorialRange
		if range != null and range.ready_for_tests and range.player != null:
			break
	if range == null or not range.ready_for_tests or range.player == null:
		_fail("el tutorial no quedó listo")
		_finish(1)
		return

	print("TUTORIAL_READY %s" % range.debug_state())
	var from_name: String = _arg_value("--from")
	if not from_name.is_empty():
		var from_index: int = TutorialCourse.index_of(StringName(from_name))
		if from_index >= 0:
			range.module_index = from_index
			range._begin_module()
			await _settle(range)
	await _settle(range)

	if not await _drive_all(range):
		_finish(1)
		return

	var players_before_leave: int = Game.instance.players.size()
	if players_before_leave != 2:
		_fail("la sesión de entrenamiento no registró los dos jugadores (%d)" % players_before_leave)
		_finish(1)
		return

	range.leave_to_menu()
	var menu: MainMenu = null
	for _j: int in 120:
		await get_tree().process_frame
		menu = get_tree().current_scene as MainMenu
		if menu != null:
			break
	if menu == null:
		_fail("no volvió al menú principal")
		_finish(1)
		return
	if bool(get_tree().root.get_node("TagGame").get("game_active")):
		_fail("TagGame siguió activo al salir")
		code = 1
	if not Game.instance.players.is_empty():
		_fail("quedaron jugadores de entrenamiento en Game (%d)" % Game.instance.players.size())
		code = 1
	if code == 0:
		print("TUTORIAL_SELFTEST_OK")
	_finish(code)


func _check_static() -> void:
	if ResourceLoader.exists("res://ui/how_to_play.tscn") or ResourceLoader.exists("res://ui/how_to_play.gd"):
		_fail("el tutorial de texto sigue en el proyecto")
	var paths: PackedStringArray = get_tree().root.get_node("LevelManager").get_script().get_script_constant_map()["LEVEL_PATHS"]
	for path: String in paths:
		if path.contains("tutorial"):
			_fail("el tutorial está en el selector de mapas: %s" % path)
	if not ResourceLoader.exists("res://tutorial/tutorial_range.tscn"):
		_fail("falta la escena del tutorial")


func _drive_all(range: TutorialRange) -> bool:
	var guard: int = 0
	while not range.finished and guard < TutorialCourse.count() + 2:
		guard += 1
		var id: StringName = range.current_id()
		print("TUTORIAL_DRIVE %s" % String(id))
		var ok: bool = await _drive(range, id)
		if not ok:
			return false
		if range.finished:
			break
		if range.current_id() == id:
			_fail("la estación %s no avanzó" % String(id))
			print(range.debug_state())
			return false
	if not range.finished:
		_fail("el entrenamiento no llegó al final")
		return false
	return true


func _drive(range: TutorialRange, id: StringName) -> bool:
	match id:
		&"move":
			return await _until_advance(range, id, 8.0, func() -> void:
				Input.action_press("move_forward")
			)
		&"camera":
			return await _until_advance(range, id, 4.0, func() -> void:
				_look(range, 900.0, -280.0)
			)
		&"freelook":
			return await _drive_freelook(range)
		&"jump":
			return await _drive_jump(range)
		&"sprint":
			return await _until_advance(range, id, 6.0, func() -> void:
				Input.action_press("move_forward")
				Input.action_press("sprint")
			)
		&"slide":
			return await _drive_slide(range)
		&"climb":
			return await _until_advance(range, id, 8.0, func() -> void:
				Input.action_press("move_forward")
			)
		&"pause":
			return await _drive_pause(range)
		&"character":
			return await _until_advance(range, id, 8.0, func() -> void:
				Input.action_press("move_forward")
			)
		&"gancho":
			return await _drive_gancho(range)
		&"rapido":
			return await _drive_rapido(range)
		&"doble_salto":
			return await _drive_double_jump(range)
		&"bomb":
			return await _drive_bomb(range)
		&"tag":
			return await _until_advance(range, id, 8.0, func() -> void:
				Input.action_press("move_forward")
			)
		&"extra_life":
			return await _until_advance(range, id, 8.0, func() -> void:
				pass
			)
		&"void":
			return await _until_advance(range, id, 8.0, func() -> void:
				Input.action_press("move_forward")
			)
		&"spectator":
			return await _drive_spectator(range)
		_:
			_fail("estación desconocida %s" % String(id))
			return false


func _drive_jump(range: TutorialRange) -> bool:
	var id: StringName = &"jump"
	var started: float = _now()
	var hopped: bool = false
	while range.current_id() == id and _now() - started < 8.0:
		Input.action_press("move_forward")
		Input.action_press("sprint")
		var pit: float = float(range.facility.rooms[range.module_index]["points"]["pit_start"])
		if range.player.is_on_floor() and range.player.global_position.x < pit - 3.5:
			hopped = false
		if not hopped and range.player.is_on_floor() and range.player.global_position.x > pit - 2.4:
			Input.action_press("jump")
			hopped = true
		else:
			Input.action_release("jump")
		await get_tree().physics_frame
	_release_move()
	return _left(range, id, "no cruzó el hueco")


func _drive_slide(range: TutorialRange) -> bool:
	var id: StringName = &"slide"
	var started: float = _now()
	var held: bool = false
	while range.current_id() == id and _now() - started < 6.0:
		Input.action_press("move_forward")
		Input.action_press("sprint")
		var speed: float = Vector2(range.player.velocity.x, range.player.velocity.z).length()
		var lane_x: float = float(range.module_index) * TrainingFacility.CELL + 9.0
		if not held and speed > 8.0 and range.player.is_on_floor() and range.player.global_position.x > lane_x:
			Input.action_press("crouch")
			held = true
		elif held:
			Input.action_press("crouch")
		await get_tree().physics_frame
	_release_move()
	return _left(range, id, "no se deslizó en la franja")


func _drive_freelook(range: TutorialRange) -> bool:
	var id: StringName = &"freelook"
	_hold_alt(true)
	await get_tree().process_frame
	await get_tree().process_frame
	print("TUTORIAL_ALT_DOWN %s" % Input.is_key_pressed(KEY_ALT))
	var started: float = _now()
	while range.current_id() == id and _now() - started < 4.0:
		_hold_alt(true)
		_look(range, 640.0, 30.0)
		await get_tree().physics_frame
	_hold_alt(false)
	return _left(range, id, "la mirada libre no se registró")


func _drive_pause(range: TutorialRange) -> bool:
	var id: StringName = &"pause"
	await _frames(6)
	_send_cancel(range)
	await _frames(8)
	if not PauseMenu.is_open:
		_send_cancel(range)
		await _frames(8)
	if not PauseMenu.is_open:
		_fail("Esc no abrió la pausa")
		return false
	_send_cancel(range)
	return await _wait_left(range, id, 2.0)


func _send_cancel(range: TutorialRange) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.physical_keycode = KEY_ESCAPE
	event.pressed = true
	for node: Node in range.find_children("*", "CanvasLayer", true, false):
		if node is PauseMenu:
			node._input(event)
			return
	Input.parse_input_event(event)


func _left(range: TutorialRange, id: StringName, reason: String) -> bool:
	if range.current_id() == id and not range.finished:
		_fail("%s | %s" % [reason, range.debug_state()])
		return false
	return true


func _drive_gancho(range: TutorialRange) -> bool:
	var id: StringName = &"gancho"
	var started: float = _now()
	while range.current_id() == id and _now() - started < 14.0:
		if not range.player.is_on_floor():
			await get_tree().physics_frame
			continue
		var room: Dictionary = range.facility.rooms[range.module_index]
		var aim: Vector3 = room["points"]["aim"] as Vector3
		if range.player.global_position.x < aim.x - 10.0:
			Input.action_press("move_forward")
			await get_tree().physics_frame
			continue
		_release_move()
		var nudged: bool = await _aim_until_wall(range, aim)
		if not nudged:
			range.aim_at(aim)
		Input.action_press("grapple")
		await get_tree().physics_frame
		Input.action_release("grapple")
		for _wait: int in 40:
			if range.current_id() != id:
				return true
			await get_tree().physics_frame
		await get_tree().physics_frame
	return _left(range, id, "no enganchó la pared")


func _drive_rapido(range: TutorialRange) -> bool:
	var id: StringName = &"rapido"
	var started: float = _now()
	var dashes: int = 0
	var sped: bool = false
	var lane_x: float = float(range.module_index) * TrainingFacility.CELL
	while range.current_id() == id and _now() - started < 10.0:
		var speed: float = Vector2(range.player.velocity.x, range.player.velocity.z).length()
		var in_lane: bool = range.player.global_position.x > lane_x + 16.0 and range.player.global_position.x < lane_x + 24.0
		if not sped:
			Input.action_press("move_forward")
			Input.action_press("sprint")
			if range.player.role == Statics.Role.rapido and range.player.is_on_floor() and speed >= 23.0 and in_lane:
				sped = true
			await get_tree().physics_frame
			continue
		_release_move()
		if dashes < 2 and range.player.is_on_floor():
			Input.action_press("dash")
			await get_tree().physics_frame
			Input.action_release("dash")
			dashes += 1
			for _gap: int in 20:
				if range.current_id() != id:
					return true
				await get_tree().physics_frame
		else:
			await get_tree().physics_frame
	_release_move()
	return _left(range, id, "no corrió ni dasheó")


func _drive_double_jump(range: TutorialRange) -> bool:
	var id: StringName = &"doble_salto"
	var started: float = _now()
	var jumped: bool = false
	while range.current_id() == id and _now() - started < 12.0:
		var room: Dictionary = range.facility.rooms[range.module_index]
		var wall_x: float = float(room["points"]["wall_x"])
		Input.action_press("move_forward")
		Input.action_press("sprint")
		var ready: bool = range.player.role == Statics.Role.doble_salto and range.player.global_position.x > wall_x - 17.0
		if ready and not jumped and range.player.is_on_floor():
			jumped = true
			Input.action_press("jump")
			await get_tree().physics_frame
			Input.action_release("jump")
			for _rise: int in 28:
				Input.action_press("move_forward")
				Input.action_press("sprint")
				await get_tree().physics_frame
			Input.action_press("jump")
			await get_tree().physics_frame
			Input.action_release("jump")
			for _hang: int in 70:
				if range.current_id() != id:
					return true
				Input.action_press("move_forward")
				Input.action_press("sprint")
				await get_tree().physics_frame
		else:
			await get_tree().physics_frame
	return _left(range, id, "no llegó con el doble salto")


func _drive_bomb(range: TutorialRange) -> bool:
	var id: StringName = &"bomb"
	var started: float = _now()
	var shots: int = 0
	while range.current_id() == id and _now() - started < 12.0:
		var room: Dictionary = range.facility.rooms[range.module_index]
		var aim: Vector3 = room["points"]["aim"] as Vector3
		if range.player.role != Statics.Role.doble_vida or range.player.global_position.x < aim.x - 16.0:
			Input.action_press("move_forward")
			await get_tree().physics_frame
			continue
		_release_move()
		range.aim_at(aim + Vector3(0.0, 0.6, 0.0))
		if shots < 4:
			Input.action_press("bomb")
			await get_tree().physics_frame
			Input.action_release("bomb")
			shots += 1
		for _fly: int in 30:
			if range.current_id() != id:
				return true
			await get_tree().physics_frame
	return _left(range, id, "la bomba no pegó en el blanco")


func _drive_spectator(range: TutorialRange) -> bool:
	var id: StringName = &"spectator"
	var started: float = _now()
	var clicked: bool = false
	while range.current_id() == id and not range.finished and _now() - started < 10.0:
		if range._find_spectator() != null and not clicked:
			_click(MOUSE_BUTTON_LEFT)
			clicked = true
		await get_tree().physics_frame
	return await _wait_left(range, id, 3.0)


func _until_advance(range: TutorialRange, id: StringName, seconds: float, tick: Callable) -> bool:
	var started: float = _now()
	while range.current_id() == id and not range.finished and _now() - started < seconds:
		_release_move()
		tick.call()
		await get_tree().physics_frame
	_release_move()
	_hold_alt(false)
	if range.current_id() == id and not range.finished:
		_fail("tiempo agotado en %s" % String(id))
		print(range.debug_state())
		return false
	return true


func _wait_left(range: TutorialRange, id: StringName, seconds: float) -> bool:
	var started: float = _now()
	while range.current_id() == id and not range.finished and _now() - started < seconds:
		await get_tree().physics_frame
	_release_move()
	if range.current_id() == id and not range.finished:
		_fail("no cerró %s" % String(id))
		print(range.debug_state())
		return false
	return true


func _aim_until_wall(range: TutorialRange, point: Vector3) -> bool:
	var offsets: Array[float] = [0.0, 6.0, -6.0, 12.0, -12.0, 18.0, -4.0]
	for extra: float in offsets:
		range.aim_at(point)
		range.player.base_camera_pitch += deg_to_rad(extra)
		range.player._apply_camera_rotation()
		await get_tree().physics_frame
		if _camera_hits_near(range, point, 3.5):
			return true
	return false


func _camera_hits_near(range: TutorialRange, point: Vector3, radius: float) -> bool:
	var camera: Camera3D = range.player.camera_3d
	var from: Vector3 = camera.global_position
	var dir: Vector3 = -camera.global_basis.z
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, from + dir * 40.0, 1, [range.player.get_rid()]
	)
	var hit: Dictionary = range.player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	return (hit["position"] as Vector3).distance_to(point) <= radius


func _look(range: TutorialRange, rel_x: float, rel_y: float) -> void:
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(rel_x, rel_y)
	range.player._input(motion)


func _hold_alt(down: bool) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_ALT
	key.keycode = KEY_ALT
	key.pressed = down
	Input.parse_input_event(key)


func _tap_key(code: Key) -> void:
	var down := InputEventKey.new()
	down.physical_keycode = code
	down.keycode = code
	down.pressed = true
	Input.parse_input_event(down)
	var up := InputEventKey.new()
	up.physical_keycode = code
	up.keycode = code
	up.pressed = false
	Input.parse_input_event(up)


func _click(button: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	range_click(event)


func range_click(event: InputEventMouseButton) -> void:
	var range: TutorialRange = get_tree().current_scene as TutorialRange
	if range != null:
		range._input(event)


func _release_move() -> void:
	for action: StringName in [
		&"move_forward", &"move_backward", &"move_left", &"move_right",
		&"sprint", &"jump", &"crouch", &"dash", &"bomb", &"grapple",
	]:
		Input.action_release(action)


func _settle(range: TutorialRange) -> void:
	for _i: int in 20:
		await get_tree().physics_frame
		if range.player.is_on_floor():
			return


func _frames(count: int) -> void:
	for _i: int in count:
		await get_tree().process_frame


func _arg_value(flag: String) -> String:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var index: int = args.find(flag)
	if index < 0 or index + 1 >= args.size():
		return ""
	return args[index + 1]


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _fail(reason: String) -> void:
	_failed = true
	_reason = reason
	printerr("TUTORIAL_SELFTEST_FAIL %s" % reason)


func _finish(code: int) -> void:
	_release_move()
	get_tree().quit(code)
