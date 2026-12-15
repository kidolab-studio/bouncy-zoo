extends SceneTree
# Hayvan Pastanesi tablo testi (headless). Proje kökünden:
#   godot --headless --path . -s res://oyunlar/hayvan_pastanesi/testler/tablo_testi.gd
# Denetler:
#   - ayarlar.gd problems() boş; her ürünün (kolay ve normal) adımları tanımlı aletlerle, son adım süsleme;
#   - her gün ve sonsuz pastane için yüzlerce sipariş: siparis.gd problems() boş, mum ve pankek günün sınırında, kolay
#     yalnızca kolay günlerde; seçim adımlarında rafta doğru alet var, seçenekler farklı ve sayısı günle uyumlu; tart
#     deseninde rafta desenin bütün meyveleri;
#   - her aletin uç noktası görselin içinde ve opak bir yerde;
#   - her ürünün bitmiş hali çizilebilir, ortası ürünün üstünde sayılır, vitrin kaydı (to_dict / from_dict) aynı kalır;
#   - 7 ekran oranında (çentikli ve çentiksiz): ürün (en büyük haliyle), müşteri, sipariş balonu, fırın, vitrin ve zil
#     tasarım alanında, birbirine binmiyor; raf güvenli alanda, geri düğmesinin altında, zil / fırın / ürünle
#     çakışmıyor, 5 yuvada da dokunma alanı büyük; gün yıldızları şeridi geri ve albüm düğmelerine binmiyor; albüm
#     sayfası tasarım alanında.

const Settings := preload("res://oyunlar/hayvan_pastanesi/ayarlar.gd")
const Order := preload("res://oyunlar/hayvan_pastanesi/siparis.gd")
const Pastry := preload("res://oyunlar/hayvan_pastanesi/urun.gd")
const Album := preload("res://oyunlar/hayvan_pastanesi/album.gd")
const Stars := preload("res://oyunlar/hayvan_pastanesi/yildizlar.gd")
const Shelf := preload("res://oyunlar/hayvan_pastanesi/raf.gd")
const DESIGN := Vector2(1280, 720)
const RATIOS := [16.0 / 9.0, 18.0 / 9.0, 19.5 / 9.0, 20.0 / 9.0, 21.0 / 9.0, 4.0 / 3.0, 16.0 / 10.0]
const NOTCH := 96.0               # ekran testindeki çentik taklidinin en geniş yanı (EkranYardimcisi yatayda iki yana aynı verir)
const BACK := Rect2(36, 20, 100, 100)   # geri düğmesi (sahnedeki gibi)
const MIN_TOUCH := 120.0          # dokunma alanı en az bu kadar (çap)
const ORDERS_PER_DAY := 300

var _fails := 0


func _check(condition: bool, message: String) -> void:
	if not condition:
		_fails += 1
		printerr("HATA: " + message)


