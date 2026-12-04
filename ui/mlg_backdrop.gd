class_name MlgBackdrop
extends Control
## Full-screen MLG / 2010s montage backdrop: neon ground, rainbow stickers, hitmarkers.

const STICKERS: PackedStringArray = [
	"WOW", "REKT", "MLG", "360", "NOSCOPE", "GET REKT",
	"OH BABY", "AIRHORN", "HITMARKER", "SWAG", "GG", "EZ",
]

const NEON_LIME := Color(0.22, 1.0, 0.18, 1.0)
const NEON_MAGENTA := Color(1.0, 0.05, 0.85, 1.0)
const NEON_CYAN := Color(0.05, 0.95, 1.0, 1.0)
const NEON_GOLD := Color(1.0, 0.85, 0.05, 1.0)

var _stickers: Array[Label] = []
var _sticker_speeds: Array[float] = []
var _sticker_phases: Array[float] = []
var _rainbow_time: float = 0.0
var _hitmarker: Control
var _hitmarker_timer: float = 0.0
var _scan_y: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = -10
	_build_stickers()
	_build_hitmarker()
	resized.connect(_place_stickers)
	call_deferred("_place_stickers")


func _process(delta: float) -> void:
	_rainbow_time += delta
	_scan_y = fmod(_scan_y + delta * 120.0, maxf(size.y, 1.0))
	queue_redraw()

	for i: int in _stickers.size():
		var sticker: Label = _stickers[i]
		var phase: float = _sticker_phases[i] + _rainbow_time * _sticker_speeds[i]
		sticker.rotation = sin(phase) * 0.35
		sticker.modulate = Color.from_hsv(fmod(phase * 0.15, 1.0), 1.0, 1.0, 0.85)
		sticker.position.y += sin(phase * 2.0) * 0.25

	if _hitmarker_timer > 0.0:
		_hitmarker_timer -= delta
		_hitmarker.visible = _hitmarker_timer > 0.0
		_hitmarker.modulate.a = clampf(_hitmarker_timer * 4.0, 0.0, 1.0)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.02, 0.02, 0.04, 1.0))

	# Diagonal dew stripes
	var stripe_w := 48.0
	var offset := fmod(_rainbow_time * 40.0, stripe_w * 2.0)
	var x := -size.y - stripe_w + offset
	while x < size.x + size.y:
		var points := PackedVector2Array([
			Vector2(x, 0.0),
			Vector2(x + stripe_w, 0.0),
			Vector2(x + stripe_w + size.y, size.y),
			Vector2(x + size.y, size.y),
		])
		draw_colored_polygon(points, Color(0.05, 0.35, 0.08, 0.22))
		x += stripe_w * 2.0

	# Neon frame
	var inset := 10.0
	var frame := Rect2(Vector2(inset, inset), size - Vector2(inset * 2.0, inset * 2.0))
	var frame_color := Color.from_hsv(fmod(_rainbow_time * 0.2, 1.0), 1.0, 1.0, 0.9)
	draw_rect(frame, frame_color, false, 4.0)
	draw_rect(frame.grow(-6.0), NEON_MAGENTA, false, 2.0)

	# Scanline
	draw_line(Vector2(0.0, _scan_y), Vector2(size.x, _scan_y), Color(1, 1, 1, 0.08), 2.0)

	# Corner triangles (dorito energy, no brand)
	_draw_corner_chip(Vector2(28, 28), 1)
	_draw_corner_chip(Vector2(size.x - 28, 28), -1)
	_draw_corner_chip(Vector2(28, size.y - 28), 1)
	_draw_corner_chip(Vector2(size.x - 28, size.y - 28), -1)


func _draw_corner_chip(center: Vector2, dir: int) -> void:
	var hue := fmod(_rainbow_time * 0.35 + center.x * 0.001, 1.0)
	var c := Color.from_hsv(hue, 1.0, 1.0, 0.85)
	var s := 22.0
	var pts := PackedVector2Array([
		center + Vector2(0, -s),
		center + Vector2(s * dir, s),
		center + Vector2(-s * dir, s),
	])
	draw_colored_polygon(pts, c)


func _build_stickers() -> void:
	var font: Font = load("res://fonts/Bangers-Regular.ttf")
	for i: int in mini(10, STICKERS.size()):
		var label := Label.new()
		label.text = STICKERS[i]
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if font:
			label.add_theme_font_override("font", font)
		label.add_theme_font_size_override("font_size", 28 + (i % 3) * 8)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 8)
		add_child(label)
		_stickers.append(label)
		_sticker_speeds.append(1.2 + float(i) * 0.17)
		_sticker_phases.append(float(i) * 0.9)


func _place_stickers() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	var slots: Array[Vector2] = [
		Vector2(0.08, 0.12), Vector2(0.88, 0.10), Vector2(0.92, 0.35),
		Vector2(0.06, 0.45), Vector2(0.90, 0.62), Vector2(0.10, 0.78),
		Vector2(0.82, 0.82), Vector2(0.50, 0.06), Vector2(0.18, 0.28),
		Vector2(0.72, 0.22),
	]
	for i: int in _stickers.size():
		var p: Vector2 = slots[i % slots.size()]
		_stickers[i].position = Vector2(size.x * p.x, size.y * p.y)


func _build_hitmarker() -> void:
	_hitmarker = _Hitmarker.new()
	_hitmarker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hitmarker.custom_minimum_size = Vector2(48, 48)
	_hitmarker.size = Vector2(48, 48)
	_hitmarker.visible = false
	_hitmarker.z_index = 100
	add_child(_hitmarker)


class _Hitmarker extends Control:
	func _draw() -> void:
		var c := Color.WHITE
		var m := 8.0
		var s := 18.0
		draw_line(Vector2(m, m), Vector2(m + s, m + s), c, 3.0)
		draw_line(Vector2(40 - m, m), Vector2(40 - m - s, m + s), c, 3.0)
		draw_line(Vector2(m, 40 - m), Vector2(m + s, 40 - m - s), c, 3.0)
		draw_line(Vector2(40 - m, 40 - m), Vector2(40 - m - s, 40 - m - s), c, 3.0)


func flash_hitmarker(at: Vector2 = Vector2(-1, -1)) -> void:
	if at.x < 0.0:
		at = size * 0.5
	_hitmarker.position = at - _hitmarker.size * 0.5
	_hitmarker_timer = 0.35
	_hitmarker.visible = true
	_hitmarker.queue_redraw()


func bind_buttons(root: Node) -> void:
	for child: Node in root.find_children("*", "BaseButton", true, false):
		if child is BaseButton:
			var btn: BaseButton = child
			if not btn.pressed.is_connected(_on_any_button_pressed):
				btn.pressed.connect(_on_any_button_pressed.bind(btn))


func _on_any_button_pressed(btn: BaseButton) -> void:
	var center := btn.get_global_rect().get_center()
	flash_hitmarker(center - global_position)


static func ensure_on(host: Control) -> MlgBackdrop:
	var existing: Node = host.get_node_or_null("MlgBackdrop")
	if existing is MlgBackdrop:
		return existing as MlgBackdrop
	var fx := MlgBackdrop.new()
	fx.name = "MlgBackdrop"
	host.add_child(fx)
	host.move_child(fx, 0)
	fx.bind_buttons(host)
	return fx
