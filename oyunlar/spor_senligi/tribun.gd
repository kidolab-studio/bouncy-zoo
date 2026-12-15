extends Node2D
# Tribün (Stands): pistin arkasında ekran boyunca uzanan üç basamaklı renkli sıralar ve üstünde tezahürat eden arkadaş
# hayvanlar (yarışmazlar, sporcuyu izleyip sevinirler). Arkadaşların arasında seyrek bir kalabalık: oyunun hayvanları
# tam boy (gövde ve gülen yüzlü kafa, gorseller/yuz_<ad>.svg), üstlerinde düz renkli atlet; kimi kollarını kaldırmış,
# kimi bayrak sallıyor. Arka sıralarda sporcunun yüzlü, forma renginde pankartlar. Kalabalık hafifçe sallanır; cheer(true) ile
# stadyum dalgası geçer ve herkes zıplar. Arkadaşlar da arada bir kendiliğinden zıplar.
# Hız için her şey bir kez çizilir (sıralar, seyirciler, pankartlar); karede yalnızca seyircilerin ve pankartların yeri
# değişir. Düğüm tasarım alanının sol üstündedir; sıralar ve kalabalık ekranın iki kenarına kadar uzanır, arkadaşlar
# tasarım alanında durur (ayarlar.gd SPECTATOR_SPOTS).

const Settings := preload("res://oyunlar/spor_senligi/ayarlar.gd")
const Animal := preload("res://oyunlar/spor_senligi/hayvan.gd")
const Kit := preload("res://oyunlar/spor_senligi/forma.gd")
const ROW_COLORS: Array[Color] = [Color("ff8fb0"), Color("ffcc4d"), Color("6cc6ff")]
const ROW_SIDE: Array[Color] = [Color("d9608a"), Color("d9a21e"), Color("3f9ad9")]
const OUT := Color("3b2f6b")
const CROWD_GAP := 210.0               # bir sırada iki seyircinin arası (sıralar kaydırılmış: ROW_SHIFT)
const ROW_SHIFT: Array[float] = [0.0, 140.0, 70.0]
const CROWD_SIZE := 84.0               # seyircinin boyu (256'lık tuvalin ekrandaki boyu; arkadaşlardan biraz küçük)
const FAN_CLEAR := 60.0                # arkadaşın çevresinde (kendi sırası, arkası ve önü) seyirci oturmaz
const BANNER_GAP := 460.0              # iki pankartın en az arası
const BANNER_SIZE := Vector2(124, 54)
const BANNER_CLEAR := 85.0             # arka iki sıradaki arkadaşın yakınına pankart konmaz
const WAVE_SPEED := 1100.0             # stadyum dalgasının hızı (px/sn)
const CHEER_TIME := 2.6                # büyük sevinçte kalabalığın zıplama süresi

var _fans: Array[Node2D] = []
var _screen := Rect2(0, 0, 1280, 720)     # ekranın tamamı (yerel birimde)
var _avoid: Array[float] = []
var _crowd_layer: Node2D                  # seyirciler ve pankartlar (arkadaşların arkasında)
var _crowd: Array[Node2D] = []            # meta: "base" (oturduğu yer), "phase"
var _banners: Array[Node2D] = []
var _athlete := ""
var _support := Color("ff6f91")           # sporcunun forma rengi (pankart)
var _support_key: String = Settings.DEFAULT_KIT["color"]  # taraftarların atleti (KIT_COLORS anahtarı)
var _time: float = 0.0
var _wave_start: float = -100.0           # son stadyum dalgasının başladığı an
var _cheer_until: float = -100.0
var _small_until: float = -100.0
var _next_hop: float = 1.0


func _init() -> void:
	_crowd_layer = Node2D.new()
	add_child(_crowd_layer)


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


## Kalabalık bu sporcuyu destekler: pankartlarda yüzü, pankart ve taraftar formaları forma renginde; kalabalıkta
## sporcunun hayvanı yok
func support(animal_id: String, kit: Dictionary) -> void:
	_athlete = animal_id
	var colors: Array = Settings.KIT_COLORS.get(kit.get("color", ""), [])
	_support = colors[1] if colors.size() > 1 else Color("ff6f91")
	_support_key = kit.get("color", "") if colors.size() > 1 else Settings.DEFAULT_KIT["color"]
	_build_crowd()


