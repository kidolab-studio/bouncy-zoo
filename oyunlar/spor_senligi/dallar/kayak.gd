extends "res://oyunlar/spor_senligi/dallar/dal.gd"
# Kayak (STEER): karlı tepe; yandan görünen pist sola akar, kayakçı ekranın solunda kayar. Arkada karlı dağlar ve çam
# ağaçları daha yavaş akar (derinlik); tribün yok. Çocuk ekrana ilk dokununca kayış başlar; parmağı yukarı aşağı
# sürüklemek kayakçıyı o yüksekliğe götürür (yukarısı arka şerit, aşağısı ön şerit; önde kayakçı biraz büyük). Bayrak
# kapıları (iki direk, aralarında açıklık) farklı yüksekliklerde gelir; kayakçı kapının içinden geçerse kapı parlar,
# yıldız; kaçarsa kapı yalnızca sallanır (ceza yok). Bitiş takının altından geçince dal biter. Sonuç: geçilen kapı sayısı
# (rekor: üstteki noktalarda bayrak). Kapılar ve geçiş hesap.gd'de (ski_gates, through_gate, gate_distance).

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
var gates: Array[float] = []           # kapıların yükseklikleri
var results: Array[bool] = []          # geçilen kapılar

var _rng := RandomNumberGenerator.new()
var _flash := {}                       # kapı → parlama / sallanma zamanı
var _spray: float = 0.0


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


func _begin() -> void:
	_stands.visible = false
	_rng.randomize()
	gates = Hesap.ski_gates(_rng)
	results.clear()
	_flash.clear()
	dist = 0.0
	skier_y = Settings.GATE_LANES[1]
	target_y = skier_y
	athlete.add_body_overlay(Skis.new())
	athlete.eager = true
	_place_skier()
	phase = Phase.READY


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
	return Settings.SKIER_X + Hesap.gate_distance(i) - dist


func touch_down(point: Vector2) -> bool:
	if phase == Phase.DONE:
		return false
	if phase == Phase.READY:
		phase = Phase.SKI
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
	if phase == Phase.DONE:
		return {}
	var i := next_gate()
	var to_y: float = gates[i] if i >= 0 else skier_y
	if phase == Phase.SKI and absf(to_y - skier_y) < gate_half() * 0.5:
		return {}
	var from := to_screen(Vector2(Settings.SKIER_X, skier_y - Settings.ATHLETE_SIZE * 0.4))
	return IpucuEli.surukle(from, from + Vector2(0.0, to_y - skier_y))


func _tick(delta: float) -> void:
	for k in _flash.keys():
		_flash[k] -= delta
		if _flash[k] <= 0.0:
			_flash.erase(k)
	if phase != Phase.SKI:
		return
	var before := dist
	dist += Settings.LEVEL_SKI_SPEED[level] * delta
	var old_y := skier_y
	skier_y = lerpf(skier_y, target_y, 1.0 - exp(-Settings.SKI_STEER * delta))
	var vy := (skier_y - old_y) / maxf(delta, 0.001)
	athlete.air_lean = clampf(vy * 0.0012, -0.25, 0.25)
	_spray += absf(vy) * delta
	if _spray > 40.0:
		_spray = 0.0
		effects.puff(to_screen(Vector2(Settings.SKIER_X - 40.0, skier_y)), 90.0, 4)
		sounds.play("kar", randf_range(0.9, 1.1))
	_place_skier()
	# Kapı geçişi: kapı kayakçının hizasına geldiğinde
	var i := next_gate()
	if i >= 0 and before < Hesap.gate_distance(i) and dist >= Hesap.gate_distance(i):
		var ok := Hesap.through_gate(skier_y, gates[i], gate_half())
		results.append(ok)
		_flash[i] = 0.6
		if ok:
			sounds.play("super", randf_range(0.95, 1.1))
			effects.sparkle(to_screen(Vector2(Settings.SKIER_X, gates[i] - 60.0)), 170.0)
			athlete.cheer()
		else:
			sounds.play("kar", 0.8)
	if dist >= Hesap.ski_length():
		phase = Phase.DONE
		athlete.air_lean = 0.0
		athlete.eager = false
		effects.puff(to_screen(Vector2(Settings.SKIER_X + 30.0, skier_y)), 180.0, 12)
		sounds.play("kar")
		var count := passed()
		_finish(count, count >= int(Settings.GATES * 0.7))


func _place_skier() -> void:
	var depth := (skier_y - Settings.SKI_TOP) / (Settings.SKI_BOTTOM - Settings.SKI_TOP)
	athlete.position = Vector2(Settings.SKIER_X, skier_y)
	athlete.scale = Vector2.ONE * lerpf(0.82, 1.02, depth)


