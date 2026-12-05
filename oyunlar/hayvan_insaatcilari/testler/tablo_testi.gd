extends SceneTree
# Hayvan İnşaatçıları tablo testi (headless). Proje kökünden:
#   godot --headless --path . -s res://oyunlar/hayvan_insaatcilari/testler/tablo_testi.gd
# Denetler:
#   - ayarlar.gd problems() boş; her yapının ve kasaba işinin adımlarındaki aletler adımın türünde;
#   - 12 gün ve 20 sonsuz gün için yüzlerce sipariş: siparis.gd problems() boş, kapı arsanın boyunda, pencereler günün
#     sınırında; seçim adımlarında rafta doğru alet var, seçenekler farklı ve sayısı günle uyumlu (tuğla deseninde
#     desenin bütün renkleri); serbest adımlarda bütün seçenekler; kasaba işi olan günde iş siparişi de geçerli;
#   - her aletin, parçanın ve mobilyanın uç noktası görselin içinde ve opak bir yerde;
#   - her yapının ve kasaba işinin bitmiş hali: yuvaları dolu, harita kaydı (to_dict / from_dict) aynı kalıyor;
#   - 7 ekran oranında (çentikli ve çentiksiz): şantiyede en yüksek yapı (çatısıyla) ve çukuru tasarım alanında, vinç
#     kolunun altında; hayvan ve sipariş balonu tasarım alanında, yapıya binmiyor; vinç kulesi rafla yapı arasında; raf
#     güvenli alanda, geri düğmesinin altında, 5 yuvada da dokunma alanı büyük; haritada arsalar ve iş yerleri tasarım
#     alanında, dokunma alanları büyük, gün yıldızları geri düğmesine binmiyor; odada oda tasarım alanında, tamam
#     düğmesi ve raf güvenli alanda.

const Settings := preload("res://oyunlar/hayvan_insaatcilari/ayarlar.gd")
const Order := preload("res://oyunlar/hayvan_insaatcilari/siparis.gd")
const Building := preload("res://oyunlar/hayvan_insaatcilari/yapi.gd")
const Job := preload("res://oyunlar/hayvan_insaatcilari/is_yeri.gd")
const Shelf := preload("res://oyunlar/hayvan_insaatcilari/raf.gd")
const Stars := preload("res://oyunlar/hayvan_insaatcilari/yildizlar.gd")
const DESIGN := Vector2(1280, 720)
const RATIOS := [16.0 / 9.0, 18.0 / 9.0, 19.5 / 9.0, 20.0 / 9.0, 21.0 / 9.0, 4.0 / 3.0, 16.0 / 10.0]
const NOTCH := 96.0               # ekran testindeki çentik taklidinin en geniş yanı (EkranYardimcisi yatayda iki yana aynı verir)
const BACK := Rect2(36, 20, 100, 100)   # geri düğmesi (sahnedeki gibi)
const MIN_TOUCH := 120.0          # dokunma alanı en az bu kadar (çap)
const ORDERS_PER_DAY := 200

var _fails := 0


func _check(condition: bool, message: String) -> void:
	if not condition:
		_fails += 1
		printerr("HATA: " + message)


