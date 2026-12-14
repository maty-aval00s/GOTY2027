class_name MainMenu
extends Control


@onready var host: Button = %Host
@onready var join: Button = %Join
@onready var tutorial: Button = %Tutorial
@onready var credits: Button = %Credits
@onready var quit: Button = %Quit
@onready var title: Label = %Title
@onready var logo: TextureRect = %Logo
@onready var top_tag: Label = %TopTag
@onready var subtitle: Label = %Subtitle

var _mlg: MlgBackdrop
var _logo_spin: float = 0.0


func _ready() -> void:
	if Game.instance.multiplayer_test:
		get_tree().change_scene_to_file("res://scenes/lobby/lobby_test.tscn")
		return

	AudioManager.play_music(&"menu")
	_mlg = MlgBackdrop.ensure_on(self)

	quit.pressed.connect(func() -> void:
		AudioManager.play_ui(&"ui_click")
		get_tree().quit()
	)
	host.pressed.connect(func() -> void:
		AudioManager.play_ui(&"ui_click")
		get_tree().change_scene_to_file("res://scenes/lobby/host_screen.tscn")
	)
	join.pressed.connect(func() -> void:
		AudioManager.play_ui(&"ui_click")
		get_tree().change_scene_to_file("res://scenes/lobby/join_screen.tscn")
	)
	tutorial.pressed.connect(func() -> void:
		AudioManager.play_ui(&"ui_click")
		get_tree().change_scene_to_file("res://tutorial/tutorial_range.tscn")
	)
	credits.pressed.connect(func() -> void:
		AudioManager.play_ui(&"ui_click")
		get_tree().change_scene_to_file("res://ui/credits.tscn")
	)

	_build_volume_panel()
	host.grab_focus()


func _process(delta: float) -> void:
	if title == null:
		return
	var t: float = Time.get_ticks_msec() * 0.001
	title.add_theme_color_override("font_color", Color.from_hsv(fmod(t * 0.25, 1.0), 1.0, 1.0))
	title.add_theme_color_override("font_outline_color", Color.from_hsv(fmod(t * 0.25 + 0.5, 1.0), 1.0, 1.0))
	top_tag.modulate = Color.from_hsv(fmod(t * 0.4, 1.0), 1.0, 1.0)
	subtitle.rotation = sin(t * 3.0) * 0.05
	_logo_spin += delta * 1.6
	logo.rotation = sin(_logo_spin) * 0.12
	logo.pivot_offset = logo.size * 0.5


func _build_volume_panel() -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "VolumePanel"
	panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	panel.grow_horizontal = Control.GROW_DIRECTION_END
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_left = 16.0
	panel.offset_top = -150.0
	panel.offset_right = 340.0
	panel.offset_bottom = -16.0
	add_child(panel)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)

	var title_label: Label = Label.new()
	title_label.text = "AUDIO MIX (DEW TIER)"
	title_label.add_theme_font_size_override("font_size", 22)
	title_label.add_theme_color_override("font_color", Color(0.22, 1.0, 0.18, 1.0))
	box.add_child(title_label)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)

	_add_volume_slider(grid, "MASTER", AudioManager.BUS_MASTER)
	_add_volume_slider(grid, "MUSIC", AudioManager.BUS_MUSIC)
	_add_volume_slider(grid, "SFX", AudioManager.BUS_SFX)
	_add_volume_slider(grid, "UI", AudioManager.BUS_UI)


func _add_volume_slider(parent: Control, label_text: String, bus: StringName) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(row)

	var label: Label = Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 72.0
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color(1.0, 0.05, 0.85, 1.0))
	row.add_child(label)

	var slider: HSlider = HSlider.new()
	slider.custom_minimum_size = Vector2(96.0, 18.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.value = AudioManager.get_bus_volume(bus)
	slider.value_changed.connect(func(v: float) -> void:
		AudioManager.set_bus_volume(bus, v)
	)
	row.add_child(slider)
