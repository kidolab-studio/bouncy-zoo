extends SceneTree
# Tamirhane tablo testi (headless). Proje kökünden:
#   godot --headless --path . -s res://oyunlar/tamirhane/testler/tablo_testi.gd
# Denetler:
#   - ayarlar.gd problems() boş; her arızanın adımlarında aletler tanımlı ve türleri adımla aynı;
#   - her gün ve sonsuz tamirhane için yüzlerce iş emri: is_emri.gd problems() boş, ziyaretler günün tanımıyla aynı,
#     sayılar (seçenek, bijon, cıvata) günden; sonsuzda araç bir öncekinden farklı, arızalar çakışmıyor; seçim
#     adımlarında rafta doğru alet var, seçenekler farklı ve sayısı günle (ve değer sayısıyla) uyumlu;
#   - her aletin uç noktası görselin içinde ve opak bir yerde;
#   - her araç ve renkte pano kaydı (to_dict / from_dict) aynı kalıyor; albüm çıkartmasında ve pano fotoğrafında araç
#     rozetin / fotoğrafın içine sığıyor;
#   - 7 ekran oranında (çentikli ve çentiksiz): araç (en uzun / en yüksek, kriko kalkmış), müşteri, arıza balonu (iki
#     arızalı), korna, kapılar tasarım alanında; balon aracın camlarına, yıldız şeridine ve geri düğmesine binmiyor; araç askı
#     panosuna değmiyor; korna araca binmiyor; raf (5 yuvayla) güvenli alanda, albüm düğmesinin altında, kornaya / araca
#     binmiyor, dokunma alanı büyük; fotoğraf panosu askı panosuna, kapıya, rafa, yıldız şeridine ve araçlara binmiyor,
#     fotoğraflar okunacak kadar büyük; gün yıldızları geri ve albüm düğmelerine binmiyor; albüm sayfası tasarım alanında.

const Settings := preload("res://oyunlar/tamirhane/ayarlar.gd")
const Order := preload("res://oyunlar/tamirhane/is_emri.gd")
const Vehicle := preload("res://oyunlar/tamirhane/arac.gd")
const Sticker := preload("res://oyunlar/tamirhane/cikartma.gd")
const PhotoBoard := preload("res://oyunlar/tamirhane/pano.gd")
const Album := preload("res://oyunlar/tamirhane/album.gd")
const Stars := preload("res://oyunlar/tamirhane/yildizlar.gd")
const Shelf := preload("res://oyunlar/tamirhane/raf.gd")
const DESIGN := Vector2(1280, 720)
const RATIOS := [16.0 / 9.0, 18.0 / 9.0, 19.5 / 9.0, 20.0 / 9.0, 21.0 / 9.0, 4.0 / 3.0, 16.0 / 10.0]
const NOTCH := 96.0               # ekran testindeki çentik taklidinin en geniş yanı (EkranYardimcisi yatayda iki yana aynı verir)
const BACK := Rect2(36, 20, 100, 100)   # geri düğmesi (sahnedeki gibi)
const MIN_TOUCH := 120.0          # dokunma alanı en az bu kadar (çap)
const MIN_PHOTO := 48.0           # pano fotoğrafı en az bu kadar geniş
const ORDERS_PER_DAY := 300

var _fails := 0


func _check(condition: bool, message: String) -> void:
	if not condition:
		_fails += 1
		printerr("HATA: " + message)


