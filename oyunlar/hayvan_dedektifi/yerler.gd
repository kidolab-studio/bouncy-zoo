extends RefCounted
# Olay yerlerinin statik çizimleri (olay yeri, şüpheli sırası ve buluş kullanır): park, mutfak, bahçe, plaj, oyuncak
# odası, kamp gecesi; örtüler (çalı, yaprak yığını, kum tepesi, kutu, havlu, tencere, yastık, kova, saksı) ve
# altlarından çıkan sürprizler (kelebek, kurbağa, uğur böceği, yengeç, balon, ateş böcekleri). Arka planlar ekranın
# tamamını kaplar (view: ekran, tasarım biriminde); oyun alanı tasarım alanında. Toz sürülen yüzeyler (buzdolabı
# kapağı, kulübe penceresi, kaya, oda penceresi) yerin çiziminin parçasıdır, ortaları ayarlar.gd PLACES dust.
# Ateş, kıvılcım, korkutucu karanlık yok: kamp gecesi yıldızlı ve fenerlidir.

const Settings := preload("res://oyunlar/hayvan_dedektifi/ayarlar.gd")
const OUT := Color("3b2f6b")


static func draw_place(ci: CanvasItem, place: String, view: Rect2) -> void:
	match place:
		"mutfak":
			_kitchen(ci, view)
		"bahce":
			_garden(ci, view)
		"plaj":
			_beach(ci, view)
		"oyuncak":
			_playroom(ci, view)
		"kamp":
			_camp(ci, view)
		_:
			_park(ci, view)


# --- Yerler ---

static func _sky(ci: CanvasItem, view: Rect2, bottom: float, top_color: Color, bottom_color: Color) -> void:
	var bands := 10
	for k in bands:
		var y0 := lerpf(view.position.y, bottom, float(k) / bands)
		var y1 := lerpf(view.position.y, bottom, float(k + 1) / bands)
		ci.draw_rect(Rect2(view.position.x, y0, view.size.x, y1 - y0 + 1.0), top_color.lerp(bottom_color, float(k) / bands))


static func _sun_and_clouds(ci: CanvasItem) -> void:
	Cizim.daire(ci, Vector2(1010, 120), 52.0, Color(1.0, 0.93, 0.55, 0.5))
	Cizim.daire(ci, Vector2(1010, 120), 40.0, Color("ffe066"))
	for cloud: Vector2 in [Vector2(250, 200), Vector2(760, 230), Vector2(1250, 180), Vector2(-150, 220)]:
		for puff: Array in [[Vector2(-38, 6), 26.0], [Vector2(0, -6), 34.0], [Vector2(40, 6), 26.0]]:
			Cizim.daire(ci, cloud + puff[0], puff[1], Color(1, 1, 1, 0.9))


# Çimen tutamları ve çiçekler (yeri sabit, ekran genişliğince)
static func _grass_details(ci: CanvasItem, view: Rect2, top: float, tuft: Color, flowers: bool = true) -> void:
	var gx := floorf(view.position.x / 90.0) * 90.0
	var row := 0
	var y := top + 50.0
	while y < view.end.y:
		var x := gx + (45.0 if row % 2 == 1 else 0.0)
		while x < view.end.x:
			var h := absf(sin(x * 12.9898 + y * 78.233) * 43758.5453)
			h -= floorf(h)
			var p := Vector2(x + h * 50.0, y + h * 20.0)
			if h < 0.18 and flowers:
				var petal: Color = [Color("ffffff"), Color("ffd6e8"), Color("fff1b0")][int(h * 100.0) % 3]
				for j in 5:
					Cizim.daire(ci, p + Vector2.from_angle(j * TAU / 5.0) * 6.0, 5.0, petal)
				Cizim.daire(ci, p, 4.0, Color("ffcc4d"))
			elif h < 0.6:
				ci.draw_line(p, p + Vector2(-5, -12), tuft, 3.0, true)
				ci.draw_line(p, p + Vector2(4, -14), tuft, 3.0, true)
			x += 90.0
		y += 70.0
		row += 1


static func _park(ci: CanvasItem, view: Rect2) -> void:
	var horizon: float = Settings.PLACES["park"]["floor"]
	_sky(ci, view, horizon, Color("8fd0ff"), Color("dff3ff"))
	_sun_and_clouds(ci)
	var x0 := floorf(view.position.x / 420.0) * 420.0
	var x := x0
	while x < view.end.x:
		_hill(ci, Vector2(x + 210.0, horizon + 40.0), Vector2(280, 110), Color("a6dc86"))
		x += 420.0
	x = x0 - 210.0
	while x < view.end.x:
		_hill(ci, Vector2(x + 210.0, horizon + 60.0), Vector2(240, 80), Color("94d273"))
		x += 420.0
	x = floorf(view.position.x / 300.0) * 300.0 + 60.0
	while x < view.end.x:
		_tree(ci, Vector2(x, horizon + 6.0))
		x += 300.0
	ci.draw_rect(Rect2(view.position.x, horizon, view.size.x, view.end.y - horizon), Color("8fd46a"))
	ci.draw_rect(Rect2(view.position.x, horizon, view.size.x, 14.0), Color("7cc65a"))
	_path(ci, view, horizon, Color("f2d9a0"))
	_grass_details(ci, view, horizon, Color("6cb94e"))


