extends Node2D
# Üst gösterge (ClueStrip): ortada ipucu şeridi, sağ üstte vaka rozeti. Şeritte vakanın her ipucu için bir yer var:
# bulunmamışsa kesik çizgili boş yer, bulununca kart olay yerinden şeride uçar (fly). Şüpheli sırasında sırası gelen
# kart parlar (active), kullanılanlar solar (used); yanlış seçimde kart sallanır (pulse). Rozet: eşyasını kaybeden
# hayvanın yüzü ve köşesinde kaybolan eşya (vaka boyunca görünür; büroda gizli, orada düşünce balonu var).
# Gösterge ekranın üstüne yapışır (4:3 tablette de tasarım alanıyla aşağı kaymaz): çizim _top kadar kaydırılır.

const Settings := preload("res://oyunlar/hayvan_dedektifi/ayarlar.gd")
const Clue := preload("res://oyunlar/hayvan_dedektifi/ipucu.gd")
const OUT := Color("3b2f6b")

var case: Dictionary = {}
var landed: Array[bool] = []            # kart şeride yerleşti mi
var active: int = -1                    # parlayan kart (şüpheli sırası)
var used: int = 0                       # baştan kaç ipucu kullanıldı (solar)
var show_badge: bool = true

var _view := Rect2(0, 0, 1280, 720)
var _right_pad: float = 40.0
var _top: float = 0.0                   # ekranın üstü (tasarım biriminde; tablette eksi)
var _flying: Array[Dictionary] = []     # {index, from, t}
var _pulse: Array[float] = []
var _bounce: Array[float] = []
var _time: float = 0.0
var _face_texture: Texture2D
var _item_texture: Texture2D


func layout(view: Rect2, right_pad: float) -> void:
	_view = view
	_right_pad = right_pad
	_top = view.position.y
	queue_redraw()


## Yeni vaka; found: hangi ipuçları zaten bulundu (kaldığı yerden)
func setup(new_case: Dictionary, found: Array) -> void:
	case = new_case
	_face_texture = Settings.face_texture(case["owner"])
	_item_texture = Settings.item_texture(case["item"])
	var count: int = case["clues"].size()
	landed.clear()
	for k in count:
		landed.append(bool(found[k]))
	_pulse.resize(count)
	_pulse.fill(0.0)
	_bounce.resize(count)
	_bounce.fill(0.0)
	_flying.clear()
	active = -1
	used = 0


## Bulunan ipucunun kartı ekrandaki from noktasından şeride uçar
func fly(index: int, from: Vector2) -> void:
	_flying.append({"index": index, "from": to_local(from), "t": 0.0})


func pulse(index: int) -> void:
	if index >= 0 and index < _pulse.size():
		_pulse[index] = 1.0


func badge_center() -> Vector2:
	return Vector2(_view.end.x - _right_pad - Settings.BADGE_RADIUS, _top + Settings.STRIP_CENTER.y)


func card_global(index: int) -> Vector2:
	return to_global(_card_rect(index).get_center())


func _card_rect(index: int) -> Rect2:
	var rect := Settings.card_rect(index, case["clues"].size())
	rect.position.y += _top
	return rect


func _process(delta: float) -> void:
	_time += delta
	for f: Dictionary in _flying:
		f["t"] += delta / 0.6
		if f["t"] >= 1.0:
			landed[f["index"]] = true
			_bounce[f["index"]] = 1.0
	_flying = _flying.filter(func(f: Dictionary) -> bool: return f["t"] < 1.0)
	for k in _pulse.size():
		_pulse[k] = maxf(_pulse[k] - delta * 1.5, 0.0)
		_bounce[k] = maxf(_bounce[k] - delta * 3.0, 0.0)
	queue_redraw()


func _draw() -> void:
	if case.is_empty():
		return
	var count: int = case["clues"].size()
	for k in count:
		var rect := _card_rect(k)
		var grow := 10.0 * sin(_bounce[k] * PI) + 8.0 * _pulse[k]
		rect = rect.grow(grow)
		if _pulse[k] > 0.0:
			rect.position.x += sin(_time * 45.0) * 8.0 * _pulse[k]
		if not landed[k]:
			Clue.draw_card_slot(self, rect)
			continue
		var glow := (0.6 + 0.4 * sin(_time * 5.0)) if k == active else 0.0
		Clue.draw_card(self, rect, case["clues"][k], glow, k < used)
	for f: Dictionary in _flying:
		var target := _card_rect(f["index"])
		var t: float = ease(f["t"], -2.0)
		var center: Vector2 = f["from"].lerp(target.get_center(), t) + Vector2(0, -120.0 * sin(t * PI))
		var size := lerpf(Settings.CARD_SIZE * 1.4, Settings.CARD_SIZE, t)
		Clue.draw_card(self, Rect2(center - Vector2(size, size) / 2.0, Vector2(size, size)), case["clues"][f["index"]], 1.0)
	if show_badge:
		_draw_badge()


# Vaka rozeti: sahibin yüzü, sağ altta kaybolan eşya
func _draw_badge() -> void:
	var c := badge_center()
	var r := Settings.BADGE_RADIUS
	Cizim.daire(self, c, r + 5.0, OUT)
	Cizim.daire(self, c, r, Color("fff4e0"))
	draw_texture_rect(_face_texture, Rect2(c - Vector2(r, r) * 0.95, Vector2(r, r) * 1.9), false)
	var item_c := c + Vector2(r * 0.72, r * 0.62)
	Cizim.daire(self, item_c, r * 0.5 + 4.0, OUT)
	Cizim.daire(self, item_c, r * 0.5, Color.WHITE)
	var s := r * 0.82
	draw_texture_rect(_item_texture, Rect2(item_c - Vector2(s, s) / 2.0, Vector2(s, s)), false)
