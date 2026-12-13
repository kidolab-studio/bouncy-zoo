extends SceneTree
# Hayvan Dedektifi tablo testi (headless). Proje kökünden:
#   godot --headless --path . -s res://oyunlar/hayvan_dedektifi/testler/tablo_testi.gd
# Denetler:
#   - ayarlar.gd problems() boş; hayvan verileri yüklenir, yüz ölçüleri kafanın içinde;
#   - vaka üreticisi: 12 gün + sonsuz için 500'er vaka (vaka.gd problems: tek çözüm, her ipucu birini eler, sahibi
#     şüpheli değil, aksesuarlar; şüpheli sayısı ve ipucu türleri günün tanımında; bulma yolları geçerli: toz yalnızca
#     ayak izinde ve 5. günden sonra, parçalar yalnızca oyuncak odasında aksesuarda; yerler örtü / yüzey / çerçeve /
#     açık yer; art arda aynı sahibi yok; zor günlerde kolay vakaya düşülmez);
#   - her ipucu türü ve değeri çizilebilir (ayak izleri, tüyler, yiyecek görselleri, aksesuarlar);
#   - olay yerleri: ipucu yerleri, örtüler, toz yüzeyleri, fotoğraf çerçevesi ve parçaların başlangıçları tasarım
#     alanında, şeridin altında, birbirine değmez; dokunma hedefleri büyük (örtü, yüzey, düğmeler ≥ 100 px);
#   - yerleşim: 7 ekran oranı x iki sağ / sol pay (40 ve 100: çentik) için geri düğmesi, ipucu şeridi, vaka rozeti,
#     gün yıldızları, defter düğmesi birbirine değmez ve ekranda; yola çık düğmesi, büyütecin ilk yeri ve en uçtaki
#     şüpheliler payın içinde.

const Settings := preload("res://oyunlar/hayvan_dedektifi/ayarlar.gd")
const Case := preload("res://oyunlar/hayvan_dedektifi/vaka.gd")
const RATIOS: Array[Vector2] = [Vector2(1280, 720), Vector2(1440, 720), Vector2(1560, 720), Vector2(1600, 720),
	Vector2(1680, 720), Vector2(1280, 960), Vector2(1280, 800)]
const BACK := Rect2(36, 20, 100, 100)  # ortak geri düğmesi (ekranda, sol üst)
const BODY_HALF := 70.0                # şüphelinin gövdesinin yarı genişliği (LINEUP_SIZE'da)

var _fails := 0


func _check(condition: bool, message: String) -> void:
	if not condition:
		_fails += 1
		printerr("HATA: " + message)


