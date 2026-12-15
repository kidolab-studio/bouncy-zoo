extends "res://oyunlar/spor_senligi/dallar/yaris.gd"
# Çuval yarışı (TAP, yarış): sporcu ve üç rakip çuvalın içinde, yan yana şeritlerde pistin solundan bitiş çizgisindeki
# kurdeleye zıplar; kamera sporcuyu izler. Her dokunuşta bir hop (havadayken dokunuşlar sayılmaz). İnişten sonra
# sporcunun çevresinde bir halka büyükten küçülür; halka hedef halkaya vardığında (ritimde) dokunmak süper hop'tur:
# daha uzun ve yüksek, yıldız ve çın sesi. Halka kaçarsa yeniden küçülür; ceza yok, normal hop da ilerletir. Sporcu
# kurdeleyi koparınca yarış biter; sıra, kendinden önce bitiren rakip sayısıdır (yaris.gd). Ritim hesap.gd'de.

enum Phase { WAIT, HOP, DONE }

const RIBBON := Color("ff5a7a")
const TRACK_LIGHT := Color("ee8268")

var phase: Phase = Phase.DONE
var hops: int = 0
var supers: int = 0
var super_hop: bool = false            # havadaki hop süper mi
var beat_time: float = 0.0             # inişten beri geçen süre (halka)
var squash := Vector2.ONE              # iniş sırasında çömelme (ölçeğe çarpılır)

var _hop: float = 0.0                  # hop'un ilerleyişi (0..1)
var _from_x: float = 0.0
var _to_x: float = 0.0
var _wx: float = 0.0                   # sporcunun dünya x'i
var _broken: Dictionary = {}           # kopan kurdelelerin şeritleri


class Sack extends Node2D:
	# Çuval: sporcunun gövde tuvalinde (256), ayaklarını ve gövdesinin altını örter, ağzı iple bağlı
	func _draw() -> void:
		var out := Color("3b2f6b")
		# Torba: ağzı kafanın hemen altında büzülü, aşağı doğru şişkin, altı yuvarlak
		var body := PackedVector2Array()
		for k in 21:
			var t := k / 20.0
			body.append(Vector2(lerpf(52.0, 204.0, t), 236.0 + 20.0 * sin(t * PI)))
		body.append(Vector2(214, 214))
		body.append(Vector2(186, 180))
		body.append(Vector2(70, 180))
		body.append(Vector2(42, 214))
		draw_colored_polygon(body, Color("d9a86a"))
		# Çuval dokusu: dikey ve yatay çizgiler, bir yama
		for k in 6:
			var x := 66.0 + k * 25.0
			draw_line(Vector2(x + 4.0, 192), Vector2(x - 2.0, 246), Color("b07a4a", 0.55), 3.0)
		draw_line(Vector2(50, 222), Vector2(206, 222), Color("b07a4a", 0.55), 3.0)
		draw_rect(Rect2(150, 226, 26, 20), Color("c88f50"))
		draw_rect(Rect2(150, 226, 26, 20), out, false, 2.5)
		body.append(body[0])
		draw_polyline(body, out, 6.0, true)
		# Ağzı: büzgülü dalgalı kenar, ip ve fiyonk
		var lip := PackedVector2Array()
		for k in 11:
			lip.append(Vector2(64.0 + k * 12.8, 176.0 + (7.0 if k % 2 == 0 else 0.0)))
		draw_polyline(lip, out, 5.0, true)
		draw_line(Vector2(72, 192), Vector2(184, 192), Color("8a5a2c"), 7.0)
		Cizim.daire(self, Vector2(128, 192), 7.0, Color("8a5a2c"))
		draw_line(Vector2(128, 192), Vector2(114, 212), Color("8a5a2c"), 5.0)
		draw_line(Vector2(128, 192), Vector2(142, 212), Color("8a5a2c"), 5.0)


func _ref_time() -> float:
	return Settings.REF_TIME["cuval"]


func _begin_race() -> void:
	hops = 0
	supers = 0
	super_hop = false
	beat_time = 0.0
	squash = Vector2.ONE
	_broken.clear()
	course_length = Settings.SACK_LENGTH
	_wx = course_start
	athlete.add_body_overlay(Sack.new())
	athlete.eager = true
	phase = Phase.WAIT
	_place_player(0.0)
	_stands.watch(to_global(athlete.position))


func _dress_rival(node: Animal, _pick: Dictionary) -> void:
	node.add_body_overlay(Sack.new())


func player_x() -> float:
	return _wx


