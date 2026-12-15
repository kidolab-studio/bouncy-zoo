extends Node2D
# Fotoğraf duvarı (SalonWall; Tamirhane pano.gd uyarlaması): aynanın sağında, duvarda alt alta asılı yuvarlak altın
# çerçeveler. Çocuğun saçını yaptığı son WALL_SLOTS müşterinin portresi (portre.gd; sac.gd to_dict / from_dict: renk,
# boy, bukleler, toka, aksesuarlar). En yenisi en üstte; boş çerçevede soluk iz. Aynaya bakan müşterinin fotoğrafı
# buraya uçar (add); liste oyunun kaydında saklanır. Kodla çizilir; konumlar ekran koordinatı (layout).

const Portrait := preload("res://oyunlar/hayvan_kuaforu/portre.gd")
const Settings := preload("res://oyunlar/hayvan_kuaforu/ayarlar.gd")
const OUT := Color("3b2f6b")
const FRAME := Color("ffcc33")
const FRAME_DARK := Color("e0a010")
const BACKDROP := Color("e4f3ff")

var rect := Rect2(920, 130, 130, 370)
## Duvardaki portreler (sac.gd to_dict), en yenisi başta
var items: Array[Dictionary] = []

var _portraits: Array[Portrait] = []
var _pop: float = 0.0


func layout(wall: Rect2) -> void:
	rect = wall
	visible = rect.size.x >= 60.0 and rect.size.y >= 150.0
	_rebuild()


func set_items(list: Array) -> void:
	items.clear()
	for item in list.slice(0, Settings.WALL_SLOTS):
		if item is Dictionary:
			items.append(item)
	_rebuild()


## Yeni portre en üste asılır, diğerleri bir aşağı kayar; en eskisi düşer
func add(item: Dictionary) -> void:
	items.push_front(item)
	if items.size() > Settings.WALL_SLOTS:
		items.resize(Settings.WALL_SLOTS)
	_rebuild()
	_pop = 1.0


## Çerçevenin ortası (ekran)
func slot_position(index: int) -> Vector2:
	var cell := rect.size.y / Settings.WALL_SLOTS
	return Vector2(rect.get_center().x, rect.position.y + (index + 0.5) * cell)


## Çerçevenin iç yarıçapı
func frame_radius() -> float:
	return minf(rect.size.x, rect.size.y / Settings.WALL_SLOTS) * 0.5 - 14.0


## Portrenin yarıçapı (çerçevenin içine sığar)
func portrait_radius() -> float:
	return frame_radius() * 0.92


func _rebuild() -> void:
	for node in _portraits:
		node.queue_free()
	_portraits.clear()
	for i in items.size():
		var portrait := Portrait.new()
		add_child(portrait)
		portrait.setup(items[i])
		portrait.position = slot_position(i)
		portrait.set_radius(portrait_radius())
		_portraits.append(portrait)
	queue_redraw()


func _process(delta: float) -> void:
	if _pop > 0.0:
		_pop = move_toward(_pop, 0.0, delta * 2.5)
		if not _portraits.is_empty():
			_portraits[0].set_radius(portrait_radius() * (1.0 + 0.25 * sin(_pop * PI)))


# Her çerçeve: ipi ve çivisi, gölge, altın halka, açık mavi zemin (portre üstünde ayrı düğüm)
func _draw() -> void:
	var r := frame_radius()
	for i in Settings.WALL_SLOTS:
		var at := slot_position(i)
		var filled := i < items.size()
		var nail := at + Vector2(0.0, -r - 16.0)
		var alpha := 1.0 if filled else 0.35
		draw_line(nail, at + Vector2(-r * 0.5, -r * 0.8), Color(OUT, 0.6 * alpha), 3.0, true)
		draw_line(nail, at + Vector2(r * 0.5, -r * 0.8), Color(OUT, 0.6 * alpha), 3.0, true)
		Cizim.daire(self, nail, 5.0, Color(OUT, alpha))
		if not filled:
			Cizim.daire(self, at, r + 10.0, Color(OUT, 0.1))
			continue
		Cizim.daire(self, at + Vector2(3, 6), r + 12.0, Color(OUT, 0.22))
		Cizim.daire(self, at, r + 13.0, OUT)
		Cizim.daire(self, at, r + 10.0, FRAME_DARK)
		Cizim.daire(self, at, r + 6.0, FRAME)
		draw_arc(at, r + 8.0, PI * 1.05, PI * 1.45, 10, Color(1, 1, 1, 0.7), 3.0, true)
		Cizim.daire(self, at, r + 2.0, OUT)
		Cizim.daire(self, at, r, BACKDROP)
