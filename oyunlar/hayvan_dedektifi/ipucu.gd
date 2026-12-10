extends RefCounted
# İpuçlarının statik çizimleri (olay yeri, ipucu şeridi ve şüphelinin balonu kullanır): ayak izleri ve ipucu kartı.
# Ayak izleri birim ölçüde tanımlıdır (boy = size); parmaklar yukarıda. 2. adımda tüy, kırıntı ve aksesuar parçası
# eklenir.

const OUT := Color("3b2f6b")
const MUD := Color("7a5236")           # olay yerindeki çamurlu iz
const CARD := Color("fffaf0")
const CARD_EDGE := Color("e4cfa4")
const GLOW := Color("ffcf4d")


## Bir ayak izi: center ortası, size boyu, angle dönüşü (0: parmaklar yukarı)
static func draw_footprint(ci: CanvasItem, kind: String, center: Vector2, size: float, color: Color, angle: float = 0.0) -> void:
	var s := size * (0.62 if kind == "minik" else 1.0)
	var at := func(v: Vector2) -> Vector2: return center + v.rotated(angle) * s
	match kind:
		"pati", "minik":
			_oval(ci, at, Vector2(0, 0.17), Vector2(0.3, 0.24), color)
			for toe: Vector2 in [Vector2(-0.34, -0.17), Vector2(-0.13, -0.36), Vector2(0.13, -0.36), Vector2(0.34, -0.17)]:
				_oval(ci, at, toe, Vector2(0.1, 0.13), color)
		"toynak":
			for side in [-1.0, 1.0]:
				_oval(ci, at, Vector2(side * 0.14, 0.0), Vector2(0.12, 0.36), color)
		"kus":
			var heel := Vector2(0, 0.18)
			for tip: Vector2 in [Vector2(-0.32, -0.32), Vector2(0, -0.46), Vector2(0.32, -0.32), Vector2(0, 0.48)]:
				ci.draw_line(at.call(heel), at.call(tip), color, 0.11 * s, true)
				ci.draw_circle(at.call(tip), 0.055 * s, color)
			ci.draw_circle(at.call(heel), 0.1 * s, color)
		"uzun":
			_oval(ci, at, Vector2(0, 0.14), Vector2(0.17, 0.34), color)
			for x in [-0.19, -0.065, 0.065, 0.19]:
				_oval(ci, at, Vector2(x, -0.33 + absf(x) * 0.4), Vector2(0.065, 0.1), color)
		"el":
			_oval(ci, at, Vector2(0, 0.16), Vector2(0.22, 0.2), color)
			for k in 4:
				var x := -0.18 + k * 0.12
				var tip := Vector2(x * 1.4, -0.42 + absf(x) * 0.3)
				ci.draw_line(at.call(Vector2(x, 0.02)), at.call(tip), color, 0.09 * s, true)
				ci.draw_circle(at.call(tip), 0.045 * s, color)
			ci.draw_line(at.call(Vector2(-0.18, 0.18)), at.call(Vector2(-0.44, 0.0)), color, 0.09 * s, true)
			ci.draw_circle(at.call(Vector2(-0.44, 0.0)), 0.045 * s, color)


## Olay yerindeki iz: üç ayak izi arka arkaya (ortası center), yürüyüş yönüne dönük
static func draw_trail(ci: CanvasItem, kind: String, center: Vector2, size: float, step: Vector2, color: Color) -> void:
	var angle := step.angle() + PI / 2.0
	var side := step.orthogonal().normalized() * size * 0.28
	for k in [-1, 0, 1]:
		var at: Vector2 = center + step * k + side * (1.0 if k % 2 == 0 else -1.0)
		draw_footprint(ci, kind, at, size, color, angle)


## İpucu kartı: krem kart, ortasında ipucu; glow 0..1 parlama (sırası gelen kart), done: ipucu kullanıldı (soluk)
static func draw_card(ci: CanvasItem, rect: Rect2, clue: Dictionary, glow: float = 0.0, done: bool = false) -> void:
	if glow > 0.01:
		_rounded(ci, rect.grow(6.0 + 4.0 * glow), Color(GLOW, 0.55 * glow), 24.0)
	_rounded(ci, rect.grow(5.0), OUT, 22.0)
	_rounded(ci, rect, CARD if not done else CARD.darkened(0.08), 18.0)
	_rounded(ci, rect.grow(-7.0), Color(CARD_EDGE, 0.5), 13.0, false, 3.0)
	var color := MUD if not done else Color(MUD, 0.5)
	if clue.get("kind", "") == "foot":
		draw_footprint(ci, clue["value"], rect.get_center(), rect.size.y * 0.66, color)


## Boş kart yeri (henüz bulunmamış ipucu): kesik çizgili soluk çerçeve ve soru işareti yerine büyüteç simgesi
static func draw_card_slot(ci: CanvasItem, rect: Rect2) -> void:
	_rounded(ci, rect, Color(1, 1, 1, 0.35), 18.0)
	var points := _rounded_points(rect.grow(-4.0), 15.0)
	for k in range(0, points.size(), 2):
		ci.draw_line(points[k], points[(k + 1) % points.size()], Color(OUT, 0.45), 4.0, true)
	draw_lens_icon(ci, rect.get_center(), rect.size.y * 0.22, Color(OUT, 0.35))


## Büyüteç simgesi (düğmelerde ve boş kartta)
static func draw_lens_icon(ci: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	var handle_dir := Vector2(1, 1).normalized()
	ci.draw_line(center + handle_dir * radius, center + handle_dir * radius * 2.2, color, radius * 0.42, true)
	ci.draw_arc(center, radius, 0.0, TAU, 32, color, radius * 0.3, true)


# Ayak izinin bir parçası: birim ölçüdeki elips, at ile ekrana (dönüş ve boy) taşınır
static func _oval(ci: CanvasItem, at: Callable, center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for k in 20:
		var a := TAU * k / 20.0
		points.append(at.call(center + Vector2(cos(a) * radius.x, sin(a) * radius.y)))
	ci.draw_colored_polygon(points, color)


static func _rounded(ci: CanvasItem, rect: Rect2, color: Color, radius: float, filled: bool = true, width: float = 2.0) -> void:
	var points := _rounded_points(rect, radius)
	if filled:
		ci.draw_colored_polygon(points, color)
	else:
		points.append(points[0])
		ci.draw_polyline(points, color, width, true)


static func _rounded_points(rect: Rect2, radius: float) -> PackedVector2Array:
	var r := minf(radius, minf(rect.size.x, rect.size.y) / 2.0)
	var points := PackedVector2Array()
	var corners := [rect.position + Vector2(rect.size.x - r, r), rect.end - Vector2(r, r),
		rect.position + Vector2(r, rect.size.y - r), rect.position + Vector2(r, r)]
	for c in 4:
		for k in 7:
			var a := -PI / 2.0 + c * PI / 2.0 + k * (PI / 2.0) / 6.0
			points.append(corners[c] + Vector2(cos(a), sin(a)) * r)
	return points
