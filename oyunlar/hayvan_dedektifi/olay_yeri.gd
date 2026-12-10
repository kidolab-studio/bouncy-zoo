extends Node2D
# Olay yeri (CrimeScene; 1. adımda park): sabit, kaydırmasız sahne. İpuçları ya açıkta saklıdır (yalnızca büyüteç
# camının içinde görünür: SCAN) ya da bir örtünün altındadır (çalı, yaprak yığını; dokununca kalkar: LIFT). İpucu
# olmayan örtünün altından sürpriz çıkar (kelebek, kurbağa). Büyüteç parmağın biraz üstünde onu izler; cam bir
# ipucunun üstünde FIND_TIME kalınca ipucu bulunur. Bulunan ipucu clue_found ile bildirilir (oyun kartı şeride uçurur);
# hepsi bulununca all_found. Dokunmayı oyun iletir (touch_down / touch_move / touch_up, ekran konumu).
# Katmanlar: arka plan (_draw), gizli ipuçları (_hidden, mercek.gdshader), örtüler ve bulunan ipuçları (_front),
# büyüteç (_lens). Park çizimi statik (draw_park): şüpheli sırası ve buluş da kullanır.

const Settings := preload("res://oyunlar/hayvan_dedektifi/ayarlar.gd")
const Clue := preload("res://oyunlar/hayvan_dedektifi/ipucu.gd")
const LENS_SHADER: Shader = preload("res://oyunlar/hayvan_dedektifi/mercek.gdshader")
const OUT := Color("3b2f6b")

signal clue_found(index: int, at: Vector2)
signal all_found

var sounds: Node
var effects: Node2D

var case: Dictionary = {}
## Vakanın ilerlemesi (oyun tutar; büroya dönülüp gelinince kaldığı yerden): ipucu bulundu mu, örtü kalktı mı
var found: Array = []
var lifted: Array = []
var lens: Vector2 = Settings.LENS_REST

var _view := Rect2(0, 0, 1280, 720)
var _lens_target: Vector2 = Settings.LENS_REST
var _dragging: bool = false
var _dwell: Array[float] = []
var _lift_anim: Array[float] = []       # örtülerin kalkma canlandırması 0..1
var _wiggle: Array[float] = []          # örtü sallanması (ipucu)
var _surprises: Array[Dictionary] = []  # çıkan sürprizler: {kind, at, t}
var _found_glow: Array[float] = []
var _idle: float = 0.0
var _time: float = 0.0

var _hidden := Node2D.new()
var _front := Node2D.new()
var _lens_node := Node2D.new()


func _ready() -> void:
	var material := ShaderMaterial.new()
	material.shader = LENS_SHADER
	_hidden.material = material
	_hidden.draw.connect(_draw_hidden)
	_front.draw.connect(_draw_front)
	_lens_node.draw.connect(_draw_lens)
	add_child(_hidden)
	add_child(_front)
	add_child(_lens_node)


func layout(view: Rect2) -> void:
	_view = view
	_clamp_lens()
	lens = _lens_target
	queue_redraw()


## Vakanın olay yerini açar; found / lifted oyunun dizileri (paylaşılır, kaldığı yerden sürer)
func setup(new_case: Dictionary, found_list: Array, lifted_list: Array) -> void:
	case = new_case
	found = found_list
	lifted = lifted_list
	var count: int = case["clues"].size()
	_dwell.resize(count)
	_dwell.fill(0.0)
	_found_glow.resize(count)
	_found_glow.fill(0.0)
	var covers: int = Settings.PLACES[case["place"]]["covers"].size()
	_lift_anim.clear()
	_wiggle.clear()
	for k in covers:
		_lift_anim.append(1.0 if lifted[k] else 0.0)
		_wiggle.append(0.0)
	_surprises.clear()
	_dragging = false
	_idle = 0.0
	_lens_target = Settings.LENS_REST
	_clamp_lens()
	lens = _lens_target
	queue_redraw()


