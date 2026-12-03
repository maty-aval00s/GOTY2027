extends Area3D

signal player_fell(player: Player)

func _ready() -> void:
	# All peers detect so SFX can play locally; game logic stays server-side in islands.gd.
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	print("Entró: ", body.name)
	var player := body as Player
	if player == null:
		return
	player_fell.emit(player)

