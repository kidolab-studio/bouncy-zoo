extends "res://oyunlar/spor_senligi/dallar/dal.gd"
# Uzun atlama (HOLD_RELEASE): yandan görünen pist, tahta ve kum havuzu; arkada tribün.
# Çocuk ekrana basılı tutunca sporcu koşmaya başlar ve hızlanır (başının üstünde hız şeridi dolar). Parmak kalkınca
# yavaşlar ama tahtaya koşmaya devam eder; yeniden basınca yine hızlanır. Sporcu hep tahtada sıçrar (faul yok).
# Tahtadan önceki parlak şeritte bırakmak "tam zamanında" sayılır (ışıltı, daha uzun atlayış). Kuma iner, iz kalır,
# arkadaşlar sevinir. ayarlar.gd EVENTS deneme sayısı kadar atlar; en iyi atlayış dalın sonucudur (rekor değeri 0..1).
# Uzunluk ve yay hesap.gd'de.

enum Phase { READY, RUN, AIR, LANDED, DONE }

const TRACK := Color("e8735a")
const TRACK_DARK := Color("c45a44")
const LINE := Color(1, 1, 1, 0.85)
const GRASS := Color("8fd66a")
const GRASS_DARK := Color("6cbf4c")
const SAND := Color("ffe2a0")
const SAND_DARK := Color("e8bf6a")
const ZONE := Color("ffe14d")
const SKY_TOP := Color("9fd8ff")
const SKY_BOTTOM := Color("dff3ff")
const OUT := Color("3b2f6b")

var phase: Phase = Phase.DONE
var attempt: int = 0                   # kaçıncı deneme (0'dan)
var results: Array[float] = []         # biten denemelerin oranları
var marks: Array[float] = []           # kumdaki izler (x)
var record: float = -1.0               # kayıtlı rekor (oran; yoksa -1): kumda yıldızlı bayrak
var speed: float = 0.0
var holding: bool = false
var perfect: bool = false              # bu denemede şeritte bırakıldı
var ratio: float = 0.0                 # havadaki atlayışın oranı
var athlete: Animal

var _stands: Stands
var _ground: Node2D                    # pist, kum, tahta (tribünün önünde, sporcunun arkasında)
var _hud: Node2D                       # hız şeridi ve deneme noktaları (en önde)
var _time: float = 0.0
var _flight: float = 0.0               # havada geçen oran (0..1)
var _run_id: int = 0


func _ready() -> void:
	_stands = Stands.new()
	add_child(_stands)
	_ground = Node2D.new()
	_ground.draw.connect(_draw_ground)
	add_child(_ground)
	_hud = Node2D.new()
	_hud.draw.connect(_draw_hud)
	add_child(_hud)


func start(animal_id: String, athlete_kit: Dictionary) -> void:
	super.start(animal_id, athlete_kit)
	_run_id += 1
	if athlete:
		athlete.queue_free()
	athlete = Animal.new()
	add_child(athlete)
	move_child(athlete, _hud.get_index())
	athlete.setup(Settings.animal(animal_id), Settings.ATHLETE_SIZE)
	athlete.set_kit(athlete_kit)
	athlete.stepped.connect(_on_step)
	_stands.setup(Settings.spectators(animal_id))
	attempt = 0
	results.clear()
	marks.clear()
	_ready_attempt()
	sounds.play("duduk")


func layout(screen_local: Rect2) -> void:
	super.layout(screen_local)
	_stands.layout(screen_local)
	_ground.queue_redraw()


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
	if Hesap.in_zone(athlete.position.x):
		perfect = true
		effects.sparkle(to_screen(athlete.position + Vector2(0.0, -Settings.ATHLETE_SIZE * 0.5)), 160.0)
		sounds.play("temiz", 1.1)


func cancel() -> void:
	holding = false


func stop() -> void:
	_run_id += 1
	phase = Phase.DONE
	holding = false


func hint() -> Dictionary:
	if phase == Phase.READY:
		return IpucuEli.basili_tut(to_screen(athlete.position + Vector2(0.0, -Settings.ATHLETE_SIZE * 0.45)))
	return {}


