extends SceneTree
# Hayvan Spor Şenliği tablo ve hesap testi (headless). Proje kökünden:
#   godot --headless --path . -s res://oyunlar/spor_senligi/testler/tablo_testi.gd
# Denetler: ayarlar.gd problems() boş; her hayvanın verisi yüklenir; tribüne yeter hayvan (sporcu hariç, tekrarsız);
# okçuluk: madalya eşikleri, ok puanı, nişan yay gerildikçe daralır, gevşek yayda ok düşer, puan ortalaması dengeli; forma:
# normalize eksik / bozuk alanları varsayılana döndürür, atlet
# çokgeni gövdede ve ayakların üstünde; soyunma odası: 7 ekran oranında ve geniş sağ kenar payında sekmeler, hücreler
# ve düdük ekranda, birbirine değmez, dokunma hedefleri büyük, büyük sporcu ekranda; çuval: halka hedefte biter,
# ritim penceresi doğru yerde, hop'larla bitişe varılır; yüzme: sıralı kulaç güçlü, aynı taraf zayıf, duvara varılır;
# basket: ipucu atışı basket olur ve parmak ekranda kalır, ters / zayıf atış girmez, panoya çarpan top geri seker,
# her atış SHOT_TIME içinde biter; dal sırası EVENTS'te; bisiklet: yol uçlarda düz, yokuşta pedal az ilerletir, inişte
# kendiliğinden kayar, pedal dönüşü doğru ölçülür (yakın / uzak parmak sayılmaz, sıçrama sınırlı), bitişe makul tur
# sayısıyla varılır, pedal düğmesi ekranda; kayak: kapılar şeritlerde ve ardışık ikisi farklı, kapıdan geçiş sınırı,
# şerit değiştirmeye vakit var, pist makul uzunlukta; günler: her dal ilk geldiği gün açılır, ilk gün iki mekân açılır,
# bir dal açılmadan gelmez, zorluk günlerle artar, sonsuz şenlikte iki farklı dal ve bütün mekânlar; şenlik alanı:
# mekânlar tasarım alanında, birbirine, meydana, geri düğmesine ve gün yıldızlarına değmez, dokunma hedefi büyük.

const Settings := preload("res://oyunlar/spor_senligi/ayarlar.gd")
const Hesap := preload("res://oyunlar/spor_senligi/hesap.gd")
const Kit := preload("res://oyunlar/spor_senligi/forma.gd")
const SCREENS: Array[Vector2] = [Vector2(1280, 720), Vector2(1440, 720), Vector2(1560, 720), Vector2(1600, 720), Vector2(1680, 720),
	Vector2(1280, 960), Vector2(1280, 800)]

var _fails := 0


func _check(condition: bool, message: String) -> void:
	if not condition:
		_fails += 1
		printerr("HATA: " + message)


