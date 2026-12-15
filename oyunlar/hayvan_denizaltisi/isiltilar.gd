extends Node2D
# Işıltılar (Glows): karanlık mağarada saklanan, parıldayan yavru balıklar (kodla çizilir). Karanlıkta yalnızca
# soluk bir pırıltı görünür; fener ışığı üstünde GLOW_TIME kadar kalınca bulunur (found): parlar, zıplar ve yerinde
# salınarak yüzer. Düğümün yeri görev yeri; ışıltıların yeri ona göre (points).

signal found(index: int)

const Settings := preload("res://oyunlar/hayvan_denizaltisi/ayarlar.gd")
const OUT := Color("3b2f6b")
const GLOW := Color("fff3a0")
const COLORS := [Color("ffd23f"), Color("8fe3ff"), Color("ff8fa3"), Color("b8f28a"), Color("ffb347")]

var points: Array[Vector2] = []
var lit: Array[float] = []              # ışıkta kalma süresi
var done: Array[bool] = []
var size: float = 26.0

var _time: float = 0.0
var _pop: Array[float] = []             # bulununca zıplama (1 .. 0)


func setup(where: Array, fish_size: float) -> void:
	points.clear()
	lit.clear()
	done.clear()
	_pop.clear()
	size = fish_size
	for p: Vector2 in where:
		points.append(p)
		lit.append(0.0)
		done.append(false)
		_pop.append(0.0)
	queue_redraw()


func remaining() -> int:
	return done.count(false)


func first() -> int:
	return done.find(false)


func glow_global(i: int) -> Vector2:
	return to_global(points[i])


## Işıkta kalan ışıltıların süresini artırır; is_lit(dünya noktası) -> bool. Yeni bulunanlar için found yayar.
func shine(delta: float, is_lit: Callable) -> void:
	for i in points.size():
		if done[i]:
			continue
		if is_lit.call(position + points[i]):
			lit[i] += delta
			if lit[i] >= Settings.GLOW_TIME:
				done[i] = true
				_pop[i] = 1.0
				found.emit(i)
		else:
			lit[i] = maxf(0.0, lit[i] - delta * 0.5)


func _process(delta: float) -> void:
	_time += delta
	for i in _pop.size():
		_pop[i] = maxf(0.0, _pop[i] - delta * 2.0)
	queue_redraw()


func _draw() -> void:
	for i in points.size():
		var p := points[i] + Vector2(0.0, sin(_time * 2.0 + i * 1.3) * 5.0)
		var twinkle := 0.5 + 0.5 * sin(_time * 3.0 + i * 2.1)
		if not done[i]:
			# Karanlıkta soluk pırıltı; ışıkta kaldıkça belirginleşir
			var k := clampf(lit[i] / Settings.GLOW_TIME, 0.0, 1.0)
			Cizim.daire(self, p, size * (0.8 + k * 0.6), Color(GLOW, 0.12 + 0.1 * twinkle + k * 0.3))
			_star(p, size * (0.35 + 0.1 * twinkle + k * 0.3), Color(GLOW, 0.45 + 0.3 * twinkle + k * 0.25))
			continue
		var hop := _pop[i]
		p += Vector2(sin(_time * 1.4 + i) * 10.0, -hop * size * 0.8)
		Cizim.daire(self, p, size * (1.5 + hop * 0.6), Color(GLOW, 0.3))
		_fish(p, size * (1.0 + hop * 0.3), COLORS[i % COLORS.size()], signf(cos(_time * 1.4 + i)) if cos(_time * 1.4 + i) != 0.0 else 1.0)


func _fish(at: Vector2, s: float, color: Color, dir: float) -> void:
	var tail := PackedVector2Array([at + Vector2(-dir * s * 0.7, 0.0), at + Vector2(-dir * s * 1.35, -s * 0.55),
		at + Vector2(-dir * s * 1.35, s * 0.55)])
	draw_colored_polygon(tail, OUT)
	_ellipse(at, Vector2(s + 3.0, s * 0.65 + 3.0), OUT)
	_ellipse(at, Vector2(s, s * 0.65), color)
	_ellipse(at + Vector2(-dir * s * 0.1, -s * 0.25), Vector2(s * 0.45, s * 0.15), color.lightened(0.45))
	Cizim.daire(self, at + Vector2(dir * s * 0.45, -s * 0.12), s * 0.18, OUT)
	Cizim.daire(self, at + Vector2(dir * s * 0.5, -s * 0.18), s * 0.07, Color.WHITE)


func _star(at: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for k in 8:
		var a := k * PI / 4.0 - PI / 2.0
		pts.append(at + Vector2.from_angle(a) * (r if k % 2 == 0 else r * 0.35))
	draw_colored_polygon(pts, color)


func _ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		pts.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	draw_colored_polygon(pts, color)
