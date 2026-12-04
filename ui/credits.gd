class_name Credits
extends Control

@onready var back_button: Button = %BackButton

func _ready() -> void:
	AudioManager.play_music(&"menu")
	back_button.pressed.connect(func() -> void:
		AudioManager.play_ui(&"ui_back")
		get_tree().change_scene_to_file("res://ui/main_menu.tscn")
	)
