extends "res://oyunlar/spor_senligi/dallar/dal.gd"
# Yüzme (ALTERNATE): yandan görünen havuz; sporcunun başı ve göğsü suyun üstünde, soldan sağdaki duvara yüzer.
# Ekranın sol ya da sağ yarısına dokunmak o taraftaki kolla kulaç atar (kol suyun üstünden döner, su sıçrar). Sırayla
# (sol-sağ-sol) atılan kulaç güçlüdür; aynı taraf üst üste gelirse kısa kulaç olur (ceza yok). Altta iki büyük kulaç
# simgesi: sıradaki taraf parlar. Kulaç sırasında gelen dokunuş da sayılır (sporcu hedefe doğru kayar, kulaçlar hedefi
# ileri iter). Duvara değince dal biter. Rekor yok; sonuç güçlü kulaçların oranı (çoğu sıralıysa büyük kutlama).

enum Phase { SWIM, DONE }

const WATER_BACK := Color("8fd8f4")
const WATER := Color(0.31, 0.72, 0.93, 0.88)
const WATER_DARK := Color("3a9fd0")
const DECK := Color("e8f4fb")
const DECK_LINE := Color("c4dfee")
const ROPE := [Color("ff5a6e"), Color.WHITE, Color("4f9df0")]

var phase: Phase = Phase.DONE
var strokes: int = 0
var strong: int = 0
var last_side: int = -1                # son kulacın tarafı (0 sol, 1 sağ; -1 yok)
var target_x: float = 0.0              # sporcunun kaydığı yer

var _arm: Array[float] = [0.0, 0.0]    # kolların dönüşü (1 → 0)
var _lean: float = 0.0


func _begin() -> void:
	strokes = 0
	strong = 0
	last_side = -1
	target_x = Settings.SWIM_START_X
	_arm = [0.0, 0.0]
	athlete.position = Vector2(Settings.SWIM_START_X, Settings.SWIM_Y)
	athlete.eager = true
	_stands.watch(to_global(athlete.position))
	phase = Phase.SWIM


func finish_x() -> float:
	return Settings.WALL_X - Settings.ATHLETE_SIZE * 0.32


## Kulaç simgesinin ortası (0 sol, 1 sağ)
func button(side: int) -> Vector2:
	var b := Settings.STROKE_BUTTON
	return b if side == 0 else Vector2(1280.0 - b.x, b.y)


func touch_down(point: Vector2) -> bool:
	if phase != Phase.SWIM:
		return false
	stroke(0 if to_local(point).x < 640.0 else 1)
	return true


func stop() -> void:
	super.stop()
	phase = Phase.DONE


func hint() -> Dictionary:
	if phase == Phase.SWIM and strokes < 2:
		return IpucuEli.sira([IpucuEli.dokun(to_screen(button(0)), 1), IpucuEli.dokun(to_screen(button(1)), 1)])
	return {}


## side tarafındaki kolla kulaç
func stroke(side: int) -> void:
	var good := side != last_side
	target_x = minf(target_x + Hesap.stroke_distance(side, last_side), finish_x())
	last_side = side
	strokes += 1
	if good:
		strong += 1
	_arm[side] = 1.0
	_lean = 0.14 * (-1.0 if side == 0 else 1.0)
	var splash := athlete.position + Vector2((-1.0 if side == 0 else 1.0) * Settings.ATHLETE_SIZE * 0.42, Settings.WATER_Y - athlete.position.y)
	effects.bits(to_screen(splash), 180.0 if good else 110.0, Color("bfeaff"), 8 if good else 4)
	sounds.play("kulac" if good else "su", randf_range(0.92, 1.1))


