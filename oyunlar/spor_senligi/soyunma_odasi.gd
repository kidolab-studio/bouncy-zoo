extends Node2D
# Soyunma odası (Locker): dalın başında sporcu seçilir ve forması giydirilir. Solda büyük sporcu (seçilen forma
# üstünde), ortada seçenek ızgarası (5 x 2), sağda alt alta sekmeler: hayvan, renk, desen, amblem, aksesuar. Sekmeye
# dokununca ızgara o sekmenin seçeneklerini gösterir; seçeneğe dokununca sporcu hemen değişir, sevinir (hayvan
# değişince sesini çıkarır). Büyük yeşil düdük düğmesi "hazır": ready yayılır. Son seçim oyun tarafından kaydedilir ve
# soyunma odası onunla açılır (hızlıca düdüğe basılabilir). Sporcuya dokununca sevinir. Düdüğün sağ üstündeki rozette
# sıradaki dalın simgesi (dal_simgesi.gd).
# Düğüm tasarım alanının sol üstündedir; dokunmayı oyun iletir (touch_down). Hiç yazı yok.

const Settings := preload("res://oyunlar/spor_senligi/ayarlar.gd")
const Animal := preload("res://oyunlar/spor_senligi/hayvan.gd")
const Kit := preload("res://oyunlar/spor_senligi/forma.gd")
const EventIcon := preload("res://oyunlar/spor_senligi/dal_simgesi.gd")
const OUT := Color("3b2f6b")
const WALL := Color("cfeefa")
const WALL_DARK := Color("b4e0f0")
const FLOOR := Color("f2d3a6")
const FLOOR_DARK := Color("e0b880")
const LOCKERS: Array[Color] = [Color("ff9fb8"), Color("ffd27a"), Color("9fe08a"), Color("8fc8ff"), Color("c6a8ff")]
const GOLD := Color("ffcc33")

signal ready_pressed(animal_id: String, kit: Dictionary)

var sounds: Node
var effects: Node2D
var athlete_id: String = Settings.DEFAULT_ATHLETE
var kit: Dictionary = Settings.DEFAULT_KIT.duplicate()
var tab: String = "animal"
var next_event: String = ""            # düdükte rozet: sıradaki dalın simgesi (oyun verir)
var plan: Dictionary = {}
var preview: Animal
var screen := Rect2(0, 0, 1280, 720)

var _faces := {}                       # hayvan → gülen yüz dokusu (düğmeler)
var _time: float = 0.0
var _pop: Dictionary = {}              # dokunulan düğme kısa süre büyür: {"what": "cell"/"tab"/"ready", "i": sıra, "t": kalan}


func _ready() -> void:
	for id in Settings.ANIMALS:
		_faces[id] = load("res://oyunlar/spor_senligi/gorseller/yuz_%s.svg" % id)
	plan = Settings.locker_layout(1280.0, 40.0)


func layout(screen_local: Rect2, right: float) -> void:
	screen = screen_local
	plan = Settings.locker_layout(screen_local.end.x, right)
	if preview:
		preview.position = plan["preview"]
	queue_redraw()


## Soyunma odası açılır: son seçimle (sporcu ve forma)
func open(animal_id: String, last_kit: Dictionary) -> void:
	athlete_id = animal_id if Settings.ANIMALS.has(animal_id) else Settings.DEFAULT_ATHLETE
	kit = Kit.normalize(last_kit)
	tab = "animal"
	_make_preview()
	preview.come_out(0.35)


func _make_preview() -> void:
	if preview:
		preview.queue_free()
	preview = Animal.new()
	add_child(preview)
	preview.setup(Settings.animal(athlete_id), plan["preview_size"])
	preview.position = plan["preview"]
	preview.set_kit(kit)
	preview.set_happy()


func options() -> Array[String]:
	return Settings.tab_options(tab)


## Seçili seçeneğin sırası (ızgarada)
func selected_index() -> int:
	match tab:
		"animal":
			return options().find(athlete_id)
		"color":
			return options().find(kit["color"])
		"pattern":
			return options().find(kit["pattern"])
		"emblem":
			return options().find(kit["emblem"])
		"accessory":
			return options().find(kit["accessory"])
	return -1


func cell_center(i: int) -> Vector2:
	return (plan["cells"][i] as Rect2).get_center()


func tab_center(name: String) -> Vector2:
	return plan["tabs"][Settings.LOCKER_TABS.find(name)]


