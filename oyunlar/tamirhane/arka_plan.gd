extends Node2D
# Garajın arka planı: açık mavi tahta panelli duvar (altında daha koyu şerit), tepede lacivert tavan kirişi ve sarkan
# iki lamba (yumuşak ışık konileriyle), solda araçların girdiği, sağda test sürüşünde çıktıkları büyük garaj kapıları
# (dışarıda gökyüzü, bulut ve yol; kepenkler yukarıda sarılı), duvarda alet siluetli delikli askı panosu, altta açık
# gri karolu zemin ve ortada iki yanı rampalı sarı kaldırma platformu. Her şey ekranın tamamını kaplar; görsel dosya
# yok, hepsi kodla çizilir.

const OUT := Color("3b2f6b")
const WALL := Color("e6f2ff")
const WALL_LINE := Color("d3e6fa")
const WAINSCOT := Color("bcd9f5")
const BEAM := Color("4a5f9e")
const LAMP := Color("ffd23f")
const FLOOR := Color("dfe5ee")
const FLOOR_LINE := Color("c8d1df")
const SKY := Color("bfe6ff")
const ROAD := Color("9aa6bd")
const GRASS := Color("8ee07a")
const SHUTTER := Color("ff9f40")
const PLATFORM := Color("ffd23f")
const PLATFORM_DARK := Color("e8a21e")
const BOARD := Color("f7d9a8")
const SILHOUETTE := Color("c98b4e")

var screen := Vector2(1280, 720)
var floor_y: float = 640.0
var platform := Rect2(400, 620, 600, 20)
var _area := Rect2(0, 0, 1280, 720)
var _doors: Array[Rect2] = []
var _board := Rect2()


## floor_y: zeminin üst kenarı; platform: kaldırma platformu (üstü aracın yeri); area: tasarım alanı; board: duvardaki
## askı panosu (boşsa çizilmez)
func layout(screen_size: Vector2, floor_top: float, platform_rect: Rect2, area: Rect2, board: Rect2) -> void:
	screen = screen_size
	floor_y = floor_top
	platform = platform_rect
	_area = area
	_board = board
	var h := clampf((floor_y - area.position.y) * 0.62, 260.0, 420.0)
	var w := clampf(area.size.x * 0.17, 180.0, 240.0)
	# Kapılar tasarım alanının iki kenarında; geniş ekranda dışarıya doğru taşmazlar
	_doors = [Rect2(area.position.x - w * 0.35, floor_y - h, w, h), Rect2(area.end.x - w * 0.65, floor_y - h, w, h)]
	queue_redraw()


func _draw() -> void:
	# Duvar: dikey tahta paneller (ekranın ortasından hizalı), altta koyu şerit
	draw_rect(Rect2(0, 0, screen.x, floor_y), WALL)
	var panel := 64.0
	var x := fmod(screen.x / 2.0, panel) - panel
	while x < screen.x:
		draw_line(Vector2(x, 0), Vector2(x, floor_y), WALL_LINE, 4.0)
		x += panel
	var wainscot := floor_y - clampf((floor_y - _area.position.y) * 0.18, 70.0, 110.0)
	draw_rect(Rect2(0, wainscot, screen.x, floor_y - wainscot), WAINSCOT)
	draw_line(Vector2(0, wainscot), Vector2(screen.x, wainscot), Color(OUT, 0.25), 4.0)
	for door in _doors:
		_draw_door(door)
	if _board.size.x > 0.0:
		_draw_board()
	_draw_ceiling()
	_draw_floor()
	_draw_platform()


# Tavan kirişi ve sarkan lambalar (ışık konileri duvara düşer)
func _draw_ceiling() -> void:
	var h := 34.0
	draw_rect(Rect2(0, 0, screen.x, h), BEAM)
	draw_line(Vector2(0, h), Vector2(screen.x, h), OUT, 4.0)
	var x := fmod(screen.x / 2.0, 48.0) - 48.0
	while x < screen.x:
		draw_line(Vector2(x, 6), Vector2(x + 24, h - 6), Color(1, 1, 1, 0.12), 6.0)
		x += 48.0
	var center := _area.get_center().x
	# Ortada lamba yok: orada gün yıldızlarının şeridi durur
	for dx in [-0.3, 0.3]:
		var lamp := Vector2(center + dx * _area.size.x, h + 60.0)
		var cone := PackedVector2Array([lamp + Vector2(-26, 8), lamp + Vector2(26, 8), lamp + Vector2(120, 260), lamp + Vector2(-120, 260)])
		draw_colored_polygon(cone, Color(1.0, 0.97, 0.75, 0.22))
		draw_line(Vector2(lamp.x, h), lamp + Vector2(0, -24), OUT, 4.0)
		var shade := PackedVector2Array([lamp + Vector2(-12, -26), lamp + Vector2(12, -26), lamp + Vector2(34, 6), lamp + Vector2(-34, 6)])
		draw_colored_polygon(shade, BEAM)
		shade.append(shade[0])
		draw_polyline(shade, OUT, 4.0, true)
		Cizim.daire(self, lamp + Vector2(0, 8), 13.0, OUT)
		Cizim.daire(self, lamp + Vector2(0, 8), 9.5, LAMP)