func _tick(delta: float) -> void:
	for i in 2:
		_arm[i] = maxf(_arm[i] - delta / Settings.STROKE_TIME, 0.0)
	_lean = move_toward(_lean, 0.0, delta * 0.5)
	if phase == Phase.DONE:
		return
	var x := lerpf(athlete.position.x, target_x, 1.0 - exp(-6.0 * delta))
	athlete.position = Vector2(x, Settings.SWIM_Y + 4.0 * sin(_time * 3.0))
	athlete.air_lean = _lean
	if target_x >= finish_x() - 0.5 and x >= finish_x() - 6.0:
		phase = Phase.DONE
		athlete.eager = false
		athlete.air_lean = 0.0
		sounds.play("su", 0.8)
		effects.bits(to_screen(Vector2(Settings.WALL_X - 10.0, Settings.WATER_Y)), 240.0, Color("bfeaff"), 12)
		var ratio := float(strong) / maxf(1.0, strokes)
		_finish(ratio, ratio >= 0.8)


# --- Çizim ---

func _draw_ground() -> void:
	var left := screen.position.x - 10.0
	var right := screen.end.x + 10.0
	var stand_bottom := Settings.STAND_TOP + Settings.STAND_ROWS * Settings.STAND_ROW_HEIGHT
	# Havuz kenarı (fayans)
	_ground.draw_rect(Rect2(left, stand_bottom, right - left, Settings.POOL_TOP - stand_bottom), DECK)
	var x := left - fmod(left, 48.0)
	while x < right:
		_ground.draw_line(Vector2(x, stand_bottom), Vector2(x, Settings.POOL_TOP), DECK_LINE, 2.0)
		x += 48.0
	_ground.draw_line(Vector2(left, (stand_bottom + Settings.POOL_TOP) / 2.0), Vector2(right, (stand_bottom + Settings.POOL_TOP) / 2.0), DECK_LINE, 2.0)
	_ground.draw_line(Vector2(left, Settings.POOL_TOP), Vector2(right, Settings.POOL_TOP), OUT, 4.0)
	# Arkadaki su ve şerit ipi
	_ground.draw_rect(Rect2(left, Settings.POOL_TOP, right - left, screen.end.y - Settings.POOL_TOP + 10.0), WATER_BACK)
	_rope(_ground, Settings.POOL_TOP + 10.0, 9.0)


func _draw_front() -> void:
	var left := screen.position.x - 10.0
	var right := screen.end.x + 10.0
	# Kulaç atan kollar (suyun üstünde, sporcunun önünde)
	for side in 2:
		if _arm[side] > 0.0:
			_draw_arm(side, 1.0 - _arm[side])
	# Öndeki su: dalgalı üst kenar, sporcunun suyun altındaki kısmını örter
	var wave := PackedVector2Array()
	var x := left
	while x <= right + 20.0:
		wave.append(Vector2(x, Settings.WATER_Y + 4.0 * sin(x * 0.03 + _time * 3.0)))
		x += 20.0
	var body := wave.duplicate()
	body.append(Vector2(right + 20.0, screen.end.y + 10.0))
	body.append(Vector2(left, screen.end.y + 10.0))
	_front.draw_colored_polygon(body, WATER)
	_front.draw_polyline(wave, Color(1, 1, 1, 0.85), 5.0)
	# Sporcunun çevresinde halka halka dalga
	var at := athlete.position
	for k in 2:
		var t := fmod(_time * 0.8 + k * 0.5, 1.0)
		_front.draw_set_transform(Vector2(at.x - 30.0 * t, Settings.WATER_Y + 6.0), 0.0, Vector2(1.0, 0.25))
		_front.draw_arc(Vector2.ZERO, 70.0 + 60.0 * t, 0.0, TAU, 32, Color(1, 1, 1, 0.5 * (1.0 - t)), 6.0)
	_front.draw_set_transform(Vector2.ZERO)
	_rope(_front, Settings.WATER_Y + 150.0, 12.0)
	# Sağdaki duvar: beyaz fayans, sarı dokunma levhası
	var wall := Rect2(Settings.WALL_X, Settings.POOL_TOP - 30.0, right - Settings.WALL_X, screen.end.y - Settings.POOL_TOP + 40.0)
	_front.draw_rect(wall, DECK)
	_front.draw_rect(Rect2(Settings.WALL_X, Settings.POOL_TOP + 4.0, 16.0, 140.0), Color("ffd23f"))
	_front.draw_line(Vector2(Settings.WALL_X, wall.position.y), Vector2(Settings.WALL_X, wall.end.y), OUT, 4.0)


