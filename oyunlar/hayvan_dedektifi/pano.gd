extends Node2D
# Vaka panosu (CaseBoard): çözülen son MAX_CASES vakanın fotoğrafları. Büronun duvarındaki mantar panoda küçük
# polaroidler (draw_small; buro.gd çizer), aralarında kırmızı ip. Panoya dokununca büyük pano açılır (open): ekran
# kararır, fotoğraflar büyük (4 x 2), her fotoğrafta sahibi ve ödünç alan yan yana gülümser, aralarında eşya. Fotoğrafa
# dokununca fotoğraf sallanır, yüzler zıplar, iki hayvan sesini çıkarır (photo_tapped). Dokunma: press / release;
# kapatmak için fotoğrafların dışına dokunulur ya da geri. Vakalar cases dizisinde, en yenisi başta
# ({"owner", "borrower", "item"}; oyun kaydeder).

signal photo_tapped(owner: String, borrower: String)

const Settings := preload("res://oyunlar/hayvan_dedektifi/ayarlar.gd")
const OUT := Color("3b2f6b")
const CORK := Color("e2b67a")
const PAPER := Color("fffaf0")
const MAX_CASES := 8
const COLUMNS := 4

var shown: bool = false
var cases: Array = []
## Yeni eklenen fotoğraf panoda parlar (0..1)
var new_glow: float = 0.0

var _screen := Vector2(1280, 720)
var _panel: Rect2
var _pressing: bool = false
var _time: float = 0.0
var _hop: Dictionary = {}               # fotoğraf sırası → zıplama başlangıcı
var _textures: Dictionary = {}


func layout(screen: Vector2, area: Rect2) -> void:
	_screen = screen
	var size := Vector2(minf(area.size.x * 0.86, 1060.0), minf(area.size.y * 0.84, 600.0))
	_panel = Rect2(area.get_center() - size / 2.0 + Vector2(0.0, area.size.y * 0.04), size)
	queue_redraw()


## Çözülen vaka panoya eklenir (en yenisi başta)
func add(case: Dictionary) -> void:
	cases.push_front({"owner": case["owner"], "borrower": case["borrower"], "item": case["item"]})
	while cases.size() > MAX_CASES:
		cases.pop_back()
	new_glow = 1.0


func open() -> void:
	shown = true
	new_glow = 0.0
	queue_redraw()


func close() -> void:
	shown = false
	_pressing = false
	queue_redraw()


func press(_point: Vector2) -> void:
	_pressing = true


func release(point: Vector2) -> void:
	if not _pressing:
		return
	_pressing = false
	for i in cases.size():
		if _photo_rect(i).has_point(point):
			_hop[i] = _time
			photo_tapped.emit(cases[i]["owner"], cases[i]["borrower"])
			return
	close()


## Testler için: büyük panodaki fotoğrafın ortası
func photo_point(index: int) -> Vector2:
	return _photo_rect(index).get_center()


func _photo_rect(index: int) -> Rect2:
	var rows := 2
	var cell := Vector2(_panel.size.x / COLUMNS, (_panel.size.y - 40.0) / rows)
	var size := Vector2(cell.x * 0.82, cell.y * 0.86)
	var center := _panel.position + Vector2((index % COLUMNS + 0.5) * cell.x, 20.0 + (index / COLUMNS + 0.5) * cell.y)
	return Rect2(center - size / 2.0, size)


func _process(delta: float) -> void:
	_time += delta
	new_glow = move_toward(new_glow, 0.0, delta * 0.25)
	if shown:
		queue_redraw()


