extends Node2D
# Tamir edilen araç (Vehicle): yandan görünür, önü sağda; kodla, katmanlarla çizilir. Düğümün konumu aracın ortasının
# altındaki yer (platformun üstü); 1 birim = unit piksel, y yukarı doğru eksi. Parçalar: gövde (iş emrinin renginde,
# altı koyu, üst kenarı parlak), camlar ve camın arkasında sürücü (surucu_<hayvan>.svg; kırpılarak), kapı çizgisi,
# far, stop lambası, tamponlar, tekerler (lastik, jant, göbek) ve çamurluk kemerleri.
# Tamir durumları:
#   - spots: çamur lekeleri; her lekenin aşaması p: 0 çamur → 1 köpük (süngerle) → 2 ıslak (hortumla) → 3 temiz
#     (bezle). Aşamalar arasında yumuşak geçiş çizilir.
#   - wheels: tekerler; flat 1 basık lastik (pompayla 0'a iner). Basık lastikte jant aşağı iner, gövde o yana eğilir.
#   - stickers: süslemede yapıştırılan çıkartmalar (gövdenin koordinatlarında).
# Gövdenin konumu ve eğimi (basık lastik, zıplama, kriko) body_transform() ile hesaplanır; oyun noktaları
# spot_global / wheel_center_global / to_body ile sorar.

const Settings := preload("res://oyunlar/tamirhane/ayarlar.gd")
const OUT := Color("3b2f6b")
const TIRE := Color("3a3a4e")
const TIRE_LIGHT := Color("5a5a72")
const RIM := Color("dfe8f4")
const RIM_DARK := Color("9fb2cc")
const GLASS := Color("cdeeff")
const GLASS_DARK := Color("9fd4f5")
const BUMPER := Color("c9d3e2")
const LIGHT := Color("fff6b0")
const TAIL := Color("ff5a6e")
const MUD := Color("8b5a3c")
const MUD_DARK := Color("653d26")
const MUD_LIGHT := Color("b98462")
const WATER := Color("7cc8ff")
## Dış hattın kalınlığı (piksel)
const LINE := 6.0
## Basık lastikte jantın inişi (yarıçapın oranı)
const SAG := 0.34
## Çıkartmanın boyu (birim)
const STICKER_SIZE := 0.22

var vehicle: String = "araba"
var unit: float = 300.0
var color: String = "kirmizi"
## Camdan görünen sürücü (yoksa cam boş)
var driver: Texture2D
## Kriko yüksekliği (birim): gövde ve tekerler kalkar
var lift: float = 0.0
## Gövdenin yaylanması (birim, artı: aşağı)
var bounce: float = 0.0
## Tekerlerin dönüşü (radyan; giderken artar)
var spin: float = 0.0
## Lekeler: {"at": Vector2 (gövdede, birim), "r": yarıçap, "p": aşama 0..3, "seed": şekil tohumu}
var spots: Array[Dictionary] = []
## Tekerler: {"x": konum, "r": yarıçap, "size": boy adı, "flat": 0..1}
var wheels: Array[Dictionary] = []
## Çıkartmalar: {"id", "at": Vector2 (gövdede, birim), "rot": açı}
var stickers: Array[Dictionary] = []

var _parts: Dictionary = {}
var _sticker_textures: Dictionary = {}


