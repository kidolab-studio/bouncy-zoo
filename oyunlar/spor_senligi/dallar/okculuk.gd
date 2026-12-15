extends "res://oyunlar/spor_senligi/dallar/dal.gd"
# Okçuluk (HOLD_RELEASE): çimenlik alan; solda yaylı sporcu, sağda üç halkalı hedef tahtası, arkada tribün.
# Çocuk ekrana basılı tutunca yay gerilir; hedefin üstünde bir nişan gezinir (yay gevşekken geniş, gerildikçe dar).
# Parmağı kaldırınca ok nişanın bulunduğu yere uçar: sarı halka 3, kırmızı 2, mavi 1 puan, hedefi ıskalarsa 0 (ceza yok).
# Yarım gerilmeyen yayda ok aşağı düşer. ayarlar.gd EVENTS deneme sayısı kadar ok atılır; sonuç toplam puanın oranı
# (0..1; rekor değeri), madalya oranına göre (ayarlar.gd TIER_ARCHERY). Nişan ve puan hesabı hesap.gd'de.

enum Phase { READY, DRAW, FLY, REST, DONE }

const WOOD := Color("8a5a2c")
const WOOD_LIGHT := Color("b07a4a")
const RING_COLORS: Array[Color] = [Color("ffd23f"), Color("ff5a6e"), Color("4f9df0")]
const SCORE_COLORS: Array[Color] = [Color("c6bfe0"), Color("4f9df0"), Color("ff5a6e"), Color("ffd23f")]
const GREAT_RATIO := 0.6

var phase: Phase = Phase.DONE
var shot: int = 0                      # kaçıncı ok (0'dan)
var scores: Array[int] = []            # atılan okların puanları
var pull: float = 0.0                  # yayın gerilmesi 0..1

var _stuck: Array[Dictionary] = []     # hedefe saplanan oklar: {"head": Vector2, "angle": float}
var _arrow_from := Vector2.ZERO
var _arrow_to := Vector2.ZERO
var _arrow_t: float = 0.0
var _arrow_offset := Vector2.ZERO      # uçan okun hedef ortasına göre yeri


func _begin() -> void:
	shot = 0
	scores.clear()
	_stuck.clear()
	athlete.position = Vector2(Settings.ARCHER_X, Settings.GROUND_Y)
	_stands.watch(to_global(Settings.TARGET))
	_ready_shot()


## Hedefin arkasında tribünde kimse oturmaz
func _stand_gaps() -> Array[float]:
	return [Settings.TARGET.x]


func attempts() -> int:
	return int(Settings.EVENTS["okculuk"]["attempts"])


func ratio() -> float:
	return Hesap.archery_ratio(scores)


## Düzeye göre nişanın hızı
func aim_speed() -> float:
	return Settings.LEVEL_AIM[level]


## Nişanın şimdiki yeri (hedef ortasına göre)
func aim() -> Vector2:
	return Hesap.aim_offset(_time, pull, aim_speed())


## Yayı tutan elin yeri (sporcunun önünde, göğüs hizasında)
func hand() -> Vector2:
	return athlete.position + Vector2(ATHLETE_HAND.x, -Settings.ATHLETE_SIZE * ATHLETE_HAND.y)


const ATHLETE_HAND := Vector2(66.0, 0.46)   # elin sporcudan uzaklığı (x px, boyun oranı)


func _ready_shot() -> void:
	phase = Phase.READY
	pull = 0.0
	athlete.eager = false
	athlete.air_lean = 0.0


# --- Dokunma ---

func touch_down(_point: Vector2) -> bool:
	if phase != Phase.READY:
		return false
	phase = Phase.DRAW
	pull = 0.0
	athlete.eager = true
	sounds.play("pop", 0.8)
	return true


func touch_up(_point: Vector2) -> void:
	if phase == Phase.DRAW:
		_release()


func cancel() -> void:
	if phase == Phase.DRAW:
		_ready_shot()


func stop() -> void:
	super.stop()
	phase = Phase.DONE


func hint() -> Dictionary:
	if phase == Phase.READY and shot == 0:
		return IpucuEli.basili_tut(to_screen(athlete.position + Vector2(0.0, -Settings.ATHLETE_SIZE * 0.45)), 1.6)
	return {}


# --- Atış ---

