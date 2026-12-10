extends Node2D
# Deniz (Sea): dünyanın arka planı (dünya koordinatında; ekran genişliğince). Üstte gökyüzü, güneş, bulutlar ve
# ufuktaki adalar; solda tahta iskele; yüzeyden dibe koyulaşan su (dalgalı yüzey, salınan ışık hüzmeleri, yükselen
# kabarcıklar); dipte kum, kayalar, sallanan yosunlar, mercanlar ve kabuklar; görev yerinde ağın takıldığı büyük kaya.
# Önde (front: denizaltının ve canlıların üstünde) yüzeyin hemen altında yarı saydam su bandı: suda yüzen şeyler yarı
# batık görünür. Süsler layout'ta bir kez, sabit tohumla yerleştirilir (her açılışta aynı).
# Görev yerinin çevresindeki mercanlar bloom 0 iken solgun (gri), 1 iken renkli; fish > 0 iken görev yerinin çevresinde
# küçük bir balık sürüsü yüzer (deniz temizlenince gelir). obstacles(): denizaltının çarptığı kayalar.
# Şamandıra ipleri (ropes: [renk, bitiş]): dalışın bittiği yerden aşağı kıvrılarak iner; üstünde renkli şamandıralar.
# Doğru renk görev yerine, öbürü sürpriz yerine (decoy) gider; orada bulunan büyük deniz kabuğu (shell) parlar.

const OUT := Color("3b2f6b")
const SKY_TOP := Color("8fd3ff")
const SKY_BOTTOM := Color("e3f6ff")
const SURFACE := Color("6fd6ee")
const MIDDLE := Color("3fa6d8")
const DEEP := Color("2b6fb4")
const SAND := Color("f2d59a")
const SAND_DARK := Color("dcb877")
const WOOD := Color("c98d5a")
const WOOD_DARK := Color("9a6a3a")
const ROCK := Color("8f86b8")
const ROCK_DARK := Color("6d6496")
const WEED := [Color("5cc95c"), Color("3fae6a"), Color("7fd66b")]
const CORAL := [Color("ff8fa3"), Color("ff9f40"), Color("c68bff"), Color("ffd23f")]

var front: Node2D                       # yüzeyin altındaki yarı saydam su bandı (önde)
var bloom: float = 1.0                  # görev yerindeki mercanlar: 0 solgun .. 1 renkli
var fish: float = 0.0                   # görev yerindeki balık sürüsü: 0 yok .. 1 tam görünür
var ropes: Array = []                   # [renk, bitiş noktası]
var shell: float = 0.0                  # sürpriz yerindeki kabuk: 0 yok .. 1 görünür
var current: float = 0.0                # akıntı: 1 sağa, -1 sola, 0 yok (ok biçimli kabarcıklar akar)
var garden: bool = false                # mercan bahçesi: görev yerinin kayası ve dipteki süs mercanları yok (yuvalar var)

var _screen: Vector2
var _area: Rect2
var _plan: Dictionary = {}
var _time: float = 0.0
var _weeds: Array = []                  # [x, boy, renk, evre]
var _corals: Array = []                 # [x, boy, renk, biçim]
var _rocks: Array = []                  # [merkez, yarıçap]
var _shells: Array = []                 # [konum, renk]
var _bubbles: Array = []                # [x, y, yarıçap, hız]


func _ready() -> void:
	front = Node2D.new()
	front.z_index = 6
	front.draw.connect(_draw_front)
	add_child(front)


func layout(screen: Vector2, area: Rect2, plan: Dictionary) -> void:
	_screen = screen
	_area = area
	_plan = plan
	_scatter()
	queue_redraw()
	front.queue_redraw()


func water_y() -> float:
	return float(_plan.get("water_y", 330.0))


func floor_y() -> float:
	return float(_plan.get("floor_y", 1580.0))


## Denizaltının çarptığı kayalar: [merkez, yarıçaplar] (dünyada; çizilen elipsler)
func obstacles() -> Array:
	var out: Array = [] if garden else [[site_rock(), Vector2(120.0, 96.0)]]
	for r in _rocks:
		out.append([r[0], Vector2(r[1], r[1] * 0.8)])
	return out


## Görev yerinin büyük kayası (merkez)
func site_rock() -> Vector2:
	return (_plan["site"] as Vector2) + Vector2(float(_plan.get("side", 1.0)) * 110.0, 150.0)