# --- Koşu, sıçrayış, iniş ---

func _process(delta: float) -> void:
	_time += delta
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
	_ground.queue_redraw()
	_hud.queue_redraw()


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
	var my_run := _run_id
	await get_tree().create_timer(Settings.LANDED_TIME).timeout
	if my_run != _run_id:
		return
	attempt += 1
	if attempt >= attempts():
		phase = Phase.DONE
		finished.emit({"value": best(), "great": best() >= 0.75})
		return
	# Sıradaki deneme: sporcu kumdan kaybolur, koşu başlangıcında belirir
	await athlete.enter(0.25).finished
	if my_run != _run_id:
		return
	athlete.scale = Vector2.ONE
	athlete.modulate.a = 1.0
	_ready_attempt()
	athlete.come_out(0.3)
	sounds.play("pop")


# --- Çizim ---

func _draw() -> void:
	# Gökyüzü ekranın tamamı (tribün ve pist üstüne çizilir)
	var top := screen.position.y
	var bands := 8
	for i in bands:
		var y0 := lerpf(top, Settings.STAND_TOP, float(i) / bands)
		var y1 := lerpf(top, Settings.STAND_TOP, float(i + 1) / bands)
		draw_rect(Rect2(screen.position.x, y0, screen.size.x, y1 - y0 + 1.0), SKY_TOP.lerp(SKY_BOTTOM, float(i) / (bands - 1)))
	for c in [Vector3(200, 110, 1.0), Vector3(760, 70, 0.8), Vector3(1110, 140, 1.1)]:
		_cloud(Vector2(c.x, c.y), c.z)


func _cloud(at: Vector2, s: float) -> void:
	for p in [Vector3(-40, 8, 30), Vector3(0, -6, 40), Vector3(42, 8, 30), Vector3(0, 14, 34)]:
		draw_circle(at + Vector2(p.x, p.y) * s, p.z * s, Color(1, 1, 1, 0.9))


