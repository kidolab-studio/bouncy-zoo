extends Node2D
# Mercan bahçesi (Corals): kumda renkli yuvalar (beds: kesik çizgili renkli halka, içinde o rengin mercanının soluk
# gölgesi) ve öbür yanda kumda bekleyen yavru mercanlar (pieces). Her rengin kendi biçimi var (dallı, beyin, yelpaze,
# boru, top), renk ayırmakta zorlanan çocuk biçimden de eşleyebilir. Çocuk her yavruyu aynı renkteki yuvaya sürükler:
# doğruysa saksısından çıkıp yuvaya oturur, büyür (plant); yanlışsa sallanıp yerine döner (send_home). Yavrular küçük
# kil saksılarda durur (dipteki süs mercanlarıyla karışmasın). Düğümün yeri görev yeri (site);
# noktalar ona göre (dünyada).

const Settings := preload("res://oyunlar/hayvan_denizaltisi/ayarlar.gd")
const OUT := Color("3b2f6b")
## Saksının boyu (mercan boyunun katı)
const POT := 0.3

## Yavru mercan: kendini çizer (taban noktası düğümün yeri)
class Piece extends Node2D:
	var color: Color = Color.WHITE
	var shape: int = 0
	var size: float = 90.0
	var potted: bool = true

	func _draw() -> void:
		Piece.draw_coral(self, Vector2.ZERO, size, shape, color, OUT, 1.0)
		if potted:
			# Kil saksı (mercanın tabanı saksının ağzında)
			var h := size * 0.3
			var pot := PackedVector2Array([Vector2(-size * 0.27, -h * 0.1), Vector2(size * 0.27, -h * 0.1),
				Vector2(size * 0.2, h), Vector2(-size * 0.2, h)])
			draw_colored_polygon(pot, Color("e98a5a"))
			pot.append(pot[0])
			draw_polyline(pot, OUT, size * 0.045, true)
			draw_rect(Rect2(-size * 0.31, -h * 0.25, size * 0.62, h * 0.32), Color("f4a77a"))
			draw_rect(Rect2(-size * 0.31, -h * 0.25, size * 0.62, h * 0.32), OUT, false, size * 0.045)

	## Mercan çizimi (base: tabanın ortası; size: boyu; alpha: soluk gölge için)
	static func draw_coral(canvas: CanvasItem, base: Vector2, size: float, shape: int, fill: Color, line: Color, alpha: float) -> void:
		fill.a *= alpha
		line.a *= alpha
		var w := size * 0.07
		match shape:
			0:  # dallı
				for b in [[-0.5, 0.8], [0.0, 1.0], [0.45, 0.75]]:
					var tip: Vector2 = base + Vector2.UP.rotated(b[0]) * size * float(b[1])
					canvas.draw_line(base, tip, line, w * 2.6, true)
					Cizim.daire(canvas, tip, w * 1.6, line)
				for b in [[-0.5, 0.8], [0.0, 1.0], [0.45, 0.75]]:
					var tip: Vector2 = base + Vector2.UP.rotated(b[0]) * size * float(b[1])
					canvas.draw_line(base, tip, fill, w * 1.5, true)
					Cizim.daire(canvas, tip, w * 1.05, fill.lightened(0.25))
			1:  # beyin (yuvarlak, kıvrımlı)
				var c := base + Vector2(0.0, -size * 0.36)
				_ellipse(canvas, c, Vector2(size * 0.5, size * 0.38) + Vector2.ONE * w * 0.6, line)
				_ellipse(canvas, c, Vector2(size * 0.5, size * 0.38), fill)
				for k in 3:
					canvas.draw_arc(c + Vector2(0.0, size * (0.12 - k * 0.1)), size * (0.36 - k * 0.09), PI * 1.1, PI * 1.9, 12,
						fill.darkened(0.25), w * 0.6, true)
			2:  # yelpaze
				var fan := PackedVector2Array([base + Vector2(0.0, -size * 0.12)])
				for k in 17:
					var a := -PI * 0.86 + PI * 0.72 * k / 16.0
					fan.append(base + Vector2(0.0, -size * 0.12) + Vector2(cos(a), sin(a)) * size * (0.86 + 0.05 * sin(k * 1.7)))
				canvas.draw_colored_polygon(fan, fill)
				for k in range(2, 16, 3):
					canvas.draw_line(fan[0], fan[k], fill.darkened(0.22), w * 0.5, true)
				fan.append(fan[0])
				canvas.draw_polyline(fan, line, w * 0.7, true)
				canvas.draw_line(base, base + Vector2(0.0, -size * 0.12), line, w * 1.6, true)
			3:  # borular
				for b in [[-0.26, 0.62], [0.0, 0.92], [0.26, 0.72]]:
					var x := float(b[0]) * size
					var top := base + Vector2(x, -size * float(b[1]))
					canvas.draw_line(base + Vector2(x, 0.0), top, line, w * 2.9, true)
					canvas.draw_line(base + Vector2(x, 0.0), top, fill, w * 1.9, true)
					_ellipse(canvas, top, Vector2(w * 1.45, w * 0.7), line)
					_ellipse(canvas, top, Vector2(w * 0.9, w * 0.4), fill.darkened(0.35))
			_:  # top kümesi
				for b in [[-0.24, -0.2, 0.22], [0.24, -0.2, 0.22], [0.0, -0.5, 0.24], [-0.2, -0.78, 0.17], [0.22, -0.74, 0.15]]:
					var c := base + Vector2(float(b[0]), float(b[1])) * size
					Cizim.daire(canvas, c, float(b[2]) * size + w * 0.6, line)
				for b in [[-0.24, -0.2, 0.22], [0.24, -0.2, 0.22], [0.0, -0.5, 0.24], [-0.2, -0.78, 0.17], [0.22, -0.74, 0.15]]:
					var c := base + Vector2(float(b[0]), float(b[1])) * size
					Cizim.daire(canvas, c, float(b[2]) * size, fill)
					Cizim.daire(canvas, c + Vector2(-0.3, -0.35) * float(b[2]) * size, float(b[2]) * size * 0.3, fill.lightened(0.35))

	static func _ellipse(canvas: CanvasItem, center: Vector2, radius: Vector2, color: Color) -> void:
		var pts := PackedVector2Array()
		for k in 28:
			var a := TAU * k / 28.0
			pts.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
		canvas.draw_colored_polygon(pts, color)