## type: araç türü (ayarlar.gd VEHICLES), size: 1 birimin piksel boyu, order: iş emri (is_emri.gd; boşsa sağlam araç)
func setup(type: String, size: float, order: Dictionary = {}) -> void:
	vehicle = type
	unit = size
	_parts = parts(vehicle)
	color = order.get("color", "kirmizi")
	var animal: String = order.get("animal", "")
	driver = Settings.texture("surucu_" + animal) if animal != "" else null
	wheels.clear()
	for w: Dictionary in Settings.VEHICLES[vehicle]["wheels"]:
		wheels.append({"x": w["x"], "r": Settings.WHEELS[w["size"]], "size": w["size"], "flat": 0.0})
	spots.clear()
	stickers.clear()
	var faults: Array = order.get("faults", [])
	if "camur" in faults:
		var places: Array = _parts["spots"].duplicate()
		places.shuffle()
		for k in mini(int(order.get("mud", 4)), places.size()):
			spots.append({"at": places[k], "r": randf_range(0.085, 0.11), "p": 0.0, "seed": randi() % 1000})
	if "inik" in faults:
		wheels[int(order.get("wheel", 0))]["flat"] = 1.0
	queue_redraw()


# --- Geometri ---

## Aracın parçaları (birim): body gövde çokgenleri (renkli, dış hatları birleşik), windows camlar, driver_window
## sürücünün göründüğü cam (sırası) ve driver kafasının ortası, light far, tail stop lambası, bumpers tamponlar,
## exhaust egzoz borusu, door kapı çizgisi, handle kapı kolu,
## shine üst kenardaki parlak çizgi, spots çamur lekelerinin olabileceği yerler, height en üst nokta.
static func parts(type: String) -> Dictionary:
	match type:
		_:
			return _car()


static func _car() -> Dictionary:
	var lower := round_rect(Rect2(-0.8, -0.6, 1.6, 0.42), 0.16)
	var cabin := PackedVector2Array()
	cabin.append_array(_bezier(Vector2(-0.56, -0.56), Vector2(-0.52, -0.99), Vector2(-0.18, -0.99)))
	cabin.append_array(_bezier(Vector2(0.1, -0.99), Vector2(0.36, -0.99), Vector2(0.52, -0.56)))
	var rear := PackedVector2Array([Vector2(-0.45, -0.62), Vector2(-0.41, -0.86), Vector2(-0.3, -0.92), Vector2(-0.12, -0.92), Vector2(-0.12, -0.62)])
	var front := PackedVector2Array([Vector2(-0.03, -0.62), Vector2(-0.03, -0.92), Vector2(0.14, -0.92), Vector2(0.28, -0.86), Vector2(0.41, -0.62)])
	return {
		"body": [lower, cabin],
		"windows": [rear, front],
		"driver_window": 1, "driver": Vector2(0.17, -0.74),
		"light": Vector2(0.75, -0.46), "light_r": 0.075,
		"tail": Rect2(-0.82, -0.52, 0.07, 0.1),
		"bumpers": [Rect2(0.7, -0.31, 0.18, 0.1), Rect2(-0.88, -0.31, 0.18, 0.1)],
		"exhaust": Rect2(-0.98, -0.25, 0.16, 0.06),
		"door": [Vector2(-0.08, -0.6), Vector2(-0.08, -0.24)],
		"handle": Rect2(-0.26, -0.52, 0.1, 0.035),
		"shine": [Vector2(-0.68, -0.555), Vector2(0.62, -0.555)],
		"dark_y": -0.34,
		"spots": [Vector2(-0.6, -0.4), Vector2(-0.34, -0.5), Vector2(-0.3, -0.3), Vector2(0.02, -0.34), Vector2(0.24, -0.5),
			Vector2(0.52, -0.36), Vector2(0.18, -0.27), Vector2(0.56, -0.52)],
		"height": 0.99,
	}


static func round_rect(rect: Rect2, radius: float, steps: int = 6) -> PackedVector2Array:
	var points := PackedVector2Array()
	var r := minf(radius, minf(rect.size.x, rect.size.y) / 2.0)
	var corners := [Vector2(rect.end.x - r, rect.position.y + r), Vector2(rect.end.x - r, rect.end.y - r),
		Vector2(rect.position.x + r, rect.end.y - r), Vector2(rect.position.x + r, rect.position.y + r)]
	for c in 4:
		for k in steps + 1:
			var a := -PI / 2.0 + c * PI / 2.0 + PI / 2.0 * k / steps
			points.append(corners[c] + Vector2(cos(a), sin(a)) * r)
	return points


