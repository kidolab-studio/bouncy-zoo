extends "res://oyunlar/hayvan_insaatcilari/yapi.gd"
# Kasaba işi (Job): yapi.gd'yi genişletir; oyun ona evdeki gibi davranır (kazma dig + over_pit, dökme found + stream_from,
# çiviler nail_points / nail_hits, hayalet ghost), üstüne genel uçlar (düzleme smooth, boya paint, yuvalar slots).
# Düğümün merkezi işin ortasında zemin çizgisi; u = size / 2, y yukarı doğru eksi. İşler (ayarlar.gd JOBS):
#   yol    çakıllı yol silindirle düzlenir, asfalt olur (smooth: soldan sağa) → ortadaki çizgi boyanır (paint)
#   cit    dört direk yuvalarına → kuşaklar belirir, çiviler → çit boyanır
#   kopru  nehrin üstüne üç tahta vinçle → çiviler → korkuluk belirir, boyanır
#   agac   çukur → fidan (türü seçilir) → sulanınca (found) ağaç büyür
#   lamba  çukur → direk → ampul (rengi seçilir); bitince yanar (lit)
#   park   çimen silindirle düzlenir → üç yuvaya oyun eşyaları (serbest)
#   cesme  çukur → havuz (türü seçilir) → sulanınca havuz dolar, bitince fışkırır (lit)
#   cicek  toprak yatak kazılır → dört çiçek (serbest) → sulanınca açar
# Yuvalara konan parçalar raftaki aletlerin SVG'leriyle, aletin uç noktası yuvaya gelecek biçimde çizilir; yol, çimen,
# kuşaklar, nehir, ağaç, su kodla. Sipariş balonu da bunu kullanır: show_finished(sipariş).

const ROAD := Color("6e6a80")
const ROAD_DARK := Color("55516a")
const GRAVEL := Color("c9b48f")
const GRAVEL_DARK := Color("9c8763")
const LAWN := Color("7fd06a")
const LAWN_DARK := Color("5cb84c")
const WATER := Color("7cc8ff")
const WATER_DARK := Color("4c9fe0")
const SOIL := Color("8a5a36")
const WOOD_RAIL := Color("e8b679")
const TRUNK := Color("a8723f")
const LEAF := Color("6fcf5a")
const LEAF_DARK := Color("4e9e3e")
const PINE := Color("3fae5a")
const APPLE := Color("f05a5a")
const BULB_LIGHT := {"sari": Color("ffe27a"), "mavi": Color("9ed6ff"), "pembe": Color("ffb0d0")}
## Yol (u biriminde): ön kenar ve arka kenar (perspektif), yarım genişlikler, ortadaki çizginin yüksekliği
const ROAD_FRONT := 0.12
const ROAD_BACK := -0.3
const ROAD_HALF := 1.25
const ROAD_BACK_HALF := 1.05
const LINE_Y := -0.09
## Kazılan çukurlar: işe göre [ortası, yarım genişlik, derinlik]
const HOLES := {"agac": [0.0, 0.35, 0.2], "lamba": [0.0, 0.25, 0.18], "cesme": [0.0, 0.75, 0.18], "cicek": [0.0, 1.05, 0.12]}
## Yuvalar: parça → yerleri (aletin uç noktası buraya oturur)
const SLOTS := {
	"posts": [Vector2(-0.9, 0.0), Vector2(-0.3, 0.0), Vector2(0.3, 0.0), Vector2(0.9, 0.0)],
	"deck": [Vector2(-0.8, -0.03), Vector2(0.0, -0.03), Vector2(0.8, -0.03)],
	"tree": [Vector2(0.0, 0.0)],
	"post": [Vector2(0.0, 0.0)],
	"bulb": [Vector2(0.27, -1.17)],
	"park": [Vector2(-0.95, 0.0), Vector2(0.0, 0.0), Vector2(0.95, 0.0)],
	"basin": [Vector2(0.0, 0.0)],
	"flowers": [Vector2(-0.75, 0.0), Vector2(-0.25, 0.0), Vector2(0.25, 0.0), Vector2(0.75, 0.0)],
}
## Çit: kuşakların yüksekliği ve yarım genişliği; köprü: nehrin yarım genişliği ve korkuluğun yüksekliği
const RAILS := [-0.62, -0.3]
const FENCE_HALF := 1.02
const RIVER_HALF := 0.95
const BRIDGE_HALF := 1.2
const RAIL_Y := -0.5
## Çeşme havuzlarında suyun yüzeyi [yükseklik, yarım genişlik] ve fıskiyenin çıktığı yer
const BASIN_WATER := {"kase": [-0.43, 0.6], "kare": [-0.4, 0.56], "kat": [-0.29, 0.57]}
const BASIN_SPOUT := {"kase": -0.5, "kare": -0.48, "kat": -0.8}

