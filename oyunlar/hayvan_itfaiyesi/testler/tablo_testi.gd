extends SceneTree
# Hayvan İtfaiyesi tablo testi (headless). Proje kökünden:
#   godot --headless --path . -s res://oyunlar/hayvan_itfaiyesi/testler/tablo_testi.gd
# Denetler:
#   - ayarlar.gd problems() boş; her olayın sahnesi ve aracın olay yerindeki yeri tanımlı, aletleri TOOLS'ta, görselleri var;
#   - 12 gün ve sonsuz itfaiye için yüzlerce gün: her çağrının cagri.gd problems() boş, olaylar günün tablosundan, yeni
#     olay günün ilk ve tek başına gelen çağrısı, günün itfaiyecisi aynı, çağıranlar farklı, alev / kat / dal / musluk /
#     alet sayısı ve kavşak günün zorluğunda, iki olaylı çağrı yalnızca izin verilen günlerde ve DOUBLE_PAIRS'ten;
#   - 7 ekran oranında (çentikli ve çentiksiz; asılı eşyaların görseli kutusunun ~%80i, aralık 0.85 boy yeter): merdiven her sahnede (ağaç: dalın her yüksekliği, ev: 1-4. kat, çatı)
#     açı ve boy sınırları içinde, duvara çarpmadan kurtarma noktasına ulaşıyor; kurtarma noktaları, gün yıldızları,
#     albüm düğmesi, teşekkür panosu, çağrı balonu, siren düğmesi, tabela levhaları, bodrumun ipi ve köprüdeki simit
#     tasarım alanında (üst çubuk: yıldızlar, albüm düğmesi ve pano ekranın güvenli alanında); yıldızlar geri ve albüm düğmelerine, pano yıldızlara / geri düğmesine / takıma binmiyor;
#     dokunulan düğmeler büyük.

