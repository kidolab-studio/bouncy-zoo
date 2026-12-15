extends Node2D
# Duvardaki vitrin dolabı (fırının solunda): pembe tenteli, tahta çerçeveli, iki raflı camlı dolap. Çocuğun yaptığı
# son VITRIN_SLOTS ürün süsleriyle birlikte rafta durur (en yenisi sol üstte; urun.gd to_dict / from_dict ile çizilir).
# Her yerin altında tabak gölgesi, her rafın üstünde lamba ışığı. Servis edilen ürünün bir kopyası buraya uçar (add);
# liste oyunun kaydında saklanır. Kodla çizilir; konumlar ekran koordinatı (layout).

const Pastry := preload("res://oyunlar/hayvan_pastanesi/urun.gd")
const Settings := preload("res://oyunlar/hayvan_pastanesi/ayarlar.gd")
const OUT := Color("3b2f6b")
const WOOD := Color("e8b57a")
const WOOD_DARK := Color("c98b4e")
const WOOD_LIGHT := Color("f6d3a4")
const INSIDE := Color("fff4f8")
const STRIPE := Color("ffe3ee")
const AWNING := Color("ff8fb5")
const COLUMNS := 2
const ROWS := 2
## Raf tahtasının kalınlığı (ürünler tahtanın üstünde durur)
const BOARD := 10.0
## Ürün bu kat büyük çizilip düğüm ölçeğiyle küçültülür: çerçeve çizgileri ürünle orantılı incelir (küçük boyda
## çizilince 5 px'lik çizgiler ürünü koyulaştırıyordu)
const DRAW_SCALE := 2.0

var rect := Rect2(470, 120, 270, 200)
## Raftaki ürünler (to_dict), en yenisi başta
var items: Array[Dictionary] = []

var _nodes: Array[Pastry] = []
var _pop: float = 0.0


func layout(cabinet: Rect2) -> void:
	rect = cabinet
	_rebuild()


func set_items(list: Array) -> void:
	items.clear()
	for item: Dictionary in list.slice(0, Settings.VITRIN_SLOTS):
		items.append(item)
	_rebuild()


## Yeni ürün sol üste konur, diğerleri bir kayar; en eskisi düşer
func add(item: Dictionary) -> void:
	items.push_front(item)
	if items.size() > Settings.VITRIN_SLOTS:
		items.resize(Settings.VITRIN_SLOTS)
	_rebuild()
	_pop = 1.0


## Yerin ortası (ekran; ürün düğümünün konumu)
func slot_position(index: int) -> Vector2:
	var inner := _inner()
	var cell := Vector2(inner.size.x / COLUMNS, inner.size.y / ROWS)
	var col := index % COLUMNS
	var row := index / COLUMNS
	return Vector2(inner.position.x + (col + 0.5) * cell.x, _shelf_top(row) - item_size() * 0.42)


## Raftaki ürünün boyu (urun.gd size)
func item_size() -> float:
	var inner := _inner()
	return minf(inner.size.x / COLUMNS * 0.95, inner.size.y / ROWS * 0.9)


func _inner() -> Rect2:
	return Rect2(rect.position + rect.size * Vector2(0.045, 0.06), rect.size * Vector2(0.91, 0.885))


## Rafın (tahtanın) üst kenarı
func _shelf_top(row: int) -> float:
	var inner := _inner()
	return inner.position.y + (row + 1) * inner.size.y / ROWS - BOARD


func _rebuild() -> void:
	for node in _nodes:
		node.queue_free()
	_nodes.clear()
	for i in items.size():
		var pastry := Pastry.new()
		add_child(pastry)
		pastry.setup(item_size() * DRAW_SCALE)
		pastry.scale = Vector2.ONE / DRAW_SCALE
		pastry.from_dict(items[i])
		pastry.position = slot_position(i)
		_nodes.append(pastry)
	queue_redraw()