## Halkanın küçülme süresi (düzeye göre)
func beat() -> float:
	return Settings.LEVEL_BEAT_TIME[level]


func touch_down(_point: Vector2) -> bool:
	if phase == Phase.DONE or not racing:
		return false
	if phase == Phase.WAIT:
		_jump(Hesap.on_beat(beat_time, beat()))
	return true


func stop() -> void:
	super.stop()
	phase = Phase.DONE


func hint() -> Dictionary:
	if phase == Phase.WAIT and hops == 0 and race_state != RaceState.OVER:
		return IpucuEli.dokun(to_screen(athlete.center_global() - global_position))
	return {}


func _jump(is_super: bool) -> void:
	super_hop = is_super
	_from_x = _wx
	_to_x = minf(_from_x + (Settings.SUPER_DISTANCE if is_super else Settings.HOP_DISTANCE), finish_x())
	_hop = 0.0
	phase = Phase.HOP
	hops += 1
	if is_super:
		supers += 1
		sounds.play("super", randf_range(0.95, 1.1))
		effects.sparkle(to_screen(athlete.position + Vector2(0.0, -Settings.ATHLETE_SIZE * 0.5)), 180.0)
	sounds.play("hop", randf_range(0.92, 1.1))


func _tick_event(delta: float) -> void:
	var height := 0.0
	match phase:
		Phase.WAIT:
			if racing:
				beat_time += delta
		Phase.HOP:
			_hop = minf(_hop + delta / Settings.HOP_TIME, 1.0)
			height = (Settings.SUPER_HEIGHT if super_hop else Settings.HOP_HEIGHT) * 4.0 * _hop * (1.0 - _hop)
			_wx = lerpf(_from_x, _to_x, _hop)
			athlete.air_lean = 0.12 * sin(_hop * PI)
			if _hop >= 1.0:
				_land()
	_place_player(height)


func _place_player(height: float) -> void:
	var s := lane_scale(player_lane)
	athlete.position = Vector2(screen_x(_wx + lane_offset(player_lane)), lane_y(player_lane) - height * s)
	athlete.scale = Vector2.ONE * s * squash
	athlete.z_index = lane_z(player_lane)


