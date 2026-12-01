extends Node2D
# Pastanenin arka duvarı: krem-pembe çizgili duvar kağıdı, tepede pembe-beyaz tenteli saçak ve renkli bayrak dizisi,
# solda müşterilerin girdiği yuvarlak camlı kapı, ortada bulutlu pencere. Her şey ekranın tamamını kaplar; tezgah
# (tezgah.gd) bunun önünde, müşteri ikisinin arasındadır. Görsel dosya yok, hepsi kodla çizilir.

const OUT := Color("3b2f6b")
const WALL := Color("fff1e6")
const WALL_STRIPE := Color("ffe4ec")
const AWNING := Color("ff8fb5")
const DOOR := Color("ffb37a")
const DOOR_DARK := Color("e98d50")
const SKY := Color("9fd8ff")
const SKY_LIGHT := Color("d4efff")
const FLAGS := [Color("ff7b9c"), Color("ffd23f"), Color("7cc8ff"), Color("8ee07a"), Color("b98cff")]

var screen := Vector2(1280, 720)
var counter_y: float = 530.0
var _door: Rect2
var _window: Rect2


## counter_y: tezgahın arka kenarı (duvarın görünen alt sınırı), area: tasarım alanı
func layout(screen_size: Vector2, counter: float, area: Rect2, product_x: float) -> void:
	screen = screen_size
	counter_y = counter
	var door_w := clampf(area.size.y * 0.25, 150.0, 190.0)
	_door = Rect2(area.position.x + 24.0, counter_y - door_w * 2.1, door_w, door_w * 2.1 + 20.0)
	var w := clampf(area.size.y * 0.34, 190.0, 250.0)
	_window = Rect2(product_x - w / 2.0, area.position.y + area.size.y * 0.2, w, w * 0.72)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, screen.x, counter_y + 10.0), WALL)
	# Dikey çizgiler ekranın ortasından hizalanır (her ekran oranında simetrik)
	var stripe := 46.0
	var x := fmod(screen.x / 2.0, stripe * 2.0) - stripe * 2.0
	while x < screen.x:
		draw_rect(Rect2(x, 0, stripe, counter_y + 10.0), WALL_STRIPE)
		x += stripe * 2.0
	_draw_window()
	_draw_door()
	_draw_awning()


# Tepede tenteli saçak: pembe-beyaz şeritler, altta yarım daire dilimler; altında bayrak dizisi
func _draw_awning() -> void:
	var h := 44.0
	var w := 64.0
	var x0 := fmod(screen.x / 2.0, w * 2.0) - w * 2.0
	var x := x0
	var k := 0
	while x < screen.x + w:
		var color: Color = AWNING if k % 2 == 0 else Color.WHITE
		draw_rect(Rect2(x, 0, w, h), color)
		draw_circle(Vector2(x + w / 2.0, h), w / 2.0, color)
		draw_arc(Vector2(x + w / 2.0, h), w / 2.0, 0.0, PI, 16, OUT, 4.0, true)
		x += w
		k += 1
	draw_line(Vector2(0, h), Vector2(screen.x, h), Color(OUT, 0.25), 3.0)
	# Bayrak dizisi: hafif sarkan ip, üçgen bayraklar
	var y0 := h + w / 2.0 + 30.0
	var flag := 46.0
	var count := int(screen.x / flag) + 2
	var points := PackedVector2Array()
	for i in count + 1:
		var px := fmod(screen.x / 2.0, flag) - flag + i * flag
		points.append(Vector2(px, y0 + 10.0 * sin(px / screen.x * PI * 3.0)))
	draw_polyline(points, Color(OUT, 0.6), 3.0, true)
	for i in count:
		var a := points[i]
		var b := points[i + 1]
		var tri := PackedVector2Array([a + (b - a) * 0.12, a + (b - a) * 0.88, (a + b) / 2.0 + Vector2(0, flag * 0.6)])
		draw_colored_polygon(tri, FLAGS[posmod(i, FLAGS.size())])
		tri.append(tri[0])
		draw_polyline(tri, OUT, 2.5, true)


func _draw_window() -> void:
	var r := _window
	_rounded(r.grow(12.0), Color.WHITE, 16, OUT, 6)
	draw_rect(r, SKY)
	draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.45)), SKY_LIGHT.lerp(SKY, 0.4))
	draw_circle(r.position + Vector2(r.size.x * 0.8, r.size.y * 0.26), r.size.x * 0.09, Color("ffe066"))
	for c: Vector3 in [Vector3(0.28, 0.5, 1.0), Vector3(0.62, 0.72, 0.8)]:
		var center := r.position + Vector2(c.x, c.y) * r.size
		var s := r.size.x * 0.07 * c.z
		for o: Vector3 in [Vector3(-1.2, 0.2, 0.8), Vector3(0.0, -0.3, 1.1), Vector3(1.2, 0.2, 0.8)]:
			draw_circle(center + Vector2(o.x, o.y) * s, s * o.z, Color.WHITE)
	draw_line(Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, r.end.y), Color.WHITE, 10.0)
	draw_rect(r, OUT, false, 5.0)
	# Pembe yarım tente
	var top := Rect2(r.position.x - 22.0, r.position.y - 34.0, r.size.x + 44.0, 30.0)
	var n := 6
	var w := top.size.x / n
	for i in n:
		var color: Color = AWNING if i % 2 == 0 else Color.WHITE
		draw_rect(Rect2(top.position.x + i * w, top.position.y, w, top.size.y), color)
		draw_circle(Vector2(top.position.x + i * w + w / 2.0, top.end.y), w / 2.0, color)
		draw_arc(Vector2(top.position.x + i * w + w / 2.0, top.end.y), w / 2.0, 0.0, PI, 12, OUT, 3.5, true)
	draw_rect(top, OUT, false, 4.0)


func _draw_door() -> void:
	var r := _door
	_rounded(r.grow(10.0), Color.WHITE, 20, OUT, 6)
	_rounded(r, DOOR, 14, OUT, 5)
	# İki panel, yuvarlak cam, tokmak
	_rounded(Rect2(r.position.x + r.size.x * 0.14, r.position.y + r.size.y * 0.52, r.size.x * 0.72, r.size.y * 0.36), DOOR_DARK, 10, Color(OUT, 0.5), 3)
	var glass := Vector2(r.get_center().x, r.position.y + r.size.y * 0.27)
	draw_circle(glass, r.size.x * 0.3 + 5.0, OUT)
	draw_circle(glass, r.size.x * 0.3, SKY_LIGHT)
	draw_circle(glass + Vector2(-r.size.x * 0.1, -r.size.x * 0.1), r.size.x * 0.08, Color(1, 1, 1, 0.8))
	var knob := Vector2(r.end.x - r.size.x * 0.16, r.position.y + r.size.y * 0.47)
	draw_circle(knob, 11.0, OUT)
	draw_circle(knob, 7.0, Color("ffd23f"))


func _rounded(rect: Rect2, color: Color, radius: int, border: Color, border_width: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	draw_style_box(box, rect)
