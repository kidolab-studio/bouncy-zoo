extends "res://oyunlar/spor_senligi/dallar/yaris.gd"
# Kayak (STEER, yarış): karlı tepe; sporcu ve üç rakip kayakçı yan yana, derinlikte farklı yüksekliklerde kayar (arkadaki
# kayakçı küçük, öndeki büyük). Kamera sporcuyu izler; arkada karlı dağlar ve çam ağaçları daha yavaş akar (derinlik);
# tribün yok. Yeşil ışıkta kayış kendiliğinden başlar; parmağı yukarı aşağı sürüklemek kayakçıyı o yüksekliğe götürür
# (yukarısı arka şerit, aşağısı ön şerit). Bayrak kapıları (iki direk, aralarında açıklık) farklı yüksekliklerde gelir;
# kayakçı kapının içinden geçerse kapı parlar, yıldız ve kısa bir hızlanma (SKI_BOOST) kazanır; kaçırırsa kapı sallanır
# ve hafif yavaşlar (ceza yok). Bitiş çizgisini ilk geçen birinci olur; sıra, kendinden önce bitiren rakip sayısıdır
# (yaris.gd). Kapılar ve geçiş hesap.gd'de (ski_gates, through_gate, gate_distance).

enum Phase { READY, SKI, DONE }

const SNOW := Color("f4f8ff")
const SNOW_SHADE := Color("dbe8f8")
const MOUNTAIN := Color("a9b8e8")
const MOUNTAIN_DARK := Color("8a9ad6")
const PINE := Color("3fa86a")
const PINE_DARK := Color("2f8452")
const FLAG_COLORS: Array[Color] = [Color("ff5a6e"), Color("4f9df0")]
const SKY_SNOW_TOP := Color("b8d8ff")
const SKY_SNOW_BOTTOM := Color("eef5ff")

var phase: Phase = Phase.DONE
var dist: float = 0.0                  # pistte gidilen yol
var skier_y: float = 0.0
var target_y: float = 0.0
var boost: float = 0.0                 # kapılardan kazanılan hızlanma (SKI_MISS .. 1)
var gates: Array[float] = []           # kapıların yükseklikleri
var results: Array[bool] = []          # geçilen kapılar

var _gate_rng := RandomNumberGenerator.new()
var _flash := {}                       # kapı → parlama / sallanma zamanı
var _spray: float = 0.0
var _wx: float = 0.0                   # sporcunun dünya x'i


class Skis extends Node2D:
	# Kayaklar: sporcunun gövde tuvalinde (256), ayaklarının altında; uçları öne (sağa) kıvrık
	func _draw() -> void:
		var out := Color("3b2f6b")
		for k in 2:
			var y := 242.0 + k * 9.0
			var ski := PackedVector2Array([Vector2(10, y), Vector2(220, y), Vector2(240, y - 12.0), Vector2(250, y - 14.0),
				Vector2(244, y - 4.0), Vector2(226, y + 7.0), Vector2(10, y + 7.0)])
			draw_colored_polygon(ski, Color("ff8a3d") if k == 0 else Color("ffb347"))
			ski.append(ski[0])
			draw_polyline(ski, out, 4.0, true)


func _ref_time() -> float:
	return Settings.REF_TIME["kayak"]


func _begin_race() -> void:
	_stands.visible = false
	_gate_rng.randomize()
	gates = Hesap.ski_gates(_gate_rng)
	results.clear()
	_flash.clear()
	dist = 0.0
	boost = 0.0
	course_length = Hesap.ski_length()
	_wx = course_start
	skier_y = Settings.GATE_LANES[1]
	target_y = skier_y
	athlete.add_body_overlay(Skis.new())
	athlete.eager = true
	_place_skier()
	phase = Phase.READY


func _dress_rival(node: Animal, _pick: Dictionary) -> void:
	node.add_body_overlay(Skis.new())


func player_x() -> float:
	return _wx


## Kapının yarı açıklığı (düzeye göre)
func gate_half() -> float:
	return Settings.LEVEL_GATE_HALF[level]


