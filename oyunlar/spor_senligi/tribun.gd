extends Node2D
# Tribün (Stands): pistin arkasında ekran boyunca uzanan üç basamaklı renkli sıralar ve üstünde tezahürat eden arkadaş
# hayvanlar (yarışmazlar, sporcuyu izleyip sevinirler). Düğüm tasarım alanının sol üstündedir; sıralar ekranın iki
# kenarına kadar çizilir, arkadaşlar tasarım alanında durur (ayarlar.gd SPECTATOR_SPOTS).

const Settings := preload("res://oyunlar/spor_senligi/ayarlar.gd")
const Animal := preload("res://oyunlar/spor_senligi/hayvan.gd")
const ROW_COLORS: Array[Color] = [Color("ff8fb0"), Color("ffcc4d"), Color("6cc6ff")]
const ROW_SIDE: Array[Color] = [Color("d9608a"), Color("d9a21e"), Color("3f9ad9")]
const OUT := Color("3b2f6b")

var _fans: Array[Node2D] = []
var _screen := Rect2(0, 0, 1280, 720)     # ekranın tamamı (yerel birimde)


## ids[i] SPECTATOR_SPOTS[i]'ye oturur; avoid'deki x'lere yakın yerler boş kalır (kürsüdeki sporcunun ve madalya
## askısının arkası)
func setup(ids: Array[String], avoid: Array[float] = []) -> void:
	for fan in _fans:
		fan.queue_free()
	_fans.clear()
	# Arka sıradan öne doğru eklenir: öndeki arkadaş arkadakinin önünde çizilir
	for row in Settings.STAND_ROWS:
		for i in ids.size():
			var spot := Settings.SPECTATOR_SPOTS[i]
			if int(spot.y) != row or avoid.any(func(x: float) -> bool: return absf(spot.x - x) < Settings.STAND_GAP):
				continue
			var fan := Animal.new()
			add_child(fan)
			fan.setup(Settings.animal(ids[i]), Settings.SPECTATOR_SIZE)
			fan.position = Settings.spectator_point(spot)
			fan.set_happy()
			_fans.append(fan)
	queue_redraw()


func layout(screen: Rect2) -> void:
	_screen = screen
	queue_redraw()


## Bütün arkadaşlar bir yere bakar (sporcu, madalya)
func watch(point: Vector2) -> void:
	for fan in _fans:
		fan.watch(point)


## Sevinç: big ise dans ederler, değilse birer kez zıplarlar (sırayla, dağınık)
func cheer(big: bool) -> void:
	for i in _fans.size():
		if big:
			_fans[i].dance(i * 0.08, 3)
		else:
			_fans[i].dance(i * 0.06, 1)


func _draw() -> void:
	var left := _screen.position.x - 10.0
	var right := _screen.end.x + 10.0
	# Arkadaki duvar ve sıralar (önden görünen basamaklar: üst yüz açık, ön yüz koyu)
	var back_top := Settings.STAND_TOP - 30.0
	var bottom := Settings.STAND_TOP + Settings.STAND_ROWS * Settings.STAND_ROW_HEIGHT
	draw_rect(Rect2(left, back_top, right - left, bottom - back_top), Color("8f7fd1"))
	draw_line(Vector2(left, back_top), Vector2(right, back_top), OUT, 5.0)
	# Duvarın üstünde flama dizisi
	var flag_w := 46.0
	var x := left
	var k := 0
	while x < right:
		var c: Color = [Color("ff5a6e"), Color("ffd23f"), Color("5cc95c"), Color("4fa8ff"), Color("a66bff")][k % 5]
		draw_colored_polygon(PackedVector2Array([Vector2(x, back_top), Vector2(x + flag_w, back_top), Vector2(x + flag_w / 2.0, back_top + 30.0)]), c)
		x += flag_w + 8.0
		k += 1
	for row in Settings.STAND_ROWS:
		var y := Settings.STAND_TOP + row * Settings.STAND_ROW_HEIGHT
		var seat := Settings.STAND_ROW_HEIGHT * 0.4
		draw_rect(Rect2(left, y, right - left, seat), ROW_COLORS[row % 3])
		draw_rect(Rect2(left, y + seat, right - left, Settings.STAND_ROW_HEIGHT - seat), ROW_SIDE[row % 3])
		draw_line(Vector2(left, y + seat), Vector2(right, y + seat), OUT, 3.0)
		draw_line(Vector2(left, y + Settings.STAND_ROW_HEIGHT), Vector2(right, y + Settings.STAND_ROW_HEIGHT), OUT, 3.0)
