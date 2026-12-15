extends RefCounted
# Koli çizimi (statik; gise.gd, postane.gd ve zarf.gd çağırır). Koli önden görünür: ön yüz ve üstte kapaklar. Durum
# sözlüğü (hepsi isteğe bağlı): "open" kapaklar açık (iki yana kalkık), "flaps" kapanan kapak sayısı (0-2), "tape" bandın
# ilerlemesi (0..1, soldan sağa), "item" içindeki eşya (açıkken üstünden görünür), "stamps" yapışan pul sayısı, "mark"
# mühür basıldı, "to" adres etiketi (alıcının evi, ev.gd ile küçük), "glow" (0..1 sarı parıltı).

const Ev := preload("res://oyunlar/hayvan_postacisi/ev.gd")
const Settings := preload("res://oyunlar/hayvan_postacisi/ayarlar.gd")

const OUT := Color("3b2f6b")
const CARD := [Color("f2cf98"), Color("e0aa66"), Color("b9803e")]
const TAPE := Color(0.62, 0.78, 0.95, 0.9)
const STAMP := [Color("ff8fc0"), Color("ffffff")]
const MARK := Color(0.42, 0.33, 0.75, 0.75)

static var _items: Dictionary = {}


static func item_texture(id: String) -> Texture2D:
	if not _items.has(id):
		_items[id] = load("res://oyunlar/hayvan_postacisi/gorseller/esya_%s.svg" % id)
	return _items[id]


## Eşyayı tabanı base'te, en çok h yüksekliğinde ve w genişliğinde çizer (tint: renk çarpanı; siluet için)
static func draw_item(c: CanvasItem, id: String, base: Vector2, h: float, w: float = INF, tint: Color = Color.WHITE) -> void:
	var tex := item_texture(id)
	var s := minf(h / tex.get_height(), w / tex.get_width())
	var size := Vector2(tex.get_width(), tex.get_height()) * s
	c.draw_texture_rect(tex, Rect2(base - Vector2(size.x / 2.0, size.y), size), false, tint)


## Kutunun yeri: doğru kutunun boyunda kesik çizgili çerçeve (ön yüz ve kapalı kapak şeridi), içinde eşyanın soluk
## silueti; glow 0..1 sarı parıltı (yanlış kutuda)
static func draw_box_ghost(c: CanvasItem, base: Vector2, w: float, item: String, alpha: float, glow: float) -> void:
	var h := w * Settings.BOX_RATIO
	var front := Rect2(base.x - w / 2.0, base.y - h, w, h)
	if glow > 0.0:
		c.draw_rect(front.grow(10.0), Color(1.0, 0.9, 0.3, 0.55 * glow))
	c.draw_rect(front, Color(1, 1, 1, 0.35 * alpha))
	var line := Color(OUT, 0.55 * alpha + 0.3 * glow)
	var corners := [front.position, Vector2(front.end.x, front.position.y), front.end, Vector2(front.position.x, front.end.y)]
	for side in 4:
		var a: Vector2 = corners[side]
		var b: Vector2 = corners[(side + 1) % 4]
		var d := 0.0
		var length := a.distance_to(b)
		while d < length:
			c.draw_line(a.move_toward(b, d), a.move_toward(b, minf(d + 14.0, length)), line, 5.0)
			d += 24.0
	c.draw_line(Vector2(front.position.x + 8.0, front.position.y + h * 0.16), Vector2(front.end.x - 8.0, front.position.y + h * 0.16), Color(line, line.a * 0.6), 3.0)
	draw_item(c, item, Vector2(base.x, base.y - h * 0.06), h * 0.8, w * 0.8, Color(OUT, 0.22 * alpha + 0.15 * glow))


