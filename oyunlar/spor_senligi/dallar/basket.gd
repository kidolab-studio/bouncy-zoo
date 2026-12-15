extends "res://oyunlar/spor_senligi/dallar/dal.gd"
# Basket (FLING): yandan görünen saha; solda top elinde sporcu, sağda pano, çember ve file.
# Çocuk topa dokunup parmağını atmak istediği yöne sürükler (uzaklık = güç): kesik noktalı yörünge topun yolunun başını
# gösterir. Bırakınca top uçar; panoya çarparsa geri seker, çemberin içinden geçerse basket (file sallanır, alkış), kenara
# değerse seker. Giremeyen top yalnızca kıkırdatır. ayarlar.gd EVENTS atış sayısı kadar atış; sonuç giren atış sayısı
# (rekor: üstteki noktalarda bayrak). Topun hareketi hesap.gd ball_step'te (testler aynısını kullanır).

enum Phase { READY, AIM, FLY, DONE }

const FLOOR := Color("f2c58a")
const FLOOR_DARK := Color("e0aa66")
const BALL := Color("ff8a3d")
const BALL_DARK := Color("c45a1e")
const RIM_COLOR := Color("ff5a3d")
const GREAT_SCORE := 3

var phase: Phase = Phase.DONE
var shot_index: int = 0
var results: Array[bool] = []          # atışlar: girdi mi
var aim := Vector2.ZERO                # parmak - top (nişan)
var shot: Dictionary = {}              # uçan topun durumu (hesap.gd new_shot)

var _ball_rot: float = 0.0
var _net: float = 0.0                  # filenin sallanması (1 → 0)


func _begin() -> void:
	shot_index = 0
	results.clear()
	athlete.position = Vector2(Settings.SHOOTER_X, Settings.GROUND_Y)
	_ready_shot()


# Çemberin ve direğin arkasında arkadaş oturmaz (görüntü karışmasın)
func _stand_gaps() -> Array[float]:
	return [Settings.RIM.x, Settings.BACKBOARD.end.x + 60.0]


func shots() -> int:
	return int(Settings.EVENTS["basket"]["attempts"])


func scored() -> int:
	return results.count(true)


func ball_position() -> Vector2:
	if phase == Phase.FLY or (phase == Phase.DONE and not shot.is_empty()):
		return shot["pos"]
	return Settings.BALL_HOME


func _ready_shot() -> void:
	phase = Phase.READY
	shot = {}
	aim = Vector2.ZERO
	athlete.eager = false
	athlete.watch(to_global(Settings.RIM))
	_stands.watch(to_global(Settings.BALL_HOME))


func touch_down(point: Vector2) -> bool:
	if phase != Phase.READY or to_local(point).distance_to(Settings.BALL_HOME) > Settings.GRAB_RADIUS:
		return false
	phase = Phase.AIM
	aim = Vector2.ZERO
	athlete.eager = true
	sounds.play("pop", 1.1)
	return true


func touch_move(point: Vector2) -> void:
	if phase == Phase.AIM:
		aim = to_local(point) - Settings.BALL_HOME


func touch_up(_point: Vector2) -> void:
	if phase != Phase.AIM:
		return
	if aim.length() < Settings.THROW_MIN_DRAG:
		_ready_shot()
		return
	shot = Hesap.new_shot(Hesap.throw_velocity(aim))
	phase = Phase.FLY
	athlete.hop()
	sounds.play("atis", randf_range(0.95, 1.08))


func cancel() -> void:
	if phase == Phase.AIM:
		_ready_shot()


func stop() -> void:
	super.stop()
	phase = Phase.DONE


func hint() -> Dictionary:
	if phase == Phase.READY:
		var from := to_screen(Settings.BALL_HOME)
		return IpucuEli.surukle(from, from + Hesap.ideal_drag())
	return {}


func _tick(delta: float) -> void:
	_net = maxf(_net - delta * 1.6, 0.0)
	if phase != Phase.FLY:
		return
	var was_scored: bool = shot["scored"]
	var was_rim: bool = shot["rim"]
	var was_board: bool = shot["board"]
	var bounces: int = shot["bounces"]
	for k in 2:
		Hesap.ball_step(shot, delta / 2.0)
	_ball_rot += (shot["vel"] as Vector2).x * delta / Settings.BALL_RADIUS
	_stands.watch(to_global(shot["pos"]))
	if shot["scored"] and not was_scored:
		_score()
	if shot["rim"] and not was_rim:
		sounds.play("cember", randf_range(0.95, 1.05))
	if shot["board"] and not was_board:
		sounds.play("sekme", 1.2)
	if shot["bounces"] > bounces:
		sounds.play("sekme", randf_range(0.9, 1.0))
	if shot["done"]:
		_shot_over()


