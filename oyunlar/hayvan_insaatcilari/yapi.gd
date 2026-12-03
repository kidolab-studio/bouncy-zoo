extends Node2D
# Şantiyede yapılan yapı (Building): kodla, katmanlarla çizilir. Düğümün merkezi yapının ortasında zemin çizgisi;
# u = size / 2, y yukarı doğru eksi. Tuğla ev adım adım:
#   çukur (dig: toprak kazıldıkça derinleşir, solda toprak yığını büyür) → temel (found: beton çukuru doldurur, zeminin
#   biraz üstünde düz bir taban olur) → duvar (rows: alttan üste tuğla sıraları, her sıranın rengi) → pencereler
#   (window_slots: yuvalara oturan pencereler) → kapı (door: boyu) → çatı (roof: şekli; vinçle iner) → boya (paint:
#   çatı soldan sağa boyanır, renk paint_color).
# ghost: sırası gelen parçanın yeri yarı saydam beyaz görünür (çocuk nereye koyacağını görsün). Bitince pencereler yanar
# (lit), hayvan girerken kapı açılır (door_open). Sipariş balonu da bunu kullanır: show_finished(sipariş).
# Pencere ve kapı görselleri raftaki aletlerle aynı SVG'ler; tuğla sırası ve çatı kodla çizilir (svg_uret.py aynı
# formüllerle çizer).

const Settings := preload("res://oyunlar/hayvan_insaatcilari/ayarlar.gd")

const OUT := Color("3b2f6b")
const DIRT := Color("b9835a")
const DIRT_DARK := Color("7e5236")
const CONCRETE := Color("c3c7d3")
const CONCRETE_DARK := Color("9298ab")
const MORTAR := Color("f1eadf")
const ROOF_BARE := Color("e6d6bb")
const ROOF_BARE_DARK := Color("c4ae8c")
const GLOW := Color("ffe27a")
const FLAG := Color("ff8a3d")
## Çukur (u biriminde): üstteki ve dipteki yarım genişlik, derinlik
const PIT_HALF := 0.84
const PIT_HALF_BOTTOM := 0.66
const PIT_DEPTH := 0.3
## Temel: yarım genişlik ve üst kenarı (zeminin biraz üstünde)
const SLAB_HALF := 0.88
const SLAB_TOP := -0.1
## Duvar: yarım genişlik ve bir tuğla sırasının yüksekliği (tuğla sırası görseli de bu oranda)
const WALL_HALF := 0.75
const ROW_H := 0.275
## Pencere: yuvaların ortaları ve boyu
const WINDOW_SLOTS: Array[Vector2] = [Vector2(-0.5, -0.86), Vector2(0.5, -0.86), Vector2(-0.5, -0.42), Vector2(0.5, -0.42)]
const WINDOW_SIZE := 0.4
## Kapı görsellerinin tuvali (en büyük kapının boyunda; kapı tuvalin altında durur) ve kapıların görünen boyu
const DOOR_CANVAS := Vector2(0.6, 0.94)
const DOOR_BOTTOM := 0.97
const DOOR_SIZES := {"kucuk": Vector2(0.3, 0.46), "orta": Vector2(0.42, 0.68), "buyuk": Vector2(0.56, 0.88)}
## Çatı: yarım genişlik; görselinin tuvali (çatının tabanı tuvalin DOOR_BOTTOM'unda değil ROOF_BASE oranında)
const ROOF_HALF := 0.98
const ROOF_CANVAS_H := 0.8
const ROOF_BASE := 0.94

var size: float = 340.0
var building: String = "tugla"
var dig: float = 0.0
var found: float = 0.0
var rows: Array[String] = []
var window_shape: String = "kare"
var window_count: int = 2
var window_slots: Array[int] = []
var door: String = ""
var roof: String = ""
var paint: float = 0.0
var paint_color: String = "kirmizi"
var lit: float = 0.0
var door_open: float = 0.0
## Mikserin oluğu (ekranda): beton buradan çukura akar; INF: akmıyor
var stream_from: Vector2 = Vector2.INF
## Sırası gelen parça: "", "pit", "wall", "windows", "door", "roof", "paint"
var ghost: String = ""

