extends RefCounted
# Ev, posta kutusu, şekil ve nokta çizimleri (statik; harita.gd, postane.gd ve zarf.gd çağırır). Hepsi verilen tuvale
# (CanvasItem) kodla çizer. Ev önden görünür: duvar evin renginde, çatıda numara plakası (zar gibi dizilmiş 1-5 nokta),
# kapıda şekil, pencerede sahibinin silueti. Böylece postanedeki göz ile haritadaki ev aynı görünür.

const Settings := preload("res://oyunlar/hayvan_postacisi/ayarlar.gd")

const OUT := Color("3b2f6b")
const ROOF := [Color("8a74c4"), Color("6b56a6")]
const DOOR := [Color("f2b07a"), Color("c97a3e")]
const GLASS := Color("e8f6ff")
const SILHOUETTE := Color(0.24, 0.19, 0.42)
const SYMBOL := Color("ffffff")
const MAILBOX := [Color("6fb8f0"), Color("3f86c4")]
const FLAG := Color("ff5a6e")

static var _heads: Dictionary = {}
static var _faces: Dictionary = {}


static func head_texture(id: String) -> Texture2D:
	if not _heads.has(id):
		_heads[id] = Settings.animal(id).head_texture
	return _heads[id]


## Hayvanın gülen yüzü (gözlü; hayvan anahtarlı zarf)
static func face_texture(id: String) -> Texture2D:
	if not _faces.has(id):
		_faces[id] = load("res://oyunlar/hayvan_postacisi/gorseller/yuz_%s.svg" % id)
	return _faces[id]


## Evin yüksekliği (zeminden çatının tepesine; genişliğe oranla)
static func height(w: float) -> float:
	return w * 1.08