func _initialize() -> void:
	for problem in Settings.problems():
		_check(false, "ayarlar: " + problem)
	_check_faults()
	var orders := _check_orders()
	_check_tools()
	_check_vehicles()
	_check_layout()
	if _fails == 0:
		print("tamirhane tablo_testi: TAMAM (%d araç, %d arıza, %d gün, %d iş emri, %d ekran oranı)" % [
			Settings.VEHICLE_ORDER.size(), Settings.FAULT_ORDER.size(), Settings.DAYS.size(), orders, RATIOS.size()])
	else:
		printerr("tamirhane tablo_testi: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


# Her arızanın adımları: aletin türü adımla aynı, seçimin bütün değerlerinin görseli var; iş emrinin son adımı süsleme
func _check_faults() -> void:
	for name in Settings.FAULT_ORDER:
		var order := Order.make("araba", "kedi", [name])
		var steps := Order.steps(order)
		_check(steps[-1]["kind"] == Settings.Kind.STICK, "%s: son adım süsleme değil" % name)
		_check(steps.size() == Settings.FAULTS[name]["steps"].size() + 1, "%s: adım sayısı yanlış" % name)
		for s: Dictionary in steps:
			if s.has("choice"):
				for value in Settings.choice_values(s["choice"]):
					var id: String = s["prefix"] + value
					_check(Settings.tool_info(id)["kind"] == s["kind"], "%s: %s seçeneğinin türü adımla uyuşmuyor" % [name, id])
					_check(ResourceLoader.exists("res://oyunlar/tamirhane/gorseller/%s.svg" % id), "%s: görseli yok: %s" % [name, id])
			elif String(s.get("tool", "")) != "":
				_check(Settings.tool_info(s["tool"])["kind"] == s["kind"], "%s: %s aleti adımın türüyle uyuşmuyor" % [name, s["tool"]])


# Her gün ve sonsuz tamirhane için iş emirleri ve raftaki seçenekler
func _check_orders() -> int:
	var count := 0
	var days: Array = Settings.DAYS.duplicate()
	for k in 20:
		days.append(Settings.day_info(k, true))
	_check(Settings.DAY_CUSTOMERS <= Settings.ANIMALS.size(), "günde hayvan sayısından çok müşteri var")
	for d in days.size():
		var day: Dictionary = days[d]
		var endless: bool = day.get("endless", false)
		var label := "%d. gün" % (d + 1) if not endless else "sonsuz"
		var last := ""
		for k in ORDERS_PER_DAY:
			var index := k % Settings.DAY_CUSTOMERS
			var visit := Order.visit(day, index, last)
			if endless:
				_check(visit[0] != last, "%s: aynı araç art arda geldi" % label)
				_check(visit[1].size() >= Settings.ENDLESS_FAULTS.x and visit[1].size() <= Settings.ENDLESS_FAULTS.y, "%s: arıza sayısı aralığın dışında" % label)
			else:
				_check(visit == day["visits"][index], "%s: ziyaret günün tanımından farklı" % label)
			last = visit[0]
			var order := Order.make(visit[0], Settings.ANIMALS.pick_random(), visit[1], day)
			count += 1
			var problems := Order.problems(order)
			if not problems.is_empty():
				_check(false, "%s %s: %s" % [label, visit, ", ".join(problems)])
				continue
			_check(int(order["choices"]) == int(day["choices"]), "%s: seçenek sayısı günden değil" % label)
			if not endless:
				_check(int(order["nuts"]) == int(day["nuts"]) and int(order["bolts"]) == int(day["bolts"]), "%s: bijon / cıvata sayısı günden değil" % label)
			for s: Dictionary in Order.steps(order):
				if s.has("choice"):
					_check_choice(label, s, order)
	return count


func _check_choice(label: String, s: Dictionary, order: Dictionary) -> void:
	var wanted := mini(int(order["choices"]), Settings.choice_values(s["choice"]).size())
	var tools := Order.choice_tools(s, order, int(order["choices"]))
	var unique := {}
	for id in tools:
		unique[id] = true
		_check(ResourceLoader.exists("res://oyunlar/tamirhane/gorseller/%s.svg" % id), "%s: rafta görseli olmayan alet: %s" % [label, id])
	_check(unique.size() == tools.size(), "%s %s: rafta aynı seçenek iki kez" % [label, s["choice"]])
	_check(Order.choice_tool(s, order) in tools, "%s %s: doğru alet rafta yok" % [label, s["choice"]])
	_check(tools.size() == wanted and wanted >= 2, "%s %s: rafta %d seçenek (%d bekleniyordu)" % [label, s["choice"], tools.size(), wanted])


# Her aletin uç noktası görselin içinde ve opak bir yerin yakınında
func _check_tools() -> void:
	var ids: Array[String] = []
	ids.append_array(Settings.TOOLS.keys())
	ids.append_array(Settings.STICKERS)
	for shape in Settings.SHAPES:
		ids.append("far_" + shape)
	for color in Settings.COLOR_ORDER:
		ids.append("sprey_" + color)
	for size in Settings.WHEELS:
		ids.append("lastik_" + size)
	for id in ids:
		var info := Settings.tool_info(id)
		var tip: Vector2 = info["tip"]
		_check(tip.x >= 0.0 and tip.x <= 1.0 and tip.y >= 0.0 and tip.y <= 1.0, "%s: uç noktası görselin dışında" % id)
		_check(float(info["width"]) > 0.0, "%s: genişlik yok" % id)
		var image := Settings.texture(id).get_image()
		var size := Vector2(image.get_size())
		var found := false
		var reach := size.x * 0.08
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var p := (tip * size + Vector2(dx, dy) * reach / 2.0).clamp(Vector2.ZERO, size - Vector2.ONE)
				if image.get_pixelv(Vector2i(p)).a > 0.5:
					found = true
		_check(found, "%s: uç noktasının çevresi boş" % id)


# Her araç: pano kaydı aynı kalıyor; çıkartma rozetinde ve pano fotoğrafında sığıyor
func _check_vehicles() -> void:
	var board := PhotoBoard.new()
	root.add_child(board)
	board.layout(Rect2(0, 0, 520, 200))
	var photo := board.photo_size()
	var margin := photo.x * 0.06
	var picture := Rect2(-photo / 2.0 + Vector2(margin, margin), Vector2(photo.x - margin * 2.0, photo.x * 0.88))
	for type in Settings.VEHICLE_ORDER:
		for color in Settings.COLOR_ORDER:
			var car := Vehicle.new()
			root.add_child(car)
			car.setup(type, 100.0, {"color": color, "animal": Settings.ANIMALS.pick_random()})
			car.stickers.append({"id": Settings.STICKERS[0], "at": Vector2(0.1, -0.3), "rot": 0.2})
			var data := car.to_dict()
			var copy := Vehicle.new()
			root.add_child(copy)
			copy.unit = 40.0
			copy.from_dict(data)
			_check(copy.to_dict() == data, "%s %s: pano kaydı geri okununca değişti" % [type, color])
			car.free()
			copy.free()
		# Albüm çıkartması: araç rozetin içinde
		var sticker := Sticker.new()
		root.add_child(sticker)
		sticker.setup("kedi", type, 150.0, true)
		var car_rect := _silhouette(type, sticker._vehicle.unit, sticker._vehicle.position)
		_check(_inside_circle(car_rect, Vector2.ZERO, 75.0), "%s: araç çıkartma rozetinden taşıyor (%s)" % [type, car_rect])
		_check(car_rect.size.x >= 150.0 * 0.5, "%s: çıkartmadaki araç çok küçük (%.0f)" % [type, car_rect.size.x])
		sticker.free()
		# Pano fotoğrafı: araç fotoğrafın içinde (yanlarda), zemini fotoğraf alanında
		var shot_rect := _silhouette(type, board.vehicle_unit(type), board.vehicle_offset())
		_check(shot_rect.position.x >= picture.position.x - 2.0 and shot_rect.end.x <= picture.end.x + 2.0, "%s: araç fotoğrafın yanlarından taşıyor" % type)
		_check(shot_rect.position.y >= picture.position.y - 2.0 and shot_rect.end.y <= picture.end.y + 2.0, "%s: araç fotoğrafın üstünden / altından taşıyor (%s / %s)" % [type, shot_rect, picture])
	board.free()


# Aracın görünen silueti (gövde, tamponlar, egzoz, stop, tekerler; üstü parts "height"); at: aracın zemininin ortası,
# lift: kriko (birim)
func _silhouette(type: String, unit: float, at: Vector2, lift: float = 0.0) -> Rect2:
	var parts := Vehicle.parts(type)
	var out := Rect2(Vector2(0.0, -float(parts["height"])), Vector2.ZERO)
	for poly: PackedVector2Array in parts["body"]:
		for p in poly:
			out = out.expand(p)
	for key in ["exhaust", "tail"]:
		out = out.merge(parts[key])
	for bumper: Rect2 in parts["bumpers"]:
		out = out.merge(bumper)
	for w: Dictionary in Settings.VEHICLES[type]["wheels"]:
		var r: float = Settings.WHEELS[w["size"]]
		out = out.merge(Rect2(float(w["x"]) - r, -r * 2.0, r * 2.0, r * 2.0))
	out = out.grow(0.02)              # dış çizgi
	out.position.y -= lift
	out.size.y += lift
	return Rect2(at + out.position * unit, out.size * unit)


# Aracın camları (ekranda; sürücü ve yolcular bunların içinde)
func _windows(type: String, unit: float, at: Vector2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for poly: PackedVector2Array in Vehicle.parts(type)["windows"]:
		var r := Rect2(poly[0], Vector2.ZERO)
		for p in poly:
			r = r.expand(p)
		out.append(Rect2(at + r.position * unit, r.size * unit))
	return out


func _inside_circle(rect: Rect2, center: Vector2, radius: float) -> bool:
	for p in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		if p.distance_to(center) > radius:
			return false
	return true


func _check_layout() -> void:
	for ratio in RATIOS:
		var screen := Vector2(DESIGN.x, DESIGN.x / ratio) if ratio < DESIGN.x / DESIGN.y else Vector2(DESIGN.y * ratio, DESIGN.y)
		var area := Rect2((screen - DESIGN) / 2.0, DESIGN)
		for notch in [0.0, NOTCH]:
			var name := "%.0fx%.0f%s" % [screen.x, screen.y, " çentikli" if notch > 0.0 else ""]
			_check_plan(name, screen, area, maxf(40.0, notch))


func _check_plan(name: String, screen: Vector2, area: Rect2, pad: float) -> void:
	var plan := Settings.layout(screen, area, pad, BACK)
	var inside := area.grow(1.0)
	var safe := Rect2(pad, 0.0, screen.x - pad * 2.0, screen.y)
	var unit: float = plan["unit"]
	var at: Vector2 = plan["vehicle_at"]
	# Araçlar: hepsinin kapladığı yer (duruşta) ve kriko kalkmışken (patlak lastikte yalnızca bir teker kalkar, tavan
	# yarısı kadar yükselir); camları
	var vehicles := Rect2()
	var lifted := Rect2()
	var windows: Array[Rect2] = []
	for type in Settings.VEHICLE_ORDER:
		var r := _silhouette(type, unit, at)
		vehicles = r if vehicles.size == Vector2.ZERO else vehicles.merge(r)
		lifted = lifted.merge(_silhouette(type, unit, at, Settings.JACK_LIFT * 0.5)) if lifted.size != Vector2.ZERO else _silhouette(type, unit, at, Settings.JACK_LIFT * 0.5)
		windows.append_array(_windows(type, unit, at))
	_check(inside.encloses(lifted), "%s: araç tasarım alanının dışında (%s)" % [name, lifted])
	var board: Rect2 = plan["board"]
	_check(not board.intersects(vehicles), "%s: araç askı panosuna değiyor (%s / %s)" % [name, board, vehicles])
	_check(lifted.position.y >= board.end.y - 8.0, "%s: kriko kalkınca araç askı panosuna giriyor" % name)
	_check(inside.encloses(board) and board.position.y >= BACK.end.y - 1.0, "%s: askı panosu yerinde değil (%s)" % [name, board])
	# Müşteri ve arıza balonu (iki arızalı kapsül; tamirhane.gd _bubble_anchor ve ariza_balonu.gd ile aynı hesap)
	var cs: float = plan["customer"]
	var feet: Vector2 = plan["customer_at"]
	var customer := Rect2(feet + Vector2(-0.42, -0.82) * cs, Vector2(0.84, 0.82) * cs)
	_check(inside.encloses(customer), "%s: müşteri tasarım alanının dışında (%s)" % [name, customer])
	var s := cs * 0.5
	var anchor := feet + Vector2(-cs * 0.2, -cs * 1.0)
	var half := Vector2(s * 0.88, s * 0.5) + Vector2.ONE * 6.0
	var bubble := Rect2(anchor + Vector2(s * 0.88, -s * 0.55) - half, half * 2.0)
	_check(inside.encloses(bubble), "%s: arıza balonu tasarım alanının dışında (%s)" % [name, bubble])
	_check(not bubble.intersects(BACK), "%s: arıza balonu geri düğmesine biniyor" % name)
	for w in windows:
		_check(not bubble.intersects(w), "%s: arıza balonu aracın camını örtüyor (%s / %s)" % [name, bubble, w])
	_check(customer.end.x <= vehicles.position.x + unit * 0.5, "%s: müşteri aracın önüne çok giriyor" % name)
	# Korna
	var hr: float = plan["horn_radius"]
	var horn := Rect2(plan["horn"] - Vector2(hr, hr), Vector2(hr, hr) * 2.0)
	_check(inside.encloses(horn), "%s: korna tasarım alanının dışında" % name)
	_check(not horn.intersects(vehicles.grow_individual(0, 0, 0, -unit * Settings.JACK_LIFT)), "%s: korna araca biniyor" % name)
	_check(hr * 2.0 >= MIN_TOUCH, "%s: korna küçük (%.0f px)" % [name, hr * 2.0])
	# Kapılar (arka_plan.gd ile aynı hesap)
	var floor_y: float = plan["floor_y"]
	var dh := clampf((floor_y - area.position.y) * 0.62, 260.0, 420.0)
	var dw := clampf(area.size.x * 0.17, 180.0, 240.0)
	var right_door := Rect2(area.end.x - dw * 0.65, floor_y - dh, dw, dh).grow(12.0)
	# Raf: 5 yuvayla (süsleme) güvenli alanda, albüm düğmesinin altında, korna / araçla çakışmıyor, dokunma alanı büyük
	var shelf := Shelf.new()
	root.add_child(shelf)
	shelf.layout(plan["tray_center"], plan["tray_radius"], plan["tray_height"])
	shelf.set_items(Settings.STICKERS, true)
	var r := shelf.radius
	var first := shelf.position + shelf.slot_local(0)
	var last := shelf.position + shelf.slot_local(Settings.STICKERS.size() - 1)
	var ring := r * 1.15                # yuvanın parlayan halkası
	var tray := Rect2(first - Vector2(ring, ring), Vector2(ring * 2.0, last.y - first.y + ring * 2.0))
	shelf.free()
	var album_at: Vector2 = plan["album_at"]
	var album_r: float = plan["album_radius"]
	var album_button := Rect2(album_at - Vector2.ONE * (album_r + 5.0), Vector2.ONE * (album_r + 5.0) * 2.0)
	_check(safe.encloses(tray), "%s: raf güvenli alanın dışında (%s)" % [name, tray])
	_check(tray.position.y >= album_button.end.y - 1.0, "%s: raf albüm düğmesinin altına girmiyor (%.0f)" % [name, tray.position.y])
	_check(tray.end.y <= screen.y, "%s: raf ekranın altından taşıyor" % name)
	_check(not tray.intersects(horn) and not tray.intersects(vehicles), "%s: raf kornaya / araca biniyor" % name)
	_check(r * 1.25 * 2.0 >= MIN_TOUCH, "%s: raf yuvası küçük (%.0f px)" % [name, r * 2.5])
	_check(album_r * 1.25 * 2.0 >= MIN_TOUCH, "%s: albüm düğmesi küçük" % name)
	# Gün yıldızları şeridi
	var stars := Stars.new()
	root.add_child(stars)
	stars.setup(Settings.DAYS.size())
	stars.set_served(0, Settings.DAY_CUSTOMERS)
	stars.layout(plan["stars_center"], plan["stars_width"])
	var banner := stars.banner_rect()
	banner.position += stars.position
	stars.free()
	_check(not banner.intersects(album_button) and not banner.intersects(BACK), "%s: gün yıldızları albüm / geri düğmesine biniyor (%s)" % [name, banner])
	_check(safe.encloses(album_button), "%s: albüm düğmesi güvenli alanın dışında" % name)
	_check(not banner.intersects(bubble), "%s: gün yıldızları arıza balonuna biniyor" % name)
	# Fotoğraf panosu
	var photos: Rect2 = plan["photos"]
	_check(photos.size.x > 0.0 and photos.size.y > 0.0 and inside.encloses(photos), "%s: fotoğraf panosu yerinde değil (%s)" % [name, photos])
	for item: Array in [["askı panosu", board], ["sağ kapı", right_door], ["raf", tray], ["gün yıldızları", banner], ["araç", vehicles], ["albüm düğmesi", album_button], ["korna", horn]]:
		_check(not photos.intersects(item[1]), "%s: fotoğraf panosu %s ile çakışıyor (%s / %s)" % [name, item[0], photos, item[1]])
	var pano := PhotoBoard.new()
	root.add_child(pano)
	pano.layout(photos)
	_check(pano.photo_size().x >= MIN_PHOTO, "%s: pano fotoğrafları küçük (%.0f px)" % [name, pano.photo_size().x])
	pano.free()
	# Albüm sayfası
	var album := Album.new()
	root.add_child(album)
	album.layout(screen, area, album_at, album_r)
	_check(area.encloses(album._panel.grow(14.0)), "%s: albüm tasarım alanının dışında (%s)" % [name, album._panel])
	album.free()
