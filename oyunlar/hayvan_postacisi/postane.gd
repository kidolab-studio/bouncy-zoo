extends Node2D
# Postane (Office): mektup ayırma ekranı; ekran koordinatında çizer (yerleşim ayarlar.gd office_layout). Duvar ve zemin
# ekranı kaplar. Solda bant: mektuplar soldan kayarak gelir, bandın ucunda durur (mektup düğümünü oyun taşır; bant
# kayarken silindirleri döner: roll). Sağda dolap: günün her evi için bir göz. Gözün üstünde ev (ev.gd: renk, kapıdaki
# şekil, numara noktaları, sahibinin silueti), altında ağzı; giren mektupların uçları ağızdan görünür. Yanlış göz
# sallanır (wiggle), doğru göz parlar ve mektubun anahtarının yeri halkayla gösterilir (pulse). Bütün mektuplar ayrılınca altta yazısız büyük yola çıkma düğmesi belirir
# (yeşil daire içinde posta arabası). Gişe günlerinde paket hazırlanmadıysa düğmede gişe zili olur (gişeyi açar);
# hazırlanan paket dolabın yanında yerde durur. Sağ altta postacı pelikan durur, hafifçe sallanır; mektup doğru göze
# girince zıplar (cheer).

const Ev := preload("res://oyunlar/hayvan_postacisi/ev.gd")
const Van := preload("res://oyunlar/hayvan_postacisi/posta_arabasi.gd")
const Paket := preload("res://oyunlar/hayvan_postacisi/paket.gd")
const Settings := preload("res://oyunlar/hayvan_postacisi/ayarlar.gd")
const TEX_PELICAN: Texture2D = preload("res://oyunlar/hayvan_postacisi/gorseller/kart_postaci.svg")

const OUT := Color("3b2f6b")
const WALL := [Color("fff1dc"), Color("ffe4c2")]
const FLOOR := [Color("e8c49a"), Color("d9ad7c")]
const WOOD := [Color("e8b679"), Color("c98b4e"), Color("8a5a2e")]
const BELT := [Color("6e6889"), Color("4f4a68")]
const GO := [Color("7fe08a"), Color("3fb54f")]

var plan: Dictionary = {}
var screen: Vector2 = Vector2(1280, 720)
## Gözlerin evleri (sırayla) ve içlerindeki mektupların renkleri
var houses: Array = []
var letters: Array = []
var go_visible: bool = false
var go_icon: String = "van"           # "van" (haritaya) ya da "bell" (gişeye)
## Hazırlanan paket (posta.gd parcel; yoksa boş): dolabın yanında yerde durur
var parcel_ready: Dictionary = {}

var _shift: Array[float] = []         # gözlerin sallanması (x kayması)
var _glow: Array[float] = []          # gözlerin parlaması
var _mark: Array[String] = []         # parlayan gözde gösterilen anahtar
var _roll: float = 0.0
var _time: float = 0.0
var _go_scale: float = 0.0
var _van: Van
var _pelican: Sprite2D
var _pelican_base: Vector2
var _hop: float = 0.0


func _ready() -> void:
	_pelican = Sprite2D.new()
	_pelican.texture = TEX_PELICAN
	_pelican.offset = Vector2(0.0, -TEX_PELICAN.get_height() * 0.48)
	add_child(_pelican)
	_van = Van.new()
	add_child(_van)
	_van.visible = false


func layout(screen_size: Vector2, office_plan: Dictionary) -> void:
	screen = screen_size
	plan = office_plan
	_van.position = plan["go"] + Vector2(0.0, -plan["go_radius"] * 0.05)
	_van.setup(plan["go_radius"] * 1.2)
	_pelican_base = plan["pelican"]
	_pelican.scale = Vector2.ONE * plan["pelican_size"] / TEX_PELICAN.get_height()
	_pelican.flip_h = true
	queue_redraw()


func setup(day_houses: Array) -> void:
	houses = day_houses.duplicate()
	letters.clear()
	for i in houses.size():
		letters.append([])
	_shift.resize(houses.size())
	_shift.fill(0.0)
	_glow.resize(houses.size())
	_glow.fill(0.0)
	_mark.resize(houses.size())
	_mark.fill("")
	set_go(false)
	parcel_ready = {}
	queue_redraw()


func cell(i: int) -> Rect2:
	var cells: Array = plan["cells"]
	return cells[i]


