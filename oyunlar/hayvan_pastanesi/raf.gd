extends Node2D
# Sağdaki raf (Hayvan Doktoru alet_rafi.gd'nin uyarlaması): yalnızca şu anki adımın aletleri durur (1-5 yuva,
# sığmazsa küçülür). Tek aletli adımda alet sarı halkayla parlar (glow). Seçim adımında (kalıplar, sır renkleri) bütün
# seçenekler aynı görünür, hiçbiri parlamaz: doğrusunu çocuk siparişe bakarak bulur. Süslemede bütün süsler
# kullanılabilir. Pankekte iki alet birlikte durur, yalnızca sırası gelen parlar ve tutulur (highlight). Alet parmaktayken rafta yeri boş görünür, bırakınca uçarak geri gelir (alet.gd). Kullanılamayan
# alete dokununca sadece kıpırdar (wiggle).

const Settings := preload("res://oyunlar/hayvan_pastanesi/ayarlar.gd")
const OUT := Color("3b2f6b")
const GLOW := Color("ffd23f")
## Yuvaların arası (yarıçapın katı); 5 yuva da 720 yüksekliğe büyük dokunma alanıyla sığsın
const SPACING := 2.15

var radius: float = 66.0
var spacing: float = 155.0
var items: Array[String] = []
var glow: bool = false
## Yalnızca bu yuva parlar ve tutulur (-1: hepsi)
var highlight: int = -1
var shown: bool = false
## Yeri boş görünen yuva (alet parmakta ya da rafa dönüyor); -1: hiçbiri
var empty_slot: int = -1

var _max_height: float = 600.0
var _max_radius: float = 66.0
var _icons: Array[Sprite2D] = []
var _boost: Array[float] = []         # simgenin büyütmesi (ayarlar.gd TOOLS "icon")
var _wiggle: Array[float] = []
var _pop: Array[float] = []           # alet rafa dönünce kısa zıplama
var _time: float = 0.0
var _tween: Tween


## center: rafın ortası, r: bir yuvanın en büyük yarıçapı, max_height: rafın sığması gereken yükseklik
func layout(center: Vector2, r: float, max_height: float) -> void:
	_max_height = max_height
	position = center
	_max_radius = r
	_place()


# Yuva sayısına göre aralık; sığmazsa yuvalar küçülür
func _place() -> void:
	var count := maxi(items.size(), 1)
	radius = minf(_max_radius, _max_height / (count * SPACING))
	spacing = radius * SPACING
	for i in _icons.size():
		_icons[i].position = slot_local(i)
	queue_redraw()


## Yeni adım: raftaki aletler değişir, raf zıplayarak gelir
func set_items(ids: Array[String], glowing: bool) -> void:
	items = ids.duplicate()
	glow = glowing
	highlight = -1
	for icon in _icons:
		icon.queue_free()
	_icons.clear()
	_boost.clear()
	_wiggle.clear()
	_pop.clear()
	for id in items:
		var icon := Sprite2D.new()
		icon.texture = Settings.texture(id)
		add_child(icon)
		_icons.append(icon)
		_boost.append(float(Settings.tool_info(id).get("icon", 1.0)))
		_wiggle.append(0.0)
		_pop.append(0.0)
	empty_slot = -1
	shown = true
	_place()
	scale = Vector2.ZERO
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func slot_local(index: int) -> Vector2:
	return Vector2(0.0, (index - (items.size() - 1) / 2.0) * spacing)


func slot_position(index: int) -> Vector2:
	return to_global(slot_local(index))


## Raftaki aletin ekrandaki genişliği (alet rafa dönerken bu boya küçülür)
func icon_width() -> float:
	return radius * 1.45


## Noktadaki yuva (cömert alan); raf gizliyse ya da yuva yoksa -1
func slot_at(point: Vector2) -> int:
	if not shown:
		return -1
	for i in items.size():
		if point.distance_to(slot_position(i)) <= radius * 1.25 * global_scale.x:
			return i
	return -1


## Yuvadaki alet tutulabilir mi
func usable(index: int) -> bool:
	return highlight == -1 or index == highlight


func _glowing(index: int) -> bool:
	return index == highlight or (glow and highlight == -1)


func wiggle(index: int) -> void:
	if index >= 0 and index < _wiggle.size():
		_wiggle[index] = 1.0


# Alet rafa döndü: yeri dolar, kısa zıplar
func show_slot(index: int) -> void:
	if empty_slot == index:
		empty_slot = -1
		if index < _pop.size():
			_pop[index] = 1.0


func hide_tray() -> void:
	shown = false
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ZERO, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)


func _process(delta: float) -> void:
	_time += delta
	for i in _icons.size():
		_wiggle[i] = move_toward(_wiggle[i], 0.0, delta * 2.2)
		_pop[i] = move_toward(_pop[i], 0.0, delta * 3.0)
		var icon := _icons[i]
		var size := icon.texture.get_size()
		var base := icon_width() * _boost[i] / maxf(size.x, size.y)
		var beat := 1.0 + 0.06 * sin(_time * 5.0) if _glowing(i) else 1.0
		icon.visible = i != empty_slot
		icon.scale = Vector2.ONE * base * beat * (1.0 + 0.25 * sin(_pop[i] * PI))
		icon.rotation = sin(_wiggle[i] * 18.0) * 0.3 * _wiggle[i]
		icon.position = slot_local(i) + Vector2(sin(_wiggle[i] * 22.0) * radius * 0.12 * _wiggle[i], 0.0)
		icon.modulate = Color.WHITE if usable(i) else Color(1, 1, 1, 0.45)
	queue_redraw()


func _draw() -> void:
	for i in items.size():
		var p := slot_local(i)
		if _glowing(i):
			# Kullanılacak alet: nabız gibi atan sarı halka
			var halo := radius + 12.0 + 4.0 * sin(_time * 5.0)
			Cizim.daire(self, p, halo, Color(GLOW, 0.35))
		Cizim.daire(self, p + Vector2(0, 5), radius + 4.0, Color(OUT, 0.18))
		Cizim.daire(self, p, radius + 5.0, GLOW.darkened(0.15) if _glowing(i) else OUT)
		Cizim.daire(self, p, radius, Color.WHITE)
