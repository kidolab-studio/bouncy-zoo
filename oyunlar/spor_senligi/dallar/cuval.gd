extends "res://oyunlar/spor_senligi/dallar/dal.gd"
# Çuval yarışı (TAP): sporcu çuvalın içinde, pistin solundan bitiş çizgisindeki kurdeleye zıplar. Her dokunuşta bir hop
# (havadayken dokunuşlar sayılmaz). İnişten sonra sporcunun çevresinde bir halka büyükten küçülür; halka hedef halkaya
# vardığında (ritimde) dokunmak süper hop'tur: daha uzun ve yüksek, yıldız ve çın sesi. Halka kaçarsa yeniden küçülür;
# ceza yok, normal hop da ilerletir. Kurdele kopunca dal biter. Sonuç: süper hop sayısı (rekor: üstte boş yıldız yuvaları).
# Ritim hesap.gd'de (ring_scale, on_beat).

enum Phase { WAIT, HOP, DONE }

const SACK := Color("d9a86a")
const SACK_DARK := Color("b07a4a")
const RIBBON := Color("ff5a7a")
const GREAT_SUPERS := 6                # bu kadar süper hop: büyük kutlama

var phase: Phase = Phase.DONE
var hops: int = 0
var supers: int = 0
var super_hop: bool = false            # havadaki hop süper mi
var beat_time: float = 0.0             # inişten beri geçen süre (halka)

var _hop: float = 0.0                  # hop'un ilerleyişi (0..1)
var _from_x: float = 0.0
var _to_x: float = 0.0
var _ribbon_broken: bool = false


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
		draw_circle(Vector2(128, 192), 7.0, Color("8a5a2c"))
		draw_line(Vector2(128, 192), Vector2(114, 212), Color("8a5a2c"), 5.0)
		draw_line(Vector2(128, 192), Vector2(142, 212), Color("8a5a2c"), 5.0)


func _begin() -> void:
	hops = 0
	supers = 0
	super_hop = false
	beat_time = 0.0
	_ribbon_broken = false
	athlete.position = Vector2(Settings.SACK_START_X, Settings.GROUND_Y)
	athlete.add_body_overlay(Sack.new())
	athlete.eager = true
	_stands.watch(to_global(athlete.position))
	phase = Phase.WAIT


## Halkanın küçülme süresi (düzeye göre)
func beat() -> float:
	return Settings.LEVEL_BEAT_TIME[level]


func touch_down(_point: Vector2) -> bool:
	if phase == Phase.DONE:
		return false
	if phase == Phase.WAIT:
		_jump(Hesap.on_beat(beat_time, beat()))
	return true


func stop() -> void:
	super.stop()
	phase = Phase.DONE


func hint() -> Dictionary:
	if phase == Phase.WAIT and hops == 0:
		return IpucuEli.dokun(to_screen(athlete.center_global() - global_position))
	return {}


func _jump(is_super: bool) -> void:
	super_hop = is_super
	_from_x = athlete.position.x
	_to_x = minf(_from_x + (Settings.SUPER_DISTANCE if is_super else Settings.HOP_DISTANCE), Settings.FINISH_X)
	_hop = 0.0
	phase = Phase.HOP
	hops += 1
	if is_super:
		supers += 1
		sounds.play("super", randf_range(0.95, 1.1))
		effects.sparkle(to_screen(athlete.position + Vector2(0.0, -Settings.ATHLETE_SIZE * 0.5)), 180.0)
	sounds.play("hop", randf_range(0.92, 1.1))


func _tick(delta: float) -> void:
	match phase:
		Phase.WAIT:
			beat_time += delta
		Phase.HOP:
			_hop = minf(_hop + delta / Settings.HOP_TIME, 1.0)
			var height := Settings.SUPER_HEIGHT if super_hop else Settings.HOP_HEIGHT
			athlete.position = Vector2(lerpf(_from_x, _to_x, _hop), Settings.GROUND_Y - 4.0 * height * _hop * (1.0 - _hop))
			athlete.air_lean = 0.12 * sin(_hop * PI)
			if _hop >= 1.0:
				_land()