func done() -> bool:
	return not found.has(false)


# --- Dokunma ---

func touch_down(point: Vector2) -> bool:
	_idle = 0.0
	var p := to_local(point)
	var cover := _cover_at(p)
	if cover != -1:
		_lift(cover)
		return false
	_dragging = true
	_lens_target = p - Vector2(0, Settings.LENS_LIFT)
	_clamp_lens()
	return true


func touch_move(point: Vector2) -> void:
	if not _dragging:
		return
	_idle = 0.0
	_lens_target = to_local(point) - Vector2(0, Settings.LENS_LIFT)
	_clamp_lens()


func touch_up(_point: Vector2) -> void:
	_dragging = false


func cancel() -> void:
	_dragging = false


func _clamp_lens() -> void:
	var r := Settings.LENS_RADIUS
	_lens_target.x = clampf(_lens_target.x, _view.position.x + r, _view.end.x - r)
	_lens_target.y = clampf(_lens_target.y, _view.position.y + r, _view.end.y - r)


func _cover_at(p: Vector2) -> int:
	var covers: Array = Settings.PLACES[case["place"]]["covers"]
	for k in covers.size():
		if not lifted[k] and p.distance_to(covers[k]["at"]) < Settings.COVER_RADIUS:
			return k
	return -1


# Örtü kalkar: altındaki ipucu bulunur ya da sürpriz çıkar
func _lift(cover: int) -> void:
	lifted[cover] = true
	sounds.play("hisirti", randf_range(0.95, 1.08))
	var at: Vector2 = Settings.PLACES[case["place"]]["covers"][cover]["at"]
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void: _lift_anim[cover] = t, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	effects.bits(to_global(at), 160.0, Color("6fc25a") if Settings.PLACES[case["place"]]["covers"][cover]["kind"] == "cali" else Color("e8913a"), 8)
	for k in case["clues"].size():
		if case["clues"][k]["cover"] == cover and not found[k]:
			_find(k)
			return
	var kind: String = case["surprises"].get(cover, "kelebek")
	_surprises.append({"kind": kind, "at": at, "t": 0.0})
	sounds.play("kikir", randf_range(1.0, 1.15))


func _find(index: int) -> void:
	found[index] = true
	_dwell[index] = 0.0
	_found_glow[index] = 1.0
	var at: Vector2 = case["clues"][index]["at"]
	sounds.play("bulundu")
	effects.sparkle(to_global(at), 160.0)
	clue_found.emit(index, to_global(at))
	if done():
		all_found.emit()


# --- Her kare ---

func _process(delta: float) -> void:
	if case.is_empty():
		return
	_time += delta
	lens = lens.lerp(_lens_target, 1.0 - exp(-Settings.LENS_FOLLOW * delta))
	_lens_node.position = lens
	(_hidden.material as ShaderMaterial).set_shader_parameter("lens_center", to_global(lens))
	(_hidden.material as ShaderMaterial).set_shader_parameter("lens_radius", Settings.LENS_RADIUS * global_scale.x)
	# Cam açıktaki bir ipucunun üstünde kalırsa ipucu bulunur
	for k in case["clues"].size():
		var clue: Dictionary = case["clues"][k]
		if found[k] or clue["cover"] != -1:
			continue
		if lens.distance_to(clue["at"]) < Settings.FIND_RADIUS:
			_dwell[k] += delta
			if _dwell[k] >= Settings.FIND_TIME:
				_find(k)
		else:
			_dwell[k] = maxf(_dwell[k] - delta * 2.0, 0.0)
	for k in _found_glow.size():
		_found_glow[k] = maxf(_found_glow[k] - delta * 0.6, 0.0)
	for k in _wiggle.size():
		_wiggle[k] = maxf(_wiggle[k] - delta * 1.6, 0.0)
	for s: Dictionary in _surprises:
		s["t"] += delta
	_surprises = _surprises.filter(func(s: Dictionary) -> bool: return s["t"] < 3.0)
	# Uzun süre dokunulmazsa en yakın ipucu ışıldar ya da üstündeki örtü sallanır
	if not _dragging and not done():
		_idle += delta
		if _idle >= Settings.IDLE_HINT_TIME:
			_idle = Settings.IDLE_HINT_TIME - 3.5
			_idle_hint()
	_hidden.queue_redraw()
	_front.queue_redraw()
	_lens_node.queue_redraw()


