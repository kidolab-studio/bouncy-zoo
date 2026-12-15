extends "res://oyunlar/spor_senligi/dallar/yaris.gd"
# Yüzme (ALTERNATE, yarış): yandan ve biraz yukarıdan görünen havuz; sporcu ve üç rakip yan yana dört şeritte, başları ve
# göğüsleri suyun üstünde, soldan sağdaki duvara yüzer; kamera sporcuyu izler. Şeritler arasında şamandıralı ip var;
# her şeridin suyu (lane front) o şeritteki yüzücünün önünü örter, arkadaki şerit önce çizilir (derinlik).
# Ekranın sol ya da sağ yarısına dokunmak o taraftaki kolla kulaç atar (kol suyun üstünden döner, su sıçrar). Sırayla
# (sol-sağ-sol) atılan kulaç güçlüdür; aynı taraf üst üste gelirse kısa kulaç olur (ceza yok). Altta iki büyük kulaç
# simgesi: sıradaki taraf parlar. Kulaç sırasında gelen dokunuş da sayılır. Duvara değince yarış biter; sıra, kendinden
# önce bitiren rakip sayısıdır (yaris.gd).

enum Phase { SWIM, DONE }

const WATER_BACK := Color("8fd8f4")
const WATER_NEAR := Color("55bde8")
const WATER_DARK := Color("3a9fd0")
const DECK := Color("e8f4fb")
const DECK_LINE := Color("c4dfee")
const ROPE := [Color("ff5a6e"), Color.WHITE, Color("4f9df0")]

var phase: Phase = Phase.DONE
var strokes: int = 0
var strong: int = 0
var last_side: int = -1                # son kulacın tarafı (0 sol, 1 sağ; -1 yok)
var target_x: float = 0.0              # sporcunun kaydığı yer (dünya x'i)

var _wx: float = 0.0                   # sporcunun dünya x'i
var _arm: Array[float] = [0.0, 0.0]    # kolların dönüşü (1 → 0)
var _lean: float = 0.0


func _ref_time() -> float:
	return Settings.REF_TIME["yuzme"]


func _has_lane_fronts() -> bool:
	return true


func _begin_race() -> void:
	strokes = 0
	strong = 0
	last_side = -1
	course_length = Settings.SWIM_LENGTH
	_wx = course_start
	target_x = course_start
	_arm = [0.0, 0.0]
	athlete.eager = true
	phase = Phase.SWIM
	_place_player()
	_stands.watch(to_global(athlete.position))


func player_x() -> float:
	return _wx


## Yüzücünün durduğu en uzak yer: duvara değen baş
func reach_x() -> float:
	return finish_x()


## Kulaç simgesinin ortası (0 sol, 1 sağ)
func button(side: int) -> Vector2:
	var b := Settings.STROKE_BUTTON
	return b if side == 0 else Vector2(1280.0 - b.x, b.y)


func touch_down(point: Vector2) -> bool:
	if phase != Phase.SWIM or not racing:
		return false
	stroke(0 if to_local(point).x < 640.0 else 1)
	return true


func stop() -> void:
	super.stop()
	phase = Phase.DONE


func hint() -> Dictionary:
	if phase == Phase.SWIM and strokes < 2 and race_state != RaceState.OVER:
		return IpucuEli.sira([IpucuEli.dokun(to_screen(button(0)), 1), IpucuEli.dokun(to_screen(button(1)), 1)])
	return {}


## side tarafındaki kolla kulaç
func stroke(side: int) -> void:
	var good := side != last_side
	target_x = minf(target_x + Hesap.stroke_distance(side, last_side), reach_x())
	last_side = side
	strokes += 1
	if good:
		strong += 1
	_arm[side] = 1.0
	_lean = 0.14 * (-1.0 if side == 0 else 1.0)
	var s := lane_scale(player_lane)
	var splash := athlete.position + Vector2((-1.0 if side == 0 else 1.0) * Settings.ATHLETE_SIZE * 0.42 * s, _waterline(player_lane) - athlete.position.y)
	effects.bits(to_screen(splash), 180.0 if good else 110.0, Color("bfeaff"), 8 if good else 4)
	sounds.play("kulac" if good else "su", randf_range(0.92, 1.1))