# Kol: omuzdan suyun üstünden dönen kalın çizgi, ucunda pati
func _draw_arm(side: int, t: float) -> void:
	var dir := -1.0 if side == 0 else 1.0
	var size := Settings.ATHLETE_SIZE
	var shoulder := athlete.position + Vector2(dir * size * 0.2, -size * 0.17)
	var angle := lerpf(PI * 0.62, -PI * 0.55, t) if side == 0 else lerpf(PI * 0.38, PI * 1.55, t)
	var hand := shoulder + Vector2.from_angle(angle) * size * 0.34
	var skin := athlete.data.skin_color
	_front.draw_line(shoulder, hand, OUT, size * 0.12)
	_front.draw_line(shoulder, hand, skin, size * 0.12 - 7.0)
	_front.draw_circle(hand, size * 0.07, OUT)
	_front.draw_circle(hand, size * 0.07 - 3.5, skin)


# Şerit ipi: sırayla renkli şamandıralar
func _rope(ci: Node2D, y: float, r: float) -> void:
	var left := screen.position.x - 10.0
	var right := screen.end.x + 10.0
	ci.draw_line(Vector2(left, y), Vector2(right, y), Color(OUT, 0.6), 3.0)
	var x := left - fmod(left, r * 2.4)
	while x < right:
		ci.draw_set_transform(Vector2(x, y), 0.0, Vector2(1.0, 0.75))
		ci.draw_circle(Vector2.ZERO, r, ROPE[posmod(int(round(x / (r * 2.4))), 3)])
		ci.draw_arc(Vector2.ZERO, r, 0.0, TAU, 16, OUT, 2.0)
		x += r * 2.4
	ci.draw_set_transform(Vector2.ZERO)


func _draw_hud() -> void:
	# İki büyük kulaç simgesi: sıradaki taraf parlar (başta ikisi de)
	for side in 2:
		var c := button(side)
		var next := last_side == -1 or side != last_side
		var r := Settings.STROKE_BUTTON_RADIUS * (1.0 + (0.06 * sin(_time * 6.0) if next and phase == Phase.SWIM else 0.0))
		var lit := 1.0 - _arm[side]
		if next and phase == Phase.SWIM:
			_hud.draw_circle(c, r + 12.0, Color(GOLD, 0.45))
		_hud.draw_circle(c + Vector2(0, 6), r, Color(OUT, 0.25))
		_hud.draw_circle(c, r, Color.WHITE.lerp(Color("bfeaff"), 1.0 - lit))
		_hud.draw_arc(c, r, 0.0, TAU, 40, GOLD if next else OUT, 6.0 if next else 3.0)
		# Simge: dönen kol oku (kendi tarafına kıvrılan yay ve ok ucu)
		var dir := -1.0 if side == 0 else 1.0
		var a0 := PI * 0.75 if side == 0 else PI * 0.25
		var a1 := PI * 1.85 if side == 0 else -PI * 0.85
		_hud.draw_arc(c + Vector2(0, 6), r * 0.48, a0, a1, 24, WATER_DARK, 10.0)
		var tip := c + Vector2(0, 6) + Vector2.from_angle(a1) * r * 0.48
		var tangent := Vector2.from_angle(a1 + (PI / 2.0 if side == 0 else -PI / 2.0))
		_hud.draw_colored_polygon(PackedVector2Array([tip + tangent * 18.0, tip + tangent.orthogonal() * 13.0, tip - tangent.orthogonal() * 13.0]), WATER_DARK)
		_hud.draw_circle(c + Vector2(dir * r * 0.05, -r * 0.42), r * 0.14, athlete.data.skin_color if athlete else Color.WHITE)
		_hud.draw_arc(c + Vector2(dir * r * 0.05, -r * 0.42), r * 0.14, 0.0, TAU, 16, OUT, 3.0)
