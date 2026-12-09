extends Node2D
# Sporcu hayvan (Animal; Hayvan Postacısı hayvan.gd'nin uyarlaması): düğümün merkezi ayakların yere değdiği nokta;
# parçalar gövde, boyundan dönen kafa ve kafanın üstünde kodla çizilen yüz. Gövde önden çizilir; koşarken zıplayarak
# sallanır ve öne eğilir (run_amount; her adımda stepped sinyali), havada air_lean ile eğilir, heyecanlı yüz yapar
# (eager). Tepkiler: sevinir (cheer), dans eder (dance), nazikçe başını sallar (shake_head), zıplayarak yürür
# (walk_to), belirir / kaybolur (come_out / enter). Forma: set_kit (gövdede atlet, kafada aksesuar; forma.gd).

const Face := preload("res://oyunlar/spor_senligi/hayvan_yuzu.gd")
const Kit := preload("res://oyunlar/spor_senligi/forma.gd")

const CANVAS := 256.0
const FEET := Vector2(128, 246)       # tuvalde ayakların yere değdiği nokta
const NECK := Vector2(128, 192)       # kafanın döndüğü nokta
const CENTER := Vector2(128, 150)     # dokunma alanının merkezi
const OUT := Color("3b2f6b")
const CHEST := Vector2(128, 214)     # madalyanın asıldığı göğüs noktası (kafanın hemen altı)

## Koşarken her ayak yere değdiğinde (ayak sesi, toz)
signal stepped

var data: SportAnimalData
var size: float = 300.0               # 256'lık tuvalin ekrandaki boyu (kurulurken)
var happy: bool = false               # mektubunu aldı: mutlu, keyifle sallanır

var _rig: Node2D
var _body: Node2D
var _head: Node2D
var _face: Face
var _body_kit: Kit                     # gövdedeki atlet (set_kit)
var _body_canvas: Node2D               # gövdenin tuval katmanı (add_body_overlay)
var _head_kit: Kit                     # kafadaki aksesuar
var _time: float = 0.0
var _watching: bool = false
var _watch_point: Vector2
var _next_blink: float = 0.0
var _cheer_until: float = 0.0
var _no_until: float = 0.0
var _stride: float = 0.0              # koşu adımının evresi (0..1 bir adım)

# Tween ile değişen canlandırma değerleri (_process bunları parçalara uygular)
var hop_y: float = 0.0
var slide_x: float = 0.0
var dance_rot: float = 0.0
var shake_rot: float = 0.0
var blink_amount: float = 0.0
## 0..1 koşu hızı (dal her karede verir): zıplayarak sallanma ve öne eğilme
var run_amount: float = 0.0
## Havada öne eğilme (radyan; dal verir)
var air_lean: float = 0.0
## Heyecanlı yüz: kocaman gözler, açık ağız (koşu ve atlayış)
var eager: bool = false

var _move_tween: Tween
var _shake_tween: Tween


func setup(animal: SportAnimalData, animal_size: float) -> void:
	data = animal
	size = animal_size
	_time = randf() * 10.0
	_next_blink = _time + randf_range(1.0, 3.0)
	var s := size / CANVAS
	_rig = Node2D.new()
	add_child(_rig)
	_body = Node2D.new()
	_rig.add_child(_body)
	_body_canvas = _canvas_layer(animal.body_texture, -FEET * s, s)
	_body.add_child(_body_canvas)
	_body_kit = Kit.new()
	_body_kit.visible = false
	_body_canvas.add_child(_body_kit)
	_head = Node2D.new()
	_head.position = (NECK - FEET) * s
	_rig.add_child(_head)
	var head_canvas := _canvas_layer(animal.head_texture, -NECK * s, s)
	_head.add_child(head_canvas)
	_face = Face.new()
	_face.setup(animal)
	head_canvas.add_child(_face)
	_head_kit = Kit.new()
	_head_kit.visible = false
	head_canvas.add_child(_head_kit)


## Gövdenin önüne (formanın da önüne, kafanın arkasına) 256'lık tuvalde çizen bir katman ekler (ör. çuval)
func add_body_overlay(node: Node2D) -> void:
	_body_canvas.add_child(node)


