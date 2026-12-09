extends Node2D
# Deniz canlısı (Creature): görevi veren canlı (gorseller/canli_<ad>.svg; görsel sağa bakar). Düğümün yeri canlının
# ortası. Suda hafifçe salınır; ağa dolanınca kıpırdanır (struggling); sevinince zıplayıp döner (cheer); bir yola
# yüzer (swim_to; gittiği yöne döner). Yüzeyde başını çıkarır (limanda; önündeki su bandı alt yarısını örter).

const Settings := preload("res://oyunlar/hayvan_denizaltisi/ayarlar.gd")

var id: String = ""
var size: float = 230.0                 # görselin genişliği (px)
var facing: float = -1.0                # 1 sağa, -1 sola
var struggling: bool = false

var _sprite: Sprite2D
var _time: float = 0.0
var _move_tween: Tween
var hop_y: float = 0.0
var spin: float = 0.0


func setup(creature: String, creature_size: float) -> void:
	id = creature
	size = creature_size
	_time = randf() * 5.0
	if _sprite == null:
		_sprite = Sprite2D.new()
		add_child(_sprite)
	_sprite.texture = Settings.texture("canli_" + creature)
	_sprite.scale = Vector2.ONE * size / _sprite.texture.get_width()


func contains(point: Vector2) -> bool:
	var local := to_local(point)
	return absf(local.x) <= size * 0.5 and absf(local.y) <= size * 0.4


## Sevinir: zıplar ve bir tur döner
func cheer() -> void:
	var tween := create_tween()
	tween.tween_property(self, "hop_y", -size * 0.25, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "spin", TAU, 0.6).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "hop_y", 0.0, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: spin = 0.0)


## points boyunca yüzer (dünyada; her parça time / parça sayısı sn); bitince done
func swim_to(points: Array, time: float, done: Callable = Callable()) -> void:
	if _move_tween:
		_move_tween.kill()
	_move_tween = create_tween()
	var each := time / maxf(1.0, points.size())
	for p: Vector2 in points:
		_move_tween.tween_callback(func() -> void: facing = signf(p.x - position.x) if absf(p.x - position.x) > 2.0 else facing)
		_move_tween.tween_property(self, "position", p, each).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if done.is_valid():
		_move_tween.tween_callback(done)


func _process(delta: float) -> void:
	if _sprite == null:
		return
	_time += delta
	var wiggle := sin(_time * 14.0) * 0.08 if struggling else sin(_time * 1.5) * 0.04
	_sprite.position = Vector2(0.0, sin(_time * 1.7) * size * 0.02 + hop_y)
	_sprite.rotation = wiggle + spin
	_sprite.scale.x = absf(_sprite.scale.y) * facing
