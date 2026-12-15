extends Node2D
# Kabuk ipi (Keepsakes): limanın gökyüzünde, sağ üstte iki direk arasına gerili ip; biten her görevden bir hatıra
# ipte asılı durur (görev türü başına bir çeşit, ayarlar.gd KEEPSAKES: salyangoz kabuğu, deniz camı, inci, kum
# doları, oyuncak top, mercan dalı). En çok son SHELF_MAX tanesi; yeni gelen limana dönünce zıplayarak belirir (pop).
# Kodla çizilir; dokunulmaz. Düğümün yeri dünyanın başı (liman ekranı); items kaydedilir.

const Settings := preload("res://oyunlar/hayvan_denizaltisi/ayarlar.gd")
const OUT := Color("3b2f6b")
const ROPE := Color("e8c98a")

var items: Array[String] = []
var from := Vector2(990, 118)
var to := Vector2(1240, 108)

var _pop: float = 0.0
var _time: float = 0.0


func layout(start: Vector2, end: Vector2) -> void:
	from = start
	to = end
	queue_redraw()


func set_items(list: Array) -> void:
	items.clear()
	for id in list:
		if str(id) in Settings.KEEPSAKES:
			items.append(str(id))
	while items.size() > Settings.SHELF_MAX:
		items.pop_front()
	queue_redraw()


func add(id: String) -> void:
	items.append(id)
	while items.size() > Settings.SHELF_MAX:
		items.pop_front()
	_pop = 0.0


## Son gelen hatıra zıplar (limana dönünce)
func pop() -> void:
	_pop = 1.0


func slot(i: int) -> Vector2:
	var t := (i + 0.5) / Settings.SHELF_MAX
	var p := from.lerp(to, t)
	p.y += sin(t * PI) * 34.0
	return p


func _process(delta: float) -> void:
	_time += delta
	_pop = maxf(0.0, _pop - delta * 1.4)
	queue_redraw()


func _draw() -> void:
	# Direkler ve sarkık ip
	for p in [from, to]:
		draw_line(p + Vector2(0, -16), p + Vector2(0, 26), OUT, 9.0, true)
		draw_line(p + Vector2(0, -16), p + Vector2(0, 26), Color("b87a45"), 5.0, true)
		Cizim.daire(self, p + Vector2(0, -16), 6.0, OUT)
		Cizim.daire(self, p + Vector2(0, -16), 4.0, Color("ffd23f"))
	var rope := PackedVector2Array()
	for k in 21:
		var t := k / 20.0
		rope.append(from.lerp(to, t) + Vector2(0.0, sin(t * PI) * 34.0))
	draw_polyline(rope, OUT, 6.0, true)
	draw_polyline(rope, ROPE, 3.0, true)
	for i in items.size():
		var top := slot(i)
		var newest := i == items.size() - 1
		var k := 1.0 + (0.5 * sin(_pop * PI) if newest else 0.0)
		var sway := sin(_time * 1.6 + i) * 0.08
		var at := top + Vector2(sin(sway) * 22.0, 24.0)
		draw_line(top, at, OUT, 2.5, true)
		_item(items[i], at + Vector2(0.0, 12.0 * k), 13.0 * k)


func _item(id: String, c: Vector2, r: float) -> void:
	match id:
		"ag":  # salyangoz kabuğu
			Cizim.daire(self, c, r + 3.0, OUT)
			Cizim.daire(self, c, r, Color("ffb3c8"))
			draw_arc(c, r * 0.62, 0.0, TAU * 0.8, 14, Color("e68aa6"), 3.0, true)
			draw_arc(c + Vector2(r * 0.12, 0.0), r * 0.3, 0.0, TAU * 0.8, 10, Color("e68aa6"), 3.0, true)
		"cop":  # deniz camı
			var pts := PackedVector2Array([c + Vector2(-r, -r * 0.4), c + Vector2(-r * 0.2, -r), c + Vector2(r, -r * 0.5),
				c + Vector2(r * 0.8, r * 0.7), c + Vector2(-r * 0.5, r)])
			draw_colored_polygon(pts, Color("8fe3c4"))
			pts.append(pts[0])
			draw_polyline(pts, OUT, 3.0, true)
			draw_line(c + Vector2(-r * 0.5, -r * 0.4), c + Vector2(0.0, -r * 0.6), Color.WHITE, 3.0, true)
		"magara":  # inci
			Cizim.daire(self, c, r + 3.0, OUT)
			Cizim.daire(self, c, r, Color("fbf7ff"))
			Cizim.daire(self, c + Vector2(-r * 0.35, -r * 0.35), r * 0.3, Color.WHITE)
		"yavru":  # kum doları
			Cizim.daire(self, c, r + 3.0, OUT)
			Cizim.daire(self, c, r, Color("f2d59a"))
			for j in 5:
				var a := -PI / 2 + j * TAU / 5
				draw_line(c + Vector2(cos(a), sin(a)) * r * 0.2, c + Vector2(cos(a), sin(a)) * r * 0.65, Color("c8a060"), 3.0, true)
		"sandik":  # oyuncak top
			Cizim.daire(self, c, r + 3.0, OUT)
			Cizim.daire(self, c, r, Color("ff6b6b"))
			draw_rect(Rect2(c + Vector2(-r * 0.95, -r * 0.25), Vector2(r * 1.9, r * 0.5)), Color.WHITE)
			Cizim.daire(self, c + Vector2(-r * 0.4, -r * 0.5), r * 0.22, Color(1, 1, 1, 0.7))
		_:  # mercan dalı
			for a in [-0.5, 0.0, 0.5]:
				var tip := c + Vector2(0.0, r) + Vector2.UP.rotated(a) * r * 1.9
				draw_line(c + Vector2(0.0, r), tip, OUT, 8.0, true)
				draw_line(c + Vector2(0.0, r), tip, Color("ff8fa3"), 4.5, true)