var job: String = "yol"
## Yuvalara konanlar: parça → aletlerin adları ("" boş)
var slots: Dictionary = {}


# --- Kurulum ---

func begin(order: Dictionary) -> void:
	job = order["job"]
	building = "is"
	dig = 0.0
	found = 0.0
	smooth = 0.0
	paint = 0.0
	paint_color = order["color"]
	slots.clear()
	for st: Dictionary in Settings.JOBS[job]["steps"]:
		if st.has("part") and SLOTS.has(st["part"]):
			var empty: Array[String] = []
			for k in SLOTS[st["part"]].size():
				empty.append("")
			slots[st["part"]] = empty
	show_nails = false
	nail_hits.clear()
	for k in nail_points().size():
		nail_hits.append(0)
	lit = 0.0
	ghost = ""
	queue_redraw()


## Bitmiş hali (sipariş balonu; serbest yuvalarda seçeneklerin ilkleri)
func show_finished(order: Dictionary) -> void:
	begin(order)
	dig = 1.0
	found = 1.0
	smooth = 1.0
	paint = 1.0
	for st: Dictionary in Settings.JOBS[job]["steps"]:
		var part: String = st.get("part", "")
		if not slots.has(part):
			continue
		for k in slots[part].size():
			if st.has("tool"):
				slots[part][k] = st["tool"]
			elif st.has("free"):
				var values: Array = Settings.FREE[st["free"]]
				slots[part][k] = st["prefix"] + values[k % values.size()]
			else:
				slots[part][k] = st["prefix"] + str(order[st["choice"]])
	show_nails = not nail_hits.is_empty()
	for k in nail_hits.size():
		nail_hits[k] = Settings.HAMMER_HITS


func to_dict() -> Dictionary:
	return {"job": job, "slots": slots.duplicate(true), "color": paint_color, "paint": paint}


func from_dict(item: Dictionary) -> void:
	job = item.get("job", "yol")
	building = "is"
	dig = 1.0
	found = 1.0
	smooth = 1.0
	paint = float(item.get("paint", 1.0))
	paint_color = item.get("color", "kirmizi")
	slots.clear()
	var saved: Dictionary = item.get("slots", {})
	for part: String in saved:
		var ids: Array[String] = []
		ids.assign(saved[part])
		slots[part] = ids
	nail_hits.clear()
	for k in nail_points().size():
		nail_hits.append(Settings.HAMMER_HITS)
	show_nails = not nail_hits.is_empty()
	lit = 1.0
	queue_redraw()


# --- Sorgular ---

func _hole() -> Array:
	return HOLES.get(job, [0.0, 0.0, 0.0])


func pit_global() -> Vector2:
	var h := _hole()
	return _u(Vector2(h[0], float(h[2]) * 0.3))


func over_pit(point: Vector2, above: float) -> bool:
	if not HOLES.has(job):
		return false
	var h := _hole()
	var p := _local(point)
	return absf(p.x - float(h[0])) <= float(h[1]) + 0.15 and p.y <= float(h[2]) + 0.15 and p.y >= -above


func over_smooth(point: Vector2) -> bool:
	var p := _local(point)
	return absf(p.x) <= ROAD_HALF + 0.1 and p.y >= -0.7 and p.y <= 0.35


func over_paint(part: String, point: Vector2) -> bool:
	var p := _local(point)
	match part:
		"line":
			return absf(p.x) <= ROAD_HALF and p.y >= ROAD_BACK - 0.1 and p.y <= ROAD_FRONT + 0.1
		"fence":
			return absf(p.x) <= FENCE_HALF + 0.1 and p.y >= -1.0 and p.y <= 0.1
		"rail":
			return absf(p.x) <= BRIDGE_HALF + 0.1 and p.y >= RAIL_Y - 0.3 and p.y <= 0.1
	return false