var _time: float = 0.0
var _textures := {}                   # çizimde kullanılan görseller (çizim komutu dokuyu tutmaz, burada tutulur)


func setup(building_size: float) -> void:
	size = building_size
	queue_redraw()


## Siparişin yapısı boş arsadan başlar
func begin(order: Dictionary) -> void:
	building = order["building"]
	dig = 0.0
	found = 0.0
	rows.clear()
	window_shape = order["window"]
	window_count = int(order["windows"])
	window_slots.clear()
	door = ""
	roof = ""
	paint = 0.0
	paint_color = order["color"]
	lit = 0.0
	door_open = 0.0
	ghost = ""
	queue_redraw()


## Bitmiş hali (sipariş balonu)
func show_finished(order: Dictionary) -> void:
	begin(order)
	dig = 1.0
	found = 1.0
	rows.assign(order["pattern"])
	for i in window_count:
		window_slots.append(i)
	door = order["door"]
	roof = order["roof"]
	paint = 1.0


## Haritada ve kayıtta yapının hali
func to_dict() -> Dictionary:
	return {"building": building, "rows": rows.duplicate(), "window": window_shape, "slots": window_slots.duplicate(),
		"door": door, "roof": roof, "color": paint_color}


func from_dict(item: Dictionary) -> void:
	building = item.get("building", "tugla")
	dig = 1.0
	found = 1.0
	rows.assign(item.get("rows", []))
	window_shape = item.get("window", "kare")
	window_slots.assign(item.get("slots", []))
	window_count = window_slots.size()
	door = item.get("door", "")
	roof = item.get("roof", "")
	paint_color = item.get("color", "kirmizi")
	paint = 1.0
	queue_redraw()


# --- Sorgular (ekran koordinatı) ---

func unit() -> float:
	return size / 2.0 * global_scale.y


func _u(p: Vector2) -> Vector2:
	return to_global(p * size / 2.0)


## Nokta yapının çevresinde mi (margin: cömertlik)
func contains(point: Vector2, margin: float = 1.0) -> bool:
	var p := to_local(point) / (size / 2.0)
	return absf(p.x) <= 1.0 * margin and p.y >= wall_top() - 0.9 * margin and p.y <= 0.45 * margin


func wall_top() -> float:
	return SLAB_TOP - Settings.WALL_ROWS * ROW_H


func pit_global() -> Vector2:
	return _u(Vector2(0.0, PIT_DEPTH * 0.3))


## Nokta çukurun üstünde mi (yatayda çukurun genişliği, dikeyde zeminin biraz altından yukarısı; above: yukarı uzanım)
func over_pit(point: Vector2, above: float) -> bool:
	var p := to_local(point) / (size / 2.0)
	return absf(p.x) <= PIT_HALF + 0.1 and p.y <= PIT_DEPTH + 0.15 and p.y >= -above


func next_row_global() -> Vector2:
	return _u(Vector2(0.0, SLAB_TOP - (rows.size() + 0.5) * ROW_H))


func wall_center_global() -> Vector2:
	return _u(Vector2(0.0, (SLAB_TOP + wall_top()) / 2.0))


func window_global(slot: int) -> Vector2:
	return _u(WINDOW_SLOTS[slot])


## İlk boş pencere yuvası (yoksa -1)
func free_window() -> int:
	for i in window_count:
		if not i in window_slots:
			return i
	return -1


## Noktaya en yakın boş pencere yuvası (reach x u uzaklıkta değilse -1)
func nearest_free_window(point: Vector2, reach: float) -> int:
	var best := -1
	var best_d := reach * unit()
	for i in window_count:
		if i in window_slots:
			continue
		var d := point.distance_to(window_global(i))
		if d <= best_d:
			best = i
			best_d = d
	return best


func door_global(door_size: String = "") -> Vector2:
	var s: Vector2 = DOOR_SIZES.get(door if door_size == "" else door_size, DOOR_SIZES["orta"])
	return _u(Vector2(0.0, SLAB_TOP - s.y / 2.0))


## Kapının alt kenarının ortası (kapı görselinin uç noktası buraya oturur)
func door_base_global() -> Vector2:
	return _u(Vector2(0.0, SLAB_TOP))