static func _kitchen(ci: CanvasItem, view: Rect2) -> void:
	var floor_y: float = Settings.PLACES["mutfak"]["floor"]
	ci.draw_rect(Rect2(view.position.x, view.position.y, view.size.x, floor_y - view.position.y), Color("fff1d6"))
	# Fayans şerit
	var x := floorf(view.position.x / 50.0) * 50.0
	ci.draw_rect(Rect2(view.position.x, 200, view.size.x, 100), Color("d8f0f5"))
	while x < view.end.x:
		ci.draw_line(Vector2(x, 200), Vector2(x, 300), Color.WHITE, 3.0)
		x += 50.0
	ci.draw_line(Vector2(view.position.x, 250), Vector2(view.end.x, 250), Color.WHITE, 3.0)
	# Pencere
	_window(ci, Rect2(500, 150, 280, 140), Color("9fd8ff"), false)
	# Tezgah ve dolaplar
	ci.draw_rect(Rect2(view.position.x, 300, view.size.x, floor_y - 300), Color("f2c38a"))
	ci.draw_rect(Rect2(view.position.x, 296, view.size.x, 22), Color("b9824f"))
	ci.draw_line(Vector2(view.position.x, 296), Vector2(view.end.x, 296), OUT, 4.0)
	x = floorf(view.position.x / 160.0) * 160.0
	while x < view.end.x:
		var door := Rect2(x + 12, 330, 136, floor_y - 340)
		ci.draw_rect(door, Color("f7d2a2"))
		ci.draw_rect(door, Color("d9a066"), false, 4.0)
		Cizim.daire(ci, door.position + Vector2(door.size.x - 18, door.size.y * 0.4), 6.0, OUT)
		x += 160.0
	# Tezgahta kavanozlar
	for jar: Array in [[Vector2(260, 296), Color("ff8fc0")], [Vector2(330, 296), Color("ffcc4d")], [Vector2(880, 296), Color("5cc24a")]]:
		var r := Rect2(jar[0] - Vector2(22, 50), Vector2(44, 50))
		ci.draw_rect(r.grow(3.0), OUT)
		ci.draw_rect(r, Color(1, 1, 1, 0.85))
		ci.draw_rect(Rect2(r.position + Vector2(4, 18), Vector2(36, 28)), jar[1])
		ci.draw_rect(Rect2(r.position - Vector2(2, 8), Vector2(48, 10)), jar[1].darkened(0.2))
	# Buzdolabı (kapağına toz sürülür)
	var dust: Vector2 = Settings.PLACES["mutfak"]["dust"][0]
	var fridge := Rect2(dust.x - 85.0, 110.0, 170.0, floor_y - 106.0)
	_round_rect(ci, fridge.grow(5.0), OUT, 18.0)
	_round_rect(ci, fridge, Color("e6f4ff"), 14.0)
	ci.draw_line(Vector2(fridge.position.x, 190), Vector2(fridge.end.x, 190), OUT, 4.0)
	ci.draw_rect(Rect2(fridge.position.x + 18, 130, 12, 44), OUT)
	ci.draw_rect(Rect2(fridge.position.x + 18, 210, 12, 70), OUT)
	Cizim.daire(ci, Vector2(fridge.end.x - 30, 150), 10.0, Color("ff8fc0"))
	Cizim.daire(ci, Vector2(fridge.end.x - 50, 160), 8.0, Color("ffcc4d"))
	# Zemin: dama fayans
	var size := 80.0
	var row := 0
	var y := floor_y
	while y < view.end.y:
		x = floorf(view.position.x / size) * size
		while x < view.end.x:
			var even := (int(x / size) + row) % 2 == 0
			ci.draw_rect(Rect2(x, y, size, size), Color("f7e1c4") if even else Color("ecc9a0"))
			x += size
		y += size
		row += 1
	ci.draw_line(Vector2(view.position.x, floor_y), Vector2(view.end.x, floor_y), OUT, 4.0)