func paint_of(_part: String) -> float:
	return paint


func add_paint(_part: String, amount: float) -> void:
	paint = minf(1.0, paint + amount)


## Boyanacak / düzlenecek yerin ortası (ipucu ve testler)
func work_global(part: String) -> Vector2:
	match part:
		"line", "road", "lawn":
			return _u(Vector2(0.0, LINE_Y))
		"fence":
			return _u(Vector2(0.0, -0.45))
		"rail":
			return _u(Vector2(0.0, RAIL_Y + 0.1))
	return _u(Vector2(0.0, -0.4))


func nearest_free_slot(part: String, point: Vector2, reach: float) -> int:
	if not slots.has(part):
		return -1
	var best := -1
	var best_d := reach * unit()
	for i in slots[part].size():
		if slots[part][i] != "" or not _slot_open(part, i):
			continue
		var d := point.distance_to(slot_global(part, i))
		if d <= best_d:
			best = i
			best_d = d
	return best


# Yuva açık mı (köprü tahtaları soldan sağa, ampul direk dikildikten sonra)
func _slot_open(part: String, index: int) -> bool:
	if part == "deck":
		return index == 0 or slots[part][index - 1] != ""
	return true


func slot_global(part: String, index: int) -> Vector2:
	return _u(SLOTS[part][index])


func fill_slot(part: String, index: int, id: String) -> void:
	slots[part][index] = id


func free_slot(part: String) -> int:
	if not slots.has(part):
		return -1
	for i in slots[part].size():
		if slots[part][i] == "" and _slot_open(part, i):
			return i
	return -1


func nail_points() -> Array[Vector2]:
	var out: Array[Vector2] = []
	match job:
		"cit":
			for x: Vector2 in SLOTS["posts"]:
				out.append(Vector2(x.x, RAILS[0]))
		"kopru":
			for x in [-1.12, -0.4, 0.4, 1.12]:
				out.append(Vector2(x, -0.03))
	return out


func center_global() -> Vector2:
	return _u(Vector2(0.0, -0.5))


func wall_center_global() -> Vector2:
	return center_global()


func roof_center_global() -> Vector2:
	return _u(Vector2(0.0, -1.0))


# --- Çizim ---

func _draw() -> void:
	var u := size / 2.0
	match job:
		"yol":
			_draw_road(u)
		"park":
			_draw_lawn(u)
		"kopru":
			_draw_river(u)
	if HOLES.has(job):
		_draw_hole(u)
	_draw_job_stream(u)
	match job:
		"cit":
			_draw_fence(u)
		"kopru":
			_draw_bridge(u)
		"agac":
			_draw_tree(u)
		"lamba":
			_draw_lamp(u)
		"cesme":
			_draw_fountain(u)
		"cicek":
			_draw_flowers(u)
		"park":
			_draw_slot_items(u, "park", 1.0)
	_draw_job_ghost(u)
	if show_nails:
		for i in nail_hits.size():
			_draw_nail(u, i)


# Yuvadaki parçanın görseli: aletin uç noktası yuvaya gelir (scale: büyüme)
func _draw_item(u: float, id: String, at: Vector2, scale_by: float = 1.0, tint: Color = Color.WHITE) -> void:
	var info := Settings.tool_info(id)
	var texture := _texture(id)
	var w := float(info["width"]) * 2.0 * u * scale_by
	var item_size := Vector2(w, w * texture.get_height() / texture.get_width())
	var tip: Vector2 = info["tip"]
	draw_texture_rect(texture, Rect2(at * u - item_size * tip, item_size), false, tint)


func _draw_slot_items(u: float, part: String, scale_by: float) -> void:
	if not slots.has(part):
		return
	for i in slots[part].size():
		if slots[part][i] != "":
			_draw_item(u, slots[part][i], SLOTS[part][i], scale_by)


