extends Node2D
# İtfaiye aracı (FireTruck): kodla çizilen, sağa bakan kırmızı araç. Düğümün yeri tekerleklerin yere değdiği orta nokta,
# boyu length. Sağda kabin (camında şoför koltuğu), arkada dolap kapakları ve şeritler, üstte merdivenin yatağı ve
# döner tabanı, kabin tavanında siren lambaları (siren açıkken sırayla yanar). Merdiven (merdiven.gd) bu düğümün alt
# düğümüdür; tabanı Settings.ladder_base. drive_to aracı yumuşakça sürer (tekerlekler döner, gövde hafif sallanır).

const Settings := preload("res://oyunlar/hayvan_itfaiyesi/ayarlar.gd")

const OUT := Color("3b2f6b")
const RED := Color("f0483c")
const RED_LIGHT := Color("ff8a7a")
const RED_DARK := Color("b8262a")
const STRIPE := Color("fff6b0")
const GLASS := Color("bfe8ff")
const GLASS_LIGHT := Color("e8f7ff")
const TIRE := Color("4a4560")
const HUB := Color("d9d4e8")
const METAL := Color("c9c3d6")
const LAMP_ON := [Color("ff5a5a"), Color("5ab0ff")]

var length: float = 500.0
var siren: bool = false
var cab_empty: bool = false         # şoför koltuğu boş (itfaiyeci sepette ya da istasyonda)

var _time: float = 0.0
var _wheel_turn: float = 0.0
var _body_y: float = 0.0
var _last_x: float = 0.0
var _drive: Tween


func setup(truck_length: float) -> void:
	length = truck_length
	_last_x = position.x
	queue_redraw()


## Yan ağızlar: besleme (musluğa giden) ve saldırı (lansa giden) hortumları buradan çıkar (ekranda)
func supply_global() -> Vector2:
	return to_global(Vector2(length * 0.1, -length * 0.135 + _body_y))


func attack_global() -> Vector2:
	return to_global(Vector2(length * 0.17, -length * 0.135 + _body_y))


## Kabin kapısının önü (itfaiyeci buradan biner / iner; ekranda)
func door_global() -> Vector2:
	return to_global(Vector2(length * 0.36, 0.0))


func ladder_base() -> Vector2:
	return Settings.ladder_base(length)


## Yumuşakça target'a (ekranda, yer çizgisi) sürer; varınca done
func drive_to(target: Vector2, time: float, done: Callable = Callable(), ease_in: bool = true, ease_out: bool = true) -> void:
	if _drive:
		_drive.kill()
	_drive = create_tween()
	var curve := Tween.EASE_IN_OUT if ease_in and ease_out else (Tween.EASE_IN if ease_in else Tween.EASE_OUT)
	_drive.tween_property(self, "global_position", target, time).set_trans(Tween.TRANS_SINE).set_ease(curve)
	if done.is_valid():
		_drive.tween_callback(done)


## Sürüşü yarıda keser (çağrı değişince)
func stop() -> void:
	if _drive:
		_drive.kill()


