extends Node2D
# Müşterinin başının solundaki istek balonu (Tamirhane ariza_balonu.gd'nin uyarlaması): üstte müşterinin istediği
# görünümün resmi (kafası, mutlu yüzü ve hedef saçı: sac.gd randevu.gd goal_hair ile), altında hizmetlerin simgeleri
# (gorseller/hizmet_<ad>.svg) yan yana. Balon iş boyunca açık kalır; çocuk saçın nasıl olacağını resimde görür.
# Sıradaki hizmet tam renkli ve hafifçe sallanır, sırası gelmeyen soluk; biten hizmetin üstünde yeşil tik. Yanlış
# seçimde ve boşta kalınca nabız gibi büyüyüp küçülür (pulse). Kodla çizilir. Düğümün konumu kuyruğun ucu (kafanın
# solu); balon sola ve yukarı doğru açılır.

const Settings := preload("res://oyunlar/hayvan_kuaforu/ayarlar.gd")
const Hair := preload("res://oyunlar/hayvan_kuaforu/sac.gd")
const Face := preload("res://oyunlar/hayvan_kuaforu/musteri_yuzu.gd")
const Order := preload("res://oyunlar/hayvan_kuaforu/randevu.gd")
const OUT := Color("3b2f6b")
const CHECK := Color("5cc95c")
const BACKDROP := Color("e4f3ff")
## Resimde kafanın çevresinde görünen alan (tuval birimi; kafa ortasından)
const PORTRAIT_REACH := 118.0
## Tırnak simgesindeki tırnakların yerleri (200'lük simge; gorseller/svg_uret.py NAIL_SPOTS ile aynı): istenen ojenin
## rengine boyanır
const NAIL_SPOTS: Array[Vector2] = [Vector2(52, 66), Vector2(100, 50), Vector2(148, 66)]

var size: float = 200.0
var shown: bool = false
var services: Array[String] = []
## Biten hizmet sayısı (baştan)
var done: int = 0

var _icons: Array[Texture2D] = []
var _portrait: Node2D
var _hair: Hair
var _tween: Tween
var _pulse: Tween
var _time: float = 0.0
var _nail: Color = Color(0, 0, 0, 0)
var _bounce: float = 1.0


func _ready() -> void:
	scale = Vector2.ZERO
	visible = false


func show_order(order: Dictionary, anchor: Vector2, bubble_size: float) -> void:
	size = bubble_size
	position = anchor
	services.assign(order["services"])
	done = 0
	_nail = Settings.NAIL_COLORS.get(order["nail"], Color(0, 0, 0, 0))
	_icons.clear()
	for service in services:
		_icons.append(Settings.texture("hizmet_" + service))
	_make_portrait(order)
	shown = true
	visible = true
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	queue_redraw()


# Hedef görünümün resmi: kafa, mutlu yüz ve hedef saç (tuvalden ölçeklenir)
func _make_portrait(order: Dictionary) -> void:
	if _portrait:
		_portrait.queue_free()
	var data := Settings.animal(order["animal"])
	_portrait = Node2D.new()
	add_child(_portrait)
	var sprite := Sprite2D.new()
	sprite.texture = data.head_texture
	sprite.centered = false
	sprite.scale = Vector2.ONE * 256.0 / data.head_texture.get_width()
	_portrait.add_child(sprite)
	var face := Face.new()
	face.setup(data)
	face.smile = 1.0
	face.happy_eyes = 1.0
	face.blush = 1.0
	face.mouth_open = 0.3
	_portrait.add_child(face)
	_hair = Hair.new()
	_hair.animate = false
	_portrait.add_child(_hair)
	_hair.setup(order["animal"], Order.goal_hair(order))
	_place_portrait()


func _place_portrait() -> void:
	if _portrait == null:
		return
	var k := portrait_radius() / PORTRAIT_REACH
	_portrait.scale = Vector2.ONE * k
	_portrait.position = portrait_center() - _hair.center * k


func hide_bubble() -> void:
	if not shown:
		return
	shown = false
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ZERO, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_tween.tween_callback(hide)


## Hizmetler bitti: tiki çıkar, balon zıplar
func set_done(count: int) -> void:
	done = count
	pulse()