# Çukur: kazıldıkça derinleşir; içine bir şey konunca toprakla dolar (küçük tümsek)
func _draw_hole(u: float) -> void:
	var h := _hole()
	var cx := float(h[0])
	var half := float(h[1])
	var filled := false
	for part: String in slots:
		if part in ["tree", "post", "basin", "flowers"] and _any(slots[part]):
			filled = true
	if filled or found >= 1.0:
		var pts := PackedVector2Array()
		for k in 17:
			var a := PI + PI * k / 16.0
			pts.append(Vector2(cx + cos(a) * half, 0.02 + sin(a) * 0.08) * u)
		draw_colored_polygon(pts, SOIL)
		draw_polyline(pts, OUT, 3.5, true)
		return
	if dig <= 0.01:
		return
	var depth := float(h[2]) * dig
	var pts := PackedVector2Array([Vector2(cx - half, 0.0) * u, Vector2(cx + half, 0.0) * u,
		Vector2(cx + half * 0.8, depth) * u, Vector2(cx - half * 0.8, depth) * u])
	draw_colored_polygon(pts, DIRT_DARK)
	pts.append(pts[0])
	draw_polyline(pts, OUT, 4.0, true)


func _any(ids: Array) -> bool:
	for id: String in ids:
		if id != "":
			return true
	return false


# Kovadan akan su (mavi şerit) ya da mikser yoksa hiçbir şey
func _draw_job_stream(u: float) -> void:
	if stream_from == Vector2.INF or found >= 1.0:
		return
	var from := to_local(stream_from)
	var level := 0.0
	if job == "cesme":
		var basin := _slot_id("basin", 0)
		level = float(BASIN_WATER.get(basin.trim_prefix("cesme_"), [-0.4, 0.5])[0]) * u
	var wave := sin(_time * 18.0) * u * 0.01
	draw_line(from, Vector2(from.x + wave, level), WATER_DARK, u * 0.06, true)
	draw_line(from, Vector2(from.x + wave, level), WATER, u * 0.03, true)
	for k in 3:
		var drop := Vector2(from.x + (k - 1) * u * 0.06, level - fmod(_time * 2.0 + k * 0.33, 1.0) * u * 0.08)
		draw_circle(drop, u * 0.025, WATER)


func _slot_id(part: String, index: int) -> String:
	if not slots.has(part) or index >= slots[part].size():
		return ""
	return slots[part][index]


# Yol: önce çakıl; silindirle düzlendikçe soldan sağa asfalt; sonra ortadaki kesik çizgi boyanır
func _draw_road(u: float) -> void:
	var poly := PackedVector2Array([Vector2(-ROAD_HALF, ROAD_FRONT) * u, Vector2(ROAD_HALF, ROAD_FRONT) * u,
		Vector2(ROAD_BACK_HALF, ROAD_BACK) * u, Vector2(-ROAD_BACK_HALF, ROAD_BACK) * u])
	draw_colored_polygon(poly, GRAVEL)
	for k in 26:
		var x := -ROAD_HALF + 0.1 + fmod(k * 0.37, ROAD_HALF * 2.0 - 0.2)
		var y := ROAD_BACK + 0.06 + fmod(k * 0.13, ROAD_FRONT - ROAD_BACK - 0.1)
		draw_circle(Vector2(x, y) * u, u * 0.03, GRAVEL_DARK)
	if smooth > 0.0:
		var x := (-ROAD_HALF + ROAD_HALF * 2.0 * smooth) * u
		var clip := PackedVector2Array([Vector2(-ROAD_HALF * u - 5.0, ROAD_BACK * u - 5.0), Vector2(x, ROAD_BACK * u - 5.0),
			Vector2(x, ROAD_FRONT * u + 5.0), Vector2(-ROAD_HALF * u - 5.0, ROAD_FRONT * u + 5.0)])
		for piece in Geometry2D.intersect_polygons(poly, clip):
			draw_colored_polygon(piece, ROAD)
	var front := PackedVector2Array([Vector2(-ROAD_HALF, ROAD_FRONT) * u, Vector2(ROAD_HALF, ROAD_FRONT) * u,
		Vector2(ROAD_HALF, ROAD_FRONT + 0.06) * u, Vector2(-ROAD_HALF, ROAD_FRONT + 0.06) * u])
	draw_colored_polygon(front, ROAD_DARK if smooth >= 1.0 else GRAVEL_DARK)
	var outline := poly.duplicate()
	outline.append(poly[0])
	draw_polyline(outline, OUT, 4.0, true)
	if paint > 0.0:
		var colors: Array = Settings.PAINTS[paint_color]
		var end_x := -ROAD_HALF + 0.1 + (ROAD_HALF * 2.0 - 0.2) * paint
		var x := -ROAD_HALF + 0.1
		while x < end_x:
			var x2 := minf(x + 0.26, end_x)
			draw_line(Vector2(x, LINE_Y) * u, Vector2(x2, LINE_Y) * u, colors[1], u * 0.06, true)
			x += 0.44