## Koli: base ön yüzün alt ortası, w genişlik
static func draw_box(c: CanvasItem, base: Vector2, w: float, state: Dictionary = {}) -> void:
	var h := w * Settings.BOX_RATIO
	var line := maxf(w * 0.03, 2.0)
	var front := Rect2(base.x - w / 2.0, base.y - h, w, h)
	var glow: float = state.get("glow", 0.0)
	if glow > 0.0:
		c.draw_rect(front.grow(line * 4.0), Color(1.0, 0.9, 0.3, 0.55 * glow))
	var open: bool = state.get("open", false)
	var flaps: int = state.get("flaps", 0)
	# Açık kapaklar ve içindeki eşya (ön yüzün arkasında)
	if open and flaps < 2:
		var inside := Rect2(front.position.x + line, front.position.y - w * 0.08, w - line * 2.0, w * 0.1)
		c.draw_rect(inside, CARD[2])
		if state.get("item", "") != "":
			draw_item(c, state["item"], Vector2(base.x, front.position.y + h * 0.35), h * 0.9, w * 0.8)
	for side in [-1.0, 1.0]:
		var closed: bool = (side < 0.0 and flaps >= 1) or (side > 0.0 and flaps >= 2)
		if open and not closed:
			var hinge := Vector2(base.x + side * w / 2.0, front.position.y)
			var flap := PackedVector2Array([hinge, hinge + Vector2(side * w * 0.22, -w * 0.32),
				hinge + Vector2(-side * w * 0.2, -w * 0.36), hinge + Vector2(-side * w * 0.42, 0.0)])
			c.draw_colored_polygon(flap, CARD[1])
			c.draw_polyline(flap + PackedVector2Array([flap[0]]), OUT, line, true)
	# Ön yüz
	var box := StyleBoxFlat.new()
	box.bg_color = CARD[0]
	box.border_color = OUT
	box.set_border_width_all(int(line))
	box.set_corner_radius_all(int(w * 0.03))
	box.anti_aliasing = true
	c.draw_style_box(box, front)
	# Kapalı kapakların üst şeridi ve ortadaki çizgi
	if not open or flaps >= 2:
		c.draw_rect(Rect2(front.position.x + line, front.position.y + line, w - line * 2.0, h * 0.16), CARD[1])
		c.draw_line(Vector2(base.x, front.position.y + line), Vector2(base.x, front.position.y + h * 0.16), OUT, line * 0.7)
	elif flaps == 1:
		c.draw_rect(Rect2(front.position.x + line, front.position.y + line, w / 2.0 - line, h * 0.16), CARD[1])
	# Bant (soldan sağa)
	var tape: float = state.get("tape", 0.0)
	if tape > 0.0:
		c.draw_rect(Rect2(front.position.x, front.position.y + h * 0.04, w * tape, h * 0.13), TAPE)
	# Adres etiketi (sol alt): alıcının küçük evi
	var to: String = state.get("to", "")
	if to != "":
		var label := Rect2(front.position.x + w * 0.08, front.position.y + h * 0.3, w * 0.42, h * 0.6)
		c.draw_rect(label, Color.WHITE)
		c.draw_rect(label, OUT, false, line * 0.6)
		Ev.draw_house(c, Vector2(label.get_center().x, label.end.y - h * 0.06), label.size.x * 0.62, to, {"face": true})
	# Pullar (sağ üst, yan yana) ve mühür
	var n: int = state.get("stamps", 0)
	var ss := w * 0.16
	for k in n:
		var p := Vector2(front.end.x - w * 0.08 - ss - k * (ss + w * 0.03), front.position.y + h * 0.26)
		var r := Rect2(p, Vector2(ss, ss * 1.15))
		c.draw_rect(r, STAMP[1])
		c.draw_rect(r.grow(-ss * 0.12), STAMP[0])
		c.draw_rect(r, OUT, false, line * 0.5)
		Cizim.daire(c, r.get_center(), ss * 0.18, Color.WHITE)
	if state.get("mark", false):
		var mc := Vector2(front.end.x - w * 0.24, front.position.y + h * 0.42)
		c.draw_arc(mc, w * 0.13, 0.0, TAU, 28, MARK, line * 1.1, true)
		for k in 3:
			var y := mc.y - w * 0.05 + k * w * 0.05
			c.draw_line(Vector2(mc.x - w * 0.2, y), Vector2(mc.x + w * 0.2, y), MARK, line * 0.7)


## Kapalı, yassı kutu (rafta seçenek): base alt orta, w genişlik
static func draw_flat_box(c: CanvasItem, base: Vector2, w: float) -> void:
	draw_box(c, base, w, {})


## Terazi: base tablanın alt ortası, w tabla genişliği; dots göstergedeki ağırlık (0: boş), lit dolu nokta sayısı
static func draw_scale(c: CanvasItem, base: Vector2, w: float, dots: int, lit: int) -> void:
	var line := maxf(w * 0.025, 2.0)
	var body := Rect2(base.x - w * 0.36, base.y, w * 0.72, w * 0.34)
	var box := StyleBoxFlat.new()
	box.bg_color = Color("dcd6f0")
	box.border_color = OUT
	box.set_border_width_all(int(line))
	box.set_corner_radius_all(int(w * 0.06))
	box.anti_aliasing = true
	c.draw_style_box(box, body)
	var plate := Rect2(base.x - w / 2.0, base.y - w * 0.05, w, w * 0.07)
	var top := box.duplicate() as StyleBoxFlat
	top.bg_color = Color("b8b0d8")
	c.draw_style_box(top, plate)
	# Gösterge: ağırlık kadar nokta (dolanlar pembe)
	var screen := Rect2(body.position.x + w * 0.1, body.position.y + w * 0.08, w * 0.52, w * 0.18)
	var glass := box.duplicate() as StyleBoxFlat
	glass.bg_color = Color("f4fbff")
	glass.set_corner_radius_all(int(w * 0.04))
	c.draw_style_box(glass, screen)
	var gap := screen.size.x / 3.6
	for k in dots:
		var p := screen.get_center() + Vector2((k - (dots - 1) / 2.0) * gap, 0.0)
		Cizim.daire(c, p, w * 0.045 + line * 0.5, OUT)
		Cizim.daire(c, p, w * 0.045, Color("ff5a6e") if k < lit else Color.WHITE)
