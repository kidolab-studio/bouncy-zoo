extends Node2D
# Tribün (Stands): pistin arkasında ekran boyunca uzanan üç basamaklı renkli sıralar ve üstünde tezahürat eden arkadaş
# hayvanlar (yarışmazlar, sporcuyu izleyip sevinirler). Arkadaşların arkasında sıraları dolduran kalabalık seyirci:
# küçük hayvan kafaları (kodla çizilir), bir kısmı el sallar, bir kısmı bayrak sallar; arka sıralarda sporcunun yüzlü,
# forma renginde pankartlar. Kalabalık hep hafifçe kıpırdar; cheer(true) ile stadyum dalgası geçer ve herkes zıplar.
# Arkadaşlar da arada bir kendiliğinden zıplar. Düğüm tasarım alanının sol üstündedir; sıralar ve kalabalık ekranın iki
# kenarına kadar uzanır, arkadaşlar tasarım alanında durur (ayarlar.gd SPECTATOR_SPOTS).

const Settings := preload("res://oyunlar/spor_senligi/ayarlar.gd")
const Animal := preload("res://oyunlar/spor_senligi/hayvan.gd")
const ROW_COLORS: Array[Color] = [Color("ff8fb0"), Color("ffcc4d"), Color("6cc6ff")]
const ROW_SIDE: Array[Color] = [Color("d9608a"), Color("d9a21e"), Color("3f9ad9")]
const OUT := Color("3b2f6b")
const WALL := Color("8f7fd1")
## Kalabalıktaki hayvan türleri: kafa rengi, kulak rengi
const CROWD_KINDS := [
	{"ears": "cat", "head": Color("f6b26b"), "ear": Color("e08a3c")},
	{"ears": "cat", "head": Color("cfcfdc"), "ear": Color("a9a9bd")},
	{"ears": "round", "head": Color("b98a5e"), "ear": Color("8f6440")},
	{"ears": "long", "head": Color("f7f2fb"), "ear": Color("ffc4d6")},
	{"ears": "floppy", "head": Color("e3b07a"), "ear": Color("a8743f")},
	{"ears": "big", "head": Color("cdc6e0"), "ear": Color("f2b8cf")},
	{"ears": "round", "head": Color("ffffff"), "ear": Color("4a4a5a"), "patches": true},
	{"ears": "floppy", "head": Color("fff4e3"), "ear": Color("c98d55")},
]
const SHIRTS: Array[Color] = [Color("ff6f91"), Color("ffc93c"), Color("4fb3ff"), Color("6fd36f"), Color("b18cff"), Color("ff9a3d")]
const CROWD_GAP := 34.0                # kalabalıkta yan yana iki seyircinin arası
const CROWD_HEAD := 14.0               # seyirci kafasının yarıçapı
const FAN_CLEAR := 50.0                # arkadaşın çevresinde (kendi sırasında ve önündeki sırada) seyirci oturmaz
const CROWD_FADE := 0.22               # kalabalığın renkleri bu kadar duvar rengine çekilir: arkadaşlar öne çıksın
const BANNER_GAP := 280.0              # iki pankartın en az arası
const BANNER_SIZE := Vector2(124, 54)
const BANNER_CLEAR := 85.0             # arka iki sıradaki arkadaşın yakınına pankart konmaz
const WAVE_SPEED := 1100.0             # stadyum dalgasının hızı (px/sn)
const CHEER_TIME := 2.6                # büyük sevinçte kalabalığın zıplama süresi
const REDRAW_STEP := 1.0 / 30.0        # kalabalık saniyede 30 kez çizilir

var _fans: Array[Node2D] = []
var _screen := Rect2(0, 0, 1280, 720)     # ekranın tamamı (yerel birimde)
var _avoid: Array[float] = []
var _crowd: Array[Dictionary] = []        # {x, row, kind, shirt, arms ("up" / "flag" / ""), phase}
var _banners: Array[Dictionary] = []      # {x, row, color, phase}
var _face: Texture2D                      # pankartlarda sporcunun yüzü
var _support := Color("ff6f91")           # sporcunun forma rengi (pankart, taraftar formaları)
var _time: float = 0.0
var _redraw: float = 0.0
var _wave_start: float = -100.0           # son stadyum dalgasının başladığı an
var _cheer_until: float = -100.0
var _small_until: float = -100.0
var _next_hop: float = 1.0


