extends Node2D
# Pompa ve su deposu (Pump): aracın yan dolaplarının üstündeki panel (aracın alt düğümü). Solda yukarı aşağı kayan
# pompa kolu (sarı topuz), sağda su deposunun göstergesi (cam boru, mavi su). Çocuk topuzu tutup aşağı yukarı çeker:
# drag() topuzu parmağın yüksekliğine götürür ve aldığı yolu döndürür (depoyu oyun doldurur). active: topuz parlar.

const OUT := Color("3b2f6b")
const PANEL := Color("e8e3f2")
const PANEL_DARK := Color("c9c3d6")
const KNOB := Color("ffd23f")
const KNOB_DARK := Color("e0a92a")
const WATER := Color("4fa8ff")
const WATER_LIGHT := Color("a8d8ff")
const GLASS := Color("f4fbff")
const GLOW := Color("fff6b0")

var unit: float = 500.0                 # aracın boyu
var level: float = 0.0                  # depodaki su 0..1
var handle: float = 0.0                 # kolun yeri 0 (üst) .. 1 (alt)
var active: bool = false

var _time: float = 0.0
var _flash: float = 0.0


func setup(truck_length: float) -> void:
	unit = truck_length
	position = Vector2(-unit * 0.26, -unit * 0.265)
	queue_redraw()


func _slot() -> Vector2:
	return Vector2(-unit * 0.08, unit * 0.075)           # topuzun üst ve alt y'si (yerel)


func knob_global() -> Vector2:
	var s := _slot()
	return to_global(Vector2(-unit * 0.1, lerpf(s.x, s.y, handle)))


## Topuzu ekrandaki noktanın yüksekliğine götürür; aldığı yolu (piksel) döndürür
func drag(point: Vector2) -> float:
	var s := _slot()
	var target := clampf(inverse_lerp(s.x, s.y, to_local(point).y), 0.0, 1.0)
	var moved := absf(target - handle) * (s.y - s.x) * global_scale.y
	handle = target
	return moved


## Depo doldu: gösterge parlar
func flash() -> void:
	_flash = 1.0
	create_tween().tween_property(self, "_flash", 0.0, 0.8)


func _process(delta: float) -> void:
	_time += delta
	if not active:
		handle = move_toward(handle, 0.0, delta * 2.0)
	queue_redraw()


func _draw() -> void:
	var u := unit
	var w := maxf(2.5, u * 0.006)
	_box(Rect2(-u * 0.2, -u * 0.12, u * 0.4, u * 0.23), u * 0.03, PANEL, w)
	# Kol yuvası ve topuz
	var s := _slot()
	_box(Rect2(-u * 0.115, s.x - u * 0.015, u * 0.03, s.y - s.x + u * 0.03), u * 0.015, PANEL_DARK, w * 0.8)
	var knob := Vector2(-u * 0.1, lerpf(s.x, s.y, handle))
	if active:
		var pulse := 0.5 + 0.5 * sin(_time * 5.0)
		Cizim.daire(self, knob, u * (0.065 + 0.012 * pulse), Color(GLOW, 0.5 + 0.35 * pulse))
	draw_line(knob, Vector2(-u * 0.1, s.x - u * 0.01), OUT, w * 1.6)
	Cizim.daire(self, knob, u * 0.045, OUT)
	Cizim.daire(self, knob, u * 0.045 - w, KNOB_DARK)
	Cizim.daire(self, knob + Vector2(-u * 0.006, -u * 0.006), u * 0.03, KNOB)
	# Depo göstergesi: cam boru, mavi su, damla simgesi
	var tube := Rect2(u * 0.03, -u * 0.095, u * 0.12, u * 0.18)
	if _flash > 0.0:
		draw_rect(tube.grow(u * 0.025 * _flash), Color(GLOW, 0.8 * _flash))
	_box(tube, u * 0.02, GLASS, w)
	var inner := tube.grow(-w * 1.5)
	var fill := inner.size.y * clampf(level, 0.0, 1.0)
	if fill > 2.0:
		var wave := sin(_time * 4.0) * minf(u * 0.004, fill * 0.3)
		var water := PackedVector2Array([Vector2(inner.position.x, inner.end.y - fill + wave),
			Vector2(inner.end.x, inner.end.y - fill - wave), inner.end, Vector2(inner.position.x, inner.end.y)])
		draw_colored_polygon(water, WATER)
		draw_line(water[0], water[1], WATER_LIGHT, w * 1.2, true)
	# Çizgiler (dörtte bir)
	for k in range(1, 4):
		var y := inner.end.y - inner.size.y * k / 4.0
		draw_line(Vector2(tube.end.x - u * 0.03, y), Vector2(tube.end.x - w, y), OUT, w * 0.7)
	var drop := Vector2(tube.get_center().x - u * 0.015, tube.get_center().y + u * 0.01)
	var points := PackedVector2Array()
	for k in 13:
		var a := PI * k / 12.0
		points.append(drop + Vector2(cos(a) * u * 0.022, sin(a) * u * 0.022))
	points.append(drop + Vector2(0.0, -u * 0.045))
	draw_colored_polygon(points, Color(1, 1, 1, 0.75))


func _box(rect: Rect2, radius: float, fill: Color, width: float) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(int(radius))
	style.border_color = OUT
	style.set_border_width_all(int(width))
	style.anti_aliasing = true
	draw_style_box(style, rect)