func passed() -> int:
	return results.count(true)


## Sıradaki kapı (henüz geçilmemiş; yoksa -1)
func next_gate() -> int:
	return results.size() if results.size() < gates.size() else -1


## Kapının ekrandaki x'i
func gate_x(i: int) -> float:
	return screen_x(course_start + Hesap.gate_distance(i))


## Pistin şu anki hızı (düzeye göre; kapılardan kazanılan hızlanma eklenir)
func speed() -> float:
	return Settings.LEVEL_SKI_SPEED[level] * (1.0 + Settings.SKI_BOOST * boost)


func touch_down(point: Vector2) -> bool:
	if phase == Phase.DONE or not racing:
		return false
	steer_to(to_local(point).y)
	return true


func touch_move(point: Vector2) -> void:
	if phase == Phase.SKI:
		steer_to(to_local(point).y)


## Kayakçı bu yüksekliğe döner (şeritle sınırlı)
func steer_to(y: float) -> void:
	target_y = clampf(y, Settings.SKI_TOP, Settings.SKI_BOTTOM)


func stop() -> void:
	super.stop()
	phase = Phase.DONE


func hint() -> Dictionary:
	if phase == Phase.DONE or race_state == RaceState.OVER:
		return {}
	var i := next_gate()
	var to_y: float = gates[i] if i >= 0 else skier_y
	if phase == Phase.SKI and absf(to_y - skier_y) < gate_half() * 0.5:
		return {}
	var from := to_screen(Vector2(athlete.position.x, skier_y - Settings.ATHLETE_SIZE * 0.4 * scale_at(skier_y)))
	return IpucuEli.surukle(from, from + Vector2(0.0, to_y - skier_y))


func _tick_event(delta: float) -> void:
	for k in _flash.keys():
		_flash[k] -= delta
		if _flash[k] <= 0.0:
			_flash.erase(k)
	if racing and phase == Phase.READY:
		phase = Phase.SKI
	if phase != Phase.SKI:
		return
	var before := dist
	boost = move_toward(boost, 0.0, Settings.SKI_BOOST_DECAY * delta)
	dist += speed() * delta
	_wx = course_start + dist
	var old_y := skier_y
	skier_y = lerpf(skier_y, target_y, 1.0 - exp(-Settings.SKI_STEER * delta))
	var vy := (skier_y - old_y) / maxf(delta, 0.001)
	athlete.air_lean = clampf(vy * 0.0012, -0.25, 0.25)
	_spray += absf(vy) * delta
	if _spray > 40.0:
		_spray = 0.0
		effects.puff(to_screen(Vector2(athlete.position.x - 30.0, skier_y)), 90.0, 4)
		sounds.play("kar", randf_range(0.9, 1.1))
	_place_skier()
	# Kapı geçişi: kapı kayakçının hizasına geldiğinde
	var i := next_gate()
	if i >= 0 and before < Hesap.gate_distance(i) and dist >= Hesap.gate_distance(i):
		var ok := Hesap.through_gate(skier_y, gates[i], gate_half())
		results.append(ok)
		_flash[i] = 0.6
		if ok:
			boost = minf(boost + Settings.SKI_BOOST_GAIN, 1.0)
			sounds.play("super", randf_range(0.95, 1.1))
			effects.sparkle(to_screen(Vector2(athlete.position.x, gates[i] - 40.0)), 170.0)
			athlete.cheer()
		else:
			boost = Settings.SKI_MISS
			sounds.play("kar", 0.8)
	if dist >= Hesap.ski_length():
		phase = Phase.DONE
		athlete.air_lean = 0.0
		athlete.eager = false
		effects.puff(to_screen(Vector2(athlete.position.x + 30.0, skier_y)), 180.0, 12)
		sounds.play("kar")
		player_finished()


func _place_skier() -> void:
	athlete.position = Vector2(screen_x(_wx), skier_y)
	athlete.scale = Vector2.ONE * scale_at(skier_y)
	athlete.z_index = z_at(skier_y)