## Küçük zıplama (motor çalışınca, sirene basınca)
func bounce() -> void:
	var tween := create_tween()
	tween.tween_property(self, "_body_y", -length * 0.025, 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "_body_y", 0.0, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_time += delta
	var moved := position.x - _last_x
	_last_x = position.x
	if absf(moved) > 0.01:
		_wheel_turn += moved / (length * 0.09)
		_body_y = sin(_time * 22.0) * length * 0.004 if absf(moved) > 0.5 else _body_y
	var ladder := get_node_or_null("Ladder") as Node2D
	if ladder:
		ladder.position = Settings.ladder_base(length) + Vector2(0.0, _body_y)
	queue_redraw()


func _draw() -> void:
	var u := length
	var y := _body_y
	var w := maxf(3.0, u * 0.009)
	# Gölge
	_ellipse(Vector2(0.0, -2.0), Vector2(u * 0.5, u * 0.03), Color(0.2, 0.15, 0.35, 0.18))
	# Gövde (arka bölüm) ve kabin
	var body := Rect2(-u * 0.5, -u * 0.4 + y, u * 0.72, u * 0.3)
	_box(body, u * 0.04, RED, w)
	draw_rect(Rect2(body.position + Vector2(w, w), Vector2(body.size.x - 2.0 * w, body.size.y * 0.18)), RED_LIGHT)
	var cab := PackedVector2Array([
		Vector2(u * 0.2, -u * 0.1 + y), Vector2(u * 0.2, -u * 0.5 + y), Vector2(u * 0.38, -u * 0.5 + y),
		Vector2(u * 0.47, -u * 0.36 + y), Vector2(u * 0.5, -u * 0.32 + y), Vector2(u * 0.5, -u * 0.1 + y)])
	_outlined(cab, RED, w)
	# Kabin camı (şoför: itfaiyeci kaskının kırmızı tepesi görünür)
	var glass := PackedVector2Array([Vector2(u * 0.27, -u * 0.34 + y), Vector2(u * 0.27, -u * 0.46 + y),
		Vector2(u * 0.365, -u * 0.46 + y), Vector2(u * 0.44, -u * 0.34 + y)])
	_outlined(glass, GLASS, w * 0.8)
	draw_line(Vector2(u * 0.3, -u * 0.44 + y), Vector2(u * 0.33, -u * 0.37 + y), GLASS_LIGHT, w * 1.4, true)
	if not cab_empty:
		# Şoförün kaskı: kubbe, siperlik ve sarı plaka
		var helmet := Vector2(u * 0.33, -u * 0.36 + y)
		var dome := PackedVector2Array()
		for k in 13:
			var t := PI + PI * k / 12.0
			dome.append(helmet + Vector2(cos(t) * u * 0.042, sin(t) * u * 0.05))
		_outlined(dome, RED_LIGHT, w * 0.6)
		_box(Rect2(helmet.x - u * 0.056, helmet.y - u * 0.004, u * 0.112, u * 0.016), u * 0.008, RED, w * 0.6)
		Cizim.daire(self, helmet + Vector2(u * 0.01, -u * 0.026), u * 0.011, STRIPE)
	# Kapı çizgisi ve kolu
	draw_line(Vector2(u * 0.255, -u * 0.31 + y), Vector2(u * 0.255, -u * 0.12 + y), RED_DARK, w * 0.7, true)
	draw_rect(Rect2(u * 0.29, -u * 0.27 + y, u * 0.04, u * 0.014), METAL)
	# Ön far ve tampon
	Cizim.daire(self, Vector2(u * 0.485, -u * 0.22 + y), u * 0.022, STRIPE)
	_box(Rect2(u * 0.44, -u * 0.12 + y, u * 0.08, u * 0.04), u * 0.015, METAL, w * 0.7)
	# Dolap kapakları ve yansıtıcı şerit
	for k in 3:
		var x := -u * 0.46 + k * u * 0.21
		_box(Rect2(x, -u * 0.33 + y, u * 0.18, u * 0.13), u * 0.015, RED_DARK, w * 0.6)
		draw_rect(Rect2(x + u * 0.07, -u * 0.27 + y, u * 0.04, u * 0.012), METAL)
	draw_rect(Rect2(-u * 0.5 + w, -u * 0.17 + y, u * 1.0 - 2.0 * w, u * 0.035), STRIPE)
	draw_line(Vector2(-u * 0.5 + w, -u * 0.17 + y), Vector2(u * 0.5 - w, -u * 0.17 + y), OUT, w * 0.5)
	draw_line(Vector2(-u * 0.5 + w, -u * 0.135 + y), Vector2(u * 0.5 - w, -u * 0.135 + y), OUT, w * 0.5)
	# Merdiven yatağı (kabinin üstünde merdivenin ucu oturur) ve döner taban
	_box(Rect2(u * 0.22, -u * 0.53 + y, u * 0.05, u * 0.04), u * 0.01, METAL, w * 0.7)
	var base := Settings.ladder_base(u) + Vector2(0.0, y)
	_box(Rect2(base.x - u * 0.07, base.y, u * 0.14, u * 0.06), u * 0.02, METAL, w * 0.8)
	# Siren lambaları (kabin tavanı)
	for k in 2:
		var lit: bool = siren and int(_time * 6.0) % 2 == k
		var lamp := Rect2(u * 0.24 + k * u * 0.075, -u * 0.55 + y, u * 0.065, u * 0.05)
		_box(lamp, u * 0.02, LAMP_ON[k] if lit else LAMP_ON[k].lerp(Color.WHITE, 0.55), w * 0.7)
		if lit:
			Cizim.daire(self, lamp.get_center(), u * 0.07, Color(LAMP_ON[k], 0.25))
	# Tekerlekler
	for x in [-u * 0.3, u * 0.3]:
		var c := Vector2(x, -u * 0.09)
		Cizim.daire(self, c, u * 0.1, RED_DARK)
		Cizim.daire(self, c, u * 0.09, OUT)
		Cizim.daire(self, c, u * 0.08, TIRE)
		Cizim.daire(self, c, u * 0.04, HUB)
		for k in 4:
			var a := _wheel_turn + k * PI * 0.5
			Cizim.daire(self, c + Vector2.from_angle(a) * u * 0.025, u * 0.008, TIRE)


func _box(rect: Rect2, radius: float, color: Color, width: float) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(int(radius))
	style.border_color = OUT
	style.set_border_width_all(int(width))
	style.anti_aliasing = true
	draw_style_box(style, rect)


func _outlined(points: PackedVector2Array, color: Color, width: float) -> void:
	draw_colored_polygon(points, color)
	var closed := points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, OUT, width, true)


func _ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for k in 32:
		var a := TAU * k / 32.0
		points.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	draw_colored_polygon(points, color)
