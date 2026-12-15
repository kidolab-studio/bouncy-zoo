extends Node2D
# Kuaför salonunun arka planı (kodla çizilir; görsel dosya yok): pembe çizgili duvar kâğıdı, altta nane yeşili lambri,
# tepede sarkan iki yuvarlak lamba, koltuğun arkasında altın çerçeveli kemerli büyük duvar aynası (ışıltılı açık mavi
# cam), solda müşterinin girdiği camlı kapı (dışarıda gökyüzü ve çimen), kapının yanında saksıda bitki, altta lila ve
# beyaz damalı zemin. Her şey ekranın tamamını kaplar.

const OUT := Color("3b2f6b")
const WALL := Color("ffe8f1")
const STRIPE := Color("ffd6e6")
const WAINSCOT := Color("bff0dc")
const WAINSCOT_LINE := Color("9fe0c6")
const LAMP := Color("ffd23f")
const FLOOR_A := Color("efe6ff")
const FLOOR_B := Color("ffffff")
const FRAME := Color("ffcc33")
const FRAME_DARK := Color("e0a010")
const GLASS := Color("cfeaff")
const SKY := Color("bfe6ff")
const GRASS := Color("8ee07a")
const DOOR := Color("a070f0")
const POT := Color("ff8a3d")
const LEAF := Color("5cc95c")

var screen := Vector2(1280, 720)
var floor_y: float = 640.0
var _area := Rect2(0, 0, 1280, 720)
var _mirror := Rect2()
var _door := Rect2()


## floor_y: zeminin üst kenarı; area: tasarım alanı; chair_x: koltuğun ortası (ayna onun arkasında); top: arayüzün
## altı (ayna bundan aşağıda başlar)
func layout(screen_size: Vector2, floor_top: float, area: Rect2, chair_x: float, top: float) -> void:
	screen = screen_size
	floor_y = floor_top
	_area = area
	var wainscot := _wainscot_y()
	var mirror_w := clampf(area.size.x * 0.27, 300.0, 360.0)
	_mirror = Rect2(chair_x - mirror_w / 2.0, top + 10.0, mirror_w, wainscot - 30.0 - top)
	var door_h := clampf((floor_y - area.position.y) * 0.62, 280.0, 420.0)
	var door_w := clampf(area.size.x * 0.15, 170.0, 210.0)
	_door = Rect2(area.position.x - door_w * 0.3, floor_y - door_h, door_w, door_h)
	queue_redraw()


## Kapının ortası (müşteri buradan girer)
func door_center_x() -> float:
	return _door.get_center().x


func _wainscot_y() -> float:
	return floor_y - clampf((floor_y - _area.position.y) * 0.2, 80.0, 120.0)


func _draw() -> void:
	# Duvar kâğıdı: dikey çizgiler (ekranın ortasından hizalı), aralarda küçük kalpler
	draw_rect(Rect2(0, 0, screen.x, floor_y), WALL)
	var stripe := 56.0
	var x := fmod(screen.x / 2.0, stripe * 2.0) - stripe * 2.0
	while x < screen.x:
		draw_rect(Rect2(x, 0, stripe, floor_y), STRIPE)
		x += stripe * 2.0
	var wainscot := _wainscot_y()
	draw_rect(Rect2(0, wainscot, screen.x, floor_y - wainscot), WAINSCOT)
	x = fmod(screen.x / 2.0, 40.0) - 40.0
	while x < screen.x:
		draw_line(Vector2(x, wainscot + 10.0), Vector2(x, floor_y - 6.0), WAINSCOT_LINE, 4.0)
		x += 40.0
	draw_line(Vector2(0, wainscot), Vector2(screen.x, wainscot), Color(OUT, 0.3), 6.0)
	_draw_mirror()
	_draw_door()
	_draw_lamps()
	_draw_floor()
	_draw_plant(Vector2(_door.end.x + 70.0, floor_y))


# Kemerli büyük duvar aynası: altın çerçeve, açık mavi cam, çapraz ışıltı çizgileri
func _draw_mirror() -> void:
	if _mirror.size.y < 60.0:
		return
	var frame := _arch(_mirror.grow(16.0))
	draw_colored_polygon(Geometry2D.offset_polygon(frame, 5.0)[0], OUT)
	draw_colored_polygon(frame, FRAME)
	var glass := _arch(_mirror)
	draw_colored_polygon(Geometry2D.offset_polygon(glass, 4.0)[0], FRAME_DARK)
	draw_colored_polygon(glass, GLASS)
	var w := _mirror.size.x
	for k in 2:
		var x0 := _mirror.position.x + w * (0.18 + 0.2 * k)
		var y0 := _mirror.end.y - _mirror.size.y * 0.15
		draw_line(Vector2(x0, y0), Vector2(x0 + w * 0.35, y0 - w * 0.5), Color(1, 1, 1, 0.55), 14.0 - 6.0 * k, true)
	# Çerçevede incili süs
	for k in 7:
		var a := PI + PI * (k + 0.5) / 7.0
		var r := w / 2.0 + 8.0
		Cizim.daire(self, Vector2(_mirror.get_center().x, _mirror.position.y + w / 2.0) + Vector2.from_angle(a) * r, 5.0, Color.WHITE)