## Kapının yerine yakın mı (cömert: kapı yerinin çevresi)
func near_door(point: Vector2, reach: float) -> bool:
	return point.distance_to(_u(Vector2(0.0, SLAB_TOP - 0.3))) <= reach * unit()


## Çatının oturduğu yer (duvarın tepesinin ortası)
func roof_global() -> Vector2:
	return _u(Vector2(0.0, wall_top()))


## Çatının ortası (boyanırken)
func roof_center_global() -> Vector2:
	return _u(Vector2(0.0, wall_top() - 0.3))


## Nokta çatının üstünde mi (cömert)
func over_roof(point: Vector2, margin: float = 1.0) -> bool:
	var p := to_local(point) / (size / 2.0)
	return absf(p.x) <= (ROOF_HALF + 0.05) * margin and p.y <= wall_top() + 0.12 * margin and p.y >= wall_top() - 0.8 * margin


# --- Çizim ---

## Çatının çokgeni (u biriminde, tabanın ortasına göre; svg_uret.py roof_points ile aynı)
static func roof_points(shape: String) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match shape:
		"ucgen":
			pts = PackedVector2Array([Vector2(-ROOF_HALF, 0.0), Vector2(0.0, -0.72), Vector2(ROOF_HALF, 0.0)])
		"kubbe":
			for k in 33:
				var a := PI + PI * k / 32.0
				pts.append(Vector2(cos(a) * ROOF_HALF, sin(a) * 0.66))
		_:
			pts = PackedVector2Array([Vector2(-ROOF_HALF, 0.0), Vector2(-ROOF_HALF, -0.24), Vector2(ROOF_HALF, -0.24), Vector2(ROOF_HALF, 0.0)])
	return pts


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var u := size / 2.0
	_draw_pile(u)
	if found < 1.0:
		_draw_pit(u)
	_draw_concrete(u)
	_draw_stream(u)
	for i in rows.size():
		_draw_row(u, i, rows[i])
	for slot in window_slots:
		_draw_window(u, slot)
	if door != "":
		_draw_door(u)
	if roof != "":
		_draw_roof(u)
	_draw_ghost(u)


# Kazılan toprak solda yığılır; beton dökülürken kaybolur
func _draw_pile(u: float) -> void:
	var amount := dig * (1.0 - found)
	if amount <= 0.01:
		return
	var c := Vector2(-1.18, 0.02) * u
	var r := Vector2(0.3 + 0.12 * amount, 0.3 * amount) * u
	var pts := PackedVector2Array()
	for k in 17:
		var a := PI + PI * k / 16.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y * (1.0 + 0.08 * sin(k * 2.3))))
	draw_colored_polygon(pts, DIRT)
	draw_polyline(pts, OUT, 4.0, true)
	for k in 4:
		draw_circle(c + Vector2((-0.5 + k * 0.33) * r.x, -r.y * 0.35), u * 0.025, DIRT_DARK)


# Çukur: kazıldıkça derinleşen koyu toprak; kazılmamışken köşelerde turuncu bayraklı işaret
func _draw_pit(u: float) -> void:
	if dig > 0.01:
		var depth := PIT_DEPTH * dig
		var half_bottom := lerpf(PIT_HALF, PIT_HALF_BOTTOM, dig)
		var pts := PackedVector2Array([Vector2(-PIT_HALF, 0.0) * u, Vector2(PIT_HALF, 0.0) * u,
			Vector2(half_bottom, depth) * u, Vector2(-half_bottom, depth) * u])
		draw_colored_polygon(pts, DIRT_DARK)
		pts.append(pts[0])
		draw_polyline(pts, OUT, 4.0, true)


func _draw_concrete(u: float) -> void:
	if found <= 0.0:
		return
	var level := lerpf(PIT_DEPTH, SLAB_TOP, found)
	# Çukurun içindeki beton
	var top := maxf(level, 0.0)
	if top < PIT_DEPTH:
		var half_top := lerpf(PIT_HALF, PIT_HALF_BOTTOM, top / PIT_DEPTH)
		var pts := PackedVector2Array([Vector2(-half_top, top) * u, Vector2(half_top, top) * u,
			Vector2(PIT_HALF_BOTTOM, PIT_DEPTH) * u, Vector2(-PIT_HALF_BOTTOM, PIT_DEPTH) * u])
		draw_colored_polygon(pts, CONCRETE)
	# Zeminin üstüne çıkan düz taban
	if level < 0.0:
		var rect := Rect2(Vector2(-SLAB_HALF, level) * u, Vector2(SLAB_HALF * 2.0, -level) * u)
		_box(rect, CONCRETE, OUT, 4.0, u * 0.03)
		draw_line(rect.position + Vector2(u * 0.08, u * 0.035), Vector2(rect.end.x - u * 0.5, rect.position.y + u * 0.035), Color(1, 1, 1, 0.7), 4.0, true)


