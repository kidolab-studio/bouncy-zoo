extends Node2D
# Arka plan (Backdrop): iki ekran, kodla çizilir ve görünen alanın tamamını kaplar.
#   "station": itfaiye istasyonu: tuğla duvar, beton zemin, tavandaki delikten inen kayma direği, takım askısı,
#   duvarda alarm lambası (çalarken döner ve kırmızı yanar), sağda aracın durduğu büyük kapı (açık, dışarısı görünür).
#   "agac": sokak: gökyüzü, bulutlar, uzakta evler, çimen ve kaldırım, sağda büyük ağaç ve sola uzanan dalı.
#   "cop": aynı sokak, ağaç yerine kaldırımda tekerlekli büyük yeşil çöp kutusu (alevler oyunun düğümleri).
#   "ev": sağda dört katlı ev; soldaki pencerelerin yanında kat kadar sarı nokta. Yanan kattaki pencerenin kepenkleri
#   kapalı, üstünden duman tüter (smoke_floor); açılınca (window_open) içerisi görünür (alevler oyunun düğümleri).
#   "cati": sağda iki katlı, beşik çatılı ev; kurtarılacak hayvan çatının sol eteğinde oturur.
#   "bodrum": sağda evin kesiti; alt kattaki bodrum suyla dolu (flood 0..1), sol duvarında hortumun takılacağı
#   lomboz; araçla ev arasında iki direkli çamaşır ipi ve mandalları (eşyalar oyunun düğümleri).
#   "kopru": sağda gölet, üstünde merdivenle çıkılan taş köprü; suda simit (hayvan oyunun düğümü).
#   "yol": kavşak: düz yol ve sağa yukarı kıvrılan yokuş; tabelada iki ok ve evler (route_colors: [yokuş, düz]).
# Sahneye göre kurtarma noktası (rescue_point), hayvanın yeri (pet_seat) ve merdivenin geçemeyeceği duvar (wall_x).

const OUT := Color("3b2f6b")
const BRICK := Color("f2b48f")
const BRICK_LINE := Color("dc9672")
const FLOOR := Color("cfc8c0")
const FLOOR_DARK := Color("b8b0a7")
const POLE := Color("f3c94e")
const POLE_LIGHT := Color("fff0a8")
const METAL := Color("c9c3d6")
const SKY_TOP := Color("8fd3ff")
const SKY_BOTTOM := Color("dff4ff")
const GRASS := Color("8fd66b")
const GRASS_DARK := Color("6fbd4f")
const WALK := Color("e2dcd2")
const TRUNK := Color("b07a4f")
const TRUNK_DARK := Color("8a5a38")
const LEAF := [Color("6fcf5a"), Color("58b84a"), Color("84de6c")]
const HOUSES := [Color("ffd6a5"), Color("cdb4ff"), Color("a0e7e5"), Color("ffc8dd"), Color("fdffb6")]
const BIN := Color("5cc95c")
const BIN_DARK := Color("3fa35a")
const BIN_LIGHT := Color("8fe09a")
const ROOFS := [Color("e76f51"), Color("8a6fd1"), Color("3fa7a3"), Color("e07aa0"), Color("e0b84a")]

var mode: String = "station"
var smoke_floor: int = 0:
	set(value):
		smoke_floor = value
		queue_redraw()
var window_open: bool = false:
	set(value):
		window_open = value
		queue_redraw()
var alarm: bool = false:
	set(value):
		alarm = value
		queue_redraw()
var flood: float = 1.0:                 # bodrumdaki su (1 dolu, 0 boş)
	set(value):
		flood = value
		queue_redraw()
var tree: float = 1.0:                  # dalın yüksekliği (0 alçak .. 1 yüksek)
	set(value):
		tree = value
		queue_redraw()
var route_colors: Array = []:           # tabeladaki evlerin renkleri [yokuş, düz]
	set(value):
		route_colors = value
		queue_redraw()

var _screen: Vector2
var _plan: Dictionary = {}
var _area: Rect2
var _time: float = 0.0


func layout(screen: Vector2, area: Rect2, plan: Dictionary) -> void:
	_screen = screen
	_area = area
	_plan = plan
	queue_redraw()


func show_mode(new_mode: String) -> void:
	mode = new_mode
	queue_redraw()


## Alarm lambasının yeri (istasyonda; garaj kapısının üstünde)
func alarm_point() -> Vector2:
	var truck: Vector2 = _plan.get("station_truck", Vector2(830.0, 640.0))
	return Vector2(truck.x + float(_plan.get("truck", 500.0)) * 0.22, _area.position.y + 150.0)


## Dalın ucu (kurtarılacak hayvan burada oturur)
func branch_tip() -> Vector2:
	return _plan.get("branch", Vector2.ZERO) + Vector2(0.0, (1.0 - tree) * 140.0)


## Evin k. katının soldaki penceresi (ekranda; k 1..4)
func window_rect(k: int) -> Rect2:
	var center := Vector2(float(_plan["house_left"]) + 85.0,
		float(_plan["floor_y"]) - float(_plan["ground_floor"]) - (k - 0.5) * float(_plan["storey"]))
	return Rect2(center - Vector2(48.0, 36.0), Vector2(96.0, 72.0))


# Çatının sol eteği ve mahyası (ekranda)
func _eave() -> Vector2:
	return Vector2(float(_plan["roof_left"]) - 36.0, float(_plan["floor_y"]) - 260.0)


