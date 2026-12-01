extends Node2D
# Tezgahta yapılan ürün (Pastry): hepsi kodla, katmanlarla çizilir. Düğümün merkezi ürünün ortası; u = size / 2.
# Kurabiyenin aşamaları:
#   BOWL  kase: dökülen un (fill) kasede yükselir, kaşıkla karıştırıldıkça (mix) una hamur rengi gelir, girdap döner
#   DOUGH hamur: önce top; oklavayla açıldıkça (roll) yassı, büyük bir tabakaya döner
#   CUT   kesilmiş kurabiye: kalıbın şekli (shape); kalan hamur (leftover) kaybolur; fırında pişer (bake: altın rengi,
#         hafifçe kabarır); üstüne sır sürülür (icing: ortadan dışa yayılır, renk icing_color); süsler (decorations)
#         ve serpme şekerler (sprinkles) üstünde durur. Fırına giderken tepsinin üstündedir (on_tray).
# Sipariş balonu da bunu kullanır: show_finished(şekil, renk) bitmiş kurabiyeyi süssüz çizer.
# Şekiller shape_points'te (gorseller/svg_uret.py'deki kalıp görselleriyle aynı formüller).

const Settings := preload("res://oyunlar/hayvan_pastanesi/ayarlar.gd")

enum Stage { BOWL, DOUGH, CUT }

const OUT := Color("3b2f6b")
const FLOUR := Color("fffaf0")
const DOUGH := Color("f6d9a8")
const DOUGH_DARK := Color("e2b878")
const BAKED := Color("e6a656")
const BAKED_DARK := Color("b8742f")
const BOWL := Color("9fd4ff")
const BOWL_DARK := Color("6aaee8")
const BOWL_INSIDE := Color("dcefff")
const TRAY := Color("c9d3ea")
const TRAY_DARK := Color("98a6c8")
const SPRINKLE_COLORS := [Color("ff5a6e"), Color("ffd23f"), Color("5cc95c"), Color("4fa8ff"), Color("a66bff"), Color("ff9f40")]
## Kurabiyenin yarıçapı (u biriminde) ve sırın kurabiyeye oranı
const COOKIE := 0.8
const ICING := 0.84

var size: float = 260.0
var stage: Stage = Stage.BOWL
var fill: float = 0.0                 # kasedeki un (0..1)
var mix: float = 0.0                  # karışma (0..1)
var swirl: float = 0.0                # karıştırma girdabının açısı
var roll: float = 0.0                 # hamurun açılması (0..1)
var shape: String = "daire"
var leftover: float = 0.0             # kesimden sonra kalan hamur (1 → 0 kaybolur)
var bake: float = 0.0                 # pişme (0..1)
var icing: float = 0.0                # sır (0..1)
var icing_color: String = "pembe"
var on_tray: bool = false
## Süsler: {"id", "pos" (u biriminde), "rot", "scale"}
var decorations: Array[Dictionary] = []
## Serpme şekerler: {"pos" (u biriminde), "rot", "color"}
var sprinkles: Array[Dictionary] = []
var bowl_alpha: float = 1.0           # kase kaybolurken

var _phases: Array[float] = []
var _textures := {}


func setup(product_size: float) -> void:
	size = product_size
	_phases = [randf() * TAU, randf() * TAU]
	queue_redraw()


## Sipariş balonundaki bitmiş kurabiye (süssüz)
func show_finished(shape_name: String, color: String) -> void:
	stage = Stage.CUT
	shape = shape_name
	bake = 1.0
	icing = 1.0
	icing_color = color
	queue_redraw()


