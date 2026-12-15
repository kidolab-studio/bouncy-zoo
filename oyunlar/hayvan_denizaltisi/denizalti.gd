extends Node2D
# Denizaltı (Submarine): yuvarlak gövdeli, turuncu-turkuaz, kuleli, pervaneli sade araç (kodla çizilir; boyu unit).
# Düğümün yeri gövdenin ortası. Önündeki büyük lombozda kaptan görünür (set_captain; lomboz kaptanı kırpar). Kulenin
# üstünde kapak (hatch_global; binişte açılır). Altında katlanır kıskaç kolu (reach: uzanır, tutar, geri katlanır),
# arkasında küçük sepet (carrying: içinde ağ; basket_colors: içindeki çöplerin renkleri; fetch: kıskaç bir şeyi alıp sepete
# koyar). Sürüş: steering açıkken target'a doğru ivmelenir (en çok Settings.MAX_SPEED, yaklaşınca yavaşlar), bounds
# dışına ve kayaların (obstacles) içine girmez (değince yumuşakça seker: bumped). Gittiği yöne döner (facing), hızla
# hafif eğilir, durunca suda salınır. Takılı alet (tool): "makas" kolun ucunu makasa çevirir, "kiskac" kıskaç (alet
# yoksa da kıskaç), "fener" burna büyük bir fener takar; lantern_on iken burundan beam_dir yönünde ışık konisi çıkar
# (in_beam: bir nokta ışıkta mı).

signal bumped

const Settings := preload("res://oyunlar/hayvan_denizaltisi/ayarlar.gd")
const Animal := preload("res://oyunlar/hayvan_denizaltisi/hayvan.gd")

const OUT := Color("3b2f6b")
const BODY := Color("ff9f40")
const BODY_LIGHT := Color("ffc27a")
const BODY_DARK := Color("e07a24")
const STRIPE := Color("2ec4b6")
const STRIPE_DARK := Color("1f978c")
const METAL := Color("c9c3d6")
const GLASS := Color("bfefff")

var unit: float = 300.0
var steering: bool = false
var target: Vector2                     # sürüşün hedefi (üst düğümün koordinatında)
var bounds: Rect2 = Rect2(-1e6, -1e6, 2e6, 2e6)
var velocity: Vector2 = Vector2.ZERO
var facing: float = 1.0                 # 1 sağa, -1 sola
var floating: bool = true               # yüzeyde / durgun: hafif salınım
var hatch_open: float = 0.0             # kapak 0 kapalı .. 1 açık
var carrying: bool = false              # sepette ağ var
var basket_colors: Array[Color] = []         # sepetteki çöplerin renkleri
var tool: String = ""                   # takılı alet ("" yok)
var lantern_on: bool = false
var beam_dir: Vector2 = Vector2.RIGHT   # fener ışığının yönü (birim)
var obstacles: Array = []               # [merkez, yarıçaplar (Vector2)]: elips kayalar (üst düğümün koordinatında)
var drift: Vector2 = Vector2.ZERO       # akıntının itişi (px/sn; sürüşe eklenir)

var arm_target: Vector2                 # kıskacın uzandığı yer (ekranda)
var arm_t: float = 0.0                  # 0 katlı .. 1 hedefte
var claw: float = 1.0                   # 1 açık .. 0 kapalı

var _rig: Node2D
var _beam: Node2D
var _arm: Node2D
var _body: Node2D
var _porthole: Node2D
var _glass: Node2D
var _captain: Animal
var _flip: float = 1.0
var _time: float = 0.0
var _spin: float = 0.0
var _bump_cooldown: float = 0.0
var _arm_tween: Tween


func _ready() -> void:
	_beam = Node2D.new()
	_beam.draw.connect(_draw_beam)
	add_child(_beam)
	_rig = Node2D.new()
	add_child(_rig)
	_arm = Node2D.new()
	_arm.draw.connect(_draw_arm)
	_rig.add_child(_arm)
	_body = Node2D.new()
	_body.draw.connect(_draw_body)
	_rig.add_child(_body)
	_porthole = Node2D.new()
	_porthole.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_porthole.draw.connect(_draw_porthole)
	_rig.add_child(_porthole)
	_glass = Node2D.new()
	_glass.draw.connect(_draw_glass)
	_rig.add_child(_glass)
	setup(unit)


