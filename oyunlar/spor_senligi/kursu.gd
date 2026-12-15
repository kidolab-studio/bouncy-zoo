extends Node2D
# Tören (Podium): dal bitince sporcu ortadaki kürsüye çıkar, arkadaşları tribünde izler. Sağdaki askıda madalya parlar;
# çocuk madalyayı sürükleyip sporcunun göğsüne bırakır (göğüste parlayan halka yeri gösterir; uzağa bırakılan madalya
# askıya döner). Madalya takılınca sporcu sevinir, sesini çıkarır, dans eder; konfeti, alkış, kalpler. Rekor kırıldıysa
# yıldızlı rekor bayrağı kürsünün yanına dikilir, kutlama büyür. Kutlama bitince finished yayılır.
# Kapanış töreni (closing): 12. gün bitince on hayvan aynı formayla uzun bir sahnede sırayla dans eder, gökyüzüne
# balonlar yükselir (oyun konfeti ve final sesini verir, sonra final ekranı).
# Düğüm tasarım alanının sol üstündedir; dokunmayı oyun iletir (touch_down / touch_move / touch_up).

const Settings := preload("res://oyunlar/spor_senligi/ayarlar.gd")
const Animal := preload("res://oyunlar/spor_senligi/hayvan.gd")
const Stands := preload("res://oyunlar/spor_senligi/tribun.gd")
const Medal := preload("res://oyunlar/spor_senligi/madalya.gd")
const OUT := Color("3b2f6b")
const SKY_TOP := Color("ffd9ec")
const SKY_BOTTOM := Color("fff4e0")
const GRASS := Color("8fd66a")
const WOOD := Color("b07ae8")
const WOOD_LIGHT := Color("d2b0ff")
const WOOD_DARK := Color("8a5cc8")

signal finished

var sounds: Node
var effects: Node2D
var athlete: Animal
var medal: Medal
var worn: bool = false                 # madalya takıldı
var record: bool = false               # bu dalda rekor kırıldı (bayrak dikilir)
var closing_mode: bool = false         # kapanış töreni: kürsü ve madalya yok, bütün sporcular sahnede
var cast: Array[Animal] = []           # kapanış töreninde sahnedeki sporcular
var screen := Rect2(0, 0, 1280, 720)

var _stands: Stands
var _front: Node2D                     # kürsü, askı, çimen (tribünün önünde)
var _hud: Node2D                       # göğüsteki hedef halka (en önde)
var _dragging: bool = false
var _drag_target: Vector2
var _busy: bool = false                # madalya askıya dönüyor / takılıyor
var _time: float = 0.0
var _run_id: int = 0


func _ready() -> void:
	_stands = Stands.new()
	add_child(_stands)
	_front = Node2D.new()
	_front.draw.connect(_draw_front)
	add_child(_front)
	_hud = Node2D.new()
	_hud.draw.connect(_draw_hud)
	_hud.z_index = 2
	add_child(_hud)


func layout(screen_local: Rect2) -> void:
	screen = screen_local
	_stands.layout(screen_local)
	queue_redraw()
	_front.queue_redraw()


## Sporcu (formasıyla) kürsüde belirir, madalya askıda bekler
func start(animal_id: String, kit: Dictionary, is_record: bool, medal_rank: int = 1) -> void:
	_run_id += 1
	_clear_cast()
	record = is_record
	worn = false
	_dragging = false
	_busy = false
	if athlete:
		athlete.queue_free()
	athlete = Animal.new()
	add_child(athlete)
	move_child(athlete, _hud.get_index())
	athlete.setup(Settings.animal(animal_id), Settings.ATHLETE_SIZE)
	athlete.set_kit(kit)
	athlete.position = Vector2(Settings.PODIUM_X, Settings.PODIUM_TOP)
	athlete.come_out(0.4)
	if medal:
		medal.queue_free()
	medal = Medal.new()
	medal.z_index = 3
	add_child(medal)
	medal.setup(Settings.MEDAL_RADIUS, medal_rank)
	medal.position = medal_home()
	athlete.watch(to_global(medal.position))
	_stands.setup(Settings.spectators(animal_id), [Settings.PODIUM_X, Settings.MEDAL_STAND.x] as Array[float])
	_stands.support(animal_id, kit)
	_stands.watch(to_global(athlete.position))
	_front.queue_redraw()