## Kurabiyenin şekli: birim yarıçaplı çokgen (y aşağı)
static func shape_points(name: String) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match name:
		"kalp":
			for k in 72:
				var t := TAU * k / 72.0
				var x := 16.0 * pow(sin(t), 3)
				var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
				pts.append(Vector2(x / 16.0, (y - 2.5) / 16.0))
		"yildiz":
			for k in 10:
				var a := -PI / 2.0 + PI * k / 5.0
				pts.append(Vector2.from_angle(a) * (1.0 if k % 2 == 0 else 0.5))
		"kare":
			for k in 64:
				var a := TAU * k / 64.0
				var c := cos(a)
				var s := sin(a)
				pts.append(0.88 * Vector2(signf(c) * sqrt(absf(c)), signf(s) * sqrt(absf(s))))
		"cicek":
			var petals := [[Vector2.ZERO, 0.5]]
			for k in 6:
				petals.append([Vector2.from_angle(-PI / 2.0 + TAU * k / 6.0) * 0.56, 0.4])
			pts = _union(petals)
		"ayi":
			pts = _union([[Vector2(0.0, 0.1), 0.78], [Vector2(-0.6, -0.6), 0.32], [Vector2(0.6, -0.6), 0.32]])
		_:
			for k in 64:
				pts.append(Vector2.from_angle(TAU * k / 64.0))
	return pts