func _tick_event(delta: float) -> void:
	for i in 2:
		_arm[i] = maxf(_arm[i] - delta / Settings.STROKE_TIME, 0.0)
	_lean = move_toward(_lean, 0.0, delta * 0.5)
	if phase == Phase.DONE:
		return
	_wx = lerpf(_wx, target_x, 1.0 - exp(-6.0 * delta))
	_place_player()
	athlete.air_lean = _lean
	if target_x >= reach_x() - 0.5 and _wx >= reach_x() - 6.0:
		phase = Phase.DONE
		athlete.eager = false
		athlete.air_lean = 0.0
		sounds.play("su", 0.8)
		effects.bits(to_screen(Vector2(athlete.position.x + 50.0, _waterline(player_lane))), 240.0, Color("bfeaff"), 12)
		player_finished()


func _place_player() -> void:
	var s := lane_scale(player_lane)
	athlete.position = Vector2(screen_x(_wx + lane_offset(player_lane)), lane_y(player_lane) + 3.0 * s * sin(_time * 3.0))
	athlete.scale = Vector2.ONE * s
	athlete.z_index = lane_z(player_lane)


# Rakip: suyun üstünde hafif sallanarak yüzer (kolları çizimde döner)
func _pose_rival(r: Dictionary, wx: float, _delta: float) -> void:
	var node: Node2D = r["node"]
	var lane: int = r["lane"]
	var s := lane_scale(lane)
	var x := minf(wx, reach_x() + lane_offset(lane))
	node.position = Vector2(screen_x(x), lane_y(lane) + 3.0 * s * sin(_time * 3.0 + float(r["phase"])))
	node.scale = Vector2.ONE * s
	node.air_lean = 0.07 * sin(_time * 4.0 + float(r["phase"])) if not r["done"] else 0.0
	node.run_amount = 0.0


# --- Çizim ---

## Yüzücünün önündeki su çizgisi (şeridin ayak noktasının biraz üstü)
func _waterline(lane: int) -> float:
	return lane_y(lane) - 20.0 * lane_scale(lane) - 6.0


func _water_color(y: float) -> Color:
	var top := Hesap.lane_edge(0)
	var bottom := Hesap.lane_edge(Settings.LANES)
	return WATER_BACK.lerp(WATER_NEAR, clampf((y - top) / (bottom - top), 0.0, 1.0))


func _draw_ground() -> void:
	var left := screen.position.x - 10.0
	var right := screen.end.x + 10.0
	var stand_bottom := Settings.STAND_TOP + Settings.STAND_ROWS * Settings.STAND_ROW_HEIGHT
	var top := Hesap.lane_edge(0)
	# Havuz kenarı (fayans), üstte kısa şerit
	_ground.draw_rect(Rect2(left, stand_bottom, right - left, top - stand_bottom), DECK)
	_ground.draw_line(Vector2(left, top), Vector2(right, top), OUT, 4.0)
	# Su: yukarıdan aşağı gittikçe koyulaşan bantlar
	var bands := 14
	var bottom := screen.end.y + 10.0
	for k in bands:
		var y0 := lerpf(top, bottom, float(k) / bands)
		var y1 := lerpf(top, bottom, float(k + 1) / bands)
		_ground.draw_rect(Rect2(left, y0, right - left, y1 - y0 + 1.0), _water_color(y0))
	_draw_ticks(_ground, Color(1, 1, 1, 0.22), 180.0)
	# Arkadaki ilk ip (en arka şeridin üst kenarı)
	_rope(_ground, top + 2.0, 7.0)


