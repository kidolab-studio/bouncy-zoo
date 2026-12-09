extends Control
# Hayvan İtfaiyesi (FireGame): 4-8 yaş, yatay ekran, hiç yazı yok, premium oyun (plan: kök ROADMAP.md 15. bölüm).
# İstasyonda alarm çalar, üstte çağrı balonu açılır (yardım isteyen hayvan + olayın simgesi), itfaiyeci direkten kayar.
# Çocuk askıdaki takımı itfaiyeciye sürükler (kask, ceket, çizme giyilir), itfaiyeci araca biner; siren düğmesine
# dokununca lambalar yanar, araç yola çıkar. Olay yerleri:
#   Ağaçta kedi: merdivenin ucunu tutup dalın yanına uzat (merdiven döner ve bölüm bölüm uzar), hayvana dokun (sepete
#   atlar), merdiveni araca indir; hayvan sahibine koşar.
#   Yanan çöp kutusu: itfaiyeci lansla iner; hortumun ucunu musluğa sürükle, pompa kolunu aşağı yukarı çekip depoyu
#   doldur, basılı tutarak suyu alevlere sık (her alev ıslandıkça küçülür, "pıf" diye dumana döner; depo biterse pompa
#   parlar), sonra fana dokun, duman dağılır.
# Sonunda kalpler, dans; araç istasyona döner, sıradaki çağrı gelir. Skor, süre, can yok; yanlış yere bırakılan takım
# ve hortum yerine kayar.
#
# Ayarlar ayarlar.gd'de. Dokunmayı bu script okur: aynı anda tek parmak (ikinci parmak yok sayılır), geri düğmesine
# düşen dokunuş düğmeye gider. Olay yerinde geri düğmesi istasyona (yeni çağrı), istasyonda ana menüye döner.

const Animal := preload("res://oyunlar/hayvan_itfaiyesi/hayvan.gd")
const Truck := preload("res://oyunlar/hayvan_itfaiyesi/itfaiye_araci.gd")
const Ladder := preload("res://oyunlar/hayvan_itfaiyesi/merdiven.gd")
const Gear := preload("res://oyunlar/hayvan_itfaiyesi/takim.gd")
const SirenButton := preload("res://oyunlar/hayvan_itfaiyesi/siren_dugmesi.gd")
const Bubble := preload("res://oyunlar/hayvan_itfaiyesi/cagri_balonu.gd")
const Backdrop := preload("res://oyunlar/hayvan_itfaiyesi/arka_plan.gd")
const Hydrant := preload("res://oyunlar/hayvan_itfaiyesi/musluk.gd")
const Pump := preload("res://oyunlar/hayvan_itfaiyesi/pompa.gd")
const Hose := preload("res://oyunlar/hayvan_itfaiyesi/hortum.gd")
const Flame := preload("res://oyunlar/hayvan_itfaiyesi/alev.gd")
const SmokeFan := preload("res://oyunlar/hayvan_itfaiyesi/fan.gd")
const Effects := preload("res://oyunlar/hayvan_itfaiyesi/efektler.gd")
const Sounds := preload("res://oyunlar/hayvan_itfaiyesi/sesler.gd")
const Settings := preload("res://oyunlar/hayvan_itfaiyesi/ayarlar.gd")
const HoldButton := preload("res://ortak/basili_geri_dugmesi.gd")

enum State { TRANSITION, PLAYING, CELEBRATING }

@export_enum("dikey", "yatay") var ekran_yonu: String = "yatay"

@onready var background: Backdrop = $Background
@onready var truck: Truck = $Truck
@onready var ladder: Ladder = $Truck/Ladder
@onready var pump: Pump = $Truck/Pump
@onready var hydrant: Hydrant = $Hydrant
@onready var hose: Hose = $Hose
@onready var fire: Node2D = $Fire
@onready var fan: SmokeFan = $Fan
@onready var animals: Node2D = $Animals
@onready var siren_button: SirenButton = $Siren
@onready var gear: Gear = $Gear
@onready var bubble: Bubble = $Bubble
@onready var effects: Effects = $Effects
@onready var curtain: ColorRect = $Curtain
@onready var back_button: HoldButton = $BackButton
@onready var sounds: Sounds = $Sounds