## İpin üstündeki noktalar (dünyada): baştan aşağı inip bitişe kıvrılır
func rope_points(end: Vector2) -> PackedVector2Array:
	var start: Vector2 = _plan["rope_start"]
	var mid := Vector2(start.x, lerpf(start.y, end.y, 0.6))
	var pts := PackedVector2Array()
	for k in 25:
		var t := k / 24.0
		pts.append(start.lerp(mid, t).lerp(mid.lerp(end + Vector2(0.0, -40.0), t), t))
	return pts


## Dipteki kumun yüksekliği (dünyada; x'e göre hafif dalgalı)
func sand_y(x: float) -> float:
	return floor_y() + sin(x * 0.006) * 14.0 + sin(x * 0.017 + 1.3) * 6.0


func _scatter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_weeds.clear()
	_corals.clear()
	_rocks.clear()
	_shells.clear()
	_bubbles.clear()
	var site: Vector2 = _plan["site"]
	var x := -40.0
	while x < _screen.x + 60.0:
		# Görev yerinin önünü boş bırak (canlı ve ağ görünsün)
		if absf(x - site.x) > 190.0:
			_weeds.append([x, rng.randf_range(90.0, 190.0), WEED[rng.randi() % WEED.size()], rng.randf() * TAU])
		x += rng.randf_range(70.0, 140.0)
	x = 20.0
	while x < _screen.x:
		if absf(x - site.x) > 230.0:
			_corals.append([x, rng.randf_range(40.0, 70.0), CORAL[rng.randi() % CORAL.size()], rng.randi() % 2])
		x += rng.randf_range(160.0, 280.0)
	x = 80.0
	while x < _screen.x:
		if absf(x - site.x) > 260.0:
			_rocks.append([Vector2(x, sand_y(x) + 6.0), rng.randf_range(34.0, 60.0)])
		x += rng.randf_range(260.0, 420.0)
	for k in 6:
		var sx := rng.randf_range(40.0, _screen.x - 40.0)
		_shells.append([Vector2(sx, sand_y(sx) + 10.0), CORAL[rng.randi() % CORAL.size()].lightened(0.3)])
	for k in 22:
		_bubbles.append([rng.randf_range(0.0, _screen.x), rng.randf_range(water_y(), floor_y()), rng.randf_range(3.0, 8.0),
			rng.randf_range(30.0, 70.0)])


func _process(delta: float) -> void:
	_time += delta
	for b in _bubbles:
		b[1] -= b[3] * delta
		b[0] += sin(_time * 2.0 + b[3]) * 10.0 * delta
		if b[1] < water_y() + 10.0:
			b[1] = floor_y() - 20.0
	queue_redraw()
	front.queue_redraw()