# Park çimeni: önce lekeli toprak; silindirle düzlendikçe soldan sağa gür çimen
func _draw_lawn(u: float) -> void:
	var pts := PackedVector2Array()
	for k in 33:
		var a := TAU * k / 32.0
		pts.append(Vector2(cos(a) * ROAD_HALF, -0.1 + sin(a) * 0.22) * u)
	draw_colored_polygon(pts, GRAVEL)
	for k in 14:
		draw_circle(Vector2(-1.0 + k * 0.15, -0.1 + 0.08 * sin(k * 2.1)) * u, u * 0.05, LAWN_DARK)
	if smooth > 0.0:
		var x := (-ROAD_HALF + ROAD_HALF * 2.0 * smooth) * u
		var clip := PackedVector2Array([Vector2(-ROAD_HALF * u - 5.0, -u), Vector2(x, -u), Vector2(x, u), Vector2(-ROAD_HALF * u - 5.0, u)])
		for piece in Geometry2D.intersect_polygons(pts, clip):
			draw_colored_polygon(piece, LAWN)
	pts.append(pts[0])
	draw_polyline(pts, OUT, 4.0, true)


# Nehir: işin ortasında zeminin altına inen su, iki yanda toprak kıyılar
func _draw_river(u: float) -> void:
	var water := PackedVector2Array([Vector2(-RIVER_HALF, 0.0) * u, Vector2(RIVER_HALF, 0.0) * u,
		Vector2(RIVER_HALF - 0.12, 0.4) * u, Vector2(-RIVER_HALF + 0.12, 0.4) * u])
	draw_colored_polygon(water, WATER)
	for k in 4:
		var y := 0.08 + k * 0.08
		var x := -0.6 + fmod(_time * 0.2 + k * 0.37, 1.2)
		draw_line(Vector2(x, y) * u, Vector2(x + 0.22, y) * u, Color(1, 1, 1, 0.7), 3.0, true)
	water.append(water[0])
	draw_polyline(water, OUT, 4.0, true)


func _draw_fence(u: float) -> void:
	var colors: Array = Settings.PAINTS[paint_color]
	var edge := -FENCE_HALF + FENCE_HALF * 2.0 * paint
	if show_nails:
		# Kuşaklar (çiviler gelince belirir); boyanan yer boya renginde
		for y: float in RAILS:
			var rect := Rect2(Vector2(-FENCE_HALF, y - 0.06) * u, Vector2(FENCE_HALF * 2.0, 0.12) * u)
			_box(rect, WOOD_RAIL, OUT, 4.0, u * 0.03)
			if paint > 0.0:
				var painted := Rect2(rect.position, Vector2((edge + FENCE_HALF) * u, rect.size.y)).grow(-2.0)
				_box(painted, colors[1], Color(0, 0, 0, 0), 0.0, u * 0.03)
	if slots.has("posts"):
		for i in slots["posts"].size():
			if slots["posts"][i] != "":
				var at: Vector2 = SLOTS["posts"][i]
				_draw_item(u, slots["posts"][i], at, 1.0, colors[0].lerp(colors[1], 0.6) if paint > 0.0 and at.x <= edge else Color.WHITE)


func _draw_bridge(u: float) -> void:
	var colors: Array = Settings.PAINTS[paint_color]
	_draw_slot_items(u, "deck", 1.0)
	if not show_nails or free_nail() != -1:
		return
	# Çiviler girince korkuluk belirir: dikmeler ve üstte tırabzan; boyanan yer boya renginde
	var edge := -BRIDGE_HALF + BRIDGE_HALF * 2.0 * paint
	var x := -BRIDGE_HALF + 0.06
	while x <= BRIDGE_HALF:
		var color: Color = colors[1] if paint > 0.0 and x <= edge else WOOD_RAIL
		draw_line(Vector2(x, -0.12) * u, Vector2(x, RAIL_Y) * u, OUT, u * 0.07, true)
		draw_line(Vector2(x, -0.12) * u, Vector2(x, RAIL_Y) * u, color, u * 0.04, true)
		x += 0.3
	var top := Rect2(Vector2(-BRIDGE_HALF, RAIL_Y - 0.06) * u, Vector2(BRIDGE_HALF * 2.0, 0.1) * u)
	_box(top, WOOD_RAIL, OUT, 4.0, u * 0.03)
	if paint > 0.0:
		_box(Rect2(top.position, Vector2((edge + BRIDGE_HALF) * u, top.size.y)).grow(-2.0), colors[1], Color(0, 0, 0, 0), 0.0, u * 0.03)