## Ev: base zemin ortası, w duvar genişliği. opts: "door_open" (kapı açık, içi karanlık), "glow" (0..1 sarı parıltı),
## "face" (pencerede siluet yerine renkli yüz), "mark" + "mark_glow" (0..1): anahtarın yerinde sarı halka (renk: bütün
## ev, şekil: kapıdaki şekil, numara: plaka, hayvan: pencere)
static func draw_house(c: CanvasItem, base: Vector2, w: float, id: String, opts: Dictionary = {}) -> void:
	var house: Dictionary = Settings.HOUSES[id]
	var col: Array = Settings.house_color(id)
	var line := maxf(w * 0.035, 2.0)
	var wall_h := w * 0.62
	var top := base.y - wall_h
	var glow: float = opts.get("glow", 0.0)
	var mark: String = opts.get("mark", "")
	var mark_glow: float = opts.get("mark_glow", 0.0)
	if mark == "color":
		glow = maxf(glow, mark_glow)
	var roof := PackedVector2Array([Vector2(base.x - w * 0.62, top + w * 0.02), Vector2(base.x, top - w * 0.46),
		Vector2(base.x + w * 0.62, top + w * 0.02)])
	if glow > 0.0:
		var halo := Color(1.0, 0.9, 0.3, 0.55 * glow)
		c.draw_rect(Rect2(base.x - w / 2.0 - line * 3.0, top - line * 2.0, w + line * 6.0, wall_h + line * 3.0), halo)
		c.draw_colored_polygon(_grow(roof, line * 3.0), halo)
	# Duvar
	var wall := StyleBoxFlat.new()
	wall.bg_color = col[1]
	wall.border_color = OUT
	wall.set_border_width_all(int(line))
	wall.set_corner_radius_all(int(w * 0.04))
	wall.anti_aliasing = true
	c.draw_style_box(wall, Rect2(base.x - w / 2.0, top, w, wall_h))
	c.draw_rect(Rect2(base.x - w / 2.0 + line, top + line, w - line * 2.0, wall_h * 0.12), Color(col[0], 0.7))
	# Çatı ve numara plakası (zar düzeninde noktalar)
	c.draw_colored_polygon(roof, ROOF[0])
	c.draw_polyline(PackedVector2Array([roof[0], roof[1], roof[2], roof[0]]), OUT, line, true)
	var plate := Vector2(base.x, top - w * 0.17)
	var plate_r := w * 0.17
	Cizim.daire(c, plate, plate_r + line, OUT)
	Cizim.daire(c, plate, plate_r, Color.WHITE)
	for p in dice_points(int(house["number"])):
		Cizim.daire(c, plate + p * plate_r * 0.52, plate_r * 0.26, OUT)
	# Kapı (solda) ve üstünde şekil
	var door_w := w * 0.3
	var door_h := w * 0.44
	var door := Rect2(base.x - w * 0.36, base.y - door_h, door_w, door_h)
	var box := StyleBoxFlat.new()
	box.bg_color = Color("3b2f50") if opts.get("door_open", false) else DOOR[0]
	box.border_color = OUT
	box.set_border_width_all(int(line))
	box.corner_radius_top_left = int(door_w / 2.0)
	box.corner_radius_top_right = int(door_w / 2.0)
	box.anti_aliasing = true
	c.draw_style_box(box, door)
	if not opts.get("door_open", false):
		var sym := door.get_center() + Vector2(0.0, -door_h * 0.08)
		draw_shape(c, house["shape"], sym, door_w * 0.36, SYMBOL, OUT, line * 0.7)
		Cizim.daire(c, Vector2(door.end.x - door_w * 0.2, door.get_center().y + door_h * 0.18), line * 0.9, DOOR[1])
	# Pencere (sağda): sahibinin silueti
	var win := Rect2(base.x + w * 0.04, top + wall_h * 0.2, w * 0.36, w * 0.32)
	var frame := StyleBoxFlat.new()
	frame.bg_color = GLASS
	frame.border_color = OUT
	frame.set_border_width_all(int(line))
	frame.set_corner_radius_all(int(w * 0.05))
	frame.anti_aliasing = true
	c.draw_style_box(frame, win)
	var head := head_texture(id)
	var hs := win.size.y * 1.1
	var hrect := Rect2(win.get_center().x - hs / 2.0, win.end.y - hs * 0.92, hs, hs)
	var tint := Color.WHITE if opts.get("face", false) else SILHOUETTE
	c.draw_texture_rect_region(head, Rect2(hrect.position.x, hrect.position.y, hrect.size.x, hrect.size.y * 0.85),
		Rect2(0, 0, head.get_width(), head.get_height() * 0.85), tint)
	c.draw_style_box(_outline(frame), win)
	# Anahtarın yerinde halka
	if mark_glow > 0.0 and mark != "color":
		var ring := Color(1.0, 0.82, 0.1, mark_glow)
		match mark:
			"shape":
				c.draw_arc(door.get_center() + Vector2(0.0, -door_h * 0.08), door_w * 0.62, 0.0, TAU, 32, ring, line * 2.2, true)
			"number":
				c.draw_arc(plate, plate_r * 1.45, 0.0, TAU, 32, ring, line * 2.2, true)
			"animal":
				c.draw_arc(win.get_center(), win.size.x * 0.78, 0.0, TAU, 32, ring, line * 2.2, true)


static func _outline(frame: StyleBoxFlat) -> StyleBoxFlat:
	var o := frame.duplicate() as StyleBoxFlat
	o.draw_center = false
	return o


static func _grow(poly: PackedVector2Array, by: float) -> PackedVector2Array:
	var grown := Geometry2D.offset_polygon(poly, by)
	return grown[0] if not grown.is_empty() else poly


