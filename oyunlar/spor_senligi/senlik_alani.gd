extends Node2D
# Şenlik alanı (Field): oyunun merkezi; sabit, kaydırmasız harita (tasarım alanı 1280x720; çimen ekranı kaplar).
# Altı mekân (ayarlar.gd VENUES): renkli yuvarlak platformda dalın simgesi (dal_simgesi.gd). Ortadaki meydanda kürsü,
# mekânlara giden kum yollar, ağaçlar, üstte flamalar ve gün yıldızları (yildizlar.gd; sağdaki iki nokta günün dalları).
# Kapalı mekân soluk; önünde kırmızı kurdele ve balonlar (açıldığı gün open_venue ile kurdele kopar, balonlar uçar).
# Günün iki dalı parlar ve hafifçe zıplar (sıra serbest); biten dalın platformunda madalya asılı. Rekoru olan mekânda
# rekoru kıran hayvanın yüzüyle altın bayrak. Açık her mekâna dokununca venue_pressed (günün dalı değilse ya da bugün
# bittiyse serbest oyun: günü ilerletmez, oyun karar verir); kapalı mekân sallanır.
# Bayrak koşusunun (12. gün) mekânı ortadaki meydandır: o gün kürsü parlar ve zıplar, bitince meydanda madalya;
# sonsuz şenlikte (relay_open) meydana dokununca bayrak koşusu serbest oynanır.
# Düğüm tasarım alanının sol üstündedir; dokunmayı oyun iletir (touch_down).

const Settings := preload("res://oyunlar/spor_senligi/ayarlar.gd")
const EventIcon := preload("res://oyunlar/spor_senligi/dal_simgesi.gd")
const Medal := preload("res://oyunlar/spor_senligi/madalya.gd")
const Stars := preload("res://oyunlar/spor_senligi/yildizlar.gd")
const OUT := Color("3b2f6b")
const GRASS := Color("9adf78")
const GRASS_DARK := Color("86d266")
const PATH := Color("f4dca6")
const PATH_EDGE := Color("e3c27e")
const GOLD := Color("ffcc33")
const RIBBON := Color("ff5a7a")

signal venue_pressed(id: String)

var sounds: Node
var effects: Node2D
var today: Array = []                  # günün dalları
var done: Array = []                   # bugün biten dallar
var open: Array[String] = []           # açık mekânlar
var records: Dictionary = {}           # dal → {"deger", "hayvan"} (oyunun kayıtları)
var ranks: Dictionary = {}             # dal → bugünkü madalyasının sırası (1 altın, 2 gümüş, 3 bronz)
var opening: Dictionary = {}           # açılan mekân → kurdelenin kopuşu (0..1)
var relay_open: bool = false           # meydandaki bayrak koşusu günün dalı olmasa da oynanır (sonsuz şenlik)
var stars: Stars
var screen := Rect2(0, 0, 1280, 720)

var _faces := {}
var _wiggle: Dictionary = {}           # mekân → sallanma (1 → 0)
var _time: float = 0.0


func _ready() -> void:
	for id in Settings.ANIMALS:
		_faces[id] = load("res://oyunlar/spor_senligi/gorseller/yuz_%s.svg" % id)
	stars = Stars.new()
	stars.z_index = 2
	add_child(stars)
	stars.setup(Settings.DAYS.size())
	stars.layout(Settings.STARS_CENTER, Settings.STARS_WIDTH)


func layout(screen_local: Rect2) -> void:
	screen = screen_local
	queue_redraw()


## Günün durumu: günün dalları, bitenler, açık mekânlar
func setup(day_events: Array, done_today: Array, open_list: Array[String]) -> void:
	today = day_events
	done = done_today
	open = open_list
	stars.set_served(done.size(), today.size())
	queue_redraw()


func is_open(id: String) -> bool:
	return id == Settings.RELAY or (open.has(id) and not opening.has(id))


## Günün bitmemiş ilk dalı (yoksa "")
func next_venue() -> String:
	for id: String in today:
		if not done.has(id):
			return id
	return ""


func venue_center(id: String) -> Vector2:
	return Settings.PLAZA if id == Settings.RELAY else Settings.VENUES[id]["at"]


func hint() -> Dictionary:
	var id := next_venue()
	if id == "" or not opening.is_empty():
		return {}
	return IpucuEli.dokun(effects.to_local(to_global(venue_center(id))))


func touch_down(point: Vector2) -> bool:
	var p := to_local(point)
	if (today.has(Settings.RELAY) or relay_open) and p.distance_to(Settings.PLAZA) <= Settings.VENUE_RADIUS * 1.2:
		sounds.play("pop", 1.1)
		venue_pressed.emit(Settings.RELAY)
		return true
	for id: String in Settings.VENUES:
		if p.distance_to(venue_center(id)) > Settings.VENUE_RADIUS * 1.1:
			continue
		if is_open(id):
			sounds.play("pop", 1.1)
			venue_pressed.emit(id)
		else:
			_wiggle[id] = 1.0
			sounds.play("hayir", 0.9)
		return true
	return false