func _draw_lane_front(layer: Node2D, lane: int) -> void:
	var left := screen.position.x - 10.0
	var right := screen.end.x + 10.0
	var s := lane_scale(lane)
	var wl := _waterline(lane)
	# Bu şeritteki yüzücünün kolları (suyun üstünde, yüzücünün önünde)
	if lane == player_lane and athlete:
		for side in 2:
			if _arm[side] > 0.0:
				_draw_arm(layer, athlete.position, s, side, 1.0 - _arm[side], athlete.data.skin_color)
		_ripples(layer, athlete.position.x, wl, s)
	for r in rivals:
		if r["lane"] != lane:
			continue
		var node: Node2D = r["node"]
		if not r["done"] and race_state != RaceState.LIGHTS:
			var hz := 2.0 + 0.4 * fposmod(float(r["phase"]), 1.0)
			var u := race_time * hz + float(r["phase"])
			var side := int(floor(u)) % 2
			_draw_arm(layer, node.position, s, side, fposmod(u, 1.0), Settings.animal(r["id"]).skin_color)
		_ripples(layer, node.position.x, wl, s)
	# Su: dalgalı üst kenar; yüzücünün suyun altındaki kısmını örter
	var wave := PackedVector2Array()
	var x := left
	while x <= right + 20.0:
		wave.append(Vector2(x, wl + 3.0 * s * sin(x * 0.03 + _time * 3.0 + lane)))
		x += 20.0
	var body := wave.duplicate()
	var bottom := lane_y(lane) + 16.0 * s
	body.append(Vector2(right + 20.0, bottom))
	body.append(Vector2(left, bottom))
	layer.draw_colored_polygon(body, Color(_water_color(wl), 0.9))
	layer.draw_polyline(wave, Color(1, 1, 1, 0.85), 4.0 * s + 1.0)
	# Bu şeridin altındaki ip (sonraki şeridin yüzücüsünün arkasında)
	_rope(layer, Hesap.lane_edge(lane + 1), 7.0 + 1.5 * (lane + 1))


func _draw_front() -> void:
	# Sağdaki duvar (eğik; sarı dokunma levhaları şeritlerde) ve soldaki başlangıç duvarı
	var ref_y := Hesap.lane_edge(Settings.LANES / 2)
	var top := Hesap.lane_edge(0) - 36.0
	var bottom := screen.end.y + 10.0
	var wall_x := screen_x(finish_x() + 56.0)
	var right := screen.end.x + 200.0
	var wall_top := wall_x + (ref_y - top) * Settings.FINISH_SLANT
	var wall_bottom := wall_x + (ref_y - bottom) * Settings.FINISH_SLANT
	if minf(wall_top, wall_bottom) < right - 2.0:
		var poly := PackedVector2Array([Vector2(minf(wall_top, right - 1.0), top), Vector2(right, top), Vector2(right, bottom),
			Vector2(minf(wall_bottom, right - 1.0), bottom)])
		_front.draw_colored_polygon(poly, DECK)
		_front.draw_line(poly[0], poly[3], OUT, 4.0)
		for i in Settings.LANES:
			var y := _waterline(i) - 6.0 * lane_scale(i)
			var x := wall_x + (ref_y - y) * Settings.FINISH_SLANT
			var s := lane_scale(i)
			_front.draw_rect(Rect2(x, y, 16.0 * s, 70.0 * s), Color("ffd23f"))
	var start_wall := screen_x(course_start - 130.0)
	var left := screen.position.x - 200.0
	var start_top := start_wall + (ref_y - top) * Settings.FINISH_SLANT
	var start_bottom := start_wall + (ref_y - bottom) * Settings.FINISH_SLANT
	if maxf(start_top, start_bottom) > left + 2.0:
		var poly := PackedVector2Array([Vector2(left, top), Vector2(maxf(start_top, left + 1.0), top),
			Vector2(maxf(start_bottom, left + 1.0), bottom), Vector2(left, bottom)])
		_front.draw_colored_polygon(poly, DECK)
		_front.draw_line(poly[1], poly[2], OUT, 4.0)


# Kol: omuzdan suyun üstünden dönen kalın çizgi, ucunda pati
func _draw_arm(ci: Node2D, at: Vector2, s: float, side: int, t: float, skin: Color) -> void:
	var dir := -1.0 if side == 0 else 1.0
	var size := Settings.ATHLETE_SIZE * s
	var shoulder := at + Vector2(dir * size * 0.2, -size * 0.17)
	var angle := lerpf(PI * 0.62, -PI * 0.55, t) if side == 0 else lerpf(PI * 0.38, PI * 1.55, t)
	var hand := shoulder + Vector2.from_angle(angle) * size * 0.34
	ci.draw_line(shoulder, hand, OUT, size * 0.12)
	ci.draw_line(shoulder, hand, skin, maxf(size * 0.12 - 7.0 * s, 2.0))
	Cizim.daire(ci, hand, size * 0.07, OUT)
	Cizim.daire(ci, hand, size * 0.07 - 3.5 * s, skin)


