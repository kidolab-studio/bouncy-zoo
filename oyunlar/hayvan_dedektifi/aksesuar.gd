extends Node2D
# Şüphelinin aksesuarı (Accessory): şapka, atkı, gözlük, fiyonk; rengi ACCESSORY_COLORS'tan. Düğüm hayvanın kafa
# tuvaline eklenir (hayvan.gd set_accessory) ve 256'lık tuvalde, kafa ölçülerine göre çizer (Hayvan Spor Şenliği
# forma.gd draw_accessory uyarlaması; atkı yeni). Statik draw_piece olay yerindeki ve kartlardaki aksesuar parçasını
# çizer (yerde duran şapka, atkı parçası, gözlük, fiyonk).

const Settings := preload("res://oyunlar/hayvan_dedektifi/ayarlar.gd")
const OUT := Color("3b2f6b")

var data: DetectiveAnimalData
var acc: Dictionary = {}
## 0..1 parlama (yanlış seçimde ya da ipucu buna bakarken)
var glow: float = 0.0


func setup(animal: DetectiveAnimalData, accessory: Dictionary) -> void:
	data = animal
	acc = accessory
	queue_redraw()


func _draw() -> void:
	if data == null or acc.is_empty():
		return
	draw_worn(self, data, acc, glow)


static func colors(accessory: Dictionary) -> Array:
	return Settings.ACCESSORY_COLORS.get(accessory.get("color", ""), Settings.ACCESSORY_COLORS["kirmizi"])


## Hayvanın üstünde (kafa tuvalinde, 256 birim)
static func draw_worn(ci: CanvasItem, animal: DetectiveAnimalData, accessory: Dictionary, glow: float = 0.0) -> void:
	var c := colors(accessory)
	var cy := animal.head_center_y
	var rx := animal.head_size.x
	var ry := animal.head_size.y
	match accessory.get("kind", ""):
		"sapka":
			# Yuvarlak şapka: geniş kenar, kubbe, kurdele
			var base := cy - ry * 0.72
			if glow > 0.01:
				_ellipse(ci, Vector2(128, base - 14.0), Vector2(rx * 1.05 + 14.0, 44.0), Color(1.0, 0.85, 0.3, 0.45 * glow))
			_hat(ci, Vector2(128, base), rx * 0.95, c)
		"atki":
			# Boyna sarılı atkı, sağda sarkan ucu (çeneyle gövde arası)
			var y := cy + ry * 0.86
			if glow > 0.01:
				_ellipse(ci, Vector2(128, y + 10.0), Vector2(rx + 10.0, 34.0), Color(1.0, 0.85, 0.3, 0.45 * glow))
			var tail := PackedVector2Array([Vector2(150, y), Vector2(176, y), Vector2(182, y + 52), Vector2(158, y + 56)])
			_poly(ci, tail, c[1])
			for k in 3:
				ci.draw_line(Vector2(160 + k * 7, y + 54), Vector2(160 + k * 7, y + 64), OUT, 4.0, true)
			var band := PackedVector2Array()
			for k in 17:
				var t := float(k) / 16.0
				band.append(Vector2(128.0 - rx * 0.78 + rx * 1.56 * t, y - 10.0 + 8.0 * sin(t * PI)))
			for k in range(16, -1, -1):
				var t := float(k) / 16.0
				band.append(Vector2(128.0 - rx * 0.78 + rx * 1.56 * t, y + 12.0 + 8.0 * sin(t * PI)))
			_poly(ci, band, c[1])
			for k in 3:
				var x := 128.0 - rx * 0.45 + k * rx * 0.45
				ci.draw_line(Vector2(x, y - 6.0 + 8.0 * sin(PI * (0.2 + 0.3 * k))), Vector2(x, y + 14.0), c[0], 6.0, true)
		"gozluk":
			var r := animal.eye_size * 1.6
			if glow > 0.01:
				_ellipse(ci, Vector2(128, animal.eye_y), Vector2(animal.eye_dx + r.x + 12.0, r.y + 14.0), Color(1.0, 0.85, 0.3, 0.45 * glow))
			for side in [-1.0, 1.0]:
				var at := Vector2(128.0 + side * animal.eye_dx, animal.eye_y)
				var glass := _ellipse_points(at, r)
				ci.draw_colored_polygon(glass, Color(c[0], 0.35))
				glass.append(glass[0])
				ci.draw_polyline(glass, OUT, 8.0, true)
				ci.draw_polyline(glass, c[1], 4.5, true)
			var gap := animal.eye_dx - r.x
			ci.draw_line(Vector2(128.0 - gap - 2.0, animal.eye_y - 4.0), Vector2(128.0 + gap + 2.0, animal.eye_y - 4.0), OUT, 7.0)
			ci.draw_line(Vector2(128.0 - gap - 2.0, animal.eye_y - 4.0), Vector2(128.0 + gap + 2.0, animal.eye_y - 4.0), c[1], 3.5)
		"fiyonk":
			var at := Vector2(128.0 - rx * 0.55, cy - ry * 0.8)
			if glow > 0.01:
				Cizim.daire(ci, at, 48.0, Color(1.0, 0.85, 0.3, 0.45 * glow))
			_bow(ci, at, 1.0, c)