# Ağaç: fidan; sulandıkça (found) türüne göre büyür (yuvarlak taç, çam, elmalı)
func _draw_tree(u: float) -> void:
	var id := _slot_id("tree", 0)
	if id == "":
		return
	if found <= 0.0:
		_draw_item(u, id, SLOTS["tree"][0])
		return
	var kind := id.trim_prefix("fidan_")
	var g := lerpf(0.4, 1.0, found)
	var sway := sin(_time * 1.8) * 0.02
	var trunk_top := Vector2(sway, -0.75 * g)
	draw_line(Vector2.ZERO, trunk_top * u, OUT, u * 0.16 * g + 5.0, true)
	draw_line(Vector2.ZERO, trunk_top * u, TRUNK, u * 0.16 * g, true)
	match kind:
		"cam":
			for k in 3:
				var w := (0.55 - k * 0.13) * g
				var y := (-0.55 - k * 0.32) * g
				var tri := PackedVector2Array([Vector2(-w + sway, y) * u, Vector2(sway, y - 0.5 * g) * u, Vector2(w + sway, y) * u])
				draw_colored_polygon(tri, PINE)
				tri.append(tri[0])
				draw_polyline(tri, OUT, 4.0, true)
		_:
			var c := Vector2(sway, -1.05 * g)
			for p in [[Vector2(-0.28, 0.08), 0.32], [Vector2(0.28, 0.08), 0.32], [Vector2(0.0, -0.18), 0.38]]:
				draw_circle((c + p[0] * g) * u, p[1] * g * u + 3.5, OUT)
			for p in [[Vector2(-0.28, 0.08), 0.32], [Vector2(0.28, 0.08), 0.32], [Vector2(0.0, -0.18), 0.38]]:
				draw_circle((c + p[0] * g) * u, p[1] * g * u, LEAF)
			draw_circle((c + Vector2(-0.12, -0.3) * g) * u, 0.1 * g * u, Color(1, 1, 1, 0.35))
			if kind == "elma" and found >= 0.6:
				for p in [Vector2(-0.3, 0.1), Vector2(0.25, 0.0), Vector2(0.05, -0.28), Vector2(0.35, 0.22), Vector2(-0.1, 0.18)]:
					draw_circle((c + p * g) * u, 0.06 * u + 2.5, OUT)
					draw_circle((c + p * g) * u, 0.06 * u, APPLE)


func _draw_lamp(u: float) -> void:
	var bulb := _slot_id("bulb", 0)
	if bulb != "" and lit > 0.0:
		var light: Color = BULB_LIGHT.get(bulb.trim_prefix("ampul_"), Color.WHITE)
		var c: Vector2 = SLOTS["bulb"][0] * u
		draw_circle(c, u * 0.45 * lit, Color(light, 0.25))
		draw_circle(c, u * 0.28 * lit, Color(light, 0.4))
		var cone := PackedVector2Array([c, c + Vector2(-0.4, 1.1) * u, c + Vector2(0.4, 1.1) * u])
		draw_colored_polygon(cone, Color(light, 0.18 * lit))
	_draw_slot_items(u, "post", 1.0)
	_draw_slot_items(u, "bulb", 1.0)