var ids: Array[String] = []              # yavru mercanların renkleri
var bed_ids: Array[String] = []          # yuvaların renkleri
var homes: Array[Vector2] = []           # yavruların kumdaki yeri (düğüme göre)
var beds: Array[Vector2] = []            # yuvaların yeri (düğüme göre; mercanın tabanı)
var filled: Array[bool] = []             # yuva dolu mu
var planted: Array[int] = []             # yavrunun oturduğu yuva (-1: oturmadı)
var pieces: Array[Piece] = []
var size: float = 90.0
var sand: Color = Color("e0bf82")       # yuvaların kumu (dalışın temasından)

var _held: int = -1
var _time: float = 0.0


## Bahçeyi kurar. colors: yavruların renkleri, bed_colors: yuvaların renkleri (aynı renkler, başka sırada)
func setup(colors: Array, bed_colors: Array, piece_points: Array, bed_points: Array, coral_size: float) -> void:
	for p in pieces:
		p.queue_free()
	pieces.clear()
	ids.assign(colors)
	bed_ids.assign(bed_colors)
	homes.assign(piece_points)
	beds.assign(bed_points)
	size = coral_size
	filled.clear()
	planted.clear()
	_held = -1
	for j in beds.size():
		filled.append(false)
	for i in ids.size():
		var piece := Piece.new()
		piece.color = Settings.CORAL_COLORS[ids[i]]
		piece.shape = Settings.CORAL_COLORS.keys().find(ids[i])
		piece.size = size
		piece.position = homes[i]
		add_child(piece)
		pieces.append(piece)
		planted.append(-1)
	queue_redraw()


func remaining() -> int:
	return planted.count(-1)


## Sıradaki (oturmamış) ilk yavru; yoksa -1
func first() -> int:
	return planted.find(-1)


## Yavrunun rengindeki boş yuva; yoksa -1
func matching_bed(i: int) -> int:
	for j in beds.size():
		if not filled[j] and bed_ids[j] == ids[i]:
			return j
	return -1


## Yavrunun ortası (ekranda)
func piece_global(i: int) -> Vector2:
	return pieces[i].global_position + Vector2(0.0, -size * 0.45)


## Yuvanın ortası (ekranda)
func bed_global(j: int) -> Vector2:
	return to_global(beds[j] + Vector2(0.0, -size * 0.4))