# Dairelerin birleşimi: merkezden çıkan her ışında dairelerin en uzak kesişimi ([merkez, yarıçap] listesi)
static func _union(circles: Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 120:
		var d := Vector2.from_angle(TAU * k / 120.0)
		var best := 0.0
		for circle: Array in circles:
			var c: Vector2 = circle[0]
			var r: float = circle[1]
			var b := d.dot(c)
			var disc := b * b - c.length_squared() + r * r
			if disc >= 0.0:
				best = maxf(best, b + sqrt(disc))
		pts.append(d * best)
	return pts


# --- Sorgular (ekran koordinatı) ---

func unit() -> float:
	return size / 2.0 * global_scale.x


## Kasenin ağzının ortası
func bowl_mouth_global() -> Vector2:
	return to_global(Vector2(0.0, -0.2 * size / 2.0))


## Açılan hamurun yarıçapı (u biriminde)
func dough_radius() -> float:
	return lerpf(0.42, 1.0, roll)


## Nokta ürünün üstünde mi (kurabiyede şeklin biraz dışı da sayılır)
func contains(point: Vector2, margin: float = 1.15) -> bool:
	var local := to_local(point) / (size / 2.0)
	match stage:
		Stage.BOWL:
			return absf(local.x) < 1.05 * margin and local.y > -0.6 * margin and local.y < 0.6 * margin
		Stage.DOUGH:
			return local.length() < dough_radius() * margin
	return local.length() < COOKIE * margin


## Kurabiyenin içindeki en yakın nokta (u biriminde; süs ve şeker kurabiyeden taşmasın)
func inside_point(point: Vector2) -> Vector2:
	var local := to_local(point) / (size / 2.0)
	var poly := _scaled(shape_points(shape), COOKIE * ICING * 0.86)
	var p := local
	for k in 12:
		if Geometry2D.is_point_in_polygon(p, poly):
			return p
		p *= 0.85
	return Vector2.ZERO


# --- Değişiklikler ---

func add_decoration(id: String, point: Vector2) -> void:
	decorations.append({"id": id, "pos": inside_point(point), "rot": randf_range(-0.35, 0.35), "scale": 0.0})
	var index := decorations.size() - 1
	create_tween().tween_method(func(v: float) -> void: _set_deco_scale(index, v), 1.6, 1.0, 0.25).set_trans(Tween.TRANS_BACK)


func _set_deco_scale(index: int, value: float) -> void:
	if index < decorations.size():
		decorations[index]["scale"] = value
		queue_redraw()


func add_sprinkle(point: Vector2) -> void:
	var p := inside_point(point + Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * size * 0.08)
	sprinkles.append({"pos": p, "rot": randf() * PI, "color": SPRINKLE_COLORS.pick_random()})
	queue_redraw()


func _texture(id: String) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = Settings.texture(id)
	return _textures[id]


func _process(_delta: float) -> void:
	queue_redraw()


# --- Çizim ---

func _draw() -> void:
	var u := size / 2.0
	match stage:
		Stage.BOWL:
			_draw_bowl(u)
		Stage.DOUGH:
			_draw_dough(u, dough_radius())
		Stage.CUT:
			if on_tray:
				_draw_tray(u)
			if leftover > 0.01:
				_draw_dough(u, 1.0, leftover)
			_draw_cookie(u)


func _draw_bowl(u: float) -> void:
	var a := bowl_alpha
	var c := Vector2(0.0, -0.2 * u)
	var rim := Vector2(0.98 * u, 0.26 * u)
	# Gölge
	_ellipse(Vector2(0.0, 0.62 * u), Vector2(0.8 * u, 0.1 * u), Color(OUT, 0.15 * a))
	# Kasenin içi (arka)
	_ellipse(c, rim + Vector2(5, 5), Color(OUT, a))
	_ellipse(c, rim, Color(BOWL_INSIDE, a))
	# İçindekiler: un yükselir, karıştıkça hamur rengi gelir
	if fill > 0.01:
		var color := FLOUR.lerp(DOUGH, mix)
		var top := c + Vector2(0.0, (1.0 - fill) * 0.3 * u)
		var r := Vector2(0.86 * u * (0.75 + 0.25 * fill), 0.21 * u)
		if mix >= 1.0:
			# Hamur topu: kasenin ortasında kabarık
			_ellipse(top + Vector2(0.0, -0.08 * u), Vector2(0.55 * u, 0.3 * u), Color(DOUGH_DARK, a))
			_ellipse(top + Vector2(0.0, -0.12 * u), Vector2(0.5 * u, 0.27 * u), Color(DOUGH, a))
		else:
			_ellipse(top, r, Color(color, a))
			# Un tepeciği (karışmadan önce) ve karıştırma girdabı
			if mix < 0.3:
				_ellipse(top + Vector2(0.0, -0.06 * u * fill), r * Vector2(0.45, 0.6), Color(Color.WHITE, a * (1.0 - mix * 3.0)))
			if mix > 0.0:
				for k in 3:
					var start := swirl + TAU * k / 3.0
					var points := PackedVector2Array()
					for j in 12:
						var t := j / 11.0
						var ang := start + t * 2.2
						var rr := lerpf(0.15, 0.75, t)
						points.append(top + Vector2(cos(ang) * r.x * rr, sin(ang) * r.y * rr))
					draw_polyline(points, Color(DOUGH_DARK, a * 0.8), 4.0, true)
	# Kasenin ön yüzü: ağzın alt yarısı ve yuvarlak gövde
	var body := PackedVector2Array()
	for k in 17:
		var ang := PI * k / 16.0
		body.append(c + Vector2(cos(ang) * rim.x, sin(ang) * rim.y))
	for k in 17:
		var ang := PI - PI * k / 16.0
		body.append(Vector2(cos(ang) * 0.92 * u, 0.0) + Vector2(0.0, 0.08 * u) + Vector2(0.0, sin(ang) * 0.52 * u))
	draw_colored_polygon(body, Color(BOWL, a))
	# Beyaz şerit ve parıltı
	var stripe := PackedVector2Array()
	for k in 17:
		var ang := PI * k / 16.0
		stripe.append(Vector2(cos(ang) * 0.93 * u, 0.12 * u + sin(ang) * 0.2 * u))
	draw_polyline(stripe, Color(1, 1, 1, 0.7 * a), 0.07 * u, true)
	_ellipse(Vector2(-0.55 * u, 0.12 * u), Vector2(0.08 * u, 0.18 * u), Color(1, 1, 1, 0.5 * a))
	body.append(body[0])
	draw_polyline(body, Color(OUT, a), 6.0, true)


# Hamur: r yarıçaplı (u biriminde), hafif tümsekli disk; r küçükken top gibi kalın ve gölgeli
func _draw_dough(u: float, r: float, alpha: float = 1.0) -> void:
	var ball := clampf((0.6 - r) / 0.18, 0.0, 1.0)
	var points := PackedVector2Array()
	for k in 48:
		var ang := TAU * k / 48.0
		var f := 1.0 + 0.04 * sin(5.0 * ang + _phases[0]) + 0.025 * sin(7.0 * ang + _phases[1])
		points.append(Vector2(cos(ang), sin(ang) * lerpf(1.0, 0.85, ball)) * r * u * f)
	_ellipse(Vector2(0.0, r * u * 0.9), Vector2(r * u * 0.95, r * u * 0.15), Color(OUT, 0.12 * alpha))
	draw_colored_polygon(points, Color(DOUGH_DARK, alpha))
	var top := PackedVector2Array()
	for p in points:
		top.append(p * 0.94 + Vector2(0.0, -r * u * 0.06 * (1.0 + ball * 2.0)))
	draw_colored_polygon(top, Color(DOUGH, alpha))
	var outline := points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, Color(OUT, alpha), 5.0, true)
	# Unlu benekler ve parıltı
	for k in 7:
		var ang := TAU * k / 7.0 + _phases[0]
		draw_circle(Vector2(cos(ang), sin(ang) * 0.8) * r * u * 0.55, maxf(2.0, r * u * 0.03), Color(1, 1, 1, 0.55 * alpha))
	_ellipse(Vector2(-0.35, -0.4) * r * u, Vector2(0.22, 0.09) * r * u, Color(1, 1, 1, 0.45 * alpha))


