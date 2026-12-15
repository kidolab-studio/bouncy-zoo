extends Node2D
# Forma (Kit): sporcunun atleti ve kafa aksesuarı kodla çizilir. Forma bir sözlüktür (kaydedilir, madalya ve kürsü için de
# aynısı kullanılır): {"color": KIT_COLORS'tan, "pattern": KIT_PATTERNS'tan, "emblem": EMBLEMS'ten, "accessory":
# ACCESSORIES'ten}. Eksik ya da bilinmeyen alan varsayılana döner (normalize).
# Düğüm hayvanın 256'lık tuvalinde çizer (hayvan.gd tuval katmanına ekler): part "body" gövdede atlet (gövde elipsine
# oturur, ayakların üstünde kesilir, üst kısmı kafanın arkasında kalır), part "head" kafada aksesuar (yüzün üstünde).
# Statik çizimler (draw_shirt, draw_accessory, draw_emblem, draw_pattern_swatch) soyunma odasındaki düğmeler de kullanır.

const Settings := preload("res://oyunlar/spor_senligi/ayarlar.gd")
const OUT := Color("3b2f6b")
const BODY_CENTER := Vector2(128, 210)    # gövde elipsi (Besle çizimleri; hepsinde aynı)
const BODY_RY := 32.0
const HEM_Y := 228.0                      # formanın alt kenarı (ayakların hemen üstü)

var data: SportAnimalData
var kit: Dictionary = {}
var part: String = "body"


func setup(animal: SportAnimalData, new_kit: Dictionary, which: String) -> void:
	data = animal
	kit = normalize(new_kit)
	part = which
	queue_redraw()


func _draw() -> void:
	if data == null:
		return
	if part == "body":
		draw_shirt(self, data.torso_width, kit)
	else:
		draw_accessory(self, data, kit)


## Eksik ya da bilinmeyen alanları varsayılanla doldurur
static func normalize(value: Variant) -> Dictionary:
	var out := Settings.DEFAULT_KIT.duplicate()
	if value is Dictionary:
		if Settings.KIT_COLORS.has(value.get("color", "")):
			out["color"] = value["color"]
		for key in [["pattern", Settings.KIT_PATTERNS], ["emblem", Settings.EMBLEMS], ["accessory", Settings.ACCESSORIES]]:
			if key[1].has(value.get(key[0], "")):
				out[key[0]] = value[key[0]]
	return out


static func colors(kit: Dictionary) -> Array:
	return Settings.KIT_COLORS.get(kit.get("color", ""), Settings.KIT_COLORS[Settings.DEFAULT_KIT["color"]])


## Atletin çokgeni: gövde elipsi, alt kenarı HEM_Y'de düz
static func shirt_polygon(half_width: float) -> PackedVector2Array:
	var start := asin((HEM_Y - BODY_CENTER.y) / BODY_RY)
	var points := PackedVector2Array()
	var steps := 36
	for k in steps + 1:
		var a := start - (PI + 2.0 * start) * k / steps
		points.append(BODY_CENTER + Vector2(cos(a) * half_width, sin(a) * BODY_RY))
	return points


# Çokgeni sınıra kırparak doldurur (desenler atletin dışına taşmasın)
static func _fill_clipped(ci: CanvasItem, shape: PackedVector2Array, clip: PackedVector2Array, color: Color) -> void:
	for piece in Geometry2D.intersect_polygons(shape, clip):
		if piece.size() >= 3:
			ci.draw_colored_polygon(piece, color)


static func _circle(center: Vector2, r: float, steps: int = 14) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in steps:
		out.append(center + Vector2.from_angle(TAU * k / steps) * r)
	return out


static func star_points(center: Vector2, r: float, inner: float = 0.45) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 10:
		out.append(center + Vector2.from_angle(-PI / 2.0 + PI * k / 5.0) * (r if k % 2 == 0 else r * inner))
	return out


## Sporcunun atleti: gövde elipsinde (üstü kafanın arkasında kalır), göğüste amblem
static func draw_shirt(ci: CanvasItem, half_width: float, kit: Dictionary) -> void:
	var rect := Rect2(BODY_CENTER.x - half_width, BODY_CENTER.y - BODY_RY, half_width * 2.0, HEM_Y - BODY_CENTER.y + BODY_RY)
	_draw_kit_shape(ci, shirt_polygon(half_width), rect, kit, Vector2(BODY_CENTER.x, 211.0), 12.5, 1.0)


