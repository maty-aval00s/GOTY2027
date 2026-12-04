class_name PauseMenu
extends CanvasLayer
## Menú de pausa (Esc). Es multijugador, así que NO pausa el juego:
## solo muestra el menú, libera el mouse y bloquea el input del jugador local.
## Uso (en match.gd): add_child(PauseMenu.new())

const THEME_PATH: String = "res://scenes/lobby/lobby_theme.tres"

## true mientras el menú está abierto. Player y SpectatorCamera lo revisan
## para ignorar el input.
static var is_open: bool = false

var _root: Control
var _main_box: VBoxContainer
var _controls_box: VBoxContainer
var _continue_button: Button
var _prev_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_CAPTURED


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_root.visible = false
	is_open = false


func _exit_tree() -> void:
	is_open = false


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if not is_open:
			open()
		elif _controls_box.visible:
			_show_main()
		else:
			close()
		get_viewport().set_input_as_handled()


func open() -> void:
	is_open = true
	_prev_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_root.visible = true
	_show_main()


func close() -> void:
	is_open = false
	_root.visible = false
	Input.mouse_mode = _prev_mouse_mode


# ============================================================
# Acciones
# ============================================================

func _on_continue() -> void:
	close()


func _on_controls() -> void:
	_main_box.visible = false
	_controls_box.visible = true


func _show_main() -> void:
	_controls_box.visible = false
	_main_box.visible = true
	_continue_button.grab_focus()


func _on_exit() -> void:
	is_open = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# Cierra la conexión y vuelve al menú. Si sale el host, los demás
	# reciben "servidor desconectado"; si sale un cliente, TagGame lo saca.
	Lobby.instance.go_to_menu()


# ============================================================
# UI (construida por código, no necesita .tscn)
# ============================================================

func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	if ResourceLoader.exists(THEME_PATH):
		_root.theme = load(THEME_PATH) as Theme
	add_child(_root)

	# Fondo oscuro
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.07, 0.11, 0.95)
	style.set_corner_radius_all(18)
	style.set_border_width_all(4)
	style.border_color = Color("#FFD23F")
	style.content_margin_left = 48
	style.content_margin_right = 48
	style.content_margin_top = 32
	style.content_margin_bottom = 32
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var stack: VBoxContainer = VBoxContainer.new()
	panel.add_child(stack)

	# --- Menú principal de pausa ---
	_main_box = VBoxContainer.new()
	_main_box.add_theme_constant_override("separation", 16)
	stack.add_child(_main_box)

	var title: Label = Label.new()
	title.text = "Pausa"
	title.theme_type_variation = &"Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_main_box.add_child(title)

	var note: Label = Label.new()
	note.text = "La partida sigue corriendo"
	note.add_theme_font_size_override("font_size", 18)
	note.modulate = Color(1, 1, 1, 0.7)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_main_box.add_child(note)

	_continue_button = _make_button("Continuar", _on_continue)
	_main_box.add_child(_continue_button)
	_main_box.add_child(_make_button("Controles", _on_controls))
	_main_box.add_child(_make_button("Salir al menú", _on_exit))

	# --- Panel de controles ---
	_controls_box = VBoxContainer.new()
	_controls_box.add_theme_constant_override("separation", 16)
	_controls_box.visible = false
	stack.add_child(_controls_box)

	var body: RichTextLabel = RichTextLabel.new()
	body.bbcode_enabled = true
	body.scroll_active = true
	body.custom_minimum_size = Vector2(760, 420)
	body.add_theme_font_size_override("normal_font_size", 18)
	body.add_theme_font_size_override("bold_font_size", 18)
	body.text = HowToPlay.build_text()
	_controls_box.add_child(body)

	_controls_box.add_child(_make_button("Volver", _show_main))


func _make_button(text: String, callback: Callable) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 0)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(callback)
	return b
