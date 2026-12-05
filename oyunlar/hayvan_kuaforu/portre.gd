extends Node2D
# Müşterinin portresi (SalonPortrait): kafası, mutlu yüzü ve saçı (sac.gd from_dict), istek balonundaki resim gibi.
# Düğümün merkezi saçın ortası (kafanın tepesi); scale = yarıçap / REACH (set_radius). Fotoğraf duvarında, aynadan
# duvara uçan kopyada ve albüm çıkartmalarında kullanılır. Kıpırdamaz (animate kapalı).

const Settings := preload("res://oyunlar/hayvan_kuaforu/ayarlar.gd")
const Hair := preload("res://oyunlar/hayvan_kuaforu/sac.gd")
const Face := preload("res://oyunlar/hayvan_kuaforu/musteri_yuzu.gd")
## Portrenin yarıçapına sığan alan (tuval birimi; saçın ortasından), istek balonundaki gibi
const REACH := 118.0

var hair: Hair
var _canvas: Node2D


## data: sac.gd to_dict
func setup(data: Dictionary) -> void:
	if _canvas:
		_canvas.queue_free()
	_canvas = Node2D.new()
	add_child(_canvas)
	hair = Hair.new()
	hair.animate = false
	hair.from_dict(data)
	var animal := Settings.animal(hair.animal_id)
	var sprite := Sprite2D.new()
	sprite.texture = animal.head_texture
	sprite.centered = false
	sprite.scale = Vector2.ONE * 256.0 / animal.head_texture.get_width()
	_canvas.add_child(sprite)
	var face := Face.new()
	face.setup(animal)
	face.smile = 1.0
	face.happy_eyes = 1.0
	face.blush = 1.0
	face.mouth_open = 0.3
	_canvas.add_child(face)
	_canvas.add_child(hair)
	_canvas.position = -hair.center


## Portrenin yarıçapı (ekranda; ölçeği ayarlar)
func set_radius(radius: float) -> void:
	scale = Vector2.ONE * radius / REACH
