extends Node2D
# (Tamirhane yildizlar.gd kopyası; o da Hayvan Doktoru, Hayvan Banyosu ve Hayvanları Besle'den) Üstte metinsiz ilerleme: her
# gün için bir yıldız. Biten günler parlak altın, bugünkü yarı saydam ve nabız gibi atar, sıradakiler soluk gölge.
# Sıranın sağında günün müşterileri kadar nokta: servis edilenler dolu (set_served). Hepsi yarı saydam beyaz bir
# şeridin üstünde (pastanenin saçağı üstünde de seçilsin). Gün bitince yıldız zıplayarak dolar; finalde hepsi.

const TEX_STAR: Texture2D = preload("res://oyunlar/hayvan_kuaforu/gorseller/yildiz.svg")
const LATER := Color(0.3, 0.26, 0.5, 0.28)
const CURRENT := Color(1, 1, 1, 0.55)
const OUT := Color("3b2f6b")

var count: int = 10
var current: int = 0
var spacing: float = 46.0
var star_size: float = 40.0
## Bugün servis edilen müşteri sayısı / günün müşteri sayısı (sıranın sağındaki noktalar; 0 müşteri: nokta yok)
var served: int = 0
var customers: int = 0

var _stars: Array[Sprite2D] = []
var _time: float = 0.0


func setup(level_count: int) -> void:
	count = level_count
	for star in _stars:
		star.queue_free()
	_stars.clear()
	for i in count:
		var star := Sprite2D.new()
		star.texture = TEX_STAR
		add_child(star)
		_stars.append(star)
	_refresh()


func layout(center: Vector2, width: float) -> void:
	position = center
	spacing = minf(48.0, width / maxf(1.0, count))
	star_size = spacing * 0.85
	_refresh()


func set_current(index: int) -> void:
	current = index
	_refresh()


func set_served(count: int, total: int) -> void:
	served = count
	customers = total
	_refresh()


# Bölüm bitti: yıldızı dolar ve zıplar
func complete(index: int) -> void:
	current = index + 1
	_refresh()
	_pop(index, 0.0)


# Final: bütün yıldızlar sırayla zıplar
func celebrate_all() -> void:
	current = count
	_refresh()
	for i in count:
		_pop(i, i * 0.06)


func is_done(index: int) -> bool:
	return index < current


# Müşteri noktalarının kapladığı genişlik (yıldızların sağında)
func _dots_width() -> float:
	return 0.0 if customers <= 0 else spacing * 0.5 + customers * star_size * 0.62


func _refresh() -> void:
	var left := -(spacing * (count - 1) + _dots_width()) / 2.0
	for i in _stars.size():
		var star := _stars[i]
		star.position = Vector2(left + i * spacing, 0.0)
		star.scale = Vector2.ONE * star_size / TEX_STAR.get_width()
		star.modulate = Color.WHITE if i < current else (CURRENT if i == current else LATER)
	queue_redraw()


func _pop(index: int, delay: float) -> void:
	if index < 0 or index >= _stars.size():
		return
	var star := _stars[index]
	var base := Vector2.ONE * star_size / TEX_STAR.get_width()
	var tween := star.create_tween()
	tween.tween_interval(delay)
	tween.tween_property(star, "scale", base * 1.7, 0.14).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(star, "rotation", TAU / 5.0, 0.3)
	tween.tween_property(star, "scale", base, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: star.rotation = 0.0)


func _process(delta: float) -> void:
	_time += delta
	if current < _stars.size():
		var star := _stars[current]
		star.scale = Vector2.ONE * star_size / TEX_STAR.get_width() * (1.12 + sin(_time * 4.0) * 0.08)


## Şeridin kapladığı alan (yerel)
func banner_rect() -> Rect2:
	if _stars.is_empty():
		return Rect2()
	var first := _stars[0].position.x - star_size * 0.75
	var last := _stars[-1].position.x + star_size * 0.75 + _dots_width()
	var h := star_size * 1.3
	return Rect2(first, -h / 2.0, last - first, h)


func _draw() -> void:
	if _stars.is_empty():
		return
	var banner := banner_rect()
	var h := banner.size.y
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1, 1, 1, 0.75)
	box.border_color = Color(OUT, 0.35)
	box.set_border_width_all(3)
	box.set_corner_radius_all(int(h / 2.0))
	box.anti_aliasing = true
	draw_style_box(box, banner)
	if customers <= 0:
		return
	var gap := star_size * 0.62
	var r := star_size * 0.24
	var x0 := _stars[-1].position.x + spacing * 0.5 + gap * 0.5
	for k in customers:
		var p := Vector2(x0 + k * gap, 0.0)
		Cizim.daire(self, p, r + 3.0, OUT)
		Cizim.daire(self, p, r, Color("ff8fc0") if k < served else Color(1, 1, 1))
