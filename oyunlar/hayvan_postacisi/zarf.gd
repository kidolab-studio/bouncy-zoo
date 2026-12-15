extends Node2D
# Mektup (Letter): kodla çizilen zarf; düğümün merkezi zarfın ortası. Üstünde o günün anahtarı görünür:
#   color  zarf evin renginde
#   shape  pulda evin kapısındaki şekil
#   animal zarfın üstünde alıcının gülen yüzü (gorseller/yuz_<ad>.svg; gözde siluet)
#   number zarfın üstünde yan yana 1-5 nokta (gözdeki zar düzeninden farklı; çocuk sayar)
#   parcel gişede hazırlanan koli (paket.gd; alıcının etiketi, pulları, mührü): kapıya bırakılır
# Anahtarı olmayan alanlar sade kalır (krem zarf, şekilsiz pul).

const Ev := preload("res://oyunlar/hayvan_postacisi/ev.gd")
const Settings := preload("res://oyunlar/hayvan_postacisi/ayarlar.gd")
const Paket := preload("res://oyunlar/hayvan_postacisi/paket.gd")

const OUT := Color("3b2f6b")
const PAPER := [Color("fffaf0"), Color("efe4cf")]
const STAMP := Color("ffe6a8")

var house: String = ""                # alıcı (Settings.HOUSES'taki hayvan)
var key: String = "color"
var width: float = 150.0
var glow: float = 0.0                 # 0..1 sarı parıltı (ipucu)
var parcel: Dictionary = {}           # paket anahtarında koli (posta.gd parcel)


func setup(recipient: String, letter_key: String, letter_width: float) -> void:
	house = recipient
	key = letter_key
	width = letter_width
	queue_redraw()


func height() -> float:
	return width * 0.66


func rect() -> Rect2:
	var h := height()
	return Rect2(-width / 2.0, -h / 2.0, width, h)


## Parmak zarfın üstünde mi (biraz cömert)
func contains(point: Vector2) -> bool:
	var local := (point - global_position) / global_scale.x
	return rect().grow(width * 0.15).has_point(local)


func _draw() -> void:
	if house == "":
		return
	if key == "parcel":
		var pw := width * 0.85
		Paket.draw_box(self, Vector2(0.0, pw * Settings.BOX_RATIO / 2.0), pw,
			{"flaps": 2, "tape": 1.0, "stamps": parcel.get("weight", 1), "mark": true, "to": house, "glow": glow})
		return
	var r := rect()
	var line := maxf(width * 0.03, 2.0)
	var col: Array = Settings.house_color(house) if key == "color" else PAPER
	if glow > 0.0:
		draw_rect(r.grow(line * 3.0), Color(1.0, 0.9, 0.3, 0.55 * glow))
	var box := StyleBoxFlat.new()
	box.bg_color = col[1] if key == "color" else col[0]
	box.border_color = OUT
	box.set_border_width_all(int(line))
	box.set_corner_radius_all(int(width * 0.05))
	box.anti_aliasing = true
	draw_style_box(box, r)
	# Kapak (V) ve alt kıvrımlar
	var flap := Color(col[2] if key == "color" else col[1], 0.9)
	var mid := Vector2(0.0, r.position.y + r.size.y * 0.55)
	draw_polyline(PackedVector2Array([r.position + Vector2(line, line), mid, Vector2(r.end.x - line, r.position.y + line)]), flap, line, true)
	draw_line(Vector2(r.position.x + line, r.end.y - line), mid + Vector2(-width * 0.12, height() * 0.08), Color(flap, 0.5), line * 0.7)
	draw_line(Vector2(r.end.x - line, r.end.y - line), mid + Vector2(width * 0.12, height() * 0.08), Color(flap, 0.5), line * 0.7)
	# Pul (sağ üst)
	var stamp := Rect2(r.end.x - width * 0.3, r.position.y + width * 0.06, width * 0.24, width * 0.24)
	draw_rect(stamp, STAMP)
	draw_rect(stamp, OUT, false, line * 0.6)
	if key == "shape":
		var data: Dictionary = Settings.HOUSES[house]
		Ev.draw_shape(self, data["shape"], stamp.get_center(), stamp.size.x * 0.34, Color("ff8fc0"), OUT, line * 0.6)
	else:
		# Şekilsiz pul: mavi gök ve yeşil tepe (şekil anahtarıyla karışmasın)
		var inner := stamp.grow(-stamp.size.x * 0.14)
		draw_rect(inner, Color("bfe4ff"))
		var hill := PackedVector2Array()
		for k in 9:
			var x := inner.position.x + inner.size.x * k / 8.0
			hill.append(Vector2(x, inner.end.y - inner.size.y * (0.25 + 0.2 * sin(PI * k / 8.0))))
		hill.append(inner.end)
		hill.append(Vector2(inner.position.x, inner.end.y))
		draw_colored_polygon(hill, Color("7fd06a"))
	# Alıcının yüzü ya da noktalar (zarfın sol ortası)
	var spot := Vector2(r.position.x + width * 0.3, r.position.y + height() * 0.58)
	if key == "animal":
		var s := width * 0.56
		draw_texture_rect(Ev.face_texture(house), Rect2(spot - Vector2(s, s * 1.12) / 2.0, Vector2(s, s)), false)
	elif key == "number":
		var n := int(Settings.HOUSES[house]["number"])
		var gap := width * 0.15
		var start := Vector2(-gap * (n - 1) / 2.0 - width * 0.06, height() * 0.16)
		for k in n:
			Cizim.daire(self, start + Vector2(k * gap, 0.0), width * 0.062 + line * 0.6, OUT)
			Cizim.daire(self, start + Vector2(k * gap, 0.0), width * 0.062, Color("ff5a6e"))


## Zarfın rengi (göze girince ağızdan görünen ucu)
func fill_color() -> Color:
	return Settings.house_color(house)[1] if key == "color" else PAPER[0]