func _ridge() -> Vector2:
	return Vector2(float(_plan["roof_left"]) + 210.0, float(_plan["floor_y"]) - 430.0)


## Merdivenin ucunun gideceği yer (sepet hayvanın yanına gelir)
func rescue_point(k: int = 1) -> Vector2:
	match mode:
		"ev":
			var window := window_rect(k)
			return Vector2(float(_plan["house_left"]) - 54.0, window.get_center().y + 26.0)
		"cati":
			return _eave() + Vector2(-46.0, -22.0)
	return branch_tip() + Vector2(-64.0, 34.0)


# --- Bodrum ---

## Bodrumun kesiti (ekranda)
func cellar_rect() -> Rect2:
	var left: float = _plan["cellar_left"]
	var floor_y: float = _plan["floor_y"]
	return Rect2(left + 24.0, floor_y - 196.0, 282.0, 186.0)


## Hortumun takılacağı lomboz (bodrumun sol duvarında)
func suction_point() -> Vector2:
	return Vector2(float(_plan["cellar_left"]) + 4.0, float(_plan["floor_y"]) - 150.0)


## Bodrumdaki suyun yüzeyi (ekranda y)
func water_top() -> float:
	var room := cellar_rect()
	return room.end.y - flood * room.size.y * 0.78


## Bodrumdaki i. eşyanın yeri (ortası): suyun üstünde yüzer, su çekilince yere iner
func item_spot(i: int, count: int) -> Vector2:
	var room := cellar_rect()
	var size: float = _plan["item_size"]
	var x := room.position.x + room.size.x * (i + 0.7) / (count + 0.4)
	var y := minf(water_top() - size * 0.12 + sin(i * 2.1) * 6.0, room.end.y - size * 0.5)
	return Vector2(x, y)


## İpteki i. mandal (eşya bunun altına asılır)
func peg(i: int, count: int) -> Vector2:
	var t := (i + 1.0) / (count + 1.0)
	var x := lerpf(float(_plan["line_left"]), float(_plan["line_right"]), t)
	return Vector2(x, float(_plan["line_y"]) + 4.0 * t * (1.0 - t) * 28.0)


# --- Köprü ---

## Göletin yüzeyi (ekranda y)
func pond_y() -> float:
	return float(_plan["floor_y"]) + 10.0


## Suda simidin üstündeki hayvanın ayaklarının yeri
func pond_seat() -> Vector2:
	var crew: Vector2 = _plan["bridge_crew"]
	return Vector2(crew.x + 120.0, pond_y() - 2.0)


# --- Yol ---

## Tabelanın i. levhası (0: yokuş, 1: düz; ekranda)
func sign_rect(i: int) -> Rect2:
	var at: Vector2 = _plan["sign"]
	var y := at.y - (340.0 if i == 0 else 196.0)
	return Rect2(at.x - 112.0, y - 60.0, 224.0, 120.0)


## Yokuşun başı ve ucu (aracın yolu; ekranda)
func ramp() -> PackedVector2Array:
	var at: Vector2 = _plan["sign"]
	var start := Vector2(at.x + 40.0, float(_plan["floor_y"]))
	return PackedVector2Array([start, start + Vector2(700.0, -330.0)])


## Kurtarılacak hayvanın ayaklarının yeri
func pet_seat(k: int = 1) -> Vector2:
	match mode:
		"ev":
			var window := window_rect(k)
			return Vector2(window.get_center().x, window.end.y - 4.0)
		"cati":
			return _eave().lerp(_ridge(), 0.26) + Vector2(0.0, 6.0)
	return branch_tip() + Vector2(float(_plan.get("pet", 140.0)) * 0.2, -6.0)


## Merdivenin ucunun geçemeyeceği duvar (ekranda x)
func wall_x() -> float:
	match mode:
		"ev":
			return float(_plan["house_left"]) - 10.0
		"cati":
			return _eave().x - 8.0
	return INF


func _process(delta: float) -> void:
	if (alarm and mode == "station") or (mode == "ev" and smoke_floor > 0 and not window_open) or mode == "kopru" or (mode == "bodrum" and flood > 0.0):
		_time += delta
		queue_redraw()


func _draw() -> void:
	if _plan.is_empty():
		return
	if mode == "station":
		_draw_station()
	else:
		_draw_street()


# --- İstasyon ---