func setup(length: float) -> void:
	unit = length
	if _porthole == null:
		return
	_porthole.position = Vector2(0.17, -0.02) * unit
	_porthole.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW     # kaptan camın dışına taşmaz
	_glass.position = _porthole.position
	if is_instance_valid(_captain):
		set_captain(_captain.data.id)


## Lombozda görünen kaptan ("" boş)
func set_captain(id: String) -> void:
	if is_instance_valid(_captain):
		_captain.queue_free()
		_captain = null
	if id == "":
		return
	var r := unit * 0.13
	_captain = Animal.new()
	_captain.setup(Settings.animal(id), r * 2.5)
	_captain.position = Vector2(0.0, r * 2.5 * 0.5)
	_captain.set_happy()
	_porthole.add_child(_captain)


func captain() -> Animal:
	return _captain


func hatch_global() -> Vector2:
	return _rig.to_global(Vector2(-0.03, -0.37) * unit)


func porthole_global() -> Vector2:
	return _porthole.global_position


## Kıskacın katlıyken ucu (dünyada)
func claw_rest_global() -> Vector2:
	return _rig.to_global(_arm_base() + Vector2(0.14, 0.05) * unit)


func contains(point: Vector2) -> bool:
	var local := to_local(point)
	return absf(local.x) <= unit * 0.5 and local.y >= -unit * 0.4 and local.y <= unit * 0.24