# Garaj kapısı: dışarıda gökyüzü, bulut, çimen ve yol; üstte sarılı turuncu kepenk; kalın çerçeve
func _draw_door(door: Rect2) -> void:
	var frame := door.grow(12.0)
	_rounded(frame, Color("8fa6d6"), 14, OUT, 5)
	draw_rect(door, SKY)
	var road_y := door.end.y - door.size.y * 0.18
	draw_rect(Rect2(door.position.x, road_y - door.size.y * 0.08, door.size.x, door.size.y * 0.08), GRASS)
	draw_rect(Rect2(door.position.x, road_y, door.size.x, door.end.y - road_y), ROAD)
	var dash := door.position.x + 10.0
	while dash < door.end.x - 10.0:
		draw_line(Vector2(dash, road_y + (door.end.y - road_y) * 0.5), Vector2(minf(dash + 24.0, door.end.x - 6.0), road_y + (door.end.y - road_y) * 0.5), Color.WHITE, 5.0)
		dash += 44.0
	var cloud := door.position + Vector2(door.size.x * 0.35, door.size.y * 0.42)
	for c in [Vector2(-22, 4), Vector2(0, -8), Vector2(24, 4)]:
		Cizim.daire(self, cloud + c, 20.0, Color.WHITE)
	# Sarılı kepenk
	var roll := Rect2(door.position.x - 4.0, door.position.y - 4.0, door.size.x + 8.0, door.size.y * 0.16)
	_rounded(roll, SHUTTER, 10, OUT, 4)
	for k in 2:
		var y := roll.position.y + roll.size.y * (0.35 + 0.3 * k)
		draw_line(Vector2(roll.position.x + 8.0, y), Vector2(roll.end.x - 8.0, y), Color(OUT, 0.35), 3.0)
	draw_rect(door, Color(OUT, 1.0), false, 5.0)


# Delikli askı panosu ve alet siluetleri (anahtar, çekiç, tornavida)
func _draw_board() -> void:
	_rounded(_board, BOARD, 12, OUT, 5)
	var step := 26.0
	var y := _board.position.y + step * 0.7
	while y < _board.end.y - step * 0.4:
		var x := _board.position.x + step * 0.7
		while x < _board.end.x - step * 0.4:
			Cizim.daire(self, Vector2(x, y), 3.0, Color(SILHOUETTE, 0.55))
			x += step
		y += step
	var c := _board.get_center()
	var s := _board.size.y * 0.32
	# Anahtar
	var wrench := c + Vector2(-_board.size.x * 0.28, 0.0)
	draw_line(wrench + Vector2(-s * 0.6, s * 0.6), wrench + Vector2(s * 0.45, -s * 0.45), SILHOUETTE, s * 0.22, true)
	Cizim.daire(self, wrench + Vector2(s * 0.55, -s * 0.55), s * 0.28, SILHOUETTE)
	Cizim.daire(self, wrench + Vector2(s * 0.68, -s * 0.68), s * 0.14, BOARD)
	# Çekiç
	var hammer := c
	draw_line(hammer + Vector2(0, s * 0.75), hammer + Vector2(0, -s * 0.4), SILHOUETTE, s * 0.18, true)
	draw_rect(Rect2(hammer + Vector2(-s * 0.45, -s * 0.72), Vector2(s * 0.9, s * 0.34)), SILHOUETTE)
	# Tornavida
	var driver := c + Vector2(_board.size.x * 0.28, 0.0)
	draw_line(driver + Vector2(0, s * 0.75), driver + Vector2(0, -s * 0.05), SILHOUETTE, s * 0.1, true)
	draw_rect(Rect2(driver + Vector2(-s * 0.14, -s * 0.75), Vector2(s * 0.28, s * 0.7)), SILHOUETTE)


# Zemin: açık gri karolar (ortadan hizalı), ekranın sonuna kadar
func _draw_floor() -> void:
	draw_rect(Rect2(0, floor_y, screen.x, screen.y - floor_y), FLOOR)
	draw_line(Vector2(0, floor_y), Vector2(screen.x, floor_y), OUT, 5.0)
	var tile := 80.0
	var x := fmod(screen.x / 2.0, tile) - tile
	while x < screen.x:
		draw_line(Vector2(x, floor_y + 3.0), Vector2(x - 40.0, screen.y), FLOOR_LINE, 3.0)
		x += tile
	var y := floor_y + 28.0
	while y < screen.y:
		draw_line(Vector2(0, y), Vector2(screen.x, y), FLOOR_LINE, 3.0)
		y += 34.0


# Kaldırma platformu: sarı üst, koyu yan; iki yanda rampa
func _draw_platform() -> void:
	var p := platform
	var ramp := p.size.y * 3.2
	for side in [-1.0, 1.0]:
		var edge := p.position.x if side < 0 else p.end.x
		var tri := PackedVector2Array([Vector2(edge, p.position.y), Vector2(edge + side * ramp, p.end.y), Vector2(edge, p.end.y)])
		draw_colored_polygon(tri, PLATFORM_DARK)
		tri.append(tri[0])
		draw_polyline(tri, OUT, 4.0, true)
	draw_rect(p, PLATFORM)
	draw_rect(Rect2(p.position.x, p.position.y + p.size.y * 0.55, p.size.x, p.size.y * 0.45), PLATFORM_DARK)
	var stripe := p.position.x + 16.0
	while stripe < p.end.x - 20.0:
		draw_line(Vector2(stripe, p.position.y + p.size.y * 0.25), Vector2(stripe + 18.0, p.position.y + p.size.y * 0.25), Color(1, 1, 1, 0.7), 3.0)
		stripe += 40.0
	draw_rect(p, OUT, false, 4.0)


func _rounded(rect: Rect2, color: Color, radius: int, border: Color, border_width: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	draw_style_box(box, rect)