## Mektubun girdiği ağız (gözün alt kısmı)
func mouth(i: int) -> Rect2:
	var c := cell(i)
	return Rect2(c.position.x + c.size.x * 0.1, c.position.y + c.size.y * 0.72, c.size.x * 0.8, c.size.y * 0.2)


## Noktanın düştüğü göz (bırakma alanı gözün biraz büyütülmüşü); yoksa -1
func cell_at(point: Vector2, tolerance: float) -> int:
	for i in houses.size():
		var c := cell(i)
		if c.grow(c.size.x * tolerance).has_point(point):
			return i
	return -1


func add_letter(i: int, color: Color) -> void:
	letters[i].append(color)
	queue_redraw()


## Pelikan sevinçle zıplar
func cheer() -> void:
	var tween := create_tween()
	tween.tween_property(self, "_hop", 1.0, 0.45).from(0.0)


func wiggle(i: int) -> void:
	var tween := create_tween()
	for k in 4:
		tween.tween_method(func(v: float) -> void: _shift[i] = v, _shift[i], 9.0 * (1.0 if k % 2 == 0 else -1.0), 0.06)
	tween.tween_method(func(v: float) -> void: _shift[i] = v, 9.0, 0.0, 0.06)


func pulse(i: int, key: String = "") -> void:
	if i < 0:
		return
	_mark[i] = key
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void: _glow[i] = v, 1.0, 0.0, 1.6)


func roll(time: float) -> void:
	var tween := create_tween()
	tween.tween_property(self, "_roll", _roll + 1.0, time)


