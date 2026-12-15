extends Node2D
# İz defteri (TrackBook; Hayvan Spor Şenliği album.gd uyarlaması). Kapalıyken büronun sağ üstünde defter düğmesi
# (kodla çizilen kahverengi defter, kapağında pati; yeni kayıt varsa nabız gibi atan pembe nokta). Açıkken ekran
# kararır, ortada defter: her sayfada iki hayvan (5 sayfa). Hayvanın yüzü üstte, altında üç kayıt: ayak izi, tüy,
# yiyecek (RECORD_KINDS). Bir kayıt, o hayvanın o türdeki ipucu bir vakada bulunup vaka çözülünce dolar (add);
# dolmamış kayıt kesik çizgili soluk siluettir. Sayfa sağa / sola kaydırılarak ya da yandaki oklarla çevrilir.
# Hayvanın yüzüne dokununca yüz zıplar, hayvan sesini çıkarır (record_tapped). Dokunmayı oyun yönetir: press /
# release. Kayıtlar records sözlüğünde ("<hayvan>_<tür>": true; oyun kaydeder). 10 hayvan x 3 = 30 kayıt.

signal record_tapped(animal: String)
signal page_turned

const Settings := preload("res://oyunlar/hayvan_dedektifi/ayarlar.gd")
const Clue := preload("res://oyunlar/hayvan_dedektifi/ipucu.gd")
const OUT := Color("3b2f6b")
const PAPER := Color("fff8e8")
const PAPER_EDGE := Color("f0dfb8")
const COVER := Color("b0703a")
const ARROW := Color("3fae9c")
const NEW := Color("ff5c8a")
const RECORD_KINDS: Array[String] = ["foot", "fur", "food"]
const PER_PAGE := 2
## Bu kadar yatay kaydırma sayfayı çevirir (piksel)
const SWIPE := 90.0

var shown: bool = false
var show_button: bool = false:
	set(value):
		show_button = value
		queue_redraw()
var has_new: bool = false
var page: int = 0
var records: Dictionary = {}
var button_center := Vector2(1200, 70)
var button_radius: float = 56.0

var _screen := Vector2(1280, 720)
var _panel: Rect2
var _press_point: Vector2
var _pressing: bool = false
var _time: float = 0.0
var _button_pop: float = 0.0
var _hop: Dictionary = {}               # hayvan → zıplama başlangıcı (yüz)
var _wiggle: Dictionary = {}            # "<hayvan>_<tür>" → sallanma başlangıcı
var _faces: Dictionary = {}


func layout(screen: Vector2, area: Rect2, button: Vector2, radius: float) -> void:
	_screen = screen
	button_center = button
	button_radius = radius
	var size := Vector2(minf(area.size.x * 0.8, 1000.0), minf(area.size.y * 0.84, 600.0))
	_panel = Rect2(area.get_center() - size / 2.0 + Vector2(0.0, area.size.y * 0.04), size)
	queue_redraw()


func page_count() -> int:
	return ceili(Settings.ANIMALS.size() / float(PER_PAGE))


func button_contains(point: Vector2) -> bool:
	return show_button and not shown and point.distance_to(button_center) <= button_radius * 1.25


## Yeni kayıt: dolarsa true (düğme zıplar, yeni noktası yanar)
func add(animal: String, kind: String) -> bool:
	var key := "%s_%s" % [animal, kind]
	if records.has(key) or not RECORD_KINDS.has(kind):
		return false
	records[key] = true
	has_new = true
	_button_pop = 1.0
	return true


func has_record(animal: String, kind: String) -> bool:
	return records.has("%s_%s" % [animal, kind])


func open() -> void:
	shown = true
	has_new = false
	page = clampi(page, 0, page_count() - 1)
	queue_redraw()


func close() -> void:
	shown = false
	_pressing = false
	queue_redraw()


func press(point: Vector2) -> void:
	_pressing = true
	_press_point = point