## ids[i] SPECTATOR_SPOTS[i]'ye oturur; avoid'deki x'lere yakın yerler boş kalır (kürsüdeki sporcunun ve madalya
## askısının arkası)
func setup(ids: Array[String], avoid: Array[float] = []) -> void:
	for fan in _fans:
		fan.queue_free()
	_fans.clear()
	_avoid = avoid.duplicate()
	# Arka sıradan öne doğru eklenir: öndeki arkadaş arkadakinin önünde çizilir
	for row in Settings.STAND_ROWS:
		for i in ids.size():
			var spot := Settings.SPECTATOR_SPOTS[i]
			if int(spot.y) != row or _near_avoid(spot.x, Settings.STAND_GAP):
				continue
			var fan := Animal.new()
			add_child(fan)
			fan.setup(Settings.animal(ids[i]), Settings.SPECTATOR_SIZE)
			fan.position = Settings.spectator_point(spot)
			fan.set_happy()
			fan.set_meta("spot", spot)
			_fans.append(fan)
	_build_crowd()


## Kalabalık bu sporcuyu destekler: pankartlarda yüzü, pankart ve taraftar formaları forma renginde
func support(animal_id: String, kit: Dictionary) -> void:
	var path := "res://oyunlar/spor_senligi/gorseller/yuz_%s.svg" % animal_id
	_face = load(path) if ResourceLoader.exists(path) else null
	var colors: Array = Settings.KIT_COLORS.get(kit.get("color", ""), [])
	_support = colors[1] if colors.size() > 1 else Color("ff6f91")
	queue_redraw()


func layout(screen: Rect2) -> void:
	_screen = screen
	_build_crowd()


## Bütün arkadaşlar bir yere bakar (sporcu, madalya)
func watch(point: Vector2) -> void:
	for fan in _fans:
		fan.watch(point)


## Sevinç: big ise arkadaşlar dans eder, kalabalıkta stadyum dalgası geçer ve herkes zıplar; değilse arkadaşlar birer
## kez zıplar, kalabalık kısa süre kıpırdanır (sırayla, dağınık)
func cheer(big: bool) -> void:
	for i in _fans.size():
		if big:
			_fans[i].dance(i * 0.08, 3)
		else:
			_fans[i].dance(i * 0.06, 1)
	if big:
		_wave_start = _time
		_cheer_until = _time + CHEER_TIME
	else:
		_small_until = _time + 0.9


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_redraw += delta
	if _redraw >= REDRAW_STEP:
		_redraw = 0.0
		queue_redraw()
	# Arkadaşlardan biri arada bir kendiliğinden zıplar
	_next_hop -= delta
	if _next_hop <= 0.0:
		_next_hop = randf_range(0.7, 1.6)
		if not _fans.is_empty():
			_fans[randi() % _fans.size()].hop()


# --- Kalabalığın yerleşimi ---

func _near_avoid(x: float, gap: float) -> bool:
	return _avoid.any(func(a: float) -> bool: return absf(x - a) < gap)


## Arkadaşın önünde (aynı sıra) ya da hemen önündeki sırada mı (orada seyirci oturursa arkadaşla karışır)
func _near_fan(x: float, row: int, clear: float) -> bool:
	for fan in _fans:
		var spot: Vector2 = fan.get_meta("spot")
		if (row == int(spot.y) or row == int(spot.y) + 1) and absf(x - spot.x) < clear:
			return true
	return false


# Yer ve görünüş konuma bağlı karışık sayılardan seçilir: ekran değişse de aynı seyirci aynı yerde aynı görünür
func _hash(a: int, b: int) -> int:
	var h := (a * 73856093) ^ (b * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))


func _build_crowd() -> void:
	_crowd.clear()
	_banners.clear()
	var left := _screen.position.x - CROWD_GAP
	var right := _screen.end.x + CROWD_GAP
	for row in Settings.STAND_ROWS:
		var shift := CROWD_GAP * 0.5 * (row % 2)
		var first := int(floor((left - shift) / CROWD_GAP))
		var last := int(ceil((right - shift) / CROWD_GAP))
		for i in range(first, last + 1):
			var h := _hash(i, row)
			var x := shift + i * CROWD_GAP + float(h % 9) - 4.0
			if _near_avoid(x, Settings.STAND_GAP * 0.8) or _near_fan(x, row, FAN_CLEAR):
				continue
			var arms := ""
			match (h >> 4) % 7:
				0, 1:
					arms = "up"
				2:
					arms = "flag"
			_crowd.append({"x": x, "row": row, "kind": (h >> 8) % CROWD_KINDS.size(), "shirt": (h >> 12) % 9,
				"arms": arms, "phase": float((h >> 16) % 628) / 100.0})
	# Pankartlar ekranın içinde, arka iki sırada, aralarında en az BANNER_GAP; arkadaşların ve boş bırakılan yerlerin
	# yakınında yok
	var last_x := -INF
	var k := int(floor(left / 50.0))
	while k * 50.0 < right:
		var bx := k * 50.0
		var inside := bx - BANNER_SIZE.x * 0.6 > _screen.position.x and bx + BANNER_SIZE.x * 0.6 < _screen.end.x
		if inside and bx - last_x >= BANNER_GAP and not _near_avoid(bx, Settings.STAND_GAP + 30.0) \
				and not _near_fan(bx, 0, BANNER_CLEAR) and not _near_fan(bx, 1, BANNER_CLEAR):
			_banners.append({"x": bx, "row": _banners.size() % 2, "phase": float(_hash(k, 99) % 628) / 100.0,
				"alt": _banners.size() % 3})
			last_x = bx
		k += 1
	queue_redraw()