func _draw_station() -> void:
	var floor_y: float = _plan["floor_y"]
	var u: float = _plan["truck"]
	var w := 4.0
	draw_rect(Rect2(0.0, 0.0, _screen.x, floor_y), BRICK)
	# Tuğla sıraları
	var row := 34.0
	var y := floor_y - row
	var line := 0
	while y > -row:
		draw_line(Vector2(0.0, y), Vector2(_screen.x, y), BRICK_LINE, 3.0)
		var x := -fmod(_area.position.x, 80.0) + (40.0 if line % 2 == 1 else 0.0)
		while x < _screen.x:
			draw_line(Vector2(x, y), Vector2(x, y + row), BRICK_LINE, 3.0)
			x += 80.0
		y -= row
		line += 1
	# Aracın büyük kapısı: açık, dışarıda gökyüzü ve sokak
	var truck: Vector2 = _plan["station_truck"]
	var door := Rect2(truck.x - u * 0.62, floor_y - u * 0.78, u * 1.24 + _screen.x, u * 0.78)
	draw_rect(Rect2(door.position.x - 22.0, door.position.y - 22.0, door.size.x + 22.0, door.size.y + 22.0), OUT)
	draw_rect(Rect2(door.position.x - 18.0, door.position.y - 18.0, door.size.x + 18.0, door.size.y + 18.0), Color("e8e3f2"))
	_gradient(door, SKY_TOP, SKY_BOTTOM)
	draw_rect(Rect2(door.position.x, floor_y - u * 0.16, door.size.x, u * 0.16), GRASS)
	for k in 4:
		var hx := door.position.x + 40.0 + k * 190.0
		_house(Vector2(hx, floor_y - u * 0.16), 110.0, k)
	# Toplanmış kepenk (kapının üstünde)
	draw_rect(Rect2(door.position.x, door.position.y, door.size.x, u * 0.07), Color("e06a5c"))
	for k in 3:
		draw_line(Vector2(door.position.x, door.position.y + 12.0 * (k + 1)), Vector2(door.end.x, door.position.y + 12.0 * (k + 1)), Color("b8262a"), 2.0)
	# Zemin
	draw_rect(Rect2(0.0, floor_y, _screen.x, _screen.y - floor_y), FLOOR)
	draw_line(Vector2(0.0, floor_y), Vector2(_screen.x, floor_y), OUT, w)
	var x0 := -fmod(_area.position.x, 160.0)
	while x0 < _screen.x:
		draw_line(Vector2(x0, floor_y + 6.0), Vector2(x0 - 40.0, _screen.y), FLOOR_DARK, 3.0)
		x0 += 160.0
	# Kayma direği ve tavan deliği
	var pole_x: float = _plan["pole_x"]
	_ellipse(Vector2(pole_x, 0.0), Vector2(70.0, 26.0), OUT)
	_ellipse(Vector2(pole_x, 0.0), Vector2(64.0, 21.0), Color("5b4d8a"))
	draw_rect(Rect2(pole_x - 13.0, 0.0, 26.0, floor_y), OUT)
	draw_rect(Rect2(pole_x - 9.0, 0.0, 18.0, floor_y), POLE)
	draw_rect(Rect2(pole_x - 5.0, 0.0, 5.0, floor_y), POLE_LIGHT)
	_ellipse(Vector2(pole_x, floor_y), Vector2(44.0, 12.0), OUT)
	_ellipse(Vector2(pole_x, floor_y - 2.0), Vector2(38.0, 8.0), METAL)
	# Takım askısı: duvara çakılı askı, takım bunun üstünde durur
	var gear: Vector2 = _plan["gear"]
	var a := _plan["animal"] as float
	draw_rect(Rect2(gear.x - a * 0.32, gear.y - a * 0.36, a * 0.64, a * 0.08), OUT)
	draw_rect(Rect2(gear.x - a * 0.32 + 4.0, gear.y - a * 0.36 + 4.0, a * 0.64 - 8.0, a * 0.08 - 8.0), Color("c98d5a"))
	draw_line(Vector2(gear.x, gear.y - a * 0.28), Vector2(gear.x, gear.y - a * 0.2), OUT, 6.0, true)
	_ellipse(Vector2(gear.x, gear.y - a * 0.2), Vector2(9.0, 9.0), METAL)
	# Çizme rafı (takımın altında, yerde)
	draw_rect(Rect2(gear.x - a * 0.34, floor_y - a * 0.12, a * 0.68, a * 0.12), OUT)
	draw_rect(Rect2(gear.x - a * 0.34 + 4.0, floor_y - a * 0.12 + 4.0, a * 0.68 - 8.0, a * 0.12 - 4.0), Color("c98d5a"))
	# Alarm lambası
	var lamp := alarm_point()
	var spin := sin(_time * 10.0)
	if alarm:
		for k in 2:
			var dir := Vector2(spin * (1.0 if k == 0 else -1.0), 0.25).normalized()
			var tip := lamp + dir * 120.0
			var side := Vector2(-dir.y, dir.x) * 34.0
			draw_colored_polygon(PackedVector2Array([lamp, tip + side, tip - side]), Color(1.0, 0.35, 0.3, 0.3))
	draw_rect(Rect2(lamp.x - 34.0, lamp.y + 12.0, 68.0, 18.0), OUT)
	draw_rect(Rect2(lamp.x - 30.0, lamp.y + 15.0, 60.0, 12.0), METAL)
	var dome := PackedVector2Array()
	for k in 17:
		var t := PI + PI * k / 16.0
		dome.append(lamp + Vector2(cos(t) * 28.0, sin(t) * 34.0 + 14.0))
	draw_colored_polygon(dome, Color("ff4a3d") if alarm and int(_time * 6.0) % 2 == 0 else Color("ff9a8f"))
	var closed := dome.duplicate()
	closed.append(dome[0])
	draw_polyline(closed, OUT, 4.0, true)


# --- Sokak (ağaçta kedi) ---