func _land() -> void:
	athlete.air_lean = 0.0
	effects.puff(to_screen(athlete.position), 110.0, 6)
	var squash := athlete.create_tween()
	squash.tween_property(athlete, "scale", Vector2(1.12, 0.88), 0.06)
	squash.tween_property(athlete, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if athlete.position.x >= Settings.FINISH_X - 0.5:
		phase = Phase.DONE
		_ribbon_broken = true
		athlete.eager = false
		effects.stars(to_screen(Vector2(Settings.FINISH_X, Settings.GROUND_Y - 120.0)), 160.0)
		_finish(supers, supers >= GREAT_SUPERS)
		return
	phase = Phase.WAIT
	beat_time = 0.0


# --- Çizim ---

func _draw_ground() -> void:
	var track := _draw_track(screen.end.x + 10.0)
	# Başlangıç ve bitiş çizgileri (bitiş: dama desenli; sporcu üstünde durur)
	_ground.draw_line(Vector2(Settings.SACK_START_X + 40.0, track.x + 4.0), Vector2(Settings.SACK_START_X + 40.0, track.y - 14.0), Color.WHITE, 6.0)
	var cell := 12.0
	var y := track.x + 4.0
	var row := 0
	while y < track.y - 14.0:
		for k in 2:
			var c := Color.WHITE if (row + k) % 2 == 0 else OUT
			_ground.draw_rect(Rect2(Settings.FINISH_X - cell + k * cell, y, cell, minf(cell, track.y - 14.0 - y)), c)
		y += cell
		row += 1
	# Kurdele direkleri ve kurdele (kopunca iki ucu sarkar)
	var top := Settings.GROUND_Y - 150.0
	for side in [-1.0, 1.0]:
		var foot := Vector2(Settings.FINISH_X + 40.0 + side * 60.0, Settings.GROUND_Y + 30.0)
		_ground.draw_line(foot, Vector2(foot.x, top - 10.0), OUT, 9.0)
		_ground.draw_line(foot, Vector2(foot.x, top - 10.0), Color.WHITE, 5.0)
		_ground.draw_circle(Vector2(foot.x, top - 14.0), 8.0, GOLD)
	# Kopan kurdelenin uçları direklerden sarkar (sporcunun arkasında)
	if _ribbon_broken:
		for end in [[_ribbon_end(-1.0), 1.0], [_ribbon_end(1.0), -1.0]]:
			var p: Vector2 = end[0]
			var side: float = end[1]
			var tail := PackedVector2Array([p, p + Vector2(side * 16.0, 26.0), p + Vector2(side * 6.0, 52.0)])
			_ground.draw_polyline(tail, OUT, 12.0, true)
			_ground.draw_polyline(tail, RIBBON, 8.0, true)


# Kurdelenin direğe bağlandığı yer (side -1 sol, 1 sağ direk)
func _ribbon_end(side: float) -> Vector2:
	return Vector2(Settings.FINISH_X + 40.0 + side * 60.0, Settings.GROUND_Y - 62.0)


func _draw_front() -> void:
	# Kurdele bel hizasında, sporcunun önünde gerilir (kopunca uçları zeminde, sporcunun arkasında çizilir)
	var a := _ribbon_end(-1.0)
	var b := _ribbon_end(1.0)
	if not _ribbon_broken:
		var sag := PackedVector2Array()
		for k in 9:
			var t := k / 8.0
			sag.append(a.lerp(b, t) + Vector2(0.0, 10.0 * sin(t * PI) + 2.0 * sin(_time * 4.0 + t * 6.0)))
		_front.draw_polyline(sag, OUT, 12.0, true)
		_front.draw_polyline(sag, RIBBON, 8.0, true)


func _draw_hud() -> void:
	# Süper hop yıldızları (üstte ortada): kazanılanlar altın; rekor kadar boş yuva (rekor geçilince yuvalar dolar)
	var slots := maxi(supers, int(record)) if record >= 0.0 else supers
	var gap := minf(52.0, 900.0 / maxf(1.0, slots))
	for i in slots:
		var c := Vector2(640.0 + (i - (slots - 1) / 2.0) * gap, 70.0)
		var pts := star(c, gap * 0.4)
		if i < supers:
			_hud.draw_colored_polygon(pts, GOLD)
		else:
			_hud.draw_colored_polygon(pts, Color(1, 1, 1, 0.55))
		pts.append(pts[0])
		_hud.draw_polyline(pts, OUT, 3.0)
	# Ritim halkası: sporcunun ortasında hedef halka; küçülen halka ritimdeyken altın
	if phase != Phase.WAIT:
		return
	var c := athlete.center_global() - global_position
	var r := Settings.RING_RADIUS
	var hit := Hesap.on_beat(beat_time, beat())
	_hud.draw_arc(c, r, 0.0, TAU, 40, Color(1, 1, 1, 0.75), 5.0)
	_hud.draw_arc(c, r * Hesap.ring_scale(beat_time, beat()), 0.0, TAU, 48, GOLD if hit else Color(OUT, 0.55), 9.0 if hit else 6.0)