func stop() -> void:
	_run_id += 1
	_dragging = false


## Kapanış töreni: on hayvan (forma kit, sporcu ortada) uzun sahnede dans eder
func closing(animal_id: String, kit: Dictionary) -> void:
	_run_id += 1
	_clear_cast()
	closing_mode = true
	worn = true
	if athlete:
		athlete.queue_free()
		athlete = null
	if medal:
		medal.queue_free()
		medal = null
	var ids: Array[String] = []
	for id in Settings.ANIMALS:
		if id != animal_id:
			ids.append(id)
	ids.insert(ids.size() / 2, animal_id)
	var gap := 1060.0 / (ids.size() - 1)
	for i in ids.size():
		var a := Animal.new()
		add_child(a)
		move_child(a, _hud.get_index())
		a.setup(Settings.animal(ids[i]), 150.0 if ids[i] == animal_id else 120.0)
		a.set_kit(kit)
		a.set_happy()
		a.position = Vector2(110.0 + i * gap, Settings.PODIUM_TOP + 40.0)
		a.come_out(0.3 + i * 0.05)
		cast.append(a)
	_stands.setup(Settings.spectators(animal_id), [] as Array[float])
	_stands.support(animal_id, kit)
	_dance_loop(_run_id)
	_front.queue_redraw()


func _dance_loop(my_run: int) -> void:
	var k := 0
	while my_run == _run_id and closing_mode:
		for i in cast.size():
			cast[i].dance(i * 0.06, 2)
		_stands.cheer(true)
		sounds.play("alkis" if k % 2 == 0 else "kikir")
		k += 1
		await get_tree().create_timer(1.4).timeout


func _clear_cast() -> void:
	closing_mode = false
	for a in cast:
		if is_instance_valid(a):
			a.queue_free()
	cast.clear()


## Madalyanın askıdaki yeri (kancanın altında)
func medal_home() -> Vector2:
	return Settings.MEDAL_STAND + Vector2(0.0, Settings.MEDAL_RADIUS * 2.2)


func hint() -> Dictionary:
	if worn or _busy or _dragging or athlete == null:
		return {}
	return IpucuEli.surukle(_to_root(medal.position), _to_root(to_local(athlete.chest_global())))


# --- Dokunma ---