func _draw_street() -> void:
	var floor_y: float = _plan["floor_y"]
	var horizon := floor_y - 120.0
	_gradient(Rect2(0.0, 0.0, _screen.x, horizon), SKY_TOP, SKY_BOTTOM)
	# Güneş ve bulutlar
	var sun := Vector2(_area.position.x + 640.0, _area.position.y + 90.0)
	Cizim.daire(self, sun, 52.0, Color(1.0, 0.95, 0.6, 0.5))
	Cizim.daire(self, sun, 40.0, Color("ffe066"))
	for c in [Vector2(0.15, 0.16), Vector2(0.45, 0.1), Vector2(0.78, 0.2)]:
		_cloud(Vector2(_screen.x * c.x, _area.position.y + _area.size.y * c.y), 46.0)
	# Uzakta evler
	var x := -fmod(_area.position.x, 200.0) - 60.0
	var k := 0
	while x < _screen.x:
		_house(Vector2(x, horizon + 8.0), 120.0 + 30.0 * (k % 2), k)
		x += 200.0
		k += 1
	# Çimen ve kaldırım
	draw_rect(Rect2(0.0, horizon, _screen.x, floor_y - horizon), GRASS)
	draw_line(Vector2(0.0, horizon), Vector2(_screen.x, horizon), GRASS_DARK, 4.0)
	draw_rect(Rect2(0.0, floor_y, _screen.x, _screen.y - floor_y), WALK)
	draw_line(Vector2(0.0, floor_y), Vector2(_screen.x, floor_y), OUT, 4.0)
	var sx := -fmod(_area.position.x, 120.0)
	while sx < _screen.x:
		draw_line(Vector2(sx, floor_y + 4.0), Vector2(sx, _screen.y), FLOOR_DARK, 3.0)
		sx += 120.0
	match mode:
		"agac":
			_draw_tree()
		"cop":
			_draw_bin()
		"ev":
			_draw_house()
		"cati":
			_draw_roof_house()
		"bodrum":
			_draw_cellar()
		"kopru":
			_draw_bridge()
		"yol":
			_draw_road()


# Bodrum: evin kesiti (üst katta kapı ve pencere), suyla dolu alt kat, lomboz; çamaşır ipi
func _draw_cellar() -> void:
	var floor_y: float = _plan["floor_y"]
	var left: float = _plan["cellar_left"]
	var room := cellar_rect()
	var top := floor_y - 470.0
	var wall := Rect2(left, top, _screen.x - left + 10.0, floor_y - top)
	draw_rect(wall.grow(5.0), OUT)
	draw_rect(wall, Color("a0e7e5"))
	draw_rect(Rect2(left, top, wall.size.x, 22.0), Color("7fd1ce"))
	# Üst kat: kapı, merdiven basamakları, pencere
	var door := Rect2(left + 40.0, room.position.y - 140.0, 70.0, 116.0)
	draw_rect(door.grow(4.0), OUT)
	draw_rect(door, Color("ff9f40"))
	Cizim.daire(self, door.position + Vector2(56.0, 62.0), 5.0, OUT)
	_window(Rect2(left + 170.0, room.position.y - 140.0, 96.0, 72.0))
	_window(Rect2(left + 170.0, top + 50.0, 96.0, 72.0))
	_window(Rect2(left + 40.0, top + 50.0, 70.0, 72.0))
	draw_rect(Rect2(left, room.position.y - 24.0, wall.size.x, 18.0), Color("7fd1ce"))
	# Bodrum kesiti: karanlık oda, raf, su
	draw_rect(room.grow(6.0), OUT)
	draw_rect(room, Color("6a5c99"))
	draw_rect(Rect2(room.position.x, room.position.y, room.size.x, 16.0), Color("5b4d8a"))
	draw_rect(Rect2(room.end.x - 70.0, room.position.y + 50.0, 54.0, 10.0), Color("c98d5a"))
	var surface := water_top()
	var depth := room.end.y - surface
	if depth > 3.0:
		var wave := minf(4.0, depth * 0.3)
		var water := PackedVector2Array()
		for k in 13:
			var x := room.position.x + room.size.x * k / 12.0
			water.append(Vector2(x, surface + sin(k * 1.4 + _time * 2.0) * wave))
		water.append(room.end)
		water.append(Vector2(room.position.x, room.end.y))
		draw_colored_polygon(water, Color(0.31, 0.62, 0.95, 0.85))
		var line := water.slice(0, 13)
		draw_polyline(line, Color("d4eeff"), 4.0, true)
	else:
		# Su çekildi: ıslak zemin parlar
		draw_rect(Rect2(room.position.x, room.end.y - 10.0, room.size.x, 10.0), Color("8f86b8"))
	# Lomboz: hortumun takıldığı yuvarlak delik (sol duvarda)
	var hole := suction_point()
	Cizim.daire(self, hole, 26.0, OUT)
	Cizim.daire(self, hole, 20.0, Color("c9c3d6"))
	Cizim.daire(self, hole, 12.0, Color("4a3d78"))
	# Çamaşır ipi: iki direk, sarkık ip, mandallar
	var count := 3
	var a := Vector2(float(_plan["line_left"]), float(_plan["line_y"]))
	var b := Vector2(float(_plan["line_right"]), float(_plan["line_y"]))
	for p: Vector2 in [a, b]:
		draw_rect(Rect2(p.x - 9.0, p.y - 24.0, 18.0, floor_y - p.y + 24.0), OUT)
		draw_rect(Rect2(p.x - 5.0, p.y - 20.0, 10.0, floor_y - p.y + 20.0), Color("c98d5a"))
	var rope := PackedVector2Array()
	for k in 17:
		var t := k / 16.0
		rope.append(Vector2(lerpf(a.x, b.x, t), a.y + 4.0 * t * (1.0 - t) * 28.0))
	draw_polyline(rope, OUT, 6.0, true)
	draw_polyline(rope, Color("fff6e0"), 3.0, true)
	for i in count:
		var p := peg(i, count)
		draw_rect(Rect2(p.x - 7.0, p.y - 12.0, 14.0, 26.0), OUT)
		draw_rect(Rect2(p.x - 4.0, p.y - 9.0, 8.0, 20.0), Color("ff6fa8"))