func _draw() -> void:
	if _plan.is_empty():
		return
	var w := _screen.x
	var wy := water_y()
	var fy := floor_y()
	var bottom := fy + _screen.y + 200.0
	# Gökyüzü
	_gradient(Rect2(0.0, -_screen.y, w, wy + _screen.y), SKY_TOP, SKY_BOTTOM)
	var x0 := _area.position.x
	var top := _area.position.y
	draw_circle(Vector2(x0 + 470.0, top + 86.0), 58.0, Color(1.0, 0.95, 0.6, 0.35))
	draw_circle(Vector2(x0 + 470.0, top + 86.0), 42.0, Color("ffe066"))
	_cloud(Vector2(x0 + 1110.0, top + 120.0), 34.0)
	_cloud(Vector2(x0 + 300.0, top + 190.0), 26.0)
	# Ufuktaki adalar
	for k in 3:
		var cx := x0 + 760.0 + k * 300.0 - fmod(k * 137.0, 90.0)
		_ellipse(Vector2(cx, wy), Vector2(130.0 - k * 20.0, 34.0 - k * 6.0), Color("9fdcb0"))
	# Su (yüzeyden dibe koyulaşır)
	var mid := wy + 620.0
	draw_polygon(PackedVector2Array([Vector2(0, wy), Vector2(w, wy), Vector2(w, mid), Vector2(0, mid)]),
		PackedColorArray([SURFACE, SURFACE, MIDDLE, MIDDLE]))
	draw_polygon(PackedVector2Array([Vector2(0, mid), Vector2(w, mid), Vector2(w, fy), Vector2(0, fy)]),
		PackedColorArray([MIDDLE, MIDDLE, DEEP, DEEP]))
	draw_rect(Rect2(0.0, fy, w, bottom - fy), DEEP)
	# Işık hüzmeleri (yüzeyden aşağı, salınır)
	for k in 6:
		var x := (k + 0.5) * w / 6.0 + sin(_time * 0.4 + k) * 30.0
		var spread := 60.0 + k % 3 * 30.0
		var ray := PackedVector2Array([Vector2(x - 26.0, wy), Vector2(x + 26.0, wy),
			Vector2(x + 26.0 + spread + 80.0, wy + 700.0), Vector2(x - 26.0 + 80.0 - spread, wy + 700.0)])
		draw_polygon(ray, PackedColorArray([Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0)]))
	# İskelenin direkleri (suyun içine iner) ve tahtası
	var pier: float = _plan["pier_right"]
	var deck: float = _plan["deck_y"]
	var px := pier - 40.0
	while px > -60.0:
		draw_rect(Rect2(px - 14.0, deck, 28.0, wy + 170.0 - deck), OUT)
		draw_rect(Rect2(px - 10.0, deck, 20.0, wy + 166.0 - deck), WOOD_DARK)
		px -= 120.0
	draw_rect(Rect2(-10.0, deck - 4.0, pier + 10.0, 30.0), OUT)
	draw_rect(Rect2(-10.0, deck, pier + 6.0, 22.0), WOOD)
	var plank := pier - 50.0
	while plank > 0.0:
		draw_line(Vector2(plank, deck + 2.0), Vector2(plank, deck + 20.0), WOOD_DARK, 3.0)
		plank -= 50.0
	# İskele babası (halat bağı)
	draw_rect(Rect2(pier - 40.0, deck - 30.0, 26.0, 30.0), OUT)
	draw_rect(Rect2(pier - 36.0, deck - 26.0, 18.0, 26.0), Color("6d6496"))
	# Kum
	var sand := PackedVector2Array()
	var sx := 0.0
	while sx <= w + 20.0:
		sand.append(Vector2(sx, sand_y(sx)))
		sx += 20.0
	sand.append(Vector2(w + 20.0, bottom))
	sand.append(Vector2(0.0, bottom))
	draw_colored_polygon(sand, SAND)
	var line := sand.slice(0, sand.size() - 2)
	draw_polyline(line, SAND_DARK, 6.0, true)
	# Görev yerinin kayası (ağ ona takılı)
	var site: Vector2 = _plan["site"]
	if not garden:
		_rock(site_rock(), 120.0)
	for r in _rocks:
		_rock(r[0], r[1])
	for c in ([] if garden else _corals):
		_coral(Vector2(c[0], sand_y(c[0]) + 4.0), c[1], c[2], c[3])
	# Görev yerinin mercanları (solgun ya da renkli)
	var k := 3 if garden else 0
	for dx in [-500.0 * float(_plan.get("side", 1.0)), 250.0 * float(_plan.get("side", 1.0)), 330.0 * float(_plan.get("side", 1.0))]:
		var color: Color = CORAL[k % CORAL.size()]
		var pale := Color(0.78, 0.76, 0.82).lerp(color, 0.15)
		if k < 3:
			_coral(Vector2(site.x + dx, sand_y(site.x + dx) + 4.0), 64.0 - k * 8.0, pale.lerp(color, bloom), k % 2)
		k += 1
	for wd in _weeds:
		_weed(Vector2(wd[0], sand_y(wd[0]) + 8.0), wd[1], wd[2], wd[3])
	for s in _shells:
		_shell(s[0], s[1])
	for b in _bubbles:
		draw_arc(Vector2(b[0], b[1]), b[2], 0.0, TAU, 14, Color(1, 1, 1, 0.55), 2.0, true)
	if fish > 0.0:
		_draw_fish(site)
	if current != 0.0:
		_draw_current()
	for rope in ropes:
		_draw_rope(rope[0], rope[1])
	if shell > 0.0:
		# İpin ucunda, kumdan yükselen büyük tarak kabuğu ve inci
		var end: Vector2 = _plan["decoy"]
		var at := Vector2(end.x, lerpf(sand_y(end.x) - 20.0, end.y + 40.0, shell))
		draw_circle(at + Vector2(0.0, -30.0), 80.0 * shell, Color(1.0, 0.95, 0.6, 0.3 * shell))
		_scallop(at, shell)