func _idle_hint() -> void:
	for k in case["clues"].size():
		if found[k]:
			continue
		var clue: Dictionary = case["clues"][k]
		if clue["cover"] != -1:
			_wiggle[clue["cover"]] = 1.0
		else:
			effects.sparkle(to_global(clue["at"]), 90.0)
		return


## Başlangıç ipucu eli: bulunmamış ipucu bir örtünün altındaysa örtüye dokun, açıktaysa büyüteci ipucuna sürükle
func hint() -> Dictionary:
	if case.is_empty() or done():
		return {}
	for k in case["clues"].size():
		if found[k]:
			continue
		var clue: Dictionary = case["clues"][k]
		if clue["cover"] != -1:
			return IpucuEli.dokun(to_global(clue["at"]))
		var finger := Vector2(0, Settings.LENS_LIFT)
		return IpucuEli.surukle(to_global(lens + finger), to_global(clue["at"] + finger))
	return {}


## Testler için: açıktaki ipucunun parmağın ineceği yer (cam ipucunun üstüne gelsin)
func finger_for(index: int) -> Vector2:
	return to_global(case["clues"][index]["at"] + Vector2(0, Settings.LENS_LIFT))


func cover_point(cover: int) -> Vector2:
	return to_global(Settings.PLACES[case["place"]]["covers"][cover]["at"])


# --- Çizim ---

func _draw() -> void:
	draw_park(self, _view)


# Açıktaki bulunmamış ipuçları (yalnızca cam içinde görünür)
func _draw_hidden() -> void:
	if case.is_empty():
		return
	for k in case["clues"].size():
		var clue: Dictionary = case["clues"][k]
		if not found[k] and clue["cover"] == -1:
			Clue.draw_trail(_hidden, clue["value"], clue["at"], Settings.FOOTPRINT_SIZE, Settings.TRAIL_STEP, Clue.MUD)


func _draw_front() -> void:
	if case.is_empty():
		return
	var covers: Array = Settings.PLACES[case["place"]]["covers"]
	# Bulunan ipuçları: tam renkli, bulununca altın halka
	for k in case["clues"].size():
		if not found[k]:
			continue
		var clue: Dictionary = case["clues"][k]
		if _found_glow[k] > 0.0:
			_front.draw_circle(clue["at"], 90.0 + 30.0 * (1.0 - _found_glow[k]), Color(1.0, 0.85, 0.3, 0.35 * _found_glow[k]))
		Clue.draw_trail(_front, clue["value"], clue["at"], Settings.FOOTPRINT_SIZE, Settings.TRAIL_STEP, Clue.MUD)
	for k in covers.size():
		var at: Vector2 = covers[k]["at"] + Vector2(sin(_time * 40.0) * 6.0 * _wiggle[k], 0)
		if covers[k]["kind"] == "cali":
			_draw_bush(at, _lift_anim[k])
		else:
			_draw_leaves(at, _lift_anim[k])
	for s: Dictionary in _surprises:
		if s["kind"] == "kelebek":
			_draw_butterfly(s["at"], s["t"])
		else:
			_draw_frog(s["at"], s["t"])


