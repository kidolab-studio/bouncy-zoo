extends Node2D
# Kasaba haritası (MailMap): düğüm tasarım alanının sol üstünde; her şey tasarım biriminde (ayarlar.gd ROAD_NODES,
# HOUSE_SPOTS, OFFICE_AT, TREES). Çimen ekranın tamamını kaplar. Yollar (yuvarlak köşeli, ortası kesik çizgili),
# postane, on ev (ev.gd), posta kutuları, ağaçlar kodla çizilir. Mektup bekleyen evin posta kutusunun bayrağı kalkıktır ve
# posta kutusunun üstünde zarf simgesi süzülür (renk anahtarında zarf evin renginde). Araba bir evin önünde durunca o evin posta
# kutusu parlar (glow_house). Araba ve kapıdan çıkan hayvanlar bu düğümün çocuklarıdır (evlerin üstünde çizilir).

const Settings := preload("res://oyunlar/hayvan_postacisi/ayarlar.gd")
const Ev := preload("res://oyunlar/hayvan_postacisi/ev.gd")

const GRASS := [Color("a8e08a"), Color("8fd172")]
const ROAD := Color("8d88a6")
const ROAD_EDGE := Color("6e6889")
const DASH := Color(1, 1, 1, 0.85)
const OUT := Color("3b2f6b")
const OFFICE := [Color("ffe2b8"), Color("f2b878")]

var screen: Vector2 = Vector2(1280, 720)
## Mektup bekleyen evler: hayvan → mektup sayısı
var pending: Dictionary = {}
## Arabanın önünde durduğu ev (posta kutusu parlar)
var glow_house: String = ""
## Kapısı açık evler (hayvan dışarıda)
var open_doors: Dictionary = {}
var _time: float = 0.0


func layout(screen_size: Vector2, plan: Dictionary) -> void:
	screen = screen_size
	position = plan["origin"]
	queue_redraw()


func set_pending(counts: Dictionary) -> void:
	pending = counts.duplicate()
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if visible:
		queue_redraw()


## Evin dokunma / bırakma alanı (yerel): ev ve posta kutusu
func house_rect(id: String) -> Rect2:
	var base := Settings.house_base(id)
	var w := Settings.HOUSE_WIDTH
	var h := Ev.height(w)
	return Rect2(base.x - w * 0.62, base.y - h, w * 0.62 + Settings.MAILBOX_DX + 24.0, h + Settings.ROAD_WIDTH * 0.5)


func mailbox_global(id: String) -> Vector2:
	return to_global(Settings.mailbox_at(id) + Vector2(0.0, -Settings.HOUSE_WIDTH * 0.42))


func door_global(id: String) -> Vector2:
	return to_global(Settings.house_base(id) + Vector2(-Settings.HOUSE_WIDTH * 0.21, 0.0))


func house_at(point: Vector2) -> String:
	var local := to_local(point)
	for id in Settings.ANIMALS:
		if house_rect(id).has_point(local):
			return id
	return ""


func _draw() -> void:
	# Çimen (ekranın tamamı) ve açık çimen lekeleri
	var full := Rect2(-position, screen)
	draw_rect(full, GRASS[0])
	for k in 14:
		var p := Vector2(fmod(k * 397.0, 1400.0) - 60.0, fmod(k * 263.0, 760.0) - 20.0)
		draw_circle(p, 50.0 + fmod(k * 31.0, 40.0), Color(GRASS[1], 0.45))
	_draw_roads()
	for p in Settings.TREES:
		_draw_tree(p)
	_draw_office()
	var w := Settings.HOUSE_WIDTH
	for id in Settings.ANIMALS:
		var base := Settings.house_base(id)
		var glow := 0.5 + 0.5 * sin(_time * 5.0) if id == glow_house else 0.0
		Ev.draw_house(self, base, w, id, {"door_open": open_doors.has(id)})
		Ev.draw_mailbox(self, Settings.mailbox_at(id), w * 0.5, pending.get(id, 0) > 0, glow)
	# Mektup bekleyen evin posta kutusunun üstünde süzülen zarf
	for id: String in pending:
		if pending[id] <= 0:
			continue
		var box := Settings.mailbox_at(id)
		var p := box + Vector2(0.0, -w * 0.5 - 30.0 + sin(_time * 3.0 + box.x) * 5.0)
		_draw_envelope_icon(p, 44.0, Settings.house_color(id))