func hint() -> Dictionary:
	return IpucuEli.dokun(_to_root(plan["ready"]))


# --- Dokunma ---

func touch_down(point: Vector2) -> bool:
	var p := to_local(point)
	if p.distance_to(plan["ready"]) <= plan["ready_radius"] * 1.1:
		_bump("ready", 0)
		sounds.play("duduk")
		ready_pressed.emit(athlete_id, kit.duplicate())
		return true
	for i in Settings.LOCKER_TABS.size():
		if p.distance_to(plan["tabs"][i]) <= plan["tab_size"] * 0.55:
			select_tab(Settings.LOCKER_TABS[i])
			return true
	var opts := options()
	for i in opts.size():
		if (plan["cells"][i] as Rect2).grow(4.0).has_point(p):
			choose(i)
			return true
	if p.distance_to(preview.position + Vector2(0.0, -plan["preview_size"] * 0.4)) < plan["preview_size"] * 0.45:
		preview.cheer()
		sounds.set_voice(preview.data)
		sounds.play("ses", randf_range(0.98, 1.06))
		return true
	return false


func select_tab(name: String) -> void:
	if name == tab:
		return
	tab = name
	_bump("tab", Settings.LOCKER_TABS.find(name))
	sounds.play("pop", 1.15)
	queue_redraw()


## Izgaradaki i. seçenek seçilir: sporcu hemen değişir
func choose(i: int) -> void:
	var value: String = options()[i]
	_bump("cell", i)
	match tab:
		"animal":
			if value != athlete_id:
				athlete_id = value
				_make_preview()
				preview.come_out(0.25)
			sounds.set_voice(preview.data)
			sounds.play("ses", randf_range(0.98, 1.06))
		"color":
			kit["color"] = value
		"pattern":
			kit["pattern"] = value
		"emblem":
			kit["emblem"] = value
		"accessory":
			kit["accessory"] = value
	if tab != "animal":
		preview.set_kit(kit)
		sounds.play("temiz", randf_range(1.05, 1.2))
	preview.cheer()
	effects.sparkle(_to_root(preview.position + Vector2(0.0, -plan["preview_size"] * 0.45)), 200.0)
	queue_redraw()


func _bump(what: String, i: int) -> void:
	_pop = {"what": what, "i": i, "t": 0.25}


func _to_root(local: Vector2) -> Vector2:
	return effects.to_local(to_global(local))


func _process(delta: float) -> void:
	_time += delta
	if not _pop.is_empty():
		_pop["t"] -= delta
		if _pop["t"] <= 0.0:
			_pop = {}
	queue_redraw()


func _pop_scale(what: String, i: int) -> float:
	if _pop.is_empty() or _pop["what"] != what or _pop["i"] != i:
		return 1.0
	return 1.0 + 0.12 * sin(clampf(_pop["t"] / 0.25, 0.0, 1.0) * PI)


# --- Çizim ---

func _draw() -> void:
	_draw_room()
	# Seçenek paneli (seçenek sayısına göre bir ya da iki satır)
	var cells: Array = plan["cells"]
	var last: Rect2 = cells[9] if options().size() > 5 else cells[4]
	var panel := Rect2((cells[0] as Rect2).position, last.end - (cells[0] as Rect2).position).grow(22.0)
	_round_rect(panel.grow(6.0), Color(OUT, 0.18), 30.0, Vector2(0, 8))
	_round_rect(panel, Color(1, 1, 1, 0.92), 28.0)
	var opts := options()
	var chosen := selected_index()
	for i in opts.size():
		_draw_cell(i, opts[i], i == chosen)
	for i in Settings.LOCKER_TABS.size():
		_draw_tab(i)
	_draw_ready()