var state: State = State.TRANSITION
var screen: String = "station"          # "station" ya da "scene" (olay yeri)
var incident: String = "agac"
var next_incident: String = ""          # boş değilse sıradaki çağrı bu olay olur (testler)
var steps: Array = []                   # çağrının adımları (istasyon + olay)
var step: int = 0
var plan: Dictionary = {}               # yerleşim (ayarlar.gd layout)
var idle_time: float = 0.0
var run_id: int = 0                     # çağrı değişince eski beklemeler devam etmesin

var firefighter: Animal                 # yerdeki itfaiyeci (istasyonda; çöp kutusunda lansla)
var rider: Animal                       # olay yerinde sepetteki itfaiyeci
var caller: Animal                      # yardım isteyen hayvan
var pet: Animal                         # kurtarılacak hayvan
var crew: String = ""                   # itfaiyecinin hayvanı
var caller_id: String = ""
var pet_id: String = ""

var _finger: int = -1
var _ladder_held: bool = false
var _grab_offset: Vector2
var _dressed: bool = false              # takım giyildi (istasyon yerleşimi için)
var _seated: bool = false               # itfaiyeci araçta
var _hose_held: bool = false
var _pump_held: bool = false
var _spraying: bool = false
var _stroke: float = 0.0                # pompa vuruşu için biriken yol
var tank: float = 0.0                   # su deposu 0..1


func _ready() -> void:
	for problem in Settings.problems():
		push_error("Hayvan İtfaiyesi ayarları: " + problem)
	back_button.completed.connect(_on_back)
	ladder.clicked.connect(func() -> void: sounds.play("klak", randf_range(0.95, 1.1)))
	hose.hit = _water_hit
	hose.rate = Settings.WATER_RATE
	hose.splashed.connect(func(at: Vector2) -> void: effects.water(at, plan["animal"] * 0.3, Vector2.UP, 2))
	_layout()
	EkranYardimcisi.degisince(_layout)
	get_viewport().size_changed.connect(_layout)
	_new_call()
	IpucuEli.ekle(self, "hayvan_itfaiyesi", _ipucu)


func _exit_tree() -> void:
	_set_back_capture(false)


func _on_back() -> void:
	if screen == "scene":
		back_button.reset()                 # sahne değişmiyor: düğme yeniden çalışsın
		_back_to_station()
	else:
		SahneGecis.ana_menuye_don()


# Olay yerindeyken Android geri tuşu / Escape istasyona döner
func _set_back_capture(on: bool) -> void:
	if on:
		SahneGecis.geri_yakalayici = _back_to_station
	elif SahneGecis.geri_yakalayici.is_valid() and SahneGecis.geri_yakalayici.get_object() == self:
		SahneGecis.geri_yakalayici = Callable()


func _back_to_station() -> void:
	if screen != "scene":
		return
	_release()
	run_id += 1
	state = State.TRANSITION
	var id := run_id
	await _fade(1.0)
	if id == run_id:
		_new_call()


func _current() -> Dictionary:
	return steps[step] if step < steps.size() else {}


# Başlangıç ipucu eli: takımı itfaiyeciye sürükle; siren düğmesine dokun; merdivenin ucunu hedefe sürükle; hayvana dokun
func _ipucu() -> Dictionary:
	if state != State.PLAYING or _finger != -1:
		return {}
	var s := _current()
	match s.get("kind", -1):
		Settings.Kind.DRESS:
			if is_instance_valid(firefighter):
				return IpucuEli.surukle(gear.global_position, firefighter.center_global())
		Settings.Kind.SIREN:
			return IpucuEli.dokun(siren_button.global_position)
		Settings.Kind.EXTEND:
			return IpucuEli.surukle(ladder.tip_global(), _ladder_goal())
		Settings.Kind.TAP:
			if s["target"] == "fan":
				return IpucuEli.dokun(fan.head_global())
			if is_instance_valid(pet):
				return IpucuEli.dokun(pet.center_global())
		Settings.Kind.CONNECT:
			return IpucuEli.surukle(hose.supply_end, hydrant.outlet_global())
		Settings.Kind.PUMP:
			return _pump_hint()
		Settings.Kind.SPRAY:
			if pump.active:
				return _pump_hint()
			var flame := _first_flame()
			if flame:
				return IpucuEli.basili_tut(flame.hit_center())
	return {}