func _draw_roads() -> void:
	var nodes := Settings.ROAD_NODES
	var rw := Settings.ROAD_WIDTH
	for e in Settings.ROAD_EDGES:
		draw_line(nodes[e.x], nodes[e.y], ROAD_EDGE, rw + 8.0)
	for n in nodes:
		draw_circle(n, (rw + 8.0) / 2.0, ROAD_EDGE)
	for e in Settings.ROAD_EDGES:
		draw_line(nodes[e.x], nodes[e.y], ROAD, rw)
	for n in nodes:
		draw_circle(n, rw / 2.0, ROAD)
	# Ortada kesik çizgi (kavşaklardan biraz önce biter)
	for e in Settings.ROAD_EDGES:
		var a := nodes[e.x]
		var b := nodes[e.y]
		var dir := (b - a).normalized()
		var length := a.distance_to(b) - rw * 1.2
		var start := a + dir * rw * 0.6
		var d := 0.0
		while d < length:
			draw_line(start + dir * d, start + dir * minf(d + 18.0, length), DASH, 5.0)
			d += 36.0


func _draw_tree(base: Vector2) -> void:
	draw_rect(Rect2(base.x - 7.0, base.y - 30.0, 14.0, 30.0), Color("a0663a"))
	draw_rect(Rect2(base.x - 7.0, base.y - 30.0, 14.0, 30.0), OUT, false, 3.0)
	for c in [Vector2(-16, -46), Vector2(16, -46), Vector2(0, -66)]:
		draw_circle(base + c, 26.0, OUT)
	for c in [Vector2(-16, -46), Vector2(16, -46), Vector2(0, -66)]:
		draw_circle(base + c, 23.0, Color("5cc24a"))
	draw_circle(base + Vector2(-6, -74), 8.0, Color(1, 1, 1, 0.35))


# Postane: geniş bina, üstünde büyük zarf tabelası
func _draw_office() -> void:
	var base := Settings.OFFICE_AT
	var w := 190.0
	var h := 120.0
	var line := 6.0
	var wall := StyleBoxFlat.new()
	wall.bg_color = OFFICE[0]
	wall.border_color = OUT
	wall.set_border_width_all(int(line))
	wall.set_corner_radius_all(8)
	wall.anti_aliasing = true
	var rect := Rect2(base.x - w / 2.0, base.y - h, w, h)
	draw_style_box(wall, rect)
	var roof := Rect2(rect.position.x - 12.0, rect.position.y - 26.0, w + 24.0, 30.0)
	var top := wall.duplicate() as StyleBoxFlat
	top.bg_color = Color("ff8f8f")
	draw_style_box(top, roof)
	for k in 6:
		draw_rect(Rect2(roof.position.x + 6.0 + k * roof.size.x / 6.0, roof.position.y + 6.0, roof.size.x / 12.0, roof.size.y - 12.0), Color(1, 1, 1, 0.5))
	# Kapı ve iki pencere
	var door := Rect2(base.x - 24.0, base.y - 66.0, 48.0, 66.0)
	var box := wall.duplicate() as StyleBoxFlat
	box.bg_color = Ev.DOOR[0]
	draw_style_box(box, door)
	for x in [-62.0, 62.0]:
		var win := Rect2(base.x + x - 22.0, base.y - 86.0, 44.0, 40.0)
		var glass := wall.duplicate() as StyleBoxFlat
		glass.bg_color = Ev.GLASS
		draw_style_box(glass, win)
	# Tabela: zarf
	var sign_c := Vector2(base.x, rect.position.y - 52.0)
	var env := Rect2(sign_c - Vector2(46, 30), Vector2(92, 60))
	_draw_envelope_icon(sign_c, 92.0, [Color.WHITE, Color("fffaf0"), Color("ff8fc0")])
	draw_rect(Rect2(base.x - 4.0, env.end.y, 8.0, rect.position.y - 26.0 - env.end.y), OUT)


func _draw_envelope_icon(center: Vector2, w: float, col: Array) -> void:
	var h := w * 0.66
	var r := Rect2(center - Vector2(w, h) / 2.0, Vector2(w, h))
	var box := StyleBoxFlat.new()
	box.bg_color = col[1]
	box.border_color = OUT
	box.set_border_width_all(4)
	box.set_corner_radius_all(int(w * 0.06))
	box.anti_aliasing = true
	draw_style_box(box, r)
	draw_polyline(PackedVector2Array([r.position + Vector2(4, 4), Vector2(center.x, r.position.y + h * 0.58), Vector2(r.end.x - 4, r.position.y + 4)]), Color(col[2], 0.9), 4.0, true)