# Mikserden çukura akan koyu gri beton şeridi
func _draw_stream(u: float) -> void:
	if stream_from == Vector2.INF or found >= 1.0:
		return
	var from := to_local(stream_from)
	var level := lerpf(PIT_DEPTH, SLAB_TOP, found) * u
	var wave := sin(_time * 18.0) * u * 0.012
	draw_line(from, Vector2(from.x + wave, level), CONCRETE_DARK, u * 0.09, true)
	draw_line(from, Vector2(from.x + wave, level), CONCRETE, u * 0.05, true)
	draw_circle(Vector2(from.x, level), u * 0.07, CONCRETE)


func _draw_row(u: float, index: int, color: String) -> void:
	var y := SLAB_TOP - (index + 1) * ROW_H
	var rect := Rect2(Vector2(-WALL_HALF, y) * u, Vector2(WALL_HALF * 2.0, ROW_H) * u)
	draw_rect(rect, MORTAR)
	var colors: Array = Settings.BRICKS[color]
	var w := rect.size.x / 3.0
	for k in 3:
		var brick := Rect2(rect.position + Vector2(k * w, 0.0), Vector2(w, rect.size.y)).grow(-u * 0.018)
		_box(brick, colors[1], OUT, 3.5, u * 0.03)
		draw_line(brick.position + Vector2(u * 0.05, u * 0.045), Vector2(brick.end.x - u * 0.12, brick.position.y + u * 0.045), colors[0], 4.0, true)
	draw_rect(rect, OUT, false, 3.0, true)


func _draw_window(u: float, slot: int) -> void:
	var c := WINDOW_SLOTS[slot] * u
	var s := WINDOW_SIZE * u
	var rect := Rect2(c - Vector2(s, s) / 2.0, Vector2(s, s))
	if lit > 0.0:
		draw_circle(c, s * 0.75, Color(GLOW, 0.35 * lit))
	draw_texture_rect(_texture("pencere_" + window_shape), rect, false)
	if lit > 0.0:
		draw_circle(c, s * 0.28, Color(GLOW, 0.55 * lit))


func _draw_door(u: float) -> void:
	var canvas := Rect2(Vector2(-DOOR_CANVAS.x / 2.0, SLAB_TOP - DOOR_CANVAS.y * DOOR_BOTTOM) * u, DOOR_CANVAS * u)
	var s: Vector2 = DOOR_SIZES[door]
	var left := -s.x / 2.0 * u
	if door_open > 0.0:
		# İçerisi: sıcak ışık; kapı sol menteşesinde açılır (daralır)
		var inside := Rect2(Vector2(-s.x / 2.0, SLAB_TOP - s.y) * u, s * u).grow(-u * 0.02)
		draw_rect(inside, Color("ffd98a"))
		var sx := 1.0 - 0.85 * door_open
		canvas = Rect2(Vector2(left + (canvas.position.x - left) * sx, canvas.position.y), Vector2(canvas.size.x * sx, canvas.size.y))
	draw_texture_rect(_texture("kapi_" + door), canvas, false)