## Dikkat çek: balon iki kez büyüyüp küçülür
func pulse() -> void:
	if not shown:
		return
	if _pulse:
		_pulse.kill()
	_pulse = create_tween()
	for k in 2:
		_pulse.tween_property(self, "_bounce", 1.12, 0.14).set_trans(Tween.TRANS_SINE)
		_pulse.tween_property(self, "_bounce", 1.0, 0.18).set_trans(Tween.TRANS_SINE)


## Balonun gövdesi (yerel): kuyruğun ucunun solunda ve üstünde
func body_rect() -> Rect2:
	var w := size
	var h := size * (1.0 + 0.32)
	return Rect2(Vector2(-w - size * 0.18, -h * 0.72), Vector2(w, h))


func portrait_center() -> Vector2:
	var rect := body_rect()
	return Vector2(rect.get_center().x, rect.position.y + size * 0.5)


func portrait_radius() -> float:
	return size * 0.42


## Balonun kapladığı alan (ekranda; testler)
func rect_global() -> Rect2:
	var rect := body_rect().grow(6.0)
	return Rect2(to_global(rect.position), rect.size * global_scale.x)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if _portrait:
		_portrait.scale = Vector2.ONE * portrait_radius() / PORTRAIT_REACH * _bounce
		_portrait.position = portrait_center() * _bounce - _hair.center * _portrait.scale.x
	queue_redraw()


func _draw() -> void:
	var rect := body_rect()
	rect = Rect2(rect.position * _bounce, rect.size * _bounce)
	var corner := size * 0.22 * _bounce
	# Kuyruk (kafaya doğru) ve balon
	var tail := PackedVector2Array([Vector2.ZERO, Vector2(rect.end.x - corner * 0.3, rect.end.y - corner * 1.6), Vector2(rect.end.x - corner * 1.4, rect.end.y - corner * 0.2)])
	draw_colored_polygon(Geometry2D.offset_polygon(tail, 6.0)[0], OUT)
	_round_rect(rect.grow(6.0), corner + 6.0, OUT)
	_round_rect(rect, corner, Color.WHITE)
	draw_colored_polygon(tail, Color.WHITE)
	# Resmin zemini
	var pc := portrait_center() * _bounce
	var pr := portrait_radius() * _bounce
	Cizim.daire(self, pc, pr + 5.0, OUT)
	Cizim.daire(self, pc, pr, BACKDROP)
	# Hizmet simgeleri: sıradaki sallanır, bitenlerde tik
	var icon := size * 0.3 * _bounce
	var row_y := rect.end.y - icon * 0.62
	for i in _icons.size():
		var at := Vector2(rect.get_center().x + (i - (_icons.size() - 1) / 2.0) * icon * 1.1, row_y)
		var current := i == done
		var tilt := sin(_time * 4.0) * 0.1 if current else 0.0
		draw_set_transform(at, tilt, Vector2.ONE)
		var tint := Color.WHITE if current else Color(1, 1, 1, 0.5)
		draw_texture_rect(_icons[i], Rect2(-Vector2.ONE * icon / 2.0, Vector2.ONE * icon), false, tint)
		if services[i] == "tirnak" and _nail.a > 0.0:
			var k := icon / 200.0
			for spot in NAIL_SPOTS:
				draw_set_transform(at + (spot - Vector2(100, 100)).rotated(tilt) * k, tilt, Vector2(k * 8.0, k * 9.0))
				Cizim.daire(self, Vector2.ZERO, 1.0, Color(_nail, tint.a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if i < done:
			_draw_check(at + Vector2(icon * 0.3, icon * 0.28), icon * 0.24)


func _draw_check(at: Vector2, r: float) -> void:
	Cizim.daire(self, at, r + 4.0, OUT)
	Cizim.daire(self, at, r, CHECK)
	var points := PackedVector2Array([at + Vector2(-r * 0.5, 0.0), at + Vector2(-r * 0.12, r * 0.42), at + Vector2(r * 0.52, -r * 0.4)])
	draw_polyline(points, Color.WHITE, r * 0.3, true)


func _round_rect(rect: Rect2, radius: float, color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(int(radius))
	style.anti_aliasing = true
	draw_style_box(style, rect)
