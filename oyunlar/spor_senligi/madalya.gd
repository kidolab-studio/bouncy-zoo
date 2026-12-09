extends Node2D
# Madalya (Medal): kodla çizilen altın disk (kenarında çentikli halka, ortasında yıldız) ve kurdelesi. Askıda dururken
# kurdele yukarı kancaya gider (hanging); sporcunun boynundayken kurdele V biçiminde boyna çıkar (worn). Düğümün merkezi
# diskin ortasıdır. İleride albüm madalyasında ortada hayvanın yüzü, kurdelede dalın simgesi olacak (plan 14. bölüm).

const OUT := Color("3b2f6b")
const GOLD := Color("ffcc33")
const GOLD_LIGHT := Color("fff1a8")
const GOLD_DARK := Color("d99a1e")
const RIBBON := Color("ff5a7a")
const RIBBON_DARK := Color("d93a5e")

var radius: float = 50.0
## true: sporcunun boynunda (kurdele V biçiminde yukarı, boyna); false: askıda (kurdele düz yukarı kancaya)
var worn: bool = false
## Parlama (0..1; takılınca ve tutulurken)
var glow: float = 0.0


func setup(medal_radius: float) -> void:
	radius = medal_radius
	queue_redraw()


func contains(point: Vector2) -> bool:
	return to_local(point).length() <= radius * 1.4


func _draw() -> void:
	_draw_ribbon()
	if glow > 0.01:
		draw_circle(Vector2.ZERO, radius * (1.25 + 0.1 * glow), Color(1, 0.95, 0.6, 0.35 * glow))
	draw_medal(self, Vector2.ZERO, radius)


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


## Altın disk: dış halka, çentikler, iç disk, ortada yıldız ve parıltı
static func draw_medal(ci: CanvasItem, center: Vector2, r: float) -> void:
	ci.draw_circle(center, r + 2.5, OUT)
	ci.draw_circle(center, r, GOLD_DARK)
	for k in 24:
		var a := TAU * k / 24.0
		ci.draw_circle(center + Vector2.from_angle(a) * r * 0.9, r * 0.07, GOLD)
	ci.draw_circle(center, r * 0.78, GOLD)
	ci.draw_arc(center, r * 0.78, 0.0, TAU, 40, OUT, 2.5)
	var star := PackedVector2Array()
	for k in 10:
		var rr := r * (0.5 if k % 2 == 0 else 0.22)
		star.append(center + Vector2.from_angle(-PI / 2.0 + PI * k / 5.0) * rr)
	ci.draw_colored_polygon(star, GOLD_DARK)
	star.append(star[0])
	ci.draw_polyline(star, OUT, 2.5)
	ci.draw_circle(center + Vector2(-r * 0.35, -r * 0.4), r * 0.13, GOLD_LIGHT)
	ci.draw_circle(center + Vector2(-r * 0.15, -r * 0.55), r * 0.06, GOLD_LIGHT)
