class_name HowToPlay
extends Control

const MAIN_MENU_PATH: String = "res://ui/main_menu.tscn"

@onready var body: RichTextLabel = %Body
@onready var back_button: Button = %BackButton


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.play_music(&"menu")
	body.text = build_text()
	back_button.pressed.connect(_go_back)
	back_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_go_back()


func _go_back() -> void:
	AudioManager.play_ui(&"ui_back")
	get_tree().change_scene_to_file(MAIN_MENU_PATH)


static func build_text() -> String:
	var t: String = ""

	t += "[font_size=30][color=#FFD23F]Objetivo[/color][/font_size]\n"
	t += "Al inicio de cada ronda un jugador al azar recibe la [b]bomba[/b]. "
	t += "Toca a otro jugador para pasársela. El temporizador [b]no se reinicia[/b] al pasarla: "
	t += "cuando llega a 0, explota quien la tenga y queda eliminado. "
	t += "Las rondas se repiten hasta que queda [b]un solo sobreviviente[/b], que gana la partida.\n"
	t += "Si te eliminan, pasas a modo espectador (clic izquierdo / derecho para cambiar de jugador).\n\n"

	t += "[font_size=30][color=#FFD23F]Controles[/color][/font_size]\n"
	t += "[b]W A S D[/b]  Moverse\n"
	t += "[b]Mouse[/b]  Mover la cámara    [b]Alt[/b] (mantener)  Mirar alrededor sin girar\n"
	t += "[b]Espacio[/b]  Saltar\n"
	t += "[b]Shift[/b]  Correr\n"
	t += "[b]Ctrl[/b]  Deslizarse\n"
	t += "Salta hacia un borde para [b]treparlo[/b] automáticamente.\n\n"

	t += "[font_size=30][color=#FFD23F]Roles[/color][/font_size]\n"
	t += "Cada jugador elige un rol en el lobby:\n"
	t += "[b][color=#7FDBFF]Gancho[/color][/b]  [b]E[/b] o [b]clic izquierdo[/b] dispara un gancho que te tira hacia la superficie apuntada.\n"
	t += "[b][color=#7FDBFF]Rápido[/color][/b]  Corre un 25% más rápido. [b]Q[/b] hace un dash (5 cargas que se recargan solas).\n"
	t += "[b][color=#7FDBFF]Doble salto[/color][/b]  Puede saltar una vez más en el aire.\n"
	t += "[b][color=#7FDBFF]Doble vida[/color][/b]  Sobrevive a la primera explosión (recupera tiempo extra). "
	t += "[b]V[/b] lanza una bomba que empuja a los jugadores cercanos.\n\n"

	t += "[font_size=30][color=#FFD23F]Mapas[/color][/font_size]\n"
	t += "El host elige el mapa en el lobby. En [b]Sky islands[/b], si caes al vacío reapareces... "
	t += "[b]pero ahora la llevas tú[/b].\n\n"

	t += "[font_size=30][color=#FFD23F]Cómo empezar[/color][/font_size]\n"
	t += "Un jugador elige [b]Host[/b] y los demás [b]Join[/b] con su IP. "
	t += "Cuando todos eligieron rol y marcaron [b]listo[/b], la partida comienza."

	return t
