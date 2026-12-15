extends Node2D
# Batık sandık (Chest): kumun içinde, üstü kum tepesiyle örtülü sandık (kodla çizilir). Tepeye her dokunuşta kıskaç
# kazar (dig: tepe bir kat alçalır, kum savrulur; sandık yavaş yavaş görünür). Sandık açığa çıkınca kaldırma balonu bağlanır (attached); balona basılı
# tutulunca şişer (fill 0..1). Dolunca sandık yükselir (rise) ve kapağı açılır (opened): içinden renkli kabuklar ve
# oyuncak top görünür. Düğümün yeri sandığın dibinin ortası (kumda).

const OUT := Color("3b2f6b")
const WOOD := Color("b87a45")
const WOOD_DARK := Color("8f5a2e")
const BAND := Color("ff9f40")
const BALLOON := Color("ffd23f")

var size: float = 110.0                 # sandığın genişliği
var piles: int = 0                      # kalan kum yığını
var attached: bool = false
var fill: float = 0.0
var rise: float = 0.0
var opened: float = 0.0                 # kapak 0 kapalı .. 1 açık

var sand: Color = Color("f2d59a")       # kumun açık ve koyu tonu (dalışın temasından)
var sand_dark: Color = Color("dcb877")

var _time: float = 0.0
var _heap: float = 0.0                  # tepenin çizilen kat sayısı (piles'a yumuşakça iner)
var _puff: float = 0.0                  # son kazının savrulması (1 .. 0)


func setup(count: int, chest_size: float) -> void:
	size = chest_size
	piles = count
	_heap = count
	attached = false
	fill = 0.0
	rise = 0.0
	opened = 0.0
	queue_redraw()


## En üstteki yığının ortası (ekranda)
func pile_global() -> Vector2:
	return to_global(_pile_center(maxi(0, piles - 1)))


func _pile_center(k: int) -> Vector2:
	return Vector2((k % 2) * size * 0.25 - size * 0.12, -size * 0.25 - k * size * 0.28)


## point (ekranda) üstteki yığının üstünde mi
func pile_contains(point: Vector2, reach: float) -> bool:
	return piles > 0 and pile_global().distance_to(point) <= reach + size * 0.35


func dig() -> void:
	piles = maxi(0, piles - 1)
	_puff = 1.0


## Sandığın kapağının ortası (ekranda; balonun bağlandığı yer)
func top_global() -> Vector2:
	return to_global(Vector2(0.0, -size * 0.62 - rise))


func balloon_center() -> Vector2:
	return Vector2(0.0, -size * 0.62 - rise - size * (0.75 + fill * 0.5))


func balloon_radius() -> float:
	return size * (0.12 + fill * 0.38)


## point (ekranda) balonun ya da sandığın üstünde mi (basılı tutma için cömert)
func contains(point: Vector2) -> bool:
	var local := to_local(point)
	if local.distance_to(balloon_center()) <= balloon_radius() + 70.0:
		return true
	return absf(local.x) <= size * 0.75 and local.y <= 30.0 and local.y >= -size - rise - 40.0


func _process(delta: float) -> void:
	_time += delta
	_puff = maxf(0.0, _puff - delta * 2.5)
	_heap = lerpf(_heap, piles, 1.0 - exp(-9.0 * delta))
	queue_redraw()