func touch_down(point: Vector2) -> bool:
	if worn or _busy or not medal.contains(point):
		return false
	_dragging = true
	_drag_target = to_local(point) + Vector2(0.0, -Settings.MEDAL_LIFT)
	var tween := medal.create_tween()
	tween.tween_property(medal, "scale", Vector2.ONE * 1.12, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sounds.play("pop", 1.1)
	return true


func touch_move(point: Vector2) -> void:
	if _dragging:
		_drag_target = to_local(point) + Vector2(0.0, -Settings.MEDAL_LIFT)


func touch_up(_point: Vector2) -> void:
	if not _dragging:
		return
	_dragging = false
	if medal.global_position.distance_to(athlete.chest_global()) <= Settings.MEDAL_REACH:
		_put_on()
	else:
		_send_home()


func cancel() -> void:
	if _dragging:
		_dragging = false
		_send_home()


func _send_home() -> void:
	_busy = true
	var tween := medal.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(medal, "position", medal_home(), 0.35)
	tween.parallel().tween_property(medal, "scale", Vector2.ONE, 0.35)
	tween.tween_callback(func() -> void: _busy = false)


# Madalya göğse oturur: sporcuya takılır (onunla sallanır), küçülür; kutlama
func _put_on() -> void:
	worn = true
	_busy = true
	var chest := athlete.chest_global()
	var my_run := _run_id
	var tween := medal.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(medal, "global_position", chest, 0.18)
	await tween.finished
	if my_run != _run_id:
		return
	medal.get_parent().remove_child(medal)
	athlete.attach(medal)
	medal.worn = true
	medal.scale = Vector2.ONE * 1.1
	medal.glow = 1.0
	var settle := medal.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	settle.tween_property(medal, "scale", Vector2.ONE * Settings.ATHLETE_SIZE * 0.115 / Settings.MEDAL_RADIUS, 0.3)
	settle.parallel().tween_method(func(v: float) -> void:
		medal.glow = v
		medal.queue_redraw(), 1.0, 0.0, 1.2)
	_celebrate()


func _celebrate() -> void:
	sounds.play("madalya")
	sounds.set_voice(athlete.data)
	sounds.play("ses", randf_range(0.98, 1.06))
	sounds.play("alkis")
	athlete.unwatch()
	athlete.set_happy()
	athlete.dance(0.1, 3)
	_stands.cheer(true)
	var head := _to_root(athlete.position + Vector2(0.0, -Settings.ATHLETE_SIZE * 0.9))
	effects.sparkle(_to_root(to_local(athlete.chest_global())), 160.0)
	effects.hearts(head, 180.0)
	effects.confetti(90)
	var my_run := _run_id
	if record:
		await get_tree().create_timer(0.5).timeout
		if my_run != _run_id:
			return
		sounds.play("rekor")
		effects.stars(_to_root(_record_flag_foot() + Vector2(0.0, -120.0)), 200.0)
		_front.queue_redraw()
	await get_tree().create_timer(Settings.PODIUM_TIME).timeout
	if my_run != _run_id:
		return
	finished.emit()


func _to_root(local: Vector2) -> Vector2:
	return effects.to_local(to_global(local))


func _record_flag_foot() -> Vector2:
	return Vector2(Settings.PODIUM_X - Settings.PODIUM_SIZE.x * 0.5 - 70.0, Settings.PODIUM_TOP + Settings.PODIUM_SIZE.y)


func _process(delta: float) -> void:
	_time += delta
	if _dragging and medal:
		medal.position = medal.position.lerp(_drag_target, 1.0 - exp(-28.0 * delta))
	if closing_mode:
		queue_redraw()
	if medal and not worn:
		medal.glow = 0.5 + 0.5 * sin(_time * 4.0)
		medal.queue_redraw()
	_hud.queue_redraw()


# --- Çizim ---

func _draw() -> void:
	var top := screen.position.y
	var bands := 8
	for i in bands:
		var y0 := lerpf(top, Settings.STAND_TOP, float(i) / bands)
		var y1 := lerpf(top, Settings.STAND_TOP, float(i + 1) / bands)
		draw_rect(Rect2(screen.position.x, y0, screen.size.x, y1 - y0 + 1.0), SKY_TOP.lerp(SKY_BOTTOM, float(i) / (bands - 1)))
	# Gökte balonlar (kapanışta çok sayıda, yukarı süzülür)
	var balloons: Array[Vector3] = [Vector3(180, 120, 0), Vector3(380, 70, 1), Vector3(900, 90, 2), Vector3(1120, 150, 3)]
	if closing_mode:
		balloons.clear()
		for k in 14:
			var span := Settings.STAND_TOP + 160.0 - screen.position.y
			var y := Settings.STAND_TOP + 60.0 - fmod(_time * (50.0 + k * 7.0) + k * 97.0, span)
			balloons.append(Vector3(fmod(k * 173.0, screen.size.x) + screen.position.x + 20.0 * sin(_time + k), y, k % 4))
	for b in balloons:
		var c: Color = [Color("ff5a6e"), Color("ffd23f"), Color("4fa8ff"), Color("5cc95c")][int(b.z)]
		var at := Vector2(b.x, b.y)
		draw_line(at + Vector2(0, 34), at + Vector2(6, 90), Color(OUT, 0.6), 2.0)
		draw_set_transform(at, 0.0, Vector2(0.85, 1.0))
		Cizim.daire(self, Vector2.ZERO, 34.0, c)
		draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 32, OUT, 3.0)
		Cizim.daire(self, Vector2(-12, -12), 7.0, Color(1, 1, 1, 0.6))
		draw_set_transform(Vector2.ZERO)


