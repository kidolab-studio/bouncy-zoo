extends Node2D
# Tezgahın arkasındaki müşteri (Customer; Hayvan Doktoru hasta.gd'nin uyarlaması): düğümün merkezi ayakların yere değdiği
# nokta (tezgah alt yarısını örter); parçalar gövde, boyundan dönen kafa ve kafanın üstünde kodla çizilen yüz.
# Tepkiler: beklerken gülümser, gözleri parmağı ve ürünü izler; doğru seçimde sevinir (cheer), yanlış seçimde nazikçe
# başını sallar (shake_head), fırında ürün pişerken dudaklarını yalar (lick), ürün yaklaşınca ağzını açar
# (open_mouth), yerken yanakları şişer (chew); ürünü yiyince mutlu, zıplar ve keyifle sallanır (happy).

const Face := preload("res://oyunlar/hayvan_pastanesi/musteri_yuzu.gd")

const CANVAS := 256.0
const FEET := Vector2(128, 246)       # tuvalde ayakların yere değdiği nokta
const NECK := Vector2(128, 192)       # kafanın döndüğü nokta
const CENTER := Vector2(128, 150)     # dokunma alanının merkezi

var data: BakeryAnimalData
var size: float = 300.0               # 256'lık tuvalin ekrandaki boyu (kurulurken)
var happy: bool = false               # ürünü yedi: mutlu, keyifle sallanır

var _rig: Node2D
var _body: Node2D
var _head: Node2D
var _face: Face
var _time: float = 0.0
var _watching: bool = false
var _watch_point: Vector2
var _next_blink: float = 0.0
var _cheer_until: float = 0.0
var _no_until: float = 0.0
var _lick_until: float = 0.0
var _mouth_until: float = 0.0
var _chew_until: float = 0.0

# Tween ile değişen canlandırma değerleri (_process bunları parçalara uygular)
var hop_y: float = 0.0
var slide_x: float = 0.0
var dance_rot: float = 0.0
var shake_rot: float = 0.0
var blink_amount: float = 0.0

var _move_tween: Tween
var _shake_tween: Tween


func setup(animal: BakeryAnimalData, animal_size: float) -> void:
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


# --- Sorgular ---

func head_top_global() -> Vector2:
	return _face.to_global(Vector2(128.0, 70.0))


func mouth_global() -> Vector2:
	return _face.to_global(Vector2(128.0, data.mouth_y))


func center_global() -> Vector2:
	return _rig.to_global((CENTER - FEET) * size / CANVAS)


# --- Tepkiler ---

func watch(point: Vector2) -> void:
	_watching = true
	_watch_point = point


func unwatch() -> void:
	_watching = false


## Doğru seçim ya da biten adım: kısa sevinç (mutlu gözler, zıplama)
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


## Ürün pişerken: dudaklarını yalar
func lick() -> void:
	_lick_until = _time + 0.9


## Ürün yaklaşıyor: ağzını kocaman açar
func open_mouth() -> void:
	_mouth_until = _time + 0.25


## Bir ısırık: ağız kapanır, yanaklar şişip iner
func chew() -> void:
	_mouth_until = 0.0
	_chew_until = _time + 0.45
	var tween := create_tween()
	tween.tween_property(_face, "cheek_puff", 1.0, 0.1)
	tween.tween_property(_face, "cheek_puff", 0.3, 0.12)
	tween.tween_property(_face, "cheek_puff", 0.8, 0.1)
	tween.tween_property(_face, "cheek_puff", 0.0, 0.2)


## Ürünü yedi: mutlu yüz, keyifle sallanır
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


# Soldan (kapıdan) zıplayarak tezgaha gelir
func appear(delay: float) -> void:
	slide_x = -size * 1.4
	hop_y = 0.0
	modulate.a = 0.0
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_property(self, "modulate:a", 1.0, 0.12)
	tween.parallel().tween_property(self, "slide_x", 0.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_method(func(t: float) -> void: hop_y = -size * 0.18 * absf(sin(t * PI * 2.0)), 0.0, 1.0, 0.7)


# Sola (kapıya) doğru zıplayarak gider
func leave(delay: float) -> void:
	if _move_tween:
		_move_tween.kill()
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_property(self, "slide_x", -size * 1.5, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.parallel().tween_method(func(t: float) -> void: hop_y = -size * 0.18 * absf(sin(t * PI * 2.0)), 0.0, 1.0, 0.7)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.3).set_delay(0.4)
	tween.tween_callback(queue_free)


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
	var tongue_t := 0.0
	var eyes := 1.0
	if _time < _lick_until:
		tongue_t = 1.0
		smile_t = 0.8
		eyes = 1.15
	if _time < _no_until:
		smile_t = 0.6
		blink_t = 0.6
	if _time < _mouth_until:
		open_t = 0.9
		blink_t = 0.0
		eyes = 1.2
	if _time < _chew_until:
		blink_t = 1.0
		smile_t = 0.3
		open_t = 0.0
	if _time < _cheer_until:
		happy_t = 1.0
		smile_t = 1.0
		open_t = 0.35
		blush_t = 1.0
	_face.sad = lerpf(_face.sad, 0.0, k)
	_face.smile = lerpf(_face.smile, smile_t, k)
	_face.mouth_open = lerpf(_face.mouth_open, open_t, k)
	_face.tongue = lerpf(_face.tongue, tongue_t, k)
	_face.happy_eyes = happy_t
	_face.blush = lerpf(_face.blush, blush_t, k)
	_face.eye_scale = lerpf(_face.eye_scale, eyes, k)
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


# Gözlerin bakacağı yön: parmak / ürün varsa ona, yoksa yavaşça etrafa
func _look_target() -> Vector2:
	if _watching:
		var eyes := _face.to_global(Vector2(128.0, data.eye_y))
		return ((_watch_point - eyes) / (size * 0.9 * global_scale.x)).limit_length(1.0)
	return Vector2(0.4 + sin(_time * 0.45) * 0.3, 0.3 + sin(_time * 0.31) * 0.2)