## Atlet biçimi (askılı, V yaka; düğmelerde): center ortası, size genişliği
static func tank_polygon(center: Vector2, size: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in [Vector2(-0.3, -0.55), Vector2(-0.13, -0.55), Vector2(0.0, -0.36), Vector2(0.13, -0.55), Vector2(0.3, -0.55),
			Vector2(0.33, -0.3), Vector2(0.48, -0.12), Vector2(0.48, 0.55), Vector2(-0.48, 0.55), Vector2(-0.48, -0.12), Vector2(-0.33, -0.3)]:
		out.append(center + p * size)
	return out


## Düğmelerdeki atlet: renk, desen ve amblemle
static func draw_shirt_icon(ci: CanvasItem, center: Vector2, size: float, kit: Dictionary) -> void:
	var rect := Rect2(center - Vector2(0.5, 0.55) * size, Vector2(1.0, 1.1) * size)
	_draw_kit_shape(ci, tank_polygon(center, size), rect, kit, center + Vector2(0, 0.12) * size, size * 0.16, size / 108.0)


# Atletin dolgusu, deseni, alt kenarda koyu şerit, amblem rozeti ve kalın hat. s: desen ölçeği (tuvalde 1)
static func _draw_kit_shape(ci: CanvasItem, shape: PackedVector2Array, rect: Rect2, kit: Dictionary, emblem_at: Vector2,
		emblem_r: float, s: float) -> void:
	var c := colors(kit)
	ci.draw_colored_polygon(shape, c[1])
	draw_pattern(ci, shape, kit.get("pattern", "duz"), c, rect, s)
	var hem := rect.end.y - 6.0 * s
	_fill_clipped(ci, PackedVector2Array([Vector2(rect.position.x - 10, hem), Vector2(rect.end.x + 10, hem),
		Vector2(rect.end.x + 10, rect.end.y + 10), Vector2(rect.position.x - 10, rect.end.y + 10)]), shape, c[2])
	var emblem: String = kit.get("emblem", "yok")
	if emblem != "yok":
		Cizim.daire(ci, emblem_at, emblem_r, OUT)
		Cizim.daire(ci, emblem_at, emblem_r - 2.0 * s, Color.WHITE)
		draw_emblem(ci, emblem, emblem_at, emblem_r * 0.64, c[2])
	var outline := shape.duplicate()
	outline.append(outline[0])
	ci.draw_polyline(outline, OUT, 4.0 * maxf(s, 0.75), true)


## Desen: rect atletin kapladığı dikdörtgen; desen shape'e kırpılır; s ölçek (tuvalde 1)
static func draw_pattern(ci: CanvasItem, shape: PackedVector2Array, pattern: String, c: Array, rect: Rect2, s: float = 1.0) -> void:
	var light := Color(1, 1, 1, 0.9)
	match pattern:
		"cizgili":
			var y := rect.end.y - 15.0 * s
			while y > rect.position.y:
				_fill_clipped(ci, PackedVector2Array([Vector2(rect.position.x - 5, y), Vector2(rect.end.x + 5, y),
					Vector2(rect.end.x + 5, y + 6.0 * s), Vector2(rect.position.x - 5, y + 6.0 * s)]), shape, light)
				y -= 13.0 * s
		"puantiye":
			var row := 0
			var y := rect.position.y + 4.0 * s
			while y < rect.end.y + 6.0 * s:
				var x := rect.position.x + (6.0 if row % 2 == 0 else 15.0) * s
				while x < rect.end.x + 6.0 * s:
					_fill_clipped(ci, _circle(Vector2(x, y), 4.0 * s), shape, light)
					x += 18.0 * s
				y += 11.0 * s
				row += 1
		"yildizli":
			var row := 0
			var y := rect.position.y + 6.0 * s
			while y < rect.end.y + 6.0 * s:
				var x := rect.position.x + (8.0 if row % 2 == 0 else 20.0) * s
				while x < rect.end.x + 8.0 * s:
					_fill_clipped(ci, star_points(Vector2(x, y), 6.0 * s), shape, light)
					x += 24.0 * s
				y += 14.0 * s
				row += 1
		"yarim":
			var mid := rect.get_center().x
			_fill_clipped(ci, PackedVector2Array([Vector2(mid, rect.position.y - 5), Vector2(rect.end.x + 5, rect.position.y - 5),
				Vector2(rect.end.x + 5, rect.end.y + 5), Vector2(mid, rect.end.y + 5)]), shape, c[0])


## Göğüsteki amblem (ve soyunma odasındaki düğmeler)
static func draw_emblem(ci: CanvasItem, emblem: String, at: Vector2, r: float, color: Color) -> void:
	match emblem:
		"yildiz":
			ci.draw_colored_polygon(star_points(at, r), color)
		"kalp":
			var pts := PackedVector2Array()
			for k in 24:
				var t := TAU * k / 24.0
				pts.append(at + Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * r / 16.0)
			ci.draw_colored_polygon(pts, color)
		"simsek":
			var s := r / 10.0
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(2, -11) * s, at + Vector2(-7, 2) * s, at + Vector2(-1, 2) * s,
				at + Vector2(-3, 11) * s, at + Vector2(7, -2) * s, at + Vector2(1, -2) * s]), color)
		"cicek":
			for k in 5:
				Cizim.daire(ci, at + Vector2.from_angle(-PI / 2.0 + TAU * k / 5.0) * r * 0.55, r * 0.42, color)
			Cizim.daire(ci, at, r * 0.35, Color("ffd23f"))
		"nota":
			var s := r / 10.0
			Cizim.daire(ci, at + Vector2(-3, 6) * s, 3.6 * s, color)
			ci.draw_line(at + Vector2(0.3, 6) * s, at + Vector2(0.3, -9) * s, color, 2.4 * s)
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0.3, -9) * s, at + Vector2(7, -6) * s, at + Vector2(7, -2) * s,
				at + Vector2(0.3, -5) * s]), color)


