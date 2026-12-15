extends Node2D
# Kasaba haritası (MailMap): düğüm tasarım alanının sol üstünde; her şey tasarım biriminde (ayarlar.gd ROAD_NODES,
# HOUSE_SPOTS, OFFICE_AT, TREES). Çimen ekranın tamamını kaplar. Yollar (yuvarlak köşeli, ortası kesik çizgili),
# postane, on ev (ev.gd), posta kutuları, ağaçlar kodla çizilir. Mektup bekleyen evin posta kutusunun bayrağı kalkıktır ve
# posta kutusunun üstünde zarf simgesi süzülür (renk anahtarında zarf evin renginde). Araba bir evin önünde durunca o evin posta
# kutusu parlar (glow_house). Araba ve kapıdan çıkan hayvanlar bu düğümün çocuklarıdır (evlerin üstünde çizilir).
# Kapalı yollar (open) toprak çizilir, iki ucunda kırmızı-beyaz bariyer durur; açılırken (opening: yol → 0..1) bariyerler
# yukarı kalkıp kaybolur, köprü yolunda tahtalar dereye iner. Köprünün altından geçen dere bir gölete akar. Trafik
# (trafik.gd; traffic): kavşağın köşesinde ışık direği, postanenin önündeki yolda yaya geçidi ve ördek ailesi.

const Settings := preload("res://oyunlar/hayvan_postacisi/ayarlar.gd")
const Ev := preload("res://oyunlar/hayvan_postacisi/ev.gd")

const GRASS := [Color("a8e08a"), Color("8fd172")]
const ROAD := Color("8d88a6")
const ROAD_EDGE := Color("6e6889")
const DASH := Color(1, 1, 1, 0.85)
const OUT := Color("3b2f6b")
const OFFICE := [Color("ffe2b8"), Color("f2b878")]
const DIRT := [Color("e8cd9e"), Color("c9a46e")]
const WATER := [Color("9ed6ff"), Color("5aaee8")]
const WOOD := [Color("e8b679"), Color("a86f3a")]
const BARRIER := [Color("ff5a6e"), Color.WHITE]

var screen: Vector2 = Vector2(1280, 720)
## Mektup bekleyen evler: hayvan → mektup sayısı
var pending: Dictionary = {}
## Arabanın önünde durduğu ev (posta kutusu parlar)
var glow_house: String = ""
## Kapısı açık evler (hayvan dışarıda)
var open_doors: Dictionary = {}
## Açık yollar (ayarlar.gd open_edges) ve açılmakta olanlar (yol → 0..1)
var open: Array[bool] = []
var opening: Dictionary = {}
var traffic: RefCounted = null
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
		Cizim.daire(self, p, 50.0 + fmod(k * 31.0, 40.0), Color(GRASS[1], 0.45))
	_draw_pond()
	_draw_roads()
	_draw_bridge()
	_draw_crossing()
	_draw_barriers()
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
	_draw_light()
	_draw_ducks()


func is_open(i: int) -> bool:
	return open.is_empty() or open[i]


# Yol asfalt mı (açık ya da açılıyor)
func _paved(i: int) -> bool:
	return is_open(i) and not opening.has(i) or opening.get(i, 0.0) >= 0.5


func _draw_roads() -> void:
	var nodes := Settings.ROAD_NODES
	var rw := Settings.ROAD_WIDTH
	var edges := Settings.ROAD_EDGES
	var paved_nodes := {}
	# Toprak yollar (kapalı) altta
	for i in edges.size():
		if not _paved(i):
			draw_line(nodes[edges[i].x], nodes[edges[i].y], DIRT[1], rw)
			draw_line(nodes[edges[i].x], nodes[edges[i].y], DIRT[0], rw - 10.0)
		else:
			paved_nodes[edges[i].x] = true
			paved_nodes[edges[i].y] = true
	for i in edges.size():
		if _paved(i):
			draw_line(nodes[edges[i].x], nodes[edges[i].y], ROAD_EDGE, rw + 8.0)
	for n: int in paved_nodes:
		Cizim.daire(self, nodes[n], (rw + 8.0) / 2.0, ROAD_EDGE)
	for i in edges.size():
		if _paved(i):
			draw_line(nodes[edges[i].x], nodes[edges[i].y], ROAD, rw)
	for n: int in paved_nodes:
		Cizim.daire(self, nodes[n], rw / 2.0, ROAD)
	# Ortada kesik çizgi (kavşaklardan biraz önce biter)
	for i in edges.size():
		if not _paved(i):
			continue
		var e := edges[i]
		var a := nodes[e.x]
		var b := nodes[e.y]
		var dir := (b - a).normalized()
		var length := a.distance_to(b) - rw * 1.2
		var start := a + dir * rw * 0.6
		var d := 0.0
		while d < length:
			draw_line(start + dir * d, start + dir * minf(d + 18.0, length), DASH, 5.0)
			d += 36.0