func _score() -> void:
	_net = 1.0
	sounds.play("file")
	effects.sparkle(to_screen(Settings.RIM + Vector2(0, 30)), 200.0)
	effects.stars(to_screen(Settings.RIM + Vector2(0, 20)), 120.0)
	athlete.cheer()
	_stands.cheer(false)


func _shot_over() -> void:
	phase = Phase.DONE
	var ok: bool = shot["scored"]
	results.append(ok)
	shot_index += 1
	athlete.eager = false
	if not ok:
		sounds.play("kikir")
		athlete.hop()
	if not await _wait(0.5):
		return
	if shot_index >= shots():
		shot = {}
		_finish(scored(), scored() >= GREAT_SCORE, Settings.rank_for(scored(), Settings.TIER_BASKET))
		return
	_ready_shot()
	sounds.play("pop")


# --- Çizim ---

func _draw_ground() -> void:
	var left := screen.position.x - 10.0
	var right := screen.end.x + 10.0
	var stand_bottom := Settings.STAND_TOP + Settings.STAND_ROWS * Settings.STAND_ROW_HEIGHT
	# Tahta saha: ekran boyunca, tahta çizgileri; altta boyalı alan ve çizgiler
	_ground.draw_rect(Rect2(left, stand_bottom, right - left, screen.end.y - stand_bottom + 10.0), FLOOR)
	var y := stand_bottom + 30.0
	while y < screen.end.y:
		_ground.draw_line(Vector2(left, y), Vector2(right, y), FLOOR_DARK, 2.0)
		y += 34.0
	_ground.draw_line(Vector2(left, stand_bottom), Vector2(right, stand_bottom), OUT, 4.0)
	var key := PackedVector2Array([Vector2(800, Settings.GROUND_Y - 30.0), Vector2(1180, Settings.GROUND_Y - 30.0),
		Vector2(1220, Settings.GROUND_Y + 70.0), Vector2(760, Settings.GROUND_Y + 70.0)])
	_ground.draw_colored_polygon(key, Color("ff9f6a", 0.55))
	key.append(key[0])
	_ground.draw_polyline(key, Color.WHITE, 5.0)
	_ground.draw_arc(Vector2(Settings.SHOOTER_X + 20.0, Settings.GROUND_Y + 20.0), 120.0, PI * 1.05, PI * 1.95, 20, Color(1, 1, 1, 0.8), 5.0)
	# Direk, kol, pano
	var board := Settings.BACKBOARD
	var pole_x := board.end.x + 70.0
	_ground.draw_line(Vector2(pole_x, Settings.GROUND_Y + 40.0), Vector2(pole_x, board.position.y + 40.0), OUT, 18.0)
	_ground.draw_line(Vector2(pole_x, Settings.GROUND_Y + 40.0), Vector2(pole_x, board.position.y + 40.0), Color("4f9df0"), 12.0)
	_ground.draw_line(Vector2(pole_x, board.position.y + 50.0), Vector2(board.end.x, board.position.y + 70.0), OUT, 12.0)
	_ground.draw_line(Vector2(pole_x, board.position.y + 50.0), Vector2(board.end.x, board.position.y + 70.0), Color("4f9df0"), 7.0)
	_ground.draw_rect(Rect2(pole_x - 40.0, Settings.GROUND_Y + 30.0, 80.0, 22.0), OUT)
	_ground.draw_rect(board.grow_individual(0, 0, 14, 0), Color.WHITE)
	_ground.draw_rect(Rect2(board.position.x + 3.0, Settings.RIM.y - 66.0, board.size.x + 8.0, 54.0), RIM_COLOR, false, 4.0)
	_ground.draw_rect(board.grow_individual(0, 0, 14, 0), OUT, false, 4.0)
	# Çemberin arka yarısı (top önünden geçer)
	_rim_half(_ground, true)


func _draw_front() -> void:
	# Top: elde, nişanda ya da havada; sonra çemberin ön yarısı ve file (top içinden geçerken arkada kalır)
	if phase != Phase.DONE or not shot.is_empty():
		_draw_ball(_front, ball_position(), _ball_rot)
	_draw_net()
	_rim_half(_front, false)


