class_name TrainingFacility
extends Node3D
## campo de entrenamiento linea


const CELL := 32.0
const ROOM_Z := 16.0
const HALF_Z := 8.0
const WALL_H := 11.0

const BRICK_TEX := "res://assets/textures/Bricks/Bricks_01-128x128.png"
const TILE_TEX := "res://assets/textures/Tile/Tile_04-128x128.png"
const WOOD_TEX := "res://assets/textures/Wood/Wood_05-128x128.png"
const LAVA_TEX := "res://assets/textures/minecraft_lava.jpg"

var rooms: Array[Dictionary] = []

var _brick: StandardMaterial3D
var _tile: StandardMaterial3D
var _wood: StandardMaterial3D
var _lava: StandardMaterial3D
var _gold: StandardMaterial3D
var _cyan: StandardMaterial3D
var _magenta: StandardMaterial3D
var _dark: StandardMaterial3D
var _concrete: StandardMaterial3D


func build() -> void:
	_brick = _textured(BRICK_TEX, Color(0.72, 0.7, 0.66))
	_tile = _textured(TILE_TEX, Color(0.55, 0.58, 0.62))
	_wood = _textured(WOOD_TEX, Color(0.85, 0.72, 0.48))
	_lava = _textured(LAVA_TEX, Color(1, 0.55, 0.2))
	_lava.emission_enabled = true
	_lava.emission = Color(1.0, 0.35, 0.05)
	_lava.emission_energy_multiplier = 0.8
	_gold = _emissive(Color(1.0, 0.78, 0.15))
	_cyan = _emissive(Color(0.15, 0.9, 1.0))
	_magenta = _emissive(Color(1.0, 0.12, 0.75))
	_dark = _emissive(Color(0.08, 0.09, 0.12))
	_concrete = _textured(TILE_TEX, Color(0.28, 0.3, 0.34))
	_build_environment()
	for index: int in TutorialCourse.count():
		_build_room(index)


func _build_environment() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-46, -32, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-18, 140, 0)
	fill.light_energy = 0.35
	fill.shadow_enabled = false
	add_child(fill)

	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.08, 0.12, 0.2)
	sky_mat.sky_horizon_color = Color(0.55, 0.32, 0.18)
	sky_mat.ground_bottom_color = Color(0.05, 0.05, 0.06)
	sky_mat.ground_horizon_color = Color(0.18, 0.14, 0.12)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.66, 0.74)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	world.environment = env
	add_child(world)