func _draw() -> void:
	var s := size
	var up := Vector2(0.0, -rise)
	# İp ve balon
	if attached:
		var c := balloon_center() + Vector2(sin(_time * 1.6) * 4.0, 0.0)
		var r := balloon_radius()
		draw_line(up + Vector2(0.0, -s * 0.62), c + Vector2(0.0, r), OUT, 5.0, true)
		Cizim.daire(self, c, r + 4.0, OUT)
		Cizim.daire(self, c, r, BALLOON)
		Cizim.daire(self, c + Vector2(-r * 0.35, -r * 0.4), r * 0.25, Color(1, 1, 1, 0.65))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-8, r - 2), c + Vector2(8, r - 2), c + Vector2(0, r + 10)]), Color("ffb020"))
	# Sandık gövdesi
	var body := Rect2(up + Vector2(-s * 0.5, -s * 0.5), Vector2(s, s * 0.5))
	draw_rect(body.grow(4.0), OUT)
	draw_rect(body, WOOD)
	for y in [-0.38, -0.25, -0.12]:
		draw_line(up + Vector2(-s * 0.48, s * y), up + Vector2(s * 0.48, s * y), WOOD_DARK, 3.0)
	draw_line(up + Vector2(-s * 0.47, -s * 0.46), up + Vector2(s * 0.47, -s * 0.46), WOOD.lightened(0.25), 3.0)
	for x in [-0.3, 0.3]:
		draw_rect(Rect2(up + Vector2(s * x - s * 0.05, -s * 0.5), Vector2(s * 0.1, s * 0.5)), BAND)
		for y in [-0.42, -0.08]:
			Cizim.daire(self, up + Vector2(s * x, s * y), s * 0.025, Color("ffe3b8"))
	# İçindekiler (açılınca)
	if opened > 0.0:
		var colors := [Color("ff8fa3"), Color("ffe066"), Color("8fe3ff"), Color("b8f28a")]
		for k in 4:
			var at := up + Vector2(-s * 0.3 + k * s * 0.2, -s * 0.55 - opened * s * (0.15 + 0.08 * (k % 2)))
			Cizim.daire(self, at, s * 0.09 + 3.0, OUT)
			Cizim.daire(self, at, s * 0.09, colors[k])
	# Kapak: yarım silindir; açılınca arkaya kalkar
	var hinge := up + Vector2(s * 0.5, -s * 0.5)
	var lid := PackedVector2Array()
	for k in 13:
		var a := PI + PI * k / 12.0
		lid.append((Vector2(cos(a) * s * 0.5, sin(a) * s * 0.22) + Vector2(-s * 0.5, 0.0)).rotated(opened * 1.6) + hinge)
	draw_colored_polygon(lid, WOOD.darkened(0.12))
	lid.append(lid[0])
	draw_polyline(lid, OUT, 4.0, true)
	if opened < 0.5:
		draw_rect(Rect2(up + Vector2(-s * 0.08, -s * 0.42), Vector2(s * 0.16, s * 0.16)), Color("ffd23f"))
		draw_rect(Rect2(up + Vector2(-s * 0.08, -s * 0.42), Vector2(s * 0.16, s * 0.16)), OUT, false, 3.0)
	if _heap > 0.02:
		_draw_heap(s)
	if _puff > 0.0:
		var c := _pile_center(piles)
		for k in 6:
			var a := -PI * (0.15 + 0.7 * k / 5.0)
			Cizim.daire(self, c + Vector2.from_angle(a) * s * (0.5 + (1.0 - _puff) * 0.6), s * 0.07 * _puff + 2.0, Color(sand, _puff))


# Kum tepesi: yumuşak çan eğrisi, üstünde ışık, kum çizgileri ve yarı gömülü kabuklar
func _draw_heap(s: float) -> void:
	var tall := s * (0.2 + 0.29 * _heap)
	var half := s * 1.15
	var top := PackedVector2Array()
	for k in 33:
		var u := k / 16.0 - 1.0
		top.append(Vector2(u * half - s * 0.05 * (1.0 - u * u), s * 0.12 - tall * pow(cos(u * PI * 0.5), 1.6) - sin(u * 9.0) * s * 0.012))
	var pts := top.duplicate()
	var colors := PackedColorArray()
	for p in top:
		colors.append(sand.lerp(sand_dark, clampf(0.5 + 0.6 * p.y / maxf(1.0, tall), 0.0, 0.5)))
	pts.append(Vector2(half, s * 0.16))
	pts.append(Vector2(-half, s * 0.16))
	colors.append(sand.lerp(sand_dark, 0.5))
	colors.append(sand.lerp(sand_dark, 0.5))
	draw_polygon(pts, colors)
	draw_polyline(top, sand_dark.darkened(0.15), 4.0, true)
	draw_polyline(top.slice(8, 16), Color(1, 1, 1, 0.5), 4.0, true)
	# Kumdaki dalga izleri
	for j in 3:
		var wave := PackedVector2Array()
		var y := s * 0.06 - tall * (0.16 + 0.22 * j)
		var wide := half * (0.62 - 0.15 * j)
		for k in 9:
			var u := k / 4.0 - 1.0
			wave.append(Vector2(u * wide * 0.55 + (j % 2 - 0.5) * s * 0.18, y + sin(k * 1.3 + j) * 3.0))
		draw_polyline(wave, Color(sand_dark.darkened(0.1), 0.7), 3.0, true)
	# Kazılacak yer: tepede hafif çukur ve sandığın parıltısı
	if piles > 0:
		var c := _pile_center(piles - 1)
		var glint := 0.5 + 0.5 * sin(_time * 3.0)
		for a in 4:
			draw_line(c, c + Vector2.from_angle(a * PI * 0.5 + 0.2) * s * (0.1 + 0.06 * glint), Color(1.0, 0.98, 0.75, 0.55 + 0.4 * glint), 4.0, true)