func _initialize() -> void:
	for problem in Settings.problems():
		_check(false, "ayarlar: " + problem)
	_check_products()
	var orders := _check_orders()
	_check_tools()
	_check_pastries()
	_check_layout()
	if _fails == 0:
		print("hayvan_pastanesi tablo_testi: TAMAM (%d ürün, %d gün, %d sipariş, %d ekran oranı)" % [
			Settings.PRODUCT_ORDER.size(), Settings.DAYS.size(), orders, RATIOS.size()])
	else:
		printerr("hayvan_pastanesi tablo_testi: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


# Her ürünün adımları (kolay ve normal): aletler tanımlı, son adım süsleme
func _check_products() -> void:
	for name in Settings.PRODUCT_ORDER:
		for easy in [false, true]:
			var order := Order.make(name, "kedi", {"easy": easy})
			var steps := Order.steps(order)
			_check(not steps.is_empty() and steps[-1]["kind"] == Settings.Kind.DECORATE, "%s: son adım süsleme değil" % name)
			if easy and Settings.PRODUCTS[name].has("easy"):
				_check(steps.size() == Settings.PRODUCTS[name]["steps"].size() - int(Settings.PRODUCTS[name]["easy"]["skip"]), "%s: kolayda adım atlanmadı" % name)
			for s: Dictionary in steps:
				var ids: Array = []
				if s.has("tool"):
					ids.append(s["tool"])
				ids.append_array(s.get("tools", []))
				for id: String in ids:
					_check(Settings.tool_info(id)["kind"] == s["kind"] or s["kind"] == Settings.Kind.FLIP, "%s: %s aleti adımın türüyle uyuşmuyor" % [name, id])


# Her gün ve sonsuz pastane için siparişler ve raftaki seçenekler
func _check_orders() -> int:
	var count := 0
	var days: Array = Settings.DAYS.duplicate()
	for k in 20:
		days.append(Settings.day_info(k, true))
	for d in days.size():
		var day: Dictionary = days[d]
		var label := "%d. gün" % (d + 1) if d < Settings.DAYS.size() else "sonsuz"
		_check(Settings.DAY_CUSTOMERS <= Settings.ANIMALS.size(), "günde hayvan sayısından çok müşteri var")
		for k in ORDERS_PER_DAY:
			var product: String = day["products"][k % day["products"].size()]
			var order := Order.make(product, Settings.ANIMALS.pick_random(), day)
			count += 1
			var problems := Order.problems(order)
			if not problems.is_empty():
				_check(false, "%s %s siparişi: %s" % [label, product, ", ".join(problems)])
				continue
			_check(int(order["candles"]) <= int(day["candles"]) and int(order["stack"]) <= int(day["stack"]), "%s: mum / pankek günün sınırını geçti" % label)
			_check(not order["easy"] or day.get("easy", false), "%s: kolay olmayan günde kolay sipariş" % label)
			if day.get("pattern", "mixed") == "AB":
				_check(int(order["prefill"]) == 2, "%s: AB gününde başka desen" % label)
			for s: Dictionary in Order.steps(order):
				if s.has("choice") or s.get("pattern", false):
					_check_choice(label, product, s, order, day)
	return count


func _check_choice(label: String, product: String, s: Dictionary, order: Dictionary, day: Dictionary) -> void:
	var pattern: bool = s.get("pattern", false)
	var wanted := mini(int(day["choices"]), Settings.FRUITS.size()) if pattern else Settings.choice_count(day, s["choice"])
	var tools := Order.choice_tools(s, order, wanted)
	var unique := {}
	for id in tools:
		unique[id] = true
		_check(ResourceLoader.exists("res://oyunlar/hayvan_pastanesi/gorseller/%s.svg" % id), "%s: rafta görseli olmayan alet: %s" % [label, id])
	_check(unique.size() == tools.size(), "%s %s: rafta aynı seçenek iki kez" % [label, product])
	if pattern:
		for k in Settings.TART_SLOTS:
			_check(Order.choice_tool(s, order, k) in tools, "%s tart: desenin meyvesi rafta yok" % label)
		_check(tools.size() >= wanted, "%s tart: rafta az meyve" % label)
	else:
		_check(Order.choice_tool(s, order) in tools, "%s %s: doğru alet rafta yok" % [label, product])
		_check(tools.size() == wanted and wanted >= 2, "%s %s: rafta %d seçenek (%d bekleniyordu)" % [label, product, tools.size(), wanted])


# Her aletin uç noktası görselin içinde ve opak bir yerin yakınında
func _check_tools() -> void:
	var ids: Array[String] = []
	ids.append_array(Settings.TOOLS.keys())
	for shape in Settings.SHAPES:
		ids.append("kalip_" + shape)
	for color in Settings.COLOR_ORDER:
		ids.append_array(["sir_" + color, "krema_" + color, "sir_kase_" + color])
	for count: int in Settings.CHOICES["layers"]:
		ids.append("kat_%d" % count)
	for fruit in Settings.FRUITS:
		ids.append("meyve_" + fruit)
	for id in ids:
		var info := Settings.tool_info(id)
		var tip: Vector2 = info["tip"]
		_check(tip.x >= 0.0 and tip.x <= 1.0 and tip.y >= 0.0 and tip.y <= 1.0, "%s: uç noktası görselin dışında" % id)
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


# Her ürünün bitmiş hali: ortası ürünün üstünde, vitrin kaydı aynı kalıyor
func _check_pastries() -> void:
	for name in Settings.PRODUCT_ORDER:
		var pastry := Pastry.new()
		root.add_child(pastry)
		pastry.setup(260.0)
		var order := Order.make(name, "kedi")
		pastry.show_finished(order)
		_check(pastry.contains(pastry.global_position), "%s: ortası ürünün üstünde sayılmıyor" % name)
		var data := pastry.to_dict()
		var copy := Pastry.new()
		root.add_child(copy)
		copy.setup(100.0)
		copy.from_dict(data)
		_check(copy.to_dict() == data, "%s: vitrin kaydı geri okununca değişti" % name)
		var inside := pastry.inside_point(pastry.global_position + Vector2(500, 500))
		_check(pastry.contains(pastry.to_global(inside * 130.0), 1.0), "%s: süs ürünün içine çekilmiyor" % name)
		pastry.free()
		copy.free()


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
	# Ürün en büyük haliyle: tartın kenarı yanlarda 1.2u, pastanın mumları üstte 1.05u
	var u: float = plan["product"] / 2.0
	var at: Vector2 = plan["product_at"]
	var product := Rect2(at - Vector2(1.2, 1.05) * u, Vector2(2.4, 1.95) * u)
	_check(inside.encloses(product), "%s: ürün tasarım alanının dışında (%s)" % [name, product])
	# Müşteri ve sipariş balonu
	var cs: float = plan["customer"]
	var feet: Vector2 = plan["customer_at"]
	var customer := Rect2(feet + Vector2(-0.42, -0.82) * cs, Vector2(0.84, 0.82) * cs)
	_check(inside.encloses(customer), "%s: müşteri tasarım alanının dışında (%s)" % [name, customer])
	var bubble_size := cs * 0.5
	var bubble_center := feet + Vector2(cs * 0.2, -cs * 0.66) + Vector2(bubble_size * 0.5, -bubble_size * 0.55)
	var bubble := Rect2(bubble_center - Vector2.ONE * (bubble_size * 0.5 + 6.0), Vector2.ONE * (bubble_size + 12.0))
	_check(inside.encloses(bubble), "%s: sipariş balonu tasarım alanının dışında" % name)
	# Fırın, vitrin, zil
	var oven: Rect2 = plan["oven"]
	var vitrin: Rect2 = plan["vitrin"]
	var awning := Rect2(vitrin.position - Vector2(14, 30), vitrin.size + Vector2(28, 38))
	var bell_r: float = plan["bell_radius"] * 1.25
	var bell := Rect2(plan["bell"] - Vector2(bell_r, bell_r), Vector2(bell_r, bell_r) * 2.0)
	for item: Array in [["fırın", oven], ["vitrin", awning], ["zil", bell]]:
		_check(inside.encloses(item[1]), "%s: %s tasarım alanının dışında (%s)" % [name, item[0], item[1]])
	_check(not awning.intersects(oven), "%s: vitrin fırına biniyor" % name)
	_check(not awning.intersects(bubble), "%s: vitrin sipariş balonunun arkasında kalıyor" % name)
	_check(not bell.intersects(Rect2(at - Vector2(1.2, 0.0) * u, Vector2(2.4, 0.9) * u)), "%s: zil ürüne biniyor" % name)
	# Raf: 5 yuvayla (süsleme) güvenli alanda, geri düğmesinin altında, zil / fırınla çakışmıyor, dokunma alanı büyük
	var shelf := Shelf.new()
	root.add_child(shelf)
	shelf.layout(plan["tray_center"], plan["tray_radius"], plan["tray_height"])
	shelf.set_items(Settings.DECORATIONS, true)
	var r := shelf.radius
	var first := shelf.slot_position(0)
	var last := shelf.slot_position(Settings.DECORATIONS.size() - 1)
	var tray := Rect2(first - Vector2(r + 16.0, r + 16.0), Vector2((r + 16.0) * 2.0, last.y - first.y + (r + 16.0) * 2.0))
	shelf.free()
	_check(safe.encloses(tray), "%s: raf güvenli alanın dışında (%s)" % [name, tray])
	_check(tray.position.y >= BACK.end.y, "%s: raf geri düğmesinin altına girmiyor (%.0f)" % [name, tray.position.y])
	_check(tray.end.y <= screen.y, "%s: raf ekranın altından taşıyor" % name)
	_check(not tray.intersects(bell) and not tray.intersects(oven) and not tray.intersects(product), "%s: raf zile / fırına / ürüne biniyor" % name)
	_check(r * 1.25 * 2.0 >= MIN_TOUCH, "%s: raf yuvası küçük (%.0f px)" % [name, r * 2.5])
	# Gün yıldızları şeridi, albüm düğmesi ve albüm sayfası
	var stars := Stars.new()
	root.add_child(stars)
	stars.setup(Settings.DAYS.size())
	stars.set_served(0, Settings.DAY_CUSTOMERS)
	stars.layout(plan["stars_center"], plan["stars_width"])
	var banner := stars.banner_rect()
	banner.position += stars.position
	stars.free()
	var album_at: Vector2 = plan["album_at"]
	var album_r: float = plan["album_radius"]
	var album_button := Rect2(album_at - Vector2(album_r, album_r) * 1.1, Vector2(album_r, album_r) * 2.2)
	_check(not banner.intersects(album_button) and not banner.intersects(BACK), "%s: gün yıldızları albüm / geri düğmesine biniyor (%s)" % [name, banner])
	_check(safe.encloses(album_button), "%s: albüm düğmesi güvenli alanın dışında" % name)
	_check(banner.end.y < bubble.position.y + bubble_size * 0.3, "%s: gün yıldızları sipariş balonunu örtüyor" % name)
	var album := Album.new()
	root.add_child(album)
	album.layout(screen, area, album_at, album_r)
	_check(area.encloses(album._panel.grow(14.0)), "%s: albüm tasarım alanının dışında (%s)" % [name, album._panel])
	album.free()