func _build_room(index: int) -> void:
	var id: StringName = TutorialCourse.IDS[index]
	var x0: float = index * CELL
	var x1: float = x0 + CELL
	var gap := Vector2(-1, -1)
	if id == &"jump":
		gap = Vector2(x0 + 13.0, x0 + 17.6)
	elif id == &"void":
		gap = Vector2(x0 + 12.0, x0 + 20.0)

	var room: Dictionary = {
		"id": id,
		"spawn": Vector3(x0 + 4.0, 0.25, 0.0),
		"gate": null,
		"void_area": null,
		"zones": {},
		"points": {},
	}
	_shell(index, x0, x1, gap, room)
	_sign(Vector3(x0 + 4.2, 3.4, -5.6), TutorialCourse.title_at(index))
	_decal(Vector3((x0 + x1) * 0.5, 0.045, 0.0), Vector3(CELL - 6.0, 0.04, 0.28), _gold)
	_props(x0, x1, gap)

	match id:
		&"move":
			_goal_pad(room, Vector3(x0 + 24.0, 1.2, 0.0), Vector3(5.0, 2.4, 5.0), _gold, "beacon")
			_sign(Vector3(x0 + 24.0, 2.6, 0.0), "META")
		&"camera":
			_pillar(Vector3(x0 + 18.0, 1.5, -4.5), _cyan)
			_pillar(Vector3(x0 + 22.0, 2.2, 4.2), _magenta)
			_pillar(Vector3(x0 + 26.0, 1.2, 0.0), _gold)
		&"freelook":
			_pillar(Vector3(x0 + 16.0, 1.6, -5.0), _cyan)
			_pillar(Vector3(x0 + 16.0, 1.6, 5.0), _magenta)
		&"jump":
			_lava_pit(gap)
			_goal_pad(room, Vector3(x0 + 24.0, 1.1, 0.0), Vector3(16.0, 2.2, 12.0), _cyan, "landing")
			room["points"]["pit_start"] = gap.x
			_sign(Vector3(gap.x - 1.2, 2.2, 0.0), "SALTA")
		&"sprint":
			_goal_pad(room, Vector3(x0 + 22.0, 1.1, 0.0), Vector3(6.0, 2.2, 8.0), _gold, "sprint")
			_decal(Vector3(x0 + 22.0, 0.05, 0.0), Vector3(6.0, 0.05, 8.0), _gold)
		&"slide":
			_goal_pad(room, Vector3(x0 + 17.0, 1.1, 0.0), Vector3(18.0, 2.2, 6.0), _cyan, "slide")
			_decal(Vector3(x0 + 17.0, 0.05, 0.0), Vector3(18.0, 0.05, 3.2), _cyan)
			_limbo_bar(x0 + 14.0)
			_limbo_bar(x0 + 18.0)
			_limbo_bar(x0 + 22.0)
		&"climb":
			_climb_block(x0, room)
		&"pause":
			_sign(Vector3(x0 + 16.0, 3.2, 0.0), "ESC")
		&"character":
			_character_pad(room, Vector3(x0 + 13.0, 0.0, 0.0), _cyan, "CLASSIC", "classic")
			_character_pad(room, Vector3(x0 + 22.0, 0.0, 0.0), _magenta, "TUNG TUNG", "tung")
		&"gancho":
			_role_pad(room, Vector3(x0 + 8.5, 0.0, 0.0), "GANCHO")
			_grapple_tower(x0, room)
		&"rapido":
			_role_pad(room, Vector3(x0 + 8.5, 0.0, 0.0), "RÁPIDO")
			_goal_pad(room, Vector3(x0 + 20.0, 1.1, 0.0), Vector3(8.0, 2.2, 8.0), _gold, "speed")
			_decal(Vector3(x0 + 20.0, 0.05, 0.0), Vector3(8.0, 0.05, 6.0), _gold)
			_sign(Vector3(x0 + 26.0, 2.4, 0.0), "DASH")
		&"doble_salto":
			_role_pad(room, Vector3(x0 + 8.0, 0.0, 0.0), "DOBLE SALTO")
			_high_platform(x0, room)
		&"bomb":
			_role_pad(room, Vector3(x0 + 8.5, 0.0, 0.0), "DOBLE VIDA")
			room["points"]["aim"] = Vector3(x1 - 0.8, 2.6, 0.0)
			_sign(Vector3(x1 - 1.4, 4.6, 0.0), "BLANCO")
		&"tag":
			room["points"]["dummy"] = Vector3(x0 + 16.0, 0.25, 0.0)
			_sign(Vector3(x0 + 16.0, 3.0, 0.0), "RIVAL")
		&"extra_life":
			_sign(Vector3(x0 + 16.0, 3.2, 0.0), "AGUANTA")
		&"void":
			_lava_pit(gap)
			room["points"]["respawn"] = Vector3(x0 + 25.0, 0.25, 0.0)
			room["void_area"] = _void_volume(gap)
			_sign(Vector3(gap.x - 1.0, 2.4, 0.0), "VACÍO")
		&"spectator":
			room["points"]["dummy"] = Vector3(x0 + 18.0, 0.25, 4.6)
			_pen(Vector3(x0 + 18.0, 0.0, 4.6))
			_sign(Vector3(x0 + 18.0, 3.4, 4.6), "RIVAL")

	rooms.append(room)