## Posta kutusu: base direğin dibi, h boy; bayrak kalkıksa mektup bekleniyor; glow 0..1
static func draw_mailbox(c: CanvasItem, base: Vector2, h: float, flag_up: bool, glow: float = 0.0) -> void:
	var line := maxf(h * 0.05, 2.0)
	var box := Rect2(base.x - h * 0.3, base.y - h, h * 0.6, h * 0.42)
	if glow > 0.0:
		Cizim.daire(c, box.get_center(), h * 0.6, Color(1.0, 0.9, 0.3, 0.45 * glow))
	c.draw_rect(Rect2(base.x - h * 0.05, box.end.y - line, h * 0.1, base.y - box.end.y + line), Color("a0663a"))
	c.draw_rect(Rect2(base.x - h * 0.05, box.end.y - line, h * 0.1, base.y - box.end.y + line), OUT, false, line * 0.6)
	var body := StyleBoxFlat.new()
	body.bg_color = MAILBOX[0]
	body.border_color = OUT
	body.set_border_width_all(int(line))
	body.corner_radius_top_left = int(box.size.y * 0.5)
	body.corner_radius_top_right = int(box.size.y * 0.5)
	body.anti_aliasing = true
	c.draw_style_box(body, box)
	c.draw_line(Vector2(box.position.x + box.size.x * 0.2, box.get_center().y), Vector2(box.end.x - box.size.x * 0.2, box.get_center().y), OUT, line * 0.8)
	# Bayrak: kalkıksa dik, iniksa yatık
	var pole := Vector2(box.end.x, box.get_center().y)
	var tip := pole + (Vector2(0.0, -h * 0.42) if flag_up else Vector2(h * 0.32, 0.0))
	c.draw_line(pole, tip, OUT, line)
	var flag := PackedVector2Array()
	if flag_up:
		flag = [tip, tip + Vector2(h * 0.22, h * 0.07), tip + Vector2(0.0, h * 0.15)]
	else:
		flag = [tip, tip + Vector2(-h * 0.07, h * 0.18), tip + Vector2(-h * 0.15, 0.0)]
	c.draw_colored_polygon(flag, FLAG)
	c.draw_polyline(flag + PackedVector2Array([flag[0]]), OUT, line * 0.6, true)


## Zar düzeninde n nokta (-1..1 karesinde)
static func dice_points(n: int) -> Array[Vector2]:
	match n:
		1:
			return [Vector2.ZERO]
		2:
			return [Vector2(-1, -1), Vector2(1, 1)]
		3:
			return [Vector2(-1, -1), Vector2.ZERO, Vector2(1, 1)]
		4:
			return [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]
		_:
			return [Vector2(-1, -1), Vector2(1, -1), Vector2.ZERO, Vector2(-1, 1), Vector2(1, 1)]


## Şeklin köşeleri (merkez c, yarıçap r)
static func shape_points(shape: String, c: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	match shape:
		"kare":
			var s := r * 0.85
			out = [c + Vector2(-s, -s), c + Vector2(s, -s), c + Vector2(s, s), c + Vector2(-s, s)]
		"ucgen":
			for k in 3:
				var a := -PI / 2.0 + TAU * k / 3.0
				out.append(c + Vector2(cos(a), sin(a)) * r * 1.1 + Vector2(0.0, r * 0.15))
		"yildiz":
			for k in 10:
				var a := -PI / 2.0 + TAU * k / 10.0
				out.append(c + Vector2(cos(a), sin(a)) * (r * 1.1 if k % 2 == 0 else r * 0.48))
		"kalp":
			for k in 32:
				var t := TAU * k / 32.0
				var x := 16.0 * pow(sin(t), 3)
				var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
				out.append(c + Vector2(x, y + 2.0) * r / 16.0)
		_:
			for k in 28:
				var a := TAU * k / 28.0
				out.append(c + Vector2(cos(a), sin(a)) * r)
	return out


static func draw_shape(c: CanvasItem, shape: String, center: Vector2, r: float, fill: Color, line: Color, width: float) -> void:
	var points := shape_points(shape, center, r)
	c.draw_colored_polygon(points, fill)
	points.append(points[0])
	c.draw_polyline(points, line, width, true)
