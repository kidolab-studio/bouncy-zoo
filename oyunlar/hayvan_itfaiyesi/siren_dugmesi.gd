extends Node2D
# Siren düğmesi (SirenButton): istasyonda aracın yanında duran büyük yuvarlak düğme; üstünde dönen siren lambası
# çizili. Sırası gelince parlar (active), dokununca basılır ve lamba yanıp söner (press). Dokunmayı oyun sahnesi okur.

const OUT := Color("3b2f6b")
const BASE := Color("8f86b8")
const BASE_DARK := Color("6d6496")
const RED := Color("f0483c")
const RED_LIGHT := Color("ff8a7a")
const BLUE := Color("5ab0ff")
const GLOW := Color("fff6b0")

var radius: float = 60.0
var active: bool = false
var flashing: bool = false

var _time: float = 0.0
var _press: float = 0.0


func contains(point: Vector2) -> bool:
	return visible and point.distance_to(global_position) <= radius * 1.25


func press() -> void:
	flashing = true
	active = false
	var tween := create_tween()
	tween.tween_property(self, "_press", 1.0, 0.08)
	tween.tween_property(self, "_press", 0.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## İpucu: zıplar
func shine() -> void:
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE * 1.15, 0.15).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var r := radius
	var w := maxf(3.0, r * 0.07)
	if active:
		var pulse := 0.5 + 0.5 * sin(_time * 5.0)
		Cizim.daire(self, Vector2.ZERO, r * (1.18 + 0.08 * pulse), Color(GLOW, 0.45 + 0.3 * pulse))
	# Taban
	Cizim.daire(self, Vector2(0.0, r * 0.12), r, OUT)
	Cizim.daire(self, Vector2(0.0, r * 0.12), r - w, BASE_DARK)
	Cizim.daire(self, Vector2.ZERO, r, OUT)
	Cizim.daire(self, Vector2.ZERO, r - w, BASE)
	# Siren lambası (basılınca içeri girer)
	var y := r * 0.1 * _press
	var lit := flashing and int(_time * 6.0) % 2 == 0
	var dome := RED if lit or active else RED_LIGHT
	var top := Vector2(0.0, -r * 0.15 + y)
	draw_rect(Rect2(-r * 0.55, r * 0.18 + y, r * 1.1, r * 0.22), OUT)
	draw_rect(Rect2(-r * 0.55 + w, r * 0.18 + y + w, r * 1.1 - 2.0 * w, r * 0.22 - 2.0 * w), BASE_DARK)
	var points := PackedVector2Array()
	for k in 25:
		var a := PI + PI * k / 24.0
		points.append(top + Vector2(cos(a) * r * 0.45, sin(a) * r * 0.5))
	points.append(top + Vector2(r * 0.45, r * 0.33))
	points.append(top + Vector2(-r * 0.45, r * 0.33))
	draw_colored_polygon(points, dome)
	var closed := points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, OUT, w, true)
	draw_line(top + Vector2(-r * 0.2, -r * 0.3), top + Vector2(-r * 0.27, -r * 0.05), Color(1, 1, 1, 0.7), w * 1.3, true)
	if lit:
		Cizim.daire(self, top, r * 0.75, Color(RED, 0.2))
		for k in 3:
			var a := -PI * 0.5 + (k - 1) * 0.6
			var from := top + Vector2.from_angle(a) * r * 0.62
			draw_line(from, from + Vector2.from_angle(a) * r * 0.22, BLUE, w * 1.2, true)