# --- Çizim ---

func _draw() -> void:
	var left := _screen.position.x - 10.0
	var right := _screen.end.x + 10.0
	# Arkadaki duvar ve sıralar (önden görünen basamaklar: üst yüz açık, ön yüz koyu)
	var back_top := Settings.STAND_TOP - 30.0
	var bottom := Settings.STAND_TOP + Settings.STAND_ROWS * Settings.STAND_ROW_HEIGHT
	draw_rect(Rect2(left, back_top, right - left, bottom - back_top), WALL)
	draw_line(Vector2(left, back_top), Vector2(right, back_top), OUT, 5.0)
	# Duvarın üstünde flama dizisi
	var flag_w := 46.0
	var x := left
	var k := 0
	while x < right:
		var c: Color = [Color("ff5a6e"), Color("ffd23f"), Color("5cc95c"), Color("4fa8ff"), Color("a66bff")][k % 5]
		draw_colored_polygon(PackedVector2Array([Vector2(x, back_top), Vector2(x + flag_w, back_top), Vector2(x + flag_w / 2.0, back_top + 30.0)]), c)
		x += flag_w + 8.0
		k += 1
	# Her sıra: basamağın üst yüzü, o sıranın seyircileri (bacakları basamağın ön yüzünün arkasında kalır), ön yüz.
	# Arka sıradan öne: öndeki seyircinin kafası arkadaki basamağın önünde görünür.
	for row in Settings.STAND_ROWS:
		var y := Settings.STAND_TOP + row * Settings.STAND_ROW_HEIGHT
		var seat := Settings.STAND_ROW_HEIGHT * 0.4
		draw_rect(Rect2(left, y, right - left, seat), ROW_COLORS[row % 3])
		for banner in _banners:
			if banner["row"] == row:
				_draw_banner(banner, y)
		for person in _crowd:
			if person["row"] == row:
				_draw_person(person, y)
		draw_rect(Rect2(left, y + seat, right - left, Settings.STAND_ROW_HEIGHT - seat), ROW_SIDE[row % 3])
		draw_line(Vector2(left, y + seat), Vector2(right, y + seat), OUT, 3.0)
		draw_line(Vector2(left, y + Settings.STAND_ROW_HEIGHT), Vector2(right, y + Settings.STAND_ROW_HEIGHT), OUT, 3.0)


## Seyircinin o anki yüksekliği: hafif kıpırtı, kısa sevinçte zıplama, büyük sevinçte stadyum dalgası ve zıplama
func _lift(px: float, phase: float) -> float:
	var lift := sin(_time * 3.2 + phase) * 1.5
	var since := _time - _wave_start
	if since < 4.0:
		var front := _screen.position.x - 80.0 + since * WAVE_SPEED
		lift += 20.0 * exp(-pow((px - front) / 70.0, 2.0))
	if _time < _cheer_until or _time < _small_until:
		lift += absf(sin(_time * 9.0 + phase * 1.7)) * (9.0 if _time < _cheer_until else 5.0)
	return lift


func _excited(px: float) -> bool:
	if _time < _cheer_until or _time < _small_until:
		return true
	var front := _screen.position.x - 80.0 + (_time - _wave_start) * WAVE_SPEED
	return absf(px - front) < 120.0