func layout(screen: Rect2) -> void:
	_screen = screen
	queue_redraw()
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
	for person in _crowd:
		var base: Vector2 = person.get_meta("base")
		var phase: float = person.get_meta("phase")
		person.position = base - Vector2(0.0, _lift(base.x, phase))
		person.rotation = sin(_time * (6.0 if _cheering() else 2.4) + phase) * (0.12 if _cheering() else 0.05)
	for banner in _banners:
		var base: Vector2 = banner.get_meta("base")
		var phase: float = banner.get_meta("phase")
		banner.position = base - Vector2(0.0, sin(_time * 2.6 + phase) * 3.0 + _lift(base.x, phase) * 0.8)
		banner.rotation = sin(_time * 1.9 + phase) * 0.04
	# Arkadaşlardan biri arada bir kendiliğinden zıplar (sevinç dansını bölmez)
	_next_hop -= delta
	if _next_hop <= 0.0:
		_next_hop = randf_range(0.9, 2.0)
		if not _fans.is_empty() and not _cheering():
			_fans[randi() % _fans.size()].hop()


func _cheering() -> bool:
	return _time < _cheer_until or _time < _small_until


## Seyircinin o anki yüksekliği: hafif kıpırtı, sevinçte zıplama, büyük sevinçte stadyum dalgası
func _lift(px: float, phase: float) -> float:
	var lift := sin(_time * 3.2 + phase) * 2.0
	var since := _time - _wave_start
	if since < 4.0:
		var front := _screen.position.x - 80.0 + since * WAVE_SPEED
		lift += 24.0 * exp(-pow((px - front) / 80.0, 2.0))
	if _cheering():
		lift += absf(sin(_time * 9.0 + phase * 1.7)) * (12.0 if _time < _cheer_until else 6.0)
	return lift


# --- Kalabalığın yerleşimi ---

func _near_avoid(x: float, gap: float) -> bool:
	return _avoid.any(func(a: float) -> bool: return absf(x - a) < gap)


## Arkadaşın yakınında mı (kendi sırasında, arkasındaki ya da önündeki sırada; orada seyirci arkadaşla karışır)
func _near_fan(x: float, row: int, clear: float) -> bool:
	for fan in _fans:
		var spot: Vector2 = fan.get_meta("spot")
		if absi(row - int(spot.y)) <= 1 and absf(x - spot.x) < clear:
			return true
	return false


# Yer ve görünüş konuma bağlı karışık sayılardan seçilir: ekran değişse de aynı seyirci aynı yerde aynı görünür
func _hash(a: int, b: int) -> int:
	var h := (a * 73856093) ^ (b * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))


func _build_crowd() -> void:
	for node in _crowd + _banners:
		node.queue_free()
	_crowd.clear()
	_banners.clear()
	var species: Array[String] = []
	for id in Settings.ANIMALS:
		if id != _athlete:
			species.append(id)
	var left := _screen.position.x - CROWD_GAP
	var right := _screen.end.x + CROWD_GAP
	var seat := Settings.STAND_ROW_HEIGHT * 0.4
	# Pankartlar (seyircilerin arkasında): ekranın içinde, arka iki sırada, aralarında en az BANNER_GAP; arkadaşların
	# ve boş bırakılan yerlerin yakınında yok
	var last_x := -INF
	var k := int(floor(left / 50.0))
	while k * 50.0 < right:
		var bx := k * 50.0
		var inside := bx - BANNER_SIZE.x * 0.6 > _screen.position.x and bx + BANNER_SIZE.x * 0.6 < _screen.end.x
		if inside and bx - last_x >= BANNER_GAP and not _near_avoid(bx, Settings.STAND_GAP + 30.0) \
				and not _near_fan(bx, 0, BANNER_CLEAR) and not _near_fan(bx, 1, BANNER_CLEAR):
			var row := _banners.size() % 2
			var banner := Banner.new(_athlete, _support, _banners.size() % 3)
			banner.set_meta("base", Vector2(bx, Settings.STAND_TOP + row * Settings.STAND_ROW_HEIGHT + seat))
			banner.set_meta("phase", float(_hash(k, 99) % 628) / 100.0)
			banner.position = banner.get_meta("base")
			_crowd_layer.add_child(banner)
			_banners.append(banner)
			last_x = bx
		k += 1
	# Seyirciler arka sıradan öne (öndeki arkadakinin önünde çizilir); basamağın üstüne oturur
	for row in Settings.STAND_ROWS:
		var first := int(floor((left - ROW_SHIFT[row]) / CROWD_GAP))
		var last := int(ceil((right - ROW_SHIFT[row]) / CROWD_GAP))
		for i in range(first, last + 1):
			var h := _hash(i, row)
			var x := ROW_SHIFT[row] + i * CROWD_GAP + float(h % 41) - 20.0
			if _near_avoid(x, Settings.STAND_GAP) or _near_fan(x, row, FAN_CLEAR):
				continue
			var keys: Array = Settings.KIT_COLORS.keys()
			var shirt: String = _support_key if (h >> 12) % 3 == 0 else keys[(h >> 14) % keys.size()]
			var arms: String = ["up", "flag", "", ""][(h >> 4) % 4]
			var person := CrowdFan.new(species[(h >> 8) % species.size()], shirt, arms)
			person.set_meta("base", Vector2(x, Settings.STAND_TOP + row * Settings.STAND_ROW_HEIGHT + seat))
			person.set_meta("phase", float((h >> 16) % 628) / 100.0)
			person.position = person.get_meta("base")
			_crowd_layer.add_child(person)
			_crowd.append(person)


