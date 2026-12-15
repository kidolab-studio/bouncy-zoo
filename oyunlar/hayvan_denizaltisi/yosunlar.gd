extends Node2D
# Yosun öbekleri (Weeds): kaybolan yavru görevinde görev yerindeki sık, uzun yosunlar (kodla çizilir). Yavru
# öbeklerden birinin arkasında saklanır (canlı bu düğümün altında çizilir). Bir öbeğe dokununca kıskaç onu aralar
# (part): saplar iki yana eğilir, arkası görünür; boş öbeğin arkasında küçük bir sürpriz (deniz kabuğu) çıkar.
# Düğümün yeri görev yeri; öbeklerin dibi points (yerel).

const OUT := Color("3b2f6b")
const GREENS := [Color("4fbf6a"), Color("a9cf45"), Color("2fb8a0")]   # her öbek ayrı tonda
const SAND := Color("f6dfae")
const SHELL := Color("ffc6d9")

var points: Array[Vector2] = []
var opened: Array[float] = []           # 0 sık .. 1 aralanmış
var surprise: Array[bool] = []          # aralanınca kabuk görünsün
var height: float = 300.0
var sand: Color = SAND                  # kumun rengi (dalışın temasından)

var _time: float = 0.0


func setup(bases: Array, weed_height: float) -> void:
	points.clear()
	opened.clear()
	surprise.clear()
	height = weed_height
	for p: Vector2 in bases:
		points.append(p)
		opened.append(0.0)
		surprise.append(false)
	queue_redraw()


func remaining() -> int:
	return opened.count(0.0)


## Öbeğin ortası (ekranda; dokunma ve kıskaç hedefi)
func clump_global(i: int) -> Vector2:
	return to_global(points[i] + Vector2(0.0, -height * 0.45))


## point'e (ekranda) en yakın aralanmamış öbek; yoksa -1
func clump_at(point: Vector2) -> int:
	var best := -1
	var best_d := INF
	for i in points.size():
		if opened[i] > 0.0:
			continue
		var local := to_local(point) - points[i]
		if absf(local.x) <= 95.0 and local.y <= 20.0 and local.y >= -height - 20.0:
			var d := absf(local.x)
			if d < best_d:
				best = i
				best_d = d
	return best


## Öbeği aralar (with_surprise: arkasında kabuk)
func part(i: int, with_surprise: bool) -> void:
	surprise[i] = with_surprise
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void: opened[i] = t, 0.001, 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	for i in points.size():
		var base := points[i]
		var t := opened[i]
		if surprise[i] and t > 0.3:
			_shell(base + Vector2(0.0, -16.0), clampf((t - 0.3) / 0.5, 0.0, 1.0))
		for k in 7:
			var side := -1.0 if k < 3 else (1.0 if k > 3 else 0.0)
			var x := (k - 3) * 18.0
			var tall := height * (0.75 + 0.25 * sin(k * 2.3 + i))
			var bend := side * t * 70.0 + (k - 3) * 4.0
			var pts := PackedVector2Array()
			for j in 10:
				var f := j / 9.0
				var sway := sin(_time * 1.5 + k + i * 2.0 + f * 3.0) * 10.0 * f
				pts.append(base + Vector2(x + bend * f * f * (1.0 + absf(side)) + sway + side * t * 20.0 * f, -tall * f * (1.0 - t * 0.25 * absf(side))))
			if t > 0.5 and side == 0.0:
				continue                        # ortadaki sap aralanınca yatar (görünmez)
			_stalk(pts, (GREENS[i % GREENS.size()] as Color).darkened(0.12 if k % 2 == 0 else 0.0), k % 2 == 0)

		# Dibinde küçük kum tümseği
		var heap := PackedVector2Array()
		for k in 17:
			var u := k / 8.0 - 1.0
			heap.append(base + Vector2(u * 82.0, 16.0 - 24.0 * (1.0 - u * u)))
		draw_colored_polygon(heap, sand)
		draw_polyline(heap, sand.darkened(0.16), 4.0, true)


# Yapraklı sap: dipten uca açılan renk, iki yanında sivri yapraklar, ucunda filiz, aralarda hava kesecikleri
func _stalk(pts: PackedVector2Array, color: Color, first_left: bool) -> void:
	draw_polyline(pts, OUT, 15.0, true)
	draw_polyline(pts, color.darkened(0.2), 8.0, true)
	for j in range(1, pts.size()):
		var f := j / float(pts.size() - 1)
		var up := (pts[j] - pts[j - 1]).normalized()
		var long := lerpf(58.0, 34.0, f)
		for dir in ([1.0, -1.0] if j == pts.size() - 1 else [1.0 if (j % 2 == 0) == first_left else -1.0]):
			var along := up.rotated(dir * (0.95 - 0.35 * f))
			_leaf(pts[j], along, long, color.lerp(color.lightened(0.3), f))
		if j % 3 == 0 and j < pts.size() - 1:
			Cizim.daire(self, pts[j], 8.0, OUT)
			Cizim.daire(self, pts[j], 5.0, Color("ffe07a"))


func _leaf(base: Vector2, along: Vector2, long: float, color: Color) -> void:
	var wide := along.orthogonal() * long * 0.24
	var pts := PackedVector2Array()
	for k in 7:
		var u := k / 6.0
		pts.append(base + along * long * u + wide * sin(PI * pow(u, 0.75)))
	for k in range(5, 0, -1):
		var u := k / 6.0
		pts.append(base + along * long * u - wide * sin(PI * pow(u, 0.75)))
	draw_colored_polygon(pts, color)
	pts.append(pts[0])
	draw_polyline(pts, OUT, 3.5, true)
	draw_line(base + along * long * 0.15, base + along * long * 0.75, color.lightened(0.35), 2.5, true)


func _shell(at: Vector2, k: float) -> void:
	var s := 26.0 * k
	var pts := PackedVector2Array([at + Vector2(-s, s * 0.4), at + Vector2(0, -s), at + Vector2(s, s * 0.4)])
	draw_colored_polygon(pts, SHELL)
	pts.append(pts[0])
	draw_polyline(pts, OUT, 4.0, true)
	for j in 3:
		draw_line(at + Vector2(0, -s * 0.85), at + Vector2(-s * 0.6 + j * s * 0.6, s * 0.3), SHELL.darkened(0.25), 3.0, true)
	Cizim.daire(self, at + Vector2(s * 0.9, -s * 1.1), 6.0 * k, Color(1, 1, 1, 0.9))
