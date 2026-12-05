extends SceneTree
# Hayvan Kuaförü tablo testi (headless). Proje kökünden:
#   godot --headless --path . -s res://oyunlar/hayvan_kuaforu/testler/tablo_testi.gd
# Denetler:
#   - ayarlar.gd problems() boş; her hizmetin adımlarında aletler tanımlı ve türleri adımla aynı, seçimlerin bütün
#     değerlerinin görseli var; randevunun ilk adımı koltuk, son adımı süsleme;
#   - her gün ve sonsuz kuaför için yüzlerce randevu: randevu.gd problems() boş, hizmetler günün tablosuyla aynı, seçenek
#     sayısı günden, düğüm / tırnak sayısı günün sınırında, bukle deseni günün desenlerinden; sonsuzda hizmet sayısı
#     aralıkta; seçim adımlarında rafta doğru alet var, seçenekler farklı, sayısı günle uyumlu, boyada saçın kendi rengi yok;
#   - her aletin, seçeneğin ve aksesuarın uç noktası görselin içinde ve opak bir yerde;
#   - her hayvan ve renkte saçın kaydı (sac.gd to_dict / from_dict, ConfigFile metninden geçerek) aynı kalıyor; bozuk
#     kayıt çizimi bozmuyor;
#   - 7 ekran oranında (çentikli ve çentiksiz): müşteri (koltuk kalkmışken, en uzun saçla) ve istek balonu tasarım
#     alanında; balon geri düğmesine, gün yıldızlarına ve saça binmiyor; saç gün yıldızlarına ve fotoğraf duvarına
#     binmiyor; ayna düğmesi tasarım alanında, büyük; raf (5 aksesuarla) güvenli alanda, albüm düğmesinin altında, ayna
#     düğmesine binmiyor, yuvaları büyük; albüm düğmesi güvenli alanda, büyük; gün yıldızları geri ve albüm düğmelerine
#     binmiyor; fotoğraf duvarı tasarım alanında, rafa / ayna düğmesine / yıldızlara / albüm düğmesine binmiyor,
#     portreler okunacak kadar büyük; albüm sayfası tasarım alanında.

const Settings := preload("res://oyunlar/hayvan_kuaforu/ayarlar.gd")
const Order := preload("res://oyunlar/hayvan_kuaforu/randevu.gd")
const Hair := preload("res://oyunlar/hayvan_kuaforu/sac.gd")
const Wall := preload("res://oyunlar/hayvan_kuaforu/duvar.gd")
const Album := preload("res://oyunlar/hayvan_kuaforu/album.gd")
const Stars := preload("res://oyunlar/hayvan_kuaforu/yildizlar.gd")
const Shelf := preload("res://oyunlar/hayvan_kuaforu/raf.gd")
const DESIGN := Vector2(1280, 720)
const RATIOS := [16.0 / 9.0, 18.0 / 9.0, 19.5 / 9.0, 20.0 / 9.0, 21.0 / 9.0, 4.0 / 3.0, 16.0 / 10.0]
const NOTCH := 96.0               # ekran testindeki çentik taklidinin en geniş yanı (EkranYardimcisi yatayda iki yana aynı verir)
const BACK := Rect2(36, 20, 100, 100)   # geri düğmesi (sahnedeki gibi)
const MIN_TOUCH := 120.0          # dokunma alanı en az bu kadar (çap)
const MIN_PORTRAIT := 34.0        # duvardaki çerçevenin iç yarıçapı en az bu kadar
const CANVAS := 256.0             # müşteri tuvali (musteri.gd)
const FEET := Vector2(128, 246)
const ORDERS_PER_DAY := 300

var _fails := 0


func _check(condition: bool, message: String) -> void:
	if not condition:
		_fails += 1
		printerr("HATA: " + message)


