extends Node2D
# Kuaförün müşterisi (Customer; Tamirhane musteri.gd'nin uyarlaması): düğümün merkezi ayakların oturağa değdiği nokta;
# parçalar gövde, gövdeyi örten kuaför önlüğü (Cape), boyundan dönen kafa, kafanın üstünde kodla çizilen yüz ve saç
# (sac.gd; kafayla birlikte sallanır). Kapıdan zıplayarak koltuğa gelir (walk_in), oturunca önlük takılır (put_cape);
# iş boyunca gülümser, gözleri parmağı ve aleti izler; biten adımda sevinir (cheer), yanlış seçimde nazikçe başını
# sallar (shake_head); tırnak hizmetinde önlüğün önünde patisini uzatır (show_paw; tırnaklar ojeyle boyanır:
# paint_nail); aynaya bakınca mutlu dans eder (set_happy, dance), önlüğü çıkar, zıplayarak gider (walk_out).

const Face := preload("res://oyunlar/hayvan_kuaforu/musteri_yuzu.gd")
const Hair := preload("res://oyunlar/hayvan_kuaforu/sac.gd")
const Settings := preload("res://oyunlar/hayvan_kuaforu/ayarlar.gd")

const CANVAS := 256.0
const FEET := Vector2(128, 246)       # tuvalde ayakların yere değdiği nokta
const NECK := Vector2(128, 192)       # kafanın döndüğü nokta
const CENTER := Vector2(128, 150)     # dokunma alanının merkezi

var data: SalonAnimalData
var hair: Hair
var size: float = 300.0               # 256'lık tuvalin ekrandaki boyu (kurulurken)
var happy: bool = false               # aynaya baktı: mutlu, keyifle sallanır

var _rig: Node2D
var _body: Node2D
var _head: Node2D
var _face: Face
var _cape: Cape
var _paw: Paw
var _time: float = 0.0
var _watching: bool = false
var _watch_point: Vector2
var _next_blink: float = 0.0
var _cheer_until: float = 0.0
var _no_until: float = 0.0

# Tween ile değişen canlandırma değerleri (_process bunları parçalara uygular)
var hop_y: float = 0.0
var slide_x: float = 0.0
var ground_y: float = 0.0            # yürürken oturağın altında (yerde)
var dance_rot: float = 0.0
var shake_rot: float = 0.0
var blink_amount: float = 0.0
var shrink: float = 1.0

var _move_tween: Tween
var _shake_tween: Tween


func setup(animal: SalonAnimalData, animal_size: float, hair_state: Dictionary) -> void:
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
	hair = Hair.new()
	head_canvas.add_child(hair)
	hair.setup(String(animal.id), hair_state)
	# Önlük gövdenin üstünde, kafanın altında
	_cape = Cape.new()
	_cape.position = -FEET * s
	_cape.scale = Vector2.ONE * s
	_cape.amount = 0.0
	_rig.add_child(_cape)
	_rig.move_child(_cape, 1)
	# Pati önlüğün önünde (tırnak hizmeti)
	_paw = Paw.new()
	_paw.position = -FEET * s
	_paw.scale = Vector2.ONE * s
	_paw.fur = Settings.PAW_COLORS.get(String(animal.id), Color.WHITE)
	_rig.add_child(_paw)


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


## Kafanın ortası (ekranda)
func head_global() -> Vector2:
	return hair.to_global(hair.center)


## Ekrandaki noktanın kafa tuvalindeki yeri (saç sorguları için)
func to_hair(point: Vector2) -> Vector2:
	return hair.to_local(point)


## Kafa tuvalindeki noktanın ekrandaki yeri
func from_hair(point: Vector2) -> Vector2:
	return hair.to_global(point)


## Kafa tuvalinin bir biriminin ekrandaki boyu
func hair_scale() -> float:
	return hair.get_global_transform().get_scale().x


func center_global() -> Vector2:
	return _rig.to_global((CENTER - FEET) * size / CANVAS)