static func _garden(ci: CanvasItem, view: Rect2) -> void:
	var horizon: float = Settings.PLACES["bahce"]["floor"]
	_sky(ci, view, horizon, Color("8fd0ff"), Color("e4f6ff"))
	_sun_and_clouds(ci)
	ci.draw_rect(Rect2(view.position.x, horizon, view.size.x, view.end.y - horizon), Color("93d66e"))
	# Kulübe (penceresine toz sürülür)
	var dust: Vector2 = Settings.PLACES["bahce"]["dust"][0]
	var shed := Rect2(dust.x - 110.0, 150.0, 220.0, horizon - 150.0 + 6.0)
	var roof := PackedVector2Array([Vector2(shed.position.x - 24, shed.position.y + 4), Vector2(shed.get_center().x, 70), Vector2(shed.end.x + 24, shed.position.y + 4)])
	_poly(ci, roof, Color("f05a5a"))
	ci.draw_rect(shed.grow(4.0), OUT)
	ci.draw_rect(shed, Color("d9a066"))
	var y := shed.position.y + 20.0
	while y < shed.end.y:
		ci.draw_line(Vector2(shed.position.x, y), Vector2(shed.end.x, y), Color("c08a52"), 3.0)
		y += 26.0
	_window(ci, Rect2(dust - Vector2(70, 55), Vector2(140, 110)), Color("bfe6ff"), true)
	# Çit ve çiçek tarhı
	var x := floorf(view.position.x / 44.0) * 44.0
	while x < view.end.x:
		if x + 40.0 < shed.position.x - 10.0 or x > shed.end.x + 10.0:
			var picket := PackedVector2Array([Vector2(x + 6, horizon + 4), Vector2(x + 6, 262), Vector2(x + 20, 248), Vector2(x + 34, 262), Vector2(x + 34, horizon + 4)])
			_poly(ci, picket, Color("fffaf0"), 3.5)
		x += 44.0
	for rail_y in [275.0, 312.0]:
		ci.draw_rect(Rect2(view.position.x, rail_y, shed.position.x - view.position.x - 10.0, 10), Color("f0e6d6"))
		ci.draw_rect(Rect2(shed.end.x + 10.0, rail_y, view.end.x - shed.end.x, 10), Color("f0e6d6"))
	x = floorf(view.position.x / 60.0) * 60.0
	while x < view.end.x:
		var h := absf(sin(x * 3.17) * 912.3)
		h -= floorf(h)
		var petal: Color = [Color("ff6b8a"), Color("ffcc4d"), Color("a274f0"), Color("ffffff")][int(h * 4.0) % 4]
		var p := Vector2(x + 30.0, horizon + 18.0)
		ci.draw_line(p, p + Vector2(0, -20), Color("4f9a3c"), 4.0)
		for j in 5:
			Cizim.daire(ci, p + Vector2(0, -24) + Vector2.from_angle(j * TAU / 5.0) * 7.0, 6.0, petal)
		Cizim.daire(ci, p + Vector2(0, -24), 4.5, Color("ffcc4d"))
		x += 60.0
	_grass_details(ci, view, horizon + 30.0, Color("68b84c"), false)


static func _beach(ci: CanvasItem, view: Rect2) -> void:
	var sand_y: float = Settings.PLACES["plaj"]["floor"]
	var sea_y := 250.0
	_sky(ci, view, sea_y, Color("7cc8ff"), Color("d8f1ff"))
	_sun_and_clouds(ci)
	for k in 4:
		var y0 := lerpf(sea_y, sand_y, k / 4.0)
		ci.draw_rect(Rect2(view.position.x, y0, view.size.x, (sand_y - sea_y) / 4.0 + 1.0), Color("3fa9e8").lerp(Color("7fd0f5"), k / 3.0))
	var x := floorf(view.position.x / 120.0) * 120.0
	while x < view.end.x:
		for row in 3:
			var y := sea_y + 22.0 + row * 30.0
			var dx := 60.0 if row % 2 == 1 else 0.0
			ci.draw_arc(Vector2(x + dx + 30.0, y), 16.0, PI * 1.1, PI * 1.9, 8, Color(1, 1, 1, 0.7), 3.0, true)
		x += 120.0
	ci.draw_rect(Rect2(view.position.x, sand_y, view.size.x, view.end.y - sand_y), Color("f6dca0"))
	x = floorf(view.position.x / 160.0) * 160.0
	while x < view.end.x:
		ci.draw_arc(Vector2(x + 80.0, sand_y + 2.0), 80.0, PI * 0.05, PI * 0.95, 16, Color(1, 1, 1, 0.8), 5.0, true)
		x += 160.0
	# Kum benekleri, deniz kabukları
	_grass_details(ci, view, sand_y, Color("e2c07e"), false)
	for shell: Vector2 in [Vector2(470, 640), Vector2(720, 480), Vector2(1050, 640)]:
		var fan := PackedVector2Array([shell])
		for k in 7:
			fan.append(shell + Vector2.from_angle(PI + PI * k / 6.0) * 16.0)
		_poly(ci, fan, Color("ffd6e8"), 3.0)
	# Şemsiye (sağda)
	var pole := Vector2(1190, 470)
	ci.draw_line(pole, pole + Vector2(0, -170), OUT, 9.0)
	ci.draw_line(pole, pole + Vector2(0, -170), Color("fffaf0"), 5.0)
	var top := pole + Vector2(0, -170)
	for k in 6:
		var a0 := PI + PI * k / 6.0
		var a1 := PI + PI * (k + 1) / 6.0
		var wedge := PackedVector2Array([top, top + Vector2(cos(a0) * 120.0, sin(a0) * 60.0 + 40.0), top + Vector2(cos(a1) * 120.0, sin(a1) * 60.0 + 40.0)])
		_poly(ci, wedge, Color("f05a5a") if k % 2 == 0 else Color("fffaf0"), 3.0)
	# Kaya (yüzüne toz sürülür)
	var dust: Vector2 = Settings.PLACES["plaj"]["dust"][0]
	_ellipse(ci, dust + Vector2(0, 8), Vector2(104, 82), OUT)
	_ellipse(ci, dust + Vector2(0, 8), Vector2(98, 76), Color("a9a3bf"))
	_ellipse(ci, dust + Vector2(-6, 0), Vector2(78, 58), Color("c4bfd6"))
	_ellipse(ci, dust + Vector2(-40, -36), Vector2(20, 10), Color(1, 1, 1, 0.35))