## Yerde ya da kartta duran aksesuar parçası (center ortası, size boyu)
static func draw_piece(ci: CanvasItem, accessory: Dictionary, center: Vector2, size: float, alpha: float = 1.0) -> void:
	var c := colors(accessory)
	if alpha < 1.0:
		c = [Color(c[0], alpha), Color(c[1], alpha), Color(c[2], alpha)]
	var s := size / 100.0
	match accessory.get("kind", ""):
		"sapka":
			_hat(ci, center + Vector2(0, 22) * s, 46.0 * s, c, s, alpha)
		"atki":
			# Kıvrık atkı parçası, ucunda saçaklar
			var points := PackedVector2Array()
			for k in 13:
				var t := float(k) / 12.0
				points.append(center + Vector2(-44.0 + 88.0 * t, -10.0 + 16.0 * sin(t * TAU)) * s)
			for k in range(12, -1, -1):
				var t := float(k) / 12.0
				points.append(center + Vector2(-44.0 + 88.0 * t, 12.0 + 16.0 * sin(t * TAU)) * s)
			_poly(ci, points, c[1], 5.0 * s, alpha)
			for k in 3:
				var x := -24.0 + k * 24.0
				ci.draw_line(center + Vector2(x, -6.0 + 16.0 * sin((x + 44.0) / 88.0 * TAU)) * s,
					center + Vector2(x, 8.0 + 16.0 * sin((x + 44.0) / 88.0 * TAU)) * s, c[0], 6.0 * s, true)
			for k in 3:
				ci.draw_line(center + Vector2(46, -6 + k * 8) * s, center + Vector2(58, -8 + k * 9) * s, Color(OUT, alpha), 4.0 * s, true)
		"gozluk":
			for side in [-1.0, 1.0]:
				var glass := _ellipse_points(center + Vector2(side * 24.0, 0) * s, Vector2(19, 16) * s)
				ci.draw_colored_polygon(glass, Color(c[0], 0.5 * alpha))
				glass.append(glass[0])
				ci.draw_polyline(glass, Color(OUT, alpha), 9.0 * s, true)
				ci.draw_polyline(glass, c[1], 5.0 * s, true)
			ci.draw_line(center + Vector2(-6, -4) * s, center + Vector2(6, -4) * s, Color(OUT, alpha), 6.0 * s)
			for side in [-1.0, 1.0]:
				ci.draw_line(center + Vector2(side * 43.0, -4.0) * s, center + Vector2(side * 50.0, 10.0) * s, Color(OUT, alpha), 5.0 * s, true)
		"fiyonk":
			_bow(ci, center, 1.5 * s, c, alpha)


static func _hat(ci: CanvasItem, base: Vector2, half: float, c: Array, s: float = 1.0, alpha: float = 1.0) -> void:
	var brim := _ellipse_points(base, Vector2(half * 1.35, 12.0 * maxf(s, 0.6)))
	_poly(ci, brim, c[2], 4.0 * maxf(s, 0.6), alpha)
	var dome := PackedVector2Array()
	for k in 17:
		var a := PI + PI * k / 16.0
		dome.append(base + Vector2(cos(a) * half * 0.8, sin(a) * half * 0.75))
	_poly(ci, dome, c[1], 4.0 * maxf(s, 0.6), alpha)
	var band := PackedVector2Array([base + Vector2(-half * 0.78, -4.0 * s - 6.0), base + Vector2(half * 0.78, -4.0 * s - 6.0),
		base + Vector2(half * 0.8, 0), base + Vector2(-half * 0.8, 0)])
	ci.draw_colored_polygon(band, c[0])
	Cizim.daire(ci, base + Vector2(-half * 0.3, -half * 0.45), half * 0.12, Color(1, 1, 1, 0.6 * alpha))


static func _bow(ci: CanvasItem, at: Vector2, k: float, c: Array, alpha: float = 1.0) -> void:
	for side in [-1.0, 1.0]:
		var wing := PackedVector2Array([at, at + Vector2(side * 28.0, -18.0) * k, at + Vector2(side * 34.0, 0.0) * k, at + Vector2(side * 28.0, 18.0) * k])
		_poly(ci, wing, c[1], 4.0 * k, alpha)
		Cizim.daire(ci, at + Vector2(side * 18.0, -3.0) * k, 3.5 * k, Color(1, 1, 1, 0.8 * alpha))
	Cizim.daire(ci, at, 9.0 * k, Color(OUT, alpha))
	Cizim.daire(ci, at, 6.5 * k, c[2])


static func _poly(ci: CanvasItem, points: PackedVector2Array, color: Color, width: float = 4.0, alpha: float = 1.0) -> void:
	ci.draw_colored_polygon(points, color)
	var outline := points.duplicate()
	outline.append(points[0])
	ci.draw_polyline(outline, Color(OUT, alpha), width, true)


static func _ellipse_points(center: Vector2, radius: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		points.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	return points


static func _ellipse(ci: CanvasItem, center: Vector2, radius: Vector2, color: Color) -> void:
	ci.draw_colored_polygon(_ellipse_points(center, radius), color)