## Mekânlar açılır: kurdele kopar, balonlar uçar, yıldızlar (bitince döner)
func open_venues(ids: Array[String]) -> void:
	for id in ids:
		opening[id] = 0.0
	sounds.play("temiz")
	for id in ids:
		effects.stars(effects.to_local(to_global(venue_center(id))), 200.0)
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void:
		for id in ids:
			opening[id] = v, 0.0, 1.0, Settings.OPENING_TIME)
	await tween.finished
	for id in ids:
		opening.erase(id)
	sounds.play("alkis")


func _process(delta: float) -> void:
	_time += delta
	for id in _wiggle.keys():
		_wiggle[id] = maxf(_wiggle[id] - delta * 2.5, 0.0)
		if _wiggle[id] <= 0.0:
			_wiggle.erase(id)
	queue_redraw()


# --- Çizim ---

func _draw() -> void:
	var left := screen.position.x - 10.0
	var right := screen.end.x + 10.0
	draw_rect(Rect2(left, screen.position.y - 10.0, right - left, screen.size.y + 20.0), GRASS)
	# Çimen benekleri (ekran boyunca)
	var x := left - fmod(left, 90.0)
	var row := 0
	var y := screen.position.y - fmod(screen.position.y, 70.0)
	while y < screen.end.y:
		x = left - fmod(left, 90.0) + (45.0 if row % 2 == 1 else 0.0)
		while x < right:
			Cizim.daire(self, Vector2(x, y), 9.0, GRASS_DARK)
			x += 90.0
		y += 70.0
		row += 1
	# Üstte flama dizisi (ekran boyunca)
	var top := screen.position.y + 6.0
	x = left
	var k := 0
	while x < right:
		var c: Color = [Color("ff5a6e"), Color("ffd23f"), Color("5cc95c"), Color("4fa8ff"), Color("a66bff")][k % 5]
		draw_colored_polygon(PackedVector2Array([Vector2(x, top), Vector2(x + 44.0, top + 4.0), Vector2(x + 22.0, top + 34.0)]), c)
		x += 52.0
		k += 1
	draw_polyline(PackedVector2Array([Vector2(left, top), Vector2(right, top + 4.0)]), OUT, 3.0)
	# Meydandan mekânlara kum yollar
	for id: String in Settings.VENUES:
		var a := Settings.PLAZA
		var b := venue_center(id)
		draw_line(a, b, PATH_EDGE, 46.0)
		draw_line(a, b, PATH, 36.0)
	# Ağaçlar (tasarım alanında, mekânların arasında)
	for t in [Vector2(90, 470), Vector2(1190, 470), Vector2(640, 200), Vector2(120, 170), Vector2(1160, 160), Vector2(640, 660)]:
		_tree(t)
	_plaza()
	for id: String in Settings.VENUES:
		_venue(id)


func _tree(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-8, 10), Vector2(16, 30)), Color("8a5a2c"))
	for p in [Vector3(0, -10, 34), Vector3(-22, 6, 24), Vector3(22, 6, 24)]:
		Cizim.daire(self, at + Vector2(p.x, p.y), p.z + 3.0, OUT)
	for p in [Vector3(0, -10, 34), Vector3(-22, 6, 24), Vector3(22, 6, 24)]:
		Cizim.daire(self, at + Vector2(p.x, p.y), p.z, Color("5cc24a"))
	Cizim.daire(self, at + Vector2(-10, -20), 8.0, Color(1, 1, 1, 0.35))


# Ortadaki meydan: yuvarlak taş meydan ve üç basamaklı kürsü
func _plaza() -> void:
	var lit := today.has(Settings.RELAY) and not done.has(Settings.RELAY)
	var c := Settings.PLAZA + Vector2(0, -6.0 * absf(sin(_time * 3.0)) if lit else 0.0)
	if lit:
		draw_set_transform(c, 0.0, Vector2(1.0, 0.6))
		Cizim.daire(self, Vector2.ZERO, 124.0 + 4.0 * sin(_time * 5.0), Color(GOLD, 0.55))
		draw_set_transform(Vector2.ZERO)
	draw_set_transform(c, 0.0, Vector2(1.0, 0.6))
	Cizim.daire(self, Vector2.ZERO, 110.0, PATH_EDGE)
	Cizim.daire(self, Vector2.ZERO, 100.0, PATH)
	draw_set_transform(Vector2.ZERO)
	var steps := [[Vector2(-66, -10), Vector2(44, 34), Color("c6a8ff")], [Vector2(-22, -36), Vector2(44, 60), Color("ffd27a")],
		[Vector2(22, -20), Vector2(44, 44), Color("9fe08a")]]
	for s in steps:
		var r := Rect2(c + (s[0] as Vector2), s[1])
		draw_rect(r, s[2])
		draw_rect(r, OUT, false, 3.0)
	draw_colored_polygon(_star(c + Vector2(0, -8), 12.0), GOLD)
	if done.has(Settings.RELAY):
		var m := c + Vector2(70, -60)
		draw_line(m + Vector2(-10, -26), m, Color("ff5a7a"), 7.0)
		draw_line(m + Vector2(10, -26), m, Color("d93a5e"), 7.0)
		Medal.draw_medal(self, m, 22.0)