static func _playroom(ci: CanvasItem, view: Rect2) -> void:
	var floor_y: float = Settings.PLACES["oyuncak"]["floor"]
	ci.draw_rect(Rect2(view.position.x, view.position.y, view.size.x, floor_y - view.position.y), Color("efe4ff"))
	# Yıldızlı duvar kâğıdı
	var y := floorf(view.position.y / 90.0) * 90.0 + 30.0
	var row := 0
	while y < floor_y - 20.0:
		var x := floorf(view.position.x / 110.0) * 110.0 + (55.0 if row % 2 == 1 else 0.0)
		while x < view.end.x:
			_star(ci, Vector2(x, y), 9.0, Color("ffe8a0"))
			x += 110.0
		y += 90.0
		row += 1
	# Pencere ve perdeler (penceresine toz sürülür)
	var dust: Vector2 = Settings.PLACES["oyuncak"]["dust"][0]
	var win := Rect2(dust - Vector2(75, 70), Vector2(150, 140))
	_window(ci, win, Color("9fd8ff"), true)
	for side in [-1.0, 1.0]:
		var cx: float = win.get_center().x + side * (win.size.x / 2.0 + 26.0)
		var curtain := PackedVector2Array([Vector2(cx - 22, win.position.y - 20), Vector2(cx + 22, win.position.y - 20),
			Vector2(cx + 16 + side * 6.0, win.end.y + 20), Vector2(cx - 16 + side * 6.0, win.end.y + 20)])
		_poly(ci, curtain, Color("ff8fc0"), 4.0)
	ci.draw_rect(Rect2(win.position.x - 60, win.position.y - 30, win.size.x + 120, 10), OUT)
	# Raf ve oyuncaklar
	var shelf := Rect2(200, 230, 300, 16)
	ci.draw_rect(shelf.grow(3.0), OUT)
	ci.draw_rect(shelf, Color("d99a5b"))
	for block: Array in [[Vector2(230, 190), Color("f05a5a")], [Vector2(272, 190), Color("4f9df0")], [Vector2(251, 150), Color("ffcc4d")]]:
		var r := Rect2(block[0], Vector2(40, 40))
		ci.draw_rect(r.grow(3.0), OUT)
		ci.draw_rect(r, block[1])
	Cizim.daire(ci, Vector2(360, 206), 26.0, OUT)
	Cizim.daire(ci, Vector2(360, 206), 22.0, Color("5cc24a"))
	ci.draw_line(Vector2(340, 196), Vector2(380, 196), Color.WHITE, 4.0)
	_ellipse(ci, Vector2(440, 206), Vector2(30, 24), OUT)
	_ellipse(ci, Vector2(440, 206), Vector2(26, 20), Color("a274f0"))
	Cizim.daire(ci, Vector2(430, 200), 4.0, OUT)
	Cizim.daire(ci, Vector2(450, 200), 4.0, OUT)
	# Zemin: tahta, ortada yuvarlak halı
	ci.draw_rect(Rect2(view.position.x, floor_y, view.size.x, view.end.y - floor_y), Color("e8b98a"))
	y = floor_y + 40.0
	while y < view.end.y:
		ci.draw_line(Vector2(view.position.x, y), Vector2(view.end.x, y), Color("d29f6c"), 3.0)
		y += 40.0
	ci.draw_line(Vector2(view.position.x, floor_y), Vector2(view.end.x, floor_y), OUT, 4.0)
	for ring: Array in [[Vector2(440, 130), Color("a6d8ff")], [Vector2(400, 112), Color("ffd6e8")], [Vector2(330, 90), Color("fff1b0")]]:
		_ellipse(ci, Vector2(640, 570), ring[0], ring[1])


