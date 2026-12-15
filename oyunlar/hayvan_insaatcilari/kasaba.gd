extends Node2D
# Kasaba haritası (Town): oyunun merkezi. Gökyüzü, tepeler, çimen ve iki sıra arsa; aralarında yol (yol işi yapılınca
# asfalt ve renkli çizgi), öndeki sıranın altında kasaba işlerinin yerleri. Yapılmış evler (yapi.gd from_dict, küçük)
# arsalarında, yapılmış işler (is_yeri.gd) yerlerinde durur; boş arsada tahta tabela (hayvanın yüzü; okul ve saat
# kulesinde bayrak), boş iş yerinde turuncu duba. Bugünün arsasında baretli hayvan, bugünün iş yerinde kunduz usta
# bekler, yerleri parlar; dokununca oyun şantiyeye geçer. Yapılmış eve / işe dokununca zıplar (iç döşeme 5. adımda). Arsaların yeri ayarlar.gd map_layout'tan. Görsel dosya yok (tabeladaki hayvan yüzleri
# hariç), hepsi kodla çizilir.

const Building := preload("res://oyunlar/hayvan_insaatcilari/yapi.gd")
const Job := preload("res://oyunlar/hayvan_insaatcilari/is_yeri.gd")
const Animal := preload("res://oyunlar/hayvan_insaatcilari/hayvan.gd")
const Settings := preload("res://oyunlar/hayvan_insaatcilari/ayarlar.gd")

const OUT := Color("3b2f6b")
const SKY_TOP := Color("8fd0ff")
const SKY_BOTTOM := Color("dff3ff")
const HILL := Color("b6e79a")
const GRASS := Color("8fd86c")
const GRASS_FRONT := Color("7fcf5c")
const ROAD := Color("d9bf8f")
const ROAD_STONE := Color("c2a573")
const ASPHALT := Color("6e6a80")
const CONE := Color("ff8a3d")
const STREAM := Color("7cc8ff")
const LOT := Color("d9b277")
const WOOD := Color("e8b679")
const WOOD_DARK := Color("b98245")
const GLOW := Color("ffe27a")
const FLAG := Color("ff8a3d")

var screen := Vector2(1280, 720)
var area := Rect2(0, 0, 1280, 720)
var plan: Dictionary = {}
## Yapılmış evler: arsa → yapi.gd to_dict
var houses: Dictionary = {}
## Bugünün arsası (hayvan bekliyor; "" yok)
var today: String = ""
## Yapılmış kasaba işleri: iş → is_yeri.gd to_dict; bugünün işi (kunduz bekliyor; "" yok)
var jobs: Dictionary = {}
var today_job: String = ""

var _nodes := {}                       # arsa → Building
var _waiting: Animal
var _job_nodes := {}                   # iş → Job (yol haritanın kendi yolu olduğu için düğümü yok)
var _foreman: Animal                   # bugünün iş yerinde bekleyen kunduz usta
var _heads := {}                       # tabeladaki hayvan yüzleri (dokular burada tutulur)
var _time: float = 0.0
var _hop_wait: float = 1.5


func layout(screen_size: Vector2, design_area: Rect2, map_plan: Dictionary) -> void:
	screen = screen_size
	area = design_area
	plan = map_plan
	for lot: String in _nodes:
		_place_house(lot)
	if _waiting:
		_waiting.position = plan["lots"][today]
		_waiting.scale = Vector2.ONE * plan["animal"] / _waiting.size
	for id: String in _job_nodes:
		_place_job(id)
	if _foreman:
		_foreman.position = _foreman_at()
		_foreman.scale = Vector2.ONE * plan["job"] * 1.1 / _foreman.size
	queue_redraw()


## Bütün kasaba işleri (kayıttan)
func set_jobs(items: Dictionary) -> void:
	jobs = items.duplicate()
	for node: Node in _job_nodes.values():
		node.queue_free()
	_job_nodes.clear()
	for id: String in jobs:
		_make_job(id)
	_refresh_job()


func _make_job(id: String) -> void:
	if id == "yol":
		queue_redraw()
		return
	var node := Job.new()
	add_child(node)
	node.from_dict(jobs[id])
	node.underground = false
	node.z_index = 5
	_job_nodes[id] = node
	_place_job(id)


func _place_job(id: String) -> void:
	if plan.is_empty() or not _job_nodes.has(id):
		return
	var node: Job = _job_nodes[id]
	node.setup(plan["job"])
	node.position = plan["jobs"][id]


## Bugünün işi: kunduz usta yerinde bekler (eski iş varsa yenilenene kadar gizlenir); "" ile kalkar
func set_job(id: String) -> void:
	today_job = id
	_refresh_job()