func _venue(id: String) -> void:
	var c := venue_center(id)
	var r := Settings.VENUE_RADIUS
	var color: Color = Settings.VENUES[id]["color"]
	var lit := today.has(id) and not done.has(id) and is_open(id)
	var bob := -6.0 * absf(sin(_time * 3.0)) if lit else 0.0
	var wig: float = 0.12 * sin(_time * 30.0) * _wiggle.get(id, 0.0)
	c += Vector2(0, bob)
	# Gölge
	draw_set_transform(venue_center(id) + Vector2(0, r * 0.82), 0.0, Vector2(1.0, 0.3))
	Cizim.daire(self, Vector2.ZERO, r * 0.9, Color(OUT, 0.18))
	draw_set_transform(c, wig, Vector2.ONE)
	if lit:
		Cizim.daire(self, Vector2.ZERO, r + 14.0 + 4.0 * sin(_time * 5.0), Color(GOLD, 0.55))
	var closed := not open.has(id)
	Cizim.daire(self, Vector2.ZERO, r + 3.0, OUT)
	Cizim.daire(self, Vector2.ZERO, r, color)
	Cizim.daire(self, Vector2.ZERO, r * 0.78, Color.WHITE)
	EventIcon.draw(self, id, Vector2.ZERO, r * 1.25)
	if closed or opening.has(id):
		var t: float = opening.get(id, 0.0)
		if t < 0.5:
			Cizim.daire(self, Vector2.ZERO, r, Color(0.85, 0.85, 0.9, 0.6 * (1.0 - t * 2.0)))
		_ribbon(r, t)
	draw_set_transform(Vector2.ZERO)
	# Biten dal: platformun sağ üstünde madalya
	if done.has(id):
		var m := c + Vector2(r * 0.72, -r * 0.72)
		draw_line(m + Vector2(-10, -26), m, Color("ff5a7a"), 7.0)
		draw_line(m + Vector2(10, -26), m, Color("d93a5e"), 7.0)
		Medal.draw_medal(self, m, 22.0, int(ranks.get(id, 1)))
	# Rekor bayrağı: rekoru kıran hayvanın yüzü (yalnızca rekorlu dallarda)
	if records.has(id) and open.has(id) and Settings.EVENTS.get(id, {}).get("record", false):
		var foot := c + Vector2(-r * 0.92, r * 0.3)
		var pole_top := foot + Vector2(0, -r * 1.25)
		draw_line(foot, pole_top, OUT, 5.0)
		var flag := PackedVector2Array([pole_top, pole_top + Vector2(70, 26), pole_top + Vector2(0, 52)])
		draw_colored_polygon(flag, GOLD)
		flag.append(flag[0])
		draw_polyline(flag, OUT, 3.0)
		var who: String = records[id].get("hayvan", "")
		if _faces.has(who):
			var s := 40.0
			draw_texture_rect(_faces[who], Rect2(pole_top + Vector2(4, 6), Vector2(s, s)), false)


# Kapalı mekânın kurdelesi (t: kopuş 0..1) ve balonları
func _ribbon(r: float, t: float) -> void:
	var a := 1.0 - t
	if t < 0.05:
		draw_line(Vector2(-r, -r * 0.2), Vector2(r, r * 0.2), OUT, 16.0)
		draw_line(Vector2(-r, -r * 0.2), Vector2(r, r * 0.2), RIBBON, 11.0)
		Cizim.daire(self, Vector2.ZERO, 16.0, OUT)
		Cizim.daire(self, Vector2.ZERO, 12.0, RIBBON)
		for side in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(side * 26, -18), Vector2(side * 26, 18)]), RIBBON)
	else:
		# Kopan iki parça aşağı sarkıp solar
		for side in [-1.0, 1.0]:
			var end := Vector2(side * r, side * r * 0.2)
			var tip := end + Vector2(-side * r * 0.5 * (1.0 - t), r * 0.9 * t)
			draw_line(end, tip, Color(RIBBON, a), 11.0)
	# Balonlar: kapalıyken platformun üstünde sallanır, açılınca yukarı uçar
	for k in 3:
		var bx := (k - 1) * 30.0
		var by := -r - 40.0 - k % 2 * 12.0 + 3.0 * sin(_time * 2.0 + k) - t * 260.0
		var col: Color = [Color("ff5a6e"), Color("ffd23f"), Color("4fa8ff")][k]
		draw_line(Vector2(bx, by + 18.0), Vector2(0, -r * 0.6), Color(OUT, 0.6 * a), 2.0)
		Cizim.daire(self, Vector2(bx, by), 17.0, Color(OUT, a))
		Cizim.daire(self, Vector2(bx, by), 14.0, Color(col, a))


func _star(c: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 10:
		out.append(c + Vector2.from_angle(-PI / 2.0 + PI * k / 5.0) * (r if k % 2 == 0 else r * 0.45))
	return out