# Köprü: gölet, merdivenli taş köprü, korkuluk, suda simit
func _draw_bridge() -> void:
	var floor_y: float = _plan["floor_y"]
	var left: float = _plan["bridge_left"]
	var deck_y: float = _plan["deck_y"]
	var bank := left - 10.0
	var pond := pond_y()
	# Gölet: kıyıdan sağa
	var shore := PackedVector2Array([Vector2(bank - 40.0, floor_y), Vector2(bank + 20.0, pond), Vector2(_screen.x, pond),
		Vector2(_screen.x, _screen.y), Vector2(bank - 60.0, _screen.y)])
	draw_colored_polygon(shore, Color("4fa8ff"))
	draw_line(Vector2(bank - 40.0, floor_y), Vector2(bank + 20.0, pond), OUT, 4.0, true)
	var x := bank + 40.0
	while x < _screen.x:
		var wave := x + fmod(_time * 30.0, 60.0)
		draw_line(Vector2(wave, pond + 26.0), Vector2(wave + 26.0, pond + 26.0), Color("d4eeff"), 4.0, true)
		x += 120.0
	draw_line(Vector2(bank + 20.0, pond), Vector2(_screen.x, pond), Color("d4eeff"), 4.0)
	# Köprü: merdiven, üst yüz, kemerli ayaklar
	var steps := 5
	for k in steps:
		var h := (floor_y - deck_y) * (k + 1) / steps
		var r := Rect2(left - 110.0 + k * 30.0, floor_y - h, 34.0, h)
		draw_rect(r.grow(3.0), OUT)
		draw_rect(r, Color("e9dcc8"))
	var deck := Rect2(left + 40.0, deck_y, _screen.x - left, 44.0)
	var span := 260.0
	var px := left + 40.0
	while px < _screen.x + span:
		_outlined(PackedVector2Array([Vector2(px, deck.end.y), Vector2(px + 40.0, deck.end.y), Vector2(px + 40.0, pond + 30.0),
			Vector2(px, pond + 30.0)]), Color("d8c8ad"), 4.0)
		px += span
	draw_rect(deck.grow(4.0), OUT)
	draw_rect(deck, Color("e9dcc8"))
	draw_rect(Rect2(deck.position.x, deck.position.y, deck.size.x, 12.0), Color("c8b79c"))
	# Korkuluk (köprünün arkasında)
	draw_line(Vector2(deck.position.x, deck_y - 70.0), Vector2(_screen.x, deck_y - 70.0), OUT, 10.0)
	draw_line(Vector2(deck.position.x, deck_y - 70.0), Vector2(_screen.x, deck_y - 70.0), Color("c98d5a"), 5.0)
	var post := deck.position.x + 10.0
	while post < _screen.x:
		draw_line(Vector2(post, deck_y), Vector2(post, deck_y - 70.0), OUT, 10.0)
		draw_line(Vector2(post, deck_y - 2.0), Vector2(post, deck_y - 68.0), Color("c98d5a"), 5.0)
		post += 90.0
	# Suda simit (hayvan bunun içinde)
	var seat := pond_seat()
	var ring := Vector2(seat.x, pond + 2.0)
	for k in 2:
		var c := OUT if k == 0 else Color.WHITE
		_ellipse(ring, Vector2(62.0 - k * 5.0, 22.0 - k * 5.0), c)
	for k in 4:
		var a := k * TAU / 4.0 + 0.3
		var arc := PackedVector2Array()
		for j in 7:
			var t := a + j * (TAU / 8.0) / 6.0
			arc.append(ring + Vector2(cos(t) * 57.0, sin(t) * 17.0))
		draw_polyline(arc, Color("ff5a4e"), 9.0, true)
	_ellipse(ring, Vector2(36.0, 9.0), Color("3a86d0"))


# Yol: kavşak, yokuş ve tabela
func _draw_road() -> void:
	var floor_y: float = _plan["floor_y"]
	var path := ramp()
	var dir := (path[1] - path[0]).normalized()
	var down := Vector2(0.0, 90.0)
	# Yokuşun altındaki çimenli tepe
	_outlined(PackedVector2Array([path[0] + Vector2(-30.0, 0.0), path[1] + down, Vector2(path[1].x, floor_y)]), GRASS_DARK, 4.0)
	_outlined(PackedVector2Array([path[0], path[1], path[1] + down, path[0] + Vector2(0.0, 6.0)]), Color("b8b0a7"), 4.0)
	var k := 1
	while k < 9:
		var p := path[0] + dir * k * 80.0
		draw_line(p + Vector2(0.0, 30.0), p + dir * 34.0 + Vector2(0.0, 30.0), Color.WHITE, 6.0)
		k += 1
	var x := -fmod(_area.position.x, 120.0)
	while x < _screen.x:
		draw_line(Vector2(x, floor_y + 30.0), Vector2(x + 50.0, floor_y + 30.0), Color.WHITE, 6.0)
		x += 120.0
	# Tabela: direk ve iki levha
	var at: Vector2 = _plan["sign"]
	draw_rect(Rect2(at.x - 12.0, at.y - 400.0, 24.0, 400.0), OUT)
	draw_rect(Rect2(at.x - 7.0, at.y - 396.0, 14.0, 396.0), Color("c9c3d6"))
	for i in 2:
		var plate := sign_rect(i)
		var style := StyleBoxFlat.new()
		style.bg_color = Color("3fa35a")
		style.set_corner_radius_all(22)
		style.border_color = OUT
		style.set_border_width_all(6)
		style.anti_aliasing = true
		draw_style_box(style, plate)
		var arrow_at := plate.position + Vector2(62.0, 60.0)
		var arrow_dir := Vector2(1.0, -0.8).normalized() if i == 0 else Vector2.RIGHT
		_arrow(arrow_at - arrow_dir * 34.0, arrow_at + arrow_dir * 34.0)
		var color: Color = route_colors[i] if i < route_colors.size() else Color.WHITE
		_house_icon(plate.position + Vector2(160.0, 92.0), 70.0, color)