# Dikdörtgenin üstü yarım daire olan kemer biçimi
func _arch(rect: Rect2) -> PackedVector2Array:
	var points := PackedVector2Array()
	var r := rect.size.x / 2.0
	var c := Vector2(rect.get_center().x, rect.position.y + r)
	points.append(Vector2(rect.position.x, rect.end.y))
	for k in 25:
		points.append(c + Vector2.from_angle(PI + PI * k / 24.0) * r)
	points.append(rect.end)
	return points


# Solda camlı kapı: mor çerçeve, camdan gökyüzü ve çimen, yuvarlak kulp
func _draw_door() -> void:
	var d := _door
	draw_rect(d.grow(14.0), OUT)
	draw_rect(d.grow(10.0), DOOR)
	var glass := Rect2(d.position + Vector2(18, 18), d.size - Vector2(36, 36 + d.size.y * 0.25))
	draw_rect(glass.grow(4.0), OUT)
	draw_rect(glass, SKY)
	draw_rect(Rect2(glass.position.x, glass.end.y - glass.size.y * 0.25, glass.size.x, glass.size.y * 0.25), GRASS)
	Cizim.daire(self, glass.position + Vector2(glass.size.x * 0.65, glass.size.y * 0.25), 16.0, Color.WHITE)
	Cizim.daire(self, glass.position + Vector2(glass.size.x * 0.5, glass.size.y * 0.27), 12.0, Color.WHITE)
	draw_line(glass.position + Vector2(glass.size.x * 0.15, glass.size.y * 0.7), glass.position + Vector2(glass.size.x * 0.45, glass.size.y * 0.35), Color(1, 1, 1, 0.6), 8.0, true)
	var panel := Rect2(d.position.x + 18, d.end.y - d.size.y * 0.25 + 6.0, d.size.x - 36, d.size.y * 0.25 - 24.0)
	draw_rect(panel.grow(3.0), OUT)
	draw_rect(panel, DOOR.lightened(0.25))
	var knob := Vector2(d.end.x - 26.0, d.end.y - d.size.y * 0.36)
	Cizim.daire(self, knob, 12.0, OUT)
	Cizim.daire(self, knob, 8.0, FRAME)


# Tepeden sarkan iki yuvarlak lamba (aynanın iki yanında)
func _draw_lamps() -> void:
	for dx in [-0.36, 0.36]:
		var lamp := Vector2(_mirror.get_center().x + dx * _area.size.x, 70.0)
		if lamp.x < _area.position.x + 60.0 or lamp.x > _area.end.x - 60.0:
			continue
		draw_line(Vector2(lamp.x, 0), lamp, OUT, 4.0)
		var glow := PackedVector2Array([lamp, lamp + Vector2(-110, 260), lamp + Vector2(110, 260)])
		draw_colored_polygon(glow, Color(1.0, 0.96, 0.7, 0.18))
		Cizim.daire(self, lamp + Vector2(0, 16), 30.0, OUT)
		Cizim.daire(self, lamp + Vector2(0, 16), 25.0, Color("ff9fc4"))
		draw_rect(Rect2(lamp.x - 30.0, lamp.y + 16.0, 60.0, 16.0), Color("ff9fc4"))
		draw_line(Vector2(lamp.x - 32.0, lamp.y + 32.0), Vector2(lamp.x + 32.0, lamp.y + 32.0), OUT, 5.0)
		Cizim.daire(self, lamp + Vector2(0, 34), 12.0, LAMP)


# Lila ve beyaz damalı zemin (ekranın sonuna kadar)
func _draw_floor() -> void:
	draw_rect(Rect2(0, floor_y, screen.x, screen.y - floor_y), FLOOR_B)
	var tile := 56.0
	var row := 0
	var y := floor_y
	while y < screen.y:
		var x := fmod(screen.x / 2.0, tile * 2.0) - tile * 2.0 + (tile if row % 2 == 1 else 0.0)
		while x < screen.x:
			draw_rect(Rect2(x, y, tile, tile), FLOOR_A)
			x += tile * 2.0
		y += tile
		row += 1
	draw_line(Vector2(0, floor_y), Vector2(screen.x, floor_y), OUT, 5.0)


# Saksıda yapraklı bitki (kapının yanında)
func _draw_plant(at: Vector2) -> void:
	for a in [-2.2, -1.75, -1.4, -1.05, -0.7]:
		var tip := at + Vector2(0, -60) + Vector2.from_angle(a) * 70.0
		var leaf := PackedVector2Array([at + Vector2(0, -50), tip + Vector2.from_angle(a + 1.57) * 12.0, tip, tip - Vector2.from_angle(a + 1.57) * 12.0])
		draw_colored_polygon(Geometry2D.offset_polygon(leaf, 4.0)[0], OUT)
		draw_colored_polygon(leaf, LEAF)
	var pot := PackedVector2Array([at + Vector2(-36, -64), at + Vector2(36, -64), at + Vector2(26, 0), at + Vector2(-26, 0)])
	draw_colored_polygon(Geometry2D.offset_polygon(pot, 5.0)[0], OUT)
	draw_colored_polygon(pot, POT)
	draw_rect(Rect2(at.x - 40, at.y - 70, 80, 14), OUT)
	draw_rect(Rect2(at.x - 36, at.y - 67, 72, 8), POT.lightened(0.2))