func _draw_roof(u: float) -> void:
	var base := Vector2(0.0, wall_top()) * u
	var pts := roof_points(roof)
	var poly := PackedVector2Array()
	for p in pts:
		poly.append(base + p * u)
	draw_colored_polygon(poly, ROOF_BARE)
	_shingles(poly, base, u, ROOF_BARE_DARK)
	if paint > 0.0:
		# Boya soldan sağa yayılır
		var colors: Array = Settings.PAINTS[paint_color]
		var x := (-ROOF_HALF - 0.05 + (ROOF_HALF * 2.0 + 0.1) * paint) * u
		var clip := PackedVector2Array([Vector2(-ROOF_HALF * u - 10.0, base.y - u), Vector2(x, base.y - u), Vector2(x, base.y + 10.0), Vector2(-ROOF_HALF * u - 10.0, base.y + 10.0)])
		for piece in Geometry2D.intersect_polygons(poly, clip):
			draw_colored_polygon(piece, colors[1])
			_shingles(piece, base, u, colors[2])
		if paint < 1.0:
			draw_line(Vector2(x, base.y - 0.75 * u), Vector2(x, base.y), Color(colors[2], 0.6), 3.0, true)
	var outline := poly.duplicate()
	outline.append(poly[0])
	draw_polyline(outline, OUT, 5.0, true)


# Çatı kiremit çizgileri (çokgenin içinde kalan yatay çizgiler)
func _shingles(poly: PackedVector2Array, base: Vector2, u: float, color: Color) -> void:
	for k in range(1, 4):
		var y := base.y - k * 0.17 * u
		var line := PackedVector2Array([Vector2(-ROOF_HALF * u - 5.0, y), Vector2(ROOF_HALF * u + 5.0, y)])
		for piece in Geometry2D.intersect_polyline_with_polygon(line, poly):
			if piece.size() >= 2:
				draw_line(piece[0] + Vector2(6.0, 0.0), piece[piece.size() - 1] - Vector2(6.0, 0.0), color, 4.0, true)


# Sırası gelen parçanın yeri: nabız gibi atan yarı saydam beyaz
func _draw_ghost(u: float) -> void:
	if ghost == "":
		return
	var a := 0.32 + 0.14 * sin(_time * 4.0)
	var fill := Color(1, 1, 1, a)
	var line := Color(1, 1, 1, a + 0.3)
	match ghost:
		"pit":
			var rect := Rect2(Vector2(-PIT_HALF, -0.04) * u, Vector2(PIT_HALF * 2.0, 0.14) * u)
			draw_rect(rect, fill)
			for x in [-PIT_HALF, PIT_HALF]:
				var foot := Vector2(x * u, 0.0)
				draw_line(foot, foot + Vector2(0.0, -0.32 * u), OUT, 5.0, true)
				var flag := PackedVector2Array([foot + Vector2(0.0, -0.32 * u), foot + Vector2(0.18 * u * signf(-x), -0.26 * u), foot + Vector2(0.0, -0.2 * u)])
				draw_colored_polygon(flag, FLAG)
				flag.append(flag[0])
				draw_polyline(flag, OUT, 3.0, true)
		"wall":
			if rows.size() < Settings.WALL_ROWS:
				var y := SLAB_TOP - (rows.size() + 1) * ROW_H
				var rect := Rect2(Vector2(-WALL_HALF, y) * u, Vector2(WALL_HALF * 2.0, ROW_H) * u)
				draw_rect(rect, fill)
				draw_rect(rect, line, false, 3.0, true)
		"windows":
			for i in window_count:
				if not i in window_slots:
					var c := WINDOW_SLOTS[i] * u
					var s := WINDOW_SIZE * u
					var rect := Rect2(c - Vector2(s, s) / 2.0, Vector2(s, s)).grow(-u * 0.03)
					draw_rect(rect, fill)
					draw_rect(rect, line, false, 3.0, true)
		"door":
			var s: Vector2 = DOOR_SIZES["orta"]
			var rect := Rect2(Vector2(-s.x / 2.0, SLAB_TOP - s.y) * u, s * u)
			draw_rect(rect, fill)
			draw_rect(rect, line, false, 3.0, true)
		"roof":
			# Şekli belli etmeden: çatının oturacağı şerit
			var rect := Rect2(Vector2(-ROOF_HALF, wall_top() - 0.16) * u, Vector2(ROOF_HALF * 2.0, 0.16) * u)
			draw_rect(rect, fill)
			draw_rect(rect, line, false, 3.0, true)


func _texture(id: String) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = Settings.texture(id)
	return _textures[id]


func _box(rect: Rect2, color: Color, border: Color, width: float, radius: float) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(int(width))
	box.set_corner_radius_all(int(radius))
	box.anti_aliasing = true
	draw_style_box(box, rect)