func _land() -> void:
	athlete.air_lean = 0.0
	effects.puff(to_screen(athlete.position), 110.0, 6)
	var tween := create_tween()
	tween.tween_property(self, "squash", Vector2(1.12, 0.88), 0.06)
	tween.tween_property(self, "squash", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _wx >= finish_x() - 0.5:
		phase = Phase.DONE
		_broken[player_lane] = true
		athlete.eager = false
		effects.stars(to_screen(Vector2(athlete.position.x, athlete.position.y - 120.0)), 160.0)
		player_finished()
		return
	phase = Phase.WAIT
	beat_time = 0.0


# Rakip: periyodik hop yayları (hızı yarış tabanının zaman eğrisi belirler); bitirince kurdeleyi koparır
func _pose_rival(r: Dictionary, wx: float, _delta: float) -> void:
	var node: Node2D = r["node"]
	var lane: int = r["lane"]
	var s := lane_scale(lane)
	var air: bool = (race_state == RaceState.GO or race_state == RaceState.ENDING) and not r["done"]
	var u := fposmod(race_time / 0.62 + float(r["phase"]) / TAU, 1.0)
	node.position = Vector2(screen_x(wx), lane_y(lane) - (Settings.HOP_HEIGHT * 4.0 * u * (1.0 - u) * s if air else 0.0))
	node.scale = Vector2.ONE * s
	node.air_lean = 0.12 * sin(u * PI) if air else 0.0
	if r["done"] and not _broken.has(lane):
		_broken[lane] = true
		effects.stars(to_screen(node.position + Vector2(0.0, -90.0)), 120.0)


# --- Çizim ---

# Kurdelenin direğe bağlandığı iki uç (şeridin üst ve alt kenarında, bel hizasında)
func _ribbon_ends(lane: int) -> Array[Vector2]:
	var ref_y := Hesap.lane_edge(Settings.LANES / 2)
	var fx := screen_x(finish_x())
	var s := lane_scale(lane)
	var top := Hesap.lane_edge(lane)
	var bottom := Hesap.lane_edge(lane + 1)
	return [Vector2(fx + (ref_y - top) * Settings.FINISH_SLANT, top - 62.0 * s), Vector2(fx + (ref_y - bottom) * Settings.FINISH_SLANT, bottom - 62.0 * s)]


func _draw_ground() -> void:
	var left := screen.position.x - 10.0
	var right := screen.end.x + 10.0
	var stand_bottom := Settings.STAND_TOP + Settings.STAND_ROWS * Settings.STAND_ROW_HEIGHT
	var bottom := Hesap.lane_edge(Settings.LANES)
	_ground.draw_rect(Rect2(left, stand_bottom, right - left, screen.end.y - stand_bottom + 10.0), GRASS)
	_ground.draw_rect(Rect2(left, bottom, right - left, screen.end.y - bottom + 10.0), GRASS_DARK)
	# Şeritler: sırayla iki ton, pist başlangıçtan biraz önce başlar, bitişten biraz sonra biter
	var x0 := maxf(left, screen_x(course_start - 150.0))
	var x1 := minf(right, screen_x(finish_x() + 300.0))
	for i in Settings.LANES:
		var y0 := Hesap.lane_edge(i)
		var y1 := Hesap.lane_edge(i + 1)
		_ground.draw_rect(Rect2(x0, y0, x1 - x0, y1 - y0), TRACK if i % 2 == 0 else TRACK_LIGHT)
		_ground.draw_rect(Rect2(x0, y1 - 8.0 * lane_scale(i), x1 - x0, 8.0 * lane_scale(i)), Color(TRACK_DARK, 0.55))
	_draw_ticks(_ground, Color(1, 1, 1, 0.16), 200.0)
	for j in Settings.LANES + 1:
		var y := Hesap.lane_edge(j)
		_ground.draw_line(Vector2(x0, y), Vector2(x1, y), LINE, 3.0 * lerpf(0.8, 1.8, float(j) / Settings.LANES))
	# Başlangıç çizgisi ve bitiş (dama)
	_draw_slanted_line(_ground, course_start - 60.0, Color.WHITE, 6.0)
	_draw_cross_line(_ground, finish_x() - 12.0)
	# Kurdele direkleri (şerit kenarlarında) ve kopan kurdelelerin sarkan uçları
	var ref_y := Hesap.lane_edge(Settings.LANES / 2)
	var fx := screen_x(finish_x())
	for j in Settings.LANES + 1:
		var y := Hesap.lane_edge(j)
		var s := Settings.LANE_SCALE[mini(j, Settings.LANES - 1)]
		var foot := Vector2(fx + (ref_y - y) * Settings.FINISH_SLANT, y)
		_ground.draw_line(foot, foot + Vector2(0.0, -150.0 * s), OUT, 9.0 * s)
		_ground.draw_line(foot, foot + Vector2(0.0, -150.0 * s), Color.WHITE, 5.0 * s)
		Cizim.daire(_ground, foot + Vector2(0.0, -154.0 * s), 8.0 * s, GOLD)
	for lane: int in _broken:
		var ends := _ribbon_ends(lane)
		for k in 2:
			var p := ends[k]
			var side := 1.0 if k == 0 else -1.0
			var tail := PackedVector2Array([p, p + Vector2(side * 14.0, 26.0), p + Vector2(side * 5.0, 50.0)])
			_ground.draw_polyline(tail, OUT, 12.0, true)
			_ground.draw_polyline(tail, RIBBON, 8.0, true)


func _draw_front() -> void:
	# Sağlam kurdeleler bel hizasında, yarışçıların önünde gerilir
	for lane in Settings.LANES:
		if _broken.has(lane):
			continue
		var ends := _ribbon_ends(lane)
		var sag := PackedVector2Array()
		for k in 9:
			var t := k / 8.0
			sag.append(ends[0].lerp(ends[1], t) + Vector2(0.0, 8.0 * sin(t * PI) + 2.0 * sin(_time * 4.0 + t * 6.0)))
		_front.draw_polyline(sag, OUT, 12.0, true)
		_front.draw_polyline(sag, RIBBON, 8.0, true)


func _draw_event_hud() -> void:
	# Ritim halkası: sporcunun ortasında hedef halka; küçülen halka ritimdeyken altın
	if phase != Phase.WAIT or race_state == RaceState.OVER:
		return
	var c := athlete.center_global() - global_position
	var r := Settings.RING_RADIUS * lane_scale(player_lane)
	var hit := Hesap.on_beat(beat_time, beat())
	_hud.draw_arc(c, r, 0.0, TAU, 40, Color(1, 1, 1, 0.75), 5.0)
	_hud.draw_arc(c, r * Hesap.ring_scale(beat_time, beat()), 0.0, TAU, 48, GOLD if hit else Color(OUT, 0.55), 9.0 if hit else 6.0)