func _initialize() -> void:
	for problem in Settings.problems():
		_check(false, "ayarlar: " + problem)
	_check_services()
	var orders := _check_orders()
	_check_tools()
	_check_hair_saves()
	_check_layout()
	if _fails == 0:
		print("hayvan_kuaforu tablo_testi: TAMAM (%d hayvan, %d hizmet, %d gün, %d randevu, %d ekran oranı)" % [
			Settings.ANIMALS.size(), Settings.SERVICE_ORDER.size(), Settings.DAYS.size(), orders, RATIOS.size()])
	else:
		printerr("hayvan_kuaforu tablo_testi: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


# Her hizmetin adımları: aletin türü adımla aynı, seçimin bütün değerlerinin görseli var; koltukla başlar, süslemeyle biter
func _check_services() -> void:
	for name in Settings.SERVICE_ORDER:
		var order := Order.make("kedi", [name])
		var steps := Order.steps(order)
		_check(steps[0]["target"] == "chair", "%s: ilk adım koltuk değil" % name)
		_check(steps[-1]["kind"] == Settings.Kind.STICK, "%s: son adım süsleme değil" % name)
		_check(steps.size() == Settings.SERVICES[name]["steps"].size() + 2, "%s: adım sayısı yanlış" % name)
		for s: Dictionary in steps:
			if s.has("choice"):
				for value in Settings.choice_values(s["choice"]):
					var id: String = s["prefix"] + value
					_check(Settings.tool_info(id)["kind"] == s["kind"], "%s: %s seçeneğinin türü adımla uyuşmuyor" % [name, id])
					_check(ResourceLoader.exists("res://oyunlar/hayvan_kuaforu/gorseller/%s.svg" % id), "%s: görseli yok: %s" % [name, id])
			elif String(s.get("tool", "")) != "":
				_check(Settings.tool_info(s["tool"])["kind"] == s["kind"], "%s: %s aleti adımın türüyle uyuşmuyor" % [name, s["tool"]])


# Her gün ve sonsuz kuaför için randevular ve raftaki seçenekler
func _check_orders() -> int:
	var count := 0
	var days: Array = Settings.DAYS.duplicate()
	for k in 20:
		days.append(Settings.day_info(k, true))
	_check(Settings.DAY_CUSTOMERS < Settings.ANIMALS.size(), "günde hayvan sayısından çok müşteri var")
	for d in days.size():
		var day: Dictionary = days[d]
		var endless: bool = day.get("endless", false)
		var label := "%d. gün" % (d + 1) if not endless else "sonsuz"
		for k in ORDERS_PER_DAY:
			var index := k % Settings.DAY_CUSTOMERS
			var services := Order.visit(day, index)
			if endless:
				_check(services.size() >= Settings.ENDLESS_SERVICES.x and services.size() <= Settings.ENDLESS_SERVICES.y, "%s: hizmet sayısı aralığın dışında" % label)
			else:
				_check(services == day["visits"][index], "%s: hizmetler günün tablosundan farklı" % label)
			var order := Order.make(Settings.ANIMALS.pick_random(), services, day)
			count += 1
			var problems := Order.problems(order)
			if not problems.is_empty():
				_check(false, "%s %s: %s" % [label, services, ", ".join(problems)])
				continue
			_check(int(order["choices"]) == int(day["choices"]), "%s: seçenek sayısı günden değil" % label)
			if "dugum" in services:
				_check(order["knots"].size() <= int(day["knots"]), "%s: düğüm sayısı günün sınırını aşıyor" % label)
			if "tirnak" in services:
				_check(int(order["nails"]) <= int(day["nails"]), "%s: tırnak sayısı günün sınırını aşıyor" % label)
			if "bukle" in services:
				_check(order["pattern"] in day["patterns"], "%s: bukle deseni günün desenlerinden değil" % label)
			for s: Dictionary in Order.steps(order):
				if s.has("choice"):
					_check_choice(label, s, order)
	return count


func _check_choice(label: String, s: Dictionary, order: Dictionary) -> void:
	var values := Settings.choice_values(s["choice"]).size() - (1 if s["choice"] == "dye" else 0)
	var wanted := mini(int(order["choices"]), values)
	var tools := Order.choice_tools(s, order, int(order["choices"]))
	var unique := {}
	for id in tools:
		unique[id] = true
		_check(ResourceLoader.exists("res://oyunlar/hayvan_kuaforu/gorseller/%s.svg" % id), "%s: rafta görseli olmayan alet: %s" % [label, id])
	_check(unique.size() == tools.size(), "%s %s: rafta aynı seçenek iki kez" % [label, s["choice"]])
	_check(Order.choice_tool(s, order) in tools, "%s %s: doğru alet rafta yok" % [label, s["choice"]])
	_check(tools.size() == wanted and wanted >= 2, "%s %s: rafta %d seçenek (%d bekleniyordu)" % [label, s["choice"], tools.size(), wanted])
	if s["choice"] == "dye":
		_check(not (String(s["prefix"]) + String(order["color"])) in tools, "%s: boyada saçın kendi rengi seçenek" % label)


# Her aletin uç noktası görselin içinde ve opak bir yerin yakınında
func _check_tools() -> void:
	var ids: Array[String] = []
	ids.append_array(Settings.TOOLS.keys())
	ids.append_array(Settings.ACCESSORY_ORDER)
	for name in Settings.SERVICE_ORDER:
		for s: Dictionary in Settings.SERVICES[name]["steps"]:
			if s.has("choice"):
				for value in Settings.choice_values(s["choice"]):
					if not (String(s["prefix"]) + value) in ids:
						ids.append(String(s["prefix"]) + value)
	for id in ids:
		var info := Settings.tool_info(id)
		var tip: Vector2 = info["tip"]
		_check(tip.x >= 0.0 and tip.x <= 1.0 and tip.y >= 0.0 and tip.y <= 1.0, "%s: uç noktası görselin dışında" % id)
		_check(float(info["width"]) > 0.0, "%s: genişlik yok" % id)
		var texture := Settings.texture(id)
		if texture == null:
			_check(false, "%s: görseli yok" % id)
			continue
		var image := texture.get_image()
		var size := Vector2(image.get_size())
		var found := false
		var reach := size.x * 0.08
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var p := (tip * size + Vector2(dx, dy) * reach / 2.0).clamp(Vector2.ZERO, size - Vector2.ONE)
				if image.get_pixelv(Vector2i(p)).a > 0.5:
					found = true
		_check(found, "%s: uç noktasının çevresi boş" % id)


# Saçın kaydı: her hayvan ve renkte bitmiş saç (kesik, bukleli, tokalı, aksesuarlı) ConfigFile metninden geçip aynı kalır
func _check_hair_saves() -> void:
	for animal in Settings.ANIMALS:
		for color in Settings.COLOR_ORDER:
			var order := Order.make(animal, ["kesim", "fon", "bukle", "toka"], Settings.day_info(0, true))
			var goal := Order.goal_hair(order)
			goal["color"] = color
			var hair := Hair.new()
			hair.setup(animal, goal)
			hair.add_accessory("aksesuar_tac", hair.center + Vector2(0, -hair.radius))
			var saved := hair.to_dict()
			var config := ConfigFile.new()
			config.set_value("duvar", "portreler", [saved])
			var text := config.encode_to_text()
			var back := ConfigFile.new()
			_check(back.parse(text) == OK, "%s %s: kayıt metni okunamadı" % [animal, color])
			var loaded: Array = back.get_value("duvar", "portreler", [])
			var again := Hair.new()
			again.from_dict(loaded[0] if not loaded.is_empty() else {})
			_check(str(again.to_dict()) == str(saved), "%s %s: saçın kaydı aynı kalmadı\n  %s\n  %s" % [animal, color, saved, again.to_dict()])
			hair.free()
			again.free()
	# Bozuk kayıt: bilinmeyen hayvan / renk / toka, yanlış sayıda boy, bozuk aksesuar çizimi bozmaz
	var broken := Hair.new()
	broken.from_dict({"animal": "ejderha", "color": "yesil", "clip": "tac", "lengths": [1, 2], "curls": [99, -1, "x"],
		"accessories": [{"id": "yok"}, 5, {"id": "aksesuar_tac", "at": "burada"}]})
	_check(broken.animal_id == "kedi" and broken.clip == "" and broken.accessories.is_empty(), "bozuk saç kaydı temizlenmedi")
	broken.free()


func _check_layout() -> void:
	for ratio in RATIOS:
		var screen := Vector2(DESIGN.x, DESIGN.x / ratio) if ratio < DESIGN.x / DESIGN.y else Vector2(DESIGN.y * ratio, DESIGN.y)
		var area := Rect2((screen - DESIGN) / 2.0, DESIGN)
		for notch in [0.0, NOTCH]:
			var name := "%.0fx%.0f%s" % [screen.x, screen.y, " çentikli" if notch > 0.0 else ""]
			_check_plan(name, screen, area, maxf(40.0, notch))


# Müşterinin en uzun saçının kapladığı yer (ekranda; koltuk kalkmış, kafa dik): her hayvanda uzun ve ıslak saç
func _hair_rect(feet: Vector2, size: float) -> Rect2:
	var s := size / CANVAS
	var out := Rect2()
	for animal in Settings.ANIMALS:
		var hair := Hair.new()
		hair.animate = false
		hair.setup(animal, {"color": "kahve", "reach": Settings.LONG})
		for st in hair.strands:
			st["damp"] = 1.0
		for i in hair.strands.size():
			for p in hair.points(i):
				var g := feet + (p - FEET) * s
				var r := Rect2(g - Vector2.ONE * Hair.WIDTH * s / 2.0, Vector2.ONE * Hair.WIDTH * s)
				out = r if out.size == Vector2.ZERO else out.merge(r)
		hair.free()
	return out


func _check_plan(name: String, screen: Vector2, area: Rect2, pad: float) -> void:
	var plan := Settings.layout(screen, area, pad, BACK)
	var inside := area.grow(1.0)
	var safe := Rect2(pad, 0.0, screen.x - pad * 2.0, screen.y)
	var cs: float = plan["customer"]
	var feet := Vector2(plan["chair_x"], plan["seat_y"])        # koltuk kalkmış
	var low := feet + Vector2(0.0, plan["chair_lift"])           # koltuk aşağıda
	var body := Rect2(low + Vector2(-0.42, -1.0) * cs, Vector2(0.84, 1.0) * cs)
	_check(inside.encloses(body), "%s: müşteri tasarım alanının dışında (%s)" % [name, body])
	var hair := _hair_rect(feet, cs)
	_check(inside.encloses(hair), "%s: saç tasarım alanının dışında (%s)" % [name, hair])
	# İstek balonu (hayvan_kuaforu.gd _bubble_anchor ve istek_balonu.gd body_rect ile aynı hesap; her hayvanın kafasına
	# göre, koltuk kalkmışken)
	var bs := cs * 0.5
	var bubble := Rect2()
	for animal in Settings.ANIMALS:
		var center: Vector2 = Settings.hair_info(animal)["center"]
		var anchor := feet + (center - FEET) * cs / CANVAS + Vector2(-cs * 0.62, cs * 0.01)
		var b := Rect2(anchor + Vector2(-bs - bs * 0.18, -bs * 1.32 * 0.72), Vector2(bs, bs * 1.32)).grow(6.0)
		bubble = b if bubble.size == Vector2.ZERO else bubble.merge(b)
	_check(inside.encloses(bubble), "%s: istek balonu tasarım alanının dışında (%s)" % [name, bubble])
	_check(not bubble.intersects(BACK), "%s: istek balonu geri düğmesine biniyor" % name)
	_check(bubble.end.x <= hair.position.x + cs * 0.06, "%s: istek balonu saça biniyor (%.0f / %.0f)" % [name, bubble.end.x, hair.position.x])
	# Ayna düğmesi
	var mr: float = plan["mirror_radius"]
	var mirror := Rect2(plan["mirror"] - Vector2(mr, mr), Vector2(mr, mr) * 2.0).grow(10.0)
	_check(inside.encloses(mirror), "%s: ayna düğmesi tasarım alanının dışında" % name)
	_check(mr * 1.3 * 2.0 >= MIN_TOUCH, "%s: ayna düğmesi küçük" % name)
	# Raf: 5 yuvayla (süsleme) güvenli alanda, albüm düğmesinin altında, ayna düğmesine binmiyor, yuvaları büyük
	var shelf := Shelf.new()
	root.add_child(shelf)
	shelf.layout(plan["tray_center"], plan["tray_radius"], plan["tray_height"])
	var ids: Array[String] = []
	ids.assign(Settings.ACCESSORY_ORDER)
	shelf.set_items(ids, true)
	var r := shelf.radius
	var first := shelf.position + shelf.slot_local(0)
	var last := shelf.position + shelf.slot_local(ids.size() - 1)
	var ring := r * 1.15
	var tray := Rect2(first - Vector2(ring, ring), Vector2(ring * 2.0, last.y - first.y + ring * 2.0))
	shelf.free()
	var album_at: Vector2 = plan["album_at"]
	var album_r: float = plan["album_radius"]
	var album_button := Rect2(album_at - Vector2.ONE * (album_r + 5.0), Vector2.ONE * (album_r + 5.0) * 2.0)
	_check(safe.encloses(tray), "%s: raf güvenli alanın dışında (%s)" % [name, tray])
	_check(tray.position.y >= album_button.end.y - 1.0, "%s: raf albüm düğmesinin altına girmiyor (%.0f)" % [name, tray.position.y])
	_check(tray.end.y <= screen.y, "%s: raf ekranın altından taşıyor" % name)
	_check(not tray.intersects(mirror) and not tray.intersects(hair), "%s: raf ayna düğmesine / saça biniyor" % name)
	_check(r * 1.25 * 2.0 >= MIN_TOUCH, "%s: raf yuvası küçük (%.0f px)" % [name, r * 2.5])
	_check(album_r * 1.25 * 2.0 >= MIN_TOUCH, "%s: albüm düğmesi küçük" % name)
	_check(safe.encloses(album_button), "%s: albüm düğmesi güvenli alanın dışında" % name)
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
	_check(not banner.intersects(bubble), "%s: gün yıldızları istek balonuna biniyor (%s / %s)" % [name, banner, bubble])
	_check(hair.position.y >= banner.end.y - 4.0, "%s: saç gün yıldızlarına biniyor (%.0f / %.0f)" % [name, hair.position.y, banner.end.y])
	# Fotoğraf duvarı
	var wall_rect: Rect2 = plan["wall"]
	_check(wall_rect.size.x > 0.0 and wall_rect.size.y > 0.0 and inside.encloses(wall_rect), "%s: fotoğraf duvarı yerinde değil (%s)" % [name, wall_rect])
	for item: Array in [["raf", tray], ["ayna düğmesi", mirror], ["gün yıldızları", banner], ["albüm düğmesi", album_button], ["saç", hair], ["geri düğmesi", BACK]]:
		_check(not wall_rect.intersects(item[1]), "%s: fotoğraf duvarı %s ile çakışıyor (%s / %s)" % [name, item[0], wall_rect, item[1]])
	var wall := Wall.new()
	root.add_child(wall)
	wall.layout(wall_rect)
	_check(wall.visible and wall.frame_radius() >= MIN_PORTRAIT, "%s: duvardaki portreler küçük (%.0f px)" % [name, wall.frame_radius()])
	wall.free()
	# Albüm sayfası
	var album := Album.new()
	root.add_child(album)
	album.layout(screen, area, album_at, album_r)
	_check(area.encloses(album._panel.grow(14.0)), "%s: albüm tasarım alanının dışında (%s)" % [name, album._panel])
	album.free()