func _arrow(from: Vector2, to: Vector2) -> void:
	var dir := (to - from).normalized()
	var n := Vector2(-dir.y, dir.x)
	for c: Color in [OUT, Color.WHITE]:
		var grow := 4.0 if c == OUT else 0.0
		draw_line(from, to - dir * 14.0, c, 14.0 + grow * 2.0, true)
		draw_colored_polygon(PackedVector2Array([to + dir * grow * 1.5, to - dir * (30.0 + grow) + n * (24.0 + grow),
			to - dir * (30.0 + grow) - n * (24.0 + grow)]), c)


# Küçük ev simgesi (tabelada ve çağrı balonunda aynı biçim): base ayakların ortası
func _house_icon(base: Vector2, size: float, color: Color) -> void:
	var body := Rect2(base.x - size * 0.4, base.y - size * 0.62, size * 0.8, size * 0.62)
	draw_rect(body.grow(4.0), OUT)
	draw_rect(body, color)
	_outlined(PackedVector2Array([Vector2(base.x - size * 0.55, body.position.y + 2.0), Vector2(base.x, base.y - size * 1.05),
		Vector2(base.x + size * 0.55, body.position.y + 2.0)]), color.darkened(0.25), 4.0)
	draw_rect(Rect2(base.x - size * 0.1, base.y - size * 0.32, size * 0.2, size * 0.32), OUT)


func _draw_house() -> void:
	var floor_y: float = _plan["floor_y"]
	var left: float = _plan["house_left"]
	var storey: float = _plan["storey"]
	var top := floor_y - float(_plan["ground_floor"]) - 4.0 * storey - 24.0
	var wall := Rect2(left, top, _screen.x - left + 10.0, floor_y - top)
	draw_rect(wall.grow(5.0), OUT)
	draw_rect(wall, Color("ffd6a5"))
	draw_rect(Rect2(left, top, wall.size.x, 24.0), Color("f2b47f"))
	draw_rect(Rect2(left, floor_y - float(_plan["ground_floor"]), wall.size.x, 10.0), Color("f2b47f"))
	# Zemin kat: kapı ve tente
	var door := Rect2(left + 50.0, floor_y - 118.0, 74.0, 118.0)
	draw_rect(door.grow(4.0), OUT)
	draw_rect(door, Color("8a6fd1"))
	Cizim.daire(self, door.position + Vector2(60.0, 64.0), 5.0, Color("ffd23f"))
	for k in 6:
		var x := left + 20.0 + k * 22.0
		draw_rect(Rect2(x, floor_y - 146.0, 22.0, 22.0), Color("ff8a7a") if k % 2 == 0 else Color.WHITE)
	# Katlar: soldaki pencere (yanında kat noktaları) ve sağdakiler
	for k in range(1, 5):
		var window := window_rect(k)
		if k == smoke_floor:
			_smoky_window(window)
		else:
			_window(window)
		for i in k:
			var dot := Vector2(window.end.x + 22.0 + i * 20.0, window.get_center().y)
			Cizim.daire(self, dot, 8.0, OUT)
			Cizim.daire(self, dot, 5.5, Color("ffd23f"))
		var x2 := window.end.x + 110.0
		while x2 + window.size.x < _screen.x + 60.0:
			_window(Rect2(Vector2(x2, window.position.y), window.size))
			x2 += 150.0


func _window(rect: Rect2) -> void:
	draw_rect(rect.grow(7.0), OUT)
	draw_rect(rect.grow(4.0), Color.WHITE)
	draw_rect(rect, Color("bfe8ff"))
	draw_line(Vector2(rect.get_center().x, rect.position.y), Vector2(rect.get_center().x, rect.end.y), Color.WHITE, 5.0)
	draw_line(rect.position + Vector2(10.0, 8.0), rect.position + Vector2(28.0, 26.0), Color(1, 1, 1, 0.7), 5.0, true)