# Rakip: kendi şeridinde hafifçe sağa sola salınarak kayar (kapılara girmez; hızı yarış tabanının zaman eğrisi belirler)
func _pose_rival(r: Dictionary, wx: float, _delta: float) -> void:
	var node: Node2D = r["node"]
	var lane: int = r["lane"]
	var y := lane_y(lane) + 8.0 * sin(_time * 1.3 + float(r["phase"]))
	node.position = Vector2(screen_x(wx), y)
	node.scale = Vector2.ONE * scale_at(y)
	node.air_lean = 0.12 * sin(_time * 1.3 + float(r["phase"]) + 1.0) if not r["done"] else 0.0
	node.run_amount = 0.0


# --- Çizim ---

func _draw() -> void:
	_draw_sky(SKY_SNOW_TOP, SKY_SNOW_BOTTOM)
	# Tribün yok: gökyüzü kara kadar iner
	draw_rect(Rect2(screen.position.x, Settings.STAND_TOP, screen.size.x, 440.0 - Settings.STAND_TOP), SKY_SNOW_BOTTOM)


func _draw_ground() -> void:
	var left := screen.position.x - 10.0
	var right := screen.end.x + 10.0
	# Uzak dağlar (çok yavaş akar)
	var far := cam_x * 0.08
	var x := left - fmod(far, 420.0) - 420.0
	while x < right + 420.0:
		var peak := Vector2(x + 210.0, 210.0 + 40.0 * sin(x * 0.01))
		_ground.draw_colored_polygon(PackedVector2Array([Vector2(x, 440), peak, Vector2(x + 420.0, 440)]), MOUNTAIN)
		_ground.draw_colored_polygon(PackedVector2Array([peak, peak + Vector2(-48, 52), peak + Vector2(-14, 40), peak + Vector2(10, 56), peak + Vector2(46, 48)]), Color.WHITE)
		x += 420.0
	# Kar pisti: ekranın altına kadar
	_ground.draw_rect(Rect2(left, 420.0, right - left, screen.end.y - 410.0), SNOW)
	_ground.draw_line(Vector2(left, 420.0), Vector2(right, 420.0), SNOW_SHADE, 6.0)
	# Arkadaki çamlar (yarı hızda akar)
	var mid := cam_x * 0.5
	x = left - fmod(mid, 190.0) - 190.0
	while x < right + 190.0:
		_pine(Vector2(x + 60.0, 440.0), 0.8)
		x += 190.0
	# Pistte şerit izleri (kayak izi çizgileri, öne doğru kalınlaşır) ve mesafe işaretleri
	for i in Settings.LANES:
		var y := Hesap.lane_edge(i + 1) - 4.0
		_ground.draw_line(Vector2(left, y), Vector2(right, y), SNOW_SHADE, 2.0 + 2.5 * lane_scale(i))
	_draw_ticks(_ground, Color(SNOW_SHADE, 0.9), 220.0)
	_draw_slanted_line(_ground, course_start - 60.0, Color("ff5a6e"), 5.0)
	# Bitiş: dama desenli çizgi, üst ucunda altın bayrak (alttaki bayrak önde çizilir)
	_draw_cross_line(_ground, finish_x() - 12.0)
	var ref_y := Hesap.lane_edge(Settings.LANES / 2)
	var top := Hesap.lane_edge(0)
	draw_flag(_ground, Vector2(screen_x(finish_x()) + (ref_y - top) * Settings.FINISH_SLANT + 20.0, top), GOLD, true)
	# Kayakçının arkasında kalan kapı direkleri
	_draw_gates(_ground, true)


func _draw_front() -> void:
	_draw_gates(_front, false)
	var ref_y := Hesap.lane_edge(Settings.LANES / 2)
	var bottom := Hesap.lane_edge(Settings.LANES)
	draw_flag(_front, Vector2(screen_x(finish_x()) + (ref_y - bottom) * Settings.FINISH_SLANT + 20.0, bottom), GOLD, true)