## Formayı giydirir (forma.gd sözlüğü); boş sözlük formayı çıkarır
func set_kit(kit: Dictionary) -> void:
	_body_kit.visible = not kit.is_empty()
	_head_kit.visible = not kit.is_empty()
	if not kit.is_empty():
		_body_kit.setup(data, kit, "body")
		_head_kit.setup(data, kit, "head")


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


func center_global() -> Vector2:
	return _rig.to_global((CENTER - FEET) * size / CANVAS)


## Madalyanın asıldığı göğüs noktası (ekranda)
func chest_global() -> Vector2:
	return _rig.to_global((CHEST - FEET) * size / CANVAS)


## Madalya göğse takılır: rig'in çocuğu olur (sporcuyla birlikte sallanır), kafanın arkasında kalır (kurdelesi boyna
## gider gibi görünür)
func attach(node: Node2D) -> void:
	_rig.add_child(node)
	_rig.move_child(node, _head.get_index())
	node.z_index = 0
	node.position = (CHEST - FEET) * size / CANVAS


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


## Madalyasını aldı: mutlu yüz, keyifle sallanır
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


## Zıplayarak (yerel konumda) x'e gider
func walk_to(x: float, time: float) -> Tween:
	if _move_tween:
		_move_tween.kill()
	var hops := maxi(int(time / 0.3), 1)
	var tween := create_tween()
	tween.tween_property(self, "position:x", x, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_method(func(t: float) -> void: hop_y = -size * 0.12 * absf(sin(t * PI * hops)), 0.0, 1.0, time)
	return tween


## Belirir: küçükten büyür
func come_out(time: float) -> Tween:
	var target := scale
	scale = target * 0.55
	modulate.a = 0.0
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", target, time)
	tween.parallel().tween_property(self, "modulate:a", 1.0, time * 0.5)
	return tween


## Kaybolur: küçülür ve solar
func enter(time: float) -> Tween:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "scale", scale * 0.55, time).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(self, "modulate:a", 0.0, time).set_ease(Tween.EASE_IN)
	return tween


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
	if eager:
		smile_t = 0.8
		open_t = 0.45
		blush_t = 0.8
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
	_face.eye_scale = lerpf(_face.eye_scale, 1.18 if eager else 1.0, k)
	_face.blush = lerpf(_face.blush, blush_t, k)
	_face.blink = lerpf(_face.blink, blink_t, 1.0 - exp(-25.0 * delta))
	_face.look = _face.look.lerp(_look_target(), 1.0 - exp(-8.0 * delta))
	_face.queue_redraw()

	# Beden: nefes; mutluyken keyifle sallanma; koşarken zıplayarak sallanma ve öne eğilme
	var breathe := 1.0 + 0.012 * sin(_time * 2.4)
	var sway := sin(_time * 2.2) * 0.05 if happy else 0.0
	var bob := 0.0
	if run_amount > 0.01:
		var before := _stride
		_stride += delta * lerpf(2.6, 5.2, run_amount)
		if floorf(_stride) != floorf(before):
			stepped.emit()
		var phase := fmod(_stride, 1.0)
		bob = -size * lerpf(0.05, 0.09, run_amount) * sin(phase * PI)
		sway += sin(_stride * PI) * 0.07 * run_amount
		breathe = 1.0 + 0.05 * cos(phase * TAU)
	_body.scale = Vector2(2.0 - breathe, breathe)
	_rig.rotation = sway + dance_rot + air_lean + 0.12 * run_amount
	_rig.position = Vector2(slide_x, hop_y + bob)
	_head.rotation = shake_rot


# Gözlerin bakacağı yön: izlediği nokta varsa ona (madalya), koşarken ileri, yoksa yavaşça etrafa
func _look_target() -> Vector2:
	if _watching:
		var eyes := _face.to_global(Vector2(128.0, data.eye_y))
		return ((_watch_point - eyes) / (size * 0.9 * global_scale.x)).limit_length(1.0)
	if eager:
		return Vector2(0.9, 0.1)
	return Vector2(0.4 + sin(_time * 0.45) * 0.3, 0.3 + sin(_time * 0.31) * 0.2)
