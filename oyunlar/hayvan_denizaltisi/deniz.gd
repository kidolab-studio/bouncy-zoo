extends Node2D
# Deniz (Sea): dünyanın arka planı (dünya koordinatında; ekran genişliğince). Üstte gökyüzü, dönen ışıklı güneş,
# süzülen bulutlar, martılar, ufukta fenerli ada ve geçen yelkenli; solda tahta iskele; yüzeyden dibe koyulaşan su
# (rengi dalışın temasından; salınan ışık hüzmeleri). Dibi dip.gd kurar (floor): tema, bitkiler, mercanlar, kayalar.
# Dibin üstünde (things): yükselen kabarcıklar, uzaktan geçen balık sürüleri (denizaltıdan kaçar), şamandıra ipleri,
# akıntı, sürpriz. En önde (front: denizaltının ve canlıların üstünde) yüzeyin hemen altında yarı saydam su bandı:
# suda yüzen şeyler yarı batık görünür.
# bloom 0 iken dipteki mercanlar ve bitkiler solgun, 1 iken renkli; fish > 0 iken görev yerinin çevresinde küçük bir
# balık sürüsü yüzer (deniz temizlenince gelir). obstacles(): denizaltının çarptığı kayalar.
# Şamandıra ipleri (ropes: [renk, bitiş]): dalışın bittiği yerden aşağı kıvrılarak iner; üstünde renkli şamandıralar.
# Doğru renk görev yerine, öbürü sürpriz yerine (decoy) gider; orada surprise adlı sürpriz kumdan çıkıp parlar (shell).

const Settings := preload("res://oyunlar/hayvan_denizaltisi/ayarlar.gd")
const Seabed := preload("res://oyunlar/hayvan_denizaltisi/dip.gd")
const OUT := Color("3b2f6b")
const SKY_TOP := Color("8fd3ff")
const SKY_BOTTOM := Color("e3f6ff")
const SURFACE := Color("7be0f0")
const WOOD := Color("c98d5a")
const WOOD_DARK := Color("9a6a3a")
## Uzak balık sürüsü: balık sayısı aralığı, hız (px/sn), denizaltıdan bu kadar yakında kaçar (px)
const SCHOOL := Vector2i(5, 9)
const SCHOOL_SPEED := Vector2(34.0, 62.0)
const SHY_RADIUS := 210.0

var front: Node2D                       # yüzeyin altındaki yarı saydam su bandı (önde)
var bloom: float = 1.0:                 # dipteki mercanlar ve bitkiler: 0 solgun .. 1 renkli
	set(value):
		bloom = value
		seabed.bloom = value
var fish: float = 0.0                   # görev yerindeki balık sürüsü: 0 yok .. 1 tam görünür
var ropes: Array = []                   # [renk, bitiş noktası]
var shell: float = 0.0                  # sürpriz yerindeki sürpriz: 0 yok .. 1 görünür
var current: float = 0.0                # akıntı: 1 sağa, -1 sola, 0 yok (ok biçimli kabarcıklar akar)
var garden: bool = false                # mercan bahçesi: görev yerinin kayası ve dipteki süs mercanları yok (yuvalar var)
var realm: String = "resif"             # dalışın teması (ayarlar.gd REALMS)
var seed_value: int = 7                 # dipteki süslerin yerleşimi
var clear: Array = []                   # görevin oynandığı x aralıkları [sol, sağ] (görev yerine göre; süs konmaz)
var surprise: String = "inci"           # ikinci ipin götürdüğü sürpriz (ayarlar.gd SURPRISES)
var seabed := Seabed.new()

var _screen: Vector2
var _area: Rect2
var _plan: Dictionary = {}
var _time: float = 0.0
var _bubbles: Array = []                # [x, y, yarıçap, hız]
var _things := Node2D.new()             # dibin üstündekiler (ipler, kabarcıklar, balıklar, sürpriz)
var _schools: Array = []                # uzak sürüler: {x, y, yön, hız, görsel, balıklar: [yer, evre, kaçış]}
var _sub := Vector2(-9999.0, 0.0)       # denizaltının yeri (balıklar kaçar)
var _art: Dictionary = {}               # limanın manzarası, balıklar, sürprizler (gorseller/dip)


