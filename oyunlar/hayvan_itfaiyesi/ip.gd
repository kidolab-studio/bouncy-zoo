extends Node2D
# Köprüdeki ip (Rope): itfaiyecinin elinden (anchor) sarkan ip, ucunda istasyondan alınan alet: kurtarma ağı ("ag":
# mavi çemberli ağ) ya da halat ("halat": ucunda kırmızı beyaz simit). Çocuk ucu sürükler; oyun ucun nereye gideceğine
# karar verir (end). Sırası gelince uç parlar (active). Kodla çizilir, ekran koordinatlarıyla çalışır.

const OUT := Color("3b2f6b")
const ROPE := Color("d9a066")
const ROPE_DARK := Color("b7793e")

var unit: float = 100.0                 # ucun boyu (çember / simit çapı)
var anchor: Vector2                     # ipi tutan el (ekranda)
var end: Vector2                        # ipin ucu (ekranda)
var tool: String = "ag"
var active: bool = false

var _time: float = 0.0


func end_contains(point: Vector2, reach: float) -> bool:
	return visible and point.distance_to(end) <= reach


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var w := maxf(4.0, unit * 0.09)
	# İp: hafif sarkan eğri
	var mid := anchor.lerp(end, 0.5) + Vector2(unit * 0.12, 0.0)
	var points := PackedVector2Array()
	for k in 17:
		var t := k / 16.0
		points.append(anchor.lerp(mid, t).lerp(mid.lerp(end, t), t))
	draw_polyline(points, OUT, w * 1.7, true)
	draw_polyline(points, ROPE, w, true)
	if active:
		var pulse := 0.5 + 0.5 * sin(_time * 5.0)
		Cizim.daire(self, end, unit * (0.75 + 0.08 * pulse), Color(1.0, 0.96, 0.6, 0.35 + 0.25 * pulse))
	if tool == "ag":
		_net(end, unit * 0.5, w)
	else:
		_ring(end, unit * 0.42, w)


# Kurtarma ağı: çember ve içinde ağ örgüsü
func _net(center: Vector2, r: float, w: float) -> void:
	Cizim.daire(self, center, r, Color(0.91, 0.96, 1.0, 0.9))
	for a in [PI / 4.0, -PI / 4.0]:
		var dir := Vector2.from_angle(a)
		var n := Vector2(-dir.y, dir.x)
		for k in range(-3, 4):
			var off := k * r * 0.28
			var half := sqrt(maxf(0.0, r * r - off * off))
			draw_line(center + n * off - dir * half, center + n * off + dir * half, Color("7a9cc6"), w * 0.45, true)
	draw_arc(center, r, 0.0, TAU, 40, OUT, w * 1.6, true)
	draw_arc(center, r, 0.0, TAU, 40, Color("4fa8ff"), w * 0.9, true)


# Halatın ucundaki simit: kırmızı beyaz dilimli halka
func _ring(center: Vector2, r: float, w: float) -> void:
	var thick := r * 0.42
	draw_arc(center, r, 0.0, TAU, 40, OUT, thick + w * 0.8, true)
	draw_arc(center, r, 0.0, TAU, 40, Color.WHITE, thick, true)
	for k in 4:
		var a := k * TAU / 4.0 + 0.35
		draw_arc(center, r, a, a + TAU / 8.0, 8, Color("ff5a4e"), thick, true)
