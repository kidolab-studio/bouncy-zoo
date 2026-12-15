extends Node2D
# Duvardaki fırın (tezgahın arka kenarına oturur): nane yeşili gövde, üstte iki düğme ve ışık, ortada camlı kapak.
# Fırın adımında kapağın çevresi sarı halkayla parlar (glow); ürün fırına sürüklenince içeri girer, ışık yanar,
# camdan turuncu sıcaklık görünür (baking), bitince "ding" ve kısa zıplama. Cam ve kapak çerçevesi ayrı bir düğümde
# (_front) ürünün önünde çizilir, böylece ürün fırının içindeymiş gibi görünür. Kodla çizilir.

const OUT := Color("3b2f6b")
const BODY := Color("9fe3cf")
const BODY_DARK := Color("6cc7ad")
const GLASS := Color("3b2f6b")
const HOT := Color("ffb347")
const GLOW := Color("ffd23f")

var rect := Rect2(760, 280, 260, 230)  # yerel değil, ekran koordinatı
var glow: bool = false
var baking: bool = false
var _time: float = 0.0
var _heat: float = 0.0
var _hop: float = 0.0
var _front: Node2D


func _ready() -> void:
	_front = Node2D.new()
	_front.z_index = 4
	_front.draw.connect(_draw_front)
	add_child(_front)


func layout(oven_rect: Rect2) -> void:
	rect = oven_rect
	queue_redraw()
	_front.queue_redraw()


## Camın ortası (ürün burada pişer)
func window_center() -> Vector2:
	return _window().get_center()


func window_size() -> Vector2:
	return _window().size


func contains(point: Vector2) -> bool:
	return rect.grow(rect.size.x * 0.25).has_point(point)


## Pişme bitti: kısa zıplama
func ding() -> void:
	_hop = 1.0


func _window() -> Rect2:
	var top := rect.size.y * 0.24
	return Rect2(rect.position + Vector2(rect.size.x * 0.12, top + rect.size.y * 0.1), Vector2(rect.size.x * 0.76, rect.size.y * 0.52))


func _process(delta: float) -> void:
	_time += delta
	_heat = move_toward(_heat, 1.0 if baking else 0.0, delta * 2.5)
	_hop = move_toward(_hop, 0.0, delta * 2.5)
	position = Vector2(0.0, -sin(_hop * PI) * 10.0)
	queue_redraw()
	_front.queue_redraw()


func _draw() -> void:
	var r := rect
	if glow:
		var halo := 14.0 + 5.0 * sin(_time * 5.0)
		_rounded(r.grow(halo), Color(GLOW, 0.4), 30, Color(0, 0, 0, 0), 0)
	_rounded(Rect2(r.position + Vector2(0, 8), r.size), BODY_DARK, 24, OUT, 6)
	_rounded(r, BODY, 24, OUT, 6)
	# Üst panel: iki düğme, pişerken yanan ışık
	var panel := Rect2(r.position + Vector2(r.size.x * 0.08, r.size.y * 0.07), Vector2(r.size.x * 0.84, r.size.y * 0.17))
	_rounded(panel, Color.WHITE, 12, OUT, 4)
	for i in 2:
		var knob := Vector2(panel.position.x + panel.size.x * (0.2 + 0.25 * i), panel.get_center().y)
		Cizim.daire(self, knob, panel.size.y * 0.32, OUT)
		Cizim.daire(self, knob, panel.size.y * 0.24, Color("ff8fb5"))
		var a := -PI / 2.0 + (0.8 if baking else 0.0) + i * 0.4
		draw_line(knob, knob + Vector2.from_angle(a) * panel.size.y * 0.2, OUT, 4.0)
	var lamp := Vector2(panel.end.x - panel.size.x * 0.18, panel.get_center().y)
	Cizim.daire(self, lamp, panel.size.y * 0.26, OUT)
	Cizim.daire(self, lamp, panel.size.y * 0.19, Color("ff5a6e").lerp(Color("ffe066"), _heat) if _heat > 0.0 else Color("d9d3ee"))
	# Fırının içi (ürünün arkası): koyu, pişerken turuncu sıcaklık
	var w := _window()
	_rounded(w, GLASS.lerp(Color("8a3a2a"), _heat * 0.6), 16, OUT, 0)
	if _heat > 0.0:
		for i in 3:
			var y := w.end.y - w.size.y * 0.12
			var x := w.position.x + w.size.x * (0.25 + 0.25 * i)
			draw_line(Vector2(x - 14, y), Vector2(x + 14, y), Color(HOT, _heat), 6.0)
	# Raf teli
	draw_line(Vector2(w.position.x + 8, w.end.y - w.size.y * 0.25), Vector2(w.end.x - 8, w.end.y - w.size.y * 0.25), Color(1, 1, 1, 0.3), 4.0)


# Ürünün önünde: yarı saydam cam, parıltı, kapak çerçevesi ve kulp
func _draw_front() -> void:
	var w := _window()
	var tint := Color(HOT, 0.25 * _heat) if _heat > 0.0 else Color(1, 1, 1, 0.08)
	_rounded_on(_front, w, tint, 16, OUT, 6)
	_front.draw_line(w.position + Vector2(w.size.x * 0.15, w.size.y * 0.75), w.position + Vector2(w.size.x * 0.4, w.size.y * 0.15), Color(1, 1, 1, 0.35), 8.0)
	# Sıcaklık dalgaları
	if _heat > 0.1:
		for i in 3:
			var x := w.position.x + w.size.x * (0.3 + 0.2 * i)
			var points := PackedVector2Array()
			for k in 8:
				var t := k / 7.0
				points.append(Vector2(x + sin(t * TAU + _time * 6.0 + i) * 5.0, w.position.y + w.size.y * (0.6 - 0.45 * t)))
			_front.draw_polyline(points, Color(1, 1, 1, 0.35 * _heat), 3.0, true)
	var handle := Rect2(w.position.x + w.size.x * 0.2, w.end.y + rect.size.y * 0.05, w.size.x * 0.6, rect.size.y * 0.06)
	_rounded_on(_front, handle, Color.WHITE, 8, OUT, 4)


func _rounded(r: Rect2, color: Color, radius: int, border: Color, border_width: int) -> void:
	_rounded_on(self, r, color, radius, border, border_width)


func _rounded_on(item: CanvasItem, r: Rect2, color: Color, radius: int, border: Color, border_width: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	item.draw_style_box(box, r)