# Önde: yüzeyin altında yarı saydam su bandı ve dalgalı yüzey çizgisi
func _draw_front() -> void:
	if _plan.is_empty():
		return
	var w := _screen.x
	var wy := water_y()
	var band := 150.0
	var c := Color(SURFACE, 0.55)
	front.draw_polygon(PackedVector2Array([Vector2(0, wy), Vector2(w, wy), Vector2(w, wy + band), Vector2(0, wy + band)]),
		PackedColorArray([c, c, Color(SURFACE, 0.0), Color(SURFACE, 0.0)]))
	var wave := PackedVector2Array()
	var x := 0.0
	while x <= w + 16.0:
		wave.append(Vector2(x, wy + sin(x * 0.03 + _time * 2.0) * 4.0))
		x += 16.0
	front.draw_polyline(wave, Color(1, 1, 1, 0.85), 5.0, true)


# Görev yerinin çevresinde dönen küçük balık sürüsü (renkli, gülümseyen değil; uzaktan küçük)
func _draw_fish(site: Vector2) -> void:
	var colors := [Color("ffd23f"), Color("ff9f40"), Color("8fe3ff"), Color("ff8fa3"), Color("c68bff"), Color("7fd66b")]
	for i in 6:
		var a := _time * 0.7 + i * TAU / 6.0
		var center := site + Vector2(-60.0, -150.0) + Vector2(cos(a) * 260.0, sin(a) * 70.0 + sin(_time * 2.0 + i) * 10.0)
		var dir := -signf(sin(a)) if absf(sin(a)) > 0.05 else 1.0
		var size := 18.0 + (i % 3) * 4.0
		var c: Color = colors[i]
		c.a = fish
		var out := Color(OUT, fish)
		var tail := PackedVector2Array([center + Vector2(-dir * size * 0.8, 0.0), center + Vector2(-dir * size * 1.5, -size * 0.6),
			center + Vector2(-dir * size * 1.5, size * 0.6)])
		draw_colored_polygon(tail, out)
		_ellipse(center, Vector2(size + 3.0, size * 0.6 + 3.0), out)
		_ellipse(center, Vector2(size, size * 0.6), c)
		draw_circle(center + Vector2(dir * size * 0.5, -size * 0.12), size * 0.14, out)


func _rock(base: Vector2, r: float) -> void:
	_ellipse(base, Vector2(r + 5.0, r * 0.8 + 5.0), OUT)
	_ellipse(base, Vector2(r, r * 0.8), ROCK)
	_ellipse(base + Vector2(-r * 0.25, -r * 0.3), Vector2(r * 0.35, r * 0.2), ROCK.lightened(0.25))
	_ellipse(base + Vector2(r * 0.3, r * 0.35), Vector2(r * 0.45, r * 0.25), ROCK_DARK)


func _weed(base: Vector2, height: float, color: Color, phase: float) -> void:
	var pts := PackedVector2Array()
	for k in 9:
		var t := k / 8.0
		pts.append(base + Vector2(sin(_time * 1.6 + phase + t * 3.0) * 14.0 * t, -height * t))
	draw_polyline(pts, OUT, 16.0, true)
	draw_polyline(pts, color, 10.0, true)


func _coral(base: Vector2, size: float, color: Color, shape: int) -> void:
	if shape == 0:
		# Dallı mercan
		for a in [-0.5, 0.0, 0.45]:
			var tip := base + Vector2.UP.rotated(a) * size
			draw_line(base, tip, OUT, 18.0, true)
			draw_line(base, tip, color, 12.0, true)
			draw_circle(tip, 9.0, OUT)
			draw_circle(tip, 6.0, color.lightened(0.2))
	else:
		# Yuvarlak (beyin) mercan
		_ellipse(base + Vector2(0.0, -size * 0.3), Vector2(size * 0.7 + 4.0, size * 0.5 + 4.0), OUT)
		_ellipse(base + Vector2(0.0, -size * 0.3), Vector2(size * 0.7, size * 0.5), color)
		draw_arc(base + Vector2(0.0, -size * 0.25), size * 0.35, PI, TAU, 12, color.darkened(0.2), 4.0, true)


