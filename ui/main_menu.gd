class_name MainMenu
extends Control


@onready var host: Button = %Host
@onready var join: Button = %Join
@onready var how_to_play: Button = %HowToPlay
@onready var credits: Button = %Credits
@onready var quit: Button = %Quit


func _ready() -> void:
	if Game.instance.multiplayer_test:
		get_tree().change_scene_to_file("res://scenes/lobby/lobby_test.tscn")
		return

	AudioManager.play_music(&"menu")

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
	how_to_play.pressed.connect(func() -> void:
		AudioManager.play_ui(&"ui_click")
		get_tree().change_scene_to_file("res://ui/how_to_play.tscn")
	)
	credits.pressed.connect(func() -> void:
		AudioManager.play_ui(&"ui_click")
		get_tree().change_scene_to_file("res://ui/credits.tscn")
	)

	_build_volume_panel()
	host.grab_focus()


func _build_volume_panel() -> void:
	var panel: VBoxContainer = VBoxContainer.new()
	panel.name = "VolumePanel"
	panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	panel.grow_horizontal = Control.GROW_DIRECTION_END
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_left = 20.0
	panel.offset_top = -92.0
	panel.offset_right = 340.0
	panel.offset_bottom = -16.0
	panel.add_theme_constant_override("separation", 2)
	panel.add_theme_font_size_override("font_size", 18)
	add_child(panel)

	var title: Label = Label.new()
	title.text = "Audio"
	title.add_theme_font_size_override("font_size", 20)
	panel.add_child(title)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 4)
	panel.add_child(grid)

	_add_volume_slider(grid, "Master", AudioManager.BUS_MASTER)
	_add_volume_slider(grid, "Music", AudioManager.BUS_MUSIC)
	_add_volume_slider(grid, "SFX", AudioManager.BUS_SFX)
	_add_volume_slider(grid, "UI", AudioManager.BUS_UI)


func _add_volume_slider(parent: Control, label_text: String, bus: StringName) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(row)

	var label: Label = Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 58.0
	label.add_theme_font_size_override("font_size", 16)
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