func _initialize() -> void:
	_check(Settings.problems().is_empty(), "ayarlar: %s" % ", ".join(Settings.problems()))
	_check_animals()
	_check_cases()
	_check_drawables()
	_check_places()
	_check_layout()
	print("Tablo testi: hepsi tamam" if _fails == 0 else "Tablo testi: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


func _check_animals() -> void:
	for id in Settings.ANIMALS:
		var data := Settings.animal(id)
		_check(data != null and String(data.id) == id, "hayvan verisi: " + id)
		if data == null:
			continue
		_check(data.eye_y > data.head_center_y - data.head_size.y and data.eye_y < data.head_center_y + data.head_size.y, "gözler kafanın dışında: " + id)
		_check(data.voice != null, "hayvan sesi yok: " + id)


func _check_cases() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for d in Settings.DAYS.size() + 1:
		var endless := d == Settings.DAYS.size()
		var last := ""
		for k in 500:
			var info := Settings.day_info(d, endless, rng)
			var c := Case.make_case(rng, info, k, last)
			var label := "gün %d vaka %d" % [d + 1, k]
			var problems := Case.problems(c, info["suspects"])
			_check(problems.is_empty(), "%s: %s" % [label, ", ".join(problems)])
			_check(c["owner"] != last, label + ": aynı sahibi art arda")
			last = c["owner"]
			var kinds: Array = c["clues"].map(func(clue: Dictionary) -> String: return clue["kind"])
			_check(kinds == info["cases"][k % info["cases"].size()], "%s: ipucu türleri %s" % [label, kinds])
			var places: Array = info["place"] if info["place"] is Array else [info["place"]]
			_check(places.has(c["place"]), "%s: yer günün yeri değil: %s" % [label, c["place"]])
			_check(Settings.ITEMS.has(c["item"]), label + ": bilinmeyen eşya")
			var place: Dictionary = Settings.PLACES[c["place"]]
			for clue: Dictionary in c["clues"]:
				match clue["find"]:
					"scan":
						_check(place["spots"].has(clue["at"]), label + ": açık ipucu yerinde değil")
					"lift":
						_check(place["covers"][clue["cover"]]["at"] == clue["at"], label + ": örtü yeri yanlış")
					"dust":
						_check(clue["kind"] == "foot" and d >= Settings.DUST_FROM_DAY and place["dust"].has(clue["at"]), label + ": toz yanlış")
					"pieces":
						_check(clue["kind"] == "accessory" and c["place"] == Settings.PIECES_PLACE and clue["at"] == place["frame"], label + ": parçalar yanlış")
						_check(int(clue["pieces"]) in [Settings.PIECES_EASY, Settings.PIECES_HARD], label + ": parça sayısı")
					_:
						_check(false, label + ": bilinmeyen bulma yolu " + str(clue["find"]))
			for cover: int in c["surprises"]:
				_check(place["surprises"].has(c["surprises"][cover]), label + ": yerin sürprizi değil")


# Her ipucu değeri çizilebilir olmalı (eksik görsel ya da bilinmeyen değer)
func _check_drawables() -> void:
	for id in Settings.ANIMALS:
		for kind in ["foot", "fur", "food"]:
			var value := Settings.trait_of(id, kind)
			match kind:
				"foot":
					_check(Settings.FOOTPRINTS.has(value), "ayak izi: " + value)
				"fur":
					_check(Settings.FURS.has(value), "tüy: " + value)
				"food":
					_check(Settings.food_texture(value) != null, "yiyecek görseli: " + value)
	for item in Settings.ITEMS:
		_check(Settings.item_texture(item) != null, "eşya görseli: " + item)
	for kind in Settings.ACCESSORIES:
		for color: String in Settings.ACCESSORY_COLORS:
			var acc := Settings.accessory_from_key(Settings.accessory_key({"kind": kind, "color": color}))
			_check(acc["kind"] == kind and acc["color"] == color, "aksesuar anahtarı: %s %s" % [kind, color])


func _check_places() -> void:
	var design := Rect2(0, 0, 1280, 720)
	var strip_bottom := Settings.STRIP_CENTER.y + Settings.CARD_SIZE / 2.0
	_check(Settings.COVER_RADIUS * 2.0 >= 120.0, "örtünün dokunma alanı küçük")
	_check(Settings.GO_RADIUS * 2.0 >= 120.0, "yola çık düğmesi küçük")
	_check(Settings.DUST_SIZE.x >= 120.0 and Settings.DUST_SIZE.y >= 120.0, "toz yüzeyi küçük")
	_check(Settings.BOOK_BUTTON_RADIUS * 2.0 >= 100.0, "defter düğmesi küçük")
	_check(Settings.BOARD_RECT.size.x >= 120.0 and Settings.BOARD_RECT.size.y >= 120.0, "pano küçük")
	for name: String in Settings.PLACES:
		var info: Dictionary = Settings.PLACES[name]
		var points: Array[Vector2] = []
		points.append_array(info["spots"])
		for cover: Dictionary in info["covers"]:
			points.append(cover["at"])
		for at: Vector2 in points:
			_check(at.x >= 120.0 and at.x <= 1160.0 and at.y > strip_bottom + 60.0 and at.y <= 670.0, "%s: yer tasarım alanının kenarında: %s" % [name, at])
		# Büyüteç her açıktaki ipucuna inebilmeli: camı oraya getiren parmak ekranda (alt kenardan 40 px yukarıda,
		# hareket çubuğu) ve cam ipucuna FIND_RADIUS kadar yaklaşabiliyor (telefonun en kısa görünen alanı: 720)
		for at: Vector2 in info["spots"]:
			var finger := Settings.finger_for_lens(at, 720.0)
			var lens := Settings.lens_for(finger, 720.0)
			lens.y = minf(lens.y, 720.0 - Settings.LENS_RADIUS)
			_check(finger.y <= 720.0 - 40.0 and lens.distance_to(at) < Settings.FIND_RADIUS * 0.7,
					"%s: büyüteç %s yerine inemiyor (parmak %s)" % [name, at, finger])
		for i in points.size():
			for j in range(i + 1, points.size()):
				_check(points[i].distance_to(points[j]) >= 140.0, "%s: iki yer çok yakın: %s %s" % [name, points[i], points[j]])
		for at: Vector2 in info["dust"]:
			var rect := Rect2(at - Settings.DUST_SIZE / 2.0, Settings.DUST_SIZE)
			_check(design.encloses(rect) and rect.position.y > strip_bottom, "%s: toz yüzeyi dışarıda" % name)
		if info.has("frame"):
			var frame: Vector2 = info["frame"]
			var half := Settings.PHOTO_SIZE / 2.0 + 18.0
			_check(Rect2(frame - Vector2(half, half), Vector2(half, half) * 2.0).position.y > strip_bottom, "%s: çerçeve şeride değiyor" % name)
			for start: Vector2 in Settings.PIECE_STARTS:
				var p := frame + start
				_check(design.grow(-60.0).has_point(p) and p.y >= float(info["floor"]), "%s: parça başlangıcı dışarıda: %s" % [name, p])
			for at: Vector2 in info["spots"]:
				_check(at.distance_to(frame) > half + 40.0, "%s: ipucu yeri çerçeveye çok yakın" % name)


# 7 oran x iki pay: üst göstergeler birbirine değmez; düğmeler, büyüteç ve şüpheliler payın içinde
func _check_layout() -> void:
	for screen in RATIOS:
		for pad in [40.0, 100.0]:
			var label := "%dx%d pay %d" % [screen.x, screen.y, pad]
			var area := Vector2((screen.x - 1280.0) / 2.0, (screen.y - 720.0) / 2.0)
			var back := BACK
			back.position.x = maxf(back.position.x, pad)
			var top := 0.0
			# İpucu şeridi (üç kart) ekranın üstüne yapışık
			var cards: Array[Rect2] = []
			for k in 3:
				var r := Settings.card_rect(k, 3)
				cards.append(Rect2(r.position + Vector2(area.x, top), r.size))
			var badge := Vector2(screen.x - pad - Settings.BADGE_RADIUS, Settings.STRIP_CENTER.y)
			var book := Vector2(screen.x - pad - Settings.BOOK_BUTTON_RADIUS, 20.0 + Settings.BOOK_BUTTON_RADIUS)
			for card in cards:
				_check(not card.intersects(back.grow(8.0)), label + ": kart geri düğmesine değiyor")
				_check(_circle_clear(card, badge, Settings.BADGE_RADIUS + 8.0), label + ": kart rozete değiyor")
			var stars_half := (Settings.DAYS.size() - 1) * minf(48.0, Settings.STARS_WIDTH / Settings.DAYS.size()) / 2.0 + 80.0
			var stars := Rect2(area.x + Settings.STARS_CENTER.x - stars_half, Settings.STARS_CENTER.y - 26.0, stars_half * 2.0, 52.0)
			_check(not stars.intersects(back.grow(8.0)), label + ": yıldızlar geri düğmesine değiyor")
			_check(_circle_clear(stars, book, Settings.BOOK_BUTTON_RADIUS + 8.0), label + ": yıldızlar defter düğmesine değiyor")
			_check(book.x + Settings.BOOK_BUTTON_RADIUS <= screen.x - pad + 1.0, label + ": defter düğmesi payın dışında")
			# Yola çık düğmesi (büro düğümü tasarım alanının sol üstünde)
			var go_x := minf(Settings.GO_BUTTON.x, screen.x - area.x - pad - Settings.GO_RADIUS)
			_check(area.x + go_x + Settings.GO_RADIUS <= screen.x - pad + 1.0, label + ": yola çık düğmesi payın dışında")
			# Büyütecin ilk yeri
			var rest_x := minf(Settings.LENS_REST.x, screen.x - area.x - pad - Settings.LENS_RADIUS - 10.0)
			_check(area.x + rest_x + Settings.LENS_RADIUS <= screen.x - pad, label + ": büyüteç payın dışında")
			# En uçtaki şüpheliler (6 kişilik sıra)
			var spots := Settings.lineup_positions(6)
			_check(area.x + spots[0].x - BODY_HALF >= pad - 1.0 and area.x + spots[5].x + BODY_HALF <= screen.x - pad + 1.0,
				label + ": şüpheliler payın dışında")
			_check(spots[1].x - spots[0].x >= BODY_HALF * 2.0, label + ": şüpheliler üst üste")


func _circle_clear(rect: Rect2, center: Vector2, radius: float) -> bool:
	var nearest := Vector2(clampf(center.x, rect.position.x, rect.end.x), clampf(center.y, rect.position.y, rect.end.y))
	return nearest.distance_to(center) > radius
