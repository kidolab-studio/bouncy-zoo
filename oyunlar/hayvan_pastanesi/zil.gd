extends Node2D
# Servis zili (tezgahın üstünde, ürünün sağında): süsleme adımında görünür. En az bir süs konunca parlar ve nabız
# gibi atar (active); çocuk dokununca çalar (ring) ve ürün müşteriye gider. Yazısız; altın kubbe ve tahta taban,
# kodla çizilir. Düğümün konumu zilin ortası.

const OUT := Color("3b2f6b")
const GOLD := Color("ffd23f")
const GOLD_DARK := Color("e8a21e")
const BASE := Color("c98b4e")

var radius: float = 66.0
var active: bool = false
var shown: bool = false
var _time: float = 0.0
var _ring: float = 0.0
var _tween: Tween


func _ready() -> void:
	scale = Vector2.ZERO
	visible = false


func show_bell() -> void:
	shown = true
	active = false
	visible = true
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func hide_bell() -> void:
	if not shown:
		return
	shown = false
	active = false
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ZERO, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_tween.tween_callback(hide)


func contains(point: Vector2) -> bool:
	return shown and point.distance_to(global_position) <= radius * 1.3 * global_scale.x


func ring() -> void:
	_ring = 1.0


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_ring = move_toward(_ring, 0.0, delta * 1.6)
	rotation = sin(_ring * 30.0) * 0.18 * _ring
	queue_redraw()


func _draw() -> void:
	var r := radius
	var beat := 1.0 + (0.06 * sin(_time * 5.0) if active else 0.0)
	if active:
		Cizim.daire(self, Vector2.ZERO, r * 1.25 + 4.0 * sin(_time * 5.0), Color(GOLD, 0.35))
	Cizim.daire(self, Vector2(0, 5), r + 4.0, Color(OUT, 0.18))
	Cizim.daire(self, Vector2.ZERO, r + 5.0, GOLD_DARK if active else OUT)
	Cizim.daire(self, Vector2.ZERO, r, Color.WHITE if active else Color(1, 1, 1, 0.75))
	var s := r * 0.62 * beat
	var alpha := 1.0 if active else 0.5
	# Taban
	var base := Rect2(-s * 1.05, s * 0.32, s * 2.1, s * 0.3)
	draw_rect(base, Color(BASE, alpha))
	draw_rect(base, Color(OUT, alpha), false, 4.0)
	# Kubbe, düğme, parıltı
	var dome := PackedVector2Array()
	for k in 21:
		var a := PI + PI * k / 20.0
		dome.append(Vector2(cos(a) * s * 0.9, s * 0.32 + sin(a) * s * 0.95))
	draw_colored_polygon(dome, Color(GOLD, alpha))
	dome.append(dome[0])
	draw_polyline(dome, Color(OUT, alpha), 4.0, true)
	draw_rect(Rect2(-s * 0.1, -s * 0.8, s * 0.2, s * 0.18), Color(OUT, alpha))
	Cizim.daire(self, Vector2(0, -s * 0.84), s * 0.14, Color(GOLD_DARK, alpha))
	Cizim.daire(self, Vector2(-s * 0.35, -s * 0.15), s * 0.12, Color(1, 1, 1, 0.8 * alpha))
	if _ring > 0.0:
		for side in [-1.0, 1.0]:
			draw_arc(Vector2(side * s * 1.0, -s * 0.3), s * 0.3, -0.6 if side > 0 else PI - 0.6, 0.6 if side > 0 else PI + 0.6, 8, Color(OUT, _ring), 4.0, true)