const Settings := preload("res://oyunlar/hayvan_itfaiyesi/ayarlar.gd")
const Call := preload("res://oyunlar/hayvan_itfaiyesi/cagri.gd")
const Background := preload("res://oyunlar/hayvan_itfaiyesi/arka_plan.gd")
const Stars := preload("res://oyunlar/hayvan_itfaiyesi/yildizlar.gd")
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
	_check_incidents()
	var calls := _check_days()
	_check_layout()
	if _fails == 0:
		print("hayvan_itfaiyesi tablo_testi: TAMAM (%d olay, %d gün, %d çağrı, %d ekran oranı)" % [
			Settings.INCIDENT_ORDER.size(), Settings.DAYS.size(), calls, RATIOS.size()])
	else:
		printerr("hayvan_itfaiyesi tablo_testi: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


func _check_incidents() -> void:
	var plan := Settings.layout(DESIGN, Rect2(Vector2.ZERO, DESIGN), 40.0, BACK)
	_check(Settings.INCIDENT_ORDER.size() == Settings.INCIDENTS.size(), "INCIDENT_ORDER bütün olayları içermiyor")
	for id in Settings.INCIDENTS:
		var info: Dictionary = Settings.INCIDENTS[id]
		_check(id in Settings.INCIDENT_ORDER, "%s: INCIDENT_ORDER'da yok" % id)
		_check(plan["scene_trucks"].has(info["scene"]), "%s: aracın olay yerindeki yeri yok" % id)
		_check(info["crew"] in ["basket", "ground"], "%s: itfaiyecinin yeri geçersiz" % id)
		_check(not info["steps"].is_empty(), "%s: adımsız" % id)
		_check(Settings.INCIDENT_COLORS.has(id), "%s: rozet rengi yok" % id)
		_check(Settings.texture("olay_" + id) != null, "%s: olay simgesi yok" % id)
		var tool: Variant = info.get("tool", "")
		for t in (tool if tool is Array else ([tool] if tool != "" else [])):
			_check(t in Settings.TOOLS, "%s: alet TOOLS'ta yok (%s)" % [id, t])
	for t in Settings.TOOLS:
		_check(Settings.texture("alet_" + t) != null, "alet görseli yok: %s" % t)
	for item in Settings.ITEMS:
		_check(Settings.texture("esya_" + item) != null, "eşya görseli yok: %s" % item)
	for pair in Settings.DOUBLE_PAIRS:
		_check(pair.size() == 2 and pair[0] != pair[1] and pair[0] in Settings.INCIDENTS and pair[1] in Settings.INCIDENTS,
			"DOUBLE_PAIRS geçersiz: %s" % [pair])


# Her gün (ve sonsuz) için DAYS_PER_LEVEL kez günün çağrıları üretilir
func _check_days() -> int:
	var calls := 0
	for d in Settings.DAYS.size() + 1:
		var endless := d == Settings.DAYS.size()
		var info := Settings.day_info(d, endless)
		var level: Dictionary = info["level"]
		var name := "sonsuz" if endless else "%d. gün" % (d + 1)
		var pairs := Settings.day_pairs(info)
		var doubles := 0
		for n in DAYS_PER_LEVEL:
			var jobs := Call.make_day(d, endless)
			_check(jobs.size() == Settings.DAY_CALLS, "%s: çağrı sayısı %d" % [name, jobs.size()])
			var callers: Array = []
			for k in jobs.size():
				var job: Dictionary = jobs[k]
				calls += 1
				for problem in Call.problems(job):
					_check(false, "%s: %s" % [name, problem])
				_check(job["crew"] == jobs[0]["crew"], "%s: günün itfaiyecisi değişti" % name)
				_check((job["route"] != "") == bool(level["route"]), "%s: kavşak günün ayarına uymuyor" % name)
				if k == 0 and info["new"] != "":
					_check(job["incident"] == info["new"] and not job.has("next"), "%s: yeni olay ilk ve tek başına gelmedi" % name)
				if job.has("next"):
					doubles += 1
					var pair := [job["incident"], job["next"]["incident"]]
					_check(pair in pairs, "%s: izin verilmeyen iki olay %s" % [name, pair])
				for part in [job] + ([job["next"]] if job.has("next") else []):
					_check(part["incident"] in info["incidents"], "%s: günün tablosunda olmayan olay %s" % [name, part["incident"]])
					callers.append(part["caller"])
					_check(part["flames"] >= level["flames"].x and part["flames"] <= level["flames"].y, "%s: alev sayısı aralık dışı" % name)
					_check(part["floor"] >= level["floors"].x and part["floor"] <= level["floors"].y, "%s: kat aralık dışı" % name)
					_check(part["tree"] >= level["tree"].x - 0.001 and part["tree"] <= level["tree"].y + 0.001, "%s: dal yüksekliği aralık dışı" % name)
					_check(part["hydrants"].size() == int(level["hydrants"]), "%s: musluk sayısı günden farklı" % name)
				if job["tool"] != "":
					_check(job["tools"].size() == mini(int(level["tools"]), Settings.TOOLS.size()), "%s: raftaki alet sayısı günden farklı" % name)
			for i in callers.size():
				for j in range(i + 1, callers.size()):
					_check(callers[i] != callers[j], "%s: aynı hayvan bir günde iki kez çağırdı (%s)" % [name, callers[i]])
		if float(level["double"]) <= 0.0 or pairs.is_empty():
			_check(doubles == 0, "%s: iki olaylı çağrı gelmemeliydi" % name)
		else:
			_check(doubles > 0, "%s: hiç iki olaylı çağrı gelmedi" % name)
	return calls


func _check_layout() -> void:
	for ratio in RATIOS:
		var screen := Vector2(DESIGN.x, DESIGN.x / ratio) if ratio < DESIGN.x / DESIGN.y else Vector2(DESIGN.y * ratio, DESIGN.y)
		var area := Rect2((screen - DESIGN) / 2.0, DESIGN)
		for notch in [0.0, NOTCH]:
			var name := "%.0fx%.0f%s" % [screen.x, screen.y, " çentikli" if notch > 0.0 else ""]
			var back := Rect2(Vector2(maxf(BACK.position.x, notch), BACK.position.y), BACK.size)
			_check_plan(name, screen, area, maxf(40.0, notch), back)


func _circle(center: Vector2, r: float) -> Rect2:
	return Rect2(center - Vector2(r, r), Vector2(r, r) * 2.0)


func _check_plan(name: String, screen: Vector2, area: Rect2, pad: float, back: Rect2) -> void:
	var plan := Settings.layout(screen, area, pad, back)
	var inside := area.grow(1.0)
	var safe := Rect2(pad, 0.0, screen.x - pad * 2.0, screen.y)
	_check(area.encloses(Rect2(plan["gear"], Vector2.ONE)), "%s: takım tasarım alanının dışında" % name)
	var animal: float = plan["animal"]
	# Gün yıldızları (yildizlar.gd ile; günün 3 noktasıyla)
	var stars := Stars.new()
	root.add_child(stars)
	stars.layout(plan["stars_center"], plan["stars_width"])
	stars.set_served(0, Settings.DAY_CALLS)
	var banner: Rect2 = stars.banner_rect()
	banner.position += stars.position
	stars.free()
	var album := _circle(plan["album_at"], plan["album_radius"])
	_check(safe.encloses(banner), "%s: gün yıldızları güvenli alanda değil" % name)
	_check(not banner.intersects(back), "%s: gün yıldızları geri düğmesine biniyor" % name)
	_check(not banner.intersects(album), "%s: gün yıldızları albüm düğmesine biniyor" % name)
	_check(safe.encloses(album), "%s: albüm düğmesi güvenli alanda değil (%s)" % [name, album])
	_check(float(plan["album_radius"]) * 1.25 * 2.0 >= MIN_TOUCH, "%s: albüm düğmesi küçük" % name)
	# Teşekkür panosu: takım askısının üstünde, geri düğmesine ve yıldızlara binmiyor
	var board: Rect2 = plan["board"]
	var gear_top: float = plan["gear"].y - float(plan["gear_size"]) * 0.5
	_check(safe.encloses(board.grow(9.0)) and board.position.x >= area.position.x, "%s: pano güvenli alanda değil (%s)" % [name, board])
	_check(not board.grow(9.0).intersects(back), "%s: pano geri düğmesine biniyor" % name)
	_check(not board.grow(9.0).intersects(banner), "%s: pano yıldızlara biniyor" % name)
	_check(board.end.y + 9.0 <= gear_top, "%s: pano takıma biniyor (%.0f / %.0f)" % [name, board.end.y, gear_top])
	_check(board.size.x >= 120.0 and board.size.y >= 90.0, "%s: pano çok küçük (%s)" % [name, board.size])
	# Çağrı balonu (genişliği boyunun 1.75 katı) istasyonda ve yolda
	var bs: float = plan["bubble_size"]
	for key in ["bubble", "road_bubble"]:
		var bubble := Rect2(plan[key] - Vector2(bs * 0.875, bs * 0.5), Vector2(bs * 1.75, bs))
		_check(inside.encloses(bubble), "%s: %s tasarım alanının dışında" % [name, key])
		_check(not bubble.intersects(back) and not bubble.intersects(banner), "%s: %s geri düğmesine / yıldızlara biniyor" % [name, key])
		_check(key == "road_bubble" or not bubble.intersects(board.grow(9.0)), "%s: balon panoya biniyor" % name)
	# Siren düğmesi
	var sr: float = plan["siren_radius"]
	_check(inside.encloses(_circle(plan["siren"], sr)), "%s: siren düğmesi tasarım alanının dışında" % name)
	_check(sr * 2.0 >= MIN_TOUCH * 0.9, "%s: siren düğmesi küçük" % name)
	# Sahneler
	var bg := Background.new()
	root.add_child(bg)
	bg.layout(screen, area, plan)
	for i in 2:
		var sign: Rect2 = bg.sign_rect(i)
		_check(inside.encloses(sign), "%s: tabela levhası tasarım alanının dışında" % name)
		_check(sign.size.x >= MIN_TOUCH and sign.size.y >= 100.0, "%s: tabela levhası küçük" % name)
	_check(not bg.sign_rect(0).intersects(bg.sign_rect(1)), "%s: tabela levhaları üst üste" % name)
	var line_left: float = plan["line_left"]
	var line_right: float = plan["line_right"]
	var count := Settings.ITEMS.size()
	for i in count - 1:
		_check(bg.peg(i + 1, count).x - bg.peg(i, count).x >= float(plan["item_size"]) * 0.85, "%s: mandallar sık, eşyalar üst üste" % name)
	_check(bg.peg(0, count).x >= line_left and bg.peg(count - 1, count).x <= line_right, "%s: mandal ipin dışında" % name)
	for i in Settings.ITEMS.size():
		_check(inside.has_point(bg.peg(i, Settings.ITEMS.size())), "%s: mandal tasarım alanının dışında" % name)
		_check(inside.has_point(bg.item_spot(i, Settings.ITEMS.size())), "%s: bodrum eşyası tasarım alanının dışında" % name)
	_check(inside.encloses(bg.cellar_rect()), "%s: bodrum tasarım alanının dışında" % name)
	_check(inside.has_point(bg.pond_seat()) and inside.has_point(bg.pond_seat() - Vector2(0.0, float(plan["pet"]))),
		"%s: simitteki hayvan tasarım alanının dışında" % name)
	_check_ladder(name, plan, bg, area)
	bg.free()


# Merdiven: ucu kurtarma noktasına aim() ile aynı hesapla gider (açı / boy sınırları, duvar)
func _check_ladder(name: String, plan: Dictionary, bg: Node2D, area: Rect2) -> void:
	var truck: float = plan["truck"]
	var cases: Array = []
	for t in [0.0, 0.5, 1.0]:
		cases.append({"incident": "agac", "mode": "agac", "tree": t, "floor": 1})
	for k in range(1, Settings.MAX_FLOORS + 1):
		cases.append({"incident": "pencere", "mode": "ev", "tree": 0.0, "floor": k})
	cases.append({"incident": "cati", "mode": "cati", "tree": 0.0, "floor": 1})
	for c in cases:
		bg.mode = c["mode"]
		bg.tree = c["tree"]
		var label := "%s %s (dal %.1f, kat %d)" % [name, c["incident"], c["tree"], c["floor"]]
		var scene: String = Settings.INCIDENTS[c["incident"]]["scene"]
		var base: Vector2 = plan["scene_trucks"][scene] + Settings.ladder_base(truck)
		var goal: Vector2 = bg.rescue_point(c["floor"])
		var wall: float = bg.wall_x()
		_check(area.grow(1.0).has_point(goal), "%s: kurtarma noktası tasarım alanının dışında" % label)
		_check(goal.x < wall, "%s: kurtarma noktası duvarın içinde" % label)
		var local := goal - base
		var angle := clampf(rad_to_deg(local.angle()), Settings.LADDER_ANGLE.x, Settings.LADDER_ANGLE.y)
		var extent := clampf(local.length(), truck * Settings.LADDER_MIN, truck * Settings.LADDER_MAX)
		var dir := Vector2.from_angle(deg_to_rad(angle))
		if dir.x > 0.01 and extent * dir.x > wall - base.x:
			extent = clampf((wall - base.x) / dir.x, truck * Settings.LADDER_MIN, truck * Settings.LADDER_MAX)
		var tip := base + dir * extent
		var miss := tip.distance_to(goal)
		_check(miss <= Settings.LADDER_REACH * 0.5, "%s: merdiven yetişmiyor (%.0f px uzak; açı %.0f, boy %.0f / %.0f)" % [
			label, miss, rad_to_deg(local.angle()), local.length(), truck * Settings.LADDER_MAX])
