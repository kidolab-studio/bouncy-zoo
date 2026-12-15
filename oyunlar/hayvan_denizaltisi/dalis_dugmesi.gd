extends Node2D
# Dalış düğmesi (DiveButton): suda yüzen kırmızı-beyaz can simidi, ortasında aşağı bakan ok ve kabarcıklar. Kaptan
# bininceye kadar soluk (active = false); binince parlar ve hafifçe zıplar. Dokununca bastırılır (press), dalış başlar.

const OUT := Color("3b2f6b")
const RED := Color("ff5a4e")

var radius: float = 62.0
var active: bool = false:
	set(value):
		active = value
		queue_redraw()
var _time: float = 0.0
var _press: float = 0.0


func contains(point: Vector2) -> bool:
	return visible and point.distance_to(global_position) <= radius * 1.2


func press() -> void:
	var tween := create_tween()
	tween.tween_property(self, "_press", 1.0, 0.08)
	tween.tween_property(self, "_press", 0.0, 0.2)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var bob := sin(_time * 2.0) * radius * 0.05
	var s := 1.0 - _press * 0.12 + (0.05 * sin(_time * 5.0) if active else 0.0)
	draw_set_transform(Vector2(0.0, bob), 0.0, Vector2.ONE * s)
	var alpha := 1.0 if active else 0.55
	var r := radius
	var w := maxf(3.0, r * 0.06)
	if active:
		Cizim.daire(self, Vector2.ZERO, r * 1.18, Color(1.0, 0.97, 0.7, 0.45))
	Cizim.daire(self, Vector2.ZERO, r + w, Color(OUT, alpha))
	for k in 8:
		var a := TAU * k / 8.0
		var col := RED if k % 2 == 0 else Color.WHITE
		draw_arc(Vector2.ZERO, r * 0.77, a, a + TAU / 8.0, 8, Color(col, alpha), r * 0.46)
	Cizim.daire(self, Vector2.ZERO, r * 0.54, Color(OUT, alpha))
	Cizim.daire(self, Vector2.ZERO, r * 0.54 - w, Color(Color("2b6fb4"), alpha))
	# Aşağı ok
	var a := r * 0.28
	var arrow := PackedVector2Array([Vector2(-a * 0.45, -a), Vector2(a * 0.45, -a), Vector2(a * 0.45, 0.0), Vector2(a, 0.0),
		Vector2(0.0, a * 1.05), Vector2(-a, 0.0), Vector2(-a * 0.45, 0.0)])
	draw_colored_polygon(arrow, Color(Color.WHITE, alpha))
	# Kabarcıklar
	for k in 3:
		var t := fmod(_time * 0.6 + k / 3.0, 1.0)
		draw_arc(Vector2(r * (0.95 + 0.1 * k), -r * (0.2 + t * 1.2)), r * 0.08, 0.0, TAU, 10, Color(1, 1, 1, (1.0 - t) * alpha), 2.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