func _pump_hint() -> Dictionary:
	var knob := pump.knob_global()
	return IpucuEli.surukle(knob, knob + Vector2(0.0, plan["truck"] * 0.155))


# --- Yerleşim ---

func _layout() -> void:
	var view := get_viewport_rect().size
	var area := EkranYardimcisi.tasarim_alani()
	var back := Rect2(back_button.position, back_button.size)
	plan = Settings.layout(view, area, EkranYardimcisi.kenar_payi(SIDE_RIGHT, 40.0), back)
	background.layout(view, area, plan)
	curtain.size = view
	truck.setup(plan["truck"])
	ladder.unit = plan["truck"]
	pump.setup(plan["truck"])
	hose.unit = plan["truck"]
	hose.floor_y = plan["floor_y"]
	hydrant.position = plan["hydrant"]
	fan.position = plan["fan"]
	fan.size = plan["fan_size"]
	siren_button.radius = plan["siren_radius"]
	siren_button.position = plan["siren"]
	if state != State.PLAYING:
		return
	# Oyun sürerken ekran değişirse duran şeyler yeni yerlerine
	if screen == "station":
		truck.position = plan["station_truck"]
		bubble.position = plan["bubble"]
		if not _dressed:
			gear.setup(plan["gear_size"], plan["gear"])
		if is_instance_valid(firefighter) and not _seated:
			firefighter.position = Vector2(plan["pole_x"] + plan["animal"] * 0.45, plan["floor_y"])
	else:
		truck.position = plan["scene_truck"]
		if is_instance_valid(caller):
			caller.position = plan["caller"]
		if is_instance_valid(pet) and pet.get_parent() == animals:
			pet.position = _pet_seat()
		if incident == "cop":
			if is_instance_valid(caller):
				caller.position = plan["bin_caller"]
			if is_instance_valid(firefighter):
				firefighter.position = plan["nozzle_crew"]
			if not hose.connected and not _hose_held:
				hose.supply_end = plan["hose_end"]
			var flames := fire.get_children()
			for i in flames.size():
				if (flames[i] as Flame).burning():
					flames[i].position = _flame_spot(i, flames.size())


# Dalda kurtarılacak hayvanın yeri (ayakları dalın üstünde)
func _pet_seat() -> Vector2:
	return background.branch_tip() + Vector2(plan["pet"] * 0.2, -6.0)


# Merdivenin ucunun gideceği yer (kurtarma: dalın yanı; dönüş: araç üstü)
func _ladder_goal() -> Vector2:
	if String(_current().get("target", "")) == "home":
		return ladder.rest_tip_global()
	return Settings.rescue_point(background.branch_tip())


# İtfaiyecinin elindeki lansın yeri (yerdeki itfaiyeci)
func _hand() -> Vector2:
	return firefighter.position + Vector2(firefighter.size * 0.3, -firefighter.size * 0.4)


# Alevler çöp kutusunun ağzında, yan yana ve sırayla biraz yukarıda
func _flame_spot(i: int, count: int) -> Vector2:
	var gap: float = plan["bin_size"] * 0.24
	return background.bin_top() + Vector2((i - (count - 1) * 0.5) * gap, -(i % 2) * plan["bin_size"] * 0.06)


func _first_flame() -> Flame:
	for flame: Flame in fire.get_children():
		if flame.burning():
			return flame
	return null


# --- Çağrı akışı ---

