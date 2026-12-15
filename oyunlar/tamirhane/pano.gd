extends Node2D
# Fotoğraf panosu (PhotoBoard; Hayvan Pastanesi vitrin.gd uyarlaması): duvarda tahta çerçeveli mantar pano. Çocuğun
# tamir ettiği son BOARD_SLOTS aracın fotoğrafı (polaroid: beyaz kart, içinde rengi, çıkartmaları ve sürücüsüyle araç;
# arac.gd to_dict / from_dict), renkli raptiyeyle asılı, hafif eğik. En yenisi sol üstte; boş yerlerde soluk iz.
# Test sürüşünde aracın fotoğrafı buraya uçar (add); liste oyunun kaydında saklanır. Kodla çizilir; konumlar ekran
# koordinatı (layout).

const Vehicle := preload("res://oyunlar/tamirhane/arac.gd")
const Settings := preload("res://oyunlar/tamirhane/ayarlar.gd")
const OUT := Color("3b2f6b")
const WOOD := Color("e8b57a")
const WOOD_DARK := Color("c98b4e")
const CORK := Color("d9a86c")
const CORK_DOT := Color("b98447")
const PHOTO_BG := Color("dff0ff")
const PINS: Array[Color] = [Color("ff5c8a"), Color("3e8eeb"), Color("ffc93d"), Color("2fae62")]
const COLUMNS := 4
const ROWS := 2

var rect := Rect2(780, 120, 300, 150)
## Panodaki araçlar (to_dict), en yenisi başta
var items: Array[Dictionary] = []

var _photos: Array[Node2D] = []
var _pop: float = 0.0


func layout(board: Rect2) -> void:
	rect = board
	_rebuild()


func set_items(list: Array) -> void:
	items.clear()
	for item in list.slice(0, Settings.BOARD_SLOTS):
		if item is Dictionary:
			items.append(item)
	_rebuild()


## Yeni fotoğraf sol üste asılır, diğerleri bir kayar; en eskisi düşer
func add(item: Dictionary) -> void:
	items.push_front(item)
	if items.size() > Settings.BOARD_SLOTS:
		items.resize(Settings.BOARD_SLOTS)
	_rebuild()
	_pop = 1.0


## Fotoğrafın ortası (ekran)
func slot_position(index: int) -> Vector2:
	var inner := _inner()
	var cell := Vector2(inner.size.x / COLUMNS, inner.size.y / ROWS)
	return inner.position + Vector2((index % COLUMNS + 0.5) * cell.x, (index / COLUMNS + 0.5) * cell.y)


## Polaroidin boyu (kare kart; altı biraz daha kalın)
func photo_size() -> Vector2:
	var inner := _inner()
	var cell := Vector2(inner.size.x / COLUMNS, inner.size.y / ROWS)
	var w := minf(cell.x * 0.86, cell.y * 0.86 / 1.1)
	return Vector2(w, w * 1.1)


## Fotoğraftaki aracın birimi (araç boyuna göre fotoğrafın genişliğine sığar)
func vehicle_unit(type: String) -> float:
	var length: float = float(Settings.VEHICLES[type]["length"]) if Settings.VEHICLES.has(type) else 2.0
	return minf(photo_size().x * 0.84 / (length + 0.25), photo_size().x * 0.5)


## Fotoğraftaki aracın yeri (aracın zemini; fotoğrafın ortasına göre)
func vehicle_offset() -> Vector2:
	var size := photo_size()
	return Vector2(0.0, -size.y / 2.0 + size.x * 0.06 + size.x * 0.88 * 0.86)


func _inner() -> Rect2:
	var pad := minf(rect.size.x, rect.size.y) * 0.08
	return rect.grow(-pad)


func _rebuild() -> void:
	for node in _photos:
		node.queue_free()
	_photos.clear()
	for i in items.size():
		var photo := Node2D.new()
		add_child(photo)
		photo.position = slot_position(i)
		photo.rotation = [-0.06, 0.05, -0.03, 0.07, 0.04, -0.06, 0.06, -0.04][i % 8]
		photo.draw.connect(_draw_photo.bind(photo, i))
		var car := Vehicle.new()
		photo.add_child(car)
		car.unit = vehicle_unit(String(items[i].get("vehicle", "araba")))
		car.from_dict(items[i])
		car.position = vehicle_offset()
		car.set_process(false)
		photo.queue_redraw()
		_photos.append(photo)
	queue_redraw()


func _process(delta: float) -> void:
	if _pop > 0.0:
		_pop = move_toward(_pop, 0.0, delta * 2.5)
		if not _photos.is_empty():
			_photos[0].scale = Vector2.ONE * (1.0 + 0.3 * sin(_pop * PI))


# Polaroid: gölge, beyaz kart, içinde açık mavi fotoğraf alanı (araç onun üstünde), raptiye
func _draw_photo(photo: Node2D, index: int) -> void:
	var size := photo_size()
	var card := Rect2(-size / 2.0, size)
	photo.draw_rect(Rect2(card.position + Vector2(3, 4), card.size), Color(OUT, 0.25))
	photo.draw_rect(card, Color.WHITE)
	photo.draw_rect(card, OUT, false, 2.5)
	var margin := size.x * 0.06
	var picture := Rect2(card.position + Vector2(margin, margin), Vector2(size.x - margin * 2.0, size.x * 0.88))
	photo.draw_rect(picture, PHOTO_BG)
	photo.draw_rect(Rect2(picture.position.x, picture.end.y - picture.size.y * 0.18, picture.size.x, picture.size.y * 0.18), Color("c9d6e6"))
	var pin := Vector2(0.0, card.position.y + margin * 0.6)
	Cizim.daire(photo, pin + Vector2(1, 2), size.x * 0.09, Color(OUT, 0.3))
	Cizim.daire(photo, pin, size.x * 0.09, OUT)
	Cizim.daire(photo, pin, size.x * 0.065, PINS[index % PINS.size()])
	Cizim.daire(photo, pin + Vector2(-size.x * 0.02, -size.x * 0.02), size.x * 0.02, Color(1, 1, 1, 0.8))


func _draw() -> void:
	var r := rect
	_rounded(Rect2(r.position + Vector2(0, 6), r.size), WOOD_DARK, 12, OUT, 5)
	_rounded(r, WOOD, 12, OUT, 5)
	var inner := r.grow(-minf(r.size.x, r.size.y) * 0.05)
	_rounded(inner, CORK, 6, Color(OUT, 0.45), 3)
	# Mantar dokusu: sabit desenli küçük noktalar
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in int(inner.size.x * inner.size.y / 260.0):
		var p := inner.position + Vector2(rng.randf() * inner.size.x, rng.randf() * inner.size.y)
		Cizim.daire(self, p, rng.randf_range(1.2, 2.4), Color(CORK_DOT, 0.55))
	# Boş yerlerde soluk iz
	var size := photo_size()
	for i in range(items.size(), Settings.BOARD_SLOTS):
		draw_rect(Rect2(slot_position(i) - size / 2.0, size), Color(OUT, 0.1))


func _rounded(box_rect: Rect2, color: Color, radius: int, border: Color, border_width: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	draw_style_box(box, box_rect)