func _rim_half(ci: Node2D, back: bool) -> void:
	var c := Settings.RIM
	var pts := PackedVector2Array()
	for k in 17:
		var a := (PI + PI * k / 16.0) if back else (PI * k / 16.0)
		pts.append(c + Vector2(cos(a) * Settings.RIM_HALF, sin(a) * 12.0))
	ci.draw_polyline(pts, OUT, 11.0, true)
	ci.draw_polyline(pts, RIM_COLOR, 6.0, true)
	if back:
		ci.draw_line(c + Vector2(Settings.RIM_HALF, 0), Settings.BACKBOARD.position + Vector2(0, c.y - Settings.BACKBOARD.position.y), OUT, 8.0)


func _draw_net() -> void:
	var c := Settings.RIM
	var stretch := 1.0 + 0.35 * sin(_net * PI)
	var depth := 72.0 * stretch
	var sway := 6.0 * sin(_time * 2.0) + 10.0 * _net * sin(_time * 18.0)
	for k in 7:
		var t := k / 6.0
		var top := c + Vector2(lerpf(-Settings.RIM_HALF, Settings.RIM_HALF, t), 10.0 * sin(t * PI))
		var bottom := c + Vector2(lerpf(-Settings.RIM_HALF * 0.55, Settings.RIM_HALF * 0.55, t) + sway, depth)
		_front.draw_line(top, bottom, Color(1, 1, 1, 0.9), 3.0)
	for k in 3:
		var t := (k + 1) / 4.0
		var half := lerpf(Settings.RIM_HALF, Settings.RIM_HALF * 0.55, t)
		_front.draw_line(c + Vector2(-half + sway * t, depth * t), c + Vector2(half + sway * t, depth * t), Color(1, 1, 1, 0.8), 2.5)


static func _draw_ball(ci: Node2D, at: Vector2, rot: float) -> void:
	var r := Settings.BALL_RADIUS
	Cizim.daire(ci, at, r + 3.0, OUT)
	Cizim.daire(ci, at, r, BALL)
	var line := Color(BALL_DARK, 0.9)
	ci.draw_line(at + Vector2.from_angle(rot) * r, at - Vector2.from_angle(rot) * r, line, 3.0)
	ci.draw_line(at + Vector2.from_angle(rot + PI / 2.0) * r, at - Vector2.from_angle(rot + PI / 2.0) * r, line, 3.0)
	ci.draw_arc(at + Vector2.from_angle(rot) * r * 1.25, r * 0.85, rot + PI * 0.68, rot + PI * 1.32, 12, line, 3.0)
	ci.draw_arc(at - Vector2.from_angle(rot) * r * 1.25, r * 0.85, rot - PI * 0.32, rot + PI * 0.32, 12, line, 3.0)
	Cizim.daire(ci, at + Vector2(-r * 0.35, -r * 0.4), r * 0.18, Color(1, 1, 1, 0.55))


func _draw_hud() -> void:
	# Atış noktaları: giren turuncu, giremeyen soluk; rekor kadar atışın noktasında bayrak
	var filled := []
	for ok in results:
		filled.append(ok)
	var record_at := int(record) - 1 if record > 0.0 else -1
	_draw_dots(shots(), filled, BALL, shot_index if shot_index < shots() else -1, record_at)
	match phase:
		Phase.READY:
			# Elde parlayan top
			_hud.draw_arc(Settings.BALL_HOME, Settings.BALL_RADIUS + 12.0 + 4.0 * sin(_time * 5.0), 0.0, TAU, 32, Color(GOLD, 0.8), 5.0)
		Phase.AIM:
			# Kesik noktalı yörünge (yolun başı) ve topu çekme çizgisi
			var v := Hesap.throw_velocity(aim)
			var t := 0.04
			while t <= Settings.PREVIEW_TIME:
				var p := Hesap.ball_point(Settings.BALL_HOME, v, t)
				var fade := 1.0 - t / Settings.PREVIEW_TIME * 0.7
				Cizim.daire(_hud, p, 9.0, Color(OUT, 0.5 * fade))
				Cizim.daire(_hud, p, 6.5, Color(1, 1, 1, 0.95 * fade))
				t += 0.04
			if aim.length() >= Settings.THROW_MIN_DRAG:
				_hud.draw_line(Settings.BALL_HOME, Settings.BALL_HOME + aim, Color(GOLD, 0.6), 6.0)
