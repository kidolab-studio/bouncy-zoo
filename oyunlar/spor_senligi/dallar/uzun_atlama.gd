extends "res://oyunlar/spor_senligi/dallar/dal.gd"
# Uzun atlama (HOLD_RELEASE): yandan görünen pist, tahta ve kum havuzu; arkada tribün.
# Çocuk ekrana basılı tutunca sporcu koşmaya başlar ve hızlanır (başının üstünde hız şeridi dolar). Parmak kalkınca
# yavaşlar ama tahtaya koşmaya devam eder; yeniden basınca yine hızlanır. Sporcu hep tahtada sıçrar (faul yok).
# Tahtadan önceki parlak şeritte bırakmak "tam zamanında" sayılır (ışıltı, daha uzun atlayış). Kuma iner, iz kalır,
# arkadaşlar sevinir. ayarlar.gd EVENTS deneme sayısı kadar atlar; en iyi atlayış dalın sonucudur (rekor değeri 0..1).
# Uzunluk ve yay hesap.gd'de.

enum Phase { READY, RUN, AIR, LANDED, DONE }

const SAND := Color("ffe2a0")
const SAND_DARK := Color("e8bf6a")
const ZONE := Color("ffe14d")

var phase: Phase = Phase.DONE
var attempt: int = 0                   # kaçıncı deneme (0'dan)
var results: Array[float] = []         # biten denemelerin oranları
var marks: Array[float] = []           # kumdaki izler (x)
var speed: float = 0.0
var holding: bool = false
var perfect: bool = false              # bu denemede şeritte bırakıldı
var ratio: float = 0.0                 # havadaki atlayışın oranı

var _flight: float = 0.0               # havada geçen oran (0..1)


func _begin() -> void:
	attempt = 0
	results.clear()
	marks.clear()
	_ready_attempt()


## Parlak şeridin uzunluğu (düzeye göre)
func zone() -> float:
	return Settings.LEVEL_ZONE[level]


func attempts() -> int:
	return int(Settings.EVENTS["uzun_atlama"]["attempts"])


func best() -> float:
	var out := 0.0
	for r in results:
		out = maxf(out, r)
	return out


# Sporcu koşu başlangıcında bekler
func _ready_attempt() -> void:
	phase = Phase.READY
	speed = 0.0
	holding = false
	perfect = false
	athlete.position = Vector2(Settings.RUN_START_X, Settings.GROUND_Y)
	athlete.run_amount = 0.0
	athlete.air_lean = 0.0
	athlete.eager = false
	athlete.unwatch()
	_stands.watch(to_global(athlete.position))


# --- Dokunma ---

func touch_down(_point: Vector2) -> bool:
	if phase == Phase.READY:
		phase = Phase.RUN
		speed = Settings.JOG_SPEED
		athlete.eager = true
	if phase != Phase.RUN:
		return false
	holding = true
	perfect = false
	return true


func touch_up(_point: Vector2) -> void:
	if phase != Phase.RUN or not holding:
		return
	holding = false
	if Hesap.in_zone(athlete.position.x, zone()):
		perfect = true
		effects.sparkle(to_screen(athlete.position + Vector2(0.0, -Settings.ATHLETE_SIZE * 0.5)), 160.0)
		sounds.play("temiz", 1.1)


func cancel() -> void:
	holding = false


func stop() -> void:
	super.stop()
	phase = Phase.DONE
	holding = false


func hint() -> Dictionary:
	if phase == Phase.READY:
		return IpucuEli.basili_tut(to_screen(athlete.position + Vector2(0.0, -Settings.ATHLETE_SIZE * 0.45)))
	return {}


# --- Koşu, sıçrayış, iniş ---

func _tick(delta: float) -> void:
	match phase:
		Phase.RUN:
			speed = Hesap.run_speed(speed, holding, delta)
			athlete.position.x += speed * delta
			athlete.run_amount = 0.35 + 0.65 * Hesap.speed_ratio(speed)
			if athlete.position.x >= Settings.BOARD_X:
				_take_off()
		Phase.AIR:
			_flight = minf(_flight + delta / Hesap.flight_time(ratio), 1.0)
			athlete.position = Hesap.flight_point(ratio, _flight)
			athlete.air_lean = lerpf(-0.2, 0.3, _flight)
			if _flight >= 1.0:
				_land()


func _on_step() -> void:
	if phase != Phase.RUN:
		return
	sounds.play("kosu", randf_range(0.9, 1.15))
	effects.puff(to_screen(athlete.position + Vector2(-20.0, 0.0)), 70.0, 4)


func _take_off() -> void:
	athlete.position.x = Settings.BOARD_X
	ratio = Hesap.jump_ratio(speed, perfect)
	phase = Phase.AIR
	_flight = 0.0
	athlete.run_amount = 0.0
	sounds.play("zipla", lerpf(0.95, 1.1, ratio))