func _initialize() -> void:
	for problem in Settings.problems():
		_check(false, "ayarlar: " + problem)
	_check_steps()
	var orders := _check_orders()
	_check_tools()
	_check_finished()
	_check_layout()
	if _fails == 0:
		print("hayvan_insaatcilari tablo_testi: TAMAM (%d yapı, %d iş, %d gün, %d sipariş, %d ekran oranı)" % [
			Settings.BUILDINGS.size(), Settings.JOBS.size(), Settings.DAYS.size(), orders, RATIOS.size()])
	else:
		printerr("hayvan_insaatcilari tablo_testi: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


# Adımlardaki aletler adımın türünde (tek aletli adımda alet, seçimde her seçenek, serbestte her eşya)
func _check_steps() -> void:
	var all := {}
	all.merge(Settings.BUILDINGS)
	all.merge(Settings.JOBS)
	for name: String in all:
		for s: Dictionary in all[name]["steps"]:
			var ids: Array[String] = []
			if s.has("tool"):
				ids.append(s["tool"])
			elif s.has("free"):
				for v: String in Settings.FREE[s["free"]]:
					ids.append(s["prefix"] + v)
			elif s.has("choice"):
				for v in Settings.CHOICES[s["choice"]]:
					ids.append(s["prefix"] + str(v))
			for id in ids:
				var kind: int = Settings.tool_info(id)["kind"]
				_check(kind == s["kind"], "%s: %s aleti adımın türünde değil" % [name, id])


# Her gün ve sonsuz kasaba için siparişler ve raftaki seçenekler
func _check_orders() -> int:
	var count := 0
	var days: Array = Settings.DAYS.duplicate()
	var last := ""
	var last_job := ""
	for k in 20:
		var info := Settings.day_info(k, true, last, last_job)
		_check(info["animal"] != last and info["job"] != last_job, "sonsuz kasabada art arda aynısı geldi")
		last = info["animal"]
		last_job = info["job"]
		days.append(info)
	for d in days.size():
		var day: Dictionary = days[d]
		var label := "%d. gün" % (d + 1) if d < Settings.DAYS.size() else "sonsuz"
		_check(Settings.day_jobs(day) == (2 if day.get("job", "") != "" else 1), "%s: iş sayısı yanlış" % label)
		for k in ORDERS_PER_DAY:
			var order := Order.make(day["animal"], day)
			count += 1
			for problem in Order.problems(order):
				_check(false, "%s: %s" % [label, problem])
			_check(order["door"] == Settings.DOOR_SIZES[day["animal"]], "%s: kapı arsanın boyunda değil" % label)
			if order["building"] != "okul":
				_check(int(order["windows"]) <= int(day["windows"]), "%s: pencere günün sınırını geçti" % label)
			_check_choices(order, label)
			if day.get("job", "") != "":
				var job := Order.make_job(day["job"], day)
				count += 1
				for problem in Order.problems(job):
					_check(false, "%s: %s" % [label, problem])
				_check_choices(job, label)
	return count


func _check_choices(order: Dictionary, label: String) -> void:
	for s: Dictionary in Order.steps(order):
		if s.has("free"):
			var all := Order.choice_tools(s, order, 0)
			_check(all.size() == Settings.FREE[s["free"]].size(), "%s: serbest adımda bütün seçenekler yok" % label)
			continue
		if not s.has("choice"):
			continue
		var n := Settings.choice_count(order, s["choice"])
		var tools := Order.choice_tools(s, order, n)
		var right := Order.choice_tool(s, order, int(order.get("prefill", 0)))
		_check(right in tools, "%s: rafta doğru alet yok (%s)" % [label, right])
		var unique := {}
		for id in tools:
			unique[id] = true
		_check(unique.size() == tools.size(), "%s: rafta aynı seçenek iki kez" % label)
		if s["choice"] == "pattern":
			for color: String in order["pattern"]:
				_check(s["prefix"] + color in tools, "%s: rafta desenin rengi yok" % label)
			_check(tools.size() >= n, "%s: desende seçenek az" % label)
		else:
			_check(tools.size() == n, "%s: seçenek sayısı günle uyumsuz (%d / %d)" % [label, tools.size(), n])


# Bütün aletlerin uç noktası görselin içinde ve opak bir yerde
func _check_tools() -> void:
	var ids: Array[String] = []
	ids.append_array(Settings.TOOLS.keys())
	var all := {}
	all.merge(Settings.BUILDINGS)
	all.merge(Settings.JOBS)
	for name: String in all:
		for s: Dictionary in all[name]["steps"]:
			if s.has("choice"):
				for v in Settings.CHOICES[s["choice"]]:
					ids.append(s["prefix"] + str(v))
			elif s.has("free"):
				for v: String in Settings.FREE[s["free"]]:
					ids.append(s["prefix"] + v)
	for f in Settings.FURNITURE_ORDER:
		ids.append("mobilya_" + f)
	ids.erase("sayfa")
	var seen := {}
	for id in ids:
		if seen.has(id):
			continue
		seen[id] = true
		var info := Settings.tool_info(id)
		var tip: Vector2 = info["tip"]
		_check(tip.x >= 0.0 and tip.x <= 1.0 and tip.y >= 0.0 and tip.y <= 1.0, "%s: uç noktası görselin dışında" % id)
		var image := Settings.texture(id).get_image()
		var size := Vector2(image.get_size())
		var found := false
		var reach := maxf(size.x, size.y) * 0.06
		# Zemine oturan parçalarda (uç altta) uç ayakların arasında olabilir: alt şeridin genişliğince bakılır
		var wide := size.x * 0.45 if tip.y >= 0.9 else reach
		for dy in range(-2, 3):
			for dx in range(-8, 9):
				var p := (tip * size + Vector2(dx * wide / 8.0, dy * reach / 2.0)).clamp(Vector2.ZERO, size - Vector2.ONE)
				if image.get_pixelv(Vector2i(p)).a > 0.5:
					found = true
		_check(found, "%s: uç noktasının çevresi boş" % id)


# Her yapının ve kasaba işinin bitmiş hali: yuvaları dolu, harita kaydı aynı kalıyor
func _check_finished() -> void:
	var level: Dictionary = Settings.DAYS[-1]
	for name: String in Settings.BUILDINGS:
		var lot: String = Settings.BUILDING_ANIMALS[name][0]
		var order := Order.make(lot, level)
		var b := Building.new()
		root.add_child(b)
		b.show_finished(order)
		for part: String in b.slots:
			_check(not b.slots[part].has(""), "%s: bitmiş halde boş yuva (%s)" % [name, part])
		_check(b.free_nail() == -1, "%s: bitmiş halde çivi girmemiş" % name)
		var item := b.to_dict()
		var copy := Building.new()
		root.add_child(copy)
		copy.from_dict(item)
		_check(copy.to_dict() == item, "%s: harita kaydı değişti" % name)
		_check(copy.wall_top() == b.wall_top(), "%s: kayıttan yapının boyu değişti" % name)
		b.free()
		copy.free()
	for job: String in Settings.JOBS:
		var order := Order.make_job(job, level)
		var j := Job.new()
		root.add_child(j)
		j.show_finished(order)
		for part: String in j.slots:
			_check(not j.slots[part].has(""), "%s: bitmiş halde boş yuva (%s)" % [job, part])
		var item := j.to_dict()
		var copy := Job.new()
		root.add_child(copy)
		copy.from_dict(item)
		_check(copy.to_dict() == item, "%s: harita kaydı değişti" % job)
		j.free()
		copy.free()


func _check_layout() -> void:
	for ratio in RATIOS:
		var screen := Vector2(DESIGN.x, DESIGN.x / ratio) if ratio < DESIGN.x / DESIGN.y else Vector2(DESIGN.y * ratio, DESIGN.y)
		var area := Rect2((screen - DESIGN) / 2.0, DESIGN)
		for notch in [0.0, NOTCH]:
			var name := "%.0fx%.0f%s" % [screen.x, screen.y, " çentikli" if notch > 0.0 else ""]
			var pad := maxf(40.0, notch)
			_check_site(name, screen, area, pad)
			_check_map(name, screen, area, pad)
			_check_room(name, screen, area, pad)


# Şantiye: en yüksek yapı, hayvan, balon, vinç, raf
func _check_site(name: String, screen: Vector2, area: Rect2, pad: float) -> void:
	var plan := Settings.layout(screen, area, pad, BACK)
	var inside := area.grow(1.0)
	var safe := Rect2(pad, 0.0, screen.x - pad * 2.0, screen.y)
	var u: float = plan["building"] / 2.0
	var at: Vector2 = plan["building_at"]
	# En yüksek yapı: her yapı tipinin duvarı ve en yüksek çatısı (yan yana: çatının, vinç tahtasının ve çit / köprünün yarım
	# genişliği 1.25u; aşağıda çukur)
	var highest := 0.0
	for name_b: String in Settings.BUILDINGS:
		var b := Building.new()
		b.show_finished(Order.make(Settings.BUILDING_ANIMALS[name_b][0], Settings.DAYS[-1]))
		var top: float = b.wall_top() - (0.72 if name_b != "kus_evi" else 0.32)
		if name_b == "kutuk":
			top = Building.SLAB_TOP - Settings.LOG_RANGE.y * Building.LOG_H - 0.72
		highest = minf(highest, top)
		b.free()
	var building := Rect2(at + Vector2(-1.25, highest) * u, Vector2(2.5, -highest + Building.PIT_DEPTH) * u)
	_check(inside.encloses(building), "%s: yapı tasarım alanının dışında (%s)" % [name, building])
	var jib_bottom: float = plan["jib_y"] + 26.0
	_check(building.position.y >= jib_bottom, "%s: yapının çatısı vinç koluna giriyor (%.0f / %.0f)" % [name, building.position.y, jib_bottom])
	# Hayvan ve balon
	var a: float = plan["animal"]
	var feet: Vector2 = plan["animal_at"]
	var animal := Rect2(feet + Vector2(-0.42, -0.86) * a, Vector2(0.84, 0.86) * a)
	_check(inside.encloses(animal), "%s: hayvan tasarım alanının dışında" % name)
	var bubble_size := a * 0.55
	var bubble_center := feet + Vector2(a * 0.2, -a * 0.7) + Vector2(bubble_size * 0.5, -bubble_size * 0.55)
	var bubble := Rect2(bubble_center - Vector2.ONE * (bubble_size * 0.5 + 6.0), Vector2.ONE * (bubble_size + 12.0))
	_check(inside.encloses(bubble), "%s: sipariş balonu tasarım alanının dışında" % name)
	var body := Rect2(at + Vector2(-1.0, highest) * u, Vector2(2.0, -highest) * u)
	_check(not bubble.intersects(body), "%s: sipariş balonu yapıya biniyor" % name)
	_check(animal.end.x - a * 0.15 <= at.x - 1.0 * u, "%s: hayvan yapıya biniyor" % name)
	# Raf (5 yuvayla) ve vinç kulesi
	var shelf := Shelf.new()
	root.add_child(shelf)
	shelf.layout(plan["tray_center"], plan["tray_radius"], plan["tray_height"])
	var five: Array[String] = ["kepce", "mikser", "cekic", "panel", "direk"]
	shelf.set_items(five, true)
	var r := shelf.radius
	# Raf gelirken ölçeği 0'dan büyür: yerler ölçek 1'e göre hesaplanır (çerçevesiyle, parlama halkası hariç)
	var first := shelf.position + shelf.slot_local(0)
	var last := shelf.position + shelf.slot_local(4)
	var tray := Rect2(first - Vector2(r + 5.0, r + 5.0), Vector2((r + 5.0) * 2.0, last.y - first.y + (r + 5.0) * 2.0))
	shelf.free()
	_check(safe.encloses(tray), "%s: raf güvenli alanın dışında (%s)" % [name, tray])
	_check(tray.position.y >= BACK.end.y, "%s: raf geri düğmesinin altına girmiyor" % name)
	_check(tray.end.y <= screen.y, "%s: raf ekranın altından taşıyor" % name)
	_check(r * 1.25 * 2.0 >= MIN_TOUCH, "%s: raf yuvası küçük (%.0f px)" % [name, r * 2.5])
	var crane_x: float = plan["crane_x"]
	_check(crane_x - 22.0 >= at.x + 0.98 * u and crane_x + 22.0 <= tray.position.x, "%s: vinç kulesi yapıyla raf arasında değil" % name)


# Harita: arsalar, iş yerleri, gün yıldızları
func _check_map(name: String, screen: Vector2, area: Rect2, pad: float) -> void:
	var plan := Settings.map_layout(screen, area, pad, BACK)
	var inside := area.grow(1.0)
	var h: float = plan["house"]
	for lot: String in plan["lots"]:
		var base: Vector2 = plan["lots"][lot]
		var rect := Rect2(base - Vector2(h * 0.6, h * 1.05), Vector2(h * 1.2, h * 1.2))
		_check(inside.encloses(rect), "%s: %s arsası tasarım alanının dışında" % [name, lot])
		_check(rect.size.x >= MIN_TOUCH and rect.size.y >= MIN_TOUCH, "%s: arsanın dokunma alanı küçük" % name)
		_check(not rect.intersects(BACK), "%s: %s arsası geri düğmesine biniyor" % [name, lot])
	var jh: float = plan["job"]
	for job: String in plan["jobs"]:
		var base: Vector2 = plan["jobs"][job]
		var rect := Rect2(base - Vector2(jh * 0.75, jh * 1.3), Vector2(jh * 1.5, jh * 1.45))
		_check(inside.encloses(Rect2(rect.position.x, rect.position.y, rect.size.x, rect.size.y - jh * 0.15)), "%s: %s yeri tasarım alanının dışında" % [name, job])
		_check(rect.size.x >= MIN_TOUCH and rect.size.y >= MIN_TOUCH, "%s: iş yerinin dokunma alanı küçük" % name)
	var stars := Stars.new()
	root.add_child(stars)
	stars.setup(Settings.DAYS.size())
	stars.set_served(0, 2)
	stars.layout(plan["stars_center"], plan["stars_width"])
	var banner := stars.banner_rect()
	banner.position += stars.position
	stars.free()
	_check(not banner.intersects(BACK), "%s: gün yıldızları geri düğmesine biniyor" % name)
	_check(Rect2(pad, 0.0, screen.x - pad * 2.0, screen.y).encloses(banner), "%s: gün yıldızları güvenli alanın dışında" % name)
	var top_row: float = plan["rows"][0] - h * 1.05
	_check(banner.end.y <= top_row, "%s: gün yıldızları arka sıradaki evlere biniyor" % name)


# Oda: oda, tamam düğmesi, raf
func _check_room(name: String, screen: Vector2, area: Rect2, pad: float) -> void:
	var plan := Settings.room_layout(screen, area, pad, BACK)
	var safe := Rect2(pad, 0.0, screen.x - pad * 2.0, screen.y)
	var room: Rect2 = plan["room"]
	_check(area.grow(1.0).encloses(room), "%s: oda tasarım alanının dışında" % name)
	_check(room.position.y >= BACK.end.y, "%s: oda geri düğmesine biniyor" % name)
	var br: float = plan["button_radius"] + 5.0
	var button := Rect2(plan["button"] - Vector2(br, br), Vector2(br, br) * 2.0)
	_check(safe.encloses(button), "%s: tamam düğmesi güvenli alanın dışında" % name)
	_check(plan["button_radius"] * 1.15 * 2.0 >= MIN_TOUCH, "%s: tamam düğmesi küçük" % name)
	var shelf := Shelf.new()
	root.add_child(shelf)
	shelf.layout(plan["tray_center"], plan["tray_radius"], plan["tray_height"])
	var five: Array[String] = ["mobilya_yatak", "mobilya_masa", "mobilya_top", "mobilya_hali", "sayfa"]
	shelf.set_items(five, true)
	var r := shelf.radius + 5.0
	var top := shelf.position + shelf.slot_local(0)
	var tray := Rect2(top - Vector2(r, r), Vector2(r * 2.0, shelf.slot_local(4).y - shelf.slot_local(0).y + r * 2.0))
	shelf.free()
	_check(safe.encloses(tray), "%s: odanın rafı güvenli alanın dışında" % name)
	_check(not tray.intersects(button), "%s: odanın rafı tamam düğmesine biniyor" % name)
	_check(not tray.intersects(room), "%s: raf odaya biniyor" % name)