func _draw_room() -> void:
	var left := screen.position.x - 10.0
	var right := screen.end.x + 10.0
	var floor_y := 470.0
	draw_rect(Rect2(left, screen.position.y - 10.0, right - left, floor_y - screen.position.y + 10.0), WALL)
	# Duvar boyunca dolaplar (havalandırma çizgileri, kulp)
	var w := 92.0
	var x := left - fmod(left, w) - w
	while x < right:
		var door := Rect2(x + 4.0, 60.0, w - 8.0, floor_y - 70.0)
		draw_rect(door, LOCKERS[posmod(int(x / w), LOCKERS.size())])
		draw_rect(door, OUT, false, 3.0)
		for v in 4:
			draw_line(door.position + Vector2(18.0, 24.0 + v * 12.0), door.position + Vector2(door.size.x - 18.0, 24.0 + v * 12.0), Color(OUT, 0.45), 3.0)
		Cizim.daire(self, door.position + Vector2(door.size.x - 16.0, door.size.y * 0.5), 6.0, Color(1, 1, 1, 0.85))
		draw_arc(door.position + Vector2(door.size.x - 16.0, door.size.y * 0.5), 6.0, 0.0, TAU, 12, OUT, 2.0)
		x += w
	draw_rect(Rect2(left, 40.0, right - left, 20.0), WALL_DARK)
	# Tahta zemin
	draw_rect(Rect2(left, floor_y, right - left, screen.end.y - floor_y + 10.0), FLOOR)
	draw_line(Vector2(left, floor_y), Vector2(right, floor_y), OUT, 4.0)
	var y := floor_y + 40.0
	while y < screen.end.y:
		draw_line(Vector2(left, y), Vector2(right, y), FLOOR_DARK, 3.0)
		y += 46.0
	# Sporcunun durduğu yuvarlak halı
	draw_set_transform(plan["preview"] + Vector2(0, 4), 0.0, Vector2(1.0, 0.28))
	Cizim.daire(self, Vector2.ZERO, plan["preview_size"] * 0.52, Color("ff8fb0"))
	Cizim.daire(self, Vector2.ZERO, plan["preview_size"] * 0.4, Color("ffd6e8"))
	draw_arc(Vector2.ZERO, plan["preview_size"] * 0.52, 0.0, TAU, 40, OUT, 9.0)
	draw_set_transform(Vector2.ZERO)


func _draw_cell(i: int, value: String, chosen: bool) -> void:
	var rect: Rect2 = plan["cells"][i]
	var s := _pop_scale("cell", i)
	var c := rect.get_center()
	rect = Rect2(c - rect.size * s / 2.0, rect.size * s)
	var fill := Color("fff8e8") if tab != "animal" else LOCKERS[i % LOCKERS.size()].lightened(0.45)
	if chosen:
		_round_rect(rect.grow(8.0), Color(GOLD, 0.45 + 0.2 * sin(_time * 5.0)), 26.0)
	_round_rect(rect, fill, 20.0)
	_round_outline(rect, GOLD if chosen else OUT, 20.0, 6.0 if chosen else 3.0)
	var size := rect.size.x
	match tab:
		"animal":
			_texture_centered(_faces[value], c, size * 0.86)
		"color":
			var k := kit.duplicate()
			k["color"] = value
			Kit.draw_shirt_icon(self, c, size * 0.7, k)
		"pattern":
			var k := kit.duplicate()
			k["pattern"] = value
			k["emblem"] = "yok"
			Kit.draw_shirt_icon(self, c, size * 0.7, k)
		"emblem":
			var k := kit.duplicate()
			k["emblem"] = value
			k["pattern"] = "duz"
			Kit.draw_shirt_icon(self, c, size * 0.7, k)
		"accessory":
			var k := kit.duplicate()
			k["accessory"] = value
			_head_with_accessory(c + Vector2(0, size * 0.1), size * 1.4, k)


# Hayvanın gülen yüzü ve üstünde aksesuar (yüz dokusu 256'lık tuvalde, aksesuar da)
func _head_with_accessory(center: Vector2, size: float, k: Dictionary) -> void:
	var data := Settings.animal(athlete_id)
	var s := size / 256.0
	var origin := center - Vector2(128.0, data.head_center_y) * s
	_texture_at(_faces[athlete_id], origin, s)
	draw_set_transform(origin, 0.0, Vector2.ONE * s)
	Kit.draw_accessory(self, data, k)
	draw_set_transform(Vector2.ZERO)