# Çalı: yuvarlak yaprak kümeleri; kalkınca iki yarısı yana aralanır ve küçülür (ortası açılır)
func _draw_bush(at: Vector2, t: float) -> void:
	var parts := [[Vector2(-52, 6), 46.0], [Vector2(-22, -26), 50.0], [Vector2(-28, 24), 42.0],
		[Vector2(26, -24), 50.0], [Vector2(54, 8), 46.0], [Vector2(24, 26), 42.0]]
	var shrink := 1.0 - 0.3 * t
	for side in [-1.0, 1.0]:
		var half := at + Vector2(side * 95.0 * t, 14.0 * t)
		for pass_k in 2:
			for part: Array in parts:
				var offset: Vector2 = part[0]
				if signf(offset.x) != side:
					continue
				var c: Vector2 = half + offset * shrink
				var r: float = part[1] * shrink
				if pass_k == 0:
					_front.draw_circle(c, r + 5.0, OUT)
				else:
					_front.draw_circle(c, r, Color("5cb85c"))
					_front.draw_circle(c + Vector2(-10, -12) * shrink, r * 0.45, Color("8ad66e"))
		for berry: Vector2 in [Vector2(-40, -6), Vector2(8, -40), Vector2(40, 10), Vector2(-14, 24)]:
			if signf(berry.x) == side:
				_front.draw_circle(half + berry * shrink, 6.0, Color("ff6b8a"))


# Yaprak yığını: renkli yapraklar; kalkınca dört yana savrulur
func _draw_leaves(at: Vector2, t: float) -> void:
	var colors := [Color("e8913a"), Color("f05a5a"), Color("ffc94d"), Color("c8642e")]
	for k in 11:
		var dir := Vector2.from_angle(k * 2.4)
		var base := Vector2(dir.x * 62.0 * fmod(k * 0.37, 1.0), dir.y * 20.0 * fmod(k * 0.53, 1.0) - (8.0 if k > 6 else 0.0))
		var p := at + base + Vector2(dir.x * 120.0, -60.0 + absf(dir.y) * 30.0) * t
		var alpha := 1.0 - t
		var leaf := PackedVector2Array()
		var angle := k * 1.3 + t * 3.0
		for j in 10:
			var a := TAU * j / 10.0
			leaf.append(p + Vector2(cos(a) * 26.0, sin(a) * 13.0).rotated(angle))
		_front.draw_colored_polygon(leaf, Color(OUT, alpha))
		var inner := PackedVector2Array()
		for j in 10:
			var a := TAU * j / 10.0
			inner.append(p + Vector2(cos(a) * 22.0, sin(a) * 9.5).rotated(angle))
		_front.draw_colored_polygon(inner, Color(colors[k % colors.size()], alpha))


# Kelebek: örtüden yukarı doğru dalgalanarak uçar, kanat çırpar
func _draw_butterfly(from: Vector2, t: float) -> void:
	var p := from + Vector2(t * 140.0 + sin(t * 5.0) * 30.0, -t * 170.0)
	var alpha := clampf(3.0 - t, 0.0, 1.0)
	var flap := absf(sin(t * 18.0))
	for side in [-1.0, 1.0]:
		for wing: Array in [[Vector2(16, -10), Vector2(17, 13), Color("ff8fc0")], [Vector2(12, 10), Vector2(11, 9), Color("ffd23f")]]:
			var c: Vector2 = p + Vector2(side * wing[0].x * (0.4 + 0.6 * flap), wing[0].y)
			var r: Vector2 = wing[1] * Vector2(0.4 + 0.6 * flap, 1.0)
			_ellipse(_front, c, r + Vector2(3, 3), Color(OUT, alpha))
			_ellipse(_front, c, r, Color(wing[2], alpha))
	_ellipse(_front, p, Vector2(4, 13), Color(OUT, alpha))


