extends Node2D
# Hayvan (Animal; Hayvan Spor Şenliği hayvan.gd'nin uyarlaması): düğümün merkezi ayakların yere değdiği nokta;
# parçalar gövde, boyundan dönen kafa ve kafanın üstünde kodla çizilen yüz. Gövde önden çizilir.
# Tepkiler: sevinir (cheer), dans eder (dance), el sallar gibi sallanır (wave), nazikçe başını sallar (shake_head),
# zıplayarak yürür (walk_to), belirir / kaybolur (come_out / enter). Eşyasını kaybeden sahibi üzgündür (sad); eşyası
# geri gelince mutlu olur (set_happy). Yakalanan (eşyayı izinsiz ödünç alan) hayvan utanır (ashamed: kızaran yanaklar,
# ter damlası, aşağı bakan gözler, öne eğik kafa, küçülür gibi). Eşya göğsünün önünde tutulur (hold). Şüphelinin aksesuarı kafa tuvalinde
# (set_accessory; aksesuar.gd), yanlış seçimde parlar (glow_accessory).

const Face := preload("res://oyunlar/hayvan_dedektifi/hayvan_yuzu.gd")
const Acc := preload("res://oyunlar/hayvan_dedektifi/aksesuar.gd")

const CANVAS := 256.0
const FEET := Vector2(128, 246)       # tuvalde ayakların yere değdiği nokta
const NECK := Vector2(128, 192)       # kafanın döndüğü nokta
const CENTER := Vector2(128, 150)     # dokunma alanının merkezi
const CHEST := Vector2(128, 214)      # tutulan eşyanın yeri (kafanın hemen altı)

var data: DetectiveAnimalData
var size: float = 300.0               # 256'lık tuvalin ekrandaki boyu (kurulurken)
var happy: bool = false               # eşyasına kavuştu: mutlu, keyifle sallanır
## Eşyasını kaybetti: üzgün kaşlar, asık ağız
var sad: bool = false
## Yakalandı: utanır (sahibi affedince set_happy ile geçer)
var ashamed: bool = false

var _rig: Node2D
var _body: Node2D
var _head: Node2D
var _face: Face
var _head_canvas: Node2D
var accessory: Acc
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


func setup(animal: DetectiveAnimalData, animal_size: float) -> void:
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
	_head_canvas = _canvas_layer(animal.head_texture, -NECK * s, s)
	_head.add_child(_head_canvas)
	_face = Face.new()
	_face.setup(animal)
	_head_canvas.add_child(_face)


## Aksesuarı takar (aksesuar.gd sözlüğü {kind, color}); boş sözlük çıkarır
func set_accessory(acc: Dictionary) -> void:
	if accessory == null:
		accessory = Acc.new()
		_head_canvas.add_child(accessory)
	accessory.setup(data, acc)


## Aksesuar kısa süre parlar (yanlış seçimde ipucunun hayvandaki yeri)
func glow_accessory() -> void:
	if accessory == null:
		return
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void:
		accessory.glow = v
		accessory.queue_redraw(), 1.0, 0.0, 1.6)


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


func chest_global() -> Vector2:
	return _rig.to_global((CHEST - FEET) * size / CANVAS)


## Dokunma alanı (ekranda): gövde ve kafa
func contains(point: Vector2) -> bool:
	var s := size * global_scale.x / CANVAS
	var c := center_global()
	return absf(point.x - c.x) < 100.0 * s and point.y > c.y - 110.0 * s and point.y < global_position.y + 10.0 * s


## Eşyayı göğsünün önünde tutar: rig'in çocuğu olur (hayvanla birlikte sallanır), kafanın önünde
func hold(node: Node2D) -> void:
	if node.get_parent():
		node.get_parent().remove_child(node)
	_rig.add_child(node)
	node.position = (CHEST - FEET) * size / CANVAS + Vector2(0, size * 0.04)
	node.rotation = 0.0


# --- Tepkiler ---

func watch(point: Vector2) -> void:
	_watching = true
	_watch_point = point


func unwatch() -> void:
	_watching = false


## Kısa sevinç (mutlu gözler, zıplama)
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


## Eşyasına kavuştu: mutlu yüz, keyifle sallanır
func set_happy() -> void:
	happy = true
	sad = false
	ashamed = false