func _draw_tab(i: int) -> void:
	var name: String = Settings.LOCKER_TABS[i]
	var c: Vector2 = plan["tabs"][i]
	var on := name == tab
	var r: float = plan["tab_size"] * 0.5 * _pop_scale("tab", i) * (1.08 if on else 1.0)
	Cizim.daire(self, c + Vector2(0, 5), r, Color(OUT, 0.2))
	Cizim.daire(self, c, r, Color("ffcc4d") if on else Color.WHITE)
	draw_arc(c, r, 0.0, TAU, 36, OUT, 5.0 if on else 3.0)
	match name:
		"animal":
			_texture_centered(_faces[athlete_id], c, r * 1.7)
		"color":
			var keys: Array = Settings.KIT_COLORS.keys()
			for k in 3:
				var at := c + Vector2.from_angle(-PI / 2.0 + TAU * k / 3.0) * r * 0.36
				Cizim.daire(self, at, r * 0.3, Settings.KIT_COLORS[keys[[0, 3, 5][k]]][1])
				draw_arc(at, r * 0.3, 0.0, TAU, 20, OUT, 2.5)
		"pattern":
			var k := kit.duplicate()
			k["pattern"] = "cizgili"
			k["emblem"] = "yok"
			Kit.draw_shirt_icon(self, c, r * 1.15, k)
		"emblem":
			Cizim.daire(self, c, r * 0.55, OUT)
			Cizim.daire(self, c, r * 0.48, Color.WHITE)
			Kit.draw_emblem(self, "yildiz", c, r * 0.36, Kit.colors(kit)[2])
		"accessory":
			var k := kit.duplicate()
			k["accessory"] = "sapka"
			_head_with_accessory(c + Vector2(0, r * 0.12), r * 1.75, k)


func _draw_ready() -> void:
	var c: Vector2 = plan["ready"]
	var r: float = plan["ready_radius"] * _pop_scale("ready", 0) * (1.0 + 0.04 * sin(_time * 4.0))
	Cizim.daire(self, c + Vector2(0, 7), r, Color(OUT, 0.25))
	Cizim.daire(self, c, r, Color("5cc95c"))
	Cizim.daire(self, c, r * 0.86, Color("7ad86a"))
	draw_arc(c, r, 0.0, TAU, 48, OUT, 6.0)
	# Düdük: yuvarlak gövde, ağızlık, iple halka
	var body := c + Vector2(r * 0.08, r * 0.1)
	draw_line(body + Vector2(-r * 0.3, -r * 0.2), body + Vector2(-r * 0.55, -r * 0.55), OUT, 5.0)
	draw_arc(body + Vector2(-r * 0.58, -r * 0.6), r * 0.1, 0.0, TAU, 16, OUT, 4.0)
	var mouth := PackedVector2Array([body + Vector2(-r * 0.05, -r * 0.34), body + Vector2(r * 0.6, -r * 0.34),
		body + Vector2(r * 0.6, -r * 0.08), body + Vector2(-r * 0.05, -r * 0.08)])
	draw_colored_polygon(mouth, Color("ffd23f"))
	mouth.append(mouth[0])
	draw_polyline(mouth, OUT, 4.0)
	Cizim.daire(self, body, r * 0.36, OUT)
	Cizim.daire(self, body, r * 0.3, Color("ffd23f"))
	Cizim.daire(self, body + Vector2(-r * 0.1, -r * 0.1), r * 0.08, Color(1, 1, 1, 0.8))
	draw_rect(Rect2(body + Vector2(r * 0.12, -r * 0.3), Vector2(r * 0.14, r * 0.12)), OUT)
	# Rozet: sıradaki dalın simgesi
	if next_event != "":
		var badge := c + Vector2(r * 0.78, -r * 0.72)
		Cizim.daire(self, badge + Vector2(0, 4), r * 0.46, Color(OUT, 0.25))
		Cizim.daire(self, badge, r * 0.46, Color.WHITE)
		draw_arc(badge, r * 0.46, 0.0, TAU, 32, OUT, 4.0)
		EventIcon.draw(self, next_event, badge, r * 0.8)


func _texture_centered(tex: Texture2D, center: Vector2, size: float) -> void:
	var s := size / 256.0
	_texture_at(tex, center - Vector2(128.0, 128.0) * s, s)


func _texture_at(tex: Texture2D, origin: Vector2, s: float) -> void:
	draw_texture_rect(tex, Rect2(origin, Vector2.ONE * 256.0 * s), false)


func _round_rect(rect: Rect2, color: Color, radius: float, offset := Vector2.ZERO) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(int(radius))
	box.anti_aliasing = true
	draw_style_box(box, Rect2(rect.position + offset, rect.size))


func _round_outline(rect: Rect2, color: Color, radius: float, width: float) -> void:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = color
	box.set_border_width_all(int(width))
	box.set_corner_radius_all(int(radius))
	box.anti_aliasing = true
	draw_style_box(box, rect)