func _draw_tray(u: float) -> void:
	var rect := Rect2(Vector2(-1.0, -0.95) * u, Vector2(2.0, 1.9) * u)
	_rounded(rect, TRAY, int(0.16 * u), OUT, 6)
	_rounded(rect.grow(-0.1 * u), TRAY_DARK.lerp(TRAY, 0.5), int(0.1 * u), Color(0, 0, 0, 0), 0)


func _draw_cookie(u: float) -> void:
	var puff := 1.0 + 0.06 * bake
	var unit_shape := shape_points(shape)
	var cookie := _scaled(unit_shape, COOKIE * u * puff)
	var color := DOUGH.lerp(BAKED, bake)
	var dark := DOUGH_DARK.lerp(BAKED_DARK, bake)
	# Gölge, kalınlık (alt kenar) ve üst yüz
	draw_colored_polygon(_moved(cookie, Vector2(0.0, 0.08 * u)), dark)
	draw_colored_polygon(cookie, color)
	_outline(_moved(cookie, Vector2(0.0, 0.08 * u)), 5.0)
	_outline(cookie, 5.0)
	if icing < 0.02:
		# Hamur benekleri (sırın altında kalır)
		for k in 6:
			var ang := TAU * k / 6.0 + _phases[0]
			draw_circle(Vector2(cos(ang), sin(ang)) * u * 0.4, maxf(2.0, u * 0.025), Color(dark, 0.6))
	else:
		var grow := ICING * (0.3 + 0.7 * clampf(icing, 0.0, 1.0))
		var colors: Array = Settings.COLORS[icing_color]
		var alpha := clampf(icing * 4.0, 0.0, 1.0)
		var glaze := _scaled(unit_shape, COOKIE * u * puff * grow)
		draw_colored_polygon(glaze, Color(colors[1], alpha))
		_outline(glaze, 3.0, Color(colors[2], alpha))
		var shine := _moved(_scaled(unit_shape, COOKIE * u * puff * grow * 0.55), Vector2(-0.12, -0.14) * u * grow)
		draw_colored_polygon(shine, Color(colors[0], alpha * 0.55))
	for s: Dictionary in sprinkles:
		var p: Vector2 = s["pos"] * u
		draw_set_transform(p, s["rot"])
		var w := u * 0.13
		var h := u * 0.05
		_rounded(Rect2(-w / 2.0, -h / 2.0, w, h), s["color"], int(h / 2.0), Color(OUT, 0.6), 1)
	draw_set_transform(Vector2.ZERO)
	for d: Dictionary in decorations:
		var tex := _texture(d["id"])
		var w: float = u * 2.0 * float(Settings.TOOLS[d["id"]]["width"]) * float(d["scale"])
		var h := w * tex.get_height() / tex.get_width()
		draw_set_transform(d["pos"] * u, d["rot"])
		draw_texture_rect(tex, Rect2(-w / 2.0, -h / 2.0, w, h), false)
	draw_set_transform(Vector2.ZERO)


# --- Yardımcılar ---

func _scaled(points: PackedVector2Array, s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in points:
		out.append(p * s)
	return out


func _moved(points: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in points:
		out.append(p + by)
	return out


func _outline(points: PackedVector2Array, width: float, color: Color = OUT) -> void:
	var closed := points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, color, width, true)


func _ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for k in 36:
		var ang := TAU * k / 36.0
		points.append(center + Vector2(cos(ang) * radius.x, sin(ang) * radius.y))
	draw_colored_polygon(points, color)


func _rounded(rect: Rect2, color: Color, radius: int, border: Color, border_width: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	draw_style_box(box, rect)