static func _bezier(a: Vector2, control: Vector2, b: Vector2, steps: int = 10) -> PackedVector2Array:
	var points := PackedVector2Array()
	for k in steps + 1:
		var t := float(k) / steps
		points.append(a.lerp(control, t).lerp(control.lerp(b, t), t))
	return points


# --- Gövdenin yeri ---

## Tekerin merkezi (araç düğümünde, birim): basık lastikte jant aşağı iner; kriko hepsini kaldırır
func wheel_center(index: int) -> Vector2:
	var w: Dictionary = wheels[index]
	return Vector2(w["x"], -float(w["r"]) * (1.0 - SAG * float(w["flat"])) - lift)


## Gövdenin dönüşümü (birimden araç düğümüne): basık lastik yana eğer, kriko kaldırır, yaylanma bastırır
func body_transform() -> Transform2D:
	var rear := wheels[0]
	var front := wheels[-1]
	var sag_rear := float(rear["r"]) * SAG * float(rear["flat"])
	var sag_front := float(front["r"]) * SAG * float(front["flat"])
	var span := float(front["x"]) - float(rear["x"])
	var angle := atan2(sag_front - sag_rear, span)
	var mid := sag_rear + (sag_front - sag_rear) * (0.0 - float(rear["x"])) / span
	return Transform2D(angle, Vector2(0.0, mid + bounce - lift))


## Gövdedeki bir noktanın (birim) ekrandaki yeri
func body_global(point: Vector2) -> Vector2:
	return to_global((body_transform() * point) * unit)


## Ekrandaki bir noktanın gövdedeki yeri (birim)
func to_body(point: Vector2) -> Vector2:
	return body_transform().affine_inverse() * (to_local(point) / unit)


## 1 birimin ekrandaki boyu
func unit_global() -> float:
	return unit * global_scale.x


func wheel_center_global(index: int) -> Vector2:
	return to_global(wheel_center(index) * unit)


## Egzozun ağzı (test sürüşünde duman buradan çıkar)
func exhaust_global() -> Vector2:
	var pipe: Rect2 = _parts["exhaust"]
	return body_global(Vector2(pipe.position.x, pipe.get_center().y))


func spot_global(index: int) -> Vector2:
	return body_global(spots[index]["at"])


## Nokta gövdenin üstünde mi (margin: birim; cömert alan)
func body_contains(point: Vector2, margin: float = 0.0) -> bool:
	var p := to_body(point)
	for poly: PackedVector2Array in _parts["body"]:
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
		if margin > 0.0:
			for k in poly.size():
				var closest := Geometry2D.get_closest_point_to_segment(p, poly[k], poly[(k + 1) % poly.size()])
				if closest.distance_to(p) <= margin:
					return true
	return false


## Aracın kapladığı alan (araç düğümünde, piksel): en uzun kenarlar ve tavan
func bounds() -> Rect2:
	var half := float(Settings.VEHICLES[vehicle]["length"]) / 2.0 + 0.1
	var h := float(_parts["height"]) + lift
	return Rect2(Vector2(-half, -h) * unit, Vector2(half * 2.0, h) * unit)


## Bekleyen (aşaması step'ten küçük) en yakın leke; yoksa -1
func spot_near(point: Vector2, stage: int) -> int:
	var best := -1
	var best_d := INF
	for i in spots.size():
		if int(floor(spots[i]["p"])) != stage:
			continue
		var d := spot_global(i).distance_to(point)
		if d < float(spots[i]["r"]) * Settings.SPOT_REACH * unit_global() and d < best_d:
			best = i
			best_d = d
	return best


## Aşaması stage olan lekelerin hepsi bitti mi
func spots_done(stage: int) -> bool:
	return spots.all(func(s: Dictionary) -> bool: return float(s["p"]) >= stage + 1)