func _shell(index: int, x0: float, x1: float, gap: Vector2, room: Dictionary) -> void:
	var mid_x: float = (x0 + x1) * 0.5
	if gap.x < 0.0:
		_body(self, Vector3(mid_x, -0.25, 0.0), Vector3(CELL, 0.5, ROOM_Z), _tile)
	else:
		var left_end: float = gap.x
		var right_start: float = gap.y
		var left_len: float = left_end - x0
		var right_len: float = x1 - right_start
		_body(self, Vector3(x0 + left_len * 0.5, -0.25, 0.0), Vector3(left_len, 0.5, ROOM_Z), _tile)
		_body(self, Vector3(right_start + right_len * 0.5, -0.25, 0.0), Vector3(right_len, 0.5, ROOM_Z), _tile)
		# Contención bajo el piso. La tapa queda por debajo del suelo para que no sea un puente.
		_body(self, Vector3((gap.x + gap.y) * 0.5, -2.6, HALF_Z - 0.25), Vector3(gap.y - gap.x, 3.2, 0.5), _concrete)
		_body(self, Vector3((gap.x + gap.y) * 0.5, -2.6, -HALF_Z + 0.25), Vector3(gap.y - gap.x, 3.2, 0.5), _concrete)

	_body(self, Vector3(mid_x, WALL_H * 0.5, HALF_Z), Vector3(CELL, WALL_H, 0.6), _brick)
	_body(self, Vector3(mid_x, WALL_H * 0.5, -HALF_Z), Vector3(CELL, WALL_H, 0.6), _brick)
	_body(self, Vector3(mid_x, WALL_H + 0.25, 0.0), Vector3(CELL, 0.5, ROOM_Z + 0.6), _dark)

	if index == 0:
		_body(self, Vector3(x0, WALL_H * 0.5, 0.0), Vector3(0.6, WALL_H, ROOM_Z), _brick)

	# Tabique con puerta. La puerta se tapa con la barrera de la sala.
	var door_w: float = 4.0
	var door_h: float = 4.3
	var side_w: float = (ROOM_Z - door_w) * 0.5
	var side_center: float = door_w * 0.5 + side_w * 0.5
	_body(self, Vector3(x1, WALL_H * 0.5, side_center), Vector3(0.6, WALL_H, side_w), _brick)
	_body(self, Vector3(x1, WALL_H * 0.5, -side_center), Vector3(0.6, WALL_H, side_w), _brick)
	var lintel_h: float = WALL_H - door_h
	_body(self, Vector3(x1, door_h + lintel_h * 0.5, 0.0), Vector3(0.6, lintel_h, door_w), _brick)

	var gate := Node3D.new()
	gate.name = "Gate%d" % index
	add_child(gate)
	_body(gate, Vector3(x1 - 0.15, door_h * 0.5, 0.0), Vector3(0.45, door_h, door_w - 0.05), _magenta)
	room["gate"] = gate


func _props(x0: float, x1: float, gap: Vector2) -> void:
	var spots: Array[Vector3] = [
		Vector3(x0 + 10.0, 0.45, 5.4),
		Vector3(x0 + 20.0, 0.45, -5.4),
	]
	for spot: Vector3 in spots:
		if gap.x >= 0.0 and spot.x > gap.x - 1.0 and spot.x < gap.y + 1.0:
			continue
		if spot.x > x1 - 2.0:
			continue
		_body(self, spot, Vector3(1.1, 0.9, 1.1), _wood)


func _climb_block(x0: float, room: Dictionary) -> void:
	# cara de 1.25 m en todo el ancho
	var face_x: float = x0 + 14.0
	_body(self, Vector3(face_x + 8.0, 0.625, 0.0), Vector3(16.4, 1.25, ROOM_Z + 0.4), _concrete)
	_body(self, Vector3(face_x, 0.625, 0.0), Vector3(0.28, 1.25, ROOM_Z + 0.4), _gold)
	room["points"]["wall_x"] = face_x
	_sign(Vector3(face_x - 1.2, 2.4, 0.0), "BORDE")


func _grapple_tower(x0: float, room: Dictionary) -> void:
	var wall_x: float = x0 + 24.0
	# plataforma donde termina el tiro, la cara dorada es el blanco
	_body(self, Vector3(wall_x - 1.7, 5.15, 0.0), Vector3(3.6, 0.35, ROOM_Z + 0.4), _concrete)
	_body(self, Vector3(wall_x + 0.45, WALL_H * 0.5, 0.0), Vector3(0.9, WALL_H, ROOM_Z + 0.4), _gold)
	room["points"]["wall_x"] = wall_x
	room["points"]["aim"] = Vector3(wall_x, 6.4, 0.0)
	_sign(Vector3(wall_x - 2.2, 6.6, 0.0), "ENGANCHA")


func _high_platform(x0: float, room: Dictionary) -> void:
	# 6 m y lejos del arranque
	var face_x: float = x0 + 24.0
	_body(self, Vector3(face_x + 4.0, 3.0, 0.0), Vector3(8.0, 6.0, ROOM_Z + 0.4), _brick)
	room["points"]["wall_x"] = face_x
	_decal(Vector3(face_x - 16.5, 0.06, 0.0), Vector3(1.6, 0.05, 2.6), _cyan)
	_sign(Vector3(face_x - 15.2, 2.5, 0.0), "DOBLE")