func _draw_person(p: Dictionary, row_y: float) -> void:
	var kind: Dictionary = CROWD_KINDS[p["kind"]]
	var head_color: Color = kind["head"].lerp(WALL, CROWD_FADE)
	var ear_color: Color = kind["ear"].lerp(WALL, CROWD_FADE)
	var px: float = p["x"]
	var phase: float = p["phase"]
	var lift := _lift(px, phase)
	var excited := _excited(px)
	var head := Vector2(px, row_y - CROWD_HEAD - 2.0 - lift)
	var r := CROWD_HEAD
	# Üç seyirciden biri sporcunun forma renginde (taraftar)
	var shirt: Color = (_support if p["shirt"] >= SHIRTS.size() else SHIRTS[p["shirt"]]).lerp(WALL, CROWD_FADE)
	var body := Vector2(px, row_y + 13.0 - lift * 0.6)
	draw_circle(body, 16.5, OUT)
	draw_circle(body, 14.0, shirt)
	# Kollar: el sallayan iki kolunu havaya kaldırır; bayraklının bir elinde bayrak sopası
	var arms: String = p["arms"]
	var up := arms == "up" or excited
	if up or arms == "flag":
		var swing := sin(_time * (7.0 if excited else 4.0) + phase) * 0.35
		for side in [-1.0, 1.0]:
			if arms == "flag" and side > 0.0:
				continue
			var shoulder := body + Vector2(side * 10.0, -6.0)
			var hand := shoulder + Vector2(side * 12.0, -30.0).rotated(swing * side)
			draw_line(shoulder, hand, OUT, 8.5)
			draw_line(shoulder, hand, shirt, 5.0)
			draw_circle(hand, 5.0, OUT)
			draw_circle(hand, 3.6, head_color)
		if arms == "flag":
			_draw_hand_flag(body + Vector2(10.0, -6.0), swing, shirt)
	# Kulaklar (kafanın arkasında; önce koyu çerçeve)
	var ear_pts := _ear_points(kind["ears"], head, r)
	for e in ear_pts:
		_draw_ear(kind["ears"], e, r, OUT, 2.5)
	draw_circle(head, r + 2.5, OUT)
	for e in ear_pts:
		_draw_ear(kind["ears"], e, r, ear_color, 0.0)
	draw_circle(head, r, head_color)
	# Yüz: göz ve gülen ağız (sevinçte kocaman açık ağız)
	if kind.get("patches", false):
		draw_circle(head + Vector2(-5.0, -1.0), 4.0, Color("4a4a5a"))
		draw_circle(head + Vector2(5.0, -1.0), 4.0, Color("4a4a5a"))
		draw_circle(head + Vector2(-5.0, -1.5), 1.8, Color.WHITE)
		draw_circle(head + Vector2(5.0, -1.5), 1.8, Color.WHITE)
	else:
		draw_circle(head + Vector2(-5.0, -2.0), 2.2, OUT)
		draw_circle(head + Vector2(5.0, -2.0), 2.2, OUT)
	if excited:
		draw_circle(head + Vector2(0.0, 5.0), 4.2, OUT)
		draw_circle(head + Vector2(0.0, 6.5), 2.2, Color("ff7a8a"))
	else:
		draw_arc(head + Vector2(0.0, 2.5), 4.5, 0.3, PI - 0.3, 8, OUT, 2.0)
	draw_circle(head + Vector2(-8.5, 3.0), 2.6, Color(1.0, 0.5, 0.6, 0.45))
	draw_circle(head + Vector2(8.5, 3.0), 2.6, Color(1.0, 0.5, 0.6, 0.45))


func _ear_points(ears: String, head: Vector2, r: float) -> Array[Vector2]:
	match ears:
		"long":
			return [head + Vector2(-5.5, -r - 9.0), head + Vector2(5.5, -r - 9.0)]
		"floppy":
			return [head + Vector2(-r + 1.0, -1.0), head + Vector2(r - 1.0, -1.0)]
		"big":
			return [head + Vector2(-r * 0.8, -r * 0.75), head + Vector2(r * 0.8, -r * 0.75)]
		"cat":
			return [head + Vector2(-r * 0.6, -r * 0.7), head + Vector2(r * 0.6, -r * 0.7)]
	return [head + Vector2(-r * 0.72, -r * 0.72), head + Vector2(r * 0.72, -r * 0.72)]