static func _camp(ci: CanvasItem, view: Rect2) -> void:
	var horizon: float = Settings.PLACES["kamp"]["floor"]
	_sky(ci, view, horizon, Color("1d2457"), Color("44559a"))
	# Yıldızlar ve ay
	var x := floorf(view.position.x / 70.0) * 70.0
	while x < view.end.x:
		var h := absf(sin(x * 7.13) * 4123.7)
		h -= floorf(h)
		var p := Vector2(x + h * 40.0, view.position.y + 30.0 + h * (horizon - view.position.y - 120.0))
		_star(ci, p, 3.0 + h * 4.0, Color(1, 1, 0.85, 0.7 + h * 0.3))
		x += 70.0
	Cizim.daire(ci, Vector2(1000, 110), 42.0, Color(1, 0.97, 0.8, 0.25))
	Cizim.daire(ci, Vector2(1000, 110), 32.0, Color("fff3c0"))
	Cizim.daire(ci, Vector2(1016, 100), 28.0, Color("2a3370"))
	# Tepeler ve çam siluetleri
	x = floorf(view.position.x / 420.0) * 420.0
	while x < view.end.x:
		_hill(ci, Vector2(x + 210.0, horizon + 40.0), Vector2(280, 110), Color("2c4a5a"))
		x += 420.0
	x = floorf(view.position.x / 150.0) * 150.0 + 40.0
	while x < view.end.x:
		var base := Vector2(x, horizon + 4.0)
		for k in 3:
			var w := 48.0 - k * 12.0
			var tri := PackedVector2Array([base + Vector2(-w, -k * 34.0), base + Vector2(0, -k * 34.0 - 60.0), base + Vector2(w, -k * 34.0)])
			ci.draw_colored_polygon(tri, Color("23404a"))
		x += 150.0
	ci.draw_rect(Rect2(view.position.x, horizon, view.size.x, view.end.y - horizon), Color("4f8a52"))
	_grass_details(ci, view, horizon, Color("3f7444"), false)
	# Çadır ve asılı fener (sağda)
	var tent := Vector2(1110, horizon + 30.0)
	var body := PackedVector2Array([tent + Vector2(-130, 0), tent + Vector2(0, -170), tent + Vector2(130, 0)])
	_poly(ci, body, Color("ff9a3d"), 5.0)
	var door := PackedVector2Array([tent + Vector2(-46, 0), tent + Vector2(0, -110), tent + Vector2(46, 0)])
	_poly(ci, door, Color("c86a22"), 4.0)
	var lamp: Vector2 = Settings.PLACES["kamp"]["lamp"]
	ci.draw_line(tent + Vector2(-110, -40), lamp + Vector2(0, -20), OUT, 4.0)
	Cizim.daire(ci, lamp, 46.0, Color(1, 0.9, 0.5, 0.25))
	ci.draw_rect(Rect2(lamp - Vector2(14, 16), Vector2(28, 32)).grow(3.0), OUT)
	ci.draw_rect(Rect2(lamp - Vector2(14, 16), Vector2(28, 32)), Color("ffe08a"))


# --- Parçalar ---

static func _path(ci: CanvasItem, view: Rect2, horizon: float, color: Color) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for k in 13:
		var t := k / 12.0
		var path_y := lerpf(view.end.y + 10.0, horizon + 8.0, t)
		var cx := lerpf(640.0, 860.0, t * t) + sin(t * PI) * -60.0
		var half := lerpf(150.0, 26.0, t)
		left.append(Vector2(cx - half, path_y))
		right.append(Vector2(cx + half, path_y))
	right.reverse()
	ci.draw_colored_polygon(left + right, color)


static func _tree(ci: CanvasItem, at: Vector2) -> void:
	ci.draw_rect(Rect2(at.x - 11.0, at.y - 70.0, 22.0, 70.0), Color("9a6a43"))
	Cizim.daire(ci, at + Vector2(0, -98), 52.0, Color("4fa84a"))
	Cizim.daire(ci, at + Vector2(-28, -76), 36.0, Color("5cb85c"))
	Cizim.daire(ci, at + Vector2(30, -80), 38.0, Color("5cb85c"))
	Cizim.daire(ci, at + Vector2(-14, -118), 20.0, Color(1, 1, 1, 0.12))


static func _window(ci: CanvasItem, r: Rect2, glass: Color, cross: bool) -> void:
	ci.draw_rect(r.grow(12.0), OUT)
	ci.draw_rect(r.grow(8.0), Color("ffffff"))
	ci.draw_rect(r, glass)
	ci.draw_line(r.position + Vector2(r.size.x * 0.2, r.size.y * 0.75), r.position + Vector2(r.size.x * 0.45, r.size.y * 0.2), Color(1, 1, 1, 0.5), 8.0)
	if cross:
		ci.draw_line(Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, r.end.y), Color.WHITE, 7.0)
		ci.draw_line(Vector2(r.position.x, r.get_center().y), Vector2(r.end.x, r.get_center().y), Color.WHITE, 7.0)


