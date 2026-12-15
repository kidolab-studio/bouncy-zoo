extends Node2D
# Madalya (Medal): kodla çizilen altın disk (kenarında çentikli halka, ortasında yıldız) ve kurdelesi. Askıda dururken
# kurdele yukarı kancaya gider (hanging); sporcunun boynundayken kurdele V biçiminde boyna çıkar (worn). Düğümün merkezi
# diskin ortasıdır. İleride albüm madalyasında ortada hayvanın yüzü, kurdelede dalın simgesi olacak (plan 14. bölüm).

const Settings := preload("res://oyunlar/spor_senligi/ayarlar.gd")
const OUT := Color("3b2f6b")
const RIBBON := Color("ff5a7a")
const RIBBON_DARK := Color("d93a5e")

var radius: float = 50.0
## Sıra: 1 altın, 2 gümüş, 3 bronz, 4 katılım rozeti (ayarlar.gd MEDAL_TIERS)
var rank: int = 1
## true: sporcunun boynunda (kurdele V biçiminde yukarı, boyna); false: askıda (kurdele düz yukarı kancaya)
var worn: bool = false
## Parlama (0..1; takılınca ve tutulurken)
var glow: float = 0.0


func setup(medal_radius: float, medal_rank: int = 1) -> void:
	radius = medal_radius
	rank = medal_rank
	queue_redraw()


func contains(point: Vector2) -> bool:
	return to_local(point).length() <= radius * 1.4


func _draw() -> void:
	_draw_ribbon()
	if glow > 0.01:
		Cizim.daire(self, Vector2.ZERO, radius * (1.25 + 0.1 * glow), Color(1, 0.95, 0.6, 0.35 * glow))
	draw_medal(self, Vector2.ZERO, radius, rank)


func _draw_ribbon() -> void:
	var w := radius * 0.42
	if worn:
		# İki kurdele parçası diskten yukarı, boyna doğru açılır
		var top := -radius * 2.0
		for side in [-1.0, 1.0]:
			var a := Vector2(side * w * 0.3, -radius * 0.6)
			var b := Vector2(side * radius * 0.95, top)
			var n := (b - a).orthogonal().normalized() * w * 0.5
			var poly := PackedVector2Array([a - n, b - n, b + n, a + n])
			draw_colored_polygon(poly, RIBBON if side < 0.0 else RIBBON_DARK)
			poly.append(poly[0])
			draw_polyline(poly, OUT, 3.0)
	else:
		var poly := PackedVector2Array([Vector2(-w / 2.0, -radius * 2.2), Vector2(w / 2.0, -radius * 2.2),
			Vector2(w / 2.0, -radius * 0.6), Vector2(-w / 2.0, -radius * 0.6)])
		draw_colored_polygon(poly, RIBBON)
		draw_line(Vector2(0.0, -radius * 2.2), Vector2(0.0, -radius * 0.6), RIBBON_DARK, w * 0.3)
		poly.append(poly[0])
		draw_polyline(poly, OUT, 3.0)


## Madalya: sıra 1-3 çentikli disk ve ortada yıldız (altın, gümüş, bronz); sıra 4 katılım rozeti (dalgalı kenar, iki
## sarkık şerit, ortada halka)
static func draw_medal(ci: CanvasItem, center: Vector2, r: float, rank: int = 1) -> void:
	var colors := Settings.tier_colors(rank)
	var light: Color = colors[0]
	var base: Color = colors[1]
	var dark: Color = colors[2]
	if rank == Settings.RANK_PARTICIPATION:
		for side in [-1.0, 1.0]:
			var a := center + Vector2(side * r * 0.25, r * 0.5)
			var b := center + Vector2(side * r * 0.62, r * 1.5)
			var n := (b - a).orthogonal().normalized() * r * 0.22
			var tail := PackedVector2Array([a - n, b - n, b + n + Vector2(0.0, r * 0.2), a + n])
			ci.draw_colored_polygon(tail, base if side < 0.0 else dark)
			tail.append(tail[0])
			ci.draw_polyline(tail, OUT, 2.5)
		for k in 16:
			Cizim.daire(ci, center + Vector2.from_angle(TAU * k / 16.0) * r * 0.9, r * 0.2 + 2.0, OUT)
		for k in 16:
			Cizim.daire(ci, center + Vector2.from_angle(TAU * k / 16.0) * r * 0.9, r * 0.2, base)
		Cizim.daire(ci, center, r * 0.86, base)
		Cizim.daire(ci, center, r * 0.62, dark)
		Cizim.daire(ci, center, r * 0.52, light)
		ci.draw_arc(center, r * 0.52, 0.0, TAU, 32, OUT, 2.5)
		Cizim.daire(ci, center, r * 0.26, base)
		ci.draw_arc(center, r * 0.26, 0.0, TAU, 24, OUT, 2.0)
		return
	Cizim.daire(ci, center, r + 2.5, OUT)
	Cizim.daire(ci, center, r, dark)
	for k in 24:
		Cizim.daire(ci, center + Vector2.from_angle(TAU * k / 24.0) * r * 0.9, r * 0.07, base)
	Cizim.daire(ci, center, r * 0.78, base)
	ci.draw_arc(center, r * 0.78, 0.0, TAU, 40, OUT, 2.5)
	var star := PackedVector2Array()
	for k in 10:
		var rr := r * (0.5 if k % 2 == 0 else 0.22)
		star.append(center + Vector2.from_angle(-PI / 2.0 + PI * k / 5.0) * rr)
	ci.draw_colored_polygon(star, dark)
	star.append(star[0])
	ci.draw_polyline(star, OUT, 2.5)
	Cizim.daire(ci, center + Vector2(-r * 0.35, -r * 0.4), r * 0.13, light)
	Cizim.daire(ci, center + Vector2(-r * 0.15, -r * 0.55), r * 0.06, light)
