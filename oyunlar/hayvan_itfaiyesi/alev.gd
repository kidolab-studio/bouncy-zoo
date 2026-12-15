extends Node2D
# Yüzlü küçük alev (Flame): kızgın değil, şaşkın ve sevimli. Düğümün yeri alevin dibi, boyu size. Titreyerek yanar;
# wet() her damlada biraz küçültür (level 1 → 0). Sönünce "pıf" (went_out) ve küçük gri dumana döner; duman olduğu yerde
# hafifçe salınır, blow_away() ile sağa uçup kaybolur.

signal went_out

const OUT := Color("3b2f6b")
const OUTER := Color("ff7a30")
const MID := Color("ffb340")
const INNER := Color("fff3a0")
const SMOKE := Color("b9b4c9")
const SMOKE_LIGHT := Color("e2deec")
const EYE := Color("3b2f6b")

var size: float = 80.0
var level: float = 1.0
var drops: int = 18                     # sönmesi için gereken damla
var smoke: bool = false

var _time: float = 0.0
var _wet_flash: float = 0.0
var _smoke_alpha: float = 0.0


func setup(flame_size: float, drops_needed: int) -> void:
	size = flame_size
	drops = drops_needed
	_time = randf() * 10.0


func burning() -> bool:
	return not smoke


func hit_center() -> Vector2:
	return to_global(Vector2(0.0, -size * 0.38 * maxf(level, 0.3)))


func hit_radius() -> float:
	return size * 0.42 * maxf(level, 0.45) * global_scale.x


func wet() -> void:
	if smoke:
		return
	level -= 1.0 / float(drops)
	_wet_flash = 1.0
	if level <= 0.0:
		level = 0.0
		smoke = true
		_smoke_alpha = 0.0
		create_tween().tween_property(self, "_smoke_alpha", 1.0, 0.3)
		went_out.emit()


func blow_away(delay: float) -> void:
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_property(self, "position", position + Vector2(size * 3.0, -size * 0.8), 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(self, "_smoke_alpha", 0.0, 1.0)
	tween.tween_callback(queue_free)


func _process(delta: float) -> void:
	_time += delta
	_wet_flash = move_toward(_wet_flash, 0.0, delta * 4.0)
	queue_redraw()


func _draw() -> void:
	if smoke:
		_draw_smoke()
		return
	var k := size * (0.35 + 0.65 * level)
	var sway := sin(_time * 7.0) * 0.12 + sin(_time * 11.3) * 0.06
	_tongue(k, sway, OUTER, true)
	_tongue(k * 0.72, sway * 1.3, MID, false)
	_tongue(k * 0.45, sway * 1.6, INNER, false)
	# Şaşkın yüz: iki iri göz ve küçük "o" ağız; ıslanınca gözler kırpışır
	var blink := 0.35 if _wet_flash > 0.5 else 1.0
	for side in [-1.0, 1.0]:
		var eye := Vector2(side * k * 0.12, -k * 0.3)
		_ellipse(eye, Vector2(k * 0.055, k * 0.075 * blink), EYE)
		if blink > 0.5:
			Cizim.daire(self, eye + Vector2(-k * 0.015, -k * 0.025), k * 0.018, Color.WHITE)
	_ellipse(Vector2(0.0, -k * 0.16), Vector2(k * 0.045, k * 0.055), EYE)
	if _wet_flash > 0.0:
		Cizim.daire(self, Vector2(0.0, -k * 0.35), k * 0.5, Color(0.6, 0.85, 1.0, 0.35 * _wet_flash))


# Alevin bir katmanı: altı yarım daire, ucu sallanan damla (uç → sağ yan → alt yay → sol yan)
func _tongue(k: float, sway: float, color: Color, outline: bool) -> void:
	var r := k * 0.42
	var tip := Vector2(sway * k, -k * 1.1)
	var right := Vector2(r, -r)
	var left := Vector2(-r, -r)
	var poly := PackedVector2Array()
	for i in 10:
		var t := i / 10.0
		var c := Vector2(r * 1.05 + sway * k * 0.2, -k * 0.7)
		poly.append(tip.lerp(c, t).lerp(c.lerp(right, t), t))
	for i in 13:
		var a := PI * i / 12.0
		poly.append(Vector2(cos(a) * r, -r + sin(a) * r))
	for i in range(1, 10):
		var t := i / 10.0
		var c := Vector2(-r * 1.05 + sway * k * 0.2, -k * 0.7)
		poly.append(left.lerp(c, t).lerp(c.lerp(tip, t), t))
	draw_colored_polygon(poly, color)
	if outline:
		var closed := poly.duplicate()
		closed.append(poly[0])
		draw_polyline(closed, OUT, maxf(2.5, size * 0.04), true)


func _draw_smoke() -> void:
	var k := size
	var bob := sin(_time * 2.0) * k * 0.05
	for c in [Vector3(-0.2, -0.25, 0.22), Vector3(0.18, -0.32, 0.25), Vector3(0.0, -0.55, 0.27)]:
		var at := Vector2(c.x * k, c.y * k + bob)
		Cizim.daire(self, at, c.z * k + 2.0, Color(OUT, 0.25 * _smoke_alpha))
		Cizim.daire(self, at, c.z * k, Color(SMOKE, 0.85 * _smoke_alpha))
		Cizim.daire(self, at + Vector2(-c.z * k * 0.3, -c.z * k * 0.3), c.z * k * 0.45, Color(SMOKE_LIGHT, 0.8 * _smoke_alpha))


func _ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		points.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	draw_colored_polygon(points, color)