## Kafa aksesuarı: ter bandı, şapka, gözlük, fiyonk (kafa elipsine göre)
static func draw_accessory(ci: CanvasItem, animal: SportAnimalData, kit: Dictionary) -> void:
	var c := colors(kit)
	var cy := animal.head_center_y
	var rx := animal.head_size.x
	var ry := animal.head_size.y
	match kit.get("accessory", "yok"):
		"ter_bandi":
			# Alnı saran bant: kafa elipsi boyunca hafif kavisli şerit, ortada beyaz çizgi
			var y := cy - ry * 0.62
			var half := rx * sqrt(1.0 - 0.62 * 0.62) + 2.0
			var band := PackedVector2Array()
			var steps := 16
			for k in steps + 1:
				var t := float(k) / steps
				band.append(Vector2(128.0 - half + 2.0 * half * t, y - 7.0 + 6.0 * sin(t * PI)))
			for k in range(steps, -1, -1):
				var t := float(k) / steps
				band.append(Vector2(128.0 - half + 2.0 * half * t, y + 9.0 + 6.0 * sin(t * PI)))
			ci.draw_colored_polygon(band, c[1])
			var line := PackedVector2Array()
			for k in steps + 1:
				var t := float(k) / steps
				line.append(Vector2(128.0 - half + 2.0 * half * t, y + 1.0 + 6.0 * sin(t * PI)))
			ci.draw_polyline(line, Color(1, 1, 1, 0.9), 3.5)
			band.append(band[0])
			ci.draw_polyline(band, OUT, 4.0, true)
		"sapka":
			# Kepin kubbesi kafanın tepesinde, siperi önde (aşağı bakan yassı yarım elips)
			var base := cy - ry * 0.6
			var half := rx * 0.82
			var dome := PackedVector2Array()
			for k in 21:
				var a := PI + PI * k / 20.0
				dome.append(Vector2(128.0 + cos(a) * half, base + sin(a) * ry * 0.62))
			ci.draw_colored_polygon(dome, c[1])
			_fill_clipped(ci, PackedVector2Array([Vector2(128, base - ry), Vector2(256, base - ry), Vector2(256, base + 2), Vector2(128, base + 2)]), dome, c[2])
			var d2 := dome.duplicate()
			d2.append(d2[0])
			ci.draw_polyline(d2, OUT, 4.0, true)
			Cizim.daire(ci, Vector2(128, base - ry * 0.62), 5.0, OUT)
			Cizim.daire(ci, Vector2(128, base - ry * 0.62), 3.2, c[0])
			var visor := PackedVector2Array()
			for k in 13:
				var a := PI * k / 12.0
				visor.append(Vector2(128.0 + cos(a) * half * 1.05, base + sin(a) * 13.0))
			ci.draw_colored_polygon(visor, c[2])
			visor.append(visor[0])
			ci.draw_polyline(visor, OUT, 4.0, true)
		"gozluk":
			# Spor gözlüğü: iki renkli yarı saydam cam, çerçeve ve köprü
			var r := animal.eye_size * 1.55
			for side in [-1.0, 1.0]:
				var at := Vector2(128.0 + side * animal.eye_dx, animal.eye_y)
				var glass := PackedVector2Array()
				for k in 20:
					var a := TAU * k / 20.0
					glass.append(at + Vector2(cos(a) * r.x, sin(a) * r.y * 0.85))
				ci.draw_colored_polygon(glass, Color(c[1], 0.35))
				glass.append(glass[0])
				ci.draw_polyline(glass, c[2], 5.0, true)
				ci.draw_polyline(glass, OUT, 1.5, true)
				ci.draw_line(at + Vector2(-r.x * 0.5, -r.y * 0.35), at + Vector2(-r.x * 0.1, -r.y * 0.55), Color(1, 1, 1, 0.8), 3.0)
			var gap := animal.eye_dx - r.x
			ci.draw_line(Vector2(128.0 - gap, animal.eye_y - 3.0), Vector2(128.0 + gap, animal.eye_y - 3.0), c[2], 5.0)
		"fiyonk":
			# Kafanın sağ üstünde iki kanatlı fiyonk ve düğüm
			var at := Vector2(128.0 + rx * 0.55, cy - ry * 0.78)
			for side in [-1.0, 1.0]:
				var wing := PackedVector2Array([at, at + Vector2(side * 26.0, -16.0), at + Vector2(side * 30.0, 0.0), at + Vector2(side * 26.0, 16.0)])
				ci.draw_colored_polygon(wing, c[1])
				wing.append(wing[0])
				ci.draw_polyline(wing, OUT, 4.0, true)
				Cizim.daire(ci, at + Vector2(side * 17.0, -2.0), 3.0, Color(1, 1, 1, 0.8))
			Cizim.daire(ci, at, 8.0, OUT)
			Cizim.daire(ci, at, 6.0, c[2])