## El sallar gibi gülümseyerek sağa sola sallanır (elenen hayvan banka oturmadan önce)
func wave() -> void:
	_cheer_until = _time + 0.9
	if _move_tween:
		_move_tween.kill()
	_move_tween = create_tween()
	for k in 4:
		_move_tween.tween_property(self, "dance_rot", 0.13 * (1.0 if k % 2 == 0 else -1.0), 0.14).set_trans(Tween.TRANS_SINE)
	_move_tween.tween_property(self, "dance_rot", 0.0, 0.14)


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


## Zıplayarak (yerel konumda) bir noktaya gider; boyu da değişebilir (öne adım, banka oturma)
func walk_to(target: Vector2, time: float, target_scale: float = -1.0) -> Tween:
	if _move_tween:
		_move_tween.kill()
	var hops := maxi(int(time / 0.3), 1)
	var tween := create_tween()
	tween.tween_property(self, "position", target, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if target_scale > 0.0:
		tween.parallel().tween_property(self, "scale", Vector2.ONE * target_scale, time).set_trans(Tween.TRANS_SINE)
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
	var sad_t := 0.0
	var happy_t := 1.0 if happy and fmod(_time, 3.2) < 1.1 else 0.0
	var blush_t := 1.0 if happy else 0.3
	var open_t := 0.0
	var blink_t := blink_amount
	if sad:
		smile_t = 0.0
		sad_t = 1.0
		blush_t = 0.1
	if ashamed:
		smile_t = 0.15
		sad_t = 0.75
		blush_t = 1.0
	if _time < _no_until:
		smile_t = 0.6
		sad_t = 0.0
		blink_t = 0.6
	if _time < _cheer_until:
		happy_t = 1.0
		smile_t = 1.0
		sad_t = 0.0
		open_t = 0.35
		blush_t = 1.0
	_face.sad = lerpf(_face.sad, sad_t, k)
	_face.smile = lerpf(_face.smile, smile_t, k)
	_face.mouth_open = lerpf(_face.mouth_open, open_t, k)
	_face.tongue = lerpf(_face.tongue, 0.0, k)
	_face.happy_eyes = happy_t
	_face.eye_scale = lerpf(_face.eye_scale, 1.0, k)
	_face.blush = lerpf(_face.blush, blush_t, k)
	_face.shame = lerpf(_face.shame, 1.0 if ashamed and _time >= _cheer_until else 0.0, k)
	_face.blink = lerpf(_face.blink, blink_t, 1.0 - exp(-25.0 * delta))
	_face.look = _face.look.lerp(_look_target(), 1.0 - exp(-8.0 * delta))
	_face.queue_redraw()

	# Beden: nefes; mutluyken keyifle sallanma
	var breathe := 1.0 + 0.012 * sin(_time * 2.4)
	var sway := sin(_time * 2.2) * 0.05 if happy else 0.0
	_body.scale = Vector2(2.0 - breathe, breathe)
	var shy := _face.shame
	if shy > 0.01:
		# Utanınca hafifçe büzülür ve kafası yana eğik, yavaşça kıpırdanır
		breathe -= 0.03 * shy
		sway += sin(_time * 3.0) * 0.03 * shy
	_body.scale = Vector2(2.0 - breathe, breathe)
	_rig.rotation = sway + dance_rot
	_rig.position = Vector2(slide_x, hop_y + size * 0.02 * shy)
	_head.rotation = shake_rot + (sin(_time * 1.3) * 0.04 if sad else 0.0) + 0.12 * shy


# Gözlerin bakacağı yön: izlediği nokta varsa ona, üzgünse aşağı, yoksa yavaşça etrafa
func _look_target() -> Vector2:
	if _watching:
		var eyes := _face.to_global(Vector2(128.0, data.eye_y))
		return ((_watch_point - eyes) / (size * 0.9 * global_scale.x)).limit_length(1.0)
	if ashamed:
		return Vector2(0.55 + sin(_time * 0.7) * 0.15, 0.9)
	if sad:
		return Vector2(sin(_time * 0.4) * 0.3, 0.6)
	return Vector2(sin(_time * 0.45) * 0.4, 0.3 + sin(_time * 0.31) * 0.2)
