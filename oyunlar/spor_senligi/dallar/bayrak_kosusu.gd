extends "res://oyunlar/spor_senligi/dallar/dal.gd"
# Bayrak koşusu (TAP + HANDOFF; 12. gün, meydanda): pistte dört koşucu; çocuğun sporcusu ilk koşucu, üç takım arkadaşı
# (başka hayvanlar, aynı formayla) sıradaki bekleme yerlerinde. Çocuk ekrana dokundukça koşan sporcu hızlanır,
# dokunmayınca yavaşlayıp durur. Sıradaki arkadaşına varınca durur, elindeki sopa parlar; çocuk sopayı arkadaşın eline
# sürükler (uzağa bırakılan sopa geri döner), arkadaş koşmaya başlar. Dördüncü koşucu bitiş kurdelesini koparınca takım
# dans eder, dal biter. Rekor yok.

enum Phase { RUN, HANDOFF, DONE }

const BATON := Color("ff5a3d")
const BATON_TIP := Color("ffd23f")
const RIBBON := Color("ff5a7a")

var phase: Phase = Phase.DONE
var runner: int = 0                    # koşan koşucu (0..3)
var speed: float = 0.0
var team: Array[Animal] = []           # dört koşucu (0: çocuğun sporcusu)
var baton := Vector2.ZERO              # sopanın yeri (yerel)

var _dragging: bool = false
var _drag_target := Vector2.ZERO
var _ribbon_broken: bool = false


func _begin() -> void:
	for m in team:
		if is_instance_valid(m) and m != athlete:
			m.queue_free()
	team.clear()
	team.append(athlete)
	var mates := Settings.spectators(athlete_id)
	for i in range(1, Settings.RELAY_STATIONS.size()):
		var mate := Animal.new()
		add_child(mate)
		move_child(mate, athlete.get_index())
		mate.setup(Settings.animal(mates[i]), Settings.ATHLETE_SIZE * 0.9)
		mate.set_kit(kit)
		team.append(mate)
	# Tribünde takımdakiler dışındaki hayvanlar (aynı hayvan iki yerde görünmesin)
	var fans: Array[String] = []
	for id in Settings.ANIMALS:
		if id != athlete_id and not mates.slice(1, Settings.RELAY_STATIONS.size()).has(id):
			fans.append(id)
	_stands.setup(fans)
	for i in team.size():
		team[i].position = Vector2(Settings.RELAY_STATIONS[i], Settings.GROUND_Y)
		team[i].eager = i == 0
	runner = 0
	speed = 0.0
	_dragging = false
	_ribbon_broken = false
	_stands.watch(to_global(athlete.position))
	phase = Phase.RUN


## Sopanın koşucunun elindeki yeri
func hand(i: int) -> Vector2:
	return team[i].position + Vector2(40.0, -Settings.ATHLETE_SIZE * 0.32)


## Koşucunun varacağı yer: sıradaki arkadaşın biraz gerisi ya da bitiş
func goal(i: int) -> float:
	if i + 1 < team.size():
		return Settings.RELAY_STATIONS[i + 1] - 150.0
	return Settings.RELAY_FINISH


func touch_down(point: Vector2) -> bool:
	match phase:
		Phase.RUN:
			speed = minf(speed + Settings.RELAY_TAP, Settings.RELAY_MAX)
			return true
		Phase.HANDOFF:
			if to_local(point).distance_to(baton) <= 90.0:
				_dragging = true
				_drag_target = to_local(point) + Vector2(0.0, -Settings.BATON_LIFT)
				sounds.play("pop", 1.1)
				return true
	return false


func touch_move(point: Vector2) -> void:
	if _dragging:
		_drag_target = to_local(point) + Vector2(0.0, -Settings.BATON_LIFT)


func touch_up(_point: Vector2) -> void:
	if not _dragging:
		return
	_dragging = false
	var next := runner + 1
	if baton.distance_to(hand(next)) <= Settings.RELAY_REACH:
		_pass_to(next)
	else:
		var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(self, "baton", hand(runner), 0.3)


func cancel() -> void:
	if _dragging:
		_dragging = false
		baton = hand(runner)


func stop() -> void:
	super.stop()
	phase = Phase.DONE
	_dragging = false


func hint() -> Dictionary:
	match phase:
		Phase.RUN:
			if speed < 60.0:
				return IpucuEli.dokun(to_screen(team[runner].position + Vector2(0.0, -Settings.ATHLETE_SIZE * 0.5)))
		Phase.HANDOFF:
			if not _dragging:
				return IpucuEli.surukle(to_screen(baton), to_screen(hand(runner + 1)))
	return {}


func _pass_to(next: int) -> void:
	sounds.play("madalya", 1.3)
	effects.sparkle(to_screen(hand(next)), 160.0)
	team[runner].eager = false
	team[runner].run_amount = 0.0
	team[runner].cheer()
	runner = next
	team[runner].eager = true
	team[runner].cheer()
	speed = Settings.RELAY_TAP
	phase = Phase.RUN
	sounds.play("duduk", 1.1)