func _release() -> void:
	_arrow_offset = aim()
	_arrow_from = hand() + Vector2(40.0, 0.0)
	var score := Hesap.arrow_score(_arrow_offset)
	if score > 0:
		_arrow_to = Settings.TARGET + _arrow_offset
	else:
		# Iskaladı: ok hedefin yanından geçip çimene saplanır
		_arrow_to = Vector2(Settings.TARGET.x + clampf(_arrow_offset.x, -200.0, 200.0) + 40.0, Settings.GROUND_Y + 8.0)
	_arrow_t = 0.0
	phase = Phase.FLY
	athlete.eager = false
	sounds.play("atis", randf_range(0.95, 1.1))


func _arrow_point(t: float) -> Vector2:
	return _arrow_from.lerp(_arrow_to, t) + Vector2(0.0, -sin(t * PI) * Settings.ARROW_ARC)


func _tick(delta: float) -> void:
	match phase:
		Phase.DRAW:
			pull = minf(pull + delta / Settings.DRAW_TIME, 1.0)
			athlete.air_lean = -0.05 * pull
		Phase.FLY:
			_arrow_t = minf(_arrow_t + delta / Settings.ARROW_TIME, 1.0)
			if _arrow_t >= 1.0:
				_land()


func _land() -> void:
	phase = Phase.REST
	pull = 0.0
	athlete.air_lean = 0.0
	var score := Hesap.arrow_score(_arrow_offset)
	scores.append(score)
	var head := _arrow_to
	_stuck.append({"head": head, "angle": (_arrow_to - _arrow_point(0.9)).angle()})
	var at := to_screen(head)
	match score:
		3:
			sounds.play("super")
			effects.stars(at, 200.0)
			athlete.cheer()
			_stands.cheer(true)
		2:
			sounds.play("temiz", 1.1)
			effects.sparkle(at, 150.0)
			athlete.cheer()
		1:
			sounds.play("pop", 1.1)
			effects.sparkle(at, 100.0)
		_:
			sounds.play("kum", 1.2)
			effects.puff(at, 80.0, 6)
	await _after_shot()


func _after_shot() -> void:
	if not await _wait(Settings.ARROW_REST):
		return
	shot += 1
	if shot >= attempts():
		phase = Phase.DONE
		var r := ratio()
		_finish(r, r >= GREAT_RATIO, Settings.rank_for(r, Settings.TIER_ARCHERY))
		return
	_ready_shot()


# --- Çizim ---

func _draw_ground() -> void:
	var left := screen.position.x - 10.0
	var right := screen.end.x + 10.0
	var stand_bottom := Settings.STAND_TOP + Settings.STAND_ROWS * Settings.STAND_ROW_HEIGHT
	_ground.draw_rect(Rect2(left, stand_bottom, right - left, screen.end.y - stand_bottom + 10.0), GRASS)
	# Biçilmiş çimen şeritleri
	var x := left - fmod(left, 120.0)
	var k := 0
	while x < right:
		if k % 2 == 0:
			_ground.draw_rect(Rect2(x, stand_bottom, 120.0, screen.end.y - stand_bottom + 10.0), Color(GRASS_DARK, 0.28))
		x += 120.0
		k += 1
	_ground.draw_rect(Rect2(left, Settings.GROUND_Y + 56.0, right - left, screen.end.y - Settings.GROUND_Y), GRASS_DARK)
	# Atış çizgisi
	var line_x := Settings.ARCHER_X + 110.0
	_ground.draw_line(Vector2(line_x, Settings.GROUND_Y - 12.0), Vector2(line_x, Settings.GROUND_Y + 50.0), Color.WHITE, 6.0)
	# Hedefin ayakları ve tahtası
	var c := Settings.TARGET
	var foot_y := Settings.GROUND_Y + 14.0
	for side in [-1.0, 1.0]:
		var top := c + Vector2(side * 36.0, 60.0)
		var foot := Vector2(c.x + side * 84.0, foot_y)
		_ground.draw_line(top, foot, OUT, 16.0)
		_ground.draw_line(top, foot, WOOD_LIGHT, 9.0)
	Cizim.daire(_ground, c, Settings.TARGET_RADIUS + 12.0, OUT)
	Cizim.daire(_ground, c, Settings.TARGET_RADIUS + 7.0, WOOD)
	var rings := Settings.TARGET_RINGS
	for i in range(rings.size() - 1, -1, -1):
		Cizim.daire(_ground, c, rings[i], RING_COLORS[i])
		_ground.draw_arc(c, rings[i], 0.0, TAU, 48, OUT, 3.0)
	Cizim.daire(_ground, c, 5.0, OUT)
	# Saplanan oklar
	for a in _stuck:
		_draw_arrow(_ground, a["head"], a["angle"])