## Çıkartma ekle (ekrandaki noktaya; gövdenin koordinatlarında saklanır)
func add_sticker(id: String, point: Vector2) -> void:
	stickers.append({"id": id, "at": to_body(point), "rot": randf_range(-0.35, 0.35)})
	queue_redraw()


# --- Kayıt (pano ve çıkartma için) ---

func to_dict() -> Dictionary:
	var list := []
	for s in stickers:
		list.append({"id": s["id"], "x": s["at"].x, "y": s["at"].y, "rot": s["rot"]})
	return {"vehicle": vehicle, "color": color, "stickers": list}


func from_dict(data: Dictionary) -> void:
	vehicle = data.get("vehicle", "araba")
	if not Settings.VEHICLES.has(vehicle):
		vehicle = "araba"
	setup(vehicle, unit, {"color": data.get("color", "kirmizi")})
	for s: Dictionary in data.get("stickers", []):
		if String(s.get("id", "")) in Settings.STICKERS:
			stickers.append({"id": s["id"], "at": Vector2(s.get("x", 0.0), s.get("y", 0.0)), "rot": float(s.get("rot", 0.0))})
	queue_redraw()


# --- Çizim ---

func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _parts.is_empty():
		return
	var colors: Array = Settings.COLORS[color]
	var line := LINE / unit
	# Gölge
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * unit)
	var half := float(Settings.VEHICLES[vehicle]["length"]) / 2.0
	_ellipse(Vector2(0.0, 0.0), Vector2(half + 0.08, 0.05), Color(OUT, 0.22))
	# Gövde (eğik)
	var t := body_transform()
	draw_set_transform_matrix(Transform2D(0.0, Vector2.ONE * unit, 0.0, Vector2.ZERO) * t)
	var pipe := round_rect(_parts["exhaust"], 0.025)
	for grown in Geometry2D.offset_polygon(pipe, line):
		draw_colored_polygon(grown, OUT)
	draw_colored_polygon(pipe, RIM_DARK)
	for poly: PackedVector2Array in _parts["body"]:
		for grown in Geometry2D.offset_polygon(poly, line):
			draw_colored_polygon(grown, OUT)
	for rect: Rect2 in _parts["bumpers"]:
		var bumper := round_rect(rect, 0.05)
		for grown in Geometry2D.offset_polygon(bumper, line):
			draw_colored_polygon(grown, OUT)
		draw_colored_polygon(bumper, BUMPER)
	for poly: PackedVector2Array in _parts["body"]:
		draw_colored_polygon(poly, colors[1])
	# Alt kısım koyu (gövdenin dark_y altı)
	var below := Rect2(-2.0, float(_parts["dark_y"]), 4.0, 2.0)
	var below_poly := PackedVector2Array([below.position, Vector2(below.end.x, below.position.y), below.end, Vector2(below.position.x, below.end.y)])
	for poly: PackedVector2Array in _parts["body"]:
		for part in Geometry2D.intersect_polygons(poly, below_poly):
			draw_colored_polygon(part, colors[2])
	var shine: Array = _parts["shine"]
	draw_line(shine[0], shine[1], Color(colors[0], 0.9), 0.035, true)
	# Camlar ve sürücü
	for poly: PackedVector2Array in _parts["windows"]:
		draw_colored_polygon(poly, GLASS)
	if driver:
		_draw_driver(_parts["windows"][_parts["driver_window"]], _parts["driver"])
	for poly: PackedVector2Array in _parts["windows"]:
		var closed := poly.duplicate()
		closed.append(poly[0])
		draw_polyline(closed, OUT, line * 0.8, true)
		# Cam parıltısı: çapraz beyaz çizgi
		var box := _bounds_of(poly)
		draw_line(box.position + Vector2(box.size.x * 0.25, box.size.y * 0.85), box.position + Vector2(box.size.x * 0.55, box.size.y * 0.15), Color(1, 1, 1, 0.55), 0.03, true)
	# Kapı, kol, far, stop lambası
	var door: Array = _parts["door"]
	draw_line(door[0], door[1], Color(OUT, 0.55), line * 0.7, true)
	var handle: Rect2 = _parts["handle"]
	draw_colored_polygon(round_rect(handle, handle.size.y / 2.0), Color(OUT, 0.6))
	var light: Vector2 = _parts["light"]
	var lr: float = _parts["light_r"]
	draw_circle(light, lr + line, OUT)
	draw_circle(light, lr, LIGHT)
	draw_circle(light + Vector2(-lr * 0.3, -lr * 0.3), lr * 0.3, Color(1, 1, 1, 0.9))
	var tail: Rect2 = _parts["tail"]
	draw_colored_polygon(round_rect(tail.grow(line), 0.03), OUT)
	draw_colored_polygon(round_rect(tail, 0.025), TAIL)
	# Çamurluk kemerleri (tekerin üst yarısında koyu yay)
	var inverse := t.affine_inverse()
	for i in wheels.size():
		var c := inverse * wheel_center(i)
		var r: float = wheels[i]["r"]
		var arch := PackedVector2Array()
		for k in 17:
			var a := PI + PI * k / 16.0
			arch.append(c + Vector2(cos(a), sin(a)) * (r + 0.045))
		draw_colored_polygon(arch, colors[2].darkened(0.35))
		draw_polyline(arch, OUT, line, true)
	# Lekeler ve çıkartmalar (gövdenin üstünde)
	for spot in spots:
		_draw_spot(spot)
	for s in stickers:
		var texture := _sticker_texture(s["id"])
		draw_set_transform_matrix(Transform2D(0.0, Vector2.ONE * unit, 0.0, Vector2.ZERO) * t * Transform2D(float(s["rot"]), s["at"]))
		draw_texture_rect(texture, Rect2(-Vector2.ONE * STICKER_SIZE / 2.0, Vector2.ONE * STICKER_SIZE), false)
	# Tekerler (düz)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * unit)
	for i in wheels.size():
		_draw_wheel(i, line)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_wheel(index: int, line: float) -> void:
	var w: Dictionary = wheels[index]
	var r: float = w["r"]
	var flat: float = w["flat"]
	var c := wheel_center(index)
	# Lastik: basıkken yere değen alt kısmı yayılır (alt kenarı yerde kalır)
	var ry := r * (1.0 - SAG * flat)
	var rx := r * (1.0 + 0.2 * flat)
	var tire_center := Vector2(c.x, -lift - ry)
	_ellipse(tire_center, Vector2(rx, ry) + Vector2.ONE * line, OUT)
	_ellipse(tire_center, Vector2(rx, ry), TIRE)
	# Lastik dişleri: dönen kısa çizgiler
	for k in 10:
		var a := spin + TAU * k / 10.0
		var p := tire_center + Vector2(cos(a) * rx * 0.86, sin(a) * ry * 0.86)
		draw_circle(p, r * 0.06, TIRE_LIGHT)
	# Jant (hep yuvarlak), göbek, parıltı
	draw_circle(c, r * 0.6 + line, OUT)
	draw_circle(c, r * 0.6, RIM_DARK)
	draw_circle(c + Vector2(-r * 0.04, -r * 0.04), r * 0.52, RIM)
	for k in 5:
		var a := spin + TAU * k / 5.0
		draw_line(c + Vector2(cos(a), sin(a)) * r * 0.2, c + Vector2(cos(a), sin(a)) * r * 0.5, RIM_DARK, r * 0.08, true)
	draw_circle(c, r * 0.18 + line * 0.6, OUT)
	draw_circle(c, r * 0.18, BUMPER)
	draw_circle(c + Vector2(-r * 0.25, -r * 0.3), r * 0.08, Color(1, 1, 1, 0.9))