func _pine(foot: Vector2, s: float) -> void:
	_ground.draw_rect(Rect2(foot + Vector2(-6, -14) * s, Vector2(12, 16) * s), Color("8a5a2c"))
	for k in 3:
		var w := (46.0 - k * 10.0) * s
		var y := foot.y - (12.0 + k * 22.0) * s
		_ground.draw_colored_polygon(PackedVector2Array([Vector2(foot.x - w, y), Vector2(foot.x, y - 38.0 * s), Vector2(foot.x + w, y)]),
			PINE if k % 2 == 0 else PINE_DARK)
	_ground.draw_colored_polygon(PackedVector2Array([foot + Vector2(-10, -84) * s, foot + Vector2(0, -98) * s, foot + Vector2(10, -84) * s]), Color.WHITE)


# Kapılar: her kapı iki direk (gate_y ± gate_half); kayakçıdan geride (yukarıda) kalan direkler arkada, önde kalanlar
# önde çizilir. Geçilen kapı altın parlar, kaçan kapı sallanır. Direk boyu derinlikle (şeridin boyuyla) değişir.
func _draw_gates(ci: Node2D, behind: bool) -> void:
	for i in gates.size():
		var gx := gate_x(i)
		if gx < screen.position.x - 80.0 or gx > screen.end.x + 80.0:
			continue
		var gy := gates[i]
		var k := scale_at(gy) / 0.85
		var color := FLAG_COLORS[i % 2]
		if behind:
			# Kapının açıklığı: iki direk arasında karda renkli şerit (geçilecek yer)
			var band := Rect2(gx - 16.0 * k, gy - gate_half(), 32.0 * k, gate_half() * 2.0)
			ci.draw_rect(band, Color(color, 0.22))
			ci.draw_line(band.position, band.position + Vector2(0, band.size.y), Color(color, 0.5), 3.0)
			ci.draw_line(band.position + Vector2(band.size.x, 0), band.end, Color(color, 0.5), 3.0)
		var done := i < results.size()
		if done and results[i]:
			color = GOLD
		var wobble := 0.0
		if _flash.has(i) and done and not results[i]:
			wobble = 0.25 * sin(_flash[i] * 40.0) * _flash[i]
		for side in [-1.0, 1.0]:
			var base := Vector2(gx, gy + side * gate_half())
			if (base.y < skier_y) != behind:
				continue
			var top := base + Vector2.from_angle(-PI / 2.0 + wobble) * 92.0 * k
			ci.draw_line(base, top, OUT, 7.0 * k)
			ci.draw_line(base, top, Color.WHITE, 3.0 * k)
			var flag := PackedVector2Array([top, top + Vector2(38, 14).rotated(wobble) * k, top + Vector2(0, 30).rotated(wobble) * k])
			ci.draw_colored_polygon(flag, color)
			flag.append(flag[0])
			ci.draw_polyline(flag, OUT, 3.0)
			if done and results[i] and _flash.has(i):
				Cizim.daire(ci, top + Vector2(14, 15) * k, 22.0 * _flash[i] * k, Color(1, 1, 0.7, 0.5))


func _draw_event_hud() -> void:
	# Kapılar (barın altında): geçilen altın, kaçan soluk, sıradaki nabız gibi atar; hızlanma varken yanında alev
	var count := gates.size()
	var gap := 24.0
	for i in count:
		var c := Vector2(640.0 + (i - (count - 1) / 2.0) * gap, 104.0)
		Cizim.daire(_hud, c, 9.0, Color(1, 1, 1, 0.7))
		if i < results.size():
			Cizim.daire(_hud, c, 6.5, GOLD if results[i] else Color(OUT, 0.25))
		elif i == results.size() and phase != Phase.DONE:
			Cizim.daire(_hud, c, 3.0 + 1.5 * sin(_time * 5.0), Color(OUT, 0.5))
		_hud.draw_arc(c, 9.0, 0.0, TAU, 16, OUT, 2.0)
