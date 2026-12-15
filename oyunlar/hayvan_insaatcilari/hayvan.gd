extends Node2D
# Şantiyedeki hayvan (Animal; Hayvan Pastanesi musteri.gd'nin uyarlaması): düğümün merkezi ayakların yere değdiği nokta;
# parçalar gövde, boyundan dönen kafa, kafanın üstünde kodla çizilen yüz ve sarı baret.
# Tepkiler: beklerken gülümser, gözleri parmağı ve yapıyı izler; biten adımda sevinir (cheer), yanlış seçimde nazikçe
# başını sallar (shake_head). Ev bitince bareti çıkarır (take_off_helmet), zıplayarak kapıya gider (walk_to) ve içeri
# girer (enter).

const Face := preload("res://oyunlar/hayvan_insaatcilari/hayvan_yuzu.gd")

const CANVAS := 256.0
const FEET := Vector2(128, 246)       # tuvalde ayakların yere değdiği nokta
const NECK := Vector2(128, 192)       # kafanın döndüğü nokta
const CENTER := Vector2(128, 150)     # dokunma alanının merkezi
const HELMET := Color("ffcf3d")
const HELMET_DARK := Color("e8a51e")
const OUT := Color("3b2f6b")

var data: BuilderAnimalData
var size: float = 300.0               # 256'lık tuvalin ekrandaki boyu (kurulurken)
var happy: bool = false               # evine kavuştu: mutlu, keyifle sallanır

var _rig: Node2D
var _body: Node2D
var _head: Node2D
var _face: Face
var _helmet: Node2D
var _time: float = 0.0
var _watching: bool = false
var _watch_point: Vector2
var _next_blink: float = 0.0
var _cheer_until: float = 0.0
var _no_until: float = 0.0

# Tween ile değişen canlandırma değerleri (_process bunları parçalara uygular)
var hop_y: float = 0.0
var slide_x: float = 0.0
var dance_rot: float = 0.0
var shake_rot: float = 0.0
var blink_amount: float = 0.0

var _move_tween: Tween
var _shake_tween: Tween


func setup(animal: BuilderAnimalData, animal_size: float) -> void:
	data = animal
	size = animal_size
	_time = randf() * 10.0
	_next_blink = _time + randf_range(1.0, 3.0)
	var s := size / CANVAS
	_rig = Node2D.new()
	add_child(_rig)
	_body = Node2D.new()
	_rig.add_child(_body)
	_body.add_child(_canvas_layer(animal.body_texture, -FEET * s, s))
	_head = Node2D.new()
	_head.position = (NECK - FEET) * s
	_rig.add_child(_head)
	var head_canvas := _canvas_layer(animal.head_texture, -NECK * s, s)
	_head.add_child(head_canvas)
	_face = Face.new()
	_face.setup(animal)
	head_canvas.add_child(_face)
	_helmet = Node2D.new()
	_helmet.position = Vector2(128.0, 84.0)
	_helmet.draw.connect(_draw_helmet)
	head_canvas.add_child(_helmet)


# Tuval birimiyle çizen katman: sol üstü offset'te, 1 birim = s piksel; içinde görsel (2x içe aktarılmış)
func _canvas_layer(texture: Texture2D, offset: Vector2, s: float) -> Node2D:
	var layer := Node2D.new()
	layer.position = offset
	layer.scale = Vector2.ONE * s
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.scale = Vector2.ONE * CANVAS / texture.get_width()
	layer.add_child(sprite)
	return layer


# Sarı baret (tuval biriminde, düğümün merkezi siperin ortası): kubbe, ortada sırt, önde siper
func _draw_helmet() -> void:
	var dome := PackedVector2Array()
	for k in 25:
		var a := PI + PI * k / 24.0
		dome.append(Vector2(cos(a) * 58.0, sin(a) * 44.0))
	_helmet.draw_colored_polygon(dome, HELMET)
	var ridge := PackedVector2Array([Vector2(-10, -43), Vector2(10, -43), Vector2(12, 0), Vector2(-12, 0)])
	_helmet.draw_colored_polygon(ridge, HELMET_DARK)
	dome.append(dome[0])
	_helmet.draw_polyline(dome, OUT, 6.0, true)
	var brim := StyleBoxFlat.new()
	brim.bg_color = HELMET
	brim.border_color = OUT
	brim.set_border_width_all(6)
	brim.set_corner_radius_all(9)
	brim.anti_aliasing = true
	_helmet.draw_style_box(brim, Rect2(-72.0, -6.0, 144.0, 18.0))
	Cizim.daire(_helmet, Vector2(-28, -26), 8.0, Color(1, 1, 1, 0.7))


# --- Sorgular ---

func head_top_global() -> Vector2:
	return _face.to_global(Vector2(128.0, 70.0))


func center_global() -> Vector2:
	return _rig.to_global((CENTER - FEET) * size / CANVAS)


# --- Tepkiler ---

func watch(point: Vector2) -> void:
	_watching = true
	_watch_point = point


func unwatch() -> void:
	_watching = false


## Biten adım: kısa sevinç (mutlu gözler, zıplama)
func cheer() -> void:
	_cheer_until = _time + 0.8
	hop()


## Yanlış seçim: nazikçe başını iki yana sallar (üzülmez, gülümser)
func shake_head() -> void:
	_no_until = _time + 0.7
	if _shake_tween:
		_shake_tween.kill()
	_shake_tween = create_tween()
	for k in 4:
		_shake_tween.tween_property(self, "shake_rot", 0.16 * (1.0 if k % 2 == 0 else -1.0), 0.09).set_trans(Tween.TRANS_SINE)
	_shake_tween.tween_property(self, "shake_rot", 0.0, 0.09)