func release(point: Vector2) -> void:
	if not _pressing:
		return
	_pressing = false
	var dx := point.x - _press_point.x
	if absf(dx) >= SWIPE:
		turn(-1 if dx > 0.0 else 1)
		return
	if _arrow_rect(-1).has_point(point) and page > 0:
		turn(-1)
		return
	if _arrow_rect(1).has_point(point) and page < page_count() - 1:
		turn(1)
		return
	for slot in PER_PAGE:
		var animal := _animal_at(slot)
		if animal == "":
			continue
		if point.distance_to(_face_center(slot)) < _face_radius() * 1.2:
			_hop[animal] = _time
			record_tapped.emit(animal)
			return
		for k in RECORD_KINDS.size():
			if point.distance_to(_record_center(slot, k)) < _record_radius() * 1.2:
				_wiggle["%s_%s" % [animal, RECORD_KINDS[k]]] = _time
				return


func turn(direction: int) -> void:
	var target := clampi(page + direction, 0, page_count() - 1)
	if target == page:
		return
	page = target
	page_turned.emit()
	queue_redraw()


## Testler için: sayfadaki hayvanın yüzü ve kaydının ekrandaki yeri
func face_point(slot: int) -> Vector2:
	return _face_center(slot)


func record_point(slot: int, kind_index: int) -> Vector2:
	return _record_center(slot, kind_index)


func _animal_at(slot: int) -> String:
	var i := page * PER_PAGE + slot
	return Settings.ANIMALS[i] if i < Settings.ANIMALS.size() else ""


func _column_center(slot: int) -> float:
	return _panel.position.x + _panel.size.x * (0.29 + 0.42 * slot)


func _face_radius() -> float:
	return _panel.size.y * 0.15


func _record_radius() -> float:
	return _panel.size.y * 0.1


func _face_center(slot: int) -> Vector2:
	return Vector2(_column_center(slot), _panel.position.y + _panel.size.y * 0.34)


func _record_center(slot: int, kind_index: int) -> Vector2:
	var gap := _record_radius() * 2.45
	return Vector2(_column_center(slot) + (kind_index - 1) * gap, _panel.position.y + _panel.size.y * 0.7)


func _arrow_rect(direction: int) -> Rect2:
	var r := clampf(_panel.size.y * 0.1, 44.0, 62.0)
	var x := _panel.position.x if direction < 0 else _panel.end.x
	return Rect2(Vector2(x, _panel.get_center().y) - Vector2(r, r) * 1.3, Vector2(r, r) * 2.6)


func _process(delta: float) -> void:
	_time += delta
	_button_pop = move_toward(_button_pop, 0.0, delta * 2.5)
	if show_button or shown:
		queue_redraw()


func _draw() -> void:
	if shown:
		_draw_book()
	elif show_button:
		_draw_button()


# Düğme: kahverengi defter, kapağında pati izi
func _draw_button() -> void:
	var r := button_radius * (1.0 + 0.2 * sin(_button_pop * PI))
	var c := button_center
	Cizim.daire(self, c + Vector2(0, 5), r + 3.0, Color(OUT, 0.18))
	Cizim.daire(self, c, r + 5.0, OUT)
	Cizim.daire(self, c, r, Color.WHITE)
	var book := Rect2(c - Vector2(r * 0.5, r * 0.62), Vector2(r, r * 1.24))
	draw_rect(book.grow(4.0), OUT)
	draw_rect(book, COVER)
	draw_rect(Rect2(book.position, Vector2(r * 0.16, book.size.y)), COVER.darkened(0.25))
	Clue.draw_footprint(self, "pati", c + Vector2(r * 0.08, 0), r * 0.62, Color("fff1d0"))
	if has_new:
		var p := c + Vector2(r * 0.72, -r * 0.72)
		var dot := r * (0.24 + 0.04 * sin(_time * 6.0))
		Cizim.daire(self, p, dot + 4.0, OUT)
		Cizim.daire(self, p, dot, NEW)


