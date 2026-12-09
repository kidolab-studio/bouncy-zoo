extends Node2D
# Batık sandık (Chest): kumun içinde, üstü kum yığınlarıyla örtülü sandık (kodla çizilir). Her yığına dokununca kıskaç
# kazar (dig: en üstteki yığın savrulur). Sandık açığa çıkınca kaldırma balonu bağlanır (attached); balona basılı
# tutulunca şişer (fill 0..1). Dolunca sandık yükselir (rise) ve kapağı açılır (opened): içinden renkli kabuklar ve
# oyuncak top görünür. Düğümün yeri sandığın dibinin ortası (kumda).

const OUT := Color("3b2f6b")
const WOOD := Color("b87a45")
const WOOD_DARK := Color("8f5a2e")
const BAND := Color("ff9f40")
const SAND := Color("f2d59a")
const SAND_DARK := Color("dcb877")
const BALLOON := Color("ffd23f")

var size: float = 110.0                 # sandığın genişliği
var piles: int = 0                      # kalan kum yığını
var attached: bool = false
var fill: float = 0.0
var rise: float = 0.0
var opened: float = 0.0                 # kapak 0 kapalı .. 1 açık

var _time: float = 0.0
var _total: int = 0
var _puff: float = 0.0                  # son kazının savrulması (1 .. 0)


func setup(count: int, chest_size: float) -> void:
	size = chest_size
	piles = count
	_total = count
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
	queue_redraw()


func _draw() -> void:
	var s := size
	var up := Vector2(0.0, -rise)
	# İp ve balon
	if attached:
		var c := balloon_center() + Vector2(sin(_time * 1.6) * 4.0, 0.0)
		var r := balloon_radius()
		draw_line(up + Vector2(0.0, -s * 0.62), c + Vector2(0.0, r), OUT, 5.0, true)
		draw_circle(c, r + 4.0, OUT)
		draw_circle(c, r, BALLOON)
		draw_circle(c + Vector2(-r * 0.35, -r * 0.4), r * 0.25, Color(1, 1, 1, 0.65))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-8, r - 2), c + Vector2(8, r - 2), c + Vector2(0, r + 10)]), Color("ffb020"))
	# Sandık gövdesi
	var body := Rect2(up + Vector2(-s * 0.5, -s * 0.5), Vector2(s, s * 0.5))
	draw_rect(body.grow(4.0), OUT)
	draw_rect(body, WOOD)
	for x in [-0.3, 0.3]:
		draw_rect(Rect2(up + Vector2(s * x - s * 0.05, -s * 0.5), Vector2(s * 0.1, s * 0.5)), BAND)
	# İçindekiler (açılınca)
	if opened > 0.0:
		var colors := [Color("ff8fa3"), Color("ffe066"), Color("8fe3ff"), Color("b8f28a")]
		for k in 4:
			var at := up + Vector2(-s * 0.3 + k * s * 0.2, -s * 0.55 - opened * s * (0.15 + 0.08 * (k % 2)))
			draw_circle(at, s * 0.09 + 3.0, OUT)
			draw_circle(at, s * 0.09, colors[k])
	# Kapak: yarım silindir; açılınca arkaya kalkar
	var hinge := up + Vector2(s * 0.5, -s * 0.5)
	var lid := PackedVector2Array()
	for k in 13:
		var a := PI + PI * k / 12.0
		lid.append((Vector2(cos(a) * s * 0.5, sin(a) * s * 0.22) + Vector2(-s * 0.5, 0.0)).rotated(opened * 1.6) + hinge)
	draw_colored_polygon(lid, WOOD_DARK)
	lid.append(lid[0])
	draw_polyline(lid, OUT, 4.0, true)
	if opened < 0.5:
		draw_rect(Rect2(up + Vector2(-s * 0.08, -s * 0.42), Vector2(s * 0.16, s * 0.16)), Color("ffd23f"))
		draw_rect(Rect2(up + Vector2(-s * 0.08, -s * 0.42), Vector2(s * 0.16, s * 0.16)), OUT, false, 3.0)
	# Kum yığınları (üstten alta doğru kazılır)
	for k in piles:
		var c := _pile_center(k)
		_mound(c, Vector2(s * 0.72, s * 0.32))
	if _puff > 0.0:
		var c := _pile_center(piles)
		for k in 6:
			var a := -PI * (0.15 + 0.7 * k / 5.0)
			draw_circle(c + Vector2.from_angle(a) * s * (0.5 + (1.0 - _puff) * 0.6), s * 0.07 * _puff + 2.0, Color(SAND, _puff))


func _mound(center: Vector2, radius: Vector2) -> void:
	var pts := PackedVector2Array()
	for k in 25:
		var a := PI + PI * k / 24.0
		pts.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y + radius.y * 0.5))
	pts.append(center + Vector2(radius.x, radius.y * 0.5))
	draw_colored_polygon(pts, SAND)
	var top := pts.slice(0, 25)
	draw_polyline(top, SAND_DARK, 5.0, true)
	draw_circle(center + Vector2(-radius.x * 0.3, radius.y * 0.1), 4.0, SAND_DARK)
	draw_circle(center + Vector2(radius.x * 0.25, radius.y * 0.25), 3.0, SAND_DARK)
