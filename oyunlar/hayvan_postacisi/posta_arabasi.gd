extends Node2D
# Posta arabası (Van): yandan görünen, kodla çizilen sevimli araba; düğümün merkezi yolun ortası (tekerlerin altı
# biraz aşağıda). Yatay giderken yönüne döner (sağa / sola); dikey yolda son yönünde kalır. Giderken hafifçe zıplar.
# Gövde nane yeşili, yanında kalpli zarf rozeti (gerçek bir posta şirketinin rengi ya da amblemi değil).

const OUT := Color("3b2f6b")
const BODY := [Color("9ff0e0"), Color("3cc8b0"), Color("239a86")]
const GLASS := Color("cfeeff")
const WHEEL := Color("4a4466")

var width: float = 124.0
var facing: float = 1.0               # 1 sağa, -1 sola
var moving: bool = false
var _time: float = 0.0
var _bounce: float = 0.0
var _art: Node2D


func _ready() -> void:
	_art = Node2D.new()
	_art.draw.connect(_draw_van)
	add_child(_art)


func setup(van_width: float) -> void:
	width = van_width
	_art.queue_redraw()


## Yeni yer: yatay hareket yönü çevirir
func move_to(point: Vector2) -> void:
	var dx := point.x - position.x
	if absf(dx) > 0.5:
		facing = signf(dx)
	moving = point.distance_to(position) > 0.1
	position = point


func _process(delta: float) -> void:
	_time += delta
	_bounce = lerpf(_bounce, 1.0 if moving else 0.0, 1.0 - exp(-10.0 * delta))
	_art.scale.x = lerpf(_art.scale.x, facing, 1.0 - exp(-18.0 * delta))
	if absf(_art.scale.x) < 0.05:
		_art.scale.x = 0.05 * signf(facing)
	_art.position.y = -absf(sin(_time * 14.0)) * width * 0.025 * _bounce
	_art.rotation = sin(_time * 9.0) * 0.02 * _bounce
	moving = false


func _draw_van() -> void:
	var w := width
	var h := w * 0.5
	var line := maxf(w * 0.03, 2.0)
	var bottom := w * 0.14
	# Gölge
	_art.draw_set_transform(Vector2(0.0, bottom + w * 0.04), 0.0, Vector2(1.0, 0.22))
	Cizim.daire(_art, Vector2.ZERO, w * 0.48, Color(0, 0, 0, 0.18))
	_art.draw_set_transform(Vector2.ZERO)
	# Gövde: arkası yüksek kasa, önü (sağ) eğik kabin
	var body := PackedVector2Array([
		Vector2(-w * 0.48, bottom - w * 0.06), Vector2(-w * 0.48, bottom - h - w * 0.04), Vector2(w * 0.12, bottom - h - w * 0.04),
		Vector2(w * 0.3, bottom - h * 0.62), Vector2(w * 0.47, bottom - h * 0.5), Vector2(w * 0.48, bottom - w * 0.06),
	])
	_art.draw_colored_polygon(body, BODY[1])
	_art.draw_colored_polygon(PackedVector2Array([body[1] + Vector2(line, line), body[2] + Vector2(-line, line),
		body[2] + Vector2(-line, h * 0.18), body[1] + Vector2(line, h * 0.18)]), Color(BODY[0], 0.7))
	_art.draw_rect(Rect2(-w * 0.48, bottom - w * 0.12, w * 0.96, w * 0.07), BODY[2])
	_art.draw_polyline(body + PackedVector2Array([body[0]]), OUT, line, true)
	# Kabin camı
	var glass := PackedVector2Array([Vector2(w * 0.14, bottom - h + w * 0.02), Vector2(w * 0.27, bottom - h * 0.6),
		Vector2(w * 0.14, bottom - h * 0.6)])
	_art.draw_colored_polygon(glass, GLASS)
	_art.draw_polyline(glass + PackedVector2Array([glass[0]]), OUT, line * 0.7, true)
	# Yan rozet: beyaz zarf, ortasında pembe kalp
	var badge := Rect2(-w * 0.36, bottom - h + w * 0.06, w * 0.36, w * 0.24)
	_art.draw_rect(badge, Color.WHITE)
	_art.draw_rect(badge, OUT, false, line * 0.7)
	_art.draw_polyline(PackedVector2Array([badge.position, badge.get_center() + Vector2(0, w * 0.02), Vector2(badge.end.x, badge.position.y)]), OUT, line * 0.6, true)
	var heart := PackedVector2Array()
	for k in 24:
		var t := TAU * k / 24.0
		heart.append(badge.get_center() + Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) + 2.0) * w * 0.0045)
	_art.draw_colored_polygon(heart, Color("ff6f9a"))
	# Far ve tampon
	Cizim.daire(_art, Vector2(w * 0.44, bottom - w * 0.17), w * 0.035, Color("fff3a0"))
	_art.draw_rect(Rect2(w * 0.42, bottom - w * 0.07, w * 0.09, w * 0.05), Color("d8d4e8"))
	# Tekerler
	for x in [-w * 0.27, w * 0.28]:
		var c := Vector2(x, bottom)
		Cizim.daire(_art, c, w * 0.12, OUT)
		Cizim.daire(_art, c, w * 0.1, WHEEL)
		Cizim.daire(_art, c, w * 0.045, Color("d8d4e8"))