## Kıskaç point'e (ekranda) uzanır, varınca kapanır ve at_target çağrılır, sonra geri katlanır; bitince done
func reach(point: Vector2, at_target: Callable = Callable(), done: Callable = Callable()) -> void:
	arm_target = point
	if _arm_tween:
		_arm_tween.kill()
	_arm_tween = create_tween()
	_arm_tween.tween_property(self, "claw", 1.0, 0.08)
	_arm_tween.tween_property(self, "arm_t", 1.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_arm_tween.tween_property(self, "claw", 0.0, 0.1)
	if at_target.is_valid():
		_arm_tween.tween_callback(at_target)
	_arm_tween.tween_interval(0.12)
	_arm_tween.tween_property(self, "arm_t", 0.0, 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_arm_tween.tween_property(self, "claw", 1.0, 0.1)
	if done.is_valid():
		_arm_tween.tween_callback(done)


## Kıskaç point'e (ekranda) uzanır, tutar (grabbed), sepete taşır, bırakır (dropped), geri katlanır (done)
func fetch(point: Vector2, grabbed: Callable, dropped: Callable, done: Callable = Callable()) -> void:
	arm_target = point
	if _arm_tween:
		_arm_tween.kill()
	_arm_tween = create_tween()
	_arm_tween.tween_property(self, "claw", 1.0, 0.08)
	_arm_tween.tween_property(self, "arm_t", 1.0, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_arm_tween.tween_property(self, "claw", 0.0, 0.1)
	_arm_tween.tween_callback(grabbed)
	_arm_tween.tween_interval(0.1)
	_arm_tween.tween_method(func(t: float) -> void: arm_target = point.lerp(basket_global(), t), 0.0, 1.0, 0.45) 		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_arm_tween.tween_property(self, "claw", 1.0, 0.1)
	_arm_tween.tween_callback(dropped)
	_arm_tween.tween_interval(0.1)
	_arm_tween.tween_property(self, "arm_t", 0.0, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if done.is_valid():
		_arm_tween.tween_callback(done)


## Sepetin ağzı (ekranda)
func basket_global() -> Vector2:
	return _rig.to_global(Vector2(-0.25, 0.12) * unit)


## Kıskacın ucu (ekranda; kol nerede olursa)
func claw_global() -> Vector2:
	return _rig.to_global(_claw_local())


func _claw_local() -> Vector2:
	var rest := _arm_base() + Vector2(0.14, 0.05) * unit
	return rest.lerp(_rig.to_local(arm_target), arm_t) if arm_t > 0.0 else rest


## Fener ışığının başladığı yer (üst düğümün koordinatında)
func beam_origin() -> Vector2:
	return position + _rig.transform * (Vector2(0.44, -0.06) * unit)


## point (üst düğümün koordinatında) fener ışığının içinde mi (kenarlar biraz pay bırakır)
func in_beam(point: Vector2) -> bool:
	if not lantern_on:
		return false
	var v := point - beam_origin()
	return v.length() <= Settings.BEAM_LENGTH * 0.85 and absf(v.angle_to(beam_dir)) <= Settings.BEAM_HALF * 0.85


func arm_busy() -> bool:
	return _arm_tween != null and _arm_tween.is_running()


func _process(delta: float) -> void:
	_time += delta
	_bump_cooldown = maxf(0.0, _bump_cooldown - delta)
	if steering:
		var to := target - position
		var dist := to.length()
		var speed := Settings.MAX_SPEED * clampf(dist / Settings.SLOW_RADIUS, 0.0, 1.0)
		var want := to.normalized() * speed if dist > 4.0 else Vector2.ZERO
		velocity = velocity.move_toward(want, Settings.ACCEL * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, Settings.ACCEL * delta)
	if velocity != Vector2.ZERO or drift != Vector2.ZERO:
		position += (velocity + drift) * delta
		_keep_inside()
	if velocity.x > 40.0:
		facing = 1.0
	elif velocity.x < -40.0:
		facing = -1.0
	_flip = move_toward(_flip, facing, delta * 5.0)
	var bob := sin(_time * 1.8) * unit * 0.012 if floating or velocity.length() < 20.0 else 0.0
	_rig.position = Vector2(0.0, bob)
	_rig.scale = Vector2(_flip if absf(_flip) > 0.05 else 0.05 * signf(_flip + 0.001), 1.0)
	_rig.rotation = lerp_angle(_rig.rotation, clampf(velocity.y / Settings.MAX_SPEED, -1.0, 1.0) * 0.18 * facing, 1.0 - exp(-6.0 * delta))
	_spin += delta * (4.0 + velocity.length() / 40.0)
	_body.queue_redraw()
	_beam.queue_redraw()
	_arm.queue_redraw()
	_glass.queue_redraw()


func _keep_inside() -> void:
	var clamped := Vector2(clampf(position.x, bounds.position.x, bounds.end.x), clampf(position.y, bounds.position.y, bounds.end.y))
	# Yalnızca dışarı doğru giderken seker (akıntı kenara yaslasa da içeri sürüş tersine dönmez)
	var out := (position - clamped).sign()
	var hit := false
	if out.x != 0.0 and velocity.x * out.x > 0.0:
		velocity.x = -velocity.x * 0.3
		hit = true
	if out.y != 0.0 and velocity.y * out.y > 0.0:
		velocity.y = -velocity.y * 0.3
		hit = true
	position = clamped
	# Kayalar: denizaltının kabaca boyu kadar büyütülmüş elipsin dışına itilir, hız yüzeyden yansır
	var pad := Vector2(unit * 0.36, unit * 0.2)
	for rock in obstacles:
		var radii: Vector2 = rock[1] + pad
		var rel: Vector2 = (position - rock[0]) / radii
		if rel.length() >= 1.0:
			continue
		var normal := (rel / radii).normalized() if rel != Vector2.ZERO else Vector2.UP
		position = rock[0] + rel.normalized() * radii if rel != Vector2.ZERO else rock[0] + Vector2(0.0, -radii.y)
		var into := velocity.dot(normal)
		if into < 0.0:
			velocity -= normal * into * 1.3
		hit = true
	if not hit:
		return
	if _bump_cooldown <= 0.0 and steering:
		_bump_cooldown = 0.6
		bumped.emit()


func _arm_base() -> Vector2:
	return Vector2(0.2, 0.15) * unit


# --- Çizim (rig'in içinde; sağa bakan hal, sola dönünce rig aynalanır) ---

func _draw_body() -> void:
	var u := unit
	var w := maxf(3.0, u * 0.018)
	# Kuyruk yüzgeçleri ve pervane
	var fin_up := PackedVector2Array([Vector2(-0.36, -0.06) * u, Vector2(-0.5, -0.24) * u, Vector2(-0.46, -0.02) * u])
	var fin_down := PackedVector2Array([Vector2(-0.36, 0.08) * u, Vector2(-0.5, 0.24) * u, Vector2(-0.46, 0.06) * u])
	for fin in [fin_up, fin_down]:
		_outlined(fin, STRIPE, w)
	var hub := Vector2(-0.5, 0.02) * u
	for k in 2:
		var a := _spin + k * PI
		var tip := hub + Vector2(0.0, sin(a) * u * 0.12)
		var blade := PackedVector2Array([hub + Vector2(-0.015 * u, 0), tip + Vector2(-0.03 * u, 0), tip + Vector2(0.03 * u, 0), hub + Vector2(0.015 * u, 0)])
		_outlined(blade, METAL, w * 0.8)
	Cizim.daire(_body, hub, u * 0.035, OUT)
	Cizim.daire(_body, hub, u * 0.022, METAL)
	# Kule ve kapak
	var tower := Rect2(Vector2(-0.15, -0.33) * u, Vector2(0.24, 0.2) * u)
	_round_rect(tower.grow(w), u * 0.06, OUT)
	_round_rect(tower, u * 0.05, BODY)
	_body.draw_rect(Rect2(tower.position + Vector2(0.0, tower.size.y * 0.55), Vector2(tower.size.x, tower.size.y * 0.18)), STRIPE)
	# Periskop
	_body.draw_line(Vector2(0.04, -0.33) * u, Vector2(0.04, -0.44) * u, OUT, u * 0.05, true)
	_body.draw_line(Vector2(0.04, -0.33) * u, Vector2(0.04, -0.44) * u, METAL, u * 0.03, true)
	_body.draw_line(Vector2(0.04, -0.44) * u, Vector2(0.1, -0.44) * u, OUT, u * 0.05, true)
	_body.draw_line(Vector2(0.04, -0.44) * u, Vector2(0.1, -0.44) * u, METAL, u * 0.03, true)
	# Kapak: kulenin üstünde yarım daire; açılınca yana kalkar
	var hinge := Vector2(-0.1, -0.33) * u
	var lid_angle := -hatch_open * 1.9
	var lid := PackedVector2Array()
	for k in 13:
		var a := PI + PI * k / 12.0
		lid.append(Vector2(0.07 * u + cos(a) * 0.07 * u, sin(a) * 0.045 * u).rotated(lid_angle) + hinge)
	_outlined(lid, STRIPE, w * 0.8)
	if hatch_open > 0.05:
		Cizim.daire(_body, Vector2(-0.03, -0.33) * u, u * 0.055, OUT)
	# Kaldırma balonu aleti: kulenin arkasında katlı sarı balon
	if tool == "balon":
		var pack := Vector2(-0.24, -0.2) * u
		Cizim.daire(_body, pack, u * 0.06 + w, OUT)
		Cizim.daire(_body, pack, u * 0.06, Color("ffd23f"))
		Cizim.daire(_body, pack + Vector2(-0.02, -0.02) * u, u * 0.018, Color(1, 1, 1, 0.7))
	# Gövde (yuvarlak uçlu kapsül)
	var hull := _capsule(Rect2(Vector2(-0.44, -0.17) * u, Vector2(0.84, 0.36) * u))
	_body.draw_colored_polygon(_grow(hull, w), OUT)
	_body.draw_colored_polygon(hull, BODY)
	# Alt karın ve turkuaz şerit
	var belly := _capsule(Rect2(Vector2(-0.4, 0.06) * u, Vector2(0.76, 0.11) * u))
	_body.draw_colored_polygon(belly, BODY_DARK)
	_body.draw_line(Vector2(-0.4, 0.07) * u, Vector2(0.36, 0.07) * u, STRIPE, u * 0.035, true)
	# Parlama
	_body.draw_line(Vector2(-0.3, -0.11) * u, Vector2(0.0, -0.13) * u, BODY_LIGHT, u * 0.035, true)
	# Küçük lombozlar
	for x in [-0.08, -0.26]:
		var c := Vector2(x, -0.02) * u
		Cizim.daire(_body, c, u * 0.055, OUT)
		Cizim.daire(_body, c, u * 0.045, METAL)
		Cizim.daire(_body, c, u * 0.033, GLASS)
	# Burun feneri (fener aleti takılıysa büyük fener)
	if tool == "fener":
		var lamp := Vector2(0.4, -0.06) * u
		_body.draw_rect(Rect2(lamp + Vector2(-0.06, -0.05) * u, Vector2(0.08, 0.1) * u).grow(w * 0.6), OUT)
		_body.draw_rect(Rect2(lamp + Vector2(-0.06, -0.05) * u, Vector2(0.08, 0.1) * u), STRIPE)
		var glass := PackedVector2Array([lamp + Vector2(0.02, -0.05) * u, lamp + Vector2(0.06, -0.075) * u,
			lamp + Vector2(0.06, 0.075) * u, lamp + Vector2(0.02, 0.05) * u])
		_outlined(glass, Color("fff3a0") if lantern_on else Color("e8e0b0"), w * 0.7)
	else:
		Cizim.daire(_body, Vector2(0.39, -0.06) * u, u * 0.035, OUT)
		Cizim.daire(_body, Vector2(0.39, -0.06) * u, u * 0.024, Color("fff6b0"))
	# Sepet (arkada altta; içinde ağ)
	var basket := Rect2(Vector2(-0.34, 0.15) * u, Vector2(0.18, 0.1) * u)
	_body.draw_rect(basket.grow(w * 0.6), OUT)
	_body.draw_rect(basket, Color("e8c98a"))
	for k in 3:
		var x := basket.position.x + basket.size.x * (k + 0.5) / 3.0
		_body.draw_line(Vector2(x, basket.position.y), Vector2(x, basket.end.y), Color("b8955a"), w * 0.5)
	for k in basket_colors.size():
		var at := basket.position + Vector2(basket.size.x * (0.2 + (k % 3) * 0.3), -u * (0.012 + floorf(k / 3.0) * 0.03))
		Cizim.daire(_body, at, u * 0.03 + 2.0, OUT)
		Cizim.daire(_body, at, u * 0.03, basket_colors[k])
	if carrying:
		for k in 3:
			Cizim.daire(_body, basket.position + Vector2(basket.size.x * (0.25 + k * 0.25), -u * 0.01), u * 0.035, Color("e8c98a"))
			_body.draw_arc(basket.position + Vector2(basket.size.x * (0.25 + k * 0.25), -u * 0.01), u * 0.035, 0.0, TAU, 12, OUT, w * 0.5)


# Büyük lombozun içi (kaptanın arkası; kaptanı kırpar)
func _draw_porthole() -> void:
	var r := unit * 0.13
	Cizim.daire(_porthole, Vector2.ZERO, r, Color("ffe8c8"))
	# Altta döşeme: dairenin alt dilimi
	var from := asin(0.35)
	var seat := PackedVector2Array()
	for k in 17:
		seat.append(Vector2.from_angle(lerpf(from, PI - from, k / 16.0)) * r)
	_porthole.draw_colored_polygon(seat, Color("ffd29a"))


# Lombozun camı ve çerçevesi (kaptanın önünde)
func _draw_glass() -> void:
	var r := unit * 0.13
	var w := maxf(3.0, unit * 0.018)
	_glass.draw_arc(Vector2.ZERO, r + w * 0.6, 0.0, TAU, 40, OUT, w * 2.2, true)
	_glass.draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, METAL, w * 1.2, true)
	Cizim.daire(_glass, Vector2.ZERO, r - w * 0.5, Color(GLASS, 0.18))
	_glass.draw_arc(Vector2.ZERO, r * 0.7, PI * 1.1, PI * 1.45, 10, Color(1, 1, 1, 0.8), w, true)
	for k in 6:
		var a := TAU * k / 6.0 + 0.3
		Cizim.daire(_glass, Vector2.from_angle(a) * (r + w * 0.6), w * 0.45, OUT)


# Kıskaç kolu: tabandan dirsekle hedefe uzanır; ucunda iki parmaklı kıskaç
func _draw_arm() -> void:
	var u := unit
	var base := _arm_base()
	var rest := base + Vector2(0.14, 0.05) * u
	var goal := rest
	if arm_t > 0.0:
		goal = rest.lerp(_rig.to_local(arm_target), arm_t)
	var elbow := base.lerp(goal, 0.5) + Vector2(0.0, u * 0.08 * (1.0 - arm_t * 0.5))
	var w := u * 0.04
	for seg in [[base, elbow], [elbow, goal]]:
		_arm.draw_line(seg[0], seg[1], OUT, w + 6.0, true)
		_arm.draw_line(seg[0], seg[1], METAL, w, true)
	Cizim.daire(_arm, base, w * 0.8, OUT)
	Cizim.daire(_arm, base, w * 0.55, STRIPE)
	Cizim.daire(_arm, elbow, w * 0.7, OUT)
	Cizim.daire(_arm, elbow, w * 0.45, METAL)
	var dir := (goal - elbow).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	var open := 0.25 + claw * 0.45
	if tool == "makas":
		# Yuvarlak uçlu makas: iki düz ağız, ortada turuncu pim
		for side in [-1.0, 1.0]:
			var tip := goal + dir.rotated(side * open * 0.5) * u * 0.1
			_arm.draw_line(goal, tip, OUT, w * 0.8 + 5.0, true)
			_arm.draw_line(goal, tip, Color("e8e4f2"), w * 0.8, true)
		Cizim.daire(_arm, goal, w * 0.7, OUT)
		Cizim.daire(_arm, goal, w * 0.48, Color("ff9f40"))
		return
	for side in [-1.0, 1.0]:
		var d := dir.rotated(side * open)
		var tip := goal + d * u * 0.07
		var hook := tip + dir.rotated(-side * 0.9) * u * 0.03
		_arm.draw_polyline(PackedVector2Array([goal, tip, hook]), OUT, w * 0.75 + 4.0, true)
		_arm.draw_polyline(PackedVector2Array([goal, tip, hook]), STRIPE, w * 0.75, true)
	Cizim.daire(_arm, goal, w * 0.6, OUT)
	Cizim.daire(_arm, goal, w * 0.4, STRIPE_DARK)


# Fener ışığı: burundan beam_dir yönünde, uca doğru solan sarı koni (gövdenin arkasında)
func _draw_beam() -> void:
	if not lantern_on:
		return
	var origin := beam_origin() - position
	var pts := PackedVector2Array([origin])
	var colors := PackedColorArray([Color(1.0, 0.95, 0.6, 0.42)])
	for k in 13:
		var a := -Settings.BEAM_HALF + Settings.BEAM_HALF * 2.0 * k / 12.0
		pts.append(origin + beam_dir.rotated(a) * Settings.BEAM_LENGTH)
		colors.append(Color(1.0, 0.95, 0.6, 0.0))
	_beam.draw_polygon(pts, colors)


func _capsule(rect: Rect2) -> PackedVector2Array:
	var r := rect.size.y * 0.5
	var pts := PackedVector2Array()
	var left := Vector2(rect.position.x + r, rect.get_center().y)
	var right := Vector2(rect.end.x - r, rect.get_center().y)
	for k in 13:
		var a := -PI * 0.5 + PI * k / 12.0
		pts.append(right + Vector2(cos(a), sin(a)) * r)
	for k in 13:
		var a := PI * 0.5 + PI * k / 12.0
		pts.append(left + Vector2(cos(a), sin(a)) * r)
	return pts


func _grow(points: PackedVector2Array, by: float) -> PackedVector2Array:
	var grown := Geometry2D.offset_polygon(points, by)
	return grown[0] if not grown.is_empty() else points


func _outlined(points: PackedVector2Array, color: Color, width: float) -> void:
	_body.draw_colored_polygon(_grow(points, width), OUT)
	_body.draw_colored_polygon(points, color)


func _round_rect(rect: Rect2, radius: float, color: Color) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(int(radius))
	box.anti_aliasing = true
	_body.draw_style_box(box, rect)
