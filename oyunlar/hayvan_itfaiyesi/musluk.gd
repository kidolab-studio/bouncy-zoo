extends Node2D
# Yangın musluğu (Hydrant): kaldırımda duran renkli musluk (gövde, kubbe kapak, iki yan çıkış). Düğümün yeri tabanın
# ortası, boyu height. Hortum sol çıkışa takılır (outlet_global). Sırası gelince parlar (active); takılınca küçük zıplama.

const OUT := Color("3b2f6b")
const BRASS := Color("f3c94e")
const BRASS_DARK := Color("c99a22")

var height: float = 110.0
var color: Color = Color("f0483c")
var active: bool = false:
	set(value):
		active = value
		queue_redraw()
var connected: bool = false

var _time: float = 0.0


func setup(musluk_height: float, musluk_color: Color) -> void:
	height = musluk_height
	color = musluk_color
	active = false
	connected = false
	scale = Vector2.ONE
	queue_redraw()


## Hortumun takıldığı sol çıkışın ağzı (ekranda)
func outlet_global() -> Vector2:
	return to_global(Vector2(-height * 0.42, -height * 0.56))


func bounce() -> void:
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.12, 0.9), 0.1)
	tween.tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_time += delta
	if active:
		queue_redraw()


func _draw() -> void:
	var h := height
	var w := maxf(3.0, h * 0.04)
	var light := color.lightened(0.35)
	var dark := color.darkened(0.25)
	if active:
		var pulse := 0.5 + 0.5 * sin(_time * 5.0)
		Cizim.daire(self, outlet_global() - global_position, h * (0.24 + 0.04 * pulse), Color(1.0, 0.96, 0.6, 0.45 + 0.3 * pulse))
	# Taban
	_box(Rect2(-h * 0.3, -h * 0.1, h * 0.6, h * 0.1), h * 0.03, dark, w)
	# Gövde
	_box(Rect2(-h * 0.22, -h * 0.78, h * 0.44, h * 0.7), h * 0.06, color, w)
	draw_rect(Rect2(-h * 0.14, -h * 0.72, h * 0.07, h * 0.58), light)
	# Yan çıkışlar (sol: hortum buraya takılır)
	for side in [-1.0, 1.0]:
		var x: float = side * h * 0.32
		_box(Rect2(x - h * 0.1, -h * 0.64, h * 0.2, h * 0.16), h * 0.03, dark, w)
		Cizim.daire(self, Vector2(side * h * 0.42, -h * 0.56), h * 0.075, OUT)
		Cizim.daire(self, Vector2(side * h * 0.42, -h * 0.56), h * 0.075 - w, BRASS if side < 0.0 else BRASS_DARK)
	# Kubbe kapak ve tepe somunu
	var dome := PackedVector2Array()
	for k in 17:
		var a := PI + PI * k / 16.0
		dome.append(Vector2(cos(a) * h * 0.27, -h * 0.78 + sin(a) * h * 0.2))
	draw_colored_polygon(dome, dark)
	var closed := dome.duplicate()
	closed.append(dome[0])
	draw_polyline(closed, OUT, w, true)
	draw_line(Vector2(-h * 0.29, -h * 0.78), Vector2(h * 0.29, -h * 0.78), OUT, w * 1.6, true)
	_box(Rect2(-h * 0.07, -h * 1.04, h * 0.14, h * 0.08), h * 0.02, BRASS, w)


func _box(rect: Rect2, radius: float, fill: Color, width: float) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(int(radius))
	style.border_color = OUT
	style.set_border_width_all(int(width))
	style.anti_aliasing = true
	draw_style_box(style, rect)