func _draw_fountain(u: float) -> void:
	var basin := _slot_id("basin", 0)
	if basin == "":
		return
	_draw_item(u, basin, SLOTS["basin"][0])
	var kind := basin.trim_prefix("cesme_")
	if found > 0.0:
		var water: Array = BASIN_WATER.get(kind, [-0.4, 0.55])
		var y := float(water[0])
		var half := float(water[1]) * (0.75 + 0.25 * found)
		var rect := Rect2(Vector2(-half, y - 0.05) * u, Vector2(half * 2.0, 0.1) * u)
		_box(rect, WATER, WATER_DARK, 3.0, u * 0.05)
	if lit > 0.0 or found >= 1.0:
		# Fıskiye: tepeden iki yana kavisli su
		var spout := Vector2(0.0, float(BASIN_SPOUT.get(kind, -0.5)))
		var top := spout + Vector2(0.0, -0.45 - 0.05 * sin(_time * 6.0))
		for side in [-1.0, 1.0]:
			var pts := PackedVector2Array()
			for k in 13:
				var t := k / 12.0
				var p := spout.lerp(top, t) if t < 0.4 else top.lerp(Vector2(side * 0.45, spout.y + 0.1), (t - 0.4) / 0.6)
				pts.append(p * u)
			draw_polyline(pts, WATER_DARK, u * 0.06, true)
			draw_polyline(pts, WATER, u * 0.03, true)
		for k in 4:
			var drop := top + Vector2((k - 1.5) * 0.18, fmod(_time * 1.5 + k * 0.25, 1.0) * 0.4)
			draw_circle(drop * u, u * 0.025, WATER)


func _draw_flowers(u: float) -> void:
	var bloom := lerpf(0.75, 1.0, found)
	if not slots.has("flowers"):
		return
	for i in slots["flowers"].size():
		var id: String = slots["flowers"][i]
		if id != "":
			var at: Vector2 = SLOTS["flowers"][i]
			var bob := sin(_time * 2.0 + i) * 0.01 * found
			_draw_item(u, id, at + Vector2(bob, 0.0), bloom)


# Sırası gelen parçanın yeri (yuvalar: yarı saydam beyaz; çukur: bayraklı işaret)
func _draw_job_ghost(u: float) -> void:
	if ghost == "":
		return
	var a := 0.32 + 0.14 * sin(_time * 4.0)
	var fill := Color(1, 1, 1, a)
	var line := Color(1, 1, 1, a + 0.3)
	if ghost == "pit":
		var h := _hole()
		var cx := float(h[0])
		var half := float(h[1])
		draw_rect(Rect2(Vector2(cx - half, -0.04) * u, Vector2(half * 2.0, 0.12) * u), fill)
		for x in [cx - half, cx + half]:
			var foot := Vector2(x * u, 0.0)
			draw_line(foot, foot + Vector2(0.0, -0.3 * u), OUT, 5.0, true)
			var flag := PackedVector2Array([foot + Vector2(0.0, -0.3 * u), foot + Vector2(0.16 * u * signf(cx - x), -0.25 * u), foot + Vector2(0.0, -0.2 * u)])
			draw_colored_polygon(flag, FLAG)
		return
	if ghost == "nails":
		for i in nail_hits.size():
			if nail_hits[i] < Settings.HAMMER_HITS:
				draw_arc(nail_points()[i] * u, (0.14 + 0.02 * sin(_time * 5.0)) * u, 0.0, TAU, 24, Color(GLOW, 0.9), 5.0, true)
		return
	if not slots.has(ghost):
		return
	var st := _step_of(ghost)
	for i in slots[ghost].size():
		if slots[ghost][i] != "" or not _slot_open(ghost, i):
			continue
		# Yuvanın kaplayacağı yer: parçanın görselinin dikdörtgeni (seçimde ilk seçeneğin boyunda)
		var id: String = st.get("tool", st.get("prefix", "") + _first_value(st))
		var info := Settings.tool_info(id)
		var texture := _texture(id)
		var w := float(info["width"]) * 2.0 * u
		var item_size := Vector2(w, w * texture.get_height() / texture.get_width())
		var rect := Rect2(SLOTS[ghost][i] * u - item_size * Vector2(info["tip"]), item_size).grow(-u * 0.02)
		draw_rect(rect, fill)
		draw_rect(rect, line, false, 3.0, true)


func _step_of(part: String) -> Dictionary:
	for st: Dictionary in Settings.JOBS[job]["steps"]:
		if st.get("part", "") == part:
			return st
	return {}


func _first_value(st: Dictionary) -> String:
	if st.has("free"):
		return Settings.FREE[st["free"]][0]
	if st.has("choice"):
		return str(Settings.CHOICES[st["choice"]][0])
	return ""