## point'teki (ekranda) oturmamış yavru; yoksa -1
func piece_at(point: Vector2) -> int:
	var best := -1
	var best_d := size * 0.75
	for i in pieces.size():
		if planted[i] >= 0:
			continue
		var d := piece_global(i).distance_to(point)
		if d < best_d:
			best = i
			best_d = d
	return best


## point'e (ekranda) en yakın boş yuva (reach içinde); yoksa -1
func bed_at(point: Vector2, reach: float) -> int:
	var best := -1
	var best_d := reach
	for j in beds.size():
		if filled[j]:
			continue
		var d := bed_global(j).distance_to(point)
		if d < best_d:
			best = j
			best_d = d
	return best


## Tutuldu: biraz büyür, öne geçer
func grab(i: int) -> void:
	_held = i
	pieces[i].z_index = 2
	var tween := pieces[i].create_tween()
	tween.tween_property(pieces[i], "scale", Vector2.ONE * 1.15, 0.1)


## Parmağın yeri (ekranda): yavrunun ortası oraya gelir
func move_to(i: int, point_global: Vector2) -> void:
	pieces[i].global_position = point_global + Vector2(0.0, size * 0.45)


## Yerine döner (wrong: yanlış yuva; önce sallanır)
func send_home(i: int, wrong: bool = false) -> void:
	_held = -1
	var piece := pieces[i]
	var tween := piece.create_tween()
	if wrong:
		tween.tween_property(piece, "rotation", 0.25, 0.06)
		tween.tween_property(piece, "rotation", -0.25, 0.1)
		tween.tween_property(piece, "rotation", 0.0, 0.06)
	tween.tween_property(piece, "scale", Vector2.ONE, 0.12)
	tween.tween_property(piece, "position", homes[i], 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: piece.z_index = 0)


## Doğru yuva: yavru yuvaya oturur ve büyür
func plant(i: int, j: int) -> void:
	_held = -1
	planted[i] = j
	filled[j] = true
	var piece := pieces[i]
	piece.potted = false
	piece.queue_redraw()
	var tween := piece.create_tween()
	tween.tween_property(piece, "position", beds[j], 0.18).set_trans(Tween.TRANS_SINE)
	tween.tween_property(piece, "scale", Vector2.ONE * 1.45, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: piece.z_index = 0)
	queue_redraw()


## Boşta: yavru kıpırdar
func wiggle(i: int) -> void:
	if i < 0 or i == _held:
		return
	var piece := pieces[i]
	var tween := piece.create_tween()
	tween.tween_property(piece, "rotation", 0.18, 0.1)
	tween.tween_property(piece, "rotation", -0.18, 0.16)
	tween.tween_property(piece, "rotation", 0.0, 0.1)


func _process(delta: float) -> void:
	_time += delta
	# Oturmamış yavrular hafifçe sallanır (akıntıda gibi)
	for i in pieces.size():
		if i != _held and planted[i] < 0:
			pieces[i].skew = sin(_time * 1.8 + i) * 0.06
		else:
			pieces[i].skew = 0.0
	if not beds.is_empty():
		queue_redraw()


func _draw() -> void:
	# Yuvalar: kum tümseği, kesik çizgili renkli halka, içinde mercanın soluk gölgesi (dolunca çizilmez)
	var keys: Array = Settings.CORAL_COLORS.keys()
	for j in beds.size():
		var base := beds[j]
		var color: Color = Settings.CORAL_COLORS[bed_ids[j]]
		Piece._ellipse(self, base + Vector2(0.0, 4.0), Vector2(size * 0.62, size * 0.2) + Vector2.ONE * 3.0, OUT)
		Piece._ellipse(self, base + Vector2(0.0, 4.0), Vector2(size * 0.62, size * 0.2), sand)
		if filled[j]:
			continue
		var pulse := 0.75 + 0.25 * sin(_time * 3.0 + j)
		for k in 12:
			var a := TAU * k / 12.0 + _time * 0.4
			var p0 := base + Vector2(0.0, 4.0) + Vector2(cos(a) * size * 0.5, sin(a) * size * 0.14)
			var p1 := base + Vector2(0.0, 4.0) + Vector2(cos(a + 0.3) * size * 0.5, sin(a + 0.3) * size * 0.14)
			draw_line(p0, p1, Color(color, pulse), size * 0.075, true)
		Piece.draw_coral(self, base, size, keys.find(bed_ids[j]), color, color.darkened(0.3), 0.5)