func _new_call() -> void:
	run_id += 1
	var id := run_id
	state = State.TRANSITION
	screen = "station"
	_set_back_capture(false)
	_release()
	_clear_animals()
	_dressed = false
	_seated = false
	incident = Settings.INCIDENT_ORDER[randi() % Settings.INCIDENT_ORDER.size()]
	if next_incident != "":
		incident = next_incident
		next_incident = ""
	steps = Settings.STATION_STEPS + Settings.INCIDENTS[incident]["steps"]
	step = 0
	_pick_animals()
	background.show_mode("station")
	truck.position = plan["station_truck"]
	truck.siren = false
	truck.cab_empty = true
	ladder.setup(plan["truck"])
	ladder.handle_on = false
	siren_button.visible = true
	siren_button.active = false
	siren_button.flashing = false
	hydrant.visible = false
	hydrant.active = false
	fan.visible = false
	fan.active = false
	pump.visible = false
	pump.active = false
	pump.level = 0.0
	tank = 0.0
	hose.clear()
	for flame in fire.get_children():
		flame.queue_free()
	gear.setup(plan["gear_size"], plan["gear"])
	bubble.visible = false
	bubble.shown = false
	bubble.position = plan["bubble"]
	firefighter = _spawn(crew, plan["animal"], Vector2(plan["pole_x"], plan["floor_y"]))
	firefighter.visible = false
	await _fade(0.0)
	if not await _wait(0.3, id):
		return
	background.alarm = true
	sounds.play("alarm")
	bubble.show_call(caller_id, incident, plan["bubble_size"])
	if not await _wait(0.6, id):
		return
	sounds.play("kayma")
	firefighter.visible = true
	firefighter.slide_down(-plan["animal"] * 0.2, Settings.SLIDE_TIME)
	if not await _wait(Settings.SLIDE_TIME + 0.3, id):
		return
	# Direğin yanına bir adım çıkar (takım askısına yakın)
	firefighter.walk_to(Vector2(plan["pole_x"] + plan["animal"] * 0.45, plan["floor_y"]), 0.45)
	firefighter.watch(gear.global_position)
	sounds.voice(Settings.animal(crew))
	if not await _wait(0.5, id):
		return
	background.alarm = false
	_start_step()


func _pick_animals() -> void:
	var pets := Settings.PETS.duplicate()
	pet_id = pets[randi() % pets.size()]
	var others := Settings.ANIMALS.filter(func(a: String) -> bool: return a != pet_id)
	others.shuffle()
	crew = others[0]
	caller_id = others[1]


func _spawn(id: String, animal_size: float, at: Vector2) -> Animal:
	var animal := Animal.new()
	animal.setup(Settings.animal(id), animal_size)
	animal.position = at
	animals.add_child(animal)
	return animal


func _clear_animals() -> void:
	for child in animals.get_children():
		child.queue_free()
	if ladder.inside:
		for child in ladder.inside.get_children():
			child.queue_free()
	firefighter = null
	rider = null
	caller = null
	pet = null


func _start_step() -> void:
	var s := _current()
	idle_time = 0.0
	state = State.PLAYING
	match s["kind"]:
		Settings.Kind.DRESS:
			gear.wiggle()
		Settings.Kind.SIREN:
			siren_button.active = true
		Settings.Kind.EXTEND:
			ladder.handle_on = true
			if is_instance_valid(pet):
				pet.watch(ladder.tip_global())
		Settings.Kind.TAP:
			if s["target"] == "fan":
				fan.pop_in()
				fan.active = true
				sounds.play("pop")
			else:
				pet.hop()
				sounds.voice(Settings.animal(pet_id), 1.1)
		Settings.Kind.CONNECT:
			hose.end_active = true
			hydrant.active = true
		Settings.Kind.PUMP:
			pump.active = true
		Settings.Kind.SPRAY:
			if is_instance_valid(firefighter):
				firefighter.watch(background.bin_top())


func _finish_step() -> void:
	step += 1
	if step >= steps.size():
		_finish_call()
	else:
		_start_step()


# Takım itfaiyeciye bırakıldı: giyinir, sevinir, araca yürür ve biner
func _dress() -> void:
	var id := run_id
	state = State.TRANSITION
	_dressed = true
	gear.vanish()
	sounds.play("giyin")
	effects.sparkle(firefighter.center_global(), plan["animal"])
	firefighter.dress(true)
	firefighter.unwatch()
	firefighter.cheer()
	if not await _wait(0.8, id):
		return
	var door := truck.door_global()
	var time := clampf(absf(door.x - firefighter.position.x) / 420.0, 0.8, 2.0)
	firefighter.walk_to(Vector2(door.x - plan["animal"] * 0.3, plan["floor_y"]), time)
	if not await _wait(time + 0.1, id):
		return
	sounds.play("kapi")
	firefighter.step_in(door + Vector2(0.0, -plan["truck"] * 0.2))
	if not await _wait(0.6, id):
		return
	firefighter = null
	_seated = true
	truck.cab_empty = false
	truck.bounce()
	sounds.play("motor")
	_finish_step()