# Yanan katın penceresi: kapalıyken kepenkler ve tüten duman, açıkken karanlık içerisi ve iki yana açılmış kepenkler
func _smoky_window(rect: Rect2) -> void:
	draw_rect(rect.grow(7.0), OUT)
	if window_open:
		draw_rect(rect, Color("5b4d8a"))
		draw_rect(Rect2(rect.position.x, rect.end.y - 12.0, rect.size.x, 12.0), Color("4a3d78"))
		for side in [-1.0, 1.0]:
			var x: float = rect.position.x - 30.0 if side < 0.0 else rect.end.x + 4.0
			var shutter := Rect2(x, rect.position.y - 4.0, 26.0, rect.size.y + 8.0)
			draw_rect(shutter.grow(3.0), OUT)
			draw_rect(shutter, Color("4fa8ff"))
		return
	for i in 2:
		var shutter := Rect2(rect.position.x + i * rect.size.x * 0.5, rect.position.y, rect.size.x * 0.5, rect.size.y)
		draw_rect(shutter, Color("4fa8ff"))
		for j in 4:
			var y := shutter.position.y + 10.0 + j * 15.0
			draw_line(Vector2(shutter.position.x + 6.0, y), Vector2(shutter.end.x - 6.0, y), Color("3a86d0"), 4.0)
	draw_line(Vector2(rect.get_center().x, rect.position.y), Vector2(rect.get_center().x, rect.end.y), OUT, 4.0)
	# Duman: pencerenin üstünden yükselen gri bulutçuklar
	for k in 4:
		var t := fmod(_time * 0.35 + k * 0.25, 1.0)
		var at := Vector2(rect.get_center().x + sin(t * 5.0 + k) * 14.0 + t * 30.0, rect.position.y - 10.0 - t * 120.0)
		var r := 18.0 + t * 24.0
		Cizim.daire(self, at, r + 3.0, Color(OUT, 0.35 * (1.0 - t)))
		Cizim.daire(self, at, r, Color(0.56, 0.53, 0.64, 0.95 * (1.0 - t)))
		Cizim.daire(self, at + Vector2(-r * 0.3, -r * 0.3), r * 0.4, Color(0.75, 0.73, 0.82, 0.8 * (1.0 - t)))


func _draw_roof_house() -> void:
	var floor_y: float = _plan["floor_y"]
	var left: float = _plan["roof_left"]
	var eave := _eave()
	var ridge := _ridge()
	var right_eave := Vector2(2.0 * ridge.x - eave.x, eave.y)
	var wall := Rect2(left, eave.y, right_eave.x - 36.0 - left, floor_y - eave.y)
	draw_rect(wall.grow(5.0), OUT)
	draw_rect(wall, Color("cdb4ff"))
	# Kapı, pencereler, baca
	var door := Rect2(left + 60.0, floor_y - 120.0, 76.0, 120.0)
	draw_rect(door.grow(4.0), OUT)
	draw_rect(door, Color("ffd23f"))
	Cizim.daire(self, door.position + Vector2(62.0, 64.0), 5.0, OUT)
	_window(Rect2(left + 200.0, floor_y - 120.0, 90.0, 70.0))
	_window(Rect2(left + 60.0, eave.y + 30.0, 90.0, 70.0))
	_window(Rect2(left + 250.0, eave.y + 30.0, 90.0, 70.0))
	# Alınlık (çatının altındaki üçgen duvar) ve yuvarlak pencere
	_outlined(PackedVector2Array([Vector2(left, eave.y), ridge + Vector2(0.0, 30.0), Vector2(wall.end.x, eave.y)]), Color("b9a0f0"), 5.0)
	Cizim.daire(self, Vector2(ridge.x, eave.y - 62.0), 30.0, OUT)
	Cizim.daire(self, Vector2(ridge.x, eave.y - 62.0), 25.0, Color("bfe8ff"))
	var chimney := Rect2(ridge.x + 70.0, ridge.y + 40.0, 46.0, 90.0)
	draw_rect(chimney.grow(4.0), OUT)
	draw_rect(chimney, Color("e76f51"))
	# Çatı: iki eğimli kalın kiremit şeridi
	var thick := 34.0
	for a: Vector2 in [eave, right_eave]:
		var band := PackedVector2Array([a, ridge, ridge + Vector2(0.0, thick), a + Vector2(0.0, thick)])
		_outlined(band, Color("8a6fd1"), 5.0)
		for k in range(1, 6):
			var t := k / 6.0
			var p := a.lerp(ridge, t)
			draw_line(p + Vector2(0.0, 4.0), p + Vector2(0.0, thick - 4.0), Color("7a5fc1"), 3.0, true)


## Çöp kutusunun ağzı (alevler bunun üstünde yanar; ekranda)
func bin_top() -> Vector2:
	var bin: Vector2 = _plan.get("bin", Vector2.ZERO)
	return bin + Vector2(0.0, -float(_plan.get("bin_size", 170.0)) * 0.92)


func _draw_bin() -> void:
	var at: Vector2 = _plan["bin"]
	var h: float = _plan["bin_size"]
	var w := 5.0
	# Tekerlekler, gövde (aşağı doğru daralır), oluklar, kapak (arkaya açık)
	for side in [-1.0, 1.0]:
		Cizim.daire(self, at + Vector2(side * h * 0.3, -h * 0.07), h * 0.08, OUT)
		Cizim.daire(self, at + Vector2(side * h * 0.3, -h * 0.07), h * 0.05, Color("8f86b8"))
	var body := PackedVector2Array([Vector2(at.x - h * 0.46, at.y - h * 0.86), Vector2(at.x + h * 0.46, at.y - h * 0.86),
		Vector2(at.x + h * 0.38, at.y - h * 0.1), Vector2(at.x - h * 0.38, at.y - h * 0.1)])
	draw_polygon(body, PackedColorArray([BIN_LIGHT, BIN, BIN_DARK, BIN]))
	var closed := body.duplicate()
	closed.append(body[0])
	draw_polyline(closed, OUT, w, true)
	for k in 3:
		var x := (k - 1) * h * 0.22
		draw_line(at + Vector2(x * 1.05, -h * 0.74), at + Vector2(x * 0.9, -h * 0.22), BIN_DARK, 8.0, true)
	var lid := Rect2(at.x - h * 0.52, at.y - h * 0.95, h * 1.04, h * 0.1)
	draw_rect(lid.grow(w * 0.6), OUT)
	draw_rect(lid, BIN)
	draw_rect(Rect2(lid.position.x, lid.position.y, lid.size.x, lid.size.y * 0.35), BIN_LIGHT)
	draw_rect(Rect2(at.x + h * 0.36, at.y - h * 0.92, h * 0.14, h * 0.06), OUT)


