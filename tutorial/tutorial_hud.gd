class_name TutorialHud
extends CanvasLayer
## indicaciones cortas del entrenamiento


const THEME_PATH := "res://scenes/lobby/lobby_theme.tres"

var _title: Label
var _objective: Label
var _hint: Label
var _progress: ProgressBar
var _count: Label
var _list: VBoxContainer
var _flash: Label
var _flash_time: float = 0.0
var _finale: Control
var _rows: Array[Label] = []
var _leave: Callable = Callable()


func _ready() -> void:
	layer = 30
	_build()


func _process(delta: float) -> void:
	if _flash_time > 0.0:
		_flash_time -= delta
		_flash.visible = true
		_flash.modulate.a = clampf(_flash_time / 0.25, 0.0, 1.0)
	else:
		_flash.visible = false


func bind_leave(callback: Callable) -> void:
	_leave = callback


func set_station(index: int, objective: String, hint: String) -> void:
	_title.text = TutorialCourse.title_at(index)
	_objective.text = objective
	_hint.text = hint
	_count.text = "%d / %d" % [index + 1, TutorialCourse.count()]
	_progress.max_value = TutorialCourse.count()
	_progress.value = index
	_mark_rows(index, false)


func set_objective(objective: String) -> void:
	_objective.text = objective


func flash(text: String) -> void:
	_flash.text = text
	_flash_time = 0.7
	_flash.modulate.a = 1.0
	_flash.visible = true


func show_finale() -> void:
	_progress.value = TutorialCourse.count()
	_count.text = "%d / %d" % [TutorialCourse.count(), TutorialCourse.count()]
	_mark_rows(TutorialCourse.count(), true)
	_title.text = "Listo"
	_objective.text = "Completaste el entrenamiento."
	_hint.text = "Esc también abre la pausa si quieres salir."
	_finale.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _mark_rows(current: int, all_done: bool) -> void:
	for index: int in _rows.size():
		var row: Label = _rows[index]
		if all_done or index < current:
			row.text = "✓  %s" % TutorialCourse.title_at(index)
			row.modulate = Color(0.45, 1.0, 0.55)
		elif index == current:
			row.text = "►  %s" % TutorialCourse.title_at(index)
			row.modulate = Color(1.0, 0.86, 0.25)
		else:
			row.text = "    %s" % TutorialCourse.title_at(index)
			row.modulate = Color(1, 1, 1, 0.45)


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(THEME_PATH):
		root.theme = load(THEME_PATH) as Theme
	add_child(root)

	var top := PanelContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.offset_left = -340.0
	top.offset_top = 12.0
	top.offset_right = 340.0
	top.offset_bottom = 168.0
	top.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.07, 0.1, 0.82), Color(1.0, 0.82, 0.2)))
	root.add_child(top)

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	top.add_child(box)

	_count = _label("", 16, Color(1, 1, 1, 0.7))
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_count)

	_title = _label("", 28, Color(1.0, 0.86, 0.25))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)

	_objective = _label("", 20, Color.WHITE)
	_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_objective)

	_hint = _label("", 16, Color(0.75, 0.95, 1.0))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_hint)

	_progress = ProgressBar.new()
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress.show_percentage = false
	_progress.custom_minimum_size = Vector2(0, 14)
	box.add_child(_progress)

	var side := PanelContainer.new()
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	side.offset_left = -250.0
	side.offset_top = 52.0
	side.offset_right = -12.0
	side.offset_bottom = 520.0
	side.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.07, 0.1, 0.72), Color(0.15, 0.85, 1.0)))
	root.add_child(side)

	_list = VBoxContainer.new()
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_theme_constant_override("separation", 1)
	side.add_child(_list)
	for index: int in TutorialCourse.count():
		var row := _label(TutorialCourse.title_at(index), 15, Color.WHITE)
		_list.add_child(row)
		_rows.append(row)

	var keys := _label("R  repetir estación     Esc  pausa", 16, Color(1, 1, 1, 0.85))
	keys.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	keys.offset_top = -36.0
	keys.offset_bottom = -12.0
	keys.offset_left = -220.0
	keys.offset_right = 220.0
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(keys)

	_flash = _label("LISTO", 64, Color(0.5, 1.0, 0.45))
	_flash.set_anchors_preset(Control.PRESET_CENTER)
	_flash.offset_top = -80.0
	_flash.offset_bottom = 20.0
	_flash.offset_left = -200.0
	_flash.offset_right = 200.0
	_flash.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_flash.visible = false
	root.add_child(_flash)

	_finale = _build_finale()
	root.add_child(_finale)


func _build_finale() -> Control:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.visible = false
	dim.mouse_filter = Control.MOUSE_FILTER_STOP

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.07, 0.07, 0.11, 0.96), Color(1.0, 0.82, 0.2)))
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var title := _label("Entrenamiento completo", 32, Color(1.0, 0.86, 0.25))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var body := _label(
		"Ya practicaste el movimiento, los cuatro roles y la bomba.\nCuando armes una partida, eso es lo que vas a usar.",
		18,
		Color.WHITE
	)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(520, 70)
	box.add_child(body)

	var button := Button.new()
	button.text = "Volver al menú"
	button.custom_minimum_size = Vector2(280, 48)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(func() -> void:
		if _leave.is_valid():
			_leave.call()
	)
	box.add_child(button)
	return dim


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("outline_size", 6)
	return label


func _panel_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(14)
	style.set_border_width_all(3)
	style.border_color = border
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style
