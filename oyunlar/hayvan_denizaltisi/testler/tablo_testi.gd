extends SceneTree
# Hayvan Denizaltısı tablo testi (headless). Proje kökünden:
#   godot --headless --path . -s res://oyunlar/hayvan_denizaltisi/testler/tablo_testi.gd
# Denetler:
#   - ayarlar.gd problems() boş; görevlerin canlıları, aletleri, görselleri, hatıraları; albüm canlılarının ve deniz dibi
#     temalarının görselleri;
#   - 12 gün ve sonsuz dalış için yüzlerce gün: her dalışın gorev.gd problems() boş, görevler günün tablosundan, yeni
#     görev günün ilk ve tek başına gelen dalışı, günün kaptanı aynı, aynı görev arka arkaya gelmiyor, sayı / ip / akıntı
#     / raf günün zorluğunda, üç dalışın deniz dibi teması ayrı, iki görevli dalış yalnızca izin verilen günlerde ve DOUBLE_PAIRS'ten;
#   - 7 ekran oranında (çentikli ve çentiksiz), görev yeri sağda ve solda: gün yıldızları, albüm düğmesi, kabuk ipi,
#     görev balonu, dalış simidi, alet rafı, kaptan, denizaltı, liman canlısı tasarım alanında (üst sıra güvenli alanda),
#     birbirine binmiyor; denizde görev yeri, park yeri, sürpriz yeri, mercan yuvaları ve saksılar, anneler ve sürüş
#     sınırları ekranda (kamera en aşağıdayken); dokunulan düğmeler büyük.

const Settings := preload("res://oyunlar/hayvan_denizaltisi/ayarlar.gd")
const Mission := preload("res://oyunlar/hayvan_denizaltisi/gorev.gd")
const Stars := preload("res://oyunlar/hayvan_denizaltisi/yildizlar.gd")
const Keepsakes := preload("res://oyunlar/hayvan_denizaltisi/kabuk_rafi.gd")
const DESIGN := Vector2(1280, 720)
const RATIOS := [16.0 / 9.0, 18.0 / 9.0, 19.5 / 9.0, 20.0 / 9.0, 21.0 / 9.0, 4.0 / 3.0, 16.0 / 10.0]
const NOTCH := 96.0               # ekran testindeki çentik taklidinin en geniş yanı (yatayda iki yana aynı verilir)
const BACK := Rect2(36, 20, 100, 100)   # geri düğmesi (sahnedeki gibi; çentikte sağa itilir)
const MIN_TOUCH := 120.0          # dokunma alanı en az bu kadar (çap)
const DAYS_PER_LEVEL := 300

var _fails := 0


func _check(condition: bool, message: String) -> void:
	if not condition:
		_fails += 1
		printerr("HATA: " + message)