func set_go(on: bool, icon: String = "van") -> void:
	go_visible = on
	go_icon = icon
	_van.visible = on and icon == "van"
	var tween := create_tween()
	tween.tween_property(self, "_go_scale", 1.0 if on else 0.0, 0.35 if on else 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func go_contains(point: Vector2) -> bool:
	return go_visible and point.distance_to(plan["go"]) <= plan["go_radius"] * 1.15


func _process(delta: float) -> void:
	_time += delta
	if _pelican:
		var jump := -sin(_hop * PI) * 50.0
		_pelican.position = _pelican_base + Vector2(0.0, jump)
		_pelican.rotation = sin(_time * 2.0) * 0.04 + sin(_hop * TAU) * 0.08
	if visible:
		var s := _go_scale * (1.0 + 0.06 * sin(_time * 5.0))
		_van.scale = Vector2.ONE * maxf(s, 0.01)
		queue_redraw()


func _draw() -> void:
	if plan.is_empty():
		return
	var floor_y: float = plan["floor_y"]
	draw_rect(Rect2(0, 0, screen.x, floor_y), WALL[0])
	var x := fmod(-screen.x, 64.0)
	while x < screen.x:
		draw_rect(Rect2(x, 0, 32.0, floor_y), WALL[1])
		x += 64.0
	draw_rect(Rect2(0, floor_y, screen.x, screen.y - floor_y), FLOOR[0])
	draw_rect(Rect2(0, floor_y, screen.x, 10.0), FLOOR[1])
	x = fmod(-screen.x, 120.0)
	while x < screen.x:
		draw_line(Vector2(x, floor_y + 10.0), Vector2(x - 60.0, screen.y), Color(FLOOR[1], 0.6), 3.0)
		x += 120.0
	_draw_belt()
	_draw_cabinet()
	if _go_scale > 0.01:
		var r: float = plan["go_radius"] * _go_scale * (1.0 + 0.06 * sin(_time * 5.0))
		Cizim.daire(self, plan["go"], r + 6.0, OUT)
		Cizim.daire(self, plan["go"], r, GO[1])
		Cizim.daire(self, plan["go"] + Vector2(0.0, -r * 0.08), r * 0.88, GO[0])
		if go_icon == "bell":
			_draw_bell(plan["go"], r)
	if not parcel_ready.is_empty():
		var at: Vector2 = Vector2(plan["go"].x - plan["go_radius"] - 130.0, plan["floor_y"] + 40.0)
		Paket.draw_box(self, at, Settings.BOX_WIDTH[parcel_ready["size"]] * 0.8,
			{"flaps": 2, "tape": 1.0, "stamps": parcel_ready["weight"], "mark": true, "to": parcel_ready["to"]})


# Gişe zili: sarı çan, tepesinde düğme
func _draw_bell(c: Vector2, r: float) -> void:
	var bell := PackedVector2Array()
	for k in 13:
		var a := PI + PI * k / 12.0
		bell.append(c + Vector2(cos(a) * r * 0.5, sin(a) * r * 0.42 + r * 0.12))
	bell.append(c + Vector2(r * 0.62, r * 0.22))
	bell.append(c + Vector2(-r * 0.62, r * 0.22))
	draw_colored_polygon(bell, Color("ffd23f"))
	bell.append(bell[0])
	draw_polyline(bell, OUT, 5.0, true)
	draw_rect(Rect2(c.x - r * 0.66, c.y + r * 0.22, r * 1.32, r * 0.12), Color("e8a51e"))
	Cizim.daire(self, c + Vector2(0.0, -r * 0.36), r * 0.1, OUT)
	Cizim.daire(self, c + Vector2(-r * 0.18, -r * 0.08), r * 0.08, Color(1, 1, 1, 0.7))


func _draw_belt() -> void:
	var y: float = plan["belt_y"]
	var end_x: float = plan["belt_end"]
	var h := 34.0
	var rect := Rect2(-10.0, y, end_x + 10.0, h)
	draw_rect(Rect2(rect.position + Vector2(0, h), Vector2(rect.size.x, 40.0)), Color(0, 0, 0, 0.12))
	var box := StyleBoxFlat.new()
	box.bg_color = BELT[0]
	box.border_color = OUT
	box.set_border_width_all(5)
	box.corner_radius_top_right = int(h / 2.0)
	box.corner_radius_bottom_right = int(h / 2.0)
	box.anti_aliasing = true
	draw_style_box(box, rect)
	# Bandın çizgileri kayar
	var step := 40.0
	var off := fmod(_roll * 160.0, step)
	var sx := -step + off
	while sx < end_x - h * 0.5:
		draw_line(Vector2(sx, y + 6.0), Vector2(sx + 12.0, y + h - 6.0), BELT[1], 5.0)
		sx += step
	# Ayaklar
	for lx in [end_x - 60.0, end_x * 0.4]:
		draw_rect(Rect2(lx - 8.0, y + h, 16.0, plan["floor_y"] - y - h + 12.0), WOOD[2])


func _draw_cabinet() -> void:
	var cab: Rect2 = plan["cabinet"]
	var box := StyleBoxFlat.new()
	box.bg_color = WOOD[1]
	box.border_color = OUT
	box.set_border_width_all(6)
	box.set_corner_radius_all(16)
	box.anti_aliasing = true
	draw_style_box(box, cab)
	draw_rect(Rect2(cab.position.x + 10.0, cab.position.y + 10.0, cab.size.x - 20.0, 26.0), Color(WOOD[0], 0.8))
	for i in houses.size():
		var c := cell(i)
		c.position.x += _shift[i]
		if _glow[i] > 0.0:
			draw_rect(c.grow(10.0), Color(1.0, 0.9, 0.3, 0.6 * _glow[i]))
		var inner := StyleBoxFlat.new()
		inner.bg_color = WOOD[0]
		inner.border_color = OUT
		inner.set_border_width_all(5)
		inner.set_corner_radius_all(10)
		inner.anti_aliasing = true
		draw_style_box(inner, c)
		# Ev (gözün etiketi)
		var w := c.size.x * 0.68
		var mark_glow := clampf(_glow[i] * 1.6, 0.0, 1.0) * (0.75 + 0.25 * sin(_time * 14.0))
		Ev.draw_house(self, Vector2(c.get_center().x, c.position.y + c.size.y * 0.66), w, houses[i], {"mark": _mark[i], "mark_glow": mark_glow})
		# Ağız ve içindeki mektuplar
		var m := mouth(i)
		m.position.x += _shift[i]
		var hole := StyleBoxFlat.new()
		hole.bg_color = Color("4a3328")
		hole.border_color = OUT
		hole.set_border_width_all(4)
		hole.set_corner_radius_all(6)
		hole.anti_aliasing = true
		draw_style_box(hole, m)
		for k in mini(letters[i].size(), 6):
			var lr := Rect2(m.position.x + 8.0 + k * 6.0, m.position.y + m.size.y * 0.25 - k * 3.0, m.size.x - 24.0, m.size.y * 0.55)
			draw_rect(lr, letters[i][k])
			draw_rect(lr, OUT, false, 2.5)