func _refresh_job() -> void:
	for id: String in _job_nodes:
		_job_nodes[id].visible = id != today_job
	if _foreman:
		_foreman.queue_free()
		_foreman = null
	if today_job == "" or plan.is_empty():
		queue_redraw()
		return
	_foreman = Animal.new()
	add_child(_foreman)
	_foreman.z_index = 6
	_foreman.setup(Settings.animal("kunduz"), 256.0)
	_foreman.position = _foreman_at()
	_foreman.scale = Vector2.ONE * plan["job"] * 1.1 / _foreman.size
	_foreman.appear(0.4)
	queue_redraw()


func _foreman_at() -> Vector2:
	return plan["jobs"][today_job] + Vector2(0.0, plan["job"] * 0.05)


## İş bitti: yerinde büyüyerek belirir (yolda harita yolu asfalt olur)
func add_job(id: String, item: Dictionary) -> void:
	jobs[id] = item
	if _job_nodes.has(id):
		_job_nodes[id].queue_free()
		_job_nodes.erase(id)
	_make_job(id)
	if _job_nodes.has(id):
		var node: Job = _job_nodes[id]
		node.scale = Vector2.ZERO
		node.create_tween().tween_property(node, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Noktadaki iş yeri (yoksa "")
func job_at(point: Vector2) -> String:
	if plan.is_empty():
		return ""
	var h: float = plan["job"]
	for id: String in plan["jobs"]:
		var base: Vector2 = plan["jobs"][id]
		var rect := Rect2(base - Vector2(h * 0.75, h * 1.3), Vector2(h * 1.5, h * 1.45))
		if id == "yol":
			rect = Rect2(base - Vector2(h * 1.4, h * 1.3), Vector2(h * 2.8, h * 1.4))
		if rect.has_point(point):
			return id
	return ""


func job_center(id: String) -> Vector2:
	return plan["jobs"][id] - Vector2(0.0, plan["job"] * 0.45)


func has_job(id: String) -> bool:
	return jobs.has(id)


## Yapılmış işe dokunuldu: iş zıplar
func hop_job(id: String) -> void:
	if not _job_nodes.has(id):
		return
	var node: Job = _job_nodes[id]
	var tween := node.create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(node, "scale", Vector2(1.1, 0.9), 0.1)
	tween.tween_property(node, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Bütün evler (kayıttan)
func set_houses(items: Dictionary) -> void:
	houses = items.duplicate()
	for node: Node in _nodes.values():
		node.queue_free()
	_nodes.clear()
	# Arkadaki sıra önce eklenir (öndekiler onun önünde görünsün)
	for lot in Settings.LOTS:
		if houses.has(lot):
			_make_house(lot)
	_refresh_today()


func _make_house(lot: String) -> void:
	var house := Building.new()
	add_child(house)
	house.from_dict(houses[lot])
	house.lit = 1.0
	house.underground = false
	_nodes[lot] = house
	_place_house(lot)
	# Sıralama: arkadaki sıradaki evler öndekilerin arkasında
	var index := Settings.LOTS.find(lot)
	house.z_index = 1 if index < Settings.LOT_ROW else 3


func _place_house(lot: String) -> void:
	if plan.is_empty():
		return
	var house: Building = _nodes[lot]
	house.setup(plan["house"])
	house.position = plan["lots"][lot]


## Bugünün arsası: hayvan baretiyle bekler (eski evi varsa yenilenene kadar gizlenir); "" ile kalkar
func set_today(lot: String) -> void:
	today = lot
	_refresh_today()


func _refresh_today() -> void:
	for lot: String in _nodes:
		_nodes[lot].visible = lot != today
	if _waiting:
		_waiting.queue_free()
		_waiting = null
	if today == "" or plan.is_empty():
		queue_redraw()
		return
	_waiting = Animal.new()
	add_child(_waiting)
	_waiting.z_index = 2 if Settings.LOTS.find(today) < Settings.LOT_ROW else 4
	_waiting.setup(Settings.animal(Settings.owner_of(today)), 256.0)
	_waiting.position = plan["lots"][today]
	_waiting.scale = Vector2.ONE * plan["animal"] / _waiting.size
	_waiting.appear(0.2)
	queue_redraw()


## Ev bitti: arsasında büyüyerek belirir, ışıkları yanar
func add_house(lot: String, item: Dictionary) -> void:
	houses[lot] = item
	if _nodes.has(lot):
		_nodes[lot].queue_free()
	_make_house(lot)
	var house: Building = _nodes[lot]
	house.scale = Vector2.ZERO
	house.create_tween().tween_property(house, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Noktadaki arsa (ev ya da tabela çevresi; yoksa "")
func lot_at(point: Vector2) -> String:
	if plan.is_empty():
		return ""
	var h: float = plan["house"]
	var best := ""
	var best_d := INF
	for lot: String in plan["lots"]:
		var base: Vector2 = plan["lots"][lot]
		var rect := Rect2(base - Vector2(h * 0.6, h * 1.05), Vector2(h * 1.2, h * 1.2))
		if rect.has_point(point):
			var d := point.distance_to(base - Vector2(0.0, h * 0.45))
			if d < best_d:
				best = lot
				best_d = d
	return best


func lot_center(lot: String) -> Vector2:
	return plan["lots"][lot] - Vector2(0.0, plan["house"] * 0.45)


func has_house(lot: String) -> bool:
	return _nodes.has(lot)


## Yapılmış eve dokunuldu: ev zıplar
func hop_house(lot: String) -> void:
	if not _nodes.has(lot):
		return
	var house: Building = _nodes[lot]
	var tween := house.create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(house, "scale", Vector2(1.08, 0.9), 0.1)
	tween.tween_property(house, "scale", Vector2(0.95, 1.08), 0.12)
	tween.tween_property(house, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Bekleyen hayvan ve kunduz zıplar (boşta ipucu)
func hop_waiting() -> void:
	if _waiting:
		_waiting.hop()
	if _foreman:
		_foreman.hop()


func _process(delta: float) -> void:
	_time += delta
	_hop_wait -= delta
	if _hop_wait <= 0.0:
		_hop_wait = 2.2
		hop_waiting()
	queue_redraw()


# --- Çizim ---

func _draw() -> void:
	if plan.is_empty():
		return
	var rows: Array = plan["rows"]
	var road: Vector2 = plan["road"]
	var h: float = plan["house"]
	var horizon: float = rows[0] - h * 0.55
	# Gökyüzü ve tepeler
	var sky := PackedVector2Array([Vector2(0, 0), Vector2(screen.x, 0), Vector2(screen.x, horizon), Vector2(0, horizon)])
	draw_polygon(sky, PackedColorArray([SKY_TOP, SKY_TOP, SKY_BOTTOM, SKY_BOTTOM]))
	for k in 3:
		var x := fposmod(area.position.x + 200.0 + k * 420.0 + _time * 6.0, screen.x + 300.0) - 150.0
		_cloud(Vector2(x, area.position.y + 150.0 + (k % 2) * 40.0), 0.7 + 0.15 * (k % 2))
	_hills(horizon + 10.0, 50.0, 460.0)
	# Çimen: arkadaki teras, yol, öndeki çimen ekranın sonuna kadar
	draw_rect(Rect2(0, horizon, screen.x, screen.y - horizon), GRASS)
	draw_rect(Rect2(0, road.y, screen.x, screen.y - road.y), GRASS_FRONT)
	_draw_road(road)
	# Arsalar: toprak zemin; boşsa tabela; bugünün arsası parlar
	for lot: String in plan["lots"]:
		var base: Vector2 = plan["lots"][lot]
		_lot_ground(base, h)
		if lot == today:
			var a := 0.45 + 0.25 * sin(_time * 4.0)
			draw_arc(base + Vector2(0, -h * 0.02), h * 0.62, PI * 1.05, TAU - PI * 0.05, 24, Color(GLOW, a), 8.0, true)
			_ellipse(base, Vector2(h * 0.62, h * 0.14), Color(GLOW, a * 0.6))
		elif not _nodes.has(lot):
			_sign(base, h, lot)
	# Kasaba işlerinin yerleri: çimen yaması (köprüde dere); boşsa duba; bugünün işi parlar
	var jh: float = plan["job"]
	for id: String in plan["jobs"]:
		var base: Vector2 = plan["jobs"][id]
		if id != "yol":
			if id == "kopru":
				_ellipse(base + Vector2(0, jh * 0.04), Vector2(jh * 0.55, jh * 0.1), STREAM)
			else:
				_ellipse(base, Vector2(jh * 0.6, jh * 0.1), Color(GRASS.darkened(0.12), 0.8))
		if id == today_job:
			var a := 0.45 + 0.25 * sin(_time * 4.0)
			draw_arc(base, jh * 0.7, PI * 1.05, TAU - PI * 0.05, 24, Color(GLOW, a), 7.0, true)
		elif not jobs.has(id) and id != "yol":
			_cone(base + Vector2(jh * 0.0, 0.0), jh * 0.3)


# Yol: yol işi yapılmadıysa taşlı toprak; yapıldıysa asfalt ve işin renginde kesik çizgi
func _draw_road(road: Vector2) -> void:
	var paved := jobs.has("yol")
	draw_rect(Rect2(0, road.x, screen.x, road.y - road.x), ASPHALT if paved else ROAD)
	draw_line(Vector2(0, road.x), Vector2(screen.x, road.x), Color(OUT, 0.3), 3.0)
	draw_line(Vector2(0, road.y), Vector2(screen.x, road.y), Color(OUT, 0.3), 3.0)
	var mid := (road.x + road.y) / 2.0
	if not paved:
		var x := fmod(screen.x / 2.0, 53.0) - 53.0
		var k := 0
		while x < screen.x:
			Cizim.daire(self, Vector2(x, mid + ((k * 7) % 5 - 2) * (road.y - road.x) * 0.08), 4.0, ROAD_STONE)
			x += 53.0
			k += 1
		return
	var colors: Array = Settings.PAINTS.get(jobs["yol"].get("color", "kirmizi"), Settings.PAINTS["kirmizi"])
	var dash := 46.0
	var x0 := fmod(screen.x / 2.0, dash * 2.0) - dash * 2.0
	while x0 < screen.x:
		draw_line(Vector2(x0, mid), Vector2(x0 + dash, mid), colors[1], 6.0)
		x0 += dash * 2.0


func _cone(base: Vector2, h: float) -> void:
	var tri := PackedVector2Array([base + Vector2(-h * 0.3, 0), base + Vector2(0, -h), base + Vector2(h * 0.3, 0)])
	draw_colored_polygon(tri, CONE)
	draw_line(base + Vector2(-h * 0.18, -h * 0.4), base + Vector2(h * 0.18, -h * 0.4), Color.WHITE, 5.0)
	tri.append(tri[0])
	draw_polyline(tri, OUT, 3.0, true)


func _lot_ground(base: Vector2, h: float) -> void:
	_ellipse(base + Vector2(0, h * 0.02), Vector2(h * 0.6, h * 0.12), Color(OUT, 0.15))
	_ellipse(base, Vector2(h * 0.56, h * 0.1), LOT)


# Boş arsada tahta tabela: hayvan arsasında hayvanın yüzü, okul ve saat kulesinde bayrak
func _sign(base: Vector2, h: float, lot: String) -> void:
	var post := base + Vector2(0, -h * 0.05)
	draw_line(post, post + Vector2(0, -h * 0.42), OUT, 10.0, true)
	draw_line(post, post + Vector2(0, -h * 0.42), WOOD_DARK, 5.0, true)
	var board := Rect2(post + Vector2(-h * 0.24, -h * 0.68), Vector2(h * 0.48, h * 0.34))
	var box := StyleBoxFlat.new()
	box.bg_color = WOOD
	box.border_color = OUT
	box.set_border_width_all(4)
	box.set_corner_radius_all(8)
	box.anti_aliasing = true
	draw_style_box(box, board)
	if lot in Settings.ANIMALS:
		if not _heads.has(lot):
			_heads[lot] = Settings.animal(lot).head_texture
		var s := board.size.y * 1.15
		draw_texture_rect(_heads[lot], Rect2(board.get_center() - Vector2(s, s) / 2.0, Vector2(s, s)), false, Color(1, 1, 1, 0.9))
	else:
		var p := board.get_center() + Vector2(-h * 0.06, h * 0.1)
		draw_line(p, p + Vector2(0, -h * 0.2), OUT, 4.0, true)
		var flag := PackedVector2Array([p + Vector2(0, -h * 0.2), p + Vector2(h * 0.15, -h * 0.15), p + Vector2(0, -h * 0.1)])
		draw_colored_polygon(flag, FLAG)


func _hills(base_y: float, height: float, wave: float) -> void:
	var pts := PackedVector2Array()
	var x := 0.0
	while x <= screen.x + 20.0:
		var t := (x - screen.x / 2.0) / wave * TAU
		pts.append(Vector2(x, base_y - height * (0.6 + 0.4 * sin(t))))
		x += 20.0
	var outline := pts.duplicate()
	pts.append(Vector2(screen.x + 20.0, base_y))
	pts.append(Vector2(0, base_y))
	draw_colored_polygon(pts, HILL)
	draw_polyline(outline, Color(OUT, 0.15), 3.0, true)


func _cloud(c: Vector2, s: float) -> void:
	var parts := [[Vector2(-40, 8), 26.0], [Vector2(0, -6), 36.0], [Vector2(40, 8), 26.0], [Vector2(0, 14), 28.0]]
	for p in parts:
		Cizim.daire(self, c + p[0] * s, (p[1] + 4.0) * s, Color(OUT, 0.1))
	for p in parts:
		Cizim.daire(self, c + p[0] * s, p[1] * s, Color.WHITE)


func _ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for k in 28:
		var a := TAU * k / 28.0
		points.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	draw_colored_polygon(points, color)