func _land() -> void:
	phase = Phase.LANDED
	athlete.air_lean = 0.0
	athlete.eager = false
	var at := athlete.position
	marks.append(at.x)
	results.append(ratio)
	sounds.play("kum")
	effects.bits(to_screen(at), 260.0, SAND_DARK, 10)
	effects.puff(to_screen(at), 160.0, 12)
	var great := perfect or ratio >= 0.75
	athlete.cheer()
	_stands.cheer(great)
	_stands.watch(to_global(at))
	if great:
		sounds.play("alkis")
		effects.stars(to_screen(at + Vector2(0.0, -Settings.ATHLETE_SIZE * 0.6)), 140.0)
	# Konuş: kısa çömelme
	var squash := athlete.create_tween()
	squash.tween_property(athlete, "scale", Vector2(1.15, 0.85), 0.08)
	squash.tween_property(athlete, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not await _wait(Settings.LANDED_TIME):
		return
	attempt += 1
	if attempt >= attempts():
		phase = Phase.DONE
		finished.emit({"value": best(), "great": best() >= 0.75})
		return
	# Sıradaki deneme: sporcu kumdan kaybolur, koşu başlangıcında belirir
	var my_run := _run_id
	await athlete.enter(0.25).finished
	if my_run != _run_id:
		return
	athlete.scale = Vector2.ONE
	athlete.modulate.a = 1.0
	_ready_attempt()
	athlete.come_out(0.3)
	sounds.play("pop")


# --- Çizim ---

func _draw_ground() -> void:
	var track := _draw_track(Settings.SAND_START + 10.0)
	var track_top := track.x
	var track_bottom := track.y
	# Parlak şerit: tahtaya doğru oklar; sporcu içindeyken daha parlak
	var zone := Rect2(Settings.BOARD_X - zone(), track_top + 8.0, zone(), track_bottom - track_top - 22.0)
	var inside := phase == Phase.RUN and Hesap.in_zone(athlete.position.x, zone())
	var pulse := 0.35 + 0.2 * sin(_time * 6.0)
	_ground.draw_rect(zone, Color(ZONE, 0.85 if inside else pulse))
	var arrow := zone.size.y * 0.35
	var x := zone.position.x + 22.0
	while x < zone.end.x - 10.0:
		var cy := zone.get_center().y
		_ground.draw_polyline(PackedVector2Array([Vector2(x - arrow * 0.6, cy - arrow), Vector2(x, cy), Vector2(x - arrow * 0.6, cy + arrow)]),
			Color(1, 1, 1, 0.9), 6.0)
		x += 44.0
	# Kum havuzu: tahta kenarlı
	var pit := Rect2(Settings.SAND_START, track_top - 6.0, Settings.SAND_END - Settings.SAND_START, track_bottom - track_top + 12.0)
	_ground.draw_rect(pit.grow(8.0), Color("b07a4a"))
	_ground.draw_rect(pit, SAND)
	for k in 26:
		var p := pit.position + Vector2(fmod(k * 137.0, pit.size.x), fmod(k * 53.0, pit.size.y))
		_ground.draw_circle(p, 3.0, SAND_DARK)
	_ground.draw_rect(pit.grow(8.0), OUT, false, 3.0)
	# Rekor bayrağı (kayıtlı rekor): kumda yıldızlı altın bayrak
	if record >= 0.0:
		draw_flag(_ground, Vector2(Settings.BOARD_X + Hesap.jump_length(record), track_top + 4.0), GOLD, true)
	# İzler: her inişte kumda koyu iki çukur; en iyisinin yanında sporcunun renginde küçük bayrak
	for m in marks:
		for side in [-1.0, 1.0]:
			_ground.draw_set_transform(Vector2(m + side * 16.0, Settings.GROUND_Y + 6.0), 0.0, Vector2(1.0, 0.45))
			_ground.draw_circle(Vector2.ZERO, 18.0, SAND_DARK)
		_ground.draw_set_transform(Vector2.ZERO)
	if not results.is_empty():
		draw_flag(_ground, Vector2(marks[results.find(best())], Settings.GROUND_Y + 30.0), athlete.data.skin_color, false)
	# Tahta
	var board := Rect2(Settings.BOARD_X - Settings.BOARD_WIDTH, track_top + 4.0, Settings.BOARD_WIDTH, track_bottom - track_top - 18.0)
	_ground.draw_rect(board, Color.WHITE)
	_ground.draw_rect(board, OUT, false, 3.0)


func _draw_hud() -> void:
	# Deneme noktaları (üstte ortada): biten denemeler altın, sıradaki nabız gibi atar
	var filled := []
	for r in results:
		filled.append(true)
	_draw_dots(attempts(), filled, GOLD, attempt if phase != Phase.DONE else -1)
	# Hız şeridi: koşarken sporcunun başının üstünde
	if phase != Phase.RUN:
		return
	var size := Settings.SPEED_BAR
	var at := athlete.position + Vector2(-size.x / 2.0, -Settings.ATHLETE_SIZE * 1.12)
	var bar := Rect2(at, size)
	var fill := Hesap.speed_ratio(speed)
	_hud.draw_rect(bar.grow(3.0), OUT)
	_hud.draw_rect(bar, Color(1, 1, 1, 0.9))
	if fill > 0.0:
		var color := Color("5cc95c").lerp(Color("ffd23f"), fill * 2.0) if fill < 0.5 else Color("ffd23f").lerp(Color("ff8a3d"), fill * 2.0 - 1.0)
		_hud.draw_rect(Rect2(at, Vector2(size.x * fill, size.y)), color)
	if perfect:
		_hud.draw_circle(bar.end + Vector2(18.0, -size.y / 2.0), 12.0, Color("ffe14d"))
