extends Node2D
# İskeledeki alet rafı (Shelf): kaptan binince iskelenin üstünde aletler belirir (gorseller/alet_<ad>.svg; makas,
# kıskaç, fener). Çocuk görevin aletini denizaltıya sürükler: doğruysa alet küçülerek denizaltıya girer (stow),
# yanlışsa nazikçe sallanıp rafa döner (send_home). Düğümün yeri dünyanın başı; aletlerin yeri dünyada.

const Settings := preload("res://oyunlar/hayvan_denizaltisi/ayarlar.gd")

var ids: Array[String] = []
var items: Array[Sprite2D] = []
var homes: Array[Vector2] = []
var size: float = Settings.TOOL_SIZE

var _time: float = 0.0
var _held: int = -1


## Rafı kurar (aletler görünmez; appear ile belirir)
func setup(tools: Array, points: Array, item_size: float) -> void:
	for item in items:
		item.queue_free()
	ids.clear()
	items.clear()
	homes.clear()
	_held = -1
	size = item_size
	for i in tools.size():
		var sprite := Sprite2D.new()
		sprite.texture = Settings.texture("alet_" + tools[i])
		sprite.position = points[i]
		sprite.scale = Vector2.ZERO
		add_child(sprite)
		ids.append(tools[i])
		items.append(sprite)
		homes.append(points[i])


func _base_scale(i: int) -> Vector2:
	return Vector2.ONE * size / items[i].texture.get_width()


## Ekran değişince raftaki yerler (tutulmayan, takılmayan aletler oraya geçer)
func relayout(points: Array) -> void:
	for i in mini(items.size(), points.size()):
		homes[i] = points[i]
		if i != _held and items[i].visible:
			items[i].position = points[i]


## Aletler sırayla zıplayarak belirir
func appear() -> void:
	for i in items.size():
		var tween := items[i].create_tween()
		tween.tween_interval(i * 0.08)
		tween.tween_property(items[i], "scale", _base_scale(i), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Hepsi küçülüp kaybolur
func vanish() -> void:
	for i in items.size():
		if items[i].visible:
			var tween := items[i].create_tween()
			tween.tween_property(items[i], "scale", Vector2.ZERO, 0.2)


## point'teki (ekranda) alet; yoksa -1
func tool_at(point: Vector2) -> int:
	for i in items.size():
		if items[i].visible and items[i].scale.x > 0.01 and items[i].global_position.distance_to(point) <= size * 0.62:
			return i
	return -1


func tool_global(i: int) -> Vector2:
	return items[i].global_position


func index_of(id: String) -> int:
	return ids.find(id)


## Tutuldu: biraz büyür
func grab(i: int) -> void:
	_held = i
	items[i].z_index = 2
	var tween := items[i].create_tween()
	tween.tween_property(items[i], "scale", _base_scale(i) * 1.15, 0.1)


func move_to(i: int, point_global: Vector2) -> void:
	items[i].global_position = point_global


## Yanlış alet: sallanıp rafa döner
func send_home(i: int) -> void:
	_held = -1
	var item := items[i]
	var tween := item.create_tween()
	tween.tween_property(item, "rotation", 0.3, 0.06)
	tween.tween_property(item, "rotation", -0.3, 0.1)
	tween.tween_property(item, "rotation", 0.0, 0.06)
	tween.parallel().tween_property(item, "scale", _base_scale(i), 0.15)
	tween.tween_property(item, "position", homes[i], 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: item.z_index = 0)


## Doğru alet: denizaltıya (ekranda point) uçar ve küçülüp kaybolur
func stow(i: int, point_global: Vector2) -> void:
	_held = -1
	var item := items[i]
	var tween := item.create_tween()
	tween.tween_property(item, "global_position", point_global, 0.2).set_trans(Tween.TRANS_SINE)
	tween.tween_property(item, "scale", Vector2.ZERO, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		item.visible = false
		item.z_index = 0)


func _process(delta: float) -> void:
	_time += delta
	for i in items.size():
		if i != _held and items[i].visible:
			items[i].offset.y = sin(_time * 2.0 + i) * 3.0 / maxf(0.01, items[i].scale.y)