func _draw_book() -> void:
	draw_rect(Rect2(Vector2.ZERO, _screen), Color(OUT, 0.55))
	_rounded(_panel.grow(14.0), COVER, 34, OUT, 6)
	_rounded(_panel, PAPER, 26, PAPER_EDGE, 5)
	# Ortada dikiş
	draw_line(Vector2(_panel.get_center().x, _panel.position.y + 20.0), Vector2(_panel.get_center().x, _panel.end.y - 20.0), Color(PAPER_EDGE, 1.0), 6.0)
	for slot in PER_PAGE:
		var animal := _animal_at(slot)
		if animal == "":
			continue
		_draw_animal(slot, animal)
	for direction in [-1, 1]:
		var enabled := (page > 0) if direction < 0 else (page < page_count() - 1)
		if not enabled:
			continue
		var rect := _arrow_rect(direction)
		var c := rect.get_center()
		var r := rect.size.x / 2.6
		Cizim.daire(self, c + Vector2(0, 4), r + 4.0, Color(OUT, 0.2))
		Cizim.daire(self, c, r + 5.0, OUT)
		Cizim.daire(self, c, r, ARROW)
		var tip := c + Vector2(direction * r * 0.42, 0.0)
		var back := c - Vector2(direction * r * 0.32, 0.0)
		draw_polyline(PackedVector2Array([back + Vector2(0, -r * 0.42), tip, back + Vector2(0, r * 0.42)]), Color.WHITE, r * 0.22, true)
	var count := page_count()
	for i in count:
		var p := Vector2(_panel.get_center().x + (i - (count - 1) / 2.0) * 26.0, _panel.end.y - _panel.size.y * 0.05)
		Cizim.daire(self, p, 9.0 if i == page else 6.0, ARROW if i == page else Color(OUT, 0.2))


# Bir hayvan: yüzü (kaydı varsa renkli, yoksa soluk) ve altında üç kayıt
func _draw_animal(slot: int, animal: String) -> void:
	var any := false
	for kind in RECORD_KINDS:
		any = any or has_record(animal, kind)
	var face_c := _face_center(slot)
	var fr := _face_radius()
	var hop: float = 0.0
	if _hop.has(animal):
		var t: float = _time - _hop[animal]
		hop = -sin(clampf(t / 0.4, 0.0, 1.0) * PI) * fr * 0.25
	Cizim.daire(self, face_c, fr + 5.0, OUT)
	Cizim.daire(self, face_c, fr, Color.WHITE if any else Color(1, 1, 1, 0.6))
	if not _faces.has(animal):
		_faces[animal] = Settings.face_texture(animal)
	var tex: Texture2D = _faces[animal]
	draw_texture_rect(tex, Rect2(face_c + Vector2(0, hop) - Vector2(fr, fr) * 0.95, Vector2(fr, fr) * 1.9), false,
		Color.WHITE if any else Color(1, 1, 1, 0.35))
	for k in RECORD_KINDS.size():
		var kind: String = RECORD_KINDS[k]
		var c := _record_center(slot, k)
		var r := _record_radius()
		var key := "%s_%s" % [animal, kind]
		if _wiggle.has(key):
			c.x += sin((_time - _wiggle[key]) * 40.0) * 6.0 * clampf(1.0 - (_time - _wiggle[key]) / 0.4, 0.0, 1.0)
		var filled := has_record(animal, kind)
		if filled:
			Cizim.daire(self, c, r + 4.0, OUT)
			Cizim.daire(self, c, r, Color("fffdf6"))
			Clue.draw_clue(self, kind, Settings.trait_of(animal, kind), c, r * 1.45)
		else:
			Cizim.daire(self, c, r, Color(1, 1, 1, 0.5))
			draw_arc(c, r, 0.0, TAU, 32, Color(OUT, 0.3), 4.0, true)
			Clue.draw_clue(self, kind, Settings.trait_of(animal, kind), c, r * 1.45, 0.14)


func _rounded(rect: Rect2, color: Color, radius: int, border: Color, border_width: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	draw_style_box(box, rect)