# Kurbağa: örtünün yanına zıplar, oturur, gözlerini kırpar; sonra solar
func _draw_frog(from: Vector2, t: float) -> void:
	var hop := clampf(t / 0.6, 0.0, 1.0)
	var p := from + Vector2(100.0 * hop, 30.0 * hop - sin(hop * PI) * 90.0)
	var alpha := clampf(3.0 - t, 0.0, 1.0)
	var green := Color("6fd05a")
	_ellipse(_front, p, Vector2(40, 28), Color(OUT, alpha))
	_ellipse(_front, p, Vector2(36, 24), Color(green, alpha))
	_ellipse(_front, p + Vector2(0, 8), Vector2(20, 12), Color(Color("c8f0a8"), alpha))
	for side in [-1.0, 1.0]:
		var eye := p + Vector2(side * 18.0, -24.0)
		_front.draw_circle(eye, 14.0, Color(OUT, alpha))
		_front.draw_circle(eye, 11.0, Color(green, alpha))
		var blink := fmod(t, 1.4) > 1.25
		if blink:
			_front.draw_line(eye + Vector2(-6, 0), eye + Vector2(6, 0), Color(OUT, alpha), 3.0, true)
		else:
			_front.draw_circle(eye, 6.5, Color(1, 1, 1, alpha))
			_front.draw_circle(eye + Vector2(1, 1), 3.5, Color(OUT, alpha))
	_front.draw_arc(p + Vector2(0, -4), 14.0, 0.3, PI - 0.3, 10, Color(OUT, alpha), 3.0, true)


# Büyüteç: yeşil çerçeveli cam, aşağıda tahta sap; ipucunun üstünde kalınca çerçevede altın dolum
func _draw_lens() -> void:
	var r := Settings.LENS_RADIUS
	var handle_dir := Vector2(0.35, 1.0).normalized()
	var a := handle_dir * (r + 4.0)
	var b := handle_dir * (r + 70.0)
	_lens_node.draw_line(a, b, OUT, 30.0, true)
	_lens_node.draw_line(a, b, Color("b0703a"), 20.0, true)
	_lens_node.draw_circle(b, 15.0, OUT)
	_lens_node.draw_circle(b, 10.0, Color("b0703a"))
	_lens_node.draw_circle(Vector2.ZERO, r, Color(0.85, 0.95, 1.0, 0.16))
	_lens_node.draw_arc(Vector2.ZERO, r + 6.0, 0.0, TAU, 48, OUT, 20.0, true)
	_lens_node.draw_arc(Vector2.ZERO, r + 6.0, 0.0, TAU, 48, Color("3fae9c"), 11.0, true)
	_lens_node.draw_arc(Vector2.ZERO, r - 16.0, -2.6, -1.7, 10, Color(1, 1, 1, 0.75), 7.0, true)
	var progress := 0.0
	for k in _dwell.size():
		progress = maxf(progress, _dwell[k] / Settings.FIND_TIME)
	if progress > 0.02:
		_lens_node.draw_arc(Vector2.ZERO, r + 6.0, -PI / 2.0, -PI / 2.0 + TAU * minf(progress, 1.0), 40, Color("ffcf4d"), 11.0, true)


# --- Park (statik: şüpheli sırası ve buluş da çizer) ---