# --- Çizim (yalnızca ekran değişince) ---

func _draw() -> void:
	var left := _screen.position.x - 10.0
	var right := _screen.end.x + 10.0
	# Arkadaki duvar ve sıralar (önden görünen basamaklar: üst yüz açık, ön yüz koyu)
	var back_top := Settings.STAND_TOP - 30.0
	var bottom := Settings.STAND_TOP + Settings.STAND_ROWS * Settings.STAND_ROW_HEIGHT
	draw_rect(Rect2(left, back_top, right - left, bottom - back_top), Color("8f7fd1"))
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
	for row in Settings.STAND_ROWS:
		var y := Settings.STAND_TOP + row * Settings.STAND_ROW_HEIGHT
		var seat := Settings.STAND_ROW_HEIGHT * 0.4
		draw_rect(Rect2(left, y, right - left, seat), ROW_COLORS[row % 3])
		draw_rect(Rect2(left, y + seat, right - left, Settings.STAND_ROW_HEIGHT - seat), ROW_SIDE[row % 3])
		draw_line(Vector2(left, y + seat), Vector2(right, y + seat), OUT, 3.0)
		draw_line(Vector2(left, y + Settings.STAND_ROW_HEIGHT), Vector2(right, y + Settings.STAND_ROW_HEIGHT), OUT, 3.0)