func _draw_front() -> void:
	var left := screen.position.x - 10.0
	var right := screen.end.x + 10.0
	var stand_bottom := Settings.STAND_TOP + Settings.STAND_ROWS * Settings.STAND_ROW_HEIGHT
	_front.draw_rect(Rect2(left, stand_bottom, right - left, screen.end.y - stand_bottom + 10.0), GRASS)
	if closing_mode:
		# Kapanış sahnesi: ekran boyunca uzun mor sahne, önünde yıldızlar
		var stage := Rect2(left, Settings.PODIUM_TOP + 40.0, right - left, 90.0)
		_front.draw_rect(Rect2(stage.position + Vector2(0, -14), Vector2(stage.size.x, 20)), WOOD_LIGHT)
		_front.draw_rect(Rect2(stage.position + Vector2(0, 6), Vector2(stage.size.x, stage.size.y - 6)), WOOD)
		_front.draw_line(stage.position + Vector2(0, 6), stage.position + Vector2(stage.size.x, 6), OUT, 3.0)
		var x := left - fmod(left, 120.0) + 60.0
		while x < right:
			_star(Vector2(x, stage.position.y + 50.0), 16.0, Color("ffcc33"))
			x += 120.0
		return
	# Kürsü: üst yüz açık, ön yüz, ortada altın yıldız
	var size := Settings.PODIUM_SIZE
	var body := Rect2(Settings.PODIUM_X - size.x / 2.0, Settings.PODIUM_TOP, size.x, size.y)
	_front.draw_rect(Rect2(body.position + Vector2(-8, -16), Vector2(size.x + 16, 22)), WOOD_LIGHT)
	_front.draw_rect(Rect2(body.position + Vector2(-8, -16), Vector2(size.x + 16, 22)), OUT, false, 3.0)
	_front.draw_rect(Rect2(body.position + Vector2(0, 6), Vector2(size.x, size.y - 6)), WOOD)
	_front.draw_rect(Rect2(body.position + Vector2(0, size.y - 18), Vector2(size.x, 18)), WOOD_DARK)
	_front.draw_rect(Rect2(body.position + Vector2(0, 6), Vector2(size.x, size.y - 6)), OUT, false, 3.0)
	_star(body.get_center() + Vector2(0, 10), 34.0, Color("ffcc33"))
	# Madalya askısı: yerden direk, üstte kol ve kanca
	var hook := Settings.MEDAL_STAND
	var foot := Vector2(hook.x + 70.0, Settings.PODIUM_TOP + size.y)
	_front.draw_line(foot, Vector2(foot.x, hook.y - 20.0), OUT, 12.0)
	_front.draw_line(foot, Vector2(foot.x, hook.y - 20.0), Color("ffb347"), 7.0)
	_front.draw_line(Vector2(foot.x, hook.y - 20.0), hook + Vector2(0, -20), OUT, 12.0)
	_front.draw_line(Vector2(foot.x, hook.y - 20.0), hook + Vector2(0, -20), Color("ffb347"), 7.0)
	_front.draw_arc(hook + Vector2(0, -8), 12.0, -PI / 2.0, PI, 16, OUT, 5.0)
	_front.draw_rect(Rect2(foot + Vector2(-40, -10), Vector2(80, 14)), OUT)
	# Rekor bayrağı (madalya takıldıktan sonra)
	if record and worn:
		var flag_foot := _record_flag_foot()
		var top := flag_foot + Vector2(0, -190)
		_front.draw_line(flag_foot, top, OUT, 6.0)
		var flag := PackedVector2Array([top, top + Vector2(90, 30), top + Vector2(0, 60)])
		_front.draw_colored_polygon(flag, Color("ffcc33"))
		flag.append(flag[0])
		_front.draw_polyline(flag, OUT, 3.0)
		_star(top + Vector2(32, 30), 14.0, Color.WHITE)


func _star(c: Vector2, r: float, color: Color) -> void:
	var star := PackedVector2Array()
	for k in 10:
		star.append(c + Vector2.from_angle(-PI / 2.0 + PI * k / 5.0) * (r if k % 2 == 0 else r * 0.45))
	_front.draw_colored_polygon(star, color)
	star.append(star[0])
	_front.draw_polyline(star, OUT, 3.0)


func _draw_hud() -> void:
	# Göğüste madalyanın yerini gösteren nabız gibi atan halka (madalya takılana kadar)
	if worn or athlete == null or closing_mode:
		return
	var c := to_local(athlete.chest_global())
	var r := Settings.ATHLETE_SIZE * 0.115 + 6.0 * sin(_time * 5.0)
	_hud.draw_arc(c, r + 8.0, 0.0, TAU, 40, Color(1, 0.9, 0.3, 0.9), 6.0)
	_hud.draw_arc(c, r + 8.0, 0.0, TAU, 40, Color(1, 1, 1, 0.6), 2.0)
