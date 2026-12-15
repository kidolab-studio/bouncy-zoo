extends Node2D
# Bir pul (Stamp; Hayvan Pastanesi cikartma.gd uyarlaması): dişli kenarlı beyaz pul, içi gönderi türünün renginde,
# ortada alıcının gülen yüzü (gorseller/yuz_<ad>.svg), sağ altta türün işareti (renk damlası, evin şekli, küçük zarf,
# evin numarası kadar nokta ya da koli). Kazanılmamış pul soluk, kesik çizgili bir yer ve hayvanın silueti.
# Albümde ve teslim edilen evden albüm düğmesine uçan pulda kullanılır. Düğümün merkezi pulun ortası.

const Settings := preload("res://oyunlar/hayvan_postacisi/ayarlar.gd")
const Ev := preload("res://oyunlar/hayvan_postacisi/ev.gd")
const Paket := preload("res://oyunlar/hayvan_postacisi/paket.gd")
const OUT := Color("3b2f6b")
const SHADOW := Color(0.32, 0.27, 0.5, 0.28)
## Pulun iç rengi türe göre (STAMP_KINDS sırasıyla, pastel)
const COLORS: Array[Color] = [Color("ffd9e6"), Color("e3dbff"), Color("d2f2de"), Color("fff0bd"), Color("ffe1c7")]

var animal: String = ""
var kind: String = ""
var size: float = 130.0               # pulun genişliği (yüksekliği 1.2 katı)
var filled: bool = false
var _wiggle: float = 0.0
var _hop: float = 0.0


func setup(animal_id: String, stamp_kind: String, stamp_size: float, is_filled: bool) -> void:
	animal = animal_id
	kind = stamp_kind
	size = stamp_size
	filled = is_filled
	queue_redraw()


func contains(point: Vector2) -> bool:
	var local := to_local(point)
	return absf(local.x) <= size * 0.55 and absf(local.y) <= size * 0.65


## Dokununca kısa sallanır, yüz zıplar
func wiggle() -> void:
	_wiggle = 1.0
	if filled:
		_hop = 1.0


func _process(delta: float) -> void:
	_wiggle = move_toward(_wiggle, 0.0, delta * 2.0)
	_hop = move_toward(_hop, 0.0, delta * 2.5)
	rotation = sin(_wiggle * 18.0) * 0.1 * _wiggle
	if _hop > 0.0 or _wiggle > 0.0:
		queue_redraw()


func _draw() -> void:
	var w := size
	var h := size * 1.2
	var rect := Rect2(-w / 2.0, -h / 2.0, w, h)
	if not filled:
		draw_rect(rect, Color(1, 1, 1, 0.4))
		_dashed(rect, Color(OUT, 0.3))
		var head := Ev.head_texture(animal)
		var s := w * 0.6
		draw_texture_rect(head, Rect2(Vector2(-s / 2.0, -s * 0.55), Vector2(s, s)), false, SHADOW)
		return
	draw_rect(Rect2(rect.position + Vector2(0, 5), rect.size), Color(OUT, 0.18))
	draw_colored_polygon(_perforated(rect), Color.WHITE)
	draw_polyline(_perforated(rect) + PackedVector2Array([_perforated(rect)[0]]), OUT, 3.0, true)
	var inner := rect.grow(-w * 0.1)
	var color: Color = COLORS[maxi(Settings.STAMP_KINDS.find(kind), 0) % COLORS.size()]
	draw_rect(inner, color)
	draw_rect(inner, Color(OUT, 0.5), false, 2.0)
	var s := w * 0.66
	var lift := -absf(sin(_hop * PI * 2.0)) * w * 0.08
	draw_texture_rect(Ev.face_texture(animal), Rect2(Vector2(-s / 2.0, -s * 0.62 + lift), Vector2(s, s)), false)
	draw_kind(self, kind, animal, Vector2(w * 0.24, h * 0.3), w * 0.16)


## Türün işareti (c merkez, r yarıçap)
static func draw_kind(c: CanvasItem, stamp_kind: String, animal_id: String, at: Vector2, r: float) -> void:
	var house: Dictionary = Settings.HOUSES[animal_id] if animal_id != "" else {}
	Cizim.daire(c, at, r * 1.25, OUT)
	Cizim.daire(c, at, r * 1.25 - 3.0, Color.WHITE)
	match stamp_kind:
		"color":
			var drop := PackedVector2Array()
			for k in 20:
				var a := TAU * k / 20.0
				var p := Vector2(cos(a), sin(a)) * r * 0.62
				if sin(a) < -0.3:
					p = p.lerp(Vector2(0.0, -r * 0.95), clampf((-sin(a) - 0.3) * 1.3, 0.0, 1.0))
				drop.append(at + p + Vector2(0.0, r * 0.15))
			c.draw_colored_polygon(drop, Settings.house_color(animal_id)[1] if animal_id != "" else Color("ff5a6e"))
		"shape":
			Ev.draw_shape(c, house.get("shape", "yildiz"), at, r * 0.62, Color("ff8fc0"), OUT, 2.0)
		"animal":
			var env := Rect2(at - Vector2(r * 0.75, r * 0.5), Vector2(r * 1.5, r))
			c.draw_rect(env, Color("fffaf0"))
			c.draw_rect(env, OUT, false, 2.0)
			c.draw_polyline(PackedVector2Array([env.position, at + Vector2(0.0, r * 0.1), Vector2(env.end.x, env.position.y)]), OUT, 2.0)
		"number":
			var n := int(house.get("number", 3))
			for p in Ev.dice_points(n):
				Cizim.daire(c, at + p * r * 0.45, r * 0.2, Color("ff5a6e"))
		"parcel":
			Paket.draw_box(c, at + Vector2(0.0, r * 0.55), r * 1.4, {"flaps": 2, "tape": 1.0})


# Dişli kenar: kenarlar boyunca yarım daire girintiler
func _perforated(rect: Rect2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	var tooth := size * 0.09
	for side in 4:
		var a: Vector2 = corners[side]
		var b: Vector2 = corners[(side + 1) % 4]
		var n := maxi(int(a.distance_to(b) / (tooth * 2.0)), 2)
		var dir := (b - a) / n
		var inward := dir.orthogonal().normalized() * -1.0
		for k in n:
			var p := a + dir * k
			pts.append(p)
			pts.append(p + dir * 0.5 + inward * tooth * 0.45)
	return pts


func _dashed(rect: Rect2, color: Color) -> void:
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for side in 4:
		var a: Vector2 = corners[side]
		var b: Vector2 = corners[(side + 1) % 4]
		var length := a.distance_to(b)
		var d := 0.0
		while d < length:
			draw_line(a.move_toward(b, d), a.move_toward(b, minf(d + 10.0, length)), color, 3.0)
			d += 18.0