## Evine kavuştu: mutlu yüz, keyifle sallanır
func set_happy() -> void:
	happy = true


# Kutlama dansı: sırayla zıplayıp sağa sola sallanır
func dance(delay: float, times: int) -> void:
	_cheer_until = _time + delay + times * 0.55
	_hop(delay, times, 0.14, true)


func hop() -> void:
	_hop(0.0, 1, 0.08)


func _hop(delay: float, times: int, height: float = 0.12, swing: bool = false) -> void:
	if _move_tween:
		_move_tween.kill()
	_move_tween = create_tween()
	_move_tween.tween_interval(delay)
	for k in times:
		var side := 1.0 if k % 2 == 0 else -1.0
		_move_tween.tween_property(self, "hop_y", -size * height, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if swing:
			_move_tween.parallel().tween_property(self, "dance_rot", 0.12 * side, 0.2)
		_move_tween.tween_property(self, "hop_y", 0.0, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		if swing:
			_move_tween.parallel().tween_property(self, "dance_rot", 0.0, 0.25)
		_move_tween.tween_interval(0.1)


## Bareti çıkarır: baret havaya zıplar, döner ve kaybolur
func take_off_helmet() -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_helmet, "position:y", _helmet.position.y - 70.0, 0.3).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_helmet, "rotation", -0.6, 0.3)
	tween.tween_property(_helmet, "position:y", _helmet.position.y + 20.0, 0.3).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(_helmet, "position:x", _helmet.position.x - 90.0, 0.3)
	tween.parallel().tween_property(_helmet, "modulate:a", 0.0, 0.3)


## Baretsiz (evinin içinde)
func remove_helmet() -> void:
	_helmet.visible = false


## Zıplayarak (yerel konumda) x'e gider
func walk_to(x: float, time: float) -> Tween:
	if _move_tween:
		_move_tween.kill()
	var hops := maxi(int(time / 0.3), 1)
	var tween := create_tween()
	tween.tween_property(self, "position:x", x, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_method(func(t: float) -> void: hop_y = -size * 0.12 * absf(sin(t * PI * hops)), 0.0, 1.0, time)
	return tween


## Kapıdan içeri girer: küçülür ve kaybolur
func enter(time: float) -> Tween:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "scale", scale * 0.55, time).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(self, "modulate:a", 0.0, time).set_ease(Tween.EASE_IN)
	return tween


# Soldan zıplayarak gelir
func appear(delay: float) -> void:
	slide_x = -size * 1.4
	hop_y = 0.0
	modulate.a = 0.0
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_property(self, "modulate:a", 1.0, 0.12)
	tween.parallel().tween_property(self, "slide_x", 0.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_method(func(t: float) -> void: hop_y = -size * 0.18 * absf(sin(t * PI * 2.0)), 0.0, 1.0, 0.7)


# --- Her kare: yüz ve beden ---

func _process(delta: float) -> void:
	_time += delta
	if _time >= _next_blink:
		_next_blink = _time + randf_range(2.0, 5.0)
		var blink := create_tween()
		blink.tween_property(self, "blink_amount", 1.0, 0.07)
		blink.tween_property(self, "blink_amount", 0.0, 0.09)
	var k := 1.0 - exp(-10.0 * delta)
	var smile_t := 1.0 if happy else 0.5
	var open_t := 0.0
	var happy_t := 1.0 if happy and fmod(_time, 3.2) < 1.1 else 0.0
	var blush_t := 1.0 if happy else 0.3
	var blink_t := blink_amount
	if _time < _no_until:
		smile_t = 0.6
		blink_t = 0.6
	if _time < _cheer_until:
		happy_t = 1.0
		smile_t = 1.0
		open_t = 0.35
		blush_t = 1.0
	_face.sad = lerpf(_face.sad, 0.0, k)
	_face.smile = lerpf(_face.smile, smile_t, k)
	_face.mouth_open = lerpf(_face.mouth_open, open_t, k)
	_face.tongue = lerpf(_face.tongue, 0.0, k)
	_face.happy_eyes = happy_t
	_face.blush = lerpf(_face.blush, blush_t, k)
	_face.blink = lerpf(_face.blink, blink_t, 1.0 - exp(-25.0 * delta))
	_face.look = _face.look.lerp(_look_target(), 1.0 - exp(-8.0 * delta))
	_face.queue_redraw()

	# Beden: nefes; mutluyken keyifle sallanma
	var breathe := 1.0 + 0.012 * sin(_time * 2.4)
	_body.scale = Vector2(1.0, breathe)
	var sway := sin(_time * 2.2) * 0.05 if happy else 0.0
	_rig.rotation = sway + dance_rot
	_rig.position = Vector2(slide_x, hop_y)
	_head.rotation = shake_rot


# Gözlerin bakacağı yön: parmak / yapı varsa ona, yoksa yavaşça etrafa
func _look_target() -> Vector2:
	if _watching:
		var eyes := _face.to_global(Vector2(128.0, data.eye_y))
		return ((_watch_point - eyes) / (size * 0.9 * global_scale.x)).limit_length(1.0)
	return Vector2(0.4 + sin(_time * 0.45) * 0.3, 0.3 + sin(_time * 0.31) * 0.2)