func _ready() -> void:
	for id in ["ada", "ada_fener", "yelkenli", "bulut_1", "bulut_2", "marti"] + Settings.SMALL_FISH:
		_art[id] = Settings.decor(id)
	for id in Settings.SURPRISES:
		_art["surpriz_" + id] = Settings.decor("surpriz_" + id)
	add_child(seabed)
	_things.draw.connect(_draw_things)
	add_child(_things)
	front = Node2D.new()
	front.z_index = 6
	front.draw.connect(_draw_front)
	add_child(front)


func layout(screen: Vector2, area: Rect2, plan: Dictionary) -> void:
	_screen = screen
	_area = area
	_plan = plan
	var site: Vector2 = plan["site"]
	var ranges := clear.map(func(c: Array) -> Array: return [site.x + minf(c[0], c[1]), site.x + maxf(c[0], c[1])])
	seabed.build(realm, seed_value, screen, area, plan, ranges, garden, site_rock())
	seabed.bloom = bloom
	_scatter()
	queue_redraw()
	front.queue_redraw()


## Her karede: denizaltının yeri (dünyada) ve kameranın dibe uzaklığı (bitkiler eğilir, balıklar kaçar, uzak katman kayar)
func follow(sub: Vector2, above: float) -> void:
	_sub = sub
	seabed.follow(to_global(sub), above)


func water_y() -> float:
	return float(_plan.get("water_y", 330.0))


func floor_y() -> float:
	return float(_plan.get("floor_y", 1580.0))


## Denizaltının çarptığı kayalar: [merkez, yarıçaplar] (dünyada; çizilen elipsler)
func obstacles() -> Array:
	var out: Array = [] if garden else [[site_rock(), Vector2(120.0, 96.0)]]
	for r in seabed.rocks:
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
	return seabed.sand_y(x)


func _scatter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_bubbles.clear()
	for k in 26:
		_bubbles.append([rng.randf_range(0.0, _screen.x), rng.randf_range(water_y(), floor_y()), rng.randf_range(3.0, 9.0),
			rng.randf_range(30.0, 70.0)])
	# Sürüler yüzeyin altından dibe kadar ayrı derinliklerde; her biri tek tür
	_schools.clear()
	var kinds := Settings.SMALL_FISH.duplicate()
	for k in 4:
		var kind: String = kinds[(k + seed_value) % kinds.size()]
		var fishes: Array = []
		for j in rng.randi_range(SCHOOL.x, SCHOOL.y):
			fishes.append([Vector2(rng.randf_range(-120.0, 120.0), rng.randf_range(-46.0, 46.0)), rng.randf() * TAU, Vector2.ZERO])
		_schools.append({"x": rng.randf() * _screen.x, "y": water_y() + 330.0 + k * 215.0 + rng.randf_range(-40.0, 40.0),
			"dir": 1.0 if k % 2 == 0 else -1.0, "speed": rng.randf_range(SCHOOL_SPEED.x, SCHOOL_SPEED.y), "kind": kind,
			"size": rng.randf_range(34.0, 46.0), "fishes": fishes})