func _draw_ear(ears: String, at: Vector2, r: float, color: Color, grow: float) -> void:
	match ears:
		"long":
			var pts := PackedVector2Array()
			for i in 12:
				var a := TAU * i / 12.0
				pts.append(at + Vector2(cos(a) * (4.5 + grow), sin(a) * (11.0 + grow)))
			draw_colored_polygon(pts, color)
		"floppy":
			var pts := PackedVector2Array()
			for i in 12:
				var a := TAU * i / 12.0
				pts.append(at + Vector2(cos(a) * (5.0 + grow), sin(a) * (9.0 + grow)) + Vector2(0.0, 4.0))
			draw_colored_polygon(pts, color)
		"cat":
			var tip := at + Vector2(0.0, -r * 0.55 - grow)
			var base_l := at + Vector2(-6.5 - grow, 4.0 + grow * 0.5)
			var base_r := at + Vector2(6.5 + grow, 4.0 + grow * 0.5)
			draw_colored_polygon(PackedVector2Array([base_l, tip, base_r]), color)
		"big":
			draw_circle(at, r * 0.55 + grow, color)
		_:
			draw_circle(at, r * 0.36 + grow, color)


## Seyircinin elindeki küçük üçgen bayrak (rüzgârda dalgalanır)
func _draw_hand_flag(shoulder: Vector2, swing: float, color: Color) -> void:
	var hand := shoulder + Vector2(12.0, -30.0).rotated(swing)
	var top := hand + Vector2(4.0, -26.0).rotated(swing * 0.5)
	draw_line(hand, top, OUT, 3.0)
	var flutter := sin(_time * 10.0 + shoulder.x) * 3.0
	var tri := PackedVector2Array([top, top + Vector2(0.0, 15.0), top + Vector2(24.0, 7.5 + flutter)])
	draw_colored_polygon(tri, color.lightened(0.15))
	draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), OUT, 2.0)


## Pankart: iki seyircinin taşıdığı sopaların arasında kumaş; ortada sporcunun yüzü, yanlarda kalp ya da yıldız
func _draw_banner(b: Dictionary, row_y: float) -> void:
	var bx: float = b["x"]
	var phase: float = b["phase"]
	var bob := sin(_time * 2.6 + phase) * 3.0 + _lift(bx, phase) * 0.8
	var size := BANNER_SIZE
	var tilt := sin(_time * 1.9 + phase) * 0.04
	var center := Vector2(bx, row_y - 76.0 - bob)
	var half := size / 2.0
	var corners: Array[Vector2] = []
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		corners.append(center + (c * half).rotated(tilt))
	# Sopalar (kumaşın iki üst köşesinden aşağı, taşıyanların arkasına iner)
	for top: Vector2 in [corners[0], corners[1]]:
		var foot := top + Vector2(0.0, size.y + 60.0)
		draw_line(top, foot, OUT, 5.0)
		draw_line(top, foot, Color("c98d55"), 2.5)
	var cloth := PackedVector2Array(corners)
	var color: Color = _support if b["alt"] != 1 else Color.WHITE
	draw_colored_polygon(cloth, color)
	# Alt kenarda dalgalı şerit
	var stripe := color.darkened(0.2) if b["alt"] != 1 else _support
	var s0 := corners[3].lerp(corners[0], 0.22)
	var s1 := corners[2].lerp(corners[1], 0.22)
	draw_colored_polygon(PackedVector2Array([s0, s1, corners[2], corners[3]]), stripe)
	draw_polyline(PackedVector2Array(corners + [corners[0]]), OUT, 3.0)
	# Ortada sporcunun yüzü (beyaz yuvarlakta), yanlarda kalp ya da yıldız
	draw_circle(center, 22.0, OUT)
	draw_circle(center, 19.5, Color.WHITE)
	if _face:
		var s := 36.0
		draw_texture_rect(_face, Rect2(center - Vector2(s, s) / 2.0, Vector2(s, s)), false)
	else:
		_draw_star(center, 13.0, Color("ffcc33"))
	var deco: Color = Color.WHITE if b["alt"] != 1 else Color("ff5a7a")
	for side in [-1.0, 1.0]:
		var at: Vector2 = center + Vector2(side * 42.0, -3.0).rotated(tilt)
		if b["alt"] == 2:
			_draw_star(at, 10.0, Color("ffe066"))
		else:
			_draw_heart(at, 9.0, deco)


func _draw_star(center: Vector2, radius: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + i * PI / 5.0
		pts.append(center + Vector2(cos(a), sin(a)) * (radius if i % 2 == 0 else radius * 0.45))
	draw_colored_polygon(pts, color)
	draw_polyline(pts + PackedVector2Array([pts[0]]), OUT, 2.0)


func _draw_heart(center: Vector2, size: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var t := TAU * i / 24.0
		var hx := 16.0 * pow(sin(t), 3.0)
		var hy := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		pts.append(center + Vector2(hx, hy) * size / 16.0)
	draw_colored_polygon(pts, color)
	draw_polyline(pts + PackedVector2Array([pts[0]]), OUT, 2.0)