func _initialize() -> void:
	for problem in Settings.problems():
		_check(false, "ayarlar: " + problem)
	_check_missions()
	var dives := _check_days()
	_check_layout()
	if _fails == 0:
		print("hayvan_denizaltisi tablo_testi: TAMAM (%d görev, %d gün, %d dalış, %d ekran oranı)" % [
			Settings.MISSION_ORDER.size(), Settings.DAYS.size(), dives, RATIOS.size()])
	else:
		printerr("hayvan_denizaltisi tablo_testi: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


func _check_missions() -> void:
	_check(Settings.MISSION_ORDER.size() == Settings.MISSIONS.size(), "MISSION_ORDER bütün görevleri içermiyor")
	for id in Settings.MISSIONS:
		_check(id in Settings.MISSION_ORDER, "%s: MISSION_ORDER'da yok" % id)
		_check(id in Settings.KEEPSAKES, "%s: hatırası yok" % id)
		if id != "yavru":                   # yavru görevinde balonda simge yerine yavrunun kendisi
			_check(Settings.texture("gorev_" + id) != null, "%s: görev resmi yok" % id)
	for t in Settings.TOOLS:
		_check(Settings.texture("alet_" + t) != null, "alet görseli yok: %s" % t)
	for id in Settings.CREATURES:
		_check(Settings.texture("canli_" + id) != null, "canlı görseli yok: %s" % id)
	for id in Settings.ALBUM:
		_check(Settings.CREATURES.has(id), "albüm canlısı tanımsız: %s" % id)
	for id in Settings.REALMS:
		var realm: Dictionary = Settings.REALMS[id]
		_check(realm["water"].size() == 2 and realm["sand"].size() == 2 and realm["hill"] is Color, "%s: tema renkleri eksik" % id)
		for key in ["tall", "low", "corals", "rocks", "marks"]:
			_check(not realm[key].is_empty(), "%s: %s boş" % [id, key])
		for key in ["tall", "low", "corals", "rocks", "marks", "props"]:
			for art in realm[key]:
				_check(Settings.decor(art) != null, "%s: süs görseli yok: %s" % [id, art])
	for art in Settings.FLOOR_THINGS + Settings.SMALL_FISH + Settings.SURPRISES.map(func(s: String) -> String: return "surpriz_" + s):
		_check(Settings.decor(art) != null, "süs görseli yok: %s" % art)
	for pair in Settings.DOUBLE_PAIRS:
		_check(pair.size() == 2 and pair[0] != pair[1] and pair[0] in Settings.MISSIONS and pair[1] in Settings.MISSIONS,
			"DOUBLE_PAIRS geçersiz: %s" % [pair])


# Her gün (ve sonsuz) için DAYS_PER_LEVEL kez günün dalışları üretilir
func _check_days() -> int:
	var dives := 0
	for d in Settings.DAYS.size() + 1:
		var endless := d == Settings.DAYS.size()
		var info := Settings.day_info(d, endless)
		var level: Dictionary = info["level"]
		var name := "sonsuz" if endless else "%d. gün" % (d + 1)
		var pairs := Settings.day_pairs(info)
		var doubles := 0
		for n in DAYS_PER_LEVEL:
			var jobs := Mission.make_day(d, endless)
			var realms := jobs.map(func(j: Dictionary) -> String: return j["realm"])
			_check(realms.all(func(r: String) -> bool: return realms.count(r) == 1), "%s: aynı deniz dibi bir günde iki kez geldi" % name)
			_check(jobs.size() == Settings.DAY_DIVES, "%s: dalış sayısı %d" % [name, jobs.size()])
			for k in jobs.size():
				var job: Dictionary = jobs[k]
				dives += 1
				for problem in Mission.problems(job):
					_check(false, "%s: %s" % [name, problem])
				_check(job["captain"] == jobs[0]["captain"], "%s: günün kaptanı değişti" % name)
				_check(job["mission"] in info["missions"], "%s: günün tablosunda olmayan görev %s" % [name, job["mission"]])
				_check(k == 0 or job["mission"] != jobs[k - 1]["mission"], "%s: aynı görev arka arkaya geldi" % name)
				_check(job["count"] >= level["count"].x and job["count"] <= level["count"].y, "%s: sayı aralık dışı" % name)
				_check((job["decoy"] != "") == (int(level["ropes"]) >= 2), "%s: ip sayısı günden farklı" % name)
				_check((job["current"] != 0.0) == bool(level["current"]), "%s: akıntı günden farklı" % name)
				_check(job["options"].is_empty() == (int(level["tools"]) == 0 or job["tools"].is_empty()),
					"%s: raf günden farklı" % name)
				if not job["options"].is_empty():
					_check(job["options"].size() >= maxi(int(level["tools"]), job["tools"].size()), "%s: rafta az alet" % name)
				if job["mission"] == "yavru":
					_check(job["mothers"].size() == int(level["mothers"]), "%s: anne sayısı günden farklı" % name)
				if k == 0 and info["new"] != "":
					_check(job["mission"] == info["new"] and job["second"] == "", "%s: yeni görev ilk ve tek başına gelmedi" % name)
				if job["second"] != "":
					doubles += 1
					_check([job["mission"], job["second"]] in pairs, "%s: izin verilmeyen iki görev %s+%s" % [
						name, job["mission"], job["second"]])
		if float(level["double"]) <= 0.0 or pairs.is_empty():
			_check(doubles == 0, "%s: iki görevli dalış gelmemeliydi" % name)
		else:
			_check(doubles > 0, "%s: hiç iki görevli dalış gelmedi" % name)
	return dives


func _check_layout() -> void:
	for ratio in RATIOS:
		var screen := Vector2(DESIGN.x, DESIGN.x / ratio) if ratio < DESIGN.x / DESIGN.y else Vector2(DESIGN.y * ratio, DESIGN.y)
		var area := Rect2((screen - DESIGN) / 2.0, DESIGN)
		for notch in [0.0, NOTCH]:
			var back := Rect2(Vector2(maxf(BACK.position.x, notch), BACK.position.y), BACK.size)
			for side in [1.0, -1.0]:
				var name := "%.0fx%.0f%s %s" % [screen.x, screen.y, " çentikli" if notch > 0.0 else "", "sağ" if side > 0.0 else "sol"]
				_check_plan(name, screen, area, maxf(40.0, notch), back, side)


func _circle(center: Vector2, r: float) -> Rect2:
	return Rect2(center - Vector2(r, r), Vector2(r, r) * 2.0)


func _check_plan(name: String, screen: Vector2, area: Rect2, pad: float, back: Rect2, side: float) -> void:
	var plan := Settings.layout(screen, area, pad, back, side)
	var inside := area.grow(1.0)
	var safe := Rect2(pad, 0.0, screen.x - pad * 2.0, screen.y)
	# --- Liman (kamera 0) ---
	var stars := Stars.new()
	root.add_child(stars)
	stars.setup(Settings.DAYS.size())
	stars.layout(plan["stars_center"], plan["stars_width"])
	stars.set_served(0, Settings.DAY_DIVES)
	var banner: Rect2 = stars.banner_rect()
	banner.position += stars.position
	stars.free()
	_check(safe.encloses(banner) and banner.position.x >= area.position.x and banner.end.x <= area.end.x, "%s: gün yıldızları güvenli alanda değil (%s)" % [name, banner])
	_check(not banner.intersects(back), "%s: gün yıldızları geri düğmesine biniyor" % name)
	var album := _circle(plan["album_at"], plan["album_radius"])
	_check(safe.encloses(album) and inside.encloses(album), "%s: albüm düğmesi güvenli alanda değil (%s)" % [name, album])
	_check(float(plan["album_radius"]) * 1.15 * 2.0 >= MIN_TOUCH, "%s: albüm düğmesi küçük" % name)
	# Kabuk ipi: direkler ve sarkan hatıralar
	var shelf := Keepsakes.new()
	shelf.layout(plan["keepsakes_from"], plan["keepsakes_to"])
	var rope := Rect2(plan["keepsakes_from"] - Vector2(10.0, 22.0), Vector2.ZERO).expand(plan["keepsakes_to"] + Vector2(10.0, 30.0))
	for i in Settings.SHELF_MAX:
		var at: Vector2 = shelf.slot(i)
		rope = rope.merge(Rect2(at + Vector2(-24.0, 0.0), Vector2(48.0, 64.0)))
	shelf.free()
	_check(safe.encloses(rope) and inside.encloses(rope), "%s: kabuk ipi güvenli alanda değil (%s)" % [name, rope])
	_check(not rope.intersects(banner), "%s: kabuk ipi yıldızlara biniyor" % name)
	# Görev balonu (genişliği boyunun 1.75 katı)
	var bs: float = plan["bubble_size"]
	var bubble := Rect2(plan["bubble"] - Vector2(bs * 0.875, bs * 0.5), Vector2(bs * 1.75, bs))
	_check(inside.encloses(bubble), "%s: görev balonu tasarım alanının dışında (%s)" % [name, bubble])
	for other in [[back, "geri düğmesine"], [banner, "yıldızlara"], [rope, "kabuk ipine"]]:
		_check(not bubble.intersects(other[0]), "%s: görev balonu %s biniyor" % [name, other[1]])
	# Dalış simidi, alet rafı, kaptan, denizaltı, liman canlısı
	var dr: float = plan["dive_radius"]
	var dive := _circle(plan["dive"], dr)
	_check(inside.encloses(dive), "%s: dalış simidi tasarım alanının dışında" % name)
	_check(dr * 2.0 >= MIN_TOUCH * 0.95, "%s: dalış simidi küçük" % name)
	_check(not dive.intersects(album), "%s: dalış simidi albüm düğmesine biniyor" % name)
	var tools: Array[Rect2] = []
	for p in plan["tools"]:
		var r := _circle(p, Settings.TOOL_SIZE * 0.5)
		_check(safe.encloses(r) and inside.encloses(r), "%s: alet rafı güvenli alanda değil (%s)" % [name, r])
		_check(not r.intersects(back), "%s: alet geri düğmesine biniyor" % name)
		for t in tools:
			_check(not r.intersects(t.grow(-4.0)), "%s: aletler üst üste" % name)
		tools.append(r)
	_check(float(plan["pier_right"]) >= tools[-1].end.x, "%s: raf iskelenin dışına taşıyor" % name)
	var animal: float = plan["animal"]
	var captain := Rect2(plan["captain"] - Vector2(animal * 0.4, animal * 0.95), Vector2(animal * 0.8, animal * 0.95))
	_check(inside.encloses(captain), "%s: kaptan tasarım alanının dışında" % name)
	_check(not captain.intersects(back), "%s: kaptan geri düğmesine biniyor" % name)
	var sub: float = plan["sub"]
	var dock_sub := Rect2(plan["dock_sub"] - Vector2(sub * 0.5, sub * 0.3), Vector2(sub, sub * 0.6))
	_check(inside.encloses(dock_sub), "%s: limandaki denizaltı tasarım alanının dışında" % name)
	_check(not dock_sub.intersects(dive.grow(-dr * 0.3)), "%s: denizaltı dalış simidine biniyor" % name)
	_check(inside.has_point(plan["dock_creature"]), "%s: liman canlısı tasarım alanının dışında" % name)
	_check(not _circle(plan["dock_creature"], plan["creature"] * 0.3).intersects(album), "%s: liman canlısı albüme biniyor" % name)
	# --- Deniz (kamera en aşağıda; dünya y'si ekrana çevrilir) ---
	var cam: float = plan["camera_max"]
	var view := Rect2(area.position.x, area.position.y + cam, area.size.x, area.size.y).grow(1.0)
	var site: Vector2 = plan["site"]
	for key in ["site", "park", "decoy"]:
		_check(view.has_point(plan[key]), "%s: %s kamera en aşağıdayken ekranda değil (%s)" % [name, key, plan[key]])
	_check(signf(site.x - (area.position.x + 640.0)) == side, "%s: görev yeri yanlış yanda" % name)
	_check(signf(plan["decoy"].x - (area.position.x + 640.0)) == -side, "%s: sürpriz yeri görev yeriyle aynı yanda" % name)
	_check(plan["park"].distance_to(plan["decoy"]) > sub, "%s: sürpriz yeri park yerine çok yakın" % name)
	for n in Settings.MAX_COUNT:
		for i in n + 1:
			var bed: float = site.x + plan["beds_x"] + (i - n * 0.5) * Settings.BED_GAP
			var pot: float = site.x + plan["tray_x"] + (i - n * 0.5) * Settings.TRAY_GAP
			_check(view.grow(-Settings.CORAL_SIZE * 0.5 + 1.0).has_point(Vector2(bed, site.y)), "%s: mercan yuvası ekranın dışında" % name)
			_check(view.grow(-Settings.CORAL_SIZE * 0.5 + 1.0).has_point(Vector2(pot, site.y)), "%s: mercan saksısı ekranın dışında" % name)
		var beds_left: float = site.x + plan["beds_x"] - n * 0.5 * Settings.BED_GAP
		var beds_right: float = site.x + plan["beds_x"] + n * 0.5 * Settings.BED_GAP
		var pots_left: float = site.x + plan["tray_x"] - n * 0.5 * Settings.TRAY_GAP
		var pots_right: float = site.x + plan["tray_x"] + n * 0.5 * Settings.TRAY_GAP
		_check(pots_right + Settings.CORAL_SIZE < beds_left or beds_right + Settings.CORAL_SIZE < pots_left,
			"%s: %d mercanda saksılar yuvalara biniyor" % [name, n + 1])
	for p in plan["mothers"]:
		_check(inside.grow(-animal * 0.3).has_point(Vector2(p.x, area.get_center().y)), "%s: anne ekranın kenarında" % name)
	var bounds: Rect2 = plan["bounds"]
	_check(bounds.size.x > 0.0 and bounds.size.y > 0.0, "%s: sürüş sınırları boş" % name)
	_check(bounds.has_point(plan["park"]) and bounds.has_point(plan["dive_to"]), "%s: park / dalış yeri sürüş sınırlarının dışında" % name)
	_check(bounds.position.x - sub * 0.5 >= pad - 1.0 and bounds.end.x + sub * 0.5 <= screen.x - pad + 1.0,
		"%s: denizaltı ekranın kenarından taşabilir" % name)