func _tick(delta: float) -> void:
	if phase == Phase.HANDOFF:
		if _dragging:
			baton = baton.lerp(_drag_target, 1.0 - exp(-28.0 * delta))
		return
	if phase != Phase.RUN:
		return
	var who := team[runner]
	speed = maxf(speed - Settings.RELAY_DECAY * delta, 0.0)
	who.position.x = minf(who.position.x + speed * delta, goal(runner))
	who.run_amount = clampf(speed / Settings.RELAY_MAX, 0.0, 1.0) if speed > 1.0 else 0.0
	baton = hand(runner)
	_stands.watch(to_global(who.position))
	if who.position.x >= goal(runner) - 0.5:
		who.run_amount = 0.0
		speed = 0.0
		if runner + 1 < team.size():
			phase = Phase.HANDOFF
			team[runner + 1].watch(to_global(baton))
			sounds.play("temiz", 1.1)
		else:
			phase = Phase.DONE
			_ribbon_broken = true
			for i in team.size():
				team[i].eager = false
				team[i].dance(i * 0.1, 3)
			effects.stars(to_screen(Vector2(Settings.RELAY_FINISH, Settings.GROUND_Y - 120.0)), 180.0)
			_finish(1.0, true)


func _on_step() -> void:
	if phase == Phase.RUN:
		sounds.play("kosu", randf_range(0.9, 1.15))


# --- Çizim ---

func _draw_ground() -> void:
	var track := _draw_track(screen.end.x + 10.0)
	# Bekleme yerleri: her koşucunun önünde renkli halka
	for i in Settings.RELAY_STATIONS.size():
		var x := Settings.RELAY_STATIONS[i]
		_ground.draw_set_transform(Vector2(x, Settings.GROUND_Y + 8.0), 0.0, Vector2(1.0, 0.3))
		_ground.draw_arc(Vector2.ZERO, 60.0, 0.0, TAU, 32, Color(1, 1, 1, 0.8), 6.0)
		_ground.draw_set_transform(Vector2.ZERO)
	# Bitiş: dama desenli çizgi, iki direk
	var cell := 12.0
	var y := track.x + 4.0
	var row := 0
	while y < track.y - 14.0:
		for k in 2:
			_ground.draw_rect(Rect2(Settings.RELAY_FINISH - cell + k * cell, y, cell, minf(cell, track.y - 14.0 - y)), Color.WHITE if (row + k) % 2 == 0 else OUT)
		y += cell
		row += 1
	for side in [-1.0, 1.0]:
		var foot := Vector2(Settings.RELAY_FINISH + side * 60.0, Settings.GROUND_Y + 30.0)
		_ground.draw_line(foot, Vector2(foot.x, Settings.GROUND_Y - 160.0), OUT, 9.0)
		_ground.draw_line(foot, Vector2(foot.x, Settings.GROUND_Y - 160.0), Color.WHITE, 5.0)
		Cizim.daire(_ground, Vector2(foot.x, Settings.GROUND_Y - 164.0), 8.0, GOLD)
		if _ribbon_broken:
			var p := Vector2(foot.x, Settings.GROUND_Y - 62.0)
			var tail := PackedVector2Array([p, p + Vector2(-side * 16.0, 26.0), p + Vector2(-side * 6.0, 52.0)])
			_ground.draw_polyline(tail, OUT, 12.0, true)
			_ground.draw_polyline(tail, RIBBON, 8.0, true)


func _draw_front() -> void:
	if not _ribbon_broken:
		var a := Vector2(Settings.RELAY_FINISH - 60.0, Settings.GROUND_Y - 62.0)
		var b := Vector2(Settings.RELAY_FINISH + 60.0, Settings.GROUND_Y - 62.0)
		_front.draw_line(a, b, OUT, 12.0)
		_front.draw_line(a, b, RIBBON, 8.0)
	# Sopa: koşucunun elinde ya da parmakta; devirde parlar, arkadaşın eli halkayla gösterilir
	if phase == Phase.HANDOFF:
		var target := hand(runner + 1)
		_front.draw_arc(target, 34.0 + 5.0 * sin(_time * 5.0), 0.0, TAU, 32, Color(GOLD, 0.9), 6.0)
		Cizim.daire(_front, baton, 30.0 + 4.0 * sin(_time * 6.0), Color(GOLD, 0.35))
	if phase != Phase.DONE:
		var dir := Vector2.from_angle(-0.5)
		_front.draw_line(baton - dir * 26.0, baton + dir * 26.0, OUT, 15.0)
		_front.draw_line(baton - dir * 26.0, baton + dir * 26.0, BATON, 10.0)
		_front.draw_line(baton + dir * 14.0, baton + dir * 26.0, BATON_TIP, 10.0)


func _draw_hud() -> void:
	# Dört koşucunun noktası: koşmuş olanlar altın, koşan nabız gibi atar
	var filled := []
	for i in runner:
		filled.append(true)
	if phase == Phase.DONE and _ribbon_broken:
		filled.append(true)
	_draw_dots(team.size(), filled, GOLD, runner if phase != Phase.DONE else -1)