func _initialize() -> void:
	_check(Settings.problems().is_empty(), "ayarlar: %s" % ", ".join(Settings.problems()))
	for id in Settings.ANIMALS:
		var data := Settings.animal(id)
		_check(data != null and data.id == StringName(id) and data.voice != null, "hayvan verisi bozuk: %s" % id)
	for id in Settings.ANIMALS:
		var fans := Settings.spectators(id)
		var unique := {}
		for f in fans:
			unique[f] = true
		_check(fans.size() == Settings.SPECTATOR_SPOTS.size() and unique.size() == fans.size() and not fans.has(id),
			"tribün bozuk (%s): %s" % [id, fans])
	_archery()
	_kit()
	_locker()
	_sack()
	_swim()
	_basket()
	_bike()
	_ski()
	_race()
	_days()
	_field()
	if _fails == 0:
		print("Tablo testi: hepsi tamam")
	else:
		print("Tablo testi: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


func _sack() -> void:
	_check(is_equal_approx(Hesap.ring_scale(0.0), Settings.RING_START) and is_equal_approx(Hesap.ring_scale(Settings.BEAT_TIME), 1.0),
		"halka hedefte bitmiyor")
	_check(not Hesap.on_beat(0.1) and Hesap.on_beat(Settings.BEAT_TIME) and Hesap.on_beat(Settings.BEAT_TIME - Settings.BEAT_EARLY * 0.5)
		and not Hesap.on_beat(Settings.BEAT_TIME + Settings.BEAT_LATE + 0.05), "ritim penceresi yanlış")
	var hops := ceili(Settings.SACK_LENGTH / Settings.HOP_DISTANCE)
	var supers := ceili(Settings.SACK_LENGTH / Settings.SUPER_DISTANCE)
	_check(hops >= 30 and hops <= 70 and supers >= 18, "çuval yarışı çok kısa / uzun: %d hop" % hops)


func _swim() -> void:
	_check(Hesap.stroke_distance(1, 0) == Settings.STROKE_DISTANCE and Hesap.stroke_distance(0, -1) == Settings.STROKE_DISTANCE
		and Hesap.stroke_distance(0, 0) == Settings.WEAK_DISTANCE, "kulaç uzunlukları yanlış")
	var strokes := ceili(Settings.SWIM_LENGTH / Settings.STROKE_DISTANCE)
	_check(strokes >= 30 and strokes <= 80, "yüzme çok kısa / uzun: %d kulaç" % strokes)
	_check(Settings.STROKE_BUTTON.x - Settings.STROKE_BUTTON_RADIUS >= 40.0 and Settings.STROKE_BUTTON.y + Settings.STROKE_BUTTON_RADIUS <= 720.0,
		"kulaç simgesi ekranın kenarında")


func _basket() -> void:
	var drag := Hesap.ideal_drag()
	var finger := Settings.BALL_HOME + drag
	_check(Rect2(40, 40, 1200, 640).has_point(finger), "ipucu atışının parmağı ekran dışında: %s" % finger)
	_check(Hesap.simulate_shot(Hesap.throw_velocity(drag))["scored"], "ipucu atışı basket olmuyor")
	_check(Hesap.find_throw() != Vector2.ZERO, "basket olan atış bulunamadı")
	for bad in [Vector2(-200, -100), Vector2(60, -20), Vector2(70, -110), Vector2(40, 200)]:
		_check(not Hesap.simulate_shot(Hesap.throw_velocity(bad))["scored"], "yanlış atış basket oldu: %s" % bad)
	# Panoya doğru güçlü atış geri seker
	var board := Hesap.simulate_shot(Hesap.throw_velocity(Vector2(330, -200)))
	_check(board["board"], "panoya giden top sekmedi")
	var scored := 0
	for x in range(60, 400, 20):
		for y in range(-60, -400, -20):
			var shot := Hesap.new_shot(Hesap.throw_velocity(Vector2(x, y)))
			var steps := 0
			while not shot["done"]:
				Hesap.ball_step(shot, 1.0 / 60.0)
				steps += 1
			_check(steps <= ceili(Settings.SHOT_TIME * 60.0) + 1, "atış bitmiyor")
			if shot["scored"]:
				scored += 1
	# Kolay ama bedava değil: denenen atışların bir kısmı girer
	_check(scored >= 8 and scored <= 150, "basket olan atış sayısı tuhaf: %d / 289" % scored)
	for id in Settings.EVENT_ORDER:
		_check(Settings.EVENTS.has(id), "dal sırasında bilinmeyen dal: %s" % id)


func _bike() -> void:
	var start := 170.0
	var end := start + Settings.BIKE_LENGTH
	_check(is_equal_approx(Hesap.road_y(start), Settings.ROAD_Y) and is_equal_approx(Hesap.road_y(end), Settings.ROAD_Y),
		"yol uçlarda düz değil")
	var hill := Settings.HILLS[0]
	var up_x := lerpf(hill.x, hill.y, 0.25)
	var down_x := lerpf(hill.x, hill.y, 0.75)
	_check(Hesap.road_slope(up_x) < 0.0 and Hesap.road_slope(down_x) > 0.0, "tepe eğimleri ters")
	_check(Hesap.pedal_distance(1.0, up_x) < Hesap.pedal_distance(1.0, start) and Hesap.pedal_distance(-1.0, start) > 0.0,
		"yokuşta pedal yavaşlatmıyor ya da ters dönüş sayılmıyor")
	_check(Hesap.coast_speed(start) == 0.0 and Hesap.coast_speed(up_x) == 0.0 and Hesap.coast_speed(down_x) > 0.0,
		"inişte kayma yanlış")
	for i in range(1, Settings.HILLS.size()):
		_check(Settings.HILLS[i].x > Settings.HILLS[i - 1].y, "tepeler üst üste")
	var c := Settings.CRANK
	_check(is_equal_approx(Hesap.crank_turn(c + Vector2(70, 0), c + Vector2(70, 0).rotated(0.4)), 0.4)
		and is_equal_approx(Hesap.crank_turn(c + Vector2(70, 0), c + Vector2(70, 0).rotated(-0.4)), 0.4), "pedal dönüşü yanlış ölçülüyor")
	_check(Hesap.crank_turn(c + Vector2(5, 0), c + Vector2(0, 5)) == 0.0 and Hesap.crank_turn(c + Vector2(400, 0), c + Vector2(0, 400)) == 0.0,
		"pedala çok yakın / uzak parmak sayıldı")
	_check(Hesap.crank_turn(c + Vector2(70, 0), c + Vector2(-70, 1)) <= Settings.CRANK_STEP_MAX, "pedal sıçraması sınırlı değil")
	# Bitişe kaç tur: yarım radyanlık adımlarla, inişteki kaymayı saymadan
	var x := start
	var turns := 0.0
	while x < end and turns < 200.0:
		x += Hesap.pedal_distance(0.5, x)
		turns += 0.5 / TAU
	_check(turns >= 12.0 and turns <= 40.0, "bisiklet çok kısa / uzun: %.1f tur" % turns)
	var crank_box := Rect2(c - Vector2.ONE * (Settings.CRANK_RADIUS + 40.0), Vector2.ONE * (Settings.CRANK_RADIUS + 40.0) * 2.0)
	_check(Rect2(40, 0, 1200, 720).encloses(crank_box), "pedal düğmesi ekranın kenarında")
	# Çentikli ve geniş ekranlarda pedal düğmesi sağ kenar payının içinde, yüzme kulaç simgeleri iki payın içinde
	for screen in SCREENS:
		var left := (screen.x - 1280.0) / 2.0
		for pad in [40.0, 110.0]:
			var cc := Hesap.crank_center(screen.x - left, pad)
			_check(cc.x + Settings.CRANK_RADIUS + 40.0 <= screen.x - left - pad + 0.5, "pedal düğmesi kenar payında (%s, %d)" % [screen, pad])
			var b := Settings.STROKE_BUTTON
			_check(b.x - Settings.STROKE_BUTTON_RADIUS >= -left + pad and 1280.0 - b.x + Settings.STROKE_BUTTON_RADIUS <= screen.x - left - pad,
				"kulaç simgesi kenar payında (%s, %d)" % [screen, pad])


func _ski() -> void:
	var rng := RandomNumberGenerator.new()
	for seed in 200:
		rng.seed = seed
		var gates := Hesap.ski_gates(rng)
		_check(gates.size() == Settings.GATES, "kapı sayısı yanlış")
		for i in gates.size():
			_check(Settings.GATE_LANES.has(gates[i]), "kapı şeritte değil")
			if i > 0:
				_check(gates[i] != gates[i - 1], "ardışık iki kapı aynı yerde (seed %d)" % seed)
	_check(Hesap.through_gate(560.0, 560.0 + Settings.GATE_HALF) and not Hesap.through_gate(560.0, 560.0 + Settings.GATE_HALF + 1.0),
		"kapı sınırı yanlış")
	var lane_gap: float = Settings.GATE_LANES[1] - Settings.GATE_LANES[0]
	_check(lane_gap > Settings.GATE_HALF, "kapılar o kadar yakın ki şerit değiştirmeden geçiliyor")
	# En uzak iki şerit arası, kapılar arasındaki sürede rahatça kapanır (yüzde 95 e varış süresi; en hızlı düzey ve hızlanma)
	var settle := log(20.0) / Settings.SKI_STEER
	var fastest: float = Settings.LEVEL_SKI_SPEED[Settings.LEVEL_SKI_SPEED.size() - 1] * (1.0 + Settings.SKI_BOOST)
	_check(settle < Settings.GATE_GAP / fastest * 0.6, "kapılar arasında şerit değiştirmeye vakit yok")
	# Süre: hiç hızlanmadan en yavaş düzeyde ve hep hızlanarak en hızlı düzeyde makul
	var slow := Hesap.ski_length() / Settings.LEVEL_SKI_SPEED[0]
	var quick := Hesap.ski_length() / fastest
	_check(slow <= 40.0 and quick >= 10.0, "kayak çok kısa / uzun: %.1f - %.1f sn" % [quick, slow])
	_check(Settings.SKI_MISS < 0.0 and Settings.SKI_MISS > -1.0 and Settings.SKI_BOOST_GAIN > 0.0 and Settings.SKI_BOOST < 1.0, "kayak hızlanması bozuk")


# Yarış: şeritler (derinlik), rakipler, süreler, sıra
func _race() -> void:
	for i in range(1, Settings.LANES):
		_check(Settings.LANE_Y[i] > Settings.LANE_Y[i - 1] and Settings.LANE_SCALE[i] > Settings.LANE_SCALE[i - 1], "şeritler arkadan öne artmıyor")
		if i > 1:
			_check(Settings.LANE_Y[i] - Settings.LANE_Y[i - 1] > Settings.LANE_Y[i - 1] - Settings.LANE_Y[i - 2], "şerit aralığı öne doğru genişlemiyor (perspektif)")
	_check(Hesap.lane_edge(0) < Settings.LANE_Y[0] and Hesap.lane_edge(Settings.LANES) > Settings.LANE_Y[Settings.LANES - 1]
		and Hesap.lane_edge(Settings.LANES) < 721.0, "şerit kenarları bozuk")
	for j in Settings.LANES:
		_check(Hesap.lane_edge(j) < Hesap.lane_edge(j + 1), "şerit kenarları sıralı değil")
	for id in ["cuval", "yuzme", "bisiklet", "kayak"]:
		_check(Settings.REF_TIME.has(id) and float(Settings.REF_TIME[id]) >= 12.0 and float(Settings.REF_TIME[id]) <= 40.0, "referans süre yok / tuhaf: %s" % id)
	# Rakipler: sporcudan başka 3 hayvan, farklı renk (sporcununkinden de), farklı şerit (sporcunun şeridi hariç)
	for id in Settings.ANIMALS:
		var kit: Dictionary = {"color": "mavi", "pattern": "duz", "emblem": "yok", "accessory": "yok"}
		var rivals := Settings.pick_rivals(id, kit)
		var animals := {}
		var colors := {}
		var lanes := {}
		for r in rivals:
			animals[r["id"]] = true
			colors[r["kit"]["color"]] = true
			lanes[r["lane"]] = true
		_check(rivals.size() == Settings.RIVALS and animals.size() == Settings.RIVALS and not animals.has(id), "rakipler bozuk (%s)" % id)
		_check(colors.size() == Settings.RIVALS and not colors.has("mavi"), "rakip formaları aynı renkte (%s)" % id)
		_check(lanes.size() == Settings.RIVALS and not lanes.has(Settings.PLAYER_LANE), "rakip şeritleri bozuk (%s)" % id)
		var ex: Array[String] = []
		for r in rivals:
			ex.append(r["id"])
		var fans := Settings.spectators(id, ex)
		var seen := {}
		for f in fans:
			seen[f] = true
		_check(fans.size() == Settings.SPECTATOR_SPOTS.size() and seen.size() == fans.size() and not fans.has(id) and ex.all(func(e: String) -> bool: return not fans.has(e)),
			"tribün rakipleri de içeriyor (%s)" % id)
	# Rakip süresi aralıkta ve zorluk arttıkça rakipler hızlanır; ilerleme başı sonu kesin ve geriye gitmez
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var last_mean := 1e9
	for level in Settings.RIVAL_FACTOR.size():
		var sum := 0.0
		for k in 400:
			var t := Hesap.rival_time(20.0, level, rng)
			sum += t
			_check(t >= 20.0 * Settings.RIVAL_FACTOR[level].x - 0.001 and t <= 20.0 * Settings.RIVAL_FACTOR[level].y + 0.001, "rakip süresi aralık dışında")
		var mean := sum / 400.0
		_check(mean < last_mean, "rakipler zorlukla hızlanmıyor")
		last_mean = mean
	for phase in [0.0, 1.7, 4.0]:
		_check(Hesap.rival_progress(0.0, 20.0, phase) == 0.0 and Hesap.rival_progress(20.0, 20.0, phase) == 1.0 and Hesap.rival_progress(40.0, 20.0, phase) == 1.0,
			"rakip ilerlemesinin başı / sonu yanlış")
		var prev := -1.0
		for k in 201:
			var p := Hesap.rival_progress(k * 0.1, 20.0, phase)
			_check(p >= prev - 0.0001, "rakip geri gidiyor")
			prev = p
	# Sıra
	_check(Hesap.rank_among(10.0, [12.0, 15.0, 20.0]) == 1 and Hesap.rank_among(13.0, [12.0, 15.0, 20.0]) == 2
		and Hesap.rank_among(18.0, [12.0, 15.0, 20.0]) == 3 and Hesap.rank_among(30.0, [12.0, 15.0, 20.0]) == 4, "sıra hesabı yanlış")
	# Çocuk her seferinde birinci olmaz: orta düzeyde referans süresiyle bitiren oyuncu bazen kazanır bazen kaybeder
	var wins := 0
	for k in 300:
		var times: Array = []
		for r in Settings.RIVALS:
			times.append(Hesap.rival_time(20.0, 1, rng))
		if Hesap.rank_among(20.0, times) == 1:
			wins += 1
	_check(wins > 20 and wins < 250, "orta düzeyde referans süreyle birinci olma sıklığı tuhaf: %d / 300" % wins)


func _days() -> void:
	_check(Settings.opened_today(0).size() == 2, "ilk gün iki mekân açılmıyor")
	var last_level := 0
	for d in Settings.DAYS.size():
		var open := Settings.open_venues(d, false)
		for id: String in Settings.DAYS[d]["events"]:
			if id == Settings.RELAY:
				continue
			_check(open.has(id), "%d. günün dalı açık değil: %s" % [d + 1, id])
		var level := int(Settings.DAYS[d]["level"])
		_check(level >= last_level, "zorluk %d. günde azalıyor" % (d + 1))
		last_level = level
		for id in Settings.opened_today(d):
			_check(Settings.DAYS[d]["events"].has(id), "açılan mekânın dalı o gün yok: %s" % id)
	for k in 50:
		var info := Settings.day_info(k, true)
		_check(info["events"].size() == 2 and info["events"][0] != info["events"][1] and info["level"] == Settings.ENDLESS_LEVEL,
			"sonsuz şenlik günü bozuk")
	_check(Settings.open_venues(0, true).size() == Settings.EVENT_ORDER.size(), "sonsuzda bütün mekânlar açık değil")
	# Bayrak koşusu: son gün tek başına; dört bekleme yeri sırayla, bitiş sonda, hepsi tasarım alanında
	_check(Settings.DAYS[-1]["events"] == [Settings.RELAY] and Settings.EVENTS.has(Settings.RELAY), "son gün bayrak koşusu değil")
	var st := Settings.RELAY_STATIONS
	_check(st.size() == 4 and st[0] >= 100.0 and Settings.RELAY_FINISH > st[-1] + 150.0 and Settings.RELAY_FINISH + 70.0 <= 1240.0,
		"bayrak koşusu yerleri bozuk")
	for i in range(1, st.size()):
		_check(st[i] - st[i - 1] >= 200.0, "bekleme yerleri çok yakın")


func _field() -> void:
	var r := Settings.VENUE_RADIUS
	_check(r * 2.0 >= 120.0, "mekân küçük")
	var stars := Rect2(Settings.STARS_CENTER - Vector2(Settings.STARS_WIDTH / 2.0 + 30.0, 30.0), Vector2(Settings.STARS_WIDTH + 60.0, 60.0))
	# Albüm düğmesi: 7 ekran oranı x iki sağ payda ekranda, yıldızlara ve mekânlara değmez
	for screen in SCREENS:
		for right in [40.0, 110.0]:
			var b := Settings.album_button(screen, right, Rect2(36, 20, 100, 100))
			var area := Vector2((screen.x - 1280.0) / 2.0, (screen.y - 720.0) / 2.0)
			var box := Rect2(b - Vector2.ONE * Settings.ALBUM_BUTTON_RADIUS * 1.25, Vector2.ONE * Settings.ALBUM_BUTTON_RADIUS * 2.5)
			_check(box.end.x <= screen.x - right + 15.0 and not box.intersects(Rect2(stars.position + area, stars.size)), "albüm düğmesi yerinde değil (%s)" % screen)
			for id: String in Settings.VENUES:
				var c: Vector2 = Settings.VENUES[id]["at"] + area
				_check(c.distance_to(b) > r + Settings.ALBUM_BUTTON_RADIUS * 1.25 + 40.0, "albüm düğmesi mekâna değiyor: %s" % id)
	var ids: Array = Settings.VENUES.keys()
	for i in ids.size():
		var c: Vector2 = Settings.VENUES[ids[i]]["at"]
		var box := Rect2(c - Vector2(r, r + 60.0), Vector2(r * 2.0, r * 2.0 + 60.0))
		_check(Rect2(40, 0, 1200, 720).encloses(box), "mekân tasarım alanının kenarında: %s" % ids[i])
		_check(not box.intersects(Rect2(36, 20, 100, 100)) and not box.intersects(stars), "mekân geri düğmesine / yıldızlara değiyor: %s" % ids[i])
		_check(c.distance_to(Settings.PLAZA) > r + 110.0, "mekân meydana değiyor: %s" % ids[i])
		for j in range(i + 1, ids.size()):
			_check(c.distance_to(Settings.VENUES[ids[j]]["at"]) > r * 2.0 + 30.0, "mekânlar üst üste: %s, %s" % [ids[i], ids[j]])


func _kit() -> void:
	_check(Kit.normalize({}) == Settings.DEFAULT_KIT, "boş forma varsayılana dönmüyor")
	_check(Kit.normalize("bozuk") == Settings.DEFAULT_KIT, "bozuk forma varsayılana dönmüyor")
	var mixed := Kit.normalize({"color": "mavi", "pattern": "yok_boyle", "accessory": "gozluk", "hayvan": "panda"})
	_check(mixed == {"color": "mavi", "pattern": Settings.DEFAULT_KIT["pattern"], "emblem": Settings.DEFAULT_KIT["emblem"],
		"accessory": "gozluk"}, "forma normalize yanlış: %s" % mixed)
	for id in Settings.ANIMALS:
		var data := Settings.animal(id)
		var poly := Kit.shirt_polygon(data.torso_width)
		var box := Rect2(poly[0], Vector2.ZERO)
		for p in poly:
			box = box.expand(p)
		_check(poly.size() > 10 and box.end.y <= Kit.HEM_Y + 0.5 and box.size.x <= 108.5 and box.position.y >= 170.0,
			"atlet gövdeye oturmuyor: %s" % id)
		_check(data.head_size.x > 40.0 and data.head_center_y - data.head_size.y > 40.0, "kafa ölçüleri bozuk: %s" % id)


func _locker() -> void:
	for screen in SCREENS:
		var left := (screen.x - 1280.0) / 2.0
		for right in [40.0, 110.0]:
			var plan := Settings.locker_layout(screen.x - left, right)
			var visible := Rect2(-left, -(screen.y - 720.0) / 2.0, screen.x, screen.y)
			var shapes: Array[Rect2] = []
			for c: Vector2 in plan["tabs"]:
				shapes.append(Rect2(c - Vector2.ONE * plan["tab_size"] / 2.0, Vector2.ONE * plan["tab_size"]))
				_check(c.x + plan["tab_size"] / 2.0 <= visible.end.x - right + 0.5, "sekme kenar payına giriyor (%s, %d)" % [screen, right])
			for r: Rect2 in plan["cells"]:
				shapes.append(r)
				_check(r.size.x >= 110.0, "hücre küçük")
			var rr: float = plan["ready_radius"]
			shapes.append(Rect2(plan["ready"] - Vector2.ONE * rr, Vector2.ONE * rr * 2.0))
			_check(rr * 2.0 >= 120.0 and plan["tab_size"] >= 96.0, "düdük ya da sekme küçük")
			for i in shapes.size():
				_check(visible.encloses(shapes[i]), "soyunma odasında ekran dışında öğe (%s)" % screen)
				_check(not shapes[i].intersects(Rect2(36, 20, 100, 100)), "geri düğmesine değen öğe")
				for j in range(i + 1, shapes.size()):
					_check(not shapes[i].grow(-1.0).intersects(shapes[j].grow(-1.0)), "soyunma odasında üst üste öğe (%s, %d)" % [screen, right])
			var p: Vector2 = plan["preview"]
			var half: float = plan["preview_size"] * 0.55
			_check(visible.encloses(Rect2(p.x - half, p.y - plan["preview_size"], half * 2.0, plan["preview_size"])), "büyük sporcu ekranda değil")


func _archery() -> void:
	# Madalya eşikleri: altın, gümüş, bronz, katılım
	_check(Settings.rank_for(0.9, Settings.TIER_ARCHERY) == 1 and Settings.rank_for(0.5, Settings.TIER_ARCHERY) == 2
		and Settings.rank_for(0.25, Settings.TIER_ARCHERY) == 3 and Settings.rank_for(0.0, Settings.TIER_ARCHERY) == 4, "okçuluk madalya eşikleri yanlış")
	_check(Settings.rank_for(5.0, Settings.TIER_BASKET) == 1 and Settings.rank_for(2.0, Settings.TIER_BASKET) == 2
		and Settings.rank_for(1.0, Settings.TIER_BASKET) == 3 and Settings.rank_for(0.0, Settings.TIER_BASKET) == 4, "basket madalya eşikleri yanlış")
	# Puan: merkez 3, kırmızı 2, mavi 1, dışı 0
	_check(Hesap.arrow_score(Vector2.ZERO) == 3 and Hesap.arrow_score(Vector2(Settings.TARGET_RINGS[1] - 1.0, 0.0)) == 2
		and Hesap.arrow_score(Vector2(0.0, Settings.TARGET_RINGS[2] - 1.0)) == 1 and Hesap.arrow_score(Vector2(Settings.TARGET_RADIUS + 5.0, 0.0)) == 0, "ok puanı yanlış")
	_check(is_equal_approx(Hesap.archery_ratio([3, 3, 3, 3, 3]), 1.0) and Hesap.archery_ratio([0, 0, 0, 0, 0]) == 0.0, "okçuluk oranı yanlış")
	# Yay gerildikçe nişan daralır; gevşek yayda ok aşağı düşer; hep sınırlar içinde
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var wide := 0.0
	var tight := 0.0
	var sum_full := 0
	for k in 600:
		var t := rng.randf() * 60.0
		var loose := Hesap.aim_offset(t, 0.5, 1.0)
		var full := Hesap.aim_offset(t, 1.0, 1.0)
		wide = maxf(wide, absf(loose.x))
		tight = maxf(tight, absf(full.x))
		_check(absf(full.x) <= Settings.AIM_RANGE.x * Settings.AIM_TIGHTEN + 0.01 and absf(full.y) <= Settings.AIM_RANGE.y * Settings.AIM_TIGHTEN + 0.01, "gergin yayda nişan taşıyor")
		sum_full += Hesap.arrow_score(full)
	_check(tight < wide, "yay gerilince nişan daralmıyor")
	_check(Hesap.aim_offset(1.0, 0.0).y > Hesap.aim_offset(1.0, 1.0).y + 10.0 or absf(Hesap.aim_offset(1.0, 0.0).y - Hesap.aim_offset(1.0, 1.0).y) > 10.0, "gevşek yayda düşme yok")
	# Rastgele bırakan çocuk ortalamada orta madalyayı yakalar (hepsi 0 ya da hepsi 3 değil)
	var mean := float(sum_full) / 600.0
	_check(mean > 0.8 and mean < 2.4, "okçuluk puan ortalaması dengesiz: %.2f" % mean)