func _process(delta: float) -> void:
	_time += delta
	for b in _bubbles:
		b[1] -= b[3] * delta
		b[0] += sin(_time * 2.0 + b[3]) * 10.0 * delta
		if b[1] < water_y() + 10.0:
			b[1] = floor_y() - 20.0
	for s in _schools:
		s["x"] = fposmod(s["x"] + s["dir"] * s["speed"] * delta + 200.0, _screen.x + 400.0) - 200.0
		for f in s["fishes"]:
			var away: Vector2 = Vector2(s["x"], s["y"]) + f[0] - _sub
			var push := Vector2.ZERO
			if away.length() < SHY_RADIUS:
				push = away.normalized() * (SHY_RADIUS - away.length())
			f[2] = (f[2] as Vector2).lerp(push, 1.0 - exp(-4.0 * delta))
	queue_redraw()
	_things.queue_redraw()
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
	var sun := Vector2(x0 + 470.0, top + 86.0)
	for k in 12:
		var a := TAU * k / 12.0 + _time * 0.08
		var ray := PackedVector2Array([sun + Vector2.from_angle(a - 0.09) * 50.0, sun + Vector2.from_angle(a) * (78.0 + 8.0 * (k % 2)),
			sun + Vector2.from_angle(a + 0.09) * 50.0])
		draw_colored_polygon(ray, Color(1.0, 0.88, 0.4, 0.75))
	Cizim.daire(self, sun, 64.0, Color(1.0, 0.95, 0.6, 0.35))
	Cizim.daire(self, sun, 43.0, Color("ffd84d"))
	Cizim.daire(self, sun + Vector2(-5.0, -6.0), 33.0, Color("ffe982"))
	# Bulutlar yavaşça süzülür, martılar daireler çizer
	for c in [["bulut_1", 1110.0, 62.0, 0.8, 7.0], ["bulut_2", 250.0, 150.0, 0.75, 10.0], ["bulut_2", 720.0, 44.0, 0.6, 5.0]]:
		_picture(c[0], Vector2(fposmod(x0 + c[1] + _time * c[4] + 150.0, w + 300.0) - 150.0, top + c[2]), c[3])
	for k in 2:
		var a := _time * (0.22 + k * 0.05) + k * 2.6
		var gull := Vector2(x0 + 640.0 + k * 330.0 + cos(a) * 210.0, top + 150.0 + k * 34.0 + sin(a * 2.0) * 22.0)
		_picture("marti", gull, 0.42 + k * 0.1 + 0.03 * sin(_time * 5.0 + k))
	# Ufuk: yelkenli, palmiyeli ve fenerli adalar
	_picture("yelkenli", Vector2(fposmod(x0 + 820.0 + _time * 9.0 + 80.0, w + 160.0) - 80.0, wy - 26.0 + sin(_time * 1.2) * 2.0), 0.62)
	for k in range(-1, 2):
		_picture("ada_fener", Vector2(x0 + 425.0 + k * 1400.0, wy - 58.0), 0.78)
		_picture("ada", Vector2(x0 + 890.0 + k * 1400.0, wy - 28.0), 0.72)
	# Su (yüzeyden dibe koyulaşır)
	var mid := wy + 620.0
	var middle: Color = Settings.REALMS[realm]["water"][0]
	var deep: Color = Settings.REALMS[realm]["water"][1]
	draw_polygon(PackedVector2Array([Vector2(0, wy), Vector2(w, wy), Vector2(w, mid), Vector2(0, mid)]),
		PackedColorArray([SURFACE, SURFACE, middle, middle]))
	draw_polygon(PackedVector2Array([Vector2(0, mid), Vector2(w, mid), Vector2(w, fy), Vector2(0, fy)]),
		PackedColorArray([middle, middle, deep, deep]))
	draw_rect(Rect2(0.0, fy, w, bottom - fy), deep)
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


# Görsel (tasarım boyunun size katı), ortası at'te; dir < 0: sola bakar
func _picture(id: String, at: Vector2, size: float, canvas: CanvasItem = self, dir: float = 1.0, angle: float = 0.0, tint: Color = Color.WHITE) -> void:
	var tex: Texture2D = _art[id]
	var box := tex.get_size() * 0.5 * size
	canvas.draw_set_transform(at, angle * dir, Vector2(dir, 1.0))
	canvas.draw_texture_rect(tex, Rect2(-box * 0.5, box), false, tint)
	canvas.draw_set_transform(Vector2.ZERO)


# Dibin üstündekiler
func _draw_things() -> void:
	if _plan.is_empty():
		return
	for s in _schools:
		_draw_school(s)
	for b in _bubbles:
		var at := Vector2(b[0], b[1])
		Cizim.daire(_things, at, b[2], Color(1, 1, 1, 0.12))
		_things.draw_arc(at, b[2], 0.0, TAU, 16, Color(1, 1, 1, 0.6), 2.0, true)
		Cizim.daire(_things, at + Vector2(-0.35, -0.35) * b[2], maxf(1.0, b[2] * 0.22), Color(1, 1, 1, 0.8))
	if fish > 0.0:
		_draw_fish(_plan["site"])
	if current != 0.0:
		_draw_current()
	for rope in ropes:
		_draw_rope(rope[0], rope[1])
	if shell > 0.0:
		_draw_surprise()


