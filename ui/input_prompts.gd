class_name InputPrompts
extends RefCounted
## nombres legibles de las acciones reales del InputMap
## la mirada libre no pasa por una acción, Player lee la tecla Alt directamente


static func action_label(action: StringName) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if not InputMap.has_action(action):
		return String(action)
	for event: InputEvent in InputMap.action_get_events(action):
		var label: String = _event_label(event)
		if label != "" and not parts.has(label):
			parts.append(label)
	if parts.is_empty():
		return String(action)
	var text: String = ""
	for index: int in parts.size():
		if index > 0:
			text += " o "
		text += parts[index]
	return text


static func move_keys() -> String:
	return "%s %s %s %s" % [
		action_label(&"move_forward"),
		action_label(&"move_left"),
		action_label(&"move_backward"),
		action_label(&"move_right"),
	]


static func pause_controls_bbcode() -> String:
	var move: String = move_keys()
	var jump: String = action_label(&"jump")
	var sprint: String = action_label(&"sprint")
	var slide: String = action_label(&"crouch")
	var grapple: String = action_label(&"grapple")
	var dash: String = action_label(&"dash")
	var bomb: String = action_label(&"bomb")
	var text: String = ""
	text += "[font_size=26][color=#FFD23F]Controles[/color][/font_size]\n"
	text += "[b]%s[/b]  moverse\n" % move
	text += "[b]Mouse[/b]  cámara    [b]Alt[/b]  mirar sin girar el cuerpo\n"
	text += "[b]%s[/b]  saltar    [b]%s[/b]  correr    [b]%s[/b]  deslizarse\n" % [jump, sprint, slide]
	text += "Un borde bajo se trepa solo al llegar a él.\n\n"
	text += "[font_size=26][color=#FFD23F]Roles[/color][/font_size]\n"
	text += "[b]Gancho[/b]  %s engancha y te tira hacia la superficie.\n" % grapple
	text += "[b]Rápido[/b]  corre más. %s hace dash (5 cargas).\n" % dash
	text += "[b]Doble salto[/b]  un salto extra en el aire.\n"
	text += "[b]Doble vida[/b]  aguanta la primera explosión. %s lanza una bomba que empuja.\n\n" % bomb
	text += "[font_size=26][color=#FFD23F]Partida[/color][/font_size]\n"
	text += "Quien lleva la bomba se la pasa al tocar a otro. El tiempo no se reinicia.\n"
	text += "En 0 explota y queda afuera. Gana el último en pie.\n"
	text += "En Sky islands, caer al vacío te deja la bomba.\n"
	text += "Si explotas, el clic izquierdo o derecho cambia a quién miras.\n"
	return text


static func _event_label(event: InputEvent) -> String:
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		return _key_name(code)
	if event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event as InputEventMouseButton
		match mouse.button_index:
			MOUSE_BUTTON_LEFT:
				return "Clic izquierdo"
			MOUSE_BUTTON_RIGHT:
				return "Clic derecho"
			MOUSE_BUTTON_MIDDLE:
				return "Clic medio"
			_:
				return "Mouse %d" % mouse.button_index
	return ""


static func _key_name(code: Key) -> String:
	if code == KEY_NONE:
		return ""
	if code == KEY_SPACE:
		return "Espacio"
	if code == KEY_ESCAPE:
		return "Esc"
	if code == KEY_SHIFT:
		return "Shift"
	if code == KEY_CTRL:
		return "Ctrl"
	if code == KEY_ALT:
		return "Alt"
	if code == KEY_TAB:
		return "Tab"
	if code == KEY_ENTER or code == KEY_KP_ENTER:
		return "Enter"
	return OS.get_keycode_string(code)