# Yüzücünün çevresinde halka halka dalga
func _ripples(ci: Node2D, x: float, wl: float, s: float) -> void:
	for k in 2:
		var t := fmod(_time * 0.8 + k * 0.5, 1.0)
		ci.draw_set_transform(Vector2(x - 30.0 * t * s, wl + 6.0 * s), 0.0, Vector2(1.0, 0.25))
		ci.draw_arc(Vector2.ZERO, (70.0 + 60.0 * t) * s, 0.0, TAU, 32, Color(1, 1, 1, 0.5 * (1.0 - t)), 6.0 * s)
	ci.draw_set_transform(Vector2.ZERO)


# Şerit ipi: sırayla renkli şamandıralar (dünyaya sabit değil, ekranda kaymaz; kamera ile kayar)
func _rope(ci: Node2D, y: float, r: float) -> void:
	var left := screen.position.x - 10.0
	var right := screen.end.x + 10.0
	ci.draw_line(Vector2(left, y), Vector2(right, y), Color(OUT, 0.6), 3.0)
	var step := r * 2.4
	var k := floori((cam_x + left) / step)
	var x := k * step - cam_x
	while x < right:
		ci.draw_set_transform(Vector2(x, y), 0.0, Vector2(1.0, 0.75))
		Cizim.daire(ci, Vector2.ZERO, r, ROPE[posmod(k, 3)])
		ci.draw_arc(Vector2.ZERO, r, 0.0, TAU, 16, OUT, 2.0)
		x += step
		k += 1
	ci.draw_set_transform(Vector2.ZERO)


func _draw_event_hud() -> void:
	# İki büyük kulaç simgesi: sıradaki taraf parlar (başta ikisi de); suyu örtmesin diye biraz saydam
	var alpha := 0.7
	for side in 2:
		var c := button(side)
		var next := last_side == -1 or side != last_side
		var r := Settings.STROKE_BUTTON_RADIUS * (1.0 + (0.06 * sin(_time * 6.0) if next and phase == Phase.SWIM else 0.0))
		var lit := 1.0 - _arm[side]
		if next and phase == Phase.SWIM:
			Cizim.daire(_hud, c, r + 12.0, Color(GOLD, 0.45))
		Cizim.daire(_hud, c + Vector2(0, 6), r, Color(OUT, 0.25))
		Cizim.daire(_hud, c, r, Color(Color.WHITE.lerp(Color("bfeaff"), 1.0 - lit), alpha + 0.2))
		_hud.draw_arc(c, r, 0.0, TAU, 40, GOLD if next else OUT, 6.0 if next else 3.0)
		# Simge: dönen kol oku (kendi tarafına kıvrılan yay ve ok ucu)
		var dir := -1.0 if side == 0 else 1.0
		var a0 := PI * 0.75 if side == 0 else PI * 0.25
		var a1 := PI * 1.85 if side == 0 else -PI * 0.85
		_hud.draw_arc(c + Vector2(0, 6), r * 0.48, a0, a1, 24, WATER_DARK, 10.0)
		var tip := c + Vector2(0, 6) + Vector2.from_angle(a1) * r * 0.48
		var tangent := Vector2.from_angle(a1 + (PI / 2.0 if side == 0 else -PI / 2.0))
		_hud.draw_colored_polygon(PackedVector2Array([tip + tangent * 18.0, tip + tangent.orthogonal() * 13.0, tip - tangent.orthogonal() * 13.0]), WATER_DARK)
		Cizim.daire(_hud, c + Vector2(dir * r * 0.05, -r * 0.42), r * 0.14, athlete.data.skin_color if athlete else Color.WHITE)
		_hud.draw_arc(c + Vector2(dir * r * 0.05, -r * 0.42), r * 0.14, 0.0, TAU, 16, OUT, 3.0)