## Tırnak hizmeti: pati count tırnakla önlüğün önünde açılır (count 0: kapanır)
func show_paw(count: int) -> void:
	_paw.set_nails(count)
	var tween := create_tween()
	tween.tween_property(_paw, "amount", 1.0 if count > 0 else 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func nail_count() -> int:
	return _paw.painted.size()


## i. tırnağın ekrandaki yeri
func nail_global(i: int) -> Vector2:
	return _paw.to_global(_paw.nail_position(i))


func nail_painted(i: int) -> bool:
	return _paw.painted[i].a > 0.0


## Noktaya en yakın boyanmamış tırnak (reach piksel içinde); yoksa -1
func nail_near(point: Vector2, reach: float) -> int:
	var best := -1
	var best_d := reach
	for i in nail_count():
		var d := point.distance_to(nail_global(i))
		if not nail_painted(i) and d <= best_d:
			best = i
			best_d = d
	return best


## Patinin üstünde mi (yanlış oje için; cömert)
func on_paw(point: Vector2) -> bool:
	return _paw.amount > 0.5 and point.distance_to(_paw.to_global(Paw.PAD)) <= size * 0.28


func first_unpainted() -> int:
	for i in nail_count():
		if not nail_painted(i):
			return i
	return -1


func paint_nail(i: int, color: Color) -> void:
	_paw.painted[i] = color
	_paw.pop(i)


## Nokta müşterinin üstünde mi (cömert daire)
func contains(point: Vector2) -> bool:
	return point.distance_to(center_global()) <= size * 0.42 * global_scale.x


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


## Aracı tamir oldu: mutlu yüz, keyifle sallanır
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


## Kapıdan (door: ekrandaki nokta) yerde zıplaya zıplaya koltuğun önüne gelir, sonra koltuğa zıplar (düğümün yeri
## oturak; ground: oturağın yerden yüksekliği, yürürken ayaklar yerde)
func walk_in(door: Vector2, time: float, ground: float) -> void:
	slide_x = to_local(door).x
	ground_y = ground
	hop_y = 0.0
	var tween := create_tween()
	tween.tween_property(self, "slide_x", 0.0, time * 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_method(func(t: float) -> void: hop_y = -size * 0.1 * absf(sin(t * PI * 3.0)), 0.0, 1.0, time * 0.75)
	tween.tween_property(self, "ground_y", 0.0, time * 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Koltuktan yere zıplar, zıplaya zıplaya exit noktasına gider; varınca done çağrılır, sonra düğüm silinir
func walk_out(exit: Vector2, time: float, ground: float, done: Callable) -> void:
	if _move_tween:
		_move_tween.kill()
	var tween := create_tween()
	tween.tween_property(self, "ground_y", ground, time * 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "slide_x", to_local(exit).x, time * 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.parallel().tween_method(func(t: float) -> void: hop_y = -size * 0.1 * absf(sin(t * PI * 3.0)), 0.0, 1.0, time * 0.75)
	tween.tween_callback(done)
	tween.tween_callback(queue_free)


## Kuaför önlüğü takılır (pof diye açılır) ya da çıkarılır
func put_cape(on: bool) -> void:
	if not on and _paw.amount > 0.0:
		create_tween().tween_property(_paw, "amount", 0.0, 0.25)
	var tween := create_tween()
	tween.tween_property(_cape, "amount", 1.0 if on else 0.0, 0.3).set_trans(Tween.TRANS_BACK if on else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if on else Tween.EASE_IN)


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
	_face.tongue = 0.0
	_face.happy_eyes = happy_t
	_face.blush = lerpf(_face.blush, blush_t, k)
	_face.eye_scale = lerpf(_face.eye_scale, 1.0, k)
	_face.blink = lerpf(_face.blink, blink_t, 1.0 - exp(-25.0 * delta))
	_face.look = _face.look.lerp(_look_target(), 1.0 - exp(-8.0 * delta))
	_face.queue_redraw()

	# Beden: nefes; mutluyken keyifle sallanma
	var breathe := 1.0 + 0.012 * sin(_time * 2.4)
	_body.scale = Vector2(1.0, breathe)
	var sway := sin(_time * 2.2) * 0.05 if happy else 0.0
	_rig.rotation = sway + dance_rot
	_rig.position = Vector2(slide_x, hop_y + ground_y)
	_rig.scale = Vector2.ONE * shrink
	_head.rotation = shake_rot


# Gözlerin bakacağı yön: parmak / araç varsa ona, yoksa yavaşça etrafa
func _look_target() -> Vector2:
	if _watching:
		var eyes := _face.to_global(Vector2(128.0, data.eye_y))
		return ((_watch_point - eyes) / (size * 0.9 * global_scale.x)).limit_length(1.0)
	return Vector2(0.4 + sin(_time * 0.45) * 0.3, 0.3 + sin(_time * 0.31) * 0.2)


# Kuaför önlüğü: boyundan yere doğru açılan çan biçimli pembe örtü, beyaz yaka ve yıldız benekler (tuval biriminde)
class Cape extends Node2D:
	const OUT := Color("3b2f6b")
	const CLOTH := Color("ff9fc4")
	const CLOTH_DARK := Color("e86a9a")
	## 0: yok, 1: tam açık
	var amount: float = 1.0:
		set(value):
			amount = value
			queue_redraw()

	func _draw() -> void:
		if amount <= 0.01:
			return
		var neck := Vector2(128, 186)
		draw_set_transform(neck, 0.0, Vector2(amount, amount))
		var bell := PackedVector2Array()
		for k in 21:
			var t := k / 20.0
			var x := lerpf(-92.0, 92.0, t)
			bell.append(Vector2(x, 62.0 + 4.0 * sin(t * PI * 6.0)))
		bell.append(Vector2(30, -4))
		bell.append(Vector2(-30, -4))
		var outline := Geometry2D.offset_polygon(bell, 5.0)
		if not outline.is_empty():
			draw_colored_polygon(outline[0], OUT)
		draw_colored_polygon(bell, CLOTH)
		var shade := PackedVector2Array([Vector2(40, 0), Vector2(92, 62), Vector2(56, 64), Vector2(20, 4)])
		draw_colored_polygon(shade, Color(CLOTH_DARK, 0.5))
		for p in [Vector2(-50, 36), Vector2(-14, 46), Vector2(26, 30), Vector2(58, 48), Vector2(-30, 18)]:
			Cizim.daire(self, p, 5.0, Color(1, 1, 1, 0.85))
		# Yaka: beyaz, boyun çevresinde
		Cizim.daire(self, Vector2(0, -2), 30.0, OUT)
		Cizim.daire(self, Vector2(0, -2), 25.0, Color.WHITE)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# Pati: önlüğün önünde yukarı uzatılmış yuvarlak pati; üstte yay gibi dizilmiş parmaklar, her parmağın ucunda tırnak
# (boyanınca ojenin renginde, parlak). Tuval biriminde.
class Paw extends Node2D:
	const OUT := Color("3b2f6b")
	const NAIL := Color("fff4ea")
	const PAD := Vector2(146, 228)
	var fur: Color = Color.WHITE
	## Tırnakların rengi (a 0: boyanmamış)
	var painted: Array[Color] = []
	var _pop: Array[float] = []
	## 0: yok, 1: tam açık
	var amount: float = 0.0:
		set(value):
			amount = value
			visible = amount > 0.01
			queue_redraw()

	func set_nails(count: int) -> void:
		painted.clear()
		_pop.clear()
		for i in count:
			painted.append(Color(0, 0, 0, 0))
			_pop.append(0.0)
		queue_redraw()

	func pop(i: int) -> void:
		_pop[i] = 1.0

	# i. parmağın ucu (pati ortasının üstünde yay)
	func _toe(i: int) -> Vector2:
		var n := painted.size()
		var a := deg_to_rad(lerpf(-150.0, -30.0, (i + 0.5) / n)) if n > 0 else 0.0
		return PAD + Vector2(cos(a) * 33.0, sin(a) * 24.0 - 4.0)

	func nail_position(i: int) -> Vector2:
		var dir := (_toe(i) - PAD).normalized()
		return PAD + (_toe(i) - PAD) * amount + dir * 11.0 * amount

	func _process(delta: float) -> void:
		var busy := false
		for i in _pop.size():
			if _pop[i] > 0.0:
				_pop[i] = move_toward(_pop[i], 0.0, delta * 3.0)
				busy = true
		if busy:
			queue_redraw()

	func _draw() -> void:
		if amount <= 0.01:
			return
		var r := 6.0 * amount
		# Parmaklar, pati, pembe yastık; tırnaklar en üstte (parmak uçlarından dışarı)
		for i in painted.size():
			var toe := PAD + (_toe(i) - PAD) * amount
			Cizim.daire(self, toe, 10.5 * amount + 3.5, OUT)
			Cizim.daire(self, toe, 10.5 * amount, fur)
		_ellipse(PAD, Vector2(36.0, 25.0) * amount, 0.0, OUT, 3.5)
		_ellipse(PAD, Vector2(36.0, 25.0) * amount, 0.0, fur, 0.0)
		_ellipse(PAD + Vector2(0, 5) * amount, Vector2(16.0, 11.0) * amount, 0.0, Color("ff9fc4"), 0.0)
		for i in painted.size():
			var dir := (_toe(i) - PAD).normalized()
			var nail := nail_position(i)
			var nr := r * (1.0 + 0.35 * _pop[i])
			var c: Color = painted[i] if painted[i].a > 0.0 else NAIL
			_ellipse(nail, Vector2(nr * 0.9, nr * 1.1), dir.angle() + PI / 2.0, OUT, 3.5)
			_ellipse(nail, Vector2(nr * 0.9, nr * 1.1), dir.angle() + PI / 2.0, c, 0.0)
			if painted[i].a > 0.0:
				Cizim.daire(self, nail + Vector2(-nr * 0.3, -nr * 0.35), nr * 0.25, Color(1, 1, 1, 0.8))

	func _ellipse(at: Vector2, radii: Vector2, rot: float, color: Color, outline: float) -> void:
		var pts := PackedVector2Array()
		for k in 24:
			var t := k / 24.0 * TAU
			pts.append(at + Vector2(cos(t) * (radii.x + outline), sin(t) * (radii.y + outline)).rotated(rot))
		draw_colored_polygon(pts, color)
