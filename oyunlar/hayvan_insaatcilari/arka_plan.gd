extends Node2D
# Şantiyenin arka planı: açık mavi gökyüzü, güneş, bulutlar, uzakta yeşil tepeler; zeminde çimen şeridi ve kumlu
# toprak (kasaba işlerinde çimenlik: ground), solda turuncu duba. Her şey ekranın tamamını kaplar (tepeler ve çimen
# ekranın ortasından hizalanır). Görsel dosya yok, hepsi kodla çizilir. Yapı (yapi.gd), vinç (vinc.gd) ve hayvan bunun önündedir.

const OUT := Color("3b2f6b")
const SKY_TOP := Color("8fd0ff")
const SKY_BOTTOM := Color("dff3ff")
const HILL := Color("9ddc7c")
const HILL_FAR := Color("c3ebab")
const GRASS := Color("7fcf5c")
const GROUND := Color("efcf98")
const GROUND_DARK := Color("d9b277")
const CLOUD := Color("ffffff")
const SUN := Color("ffd94d")
const CONE := Color("ff8a3d")
const MEADOW := Color("a8e08a")
const MEADOW_DARK := Color("86c96a")

var screen := Vector2(1280, 720)
var ground_y: float = 560.0
var area := Rect2(0, 0, 1280, 720)
## Zemin: "kum" (evlerin şantiyesi) ya da "cimen" (kasaba işleri)
var ground: String = "kum"
var _time: float = 0.0


func layout(screen_size: Vector2, ground_line: float, design_area: Rect2) -> void:
	screen = screen_size
	ground_y = ground_line
	area = design_area
	queue_redraw()


func set_ground(kind: String) -> void:
	ground = kind
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	# Gökyüzü: yukarıdan aşağı açılan mavi
	var sky := PackedVector2Array([Vector2(0, 0), Vector2(screen.x, 0), Vector2(screen.x, ground_y), Vector2(0, ground_y)])
	draw_polygon(sky, PackedColorArray([SKY_TOP, SKY_TOP, SKY_BOTTOM, SKY_BOTTOM]))
	_draw_sun(Vector2(area.position.x + area.size.x * 0.12, area.position.y + 70.0))
	for k in 4:
		var x := fposmod(area.position.x + k * 360.0 + _time * 8.0, screen.x + 300.0) - 150.0
		_draw_cloud(Vector2(x, area.position.y + 70.0 + (k % 2) * 60.0), 0.8 + 0.2 * (k % 3))
	_draw_hills(HILL_FAR, 90.0, 520.0, 0.3)
	_draw_hills(HILL, 55.0, 380.0, 1.7)
	# Zemin: çimen şeridi, kumlu toprak, taşlar
	var grass := ground != "kum"
	draw_rect(Rect2(0, ground_y, screen.x, screen.y - ground_y), MEADOW if grass else GROUND)
	draw_rect(Rect2(0, ground_y - 6.0, screen.x, 16.0), GRASS)
	draw_line(Vector2(0, ground_y + 10.0), Vector2(screen.x, ground_y + 10.0), Color(OUT, 0.2), 3.0)
	var step := 70.0
	var x0 := fmod(screen.x / 2.0, step) - step
	var i := 0
	while x0 + i * step < screen.x + step:
		var px := x0 + i * step + (i * 37 % 23)
		var py := ground_y + 34.0 + (i * 53 % 4) * 22.0
		if py < screen.y - 6.0:
			Cizim.daire(self, Vector2(px, py), 5.0 + (i % 3) * 2.0, MEADOW_DARK if grass else GROUND_DARK)
		i += 1
	_draw_cone(Vector2(area.position.x + 30.0, ground_y + 8.0))


func _draw_sun(c: Vector2) -> void:
	for k in 10:
		var a := TAU * k / 10.0 + _time * 0.2
		draw_line(c + Vector2(cos(a), sin(a)) * 46.0, c + Vector2(cos(a), sin(a)) * 62.0, Color(SUN, 0.8), 7.0, true)
	Cizim.daire(self, c, 38.0, OUT)
	Cizim.daire(self, c, 33.0, SUN)
	Cizim.daire(self, c + Vector2(-11, -11), 9.0, Color(1, 1, 1, 0.6))


func _draw_cloud(c: Vector2, s: float) -> void:
	var parts := [[Vector2(-40, 8), 26.0], [Vector2(0, -6), 36.0], [Vector2(40, 8), 26.0], [Vector2(0, 14), 28.0]]
	for p in parts:
		Cizim.daire(self, c + p[0] * s, (p[1] + 4.0) * s, Color(OUT, 0.12))
	for p in parts:
		Cizim.daire(self, c + p[0] * s, p[1] * s, CLOUD)


# Tepeler: zemine oturan yumuşak dalgalar (ekranın ortasından hizalı)
func _draw_hills(color: Color, height: float, wave: float, phase: float) -> void:
	var pts := PackedVector2Array()
	var x := 0.0
	while x <= screen.x + 20.0:
		var t := (x - screen.x / 2.0) / wave * TAU + phase
		pts.append(Vector2(x, ground_y - height * (0.65 + 0.35 * sin(t))))
		x += 20.0
	var outline := pts.duplicate()
	pts.append(Vector2(screen.x + 20.0, ground_y))
	pts.append(Vector2(0, ground_y))
	draw_colored_polygon(pts, color)
	draw_polyline(outline, Color(OUT, 0.18), 3.0, true)


func _draw_cone(base: Vector2) -> void:
	var tri := PackedVector2Array([base + Vector2(-18, 0), base + Vector2(0, -50), base + Vector2(18, 0)])
	draw_colored_polygon(tri, CONE)
	draw_line(base + Vector2(-11, -18), base + Vector2(11, -18), Color.WHITE, 7.0)
	tri.append(tri[0])
	draw_polyline(tri, OUT, 3.5, true)
	draw_rect(Rect2(base + Vector2(-26, -2), Vector2(52, 10)), CONE)
	draw_rect(Rect2(base + Vector2(-26, -2), Vector2(52, 10)), OUT, false, 3.0)