static func _hill(ci: CanvasItem, center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for k in 25:
		var a := PI + PI * k / 24.0
		points.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	ci.draw_colored_polygon(points, color)


static func _star(ci: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	var points := PackedVector2Array()
	for k in 10:
		var rr := r if k % 2 == 0 else r * 0.45
		points.append(at + Vector2.from_angle(-PI / 2.0 + PI * k / 5.0) * rr)
	ci.draw_colored_polygon(points, color)


# --- Örtüler: t 0 yerinde, 1 kalktı ---

static func draw_cover(ci: CanvasItem, kind: String, at: Vector2, t: float) -> void:
	match kind:
		"cali":
			_bush(ci, at, t)
		"yaprak":
			_leaves(ci, at, t)
		"kum":
			_sand(ci, at, t)
		_:
			# Kalkan eşya yana kayar ve hafifçe döner (kutu, havlu, tencere, yastık, kova, saksı)
			var offset := Vector2(120.0 * t, -26.0 * sin(t * PI) + 10.0 * t)
			ci.draw_set_transform(at + offset, 0.28 * t, Vector2.ONE)
			_cover_object(ci, kind)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _cover_object(ci: CanvasItem, kind: String) -> void:
	match kind:
		"kutu":
			var box := Rect2(-70, -46, 140, 92)
			ci.draw_rect(box.grow(4.0), OUT)
			ci.draw_rect(box, Color("d9a066"))
			ci.draw_rect(Rect2(-70, -46, 140, 22), Color("c48a50"))
			ci.draw_line(Vector2(0, -46), Vector2(0, -24), OUT, 3.0)
			ci.draw_rect(Rect2(-14, -2, 28, 20), Color(1, 1, 1, 0.5))
		"havlu":
			var towel := Rect2(-80, -40, 160, 80)
			_round_rect(ci, towel.grow(4.0), OUT, 18.0)
			_round_rect(ci, towel, Color("4fc8e0"), 15.0)
			for k in 3:
				ci.draw_rect(Rect2(-80, -28 + k * 26, 160, 9), Color("fffaf0"))
		"tencere":
			_ellipse(ci, Vector2(0, 6), Vector2(74, 44), OUT)
			_ellipse(ci, Vector2(0, 6), Vector2(69, 39), Color("6fa6d9"))
			for side in [-1.0, 1.0]:
				_ellipse(ci, Vector2(side * 76, -4), Vector2(16, 9), OUT)
			_ellipse(ci, Vector2(0, -26), Vector2(64, 16), OUT)
			_ellipse(ci, Vector2(0, -26), Vector2(59, 12), Color("8fbfe8"))
			Cizim.daire(ci, Vector2(0, -40), 10.0, OUT)
			Cizim.daire(ci, Vector2(0, -40), 7.0, Color("ffcc4d"))
		"yastik":
			var pillow := Rect2(-78, -44, 156, 88)
			_round_rect(ci, pillow.grow(4.0), OUT, 34.0)
			_round_rect(ci, pillow, Color("ffb3d1"), 30.0)
			for dot: Vector2 in [Vector2(-40, -14), Vector2(0, 10), Vector2(40, -14), Vector2(-20, 24), Vector2(30, 22)]:
				Cizim.daire(ci, dot, 6.0, Color("fffaf0"))
		"kova":
			var bucket := PackedVector2Array([Vector2(-62, 46), Vector2(-46, -46), Vector2(46, -46), Vector2(62, 46)])
			_poly(ci, bucket, Color("f05a5a"), 5.0)
			ci.draw_rect(Rect2(-64, 34, 128, 14), Color("c23a3a"))
			ci.draw_arc(Vector2(0, -46), 40.0, PI, TAU, 12, OUT, 4.0, true)
		"saksi":
			var pot := PackedVector2Array([Vector2(-54, -20), Vector2(54, -20), Vector2(40, 46), Vector2(-40, 46)])
			_poly(ci, pot, Color("e07b48"), 5.0)
			ci.draw_rect(Rect2(-62, -34, 124, 18), OUT)
			ci.draw_rect(Rect2(-59, -31, 118, 12), Color("c8643a"))
			ci.draw_line(Vector2(0, -34), Vector2(0, -80), Color("4f9a3c"), 6.0)
			for j in 5:
				Cizim.daire(ci, Vector2(0, -88) + Vector2.from_angle(j * TAU / 5.0) * 12.0, 10.0, Color("ff8fc0"))
			Cizim.daire(ci, Vector2(0, -88), 7.0, Color("ffcc4d"))


# Çalı: yuvarlak yaprak kümeleri; kalkınca iki yarısı yana aralanır ve küçülür (ortası açılır)
static func _bush(ci: CanvasItem, at: Vector2, t: float) -> void:
	var parts := [[Vector2(-52, 6), 46.0], [Vector2(-22, -26), 50.0], [Vector2(-28, 24), 42.0],
		[Vector2(26, -24), 50.0], [Vector2(54, 8), 46.0], [Vector2(24, 26), 42.0]]
	var shrink := 1.0 - 0.3 * t
	for side in [-1.0, 1.0]:
		var half := at + Vector2(side * 95.0 * t, 14.0 * t)
		for pass_k in 2:
			for part: Array in parts:
				var offset: Vector2 = part[0]
				if signf(offset.x) != side:
					continue
				var c: Vector2 = half + offset * shrink
				var r: float = part[1] * shrink
				if pass_k == 0:
					Cizim.daire(ci, c, r + 5.0, OUT)
				else:
					Cizim.daire(ci, c, r, Color("5cb85c"))
					Cizim.daire(ci, c + Vector2(-10, -12) * shrink, r * 0.45, Color("8ad66e"))
		for berry: Vector2 in [Vector2(-40, -6), Vector2(8, -40), Vector2(40, 10), Vector2(-14, 24)]:
			if signf(berry.x) == side:
				Cizim.daire(ci, half + berry * shrink, 6.0, Color("ff6b8a"))


# Yaprak yığını: renkli yapraklar; kalkınca dört yana savrulur
static func _leaves(ci: CanvasItem, at: Vector2, t: float) -> void:
	var colors := [Color("e8913a"), Color("f05a5a"), Color("ffc94d"), Color("c8642e")]
	for k in 13:
		var dir := Vector2.from_angle(k * 2.4)
		var base := Vector2(dir.x * 70.0 * fmod(k * 0.37, 1.0), dir.y * 24.0 * fmod(k * 0.53, 1.0) - (10.0 if k > 7 else 0.0))
		var p := at + base + Vector2(dir.x * 130.0, -60.0 + absf(dir.y) * 30.0) * t
		var alpha := 1.0 - t
		var angle := k * 1.3 + t * 3.0
		var leaf := PackedVector2Array()
		var inner := PackedVector2Array()
		for j in 10:
			var a := TAU * j / 10.0
			leaf.append(p + Vector2(cos(a) * 32.0, sin(a) * 16.0).rotated(angle))
			inner.append(p + Vector2(cos(a) * 28.0, sin(a) * 12.0).rotated(angle))
		ci.draw_colored_polygon(leaf, Color(OUT, alpha))
		ci.draw_colored_polygon(inner, Color(colors[k % colors.size()], alpha))


# Kum tepesi: kalkınca yassılaşır, kum etrafa saçılır
static func _sand(ci: CanvasItem, at: Vector2, t: float) -> void:
	var h := 64.0 * (1.0 - 0.85 * t)
	var w := 90.0 + 40.0 * t
	var mound := PackedVector2Array()
	for k in 17:
		var a := PI + PI * k / 16.0
		mound.append(at + Vector2(cos(a) * w, sin(a) * h + 26.0))
	_poly(ci, mound, Color("efc77a"), 4.0)
	Cizim.daire(ci, at + Vector2(-30, 26.0 - h * 0.6), 8.0, Color(1, 1, 1, 0.35 * (1.0 - t)))


# --- Sürprizler (t: çıktığından beri geçen süre) ---

static func draw_surprise(ci: CanvasItem, kind: String, from: Vector2, t: float) -> void:
	var alpha := clampf(3.0 - t, 0.0, 1.0)
	match kind:
		"kelebek":
			var p := from + Vector2(t * 140.0 + sin(t * 5.0) * 30.0, -t * 170.0)
			var flap := absf(sin(t * 18.0))
			for side in [-1.0, 1.0]:
				for wing: Array in [[Vector2(16, -10), Vector2(17, 13), Color("ff8fc0")], [Vector2(12, 10), Vector2(11, 9), Color("ffd23f")]]:
					var c: Vector2 = p + Vector2(side * wing[0].x * (0.4 + 0.6 * flap), wing[0].y)
					var r: Vector2 = wing[1] * Vector2(0.4 + 0.6 * flap, 1.0)
					_ellipse(ci, c, r + Vector2(3, 3), Color(OUT, alpha))
					_ellipse(ci, c, r, Color(wing[2], alpha))
			_ellipse(ci, p, Vector2(4, 13), Color(OUT, alpha))
		"kurbaga":
			var hop := clampf(t / 0.6, 0.0, 1.0)
			var p := from + Vector2(100.0 * hop, 30.0 * hop - sin(hop * PI) * 90.0)
			_critter_eyes_body(ci, p, Vector2(40, 28), Color("6fd05a"), alpha, t)
		"ugur":
			# Uğur böceği: örtünün altından sağa doğru yürür
			var p := from + Vector2(minf(t, 2.0) * 60.0, 20.0)
			_ellipse(ci, p + Vector2(18, 0), Vector2(12, 11), Color(OUT, alpha))
			_ellipse(ci, p, Vector2(24, 20), Color(OUT, alpha))
			_ellipse(ci, p, Vector2(21, 17), Color(Color("f05a5a"), alpha))
			ci.draw_line(p + Vector2(0, -17), p + Vector2(0, 17), Color(OUT, alpha), 3.0)
			for dot: Vector2 in [Vector2(-10, -6), Vector2(8, -8), Vector2(-8, 8), Vector2(10, 7)]:
				Cizim.daire(ci, p + dot, 4.0, Color(OUT, alpha))
			Cizim.daire(ci, p + Vector2(22, -3), 2.5, Color(1, 1, 1, alpha))
		"yengec":
			# Yengeç: yan yan yürür, kıskaçlarını sallar
			var p := from + Vector2(sin(t * 2.5) * 90.0, 24.0)
			var wave := sin(t * 12.0) * 0.3
			for side in [-1.0, 1.0]:
				var claw := p + Vector2(side * 38.0, -22.0 - wave * 20.0 * side)
				ci.draw_line(p + Vector2(side * 22, -6), claw, Color(OUT, alpha), 8.0, true)
				Cizim.daire(ci, claw, 12.0, Color(OUT, alpha))
				Cizim.daire(ci, claw, 9.0, Color(Color("ff7a4d"), alpha))
				for k in 3:
					ci.draw_line(p + Vector2(side * 20, 6 + k * 6), p + Vector2(side * 42, 14 + k * 8), Color(OUT, alpha), 4.0, true)
			_critter_eyes_body(ci, p, Vector2(32, 22), Color("ff7a4d"), alpha, t)
		"balon":
			var p := from + Vector2(sin(t * 2.0) * 20.0, -t * 160.0)
			ci.draw_line(p + Vector2(0, 34), p + Vector2(sin(t * 3.0) * 8.0, 90), Color(OUT, alpha), 2.5, true)
			_ellipse(ci, p, Vector2(30, 36), Color(OUT, alpha))
			_ellipse(ci, p, Vector2(27, 33), Color(Color("a274f0"), alpha))
			_ellipse(ci, p + Vector2(-10, -12), Vector2(6, 9), Color(1, 1, 1, 0.6 * alpha))
		"atesbocegi":
			# Ateş böcekleri: yumuşak sarı ışıklar süzülerek yükselir
			for k in 6:
				var p := from + Vector2(sin(t * 2.0 + k) * 50.0 + (k - 2.5) * 22.0, -t * (60.0 + k * 12.0))
				var glow := 0.6 + 0.4 * sin(t * 8.0 + k * 1.7)
				Cizim.daire(ci, p, 14.0, Color(1.0, 0.95, 0.4, 0.25 * alpha * glow))
				Cizim.daire(ci, p, 6.0, Color(1.0, 0.95, 0.5, alpha * glow))


# Küçük yaratık gövdesi ve kocaman gözleri (kurbağa, yengeç)
static func _critter_eyes_body(ci: CanvasItem, p: Vector2, r: Vector2, color: Color, alpha: float, t: float) -> void:
	_ellipse(ci, p, r, Color(OUT, alpha))
	_ellipse(ci, p, r - Vector2(4, 4), Color(color, alpha))
	_ellipse(ci, p + Vector2(0, 8), (r - Vector2(4, 4)) * Vector2(0.55, 0.45), Color(Color.WHITE.lerp(color, 0.5), alpha))
	for side in [-1.0, 1.0]:
		var eye := p + Vector2(side * r.x * 0.45, -r.y * 0.85)
		Cizim.daire(ci, eye, 14.0, Color(OUT, alpha))
		Cizim.daire(ci, eye, 11.0, Color(color, alpha))
		if fmod(t, 1.4) > 1.25:
			ci.draw_line(eye + Vector2(-6, 0), eye + Vector2(6, 0), Color(OUT, alpha), 3.0, true)
		else:
			Cizim.daire(ci, eye, 6.5, Color(1, 1, 1, alpha))
			Cizim.daire(ci, eye + Vector2(1, 1), 3.5, Color(OUT, alpha))
	ci.draw_arc(p + Vector2(0, -4), 14.0, 0.3, PI - 0.3, 10, Color(OUT, alpha), 3.0, true)


# --- Yardımcılar ---

static func _poly(ci: CanvasItem, points: PackedVector2Array, color: Color, width: float = 4.0) -> void:
	ci.draw_colored_polygon(points, color)
	var outline := points.duplicate()
	outline.append(points[0])
	ci.draw_polyline(outline, OUT, width, true)


static func _ellipse(ci: CanvasItem, center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		points.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	ci.draw_colored_polygon(points, color)


static func _round_rect(ci: CanvasItem, rect: Rect2, color: Color, radius: float) -> void:
	var r := minf(radius, minf(rect.size.x, rect.size.y) / 2.0)
	var points := PackedVector2Array()
	var corners := [rect.position + Vector2(rect.size.x - r, r), rect.end - Vector2(r, r),
		rect.position + Vector2(r, rect.size.y - r), rect.position + Vector2(r, r)]
	for c in 4:
		for k in 7:
			var a := -PI / 2.0 + c * PI / 2.0 + k * (PI / 2.0) / 6.0
			points.append(corners[c] + Vector2(cos(a), sin(a)) * r)
	ci.draw_colored_polygon(points, color)
