extends Node2D
# Ağ (Net): canlıya dolanmış eski balık ağı (kodla çizilir; düğümün yeri canlının ortası). Elips biçimli ağ ve onu
# dipteki kayaya bağlayan iki ip; ağın kenarında düğümler (knot_count tane; büyük, pembe sargılı). Kıskaç her düğüme
# dokunulunca onu keser (cut); hepsi kesilince ağ gevşer ve dibe düşer (fall: kumda küçük yığın, pile). Yığına
# dokununca kıskaç onu sepete alır (take). Düğümlerin yeri elipsin üstünde eşit aralıklı (dokunma alanları ayrık).

signal fell

const OUT := Color("3b2f6b")
const ROPE := Color("e8c98a")
const ROPE_DARK := Color("b8955a")
const KNOT := Color("ff8fa3")

var radius: Vector2 = Vector2(150, 105)  # ağın yarıçapları
var anchor: Vector2 = Vector2(110, 150)  # ağın bağlı olduğu kaya (yerel)
var pile: Vector2 = Vector2(0, 160)      # düştüğü yer (yerel; kumun üstü)
var knots: Array[Vector2] = []
var cut: Array[bool] = []
var fallen: float = 0.0                  # 0 canlının üstünde .. 1 kumda yığın
var taken: bool = false
var _time: float = 0.0


func setup(count: int, size: Vector2, anchor_point: Vector2, pile_point: Vector2) -> void:
	radius = size
	anchor = anchor_point
	pile = pile_point
	fallen = 0.0
	taken = false
	visible = true
	knots.clear()
	cut.clear()
	for i in count:
		# Üstten başlayıp elipsin çevresine eşit açıyla (tek düğüm tepede)
		var a := -PI * 0.5 + TAU * i / count + (PI / count if count % 2 == 0 else 0.0)
		knots.append(Vector2(cos(a) * radius.x, sin(a) * radius.y))
		cut.append(false)
	queue_redraw()


func remaining() -> int:
	return cut.count(false)


## Noktaya (dünyada) en yakın kesilmemiş düğüm (reach içinde; yoksa -1)
func knot_at(point: Vector2, reach: float) -> int:
	var best := -1
	var best_d := reach
	for i in knots.size():
		if cut[i]:
			continue
		var d := to_global(knots[i]).distance_to(point)
		if d <= best_d:
			best = i
			best_d = d
	return best


func knot_global(i: int) -> Vector2:
	return to_global(knots[i])


func first_knot() -> int:
	return cut.find(false)


func cut_knot(i: int) -> void:
	cut[i] = true
	queue_redraw()


## Ağ gevşer ve kumdaki yığına düşer
func fall() -> void:
	var tween := create_tween()
	tween.tween_property(self, "fallen", 1.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(fell.emit)


func pile_global() -> Vector2:
	return to_global(pile)


func pile_contains(point: Vector2, reach: float) -> bool:
	return fallen >= 1.0 and not taken and point.distance_to(pile_global()) <= reach


func take() -> void:
	taken = true
	visible = false


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if taken:
		return
	var w := maxf(3.0, radius.x * 0.03)
	if fallen > 0.0:
		_draw_falling(w)
		return
	var sway := sin(_time * 2.0) * 3.0
	# Kayaya bağlı iki ip
	for k in [-1.0, 1.0]:
		var from := Vector2(radius.x * 0.55 * k, radius.y * 0.8)
		_rope(PackedVector2Array([from, from.lerp(anchor, 0.5) + Vector2(0, 20), anchor + Vector2(k * 14.0, 0)]), w)
	# Ağın gözleri: iki yönde çapraz, ortaya doğru sarkan ince ipler (baklava biçimli)
	var lines := 6
	for dir in [-1.0, 1.0]:
		for k in lines:
			var t := (k + 0.5) / lines * 2.0 - 1.0
			var half := sqrt(maxf(0.0, 1.0 - t * t))
			var normal := Vector2(1.0, dir).normalized()
			var along := normal.orthogonal()
			var pts := PackedVector2Array()
			for j in 9:
				var u := j / 4.0 - 1.0
				var bulge := (1.0 - u * u) * 0.09
				pts.append((normal * (t * (1.0 + bulge)) + along * half * u) * radius + Vector2(sway * (1.0 - u * u), 0.0))
			_rope(pts, w * 0.7, 3.0)
	# Kenar ipi hafif dalgalı; üstünde küçük mantar yüzdürücüler
	var outline := PackedVector2Array()
	for k in 49:
		var a := TAU * k / 48.0
		outline.append(Vector2(cos(a) * radius.x, sin(a) * radius.y) * (1.0 + 0.025 * sin(a * 12.0 + _time)))
	_rope(outline, w * 1.4)
	for k in 12:
		var at := outline[k * 4 + 2]
		Cizim.daire(self, at, w * 2.1 + 2.0, OUT)
		Cizim.daire(self, at, w * 2.1, Color("ffb84d") if k % 2 == 0 else Color("fff1d6"))
		Cizim.daire(self, at + Vector2(-w * 0.6, -w * 0.7), w * 0.6, Color(1, 1, 1, 0.8))
	# Düğümler
	for i in knots.size():
		var at := knots[i]
		if cut[i]:
			# Kesik uçlar
			for side in [-1.0, 1.0]:
				draw_line(at + Vector2(side * 6.0, 0), at + Vector2(side * 16.0, 10.0), OUT, w + 4.0, true)
				draw_line(at + Vector2(side * 6.0, 0), at + Vector2(side * 16.0, 10.0), ROPE, w, true)
			continue
		var r := radius.x * 0.15
		var pulse := 1.0 + 0.06 * sin(_time * 4.0 + i)
		Cizim.daire(self, at, r * pulse + w, OUT)
		Cizim.daire(self, at, r * pulse, KNOT)
		draw_line(at + Vector2(-r * 0.6, -r * 0.5), at + Vector2(r * 0.6, r * 0.5), Color("d9476a"), w, true)
		draw_line(at + Vector2(-r * 0.6, r * 0.5), at + Vector2(r * 0.6, -r * 0.5), Color("d9476a"), w, true)
		Cizim.daire(self, at + Vector2(-r * 0.3, -r * 0.35), r * 0.22, Color(1, 1, 1, 0.6))


# Düşen / düşmüş ağ: küçülerek yığına iner
func _draw_falling(w: float) -> void:
	var t := fallen
	var center := Vector2.ZERO.lerp(pile, t)
	var size := radius.lerp(Vector2(radius.x * 0.55, radius.y * 0.28), t)
	for k in 4:
		var a := k * 0.8
		var pts := PackedVector2Array()
		for j in 9:
			var u := j / 8.0
			pts.append(center + Vector2((u * 2.0 - 1.0) * size.x, sin(u * PI * 2.0 + a) * size.y * 0.5))
		_rope(pts, w)
	var rim := PackedVector2Array()
	for k in 25:
		var a := TAU * k / 24.0
		rim.append(center + Vector2(cos(a) * size.x, sin(a) * size.y * (0.6 if sin(a) < 0.0 else 1.0)))
	_rope(rim, w * 1.2)


func _rope(points: PackedVector2Array, width: float, rim: float = 4.0) -> void:
	draw_polyline(points, OUT, width + rim, true)
	draw_polyline(points, ROPE, width, true)