# Leke: çamur → köpük → su damlaları; aşamanın kesiri kadar sonraki görünür
func _draw_spot(spot: Dictionary) -> void:
	var p: float = spot["p"]
	if p >= 3.0:
		return
	var at: Vector2 = spot["at"]
	var r: float = spot["r"]
	var seed: int = spot["seed"]
	var mud := clampf(1.0 - p, 0.0, 1.0)
	var foam := clampf(p if p < 1.0 else 2.0 - p, 0.0, 1.0)
	var wet := clampf(p - 1.0 if p < 2.0 else 3.0 - p, 0.0, 1.0)
	if mud > 0.0:
		var blob := PackedVector2Array()
		for k in 16:
			var a := TAU * k / 16.0
			var rr := r * (1.0 + 0.22 * sin(a * 3.0 + seed) + 0.12 * cos(a * 5.0 + seed * 0.7))
			blob.append(at + Vector2(cos(a), sin(a)) * rr)
		draw_colored_polygon(blob, Color(MUD, mud))
		draw_circle(at + Vector2(r * 0.3, r * 0.2), r * 0.3, Color(MUD_DARK, mud * 0.8))
		draw_circle(at + Vector2(-r * 0.35, -r * 0.3), r * 0.18, Color(MUD_LIGHT, mud * 0.8))
		for k in 3:
			var a := seed + k * 2.1
			draw_circle(at + Vector2(cos(a), sin(a)) * r * 1.45, r * 0.16, Color(MUD, mud))
	if foam > 0.0:
		for k in 6:
			var a := TAU * k / 6.0 + seed
			var c := at + Vector2(cos(a), sin(a)) * r * 0.62 * (k % 2 * 0.4 + 0.7)
			var br := r * (0.42 + 0.12 * ((k + seed) % 3)) * foam
			draw_circle(c, br + 0.008, Color(OUT, 0.5 * foam))
			draw_circle(c, br, Color(1, 1, 1, foam))
			draw_circle(c + Vector2(-br * 0.35, -br * 0.35), br * 0.25, Color(0.85, 0.94, 1.0, foam))
	if wet > 0.0:
		for k in 3:
			var c := at + Vector2((k - 1) * r * 0.75, (k % 2) * r * 0.5 - r * 0.2)
			var dr := r * 0.28 * wet
			var drop := PackedVector2Array([c + Vector2(0, -dr * 1.9)])
			for j in 11:
				var a := -0.35 + (PI + 0.7) * j / 10.0
				drop.append(c + Vector2(cos(a), sin(a)) * dr)
			draw_colored_polygon(drop, Color(WATER, wet))
			draw_circle(c + Vector2(-dr * 0.3, -dr * 0.1), dr * 0.28, Color(1, 1, 1, wet))


func _draw_driver(window: PackedVector2Array, center: Vector2) -> void:
	# Sürücünün kafası camın içinde: cam çokgeni kafanın görseliyle dokulanır (camın dışına taşmaz)
	var box := _bounds_of(window)
	var size := box.size.y * 1.5
	var head := Rect2(center - Vector2(size / 2.0, size * 0.5), Vector2(size, size))
	var uvs := PackedVector2Array()
	for p in window:
		uvs.append((p - head.position) / head.size)
	draw_colored_polygon(window, Color.WHITE, uvs, driver)


func _sticker_texture(id: String) -> Texture2D:
	if not _sticker_textures.has(id):
		_sticker_textures[id] = Settings.texture(id)
	return _sticker_textures[id]


func _ellipse(center: Vector2, radius: Vector2, fill: Color) -> void:
	var points := PackedVector2Array()
	for k in 32:
		var a := TAU * k / 32.0
		points.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	draw_colored_polygon(points, fill)


static func _bounds_of(poly: PackedVector2Array) -> Rect2:
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	return box