func _pen(center: Vector3) -> void:
	var height: float = 6.2
	_body(self, center + Vector3(0, height * 0.5, 1.6), Vector3(3.4, height, 0.3), _brick)
	_body(self, center + Vector3(0, height * 0.5, -1.6), Vector3(3.4, height, 0.3), _brick)
	_body(self, center + Vector3(1.6, height * 0.5, 0), Vector3(0.3, height, 3.4), _brick)
	_body(self, center + Vector3(-1.6, height * 0.5, 0), Vector3(0.3, height, 3.4), _brick)


func _lava_pit(gap: Vector2) -> void:
	_decal(Vector3((gap.x + gap.y) * 0.5, -3.2, 0.0), Vector3(gap.y - gap.x, 0.2, ROOM_Z - 1.4), _lava)


func _void_volume(gap: Vector2) -> Area3D:
	var area := Area3D.new()
	area.name = "TrainingVoid"
	area.set_script(load("res://scenes/match/levels/islands/void.gd"))
	area.position = Vector3((gap.x + gap.y) * 0.5, -1.6, 0.0)
	area.collision_layer = 0
	area.collision_mask = 1
	area.monitoring = true
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(gap.y - gap.x - 0.4, 2.4, ROOM_Z - 2.0)
	shape.shape = box
	area.add_child(shape)
	add_child(area)
	return area


func _goal_pad(room: Dictionary, center: Vector3, size: Vector3, mat: StandardMaterial3D, key: String) -> void:
	var area := Area3D.new()
	area.name = key
	area.position = center
	area.collision_layer = 0
	area.collision_mask = 1
	area.monitoring = true
	area.monitorable = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	area.add_child(shape)
	add_child(area)
	(room["zones"] as Dictionary)[key] = area
	_decal(Vector3(center.x, 0.06, center.z), Vector3(size.x, 0.05, size.z), mat)


func _role_pad(room: Dictionary, pos: Vector3, title: String) -> void:
	_pad_visual(pos, _gold, title)
	_goal_pad(room, pos + Vector3(0, 1.3, 0), Vector3(3.2, 2.4, 3.2), _gold, "pedestal")


func _character_pad(room: Dictionary, pos: Vector3, mat: StandardMaterial3D, title: String, key: String) -> void:
	_pad_visual(pos, mat, title)
	_goal_pad(room, pos + Vector3(0, 1.3, 0), Vector3(3.4, 2.4, 4.0), mat, key)


func _pad_visual(pos: Vector3, mat: StandardMaterial3D, title: String) -> void:
	_decal(pos + Vector3(0.0, 0.06, 0.0), Vector3(3.0, 0.04, 3.0), mat)
	_sign(pos + Vector3(0, 2.2, 0), title)


func _pillar(pos: Vector3, mat: StandardMaterial3D) -> void:
	_body(self, pos, Vector3(0.7, pos.y * 2.0, 0.7), mat)


func _limbo_bar(x: float) -> void:
	# por encima de la cápsula, el slide no achica el cuerpo asi que la barra no bloquea
	_decal(Vector3(x, 2.35, 0.0), Vector3(0.18, 0.12, 5.5), _cyan)


func _sign(pos: Vector3, text: String) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = pos
	label.font_size = 56
	label.pixel_size = 0.01
	label.modulate = Color(1.0, 0.86, 0.25)
	label.outline_modulate = Color(0, 0, 0)
	label.outline_size = 16
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = false
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(label)


func _body(parent: Node, pos: Vector3, size: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 1
	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh.mesh = box_mesh
	mesh.material_override = mat
	body.add_child(mesh)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)
	return body


func _decal(pos: Vector3, size: Vector3, mat: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh.mesh = box_mesh
	mesh.position = pos
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


func _textured(path: String, tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	if ResourceLoader.exists(path):
		mat.albedo_texture = load(path) as Texture2D
	mat.uv1_scale = Vector3(0.22, 0.22, 0.22)
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.roughness = 0.86
	return mat


func _emissive(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.35
	mat.roughness = 0.45
	return mat