# Siren: lambalar yanar, balon kapanır, araç sağa çıkar; perde iner, olay yeri açılır
func _press_siren() -> void:
	var id := run_id
	state = State.TRANSITION
	siren_button.press()
	truck.siren = true
	truck.bounce()
	sounds.play("siren")
	bubble.pop_out()
	if not await _wait(0.6, id):
		return
	sounds.play("motor")
	var view := get_viewport_rect().size
	truck.drive_to(Vector2(view.x + plan["truck"] * 0.6, plan["floor_y"]), Settings.DRIVE_TIME, Callable(), true, false)
	if not await _wait(Settings.DRIVE_TIME * 0.7, id):
		return
	await _fade(1.0)
	if id == run_id:
		_enter_scene()


func _enter_scene() -> void:
	var id := run_id
	screen = "scene"
	_set_back_capture(true)
	siren_button.visible = false
	siren_button.flashing = false
	bubble.visible = false
	background.show_mode(Settings.INCIDENTS[incident]["scene"])
	if incident == "cop":
		_set_up_bin()
	else:
		caller = _spawn(caller_id, plan["animal"], plan["caller"])
		pet = _spawn(pet_id, plan["pet"], _pet_seat())
		pet.worried = true
		caller.watch(pet.center_global())
	caller.worried = true
	truck.position = Vector2(-plan["truck"] * 0.6, plan["floor_y"])
	truck.siren = true
	await _fade(0.0)
	if id != run_id:
		return
	sounds.play("siren")
	truck.drive_to(plan["scene_truck"], Settings.DRIVE_TIME, Callable(), false, true)
	if not await _wait(Settings.DRIVE_TIME + 0.2, id):
		return
	truck.siren = false
	truck.bounce()
	sounds.voice(Settings.animal(caller_id))
	caller.hop()
	truck.cab_empty = true
	if Settings.INCIDENTS[incident]["crew"] == "ground":
		# İtfaiyeci kabinden iner, lansı alıp çöp kutusunun önüne yürür
		firefighter = _spawn(crew, plan["crew_ground"], truck.door_global())
		firefighter.dress(true)
		firefighter.step_out(truck.door_global() + Vector2(0.0, -plan["truck"] * 0.2), plan["nozzle_crew"])
		sounds.play("kapi")
		if not await _wait(0.8, id):
			return
		hose.attack_on = true
		hose.aim = background.bin_top()
		firefighter.watch(background.bin_top())
		sounds.play("pop")
		if not await _wait(0.3, id):
			return
		_finish_step()
		return
	# İtfaiyeci kabinden sepete geçer
	rider = Animal.new()
	rider.setup(Settings.animal(crew), plan["rider"])
	rider.dress(true)
	rider.position = Vector2(-plan["rider"] * 0.12, plan["truck"] * 0.05)
	rider.shrink = 0.0
	ladder.inside.add_child(rider)
	create_tween().tween_property(rider, "shrink", 1.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sounds.play("pop")
	if not await _wait(0.4, id):
		return
	_finish_step()


# Merdiven hedefe ulaştı
func _ladder_arrived() -> void:
	_ladder_held = false
	_finger = -1
	ladder.handle_on = false
	sounds.play("yapis")
	if String(_current()["target"]) == "home":
		ladder.rest()
		_bring_home()
		return
	ladder.aim(_ladder_goal())
	rider.cheer()
	effects.sparkle(_ladder_goal(), plan["animal"] * 0.6)
	_finish_step()


# Hayvana dokunuldu: sepete atlar
func _rescue_pet() -> void:
	var id := run_id
	state = State.TRANSITION
	pet.unwatch()
	sounds.play("kurtar")
	var seat := ladder.inside.to_global(Vector2(plan["rider"] * 0.22, plan["truck"] * 0.05))
	pet.jump_to(seat, 0.55)
	if not await _wait(0.6, id):
		return
	pet.reparent(ladder.inside)
	pet.position = Vector2(plan["rider"] * 0.22, plan["truck"] * 0.05)
	pet.set_happy()
	pet.cheer()
	rider.cheer()
	sounds.voice(Settings.animal(pet_id), 1.1)
	_finish_step()


# Merdiven indi: hayvan sahibine zıplar, kalpler, dans
func _bring_home() -> void:
	var id := run_id
	state = State.TRANSITION
	if not await _wait(0.7, id):
		return
	var spot := Vector2(plan["caller"].x + plan["animal"] * 0.45, plan["floor_y"])
	pet.reparent(animals)
	pet.jump_to(spot, 0.6)
	sounds.play("pop")
	if not await _wait(0.65, id):
		return
	_finish_step()


func _finish_call() -> void:
	var id := run_id
	state = State.CELEBRATING
	var hero: Animal = rider if is_instance_valid(rider) else firefighter
	caller.set_happy()
	caller.dance(0.0, 3)
	hero.set_happy()
	hero.cheer()
	var heart_at := caller.head_top_global()
	if is_instance_valid(pet):
		caller.watch(pet.center_global())
		pet.watch(caller.center_global())
		pet.dance(0.1, 3)
		heart_at = heart_at.lerp(pet.head_top_global(), 0.5)
	else:
		caller.watch(hero.center_global())
		hero.watch(caller.center_global())
	effects.hearts(heart_at, plan["animal"])
	sounds.play("tamam")
	sounds.voice(Settings.animal(caller_id))
	if not await _wait(0.5, id):
		return
	sounds.play("kikir")
	effects.stars(caller.center_global(), plan["animal"])
	if not await _wait(Settings.CELEBRATION_TIME, id):
		return
	# İtfaiyeci kabine döner, araç sağa çıkar, istasyona dönülür
	state = State.TRANSITION
	if hero == rider:
		create_tween().tween_property(rider, "shrink", 0.0, 0.25)
		if not await _wait(0.3, id):
			return
	else:
		hose.clear()
		hose.supply_on = true
		hose.supply_end = plan["hose_end"]
		var door := truck.door_global()
		firefighter.walk_to(Vector2(door.x + plan["animal"] * 0.3, plan["floor_y"]), 0.8)
		if not await _wait(0.9, id):
			return
		sounds.play("kapi")
		firefighter.step_in(door + Vector2(0.0, -plan["truck"] * 0.2))
		if not await _wait(0.6, id):
			return
		hose.supply_on = false
	truck.cab_empty = false
	truck.siren = false
	sounds.play("motor")
	var view := get_viewport_rect().size
	truck.drive_to(Vector2(view.x + plan["truck"] * 0.6, plan["floor_y"]), Settings.DRIVE_TIME * 1.2, Callable(), true, false)
	if not await _wait(Settings.DRIVE_TIME * 0.9, id):
		return
	await _fade(1.0)
	if id == run_id:
		_new_call()


# --- Yardımcılar ---

## sec kadar bekler; bu arada çağrı değiştiyse false
func _wait(sec: float, id: int) -> bool:
	await get_tree().create_timer(sec).timeout
	return id == run_id and is_inside_tree()


func _fade(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(curtain, "color:a", alpha, Settings.FADE_TIME * 0.5)
	await tween.finished


func _release() -> void:
	_finger = -1
	_ladder_held = false
	_pump_held = false
	_spraying = false
	if _hose_held:
		_hose_held = false
		hose.supply_end = plan["hose_end"]
	if gear.dragging:
		gear.return_home(0.3, false)


# --- Dokunma ---

func _input(event: InputEvent) -> void:
	if SahneGecis.gecis_suruyor:
		return
	var touch := event as InputEventScreenTouch
	if touch:
		if back_button.handle_touch(touch):
			return
		if touch.pressed:
			if _finger == -1:
				_touch_down(touch.index, touch.position)
		elif touch.index == _finger:
			_touch_up()
		return
	var drag := event as InputEventScreenDrag
	if drag and drag.index == _finger:
		_touch_move(drag.position)


func _touch_down(index: int, point: Vector2) -> void:
	idle_time = 0.0
	if state != State.PLAYING:
		return
	match _current()["kind"]:
		Settings.Kind.DRESS:
			if gear.grab_distance(point, 1.4) < INF:
				_finger = index
				gear.grab(point, plan["gear_size"] * 0.15, 1.12)
				sounds.play("pop", 1.2)
				firefighter.watch(gear.global_position)
		Settings.Kind.SIREN:
			if siren_button.contains(point):
				_press_siren()
		Settings.Kind.EXTEND:
			if point.distance_to(ladder.tip_global()) <= Settings.GRAB_REACH:
				_finger = index
				_ladder_held = true
				_grab_offset = ladder.tip_global() - point
		Settings.Kind.TAP:
			if _current()["target"] == "fan":
				if fan.contains(point):
					_blow()
			elif is_instance_valid(pet) and pet.contains(point):
				_rescue_pet()
		Settings.Kind.CONNECT:
			if hose.end_contains(point, Settings.GRAB_REACH):
				_finger = index
				_hose_held = true
				sounds.play("pop", 1.2)
		Settings.Kind.PUMP:
			if point.distance_to(pump.knob_global()) <= Settings.GRAB_REACH:
				_finger = index
				_pump_held = true
		Settings.Kind.SPRAY:
			_finger = index
			if pump.active and point.distance_to(pump.knob_global()) <= Settings.GRAB_REACH:
				_pump_held = true
			else:
				_spraying = true
				hose.aim = point


func _touch_move(point: Vector2) -> void:
	if gear.dragging:
		gear.drag_to(point)
	elif _ladder_held:
		ladder.aim(point + _grab_offset)
	elif _hose_held:
		hose.supply_end = Vector2(point.x, minf(point.y, plan["floor_y"] - 10.0))
	elif _pump_held:
		_add_water(pump.drag(point))
	elif _spraying:
		hose.aim = point


func _touch_up() -> void:
	_finger = -1
	if gear.dragging:
		if is_instance_valid(firefighter) and gear.global_position.distance_to(firefighter.center_global()) <= plan["animal"] * 0.6:
			_dress()
		else:
			gear.return_home(0.35, true)
			if is_instance_valid(firefighter):
				firefighter.shake_head()
	if _hose_held:
		_hose_held = false
		var tween := create_tween()
		tween.tween_property(hose, "supply_end", plan["hose_end"], 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_ladder_held = false
	_pump_held = false
	_spraying = false


# Uygulama arka plana giderse ya da pencere odağı kaybolursa parmak bırakılmış sayılır
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if _finger != -1:
			_release()


func _process(delta: float) -> void:
	if state == State.PLAYING and _ladder_held:
		if ladder.tip_global().distance_to(_ladder_goal()) <= Settings.LADDER_REACH:
			_ladder_arrived()
		elif is_instance_valid(pet):
			pet.watch(ladder.tip_global())
	if is_instance_valid(firefighter) and gear.dragging:
		firefighter.watch(gear.global_position)
	_process_water(delta)
	# Uzun süre dokunulmazsa sırası gelen şey kıpırdar / parlar
	if state == State.PLAYING and _finger == -1:
		idle_time += delta
		if idle_time >= Settings.HINT_DELAY:
			idle_time = 0.0
			_idle_hint()


func _idle_hint() -> void:
	match _current()["kind"]:
		Settings.Kind.DRESS:
			gear.wiggle()
			bubble.pulse()
		Settings.Kind.SIREN:
			siren_button.shine()
		Settings.Kind.EXTEND:
			if is_instance_valid(caller):
				caller.hop()
		Settings.Kind.TAP:
			if _current()["target"] == "fan":
				fan.shine()
			else:
				pet.hop()
		Settings.Kind.CONNECT:
			hydrant.bounce()
		Settings.Kind.PUMP:
			truck.bounce()
		Settings.Kind.SPRAY:
			if is_instance_valid(caller):
				caller.hop()


# --- Çöp kutusu: hortum, pompa, su, alevler, fan ---

func _set_up_bin() -> void:
	caller = _spawn(caller_id, plan["bin_caller_size"], plan["bin_caller"])
	caller.watch(background.bin_top())
	var count := randi_range(Settings.FLAMES.x, Settings.FLAMES.y)
	for i in count:
		var flame := Flame.new()
		flame.setup(plan["flame_size"] * randf_range(0.92, 1.08), Settings.FLAME_DROPS)
		flame.position = _flame_spot(i, count)
		flame.went_out.connect(_on_flame_out.bind(flame))
		fire.add_child(flame)
	var colors := Settings.HYDRANT_COLORS.keys()
	var color: Color = Settings.HYDRANT_COLORS[colors[randi() % colors.size()]]
	hydrant.setup(plan["hydrant_size"], color)
	hydrant.visible = true
	hose.clear()
	hose.ring = color
	hose.supply_on = true
	hose.supply_end = plan["hose_end"]
	pump.visible = true
	pump.level = 0.0
	tank = 0.0


# Hortumun ucu musluğa takıldı
func _connect() -> void:
	_hose_held = false
	_finger = -1
	hose.connected = true
	hose.end_active = false
	hydrant.active = false
	hydrant.bounce()
	sounds.play("baglan")
	effects.sparkle(hydrant.outlet_global(), plan["animal"] * 0.5)
	_finish_step()


# Pompa kolu yol aldı: depo dolar; her vuruşta ses; dolunca pompa adımı biter
func _add_water(moved: float) -> void:
	if moved <= 0.0 or tank >= 1.0:
		return
	var unit: float = plan["truck"]
	tank = minf(1.0, tank + moved / (Settings.PUMP_PATH * unit))
	_stroke += moved
	if _stroke >= Settings.PUMP_STROKE * unit:
		_stroke = 0.0
		sounds.play("pompa", randf_range(0.95, 1.1))
	if tank >= 1.0:
		_pump_held = false
		_finger = -1
		pump.active = false
		pump.flash()
		sounds.play("dolu")
		if _current()["kind"] == Settings.Kind.PUMP:
			_finish_step()


# Su: hortumun ağızları araçla gider, lans itfaiyecinin elinde; sıkarken depo boşalır, boşalınca pompa parlar
func _process_water(delta: float) -> void:
	pump.level = tank
	if not hose.supply_on and not hose.attack_on:
		sounds.set_loop(0.0, delta)
		return
	hose.supply_from = truck.supply_global()
	hose.attack_from = truck.attack_global()
	if hose.connected:
		hose.supply_end = hydrant.outlet_global()
	elif _hose_held and hose.supply_end.distance_to(hydrant.outlet_global()) <= Settings.CONNECT_REACH:
		_connect()
	if hose.attack_on and is_instance_valid(firefighter):
		hose.nozzle = _hand()
	var flowing := _spraying and tank > 0.0 and state == State.PLAYING
	hose.spraying = flowing
	if flowing:
		tank = maxf(0.0, tank - delta / Settings.TANK_TIME)
		if tank <= 0.0:
			pump.active = true
	sounds.set_loop(1.0 if flowing else 0.0, delta)


# Bir damla bir aleve değdi mi? (değdiyse alev ıslanır)
func _water_hit(point: Vector2) -> bool:
	for flame: Flame in fire.get_children():
		if flame.burning() and point.distance_to(flame.hit_center()) <= flame.hit_radius():
			flame.wet()
			return true
	return false


func _on_flame_out(flame: Flame) -> void:
	sounds.play("pif", randf_range(0.95, 1.1))
	effects.sparkle(flame.global_position + Vector2(0.0, -flame.size * 0.3), plan["animal"] * 0.4)
	if _first_flame() != null:
		return
	_spraying = false
	_finger = -1
	hose.spraying = false
	pump.active = false
	caller.cheer()
	firefighter.cheer()
	_finish_step()


# Fana dokunuldu: döner, duman uçup gider
func _blow() -> void:
	var id := run_id
	state = State.TRANSITION
	fan.spin()
	sounds.play("fan")
	var k := 0
	for flame: Flame in fire.get_children():
		flame.blow_away(0.15 * k)
		k += 1
	if not await _wait(1.3, id):
		return
	_finish_step()