func _process(delta: float) -> void:
	if _pop > 0.0:
		_pop = move_toward(_pop, 0.0, delta * 2.5)
		if not _nodes.is_empty():
			_nodes[0].scale = Vector2.ONE * (1.0 + 0.3 * sin(_pop * PI)) / DRAW_SCALE


func _draw() -> void:
	var r := rect
	# Çerçeve
	_rounded(Rect2(r.position + Vector2(0, 8), r.size), WOOD_DARK, 16, OUT, 5)
	_rounded(r, WOOD, 16, OUT, 5)
	draw_line(r.position + Vector2(16, 7), Vector2(r.end.x - 16, r.position.y + 7), Color(WOOD_LIGHT, 0.9), 4.0)
	# İçi: açık pembe, dikey çizgili arka duvar
	var inner := _inner()
	_rounded(inner, INSIDE, 10, Color(0, 0, 0, 0), 0)
	var stripes := 9
	var sw := inner.size.x / stripes
	for i in range(1, stripes, 2):
		draw_rect(Rect2(inner.position.x + i * sw, inner.position.y + 4.0, sw, inner.size.y - 8.0), STRIPE)
	var cell := Vector2(inner.size.x / COLUMNS, inner.size.y / ROWS)
	for row in ROWS:
		var row_top := inner.position.y + row * cell.y
		var shelf := _shelf_top(row)
		# Rafın üstündeki lamba ışığı (yukarıda parlak, aşağı doğru sönen)
		for k in 4:
			var glow := Rect2(inner.position.x, row_top + (BOARD if row > 0 else 0.0), inner.size.x, (shelf - row_top) * (0.25 + 0.15 * k))
			draw_rect(glow, Color(1, 1, 1, 0.12))
		# Tabak gölgeleri
		for col in COLUMNS:
			var at := Vector2(inner.position.x + (col + 0.5) * cell.x, shelf + 1.0)
			_ellipse(at, Vector2(cell.x * 0.36, cell.x * 0.07), Color(OUT, 0.12))
		# Raf tahtası: üstü açık, önü koyu
		draw_rect(Rect2(inner.position.x, shelf, inner.size.x, BOARD), WOOD)
		draw_rect(Rect2(inner.position.x, shelf + BOARD * 0.55, inner.size.x, BOARD * 0.45), WOOD_DARK)
		draw_line(Vector2(inner.position.x, shelf), Vector2(inner.end.x, shelf), Color(OUT, 0.55), 2.5)
	_rounded(inner, Color(0, 0, 0, 0), 10, Color(OUT, 0.5), 3)
	# Cam parıltısı
	var a := inner.position + Vector2(inner.size.x * 0.06, inner.size.y * 0.94)
	draw_line(a, inner.position + Vector2(inner.size.x * 0.2, inner.size.y * 0.06), Color(1, 1, 1, 0.45), 7.0)
	draw_line(a + Vector2(16, 0), inner.position + Vector2(inner.size.x * 0.2 + 16, inner.size.y * 0.06), Color(1, 1, 1, 0.3), 3.0)
	# Tente
	var top := Rect2(r.position.x - 14.0, r.position.y - 30.0, r.size.x + 28.0, 26.0)
	var n := 6
	var w := top.size.x / n
	for i in n:
		var color: Color = AWNING if i % 2 == 0 else Color.WHITE
		draw_rect(Rect2(top.position.x + i * w, top.position.y, w, top.size.y), color)
		draw_circle(Vector2(top.position.x + i * w + w / 2.0, top.end.y), w / 2.0, color)
		draw_arc(Vector2(top.position.x + i * w + w / 2.0, top.end.y), w / 2.0, 0.0, PI, 12, OUT, 3.5, true)
	draw_rect(top, OUT, false, 4.0)


func _ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for k in 28:
		var a := TAU * k / 28.0
		points.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	draw_colored_polygon(points, color)


func _rounded(r: Rect2, color: Color, radius: int, border: Color, border_width: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	draw_style_box(box, r)