func _draw_front() -> void:
	# Uçan ok
	if phase == Phase.FLY:
		var p := _arrow_point(_arrow_t)
		_draw_arrow(_front, p, (_arrow_point(minf(_arrow_t + 0.03, 1.0)) - _arrow_point(maxf(_arrow_t - 0.03, 0.0))).angle())
	# Yay, kiriş, hazırdaki ok ve yayı tutan el
	var h := hand()
	var span := 76.0
	var bow := PackedVector2Array()
	for i in 13:
		var a := -1.0 + i / 6.0
		bow.append(h + Vector2(30.0 * (1.0 - a * a), a * span))
	_front.draw_polyline(bow, OUT, 11.0, true)
	_front.draw_polyline(bow, WOOD, 6.0, true)
	var nock := h + Vector2(-pull * 54.0, 0.0)
	var string_color := Color(OUT, 0.8)
	_front.draw_line(h + Vector2(0.0, -span), nock, string_color, 2.5)
	_front.draw_line(nock, h + Vector2(0.0, span), string_color, 2.5)
	if phase == Phase.READY or phase == Phase.DRAW:
		_draw_arrow(_front, nock + Vector2(96.0, 0.0), 0.0)
		var skin := athlete.data.skin_color
		Cizim.daire(_front, nock, 13.0, OUT)
		Cizim.daire(_front, nock, 9.5, skin)


# Ok: ucu head, gövdesi angle yönünün tersine uzanır
func _draw_arrow(ci: Node2D, head: Vector2, angle: float) -> void:
	var dir := Vector2.from_angle(angle)
	var tail := head - dir * 96.0
	ci.draw_line(tail, head, OUT, 8.0)
	ci.draw_line(tail, head, WOOD_LIGHT, 4.5)
	var side := dir.orthogonal()
	ci.draw_colored_polygon(PackedVector2Array([head + dir * 14.0, head + side * 7.0, head - side * 7.0]), OUT)
	ci.draw_colored_polygon(PackedVector2Array([head + dir * 9.0, head + side * 4.0, head - side * 4.0]), Color("c6bfe0"))
	for s in [-1.0, 1.0]:
		ci.draw_colored_polygon(PackedVector2Array([tail + dir * 4.0, tail + dir * 26.0 + side * s * 12.0, tail + dir * 34.0, tail + dir * 14.0]),
			Color("ff5a6e") if s < 0.0 else Color.WHITE)


func _draw_hud() -> void:
	# Ok puanları (üstte ortada): atılan ok halka rengiyle, sıradaki nabız gibi atar
	var count := attempts()
	var gap := 72.0
	for i in count:
		var c := Vector2(640.0 + (i - (count - 1) / 2.0) * gap, 70.0)
		Cizim.daire(_hud, c, 26.0, Color(1, 1, 1, 0.75))
		if i < scores.size():
			Cizim.daire(_hud, c, 20.0, SCORE_COLORS[scores[i]])
			for j in scores[i]:
				_hud.draw_colored_polygon(star(c + Vector2((j - (scores[i] - 1) / 2.0) * 12.0, 0.0), 6.0), Color.WHITE)
		elif i == shot and phase != Phase.DONE:
			Cizim.daire(_hud, c, 8.0 + 3.0 * sin(_time * 5.0), Color(OUT, 0.5))
		_hud.draw_arc(c, 26.0, 0.0, TAU, 32, OUT, 3.0)
	# Nişan: yay gerilirken hedefin üstünde gezinir, yarıya kadar soluk, sonra net
	if phase == Phase.DRAW:
		var p := Settings.TARGET + aim()
		var strong := clampf(pull * 2.0, 0.3, 1.0)
		var col := Color(1, 1, 1, strong)
		Cizim.daire(_hud, p, 22.0, Color(OUT, 0.25 * strong))
		_hud.draw_arc(p, 22.0, 0.0, TAU, 32, col, 5.0)
		_hud.draw_arc(p, 22.0, 0.0, TAU, 32, Color(OUT, strong), 1.5)
		for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			_hud.draw_line(p + d * 12.0, p + d * 32.0, col, 4.0)
