extends Node2D
# Dipteki çöpler (Litter): deniz temizliği görevinde kumun üstüne saçılmış şişe, kutu, terlik
# (gorseller/cop_<ad>.svg). Düğümün yeri görev yeri; çöplerin yeri ona göre. Çöpler suda hafifçe kıpırdar.
# Kıskaç bir çöpü tutunca (take) çöp kıskacı izler (oyun her kare yerini verir: hold_at), sepete bırakılınca
# (drop) küçülerek sepete girer ve kaybolur.

const Settings := preload("res://oyunlar/hayvan_denizaltisi/ayarlar.gd")

var items: Array[Sprite2D] = []
var taken: Array[bool] = []
var size: float = 90.0

var _time: float = 0.0
var _angles: Array[float] = []


## kinds: çöp türleri, points: yerleri (yerel), item_size: bir çöpün boyu (px)
func setup(kinds: Array, points: Array, item_size: float) -> void:
	for item in items:
		item.queue_free()
	items.clear()
	taken.clear()
	_angles.clear()
	size = item_size
	for i in kinds.size():
		var sprite := Sprite2D.new()
		sprite.texture = Settings.texture("cop_" + kinds[i])
		sprite.scale = Vector2.ONE * size / sprite.texture.get_width()
		sprite.position = points[i]
		_angles.append(randf_range(-0.25, 0.25))
		sprite.rotation = _angles[i]
		add_child(sprite)
		items.append(sprite)
		taken.append(false)


func remaining() -> int:
	return taken.count(false)


## Sıradaki (alınmamış) ilk çöp; yoksa -1
func first() -> int:
	return taken.find(false)


func item_global(i: int) -> Vector2:
	return items[i].global_position


## point'e (ekranda) en yakın, reach içindeki alınmamış çöp; yoksa -1
func item_at(point: Vector2, reach: float) -> int:
	var best := -1
	var best_d := reach + size * 0.35
	for i in items.size():
		if taken[i]:
			continue
		var d := items[i].global_position.distance_to(point)
		if d <= best_d:
			best = i
			best_d = d
	return best


## Kıskaç tuttu: çöp artık kıskacı izler
func take(i: int) -> void:
	taken[i] = true
	items[i].z_index = 2


## Kıskaçtaki çöpün yeri (ekranda)
func hold_at(i: int, point: Vector2) -> void:
	items[i].global_position = point


## Sepete bırakıldı: küçülüp kaybolur
func drop(i: int) -> void:
	var item := items[i]
	var tween := item.create_tween()
	tween.tween_property(item, "scale", item.scale * 0.2, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: item.visible = false)


func _process(delta: float) -> void:
	_time += delta
	for i in items.size():
		if not taken[i]:
			items[i].rotation = _angles[i] + sin(_time * 1.3 + i * 1.7) * 0.05