# --- Çizim ---

func _draw() -> void:
	_draw_sky(SKY_SNOW_TOP, SKY_SNOW_BOTTOM)
	# Tribün yok: gökyüzü kara kadar iner
	draw_rect(Rect2(screen.position.x, Settings.STAND_TOP, screen.size.x, 440.0 - Settings.STAND_TOP), SKY_SNOW_BOTTOM)


func _draw_ground() -> void:
	var left := screen.position.x - 10.0
	var right := screen.end.x + 10.0
	# Uzak dağlar (çok yavaş akar)
	var far := dist * 0.08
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
	var mid := dist * 0.5
	x = left - fmod(mid, 190.0) - 190.0
	while x < right + 190.0:
		_pine(Vector2(x + 60.0, 440.0), 0.8)
		x += 190.0
	# Kar üstünde hafif izler (pistle aynı hızda)
	var near := fmod(dist, 160.0)
	for row in 4:
		var y := 470.0 + row * 60.0
		x = left - near + row * 40.0
		while x < right:
			_ground.draw_line(Vector2(x, y), Vector2(x + 60.0, y), SNOW_SHADE, 3.0)
			x += 160.0
	# Kayakçının arkasında kalan kapı direkleri ve bitiş direği
	_draw_gates(_ground, true)


func _draw_front() -> void:
	_draw_gates(_front, false)


func _pine(foot: Vector2, s: float) -> void:
	_ground.draw_rect(Rect2(foot + Vector2(-6, -14) * s, Vector2(12, 16) * s), Color("8a5a2c"))
	for k in 3:
		var w := (46.0 - k * 10.0) * s
		var y := foot.y - (12.0 + k * 22.0) * s
		_ground.draw_colored_polygon(PackedVector2Array([Vector2(foot.x - w, y), Vector2(foot.x, y - 38.0 * s), Vector2(foot.x + w, y)]),
			PINE if k % 2 == 0 else PINE_DARK)
	_ground.draw_colored_polygon(PackedVector2Array([foot + Vector2(-10, -84) * s, foot + Vector2(0, -98) * s, foot + Vector2(10, -84) * s]), Color.WHITE)


# Kapılar: her kapı iki direk (gate_y ± GATE_HALF); kayakçıdan geride (yukarıda) kalan direkler arkada, önde kalanlar
# önde çizilir. Geçilen kapı altın parlar, kaçan kapı sallanır.
func _draw_gates(ci: Node2D, behind: bool) -> void:
	for i in gates.size():
		var gx := gate_x(i)
		if gx < screen.position.x - 80.0 or gx > screen.end.x + 80.0:
			continue
		var gy := gates[i]
		var color := FLAG_COLORS[i % 2]
		if behind:
			# Kapının açıklığı: iki direk arasında karda renkli şerit (geçilecek yer)
			var band := Rect2(gx - 16.0, gy - gate_half(), 32.0, gate_half() * 2.0)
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
			var top := base + Vector2.from_angle(-PI / 2.0 + wobble) * 92.0
			ci.draw_line(base, top, OUT, 7.0)
			ci.draw_line(base, top, Color.WHITE, 3.0)
			var flag := PackedVector2Array([top, top + Vector2(38, 14).rotated(wobble), top + Vector2(0, 30).rotated(wobble)])
			ci.draw_colored_polygon(flag, color)
			flag.append(flag[0])
			ci.draw_polyline(flag, OUT, 3.0)
			if done and results[i] and _flash.has(i):
				ci.draw_circle(top + Vector2(14, 15), 22.0 * _flash[i], Color(1, 1, 0.7, 0.5))
	# Bitiş: karda dama desenli çizgi, iki ucunda altın bayraklı direk
	var fx := Settings.SKIER_X + Hesap.ski_length() - dist
	if fx > screen.end.x + 120.0:
		return
	var y0 := Settings.SKI_TOP - 30.0
	var y1 := Settings.SKI_BOTTOM + 40.0
	if behind:
		var y := y0
		var row := 0
		while y < y1:
			for j in 2:
				ci.draw_rect(Rect2(fx - 12.0 + j * 12.0, y, 12.0, minf(12.0, y1 - y)), Color.WHITE if (row + j) % 2 == 0 else OUT)
			y += 12.0
			row += 1
	for y in [y0, y1]:
		if (y < skier_y) == behind:
			draw_flag(ci, Vector2(fx, y), GOLD, true)


func _draw_hud() -> void:
	var filled := []
	for ok in results:
		filled.append(ok)
	var record_at := int(record) - 1 if record > 0.0 else -1
	_draw_dots(gates.size(), filled, GOLD, results.size() if phase != Phase.DONE else -1, record_at)