func _shell(at: Vector2, color: Color, k: float = 1.0) -> void:
	var pts := PackedVector2Array([at + Vector2(-16, 6) * k, at + Vector2(0, -16) * k, at + Vector2(16, 6) * k])
	draw_colored_polygon(pts, color)
	pts.append(pts[0])
	draw_polyline(pts, OUT, 3.0 * maxf(1.0, k * 0.7), true)
	for j in 3:
		draw_line(at + Vector2(0, -14) * k, at + Vector2(-10 + j * 10, 4) * k, color.darkened(0.25), 2.0 * maxf(1.0, k * 0.7), true)


# Akıntı: derinlikte sıra sıra, akıntı yönüne bakan ok biçimli küçük kabarcıklar (yavaşça akar)
func _draw_current() -> void:
	var w := _screen.x + 200.0
	var top: float = _plan["water_y"] + 260.0
	var rows := 6
	var gap := (float(_plan["floor_y"]) - 260.0 - top) / rows
	for r in rows:
		for c in 3:
			var x := fposmod(_time * 55.0 * current + c * w / 3.0 + r * 137.0, w) - 100.0
			var y := top + r * gap + sin(_time * 1.3 + r + c) * 10.0
			for j in 3:
				var arm := Vector2(-current * 16.0, 0.0)
				draw_circle(Vector2(x, y) + arm * j + Vector2(0.0, -12.0 * j), 5.0 - j, Color(1, 1, 1, 0.45))
				if j > 0:
					draw_circle(Vector2(x, y) + arm * j + Vector2(0.0, 12.0 * j), 5.0 - j, Color(1, 1, 1, 0.45))


# Tarak kabuğu (yelpaze, kaburgalı) ve önünde parlak inci; k: büyüklük
func _scallop(at: Vector2, k: float) -> void:
	var r := 60.0 * k
	var fan := PackedVector2Array([at])
	for j in 41:
		var a := PI + PI * j / 40.0
		var w := 1.0 + 0.05 * absf(sin(j * PI / 5.0))    # dalgalı kenar
		fan.append(at + Vector2(cos(a), sin(a)) * r * w)
	draw_colored_polygon(fan, Color("ffb3c8"))
	for j in range(1, 8):
		var a := PI + PI * j / 8.0
		draw_line(at, at + Vector2(cos(a), sin(a)) * r * 0.97, Color("e68aa6"), 3.0 * k, true)
	fan.append(at)
	draw_polyline(fan, OUT, 4.0 * k, true)
	draw_rect(Rect2(at + Vector2(-16, -4) * k, Vector2(32, 14) * k), Color("ffb3c8"))
	draw_rect(Rect2(at + Vector2(-16, -4) * k, Vector2(32, 14) * k), OUT, false, 3.0 * k)
	draw_circle(at + Vector2(0, -16) * k, 15.0 * k, OUT)
	draw_circle(at + Vector2(0, -16) * k, 12.5 * k, Color("fbf7ff"))
	draw_circle(at + Vector2(-4, -21) * k, 4.0 * k, Color.WHITE)


# Şamandıra ipi: koyu çizgili ip, üstünde aralıklı renkli şamandıralar (beyaz şeritli küçük toplar)
func _draw_rope(color: Color, end: Vector2) -> void:
	var pts := rope_points(end)
	draw_polyline(pts, OUT, 7.0, true)
	draw_polyline(pts, Color("e8c98a"), 3.5, true)
	for k in range(2, pts.size(), 3):
		var p := pts[k] + Vector2(sin(_time * 1.5 + k) * 3.0, 0.0)
		draw_circle(p, 15.0, OUT)
		draw_circle(p, 12.0, color)
		draw_line(p + Vector2(-11, 0), p + Vector2(11, 0), Color.WHITE, 4.0, true)
		draw_circle(p + Vector2(-4, -5), 3.0, Color(1, 1, 1, 0.8))


func _cloud(center: Vector2, r: float) -> void:
	for p in [Vector2(-1.2, 0.2), Vector2(0.0, -0.3), Vector2(1.2, 0.2)]:
		draw_circle(center + p * r, r, Color(1, 1, 1, 0.92))


func _gradient(rect: Rect2, top: Color, bottom: Color) -> void:
	draw_polygon(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))


func _ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for k in 32:
		var a := TAU * k / 32.0
		pts.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	draw_colored_polygon(pts, color)