## Seyircilerin ve pankartların ortak çizim yardımcıları
class Paint:
	static func face(animal_id: String) -> Texture2D:
		var path := "res://oyunlar/spor_senligi/gorseller/yuz_%s.svg" % animal_id
		return load(path) if ResourceLoader.exists(path) else null

	static func star(item: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
		var pts := PackedVector2Array()
		for i in 10:
			var a := -PI / 2.0 + i * PI / 5.0
			pts.append(center + Vector2(cos(a), sin(a)) * (radius if i % 2 == 0 else radius * 0.45))
		item.draw_colored_polygon(pts, color)
		item.draw_polyline(pts + PackedVector2Array([pts[0]]), OUT, 2.0)

	static func heart(item: CanvasItem, center: Vector2, size: float, color: Color) -> void:
		var pts := PackedVector2Array()
		for i in 24:
			var t := TAU * i / 24.0
			var hx := 16.0 * pow(sin(t), 3.0)
			var hy := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
			pts.append(center + Vector2(hx, hy) * size / 16.0)
		item.draw_colored_polygon(pts, color)
		item.draw_polyline(pts + PackedVector2Array([pts[0]]), OUT, 2.0)


## Kalabalıktan bir seyirci: tam boy hayvan (arkadaşlarla aynı gövde çizimi, gülen yüzlü kafa), gövdesinde düz renkli
## atlet; kollar havada ya da elde bayrak (kollar gövdenin arkasından çıkar). Hepsi hayvanın 256'lık tuvalinde çizilir.
## Ayak noktası (0, 0) basamağın ön kenarında; bir kez çizilir, tribün yerini ve eğimini değiştirir.
class CrowdFan extends Node2D:
	var body: Texture2D
	var face: Texture2D
	var torso: float = 52.0
	var kit: Dictionary
	var arms: String

	func _init(animal_id: String, color_key: String, arm_pose: String) -> void:
		var data := Settings.animal(animal_id)
		if data:
			body = data.body_texture
			torso = data.torso_width
		face = Paint.face(animal_id)
		kit = {"color": color_key, "pattern": "duz", "emblem": "yok", "accessory": "yok"}
		arms = arm_pose

	func _draw() -> void:
		var s := CROWD_SIZE / Animal.CANVAS
		draw_set_transform(-Animal.FEET * s, 0.0, Vector2.ONE * s)
		var sleeve: Color = Kit.colors(kit)[1]
		if arms != "":
			for side in [-1.0, 1.0]:
				if arms == "flag" and side < 0.0:
					continue
				# Kafa geniş: el kafanın yanından görünsün diye kol dışa açılır
				var shoulder: Vector2 = Vector2(128.0 + side * 40.0, 198.0)
				var hand: Vector2 = shoulder + Vector2(side * 82.0, -96.0)
				draw_line(shoulder, hand, OUT, 26.0)
				draw_line(shoulder, hand, sleeve, 16.0)
				Cizim.daire(self, hand, 15.0, OUT)
				Cizim.daire(self, hand, 11.0, Color.WHITE)
				if arms == "flag":
					var top := hand + Vector2(8.0, -84.0)
					draw_line(hand, top, OUT, 8.0)
					var tri := PackedVector2Array([top, top + Vector2(0.0, 44.0), top + Vector2(72.0, 22.0)])
					draw_colored_polygon(tri, sleeve.lightened(0.2))
					draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), OUT, 5.0)
		if body:
			draw_texture_rect(body, Rect2(Vector2.ZERO, Vector2.ONE * Animal.CANVAS), false)
			Kit.draw_shirt(self, torso, kit)
		if face:
			draw_texture_rect(face, Rect2(Vector2.ZERO, Vector2.ONE * Animal.CANVAS), false)
		draw_set_transform(Vector2.ZERO)


## Pankart: iki sopanın arasında kumaş; ortada sporcunun yüzü, yanlarda kalp ya da yıldız. Sopaların dibi (0, 0).
class Banner extends Node2D:
	var face: Texture2D
	var color: Color
	var alt: int

	func _init(animal_id: String, support_color: Color, style: int) -> void:
		face = Paint.face(animal_id)
		color = support_color
		alt = style

	func _draw() -> void:
		var size := BANNER_SIZE
		var center := Vector2(0.0, -94.0)
		var half := size / 2.0
		for px in [-half.x, half.x]:
			draw_line(Vector2(px, center.y - half.y), Vector2(px, 0.0), OUT, 5.0)
			draw_line(Vector2(px, center.y - half.y), Vector2(px, 0.0), Color("c98d55"), 2.5)
		var cloth_color := color if alt != 1 else Color.WHITE
		var rect := Rect2(center - half, size)
		draw_rect(rect, cloth_color)
		var stripe := cloth_color.darkened(0.2) if alt != 1 else color
		draw_rect(Rect2(rect.position.x, rect.end.y - size.y * 0.22, size.x, size.y * 0.22), stripe)
		draw_rect(rect, OUT, false, 3.0)
		Cizim.daire(self, center, 22.0, OUT)
		Cizim.daire(self, center, 19.5, Color.WHITE)
		if face:
			draw_texture_rect(face, Rect2(center - Vector2(18, 18), Vector2(36, 36)), false)
		else:
			Paint.star(self, center, 13.0, Color("ffcc33"))
		for side in [-1.0, 1.0]:
			var at: Vector2 = center + Vector2(side * 42.0, -3.0)
			if alt == 2:
				Paint.star(self, at, 10.0, Color("ffe066"))
			else:
				Paint.heart(self, at, 9.0, Color.WHITE if alt != 1 else Color("ff5a7a"))