func _draw_ground() -> void:
	var left := screen.position.x - 10.0
	var right := screen.end.x + 10.0
	var stand_bottom := Settings.STAND_TOP + Settings.STAND_ROWS * Settings.STAND_ROW_HEIGHT
	var track_top := Settings.GROUND_Y - 34.0
	var track_bottom := Settings.GROUND_Y + 44.0
	# Çimen: tribünün altından ekranın sonuna
	_ground.draw_rect(Rect2(left, stand_bottom, right - left, screen.end.y - stand_bottom + 10.0), GRASS)
	_ground.draw_rect(Rect2(left, track_bottom + 30.0, right - left, screen.end.y - track_bottom), GRASS_DARK)
	# Pist (ekranın solundan kum havuzuna)
	_ground.draw_rect(Rect2(left, track_top, Settings.SAND_START + 10.0 - left, track_bottom - track_top), TRACK)
	_ground.draw_rect(Rect2(left, track_bottom - 10.0, Settings.SAND_START + 10.0 - left, 10.0), TRACK_DARK)
	for y in [track_top + 4.0, track_bottom - 14.0]:
		_ground.draw_line(Vector2(left, y), Vector2(Settings.SAND_START, y), LINE, 4.0)
	# Parlak şerit: tahtaya doğru oklar; sporcu içindeyken daha parlak
	var zone := Rect2(Settings.BOARD_X - Settings.ZONE_LENGTH, track_top + 8.0, Settings.ZONE_LENGTH, track_bottom - track_top - 22.0)
	var inside := phase == Phase.RUN and Hesap.in_zone(athlete.position.x)
	var pulse := 0.35 + 0.2 * sin(_time * 6.0)
	_ground.draw_rect(zone, Color(ZONE, 0.85 if inside else pulse))
	var arrow := zone.size.y * 0.35
	var x := zone.position.x + 22.0
	while x < zone.end.x - 10.0:
		var cy := zone.get_center().y
		_ground.draw_polyline(PackedVector2Array([Vector2(x - arrow * 0.6, cy - arrow), Vector2(x, cy), Vector2(x - arrow * 0.6, cy + arrow)]),
			Color(1, 1, 1, 0.9), 6.0)
		x += 44.0
	# Kum havuzu: tahta kenarlı, yuvarlak köşeli
	var pit := Rect2(Settings.SAND_START, track_top - 6.0, Settings.SAND_END - Settings.SAND_START, track_bottom - track_top + 12.0)
	_ground.draw_rect(pit.grow(8.0), Color("b07a4a"))
	_ground.draw_rect(pit, SAND)
	for k in 26:
		var p := pit.position + Vector2(fmod(k * 137.0, pit.size.x), fmod(k * 53.0, pit.size.y))
		_ground.draw_circle(p, 3.0, SAND_DARK)
	_ground.draw_rect(pit.grow(8.0), OUT, false, 3.0)
	# Rekor bayrağı (kayıtlı rekor): kumda yıldızlı altın bayrak
	if record >= 0.0:
		_flag(Vector2(Settings.BOARD_X + Hesap.jump_length(record), track_top + 4.0), Color("ffcc33"), true)
	# İzler: her inişte kumda koyu iki çukur; en iyisinin yanında sporcunun renginde küçük bayrak
	for i in marks.size():
		var m := marks[i]
		for side in [-1.0, 1.0]:
			_ground.draw_set_transform(Vector2(m + side * 16.0, Settings.GROUND_Y + 6.0), 0.0, Vector2(1.0, 0.45))
			_ground.draw_circle(Vector2.ZERO, 18.0, SAND_DARK)
		_ground.draw_set_transform(Vector2.ZERO)
	if not results.is_empty():
		var best_i := results.find(best())
		_flag(Vector2(marks[best_i], Settings.GROUND_Y + 30.0), athlete.data.skin_color, false)
	# Tahta
	var board := Rect2(Settings.BOARD_X - Settings.BOARD_WIDTH, track_top + 4.0, Settings.BOARD_WIDTH, track_bottom - track_top - 18.0)
	_ground.draw_rect(board, Color.WHITE)
	_ground.draw_rect(board, OUT, false, 3.0)


# Kuma dikilen küçük bayrak (big: rekor bayrağı, uzun direk ve yıldız)
func _flag(foot: Vector2, color: Color, big: bool) -> void:
	var h := 110.0 if big else 64.0
	var top := foot + Vector2(0.0, -h)
	_ground.draw_line(foot, top, OUT, 5.0 if big else 4.0)
	var w := 52.0 if big else 36.0
	var flag := PackedVector2Array([top, top + Vector2(w, w * 0.32), top + Vector2(0.0, w * 0.64)])
	_ground.draw_colored_polygon(flag, color)
	flag.append(flag[0])
	_ground.draw_polyline(flag, OUT, 3.0)
	if big:
		var c := top + Vector2(w * 0.36, w * 0.32)
		var star := PackedVector2Array()
		for k in 10:
			star.append(c + Vector2.from_angle(-PI / 2.0 + PI * k / 5.0) * (9.0 if k % 2 == 0 else 4.0))
		_ground.draw_colored_polygon(star, Color.WHITE)


func _draw_hud() -> void:
	# Deneme noktaları (üstte ortada): biten denemeler altın, sıradaki nabız gibi atar
	var n := attempts()
	var gap := 64.0
	for i in n:
		var c := Vector2(640.0 + (i - (n - 1) / 2.0) * gap, 70.0)
		_hud.draw_circle(c, 22.0, Color(1, 1, 1, 0.7))
		if i < results.size():
			_hud.draw_circle(c, 17.0, Color("ffcc33"))
		elif i == attempt and phase != Phase.DONE:
			_hud.draw_circle(c, 9.0 + 3.0 * sin(_time * 5.0), Color(OUT, 0.5))
		_hud.draw_arc(c, 22.0, 0.0, TAU, 32, OUT, 3.0)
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