func _draw_tree() -> void:
	var floor_y: float = _plan["floor_y"]
	var tree_x: float = _plan["tree_x"]
	var tip := branch_tip()
	# Taç (dalın arkasında, sağ üstte)
	var crown := [Vector3(tree_x + 20.0, tip.y - 150.0, 150.0), Vector3(tree_x + 140.0, tip.y - 70.0, 115.0),
		Vector3(tree_x - 80.0, tip.y - 190.0, 105.0), Vector3(tree_x + 110.0, tip.y - 210.0, 100.0)]
	for c: Vector3 in crown:
		Cizim.daire(self, Vector2(c.x, c.y), c.z + 5.0, OUT)
	for i in crown.size():
		var c: Vector3 = crown[i]
		Cizim.daire(self, Vector2(c.x, c.y), c.z, LEAF[i % 3])
	# Gövde
	var trunk := PackedVector2Array([Vector2(tree_x - 48.0, floor_y + 6.0), Vector2(tree_x - 34.0, tip.y - 120.0),
		Vector2(tree_x + 34.0, tip.y - 120.0), Vector2(tree_x + 52.0, floor_y + 6.0)])
	_outlined(trunk, TRUNK, 5.0)
	draw_line(Vector2(tree_x + 8.0, floor_y - 40.0), Vector2(tree_x + 4.0, tip.y + 60.0), TRUNK_DARK, 6.0, true)
	# Dal: gövdeden sola, ucu hafif yukarı
	var branch := PackedVector2Array([Vector2(tree_x - 30.0, tip.y + 30.0), Vector2(tip.x + 10.0, tip.y + 12.0),
		Vector2(tip.x - 6.0, tip.y + 2.0), Vector2(tip.x + 12.0, tip.y - 10.0), Vector2(tree_x - 30.0, tip.y - 12.0)])
	_outlined(branch, TRUNK, 5.0)
	# Dalın ucundaki küçük filiz ve yaprak (hayvanın arkasında)
	draw_line(Vector2(tip.x + 40.0, tip.y - 4.0), Vector2(tip.x + 22.0, tip.y - 34.0), OUT, 9.0, true)
	draw_line(Vector2(tip.x + 40.0, tip.y - 4.0), Vector2(tip.x + 22.0, tip.y - 34.0), TRUNK, 4.0, true)
	_leaf(Vector2(tip.x + 14.0, tip.y - 44.0), -0.7)
	_leaf(Vector2(tip.x + 4.0, tip.y + 4.0), 0.5)


# --- Yardımcılar ---

func _house(base: Vector2, height: float, k: int) -> void:
	var wd := height * 0.95
	var body := Rect2(base.x, base.y - height, wd, height)
	draw_rect(body, HOUSES[k % HOUSES.size()])
	var roof := PackedVector2Array([Vector2(base.x - 12.0, base.y - height), Vector2(base.x + wd * 0.5, base.y - height * 1.45),
		Vector2(base.x + wd + 12.0, base.y - height)])
	draw_colored_polygon(roof, ROOFS[k % ROOFS.size()])
	draw_rect(Rect2(base.x + wd * 0.2, base.y - height * 0.72, wd * 0.24, wd * 0.24), Color("bfe8ff"))
	draw_rect(Rect2(base.x + wd * 0.58, base.y - height * 0.72, wd * 0.24, wd * 0.24), Color("bfe8ff"))


func _cloud(center: Vector2, r: float) -> void:
	for c in [Vector3(-r, 0.2 * r, 0.7 * r), Vector3(0.0, -0.1 * r, r), Vector3(r, 0.2 * r, 0.75 * r)]:
		Cizim.daire(self, center + Vector2(c.x, c.y), c.z, Color(1, 1, 1, 0.92))


# Yaprak: iki ucu sivri badem şekli (açı radyan)
func _leaf(center: Vector2, angle: float) -> void:
	var points := PackedVector2Array()
	for side in [-1.0, 1.0]:
		for k in 9:
			var t := k / 8.0 if side < 0.0 else 1.0 - k / 8.0
			points.append(center + Vector2(-22.0 + 44.0 * t, side * 12.0 * sin(t * PI)).rotated(angle))
	_outlined(points, LEAF[2], 3.0)
	draw_line(center + Vector2(-16.0, 0.0).rotated(angle), center + Vector2(16.0, 0.0).rotated(angle), LEAF[1], 2.5, true)


func _gradient(rect: Rect2, top: Color, bottom: Color) -> void:
	draw_polygon(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))


func _outlined(points: PackedVector2Array, color: Color, width: float) -> void:
	draw_colored_polygon(points, color)
	var closed := points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, OUT, width, true)


func _ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for k in 32:
		var a := TAU * k / 32.0
		points.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	draw_colored_polygon(points, color)
