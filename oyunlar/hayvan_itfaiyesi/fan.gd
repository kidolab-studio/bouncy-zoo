extends Node2D
# Fan (SmokeFan): yerde duran büyük, yuvarlak fan (ayak, kafes, üç kanat). Düğümün yeri ayağın ortası, boyu size.
# Sırası gelince parlar ve aşağıdan zıplayarak gelir (pop_in); dokununca kanatlar döner ve hava çizgileri çıkar (spin).

const OUT := Color("3b2f6b")
const BODY := Color("5ab0ff")
const BODY_DARK := Color("3a86d0")
const BLADE := Color("e8f4ff")
const GLOW := Color("fff6b0")

var size: float = 130.0
var active: bool = false
var spinning: bool = false

var _time: float = 0.0
var _angle: float = 0.0
var _speed: float = 0.0


func contains(point: Vector2) -> bool:
	return visible and point.distance_to(head_global()) <= size * 0.6


func head_global() -> Vector2:
	return to_global(Vector2(0.0, -size * 0.62))


func pop_in() -> void:
	visible = true
	spinning = false
	scale = Vector2.ZERO
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func spin() -> void:
	spinning = true
	active = false


func shine() -> void:
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE * 1.12, 0.15).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_time += delta
	_speed = move_toward(_speed, 18.0 if spinning else 0.0, delta * 20.0)
	_angle += _speed * delta
	queue_redraw()


func _draw() -> void:
	var s := size
	var w := maxf(3.0, s * 0.035)
	var head := Vector2(0.0, -s * 0.62)
	var r := s * 0.36
	if active:
		var pulse := 0.5 + 0.5 * sin(_time * 5.0)
		Cizim.daire(self, head, r * (1.3 + 0.08 * pulse), Color(GLOW, 0.45 + 0.3 * pulse))
	# Ayak
	draw_line(Vector2(0.0, -s * 0.05), head, OUT, s * 0.1, true)
	draw_line(Vector2(0.0, -s * 0.05), head, BODY_DARK, s * 0.06, true)
	var foot := Rect2(-s * 0.3, -s * 0.09, s * 0.6, s * 0.09)
	var style := StyleBoxFlat.new()
	style.bg_color = BODY_DARK
	style.set_corner_radius_all(int(s * 0.045))
	style.border_color = OUT
	style.set_border_width_all(int(w))
	style.anti_aliasing = true
	draw_style_box(style, foot)
	# Kafes ve kanatlar
	Cizim.daire(self, head, r + w, OUT)
	Cizim.daire(self, head, r, BODY)
	Cizim.daire(self, head, r - w * 1.4, Color("d8ecff"))
	for k in 3:
		var a := _angle + TAU * k / 3.0
		var dir := Vector2.from_angle(a)
		var n := Vector2(-dir.y, dir.x)
		var blade := PackedVector2Array([head + n * r * 0.12, head + dir * r * 0.82 + n * r * 0.3, head + dir * r * 0.88 - n * r * 0.05])
		draw_colored_polygon(blade, BLADE)
		draw_polyline(PackedVector2Array([blade[0], blade[1], blade[2], blade[0]]), OUT, w * 0.7, true)
	for k in 4:
		draw_arc(head, r * (0.35 + 0.18 * k), 0.0, TAU, 32, Color(OUT, 0.35), w * 0.4, true)
	Cizim.daire(self, head, r * 0.14, OUT)
	Cizim.daire(self, head, r * 0.1, Color("ffd23f"))
	# Hava çizgileri (dönerken)
	if _speed > 4.0:
		for k in 3:
			var y := head.y + (k - 1) * r * 0.55
			var x := r * 1.2 + fmod(_time * 260.0 + k * 40.0, s * 0.6)
			draw_line(Vector2(x, y), Vector2(x + s * 0.22, y), Color(1, 1, 1, 0.8), w * 1.2, true)
