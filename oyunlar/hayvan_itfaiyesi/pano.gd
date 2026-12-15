extends Node2D
# Teşekkür panosu (ThanksBoard; Hayvan Kuaförü duvar.gd uyarlaması, o da Tamirhane pano.gd'den): istasyonun duvarında
# mantar pano, üstünde iğneyle tutturulmuş son BOARD_SLOTS çağrının fotoğrafı (3 x 2). Fotoğrafta kasklı itfaiyeci ve
# kurtarılan (ya da yardım edilen) hayvan, köşede olayın simgesi. En yenisi sol üstte; boş yerde soluk iz. Kutlamada
# çekilen fotoğraf buraya eklenir (add); liste oyunun kaydında saklanır ({"crew", "animal", "incident"}). Kodla çizilir;
# konumlar ekran koordinatı (layout).

const Animal := preload("res://oyunlar/hayvan_itfaiyesi/hayvan.gd")
const Settings := preload("res://oyunlar/hayvan_itfaiyesi/ayarlar.gd")
const OUT := Color("3b2f6b")
const CORK := Color("d9a066")
const CORK_DARK := Color("b7793e")
const COLUMNS := 3

var rect := Rect2(200, 110, 210, 160)
## Panodaki fotoğraflar, en yenisi başta
var items: Array[Dictionary] = []

var visible_ok: bool = true             # pano sığıyor mu (sığmıyorsa çizilmez)

var _nodes: Array[Node2D] = []
var _pop: float = 0.0


func layout(board: Rect2) -> void:
	rect = board
	visible_ok = rect.size.x >= 120.0 and rect.size.y >= 90.0
	_rebuild()


func set_items(list: Array) -> void:
	items.clear()
	for item in list.slice(0, Settings.BOARD_SLOTS):
		if item is Dictionary and Settings.ANIMALS.has(item.get("crew", "")) and Settings.ANIMALS.has(item.get("animal", "")) \
				and Settings.INCIDENTS.has(item.get("incident", "")):
			items.append(item)
	_rebuild()


## Yeni fotoğraf başa eklenir, en eskisi düşer
func add(item: Dictionary) -> void:
	items.push_front(item)
	if items.size() > Settings.BOARD_SLOTS:
		items.resize(Settings.BOARD_SLOTS)
	_rebuild()


## En yeni fotoğraf zıplar (istasyona dönülünce)
func pop() -> void:
	_pop = 1.0


## i. fotoğrafın çerçevesi (ekran)
func photo_rect(index: int) -> Rect2:
	var inner := rect.grow(-10.0)
	var rows := ceili(Settings.BOARD_SLOTS / float(COLUMNS))
	var cell := Vector2(inner.size.x / COLUMNS, inner.size.y / rows)
	var at := inner.position + Vector2((index % COLUMNS) * cell.x, (index / COLUMNS) * cell.y)
	return Rect2(at, cell).grow(-4.0)


func _rebuild() -> void:
	for node in _nodes:
		node.queue_free()
	_nodes.clear()
	if not visible_ok:
		queue_redraw()
		return
	for i in items.size():
		var photo := Node2D.new()
		var frame := photo_rect(i)
		photo.position = frame.get_center()
		photo.rotation = (0.05 if i % 2 == 0 else -0.04)
		add_child(photo)
		var image := _image_rect(frame)
		var feet := image.end.y - 1.0
		var crew := Animal.new()
		crew.setup(Settings.animal(items[i]["crew"]), image.size.y * 0.95)
		crew.dress(true)
		crew.set_happy()
		crew.position = Vector2(-image.size.x * 0.2, feet)
		photo.add_child(crew)
		var saved := Animal.new()
		saved.setup(Settings.animal(items[i]["animal"]), image.size.y * 0.72)
		saved.set_happy()
		saved.position = Vector2(image.size.x * 0.24, feet)
		photo.add_child(saved)
		var icon := Sprite2D.new()
		icon.texture = Settings.texture("olay_" + String(items[i]["incident"]))
		icon.scale = Vector2.ONE * image.size.y * 0.42 / icon.texture.get_width()
		icon.position = Vector2(image.size.x * 0.32, -image.size.y * 0.3)
		photo.add_child(icon)
		_nodes.append(photo)
	queue_redraw()


func _image_rect(frame: Rect2) -> Rect2:
	var local := Rect2(-frame.size / 2.0, frame.size)
	return Rect2(local.position + Vector2(5.0, 5.0), local.size - Vector2(10.0, 17.0))


func _process(delta: float) -> void:
	if _pop > 0.0 and not _nodes.is_empty():
		_pop = move_toward(_pop, 0.0, delta * 2.0)
		_nodes[0].scale = Vector2.ONE * (1.0 + 0.3 * sin(_pop * PI))


# Pano (mantar, ahşap çerçeve) ve fotoğrafların kağıdı (hayvanlar fotoğraf düğümlerinde)
func _draw() -> void:
	if not visible_ok:
		return
	draw_rect(rect.grow(9.0), OUT)
	draw_rect(rect.grow(5.0), Color("c98d5a"))
	draw_rect(rect, CORK)
	for k in 14:
		var p := rect.position + Vector2(fmod(k * 53.0, rect.size.x), fmod(k * 37.0, rect.size.y))
		Cizim.daire(self, p, 3.0, CORK_DARK)
	for i in Settings.BOARD_SLOTS:
		var frame := photo_rect(i)
		if i >= items.size():
			draw_rect(frame.grow(-6.0), Color(1, 1, 1, 0.18))
			continue
		var c := frame.get_center()
		draw_set_transform(c, 0.05 if i % 2 == 0 else -0.04, Vector2.ONE * (_nodes[i].scale.x if i < _nodes.size() else 1.0))
		var local := Rect2(-frame.size / 2.0, frame.size)
		draw_rect(Rect2(local.position + Vector2(3, 4), local.size), Color(OUT, 0.25))
		draw_rect(local.grow(2.0), OUT)
		draw_rect(local, Color.WHITE)
		var image := _image_rect(frame)
		draw_rect(image, Color("bfe8ff"))
		draw_rect(Rect2(image.position.x, image.end.y - image.size.y * 0.22, image.size.x, image.size.y * 0.22), Color("8fd66b"))
		# İğne
		Cizim.daire(self, Vector2(0.0, local.position.y + 3.0), 5.0, OUT)
		Cizim.daire(self, Vector2(0.0, local.position.y + 3.0), 3.5, Color("ff5a4e"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