# Gölet ve ona akan dere (köprünün altından geçer)
func _draw_pond() -> void:
	var y := Settings.ROAD_NODES[Settings.BRIDGE_EDGE.x].y
	var top := Vector2(Settings.BRIDGE_X, y - Settings.ROAD_WIDTH / 2.0 - 12.0)
	var pts := PackedVector2Array()
	for k in 9:
		var t := k / 8.0
		pts.append(top.lerp(Settings.POND, t) + Vector2(sin(t * PI * 2.0) * 8.0, 0.0))
	draw_polyline(pts, WATER[1], 36.0, true)
	draw_polyline(pts, WATER[0], 26.0, true)
	Cizim.daire(self, Settings.POND, Settings.POND_RADIUS + 5.0, WATER[1])
	Cizim.daire(self, Settings.POND, Settings.POND_RADIUS, WATER[0])
	Cizim.daire(self, top, 18.0, WATER[1])
	Cizim.daire(self, top, 13.0, WATER[0])
	for k in 3:
		var a := _time * 0.8 + k * TAU / 3.0
		draw_arc(Settings.POND + Vector2(cos(a), sin(a) * 0.5) * 16.0, 7.0, 0.0, PI, 8, Color(1, 1, 1, 0.6), 2.0)
	# Sazlar
	for dx in [-50.0, -40.0, 44.0]:
		var b := Settings.POND + Vector2(dx, 26.0)
		draw_line(b, b + Vector2(0.0, -26.0), Color("4e9e3e"), 4.0)
		draw_rect(Rect2(b + Vector2(-3.0, -34.0), Vector2(6.0, 12.0)), Color("a0663a"))


# Köprü: açık yolda dere üstünde tahta köprü (korkuluklu); kapalıyken yolu dere keser, kırık tahtalar
func _draw_bridge() -> void:
	var i := Settings.ROAD_EDGES.find(Settings.BRIDGE_EDGE)
	var y := Settings.ROAD_NODES[Settings.BRIDGE_EDGE.x].y
	var rw := Settings.ROAD_WIDTH
	var x := Settings.BRIDGE_X
	var t: float = 1.0 if is_open(i) and not opening.has(i) else opening.get(i, 0.0)
	# Yolu kesen dere
	draw_rect(Rect2(x - 22.0, y - rw / 2.0 - 4.0, 44.0, rw + 8.0), WATER[1])
	draw_rect(Rect2(x - 17.0, y - rw / 2.0 - 4.0, 34.0, rw + 8.0), WATER[0])
	if t <= 0.0:
		for side in [-1.0, 1.0]:
			draw_rect(Rect2(x - 40.0, y + side * rw * 0.32 - 5.0, 22.0, 10.0), WOOD[0])
			draw_rect(Rect2(x + 18.0, y - side * rw * 0.2 - 5.0, 22.0, 10.0), WOOD[0])
		return
	# Tahtalar yukarıdan iner
	var drop := (1.0 - clampf(t, 0.0, 1.0)) * 80.0
	var deck := Rect2(x - 46.0, y - rw / 2.0 - 6.0 - drop, 92.0, rw + 12.0)
	draw_rect(deck, WOOD[0])
	for k in 6:
		var px := deck.position.x + 6.0 + k * 15.0
		draw_line(Vector2(px, deck.position.y), Vector2(px, deck.end.y), WOOD[1], 2.5)
	draw_rect(deck, OUT, false, 4.0)
	for side in [deck.position.y, deck.end.y]:
		draw_line(Vector2(deck.position.x, side), Vector2(deck.end.x, side), WOOD[1], 7.0)
		for k in 4:
			Cizim.daire(self, Vector2(deck.position.x + 6.0 + k * 26.6, side), 5.0, WOOD[1])


# Kapalı yolların iki ucunda bariyer (açılırken yukarı kalkıp kaybolur)
func _draw_barriers() -> void:
	var nodes := Settings.ROAD_NODES
	var rw := Settings.ROAD_WIDTH
	for i in Settings.ROAD_EDGES.size():
		if is_open(i) and not opening.has(i):
			continue
		var t: float = opening.get(i, 0.0)
		var e := Settings.ROAD_EDGES[i]
		var dir := (nodes[e.y] - nodes[e.x]).normalized()
		# Önden görünen yol kesme levhası: dikey yolda yolu boydan boya, yatay yolda yolun ortasında durur
		var length := rw + 14.0 if absf(dir.y) > 0.5 else rw * 0.9
		for end in [[nodes[e.x], dir], [nodes[e.y], -dir]]:
			var c: Vector2 = end[0] + end[1] * (rw * 0.5 + 26.0) + Vector2(0.0, rw * 0.3 - t * 70.0)
			_draw_barrier(c, Vector2.RIGHT, length, 1.0 - t)