# İpin ucunda kumdan yükselen sürpriz, arkasında dönen yumuşak ışıklar
func _draw_surprise() -> void:
	var end: Vector2 = _plan["decoy"]
	var at := Vector2(end.x, lerpf(sand_y(end.x) - 20.0, end.y + 10.0 + sin(_time * 1.6) * 5.0, shell))
	for k in 10:
		var a := TAU * k / 10.0 + _time * 0.3
		var long := (112.0 + 16.0 * (k % 2)) * shell
		_things.draw_polygon(PackedVector2Array([at, at + Vector2.from_angle(a - 0.16) * long, at + Vector2.from_angle(a + 0.16) * long]),
			PackedColorArray([Color(1.0, 0.95, 0.6, 0.6 * shell), Color(1.0, 0.95, 0.6, 0.0), Color(1.0, 0.95, 0.6, 0.0)]))
	var tex: Texture2D = _art["surpriz_" + surprise]
	var box := tex.get_size() * 0.5 * 0.72 * shell
	_things.draw_texture_rect(tex, Rect2(at - box * 0.5, box), false)


# Uzak sürü: aynı türden balıklar, su rengine biraz karışmış; denizaltı yaklaşınca açılıp kaçarlar
func _draw_school(s: Dictionary) -> void:
	var tint := Color(Color.WHITE.lerp(Settings.REALMS[realm]["water"][0], 0.35), 0.85)
	for f in s["fishes"]:
		var at: Vector2 = Vector2(s["x"], s["y"]) + f[0] + f[2] + Vector2(0.0, sin(_time * 1.7 + f[1]) * 7.0)
		_picture(s["kind"], at, float(s["size"]) / 104.0, _things, s["dir"], sin(_time * 6.0 + f[1]) * 0.07, tint)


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


# Görev yerinin çevresinde dönen küçük balık sürüsü
func _draw_fish(site: Vector2) -> void:
	for i in 8:
		var a := _time * 0.7 + i * TAU / 8.0
		var at := site + Vector2(-60.0, -150.0) + Vector2(cos(a) * 280.0, sin(a) * 78.0 + sin(_time * 2.0 + i) * 10.0)
		var dir := -signf(sin(a)) if absf(sin(a)) > 0.05 else 1.0
		_picture(Settings.SMALL_FISH[i % Settings.SMALL_FISH.size()], at, 0.52 + (i % 3) * 0.1, _things, dir, sin(_time * 7.0 + i) * 0.08, Color(1, 1, 1, fish))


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
				Cizim.daire(_things, Vector2(x, y) + arm * j + Vector2(0.0, -12.0 * j), 5.0 - j, Color(1, 1, 1, 0.45))
				if j > 0:
					Cizim.daire(_things, Vector2(x, y) + arm * j + Vector2(0.0, 12.0 * j), 5.0 - j, Color(1, 1, 1, 0.45))


# Şamandıra ipi: koyu çizgili ip, üstünde aralıklı renkli şamandıralar (beyaz şeritli küçük toplar)
func _draw_rope(color: Color, end: Vector2) -> void:
	var pts := rope_points(end)
	_things.draw_polyline(pts, OUT, 7.0, true)
	_things.draw_polyline(pts, Color("e8c98a"), 3.5, true)
	for k in range(2, pts.size(), 3):
		var p := pts[k] + Vector2(sin(_time * 1.5 + k) * 3.0, 0.0)
		Cizim.daire(_things, p, 15.0, OUT)
		Cizim.daire(_things, p, 12.0, color)
		_things.draw_line(p + Vector2(-11, 0), p + Vector2(11, 0), Color.WHITE, 4.0, true)
		Cizim.daire(_things, p + Vector2(-4, -5), 3.0, Color(1, 1, 1, 0.8))


func _gradient(rect: Rect2, top: Color, bottom: Color) -> void:
	draw_polygon(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))