func _draw() -> void:
	if not shown:
		return
	draw_rect(Rect2(Vector2.ZERO, _screen), Color(OUT, 0.55))
	var frame := _panel.grow(18.0)
	draw_rect(frame.grow(6.0), OUT)
	draw_rect(frame, Color("a0663a"))
	draw_rect(_panel, CORK)
	for k in 60:
		var h := absf(sin(k * 12.9898) * 43758.5453)
		h -= floorf(h)
		Cizim.daire(self, _panel.position + Vector2(fmod(h * 997.0, _panel.size.x), fmod(h * 613.0, _panel.size.y)), 4.0, Color("c99a5e"))
	var pins: Array[Vector2] = []
	for i in cases.size():
		var rect := _photo_rect(i)
		var hop := 0.0
		if _hop.has(i):
			hop = sin(clampf((_time - _hop[i]) / 0.5, 0.0, 1.0) * PI)
		var tilt := (0.05 if i % 2 == 0 else -0.04) + sin(hop * PI * 2.0) * 0.06
		draw_set_transform(rect.get_center(), tilt, Vector2.ONE)
		draw_photo(self, cases[i], Rect2(-rect.size / 2.0, rect.size), hop)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		pins.append(rect.get_center() + Vector2(0, -rect.size.y / 2.0 + 10.0))
	if pins.size() > 1:
		draw_polyline(PackedVector2Array(pins), Color("f05a5a"), 4.0, true)
	for pin in pins:
		Cizim.daire(self, pin, 10.0, OUT)
		Cizim.daire(self, pin, 7.0, Color("f05a5a"))


## Bir polaroid: beyaz kenar, gökyüzü ve çimen; sahibi ve ödünç alanın yüzleri yan yana, aralarında eşya
func draw_photo(ci: CanvasItem, entry: Dictionary, rect: Rect2, hop: float = 0.0) -> void:
	ci.draw_rect(rect.grow(3.0), OUT)
	ci.draw_rect(rect, PAPER)
	var inner := Rect2(rect.position + Vector2(rect.size.x * 0.08, rect.size.x * 0.08), Vector2(rect.size.x * 0.84, rect.size.y * 0.66))
	ci.draw_rect(inner, Color("bfe6ff"))
	ci.draw_rect(Rect2(inner.position + Vector2(0, inner.size.y * 0.62), Vector2(inner.size.x, inner.size.y * 0.38)), Color("a6dc86"))
	var face := inner.size.x * 0.48
	var y := inner.position.y + inner.size.y * 0.55
	var bounce := -hop * face * 0.2
	for side in [0, 1]:
		var id: String = entry["owner"] if side == 0 else entry["borrower"]
		var cx := inner.position.x + inner.size.x * (0.27 if side == 0 else 0.73)
		var b := bounce if side == 0 else bounce * 0.8
		ci.draw_texture_rect(_texture("yuz_" + id), Rect2(Vector2(cx - face / 2.0, y - face / 2.0 + b), Vector2(face, face)), false)
	var item := face * 0.62
	ci.draw_texture_rect(_texture("esya_" + str(entry["item"])), Rect2(Vector2(inner.get_center().x - item / 2.0, inner.end.y - item * 0.95), Vector2(item, item)), false)


## Büronun panosunda küçük fotoğraflar (buro.gd çizer); boşsa false döner (büro notları çizer)
func draw_small(ci: CanvasItem, board: Rect2) -> bool:
	if cases.is_empty():
		return false
	var cell := Vector2(board.size.x / COLUMNS, board.size.y / 2.0)
	var pins := PackedVector2Array()
	for i in cases.size():
		var size := Vector2(cell.x * 0.84, cell.y * 0.9)
		var center := board.position + Vector2((i % COLUMNS + 0.5) * cell.x, (i / COLUMNS + 0.5) * cell.y)
		var tilt := 0.06 if i % 2 == 0 else -0.05
		if i == 0 and new_glow > 0.0:
			Cizim.daire(ci, center, size.y * 0.75, Color(1.0, 0.85, 0.3, 0.5 * new_glow))
		ci.draw_set_transform(center, tilt, Vector2.ONE)
		draw_photo(ci, cases[i], Rect2(-size / 2.0, size))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		pins.append(center + Vector2(0, -size.y / 2.0 + 6.0))
	if pins.size() > 1:
		ci.draw_polyline(pins, Color("f05a5a"), 3.0, true)
	for pin in pins:
		Cizim.daire(ci, pin, 6.0, OUT)
		Cizim.daire(ci, pin, 4.0, Color("f05a5a"))
	return true


func _texture(name: String) -> Texture2D:
	if not _textures.has(name):
		_textures[name] = load("res://oyunlar/hayvan_dedektifi/gorseller/%s.svg" % name)
	return _textures[name]