func _draw_barrier(c: Vector2, side: Vector2, length: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var a := c - side * length / 2.0
	var b := c + side * length / 2.0
	var up := Vector2(0.0, -16.0)
	draw_line(a, a + up, Color(OUT, alpha), 5.0)
	draw_line(b, b + up, Color(OUT, alpha), 5.0)
	draw_line(a + up, b + up, Color(OUT, alpha), 16.0)
	var n := 5
	for k in n:
		var p := (a + up).lerp(b + up, float(k) / n)
		var q := (a + up).lerp(b + up, float(k + 1) / n)
		draw_line(p, q, Color(BARRIER[k % 2], alpha), 11.0)
	Cizim.daire(self, a + up * 1.6, 5.0, Color("ffd23f", alpha))


# Yaya geçidi: yolun üstünde beyaz çizgiler
func _draw_crossing() -> void:
	if traffic == null or not traffic.crossing_on:
		return
	var c := Settings.CROSSING
	var rw := Settings.ROAD_WIDTH
	for k in 5:
		var y := c.y - rw / 2.0 + 5.0 + k * (rw - 10.0) / 4.5
		draw_rect(Rect2(c.x - 22.0, y, 44.0, 6.0), Color(1, 1, 1, 0.9))


# Trafik ışığı: direk, üç lamba (yanan parlak, ötekiler soluk)
func _draw_light() -> void:
	if traffic == null or not traffic.light_on:
		return
	var base := Settings.LIGHT_POLE
	draw_line(base, base + Vector2(0.0, -78.0), OUT, 9.0)
	draw_line(base, base + Vector2(0.0, -78.0), Color("8d88a6"), 5.0)
	var box := Rect2(base + Vector2(-16.0, -132.0), Vector2(32.0, 70.0))
	var style := StyleBoxFlat.new()
	style.bg_color = Color("4a4466")
	style.border_color = OUT
	style.set_border_width_all(4)
	style.set_corner_radius_all(10)
	style.anti_aliasing = true
	draw_style_box(style, box)
	var lamps := [["red", Color("ff5a6e")], ["yellow", Color("ffd23f")], ["green", Color("5cc95c")]]
	for k in 3:
		var p := box.position + Vector2(16.0, 13.0 + k * 22.0)
		var lit: bool = traffic.light == lamps[k][0]
		var col: Color = lamps[k][1]
		if lit:
			Cizim.daire(self, p, 14.0, Color(col, 0.35))
		Cizim.daire(self, p, 8.5, col if lit else col.darkened(0.6))


# Ördek ailesi: anne ve üç yavru; geçerken yürür ve sallanır, beklerken yolun kenarında durur
func _draw_ducks() -> void:
	if traffic == null or not traffic.crossing_on:
		return
	var side: float = traffic.duck_side
	var from := Settings.DUCK_FROM if side > 0.0 else Settings.DUCK_TO
	var to := Settings.DUCK_TO if side > 0.0 else Settings.DUCK_FROM
	var walking: bool = traffic.ducks >= 0.0
	var t: float = traffic.ducks if walking else 0.0
	var dir := (to - from).normalized()
	for k in 4:
		var lead := from.lerp(to + dir * 66.0, t)
		var p := lead - dir * k * 22.0
		if not walking:
			p = from + Vector2((k - 1.5) * 20.0, -dir.y * absf(k - 1.5) * 4.0)
		p.y -= absf(sin(_time * 10.0 + k)) * (4.0 if walking else 0.0)
		_draw_duck(p, 1.0 if k == 0 else 0.62, k == 0, walking and k == 0 and t > 0.85)


func _draw_duck(p: Vector2, s: float, mother: bool, wave: bool) -> void:
	var body := Color("ffffff") if mother else Color("ffe066")
	draw_set_transform(p, 0.0, Vector2(1.0, 0.75))
	Cizim.daire(self, Vector2.ZERO, 15.0 * s + 2.5, OUT)
	Cizim.daire(self, Vector2.ZERO, 15.0 * s, body)
	draw_set_transform(Vector2.ZERO)
	var head := p + Vector2(8.0, -14.0) * s
	Cizim.daire(self, head, 9.0 * s + 2.5, OUT)
	Cizim.daire(self, head, 9.0 * s, body)
	draw_colored_polygon(PackedVector2Array([head + Vector2(7.0, -1.0) * s, head + Vector2(16.0, 2.0) * s, head + Vector2(7.0, 5.0) * s]), Color("ff9a3d"))
	Cizim.daire(self, head + Vector2(2.0, -2.0) * s, 2.0, OUT)
	if wave:
		var wing := p + Vector2(-6.0, -6.0) * s
		draw_line(wing, wing + Vector2(-10.0, -14.0 + sin(_time * 18.0) * 5.0) * s, OUT, 5.0)


func _draw_tree(base: Vector2) -> void:
	draw_rect(Rect2(base.x - 7.0, base.y - 30.0, 14.0, 30.0), Color("a0663a"))
	draw_rect(Rect2(base.x - 7.0, base.y - 30.0, 14.0, 30.0), OUT, false, 3.0)
	for c in [Vector2(-16, -46), Vector2(16, -46), Vector2(0, -66)]:
		Cizim.daire(self, base + c, 26.0, OUT)
	for c in [Vector2(-16, -46), Vector2(16, -46), Vector2(0, -66)]:
		Cizim.daire(self, base + c, 23.0, Color("5cc24a"))
	Cizim.daire(self, base + Vector2(-6, -74), 8.0, Color(1, 1, 1, 0.35))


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