static func draw_park(ci: CanvasItem, view: Rect2) -> void:
	var horizon := Settings.HORIZON_Y
	# Gökyüzü
	var bands := 10
	for k in bands:
		var y0 := lerpf(view.position.y, horizon, float(k) / bands)
		var y1 := lerpf(view.position.y, horizon, float(k + 1) / bands)
		ci.draw_rect(Rect2(view.position.x, y0, view.size.x, y1 - y0 + 1.0), Color("8fd0ff").lerp(Color("dff3ff"), float(k) / bands))
	ci.draw_circle(Vector2(1010, 120), 52.0, Color(1.0, 0.93, 0.55, 0.5))
	ci.draw_circle(Vector2(1010, 120), 40.0, Color("ffe066"))
	for cloud: Vector2 in [Vector2(250, 200), Vector2(760, 230), Vector2(1250, 180), Vector2(-150, 220)]:
		for puff: Array in [[Vector2(-38, 6), 26.0], [Vector2(0, -6), 34.0], [Vector2(40, 6), 26.0]]:
			ci.draw_circle(cloud + puff[0], puff[1], Color(1, 1, 1, 0.9))
	# Uzak tepeler (ekran genişliğince tekrarlanır)
	var x0 := floorf(view.position.x / 420.0) * 420.0
	var x := x0
	while x < view.end.x:
		_hill(ci, Vector2(x + 210.0, horizon + 40.0), Vector2(280, 110), Color("a6dc86"))
		x += 420.0
	x = x0 - 210.0
	while x < view.end.x:
		_hill(ci, Vector2(x + 210.0, horizon + 60.0), Vector2(240, 80), Color("94d273"))
		x += 420.0
	# Ağaçlar ufukta
	x = floorf(view.position.x / 300.0) * 300.0 + 60.0
	while x < view.end.x:
		var tree := Vector2(x, horizon + 6.0)
		ci.draw_rect(Rect2(tree.x - 11.0, tree.y - 70.0, 22.0, 70.0), Color("9a6a43"))
		ci.draw_circle(tree + Vector2(0, -98), 52.0, Color("4fa84a"))
		ci.draw_circle(tree + Vector2(-28, -76), 36.0, Color("5cb85c"))
		ci.draw_circle(tree + Vector2(30, -80), 38.0, Color("5cb85c"))
		ci.draw_circle(tree + Vector2(-14, -118), 20.0, Color(1, 1, 1, 0.12))
		x += 300.0
	# Çimen
	ci.draw_rect(Rect2(view.position.x, horizon, view.size.x, view.end.y - horizon), Color("8fd46a"))
	ci.draw_rect(Rect2(view.position.x, horizon, view.size.x, 14.0), Color("7cc65a"))
	# Kum yol: alttan ufka kıvrılır
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for k in 13:
		var t := k / 12.0
		var path_y := lerpf(view.end.y + 10.0, horizon + 8.0, t)
		var cx := lerpf(640.0, 860.0, t * t) + sin(t * PI) * -60.0
		var half := lerpf(150.0, 26.0, t)
		left.append(Vector2(cx - half, path_y))
		right.append(Vector2(cx + half, path_y))
	right.reverse()
	ci.draw_colored_polygon(left + right, Color("f2d9a0"))
	# Çiçekler ve çimen tutamları (yeri sabit, ekran genişliğince)
	var gx := floorf(view.position.x / 90.0) * 90.0
	var row := 0
	var y := horizon + 50.0
	while y < view.end.y:
		x = gx + (45.0 if row % 2 == 1 else 0.0)
		while x < view.end.x:
			var h := absf(sin(x * 12.9898 + y * 78.233) * 43758.5453)
			h -= floorf(h)
			var p := Vector2(x + h * 50.0, y + h * 20.0)
			if h < 0.18:
				var petal: Color = [Color("ffffff"), Color("ffd6e8"), Color("fff1b0")][int(h * 100.0) % 3]
				for j in 5:
					ci.draw_circle(p + Vector2.from_angle(j * TAU / 5.0) * 6.0, 5.0, petal)
				ci.draw_circle(p, 4.0, Color("ffcc4d"))
			elif h < 0.6:
				ci.draw_line(p, p + Vector2(-5, -12), Color("6cb94e"), 3.0, true)
				ci.draw_line(p, p + Vector2(4, -14), Color("6cb94e"), 3.0, true)
			x += 90.0
		y += 70.0
		row += 1


static func _hill(ci: CanvasItem, center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for k in 25:
		var a := PI + PI * k / 24.0
		points.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	ci.draw_colored_polygon(points, color)


static func _ellipse(ci: CanvasItem, center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for k in 20:
		var a := TAU * k / 20.0
		points.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	ci.draw_colored_polygon(points, color)
