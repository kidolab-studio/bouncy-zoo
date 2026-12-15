extends Node2D
# Kule vinç: yapının sağında sarı kafes kule, tepesinde kabin; kolu yapının üstünden sola uzanır, sağ ucunda karşı ağırlık.
# Kolda kayan araba ve ondan sarkan ip, ucunda kanca. Çatı parmaktayken (CRANE adımı) araba parmağın üstüne kayar, ip
# parçanın tepesine iner (carry); bırakınca kanca yavaşça dinlenme yerine döner. Kodla çizilir.

const OUT := Color("3b2f6b")
const YELLOW := Color("ffcf3d")
const YELLOW_DARK := Color("e8a51e")
const ROPE := Color("4a4566")
const WEIGHT := Color("9aa4bc")
const CABIN_GLASS := Color("d6eeff")
const TOWER_W := 44.0
const JIB_H := 26.0

var tower_x: float = 900.0
var ground_y: float = 560.0
var jib_y: float = 140.0
var jib_left: float = 380.0
var _hook: Vector2
var _target: Vector2
var _carrying: bool = false


func layout(x: float, ground: float, jib: float, left: float) -> void:
	tower_x = x
	ground_y = ground
	jib_y = jib
	jib_left = left
	_target = _rest()
	_hook = _target
	queue_redraw()


## Kanca bu noktaya (taşınan parçanın tepesine) iner
func carry(point: Vector2) -> void:
	_carrying = true
	_target = Vector2(clampf(point.x, jib_left + 20.0, tower_x - TOWER_W), maxf(point.y, jib_y + JIB_H + 20.0))
	_hook = _target


func release() -> void:
	_carrying = false
	_target = _rest()


func _rest() -> Vector2:
	return Vector2((jib_left + tower_x) / 2.0 + 40.0, jib_y + JIB_H + 70.0)


func _process(delta: float) -> void:
	if not _carrying:
		_hook = _hook.lerp(_target, 1.0 - exp(-4.0 * delta))
	queue_redraw()


func _draw() -> void:
	_draw_tower()
	_draw_jib()
	# Araba, ip ve kanca
	var trolley := Vector2(_hook.x, jib_y + JIB_H)
	draw_line(trolley, _hook, ROPE, 4.0, true)
	draw_rect(Rect2(trolley + Vector2(-20, -8), Vector2(40, 16)), YELLOW_DARK)
	draw_rect(Rect2(trolley + Vector2(-20, -8), Vector2(40, 16)), OUT, false, 3.5, true)
	if not _carrying:
		var hook := PackedVector2Array()
		for k in 13:
			var a := -PI * 0.1 + PI * 1.15 * k / 12.0
			hook.append(_hook + Vector2(0, 14) + Vector2(cos(a), sin(a)) * 10.0)
		draw_line(_hook, _hook + Vector2(10, 14), ROPE, 5.0, true)
		draw_polyline(hook, OUT, 6.0, true)
	Cizim.daire(self, _hook, 7.0, OUT)
	Cizim.daire(self, _hook, 4.0, YELLOW)


func _draw_tower() -> void:
	var top := jib_y + JIB_H
	var left := tower_x - TOWER_W / 2.0
	var rect := Rect2(left, top, TOWER_W, ground_y + 6.0 - top)
	draw_rect(rect, Color(YELLOW, 0.25))
	# Kafes: iki dikme ve çapraz çubuklar
	var step := TOWER_W
	var y := top
	var k := 0
	while y < ground_y:
		var y2 := minf(y + step, ground_y)
		var a := Vector2(left, y) if k % 2 == 0 else Vector2(left + TOWER_W, y)
		var b := Vector2(left + TOWER_W, y2) if k % 2 == 0 else Vector2(left, y2)
		draw_line(a, b, OUT, 9.0, true)
		draw_line(a, b, YELLOW, 4.0, true)
		draw_line(Vector2(left, y2), Vector2(left + TOWER_W, y2), OUT, 7.0, true)
		y = y2
		k += 1
	for x in [left, left + TOWER_W]:
		draw_line(Vector2(x, top), Vector2(x, ground_y + 6.0), OUT, 13.0, true)
		draw_line(Vector2(x, top), Vector2(x, ground_y + 6.0), YELLOW, 7.0, true)
	# Taban
	var base := Rect2(left - 18.0, ground_y - 4.0, TOWER_W + 36.0, 18.0)
	draw_rect(base, WEIGHT)
	draw_rect(base, OUT, false, 4.0, true)
	# Kabin: kolun altında, kulenin solunda
	var cabin := Rect2(left - 36.0, top + 4.0, 52.0, 46.0)
	_box(cabin, YELLOW, 8)
	_box(Rect2(cabin.position + Vector2(7, 7), Vector2(30, 22)), CABIN_GLASS, 5)


func _draw_jib() -> void:
	var right := tower_x + 120.0
	var rect := Rect2(jib_left, jib_y, right - jib_left, JIB_H)
	draw_rect(rect, Color(YELLOW, 0.3))
	var x := jib_left
	var k := 0
	while x < right:
		var x2 := minf(x + JIB_H, right)
		var a := Vector2(x, jib_y + JIB_H) if k % 2 == 0 else Vector2(x, jib_y)
		var b := Vector2(x2, jib_y) if k % 2 == 0 else Vector2(x2, jib_y + JIB_H)
		draw_line(a, b, OUT, 7.0, true)
		draw_line(a, b, YELLOW, 3.0, true)
		x = x2
		k += 1
	for y in [jib_y, jib_y + JIB_H]:
		draw_line(Vector2(jib_left, y), Vector2(right, y), OUT, 11.0, true)
		draw_line(Vector2(jib_left, y), Vector2(right, y), YELLOW, 5.0, true)
	# Kolun sağ ucunda karşı ağırlık, kulenin tepesinde direk ve gergi halatları
	var weight := Rect2(right - 56.0, jib_y + JIB_H - 4.0, 52.0, 40.0)
	_box(weight, WEIGHT, 6)
	var peak := Vector2(tower_x, jib_y - 46.0)
	draw_line(Vector2(tower_x, jib_y), peak, OUT, 11.0, true)
	draw_line(Vector2(tower_x, jib_y), peak, YELLOW, 5.0, true)
	draw_line(peak, Vector2(jib_left + 30.0, jib_y), ROPE, 3.0, true)
	draw_line(peak, Vector2(right - 10.0, jib_y), ROPE, 3.0, true)
	Cizim.daire(self, peak, 6.0, OUT)


func _box(rect: Rect2, color: Color, radius: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = OUT
	box.set_border_width_all(4)
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	draw_style_box(box, rect)
