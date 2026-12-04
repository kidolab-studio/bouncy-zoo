extends Control
# Tamirhane (GarageGame): 4-8 yaş, yatay ekran, hiç yazı yok, premium oyun (plan: kök ROADMAP.md 10. bölüm).
# Garaj kapısı açılır, hayvan aracını soldan sürüp ortadaki kaldırma platformuna park eder, iner ve aracının
# yanında durur; başının yanındaki balonda arızanın simgesi görünür. Çocuk aracı adım adım tamir eder: sağdaki
# rafta yalnızca o adımın aleti durur (parlar), çocuk onu tutup araca sürükler.
#   Çamurlu: süngeri çamurun üstünde gezdir (köpürür) → hortumla durula → bezle kurula.
#   İnik lastik: pompayı basık lastiğin üstünde aşağı yukarı sür (lastik şişer).
# Sonra serbest süsleme: rafta çıkartmalar, çocuk istediği yere yapıştırır; ilk çıkartmadan sonra korna parlar.
# Kornaya dokununca müşteri sevinir, aracına biner, araç test sürüşüyle sağdaki kapıdan çıkar; sıradaki araç gelir.
# Skor, süre, can, para yok.
#
# Ayarlar ayarlar.gd'de. Dokunmayı bu script okur: aynı anda tek parmak alet tutar (ikinci parmak yok sayılır),
# geri düğmesine düşen dokunuş düğmeye gider. Aletin etkisi aletin ucunda (alet.gd tip_global) hesaplanır.

const Vehicle := preload("res://oyunlar/tamirhane/arac.gd")
const Customer := preload("res://oyunlar/tamirhane/musteri.gd")
const Tool := preload("res://oyunlar/tamirhane/alet.gd")
const Shelf := preload("res://oyunlar/tamirhane/raf.gd")
const Background := preload("res://oyunlar/tamirhane/arka_plan.gd")
const Horn := preload("res://oyunlar/tamirhane/korna.gd")
const Bubble := preload("res://oyunlar/tamirhane/ariza_balonu.gd")
const Effects := preload("res://oyunlar/tamirhane/efektler.gd")
const Sounds := preload("res://oyunlar/tamirhane/sesler.gd")
const Settings := preload("res://oyunlar/tamirhane/ayarlar.gd")
const Order := preload("res://oyunlar/tamirhane/is_emri.gd")
const HoldButton := preload("res://ortak/basili_geri_dugmesi.gd")

enum State { TRANSITION, PLAYING, CELEBRATING }

@export_enum("dikey", "yatay") var ekran_yonu: String = "yatay"

@onready var background: Background = $Background
@onready var vehicle_layer: Node2D = $Vehicle
@onready var customer_layer: Node2D = $Customer
@onready var horn: Horn = $Horn
@onready var bubble: Bubble = $Bubble
@onready var effects: Effects = $Effects
@onready var tray: Shelf = $Tray
@onready var tool: Tool = $Tool
@onready var back_button: HoldButton = $BackButton
@onready var sounds: Sounds = $Sounds

var state: State = State.TRANSITION
## Şu ana kadar tamir edilen araç (sırayla araçları ve arızaları değiştirmek için)
var served: int = 0
## Şu anki iş emri (is_emri.gd)
var order: Dictionary = {}
var steps: Array = []                  # iş emrinin adımları (is_emri.gd steps)
var step: int = 0
var vehicle: Vehicle
var customer: Customer
var plan: Dictionary = {}              # yerleşim (ayarlar.gd layout)
var unit: float = 280.0
var customer_size: float = 300.0
var idle_time: float = 0.0
var run_id: int = 0                    # müşteri değişince eski beklemeler devam etmesin

var _finger: int = -1
var _last_point: Vector2
var _moved: float = 0.0                # son karede parmağın aldığı yol (döngü sesi için)
var _working: bool = false             # alet bu karede araca etki etti (döngü sesi için)
var _step_busy: bool = false           # adım değişiyor: kısa süre etki sayılmaz
var _hold_time: float = 0.0            # çıkartma aracın üstünde bekliyor
var _stroke: float = 0.0               # pompa vuruşu için biriken yol
var _fx_wait: float = 0.0              # su / köpük efektinin aralığı
var _driving: bool = false             # araç geliyor ya da gidiyor (tekerler döner)
var _last_vehicle_x: float = 0.0
var _last_animal: String = ""


func _ready() -> void:
	for problem in Settings.problems():
		push_error("Tamirhane ayarları: " + problem)
	back_button.completed.connect(_on_back)
	_layout()
	EkranYardimcisi.degisince(_layout)
	get_viewport().size_changed.connect(_layout)
	_next_customer()
	IpucuEli.ekle(self, "tamirhane", _ipucu)


func _on_back() -> void:
	SahneGecis.ana_menuye_don()


func _current() -> Dictionary:
	return steps[step] if step < steps.size() else {}


# Başlangıç ipucu eli: sırası gelen aleti raftan araca sürükle (aletin ucu parmağın üstünde durduğu için el hedefin
# biraz altına iner); sürtülen aletlerde sonra ileri geri gezdir, pompada aşağı yukarı; süslemede bir çıkartmayı
# araca, çıkartma konduysa kornaya dokun.
func _ipucu() -> Dictionary:
	if state != State.PLAYING or _step_busy or _finger != -1 or vehicle == null:
		return {}
	var s := _current()
	var below := Vector2(0.0, Tool.lift_for(unit))
	match s.get("kind", -1):
		Settings.Kind.STICK:
			if horn.active:
				return IpucuEli.dokun(horn.global_position)
			return IpucuEli.surukle(tray.slot_position(0), vehicle.body_global(Vector2(-0.2, -0.42)) + below * 0.6)
		Settings.Kind.PUMP:
			var wheel := vehicle.wheel_center_global(int(order["wheel"]))
			var up := wheel + below + Vector2(0.0, -unit * 0.12)
			var down := wheel + below + Vector2(0.0, unit * 0.12)
			return IpucuEli.sira([IpucuEli.surukle(tray.slot_position(0), up), IpucuEli.surukle(up, down), IpucuEli.surukle(down, up)])
		Settings.Kind.SCRUB, Settings.Kind.SPRAY:
			var spot := _first_spot(_stage(s))
			if spot == -1:
				return {}
			var target := vehicle.spot_global(spot) + below
			return IpucuEli.sira([IpucuEli.surukle(tray.slot_position(0), target), IpucuEli.kaydir_yatay(target, unit * 0.5)])
	return {}


# Sürtülen adımın etki ettiği leke aşaması (çamur 0, köpük 1, ıslak 2)
func _stage(s: Dictionary) -> int:
	return {"mud": 0, "foam": 1, "wet": 2}.get(s.get("target", ""), -1)


func _first_spot(stage: int) -> int:
	for i in vehicle.spots.size():
		if int(floor(vehicle.spots[i]["p"])) == stage:
			return i
	return -1


# --- Yerleşim ---

# Yerleşim ayarlar.gd layout()'tan (testler de aynısını denetler); arka plan ve zemin ekranın tamamını kaplar
func _layout() -> void:
	var screen := get_viewport_rect().size
	var area := EkranYardimcisi.tasarim_alani()
	plan = Settings.layout(screen, area, EkranYardimcisi.kenar_payi(SIDE_RIGHT, 40.0), Rect2(back_button.position, back_button.size))
	unit = plan["unit"]
	customer_size = plan["customer"]
	background.layout(screen, plan["floor_y"], plan["platform"], area, plan["board"])
	horn.position = plan["horn"]
	horn.radius = plan["horn_radius"]
	tray.layout(plan["tray_center"], plan["tray_radius"], plan["tray_height"])
	if is_instance_valid(customer):
		customer.position = plan["customer_at"]
		customer.scale = Vector2.ONE * customer_size / customer.size
		if bubble.shown:
			bubble.position = _bubble_anchor()
	if is_instance_valid(vehicle) and not _driving:
		vehicle.position = plan["vehicle_at"]
		vehicle.scale = Vector2.ONE * unit / vehicle.unit


# Arıza balonu müşterinin başının üstünde (kuyruğu başa iner); sağa doğru açılır ama uzun araçların arkasını
# (otobüsün camları, vincin kancası) kapatmasın diye yukarıda durur
func _bubble_anchor() -> Vector2:
	return plan["customer_at"] + Vector2(-customer_size * 0.2, -customer_size * 0.95)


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


# Raftaki alet tutulur; süslemede çıkartma konduysa kornaya dokununca test sürüşü
func _touch_down(index: int, point: Vector2) -> void:
	idle_time = 0.0
	if state != State.PLAYING or _step_busy:
		var busy_slot := tray.slot_at(point)
		if busy_slot != -1:
			tray.wiggle(busy_slot)
		return
	var s := _current()
	if s["kind"] == Settings.Kind.STICK and horn.active and horn.contains(point):
		_test_drive()
		return
	var slot := tray.slot_at(point)
	if slot == -1:
		return
	if not tray.usable(slot):
		tray.wiggle(slot)
		return
	if s["kind"] == Settings.Kind.STICK and vehicle.stickers.size() >= Settings.MAX_STICKERS:
		tray.wiggle(slot)
		return
	_finger = index
	_last_point = point
	_hold_time = 0.0
	_stroke = 0.0
	tool.set_tool(tray.items[slot], unit)
	tool.begin(point, tray.slot_position(slot), tray.icon_width())
	tray.empty_slot = slot
	sounds.play("pop", randf_range(0.95, 1.1))


func _touch_move(point: Vector2) -> void:
	var motion := point - _last_point
	var distance := minf(motion.length(), Settings.MAX_STEP)
	_last_point = point
	idle_time = 0.0
	_moved += distance
	tool.move(point)
	if not _can_work():
		return
	match tool.kind:
		Settings.Kind.SCRUB, Settings.Kind.SPRAY:
			_rub(distance)
		Settings.Kind.PUMP:
			_pump(minf(absf(motion.y), Settings.MAX_STEP))


# Parmak kalktı: çıkartma aracın üstündeyse yapışır; yoksa alet rafa döner
func _touch_up() -> void:
	if _can_work() and tool.kind == Settings.Kind.STICK and vehicle.body_contains(tool.tip_global(), 0.03):
		_stick()
		return
	_release_tool()


func _release_tool() -> void:
	_finger = -1
	if not tool.active:
		return
	var slot := tray.items.find(tool.id)
	tool.return_to(tray.slot_position(slot), tray.icon_width(), tray.show_slot.bind(slot))


# Uygulama arka plana giderse ya da pencere odağı kaybolursa parmak bırakılmış sayılır
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if _finger != -1:
			_release_tool()


# --- Aletin etkisi ---

func _can_work() -> bool:
	return state == State.PLAYING and not _step_busy and _finger != -1 and tool.active and vehicle != null


# Sünger / hortum / bez lekenin üstünde gezdikçe leke bir sonraki aşamaya geçer (çamur → köpük → ıslak → temiz)
func _rub(distance: float) -> void:
	var stage := _stage(_current())
	var tip := tool.tip_global()
	if tool.kind == Settings.Kind.SPRAY:
		_fx_wait -= distance
		if _fx_wait <= 0.0:
			_fx_wait = unit * 0.08
			effects.water(tip, unit * 0.5, Vector2(-0.35, 1.0))
	var index := vehicle.spot_near(tip, stage)
	if index == -1:
		return
	_working = true
	var spot: Dictionary = vehicle.spots[index]
	spot["p"] = minf(stage + 1.0, float(spot["p"]) + distance / (Settings.SPOT_PATH * vehicle.unit_global()))
	if tool.id == "sunger" and randf() < 0.25:
		effects.bubbles(tip, unit * 0.5)
	if float(spot["p"]) >= stage + 1.0:
		sounds.play("temiz", randf_range(0.95, 1.15))
		effects.sparkle(vehicle.spot_global(index), unit * 0.4)
		if vehicle.spots_done(stage):
			_finish_step()


# Pompa basık lastiğin üstünde aşağı yukarı gidip geldikçe lastik şişer; her vuruşta "pış" ve hava
func _pump(dy: float) -> void:
	var wheel := int(order["wheel"])
	var center := vehicle.wheel_center_global(wheel)
	var r := float(vehicle.wheels[wheel]["r"]) * vehicle.unit_global()
	if tool.tip_global().distance_to(center) > r * 1.7:
		return
	_working = true
	var w: Dictionary = vehicle.wheels[wheel]
	w["flat"] = maxf(0.0, float(w["flat"]) - dy / (Settings.PUMP_PATH * vehicle.unit_global()))
	_stroke += dy
	if _stroke >= Settings.PUMP_STROKE * vehicle.unit_global():
		_stroke = 0.0
		sounds.play("pompa", randf_range(0.9, 1.1))
		effects.air(center + Vector2(0.0, -r * 0.6), unit * 0.4)
	if float(w["flat"]) <= 0.0:
		sounds.play("sisti")
		effects.sparkle(center, unit * 0.6)
		_finish_step()


# Çıkartma aracın üstüne yapıştı; ilk çıkartmada korna parlar
func _stick() -> void:
	var tip := tool.tip_global()
	_finger = -1
	vehicle.add_sticker(tool.id, tip)
	sounds.play("yapis", randf_range(0.9, 1.15))
	effects.sparkle(tip, unit * 0.35)
	if randf() < 0.5:
		customer.cheer()
	var slot := tray.items.find(tool.id)
	tool.stick_to(tip, tray.show_slot.bind(slot))
	if not horn.active:
		horn.active = true
		horn.honk()


# --- Adım ve müşteri akışı ---

# Adımın aleti rafa gelir; süslemede çıkartmalar ve korna
func _start_step() -> void:
	idle_time = 0.0
	_step_busy = false
	var s := _current()
	if s["kind"] == Settings.Kind.STICK:
		tray.set_items(Settings.STICKERS, true)
		horn.show_button()
	else:
		var ids: Array[String] = [s["tool"]]
		tray.set_items(ids, true)
	state = State.PLAYING


# Adım bitti: alet rafa döner, müşteri sevinir; arıza bittiyse balonda tik; kısa ara, sıradaki adım
func _finish_step() -> void:
	var finished: Dictionary = _current()
	step += 1
	if _finger != -1:
		_release_tool()
	var my_run := run_id
	_step_busy = true
	sounds.play("adim")
	customer.cheer()
	effects.sparkle(vehicle.body_global(Vector2(0.0, -0.5)), unit * 0.9)
	tray.hide_tray()
	if _current().get("fault", "") != finished.get("fault", ""):
		bubble.set_done(order["faults"].find(finished["fault"]) + 1)
		sounds.play("tamam")
		effects.stars(vehicle.body_global(Vector2(0.0, -0.6)), unit * 0.5)
	await get_tree().create_timer(0.7).timeout
	if my_run != run_id:
		return
	_start_step()


# Yeni müşteri: garaj kapısından araç gelir, platformda durur (yaylanır), müşteri iner, balonda arıza belirir
func _next_customer() -> void:
	run_id += 1
	var my_run := run_id
	state = State.TRANSITION
	if _finger != -1:
		_release_tool()
	tray.hide_tray()
	horn.hide_button()
	bubble.hide_bubble()
	if is_instance_valid(vehicle):
		vehicle.queue_free()
	if is_instance_valid(customer):
		customer.queue_free()
	var animal: String = Settings.ANIMALS.filter(func(a: String) -> bool: return a != _last_animal).pick_random()
	_last_animal = animal
	var fault: String = Settings.FAULT_ORDER[served % Settings.FAULT_ORDER.size()]
	var type: String = Settings.VEHICLE_ORDER[served % Settings.VEHICLE_ORDER.size()]
	order = Order.make(type, animal, [fault])
	steps = Order.steps(order)
	step = 0
	vehicle = Vehicle.new()
	vehicle_layer.add_child(vehicle)
	vehicle.setup(order["vehicle"], unit, order)
	var target: Vector2 = plan["vehicle_at"]
	vehicle.position = Vector2(-vehicle.bounds().end.x - 40.0, target.y)
	sounds.set_voice(Settings.animal(animal))
	sounds.play("garaj")
	sounds.play("motor", 1.1)
	_driving = true
	_last_vehicle_x = vehicle.position.x
	var tween := create_tween()
	tween.tween_property(vehicle, "position:x", target.x, Settings.DRIVE_IN_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: _driving = false)
	tween.tween_property(vehicle, "bounce", 0.04, 0.12).set_trans(Tween.TRANS_SINE)
	tween.tween_property(vehicle, "bounce", 0.0, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await tween.finished
	if my_run != run_id:
		return
	# Sürücü iner: camdaki kafa kaybolur, müşteri kapıdan zıplayarak yerine gelir
	vehicle.driver = null
	customer = Customer.new()
	customer_layer.add_child(customer)
	customer.setup(Settings.animal(animal), customer_size)
	customer.position = plan["customer_at"]
	customer.step_out(_door_global(), 0.0)
	sounds.play("pop")
	await get_tree().create_timer(0.85).timeout
	if my_run != run_id:
		return
	bubble.show_order(order, _bubble_anchor(), customer_size * 0.5)
	customer.hop()
	sounds.play("ses", randf_range(0.98, 1.06))
	await get_tree().create_timer(0.5).timeout
	if my_run != run_id:
		return
	_start_step()


# Aracın kapısı (müşteri buradan iner, buradan biner)
func _door_global() -> Vector2:
	return vehicle.body_global(Vector2(-0.2, 0.0))


# Korna: müşteri sevinir, aracına biner, araç test sürüşüyle sağdaki kapıdan çıkar; sıradaki araç gelir
func _test_drive() -> void:
	var my_run := run_id
	state = State.CELEBRATING
	horn.honk()
	sounds.play("korna")
	tray.hide_tray()
	bubble.hide_bubble()
	customer.set_happy()
	customer.dance(0.0, 2)
	sounds.play("ses", randf_range(0.98, 1.06))
	sounds.play("tamam")
	effects.hearts(customer.head_top_global(), customer_size)
	effects.stars(vehicle.body_global(Vector2(0.0, -0.6)), unit * 0.6)
	await get_tree().create_timer(Settings.CELEBRATION_TIME).timeout
	if my_run != run_id:
		return
	horn.hide_button()
	var driver := Settings.texture("surucu_" + String(order["animal"]))
	customer.step_in(_door_global(), func() -> void:
		if is_instance_valid(vehicle):
			vehicle.driver = driver
			sounds.play("pop", 1.2))
	customer = null
	await get_tree().create_timer(1.15).timeout
	if my_run != run_id:
		return
	# Test sürüşü: korna, motor, araç zıplaya zıplaya sağa gider; egzozdan duman ve kalpler
	sounds.play("korna", 1.1)
	sounds.play("motor")
	_driving = true
	_last_vehicle_x = vehicle.position.x
	var end_x := get_viewport_rect().size.x - vehicle.bounds().position.x + 40.0
	var tween := create_tween()
	tween.tween_property(vehicle, "position:x", end_x, Settings.DRIVE_OUT_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.parallel().tween_method(func(t: float) -> void: vehicle.bounce = -0.05 * absf(sin(t * PI * 3.0)), 0.0, 1.0, Settings.DRIVE_OUT_TIME)
	var puffs := create_tween().set_loops(6)
	puffs.tween_callback(func() -> void:
		if is_instance_valid(vehicle):
			effects.exhaust(vehicle.exhaust_global(), unit * 0.6))
	puffs.tween_interval(0.22)
	await tween.finished
	if my_run != run_id:
		return
	_driving = false
	served += 1
	_next_customer()


# --- Her kare: çıkartmanın beklemesi, müşterinin bakışı, tekerlerin dönüşü, döngü sesi, ipucu ---

func _process(delta: float) -> void:
	if _can_work() and tool.kind == Settings.Kind.STICK:
		if vehicle.body_contains(tool.tip_global(), 0.03):
			_hold_time += delta
			if _hold_time >= Settings.PLACE_HOLD:
				_stick()
		else:
			_hold_time = 0.0
	if is_instance_valid(vehicle) and _driving:
		vehicle.spin += (vehicle.position.x - _last_vehicle_x) / (unit * 0.2)
		_last_vehicle_x = vehicle.position.x
	if is_instance_valid(customer):
		if _finger != -1 and tool.active:
			customer.watch(tool.tip_global())
		elif vehicle:
			customer.watch(vehicle.body_global(Vector2(0.0, -0.5)))
		else:
			customer.unwatch()
	# Aletin döngü sesi: araca etki ettikçe (parmağın hızıyla)
	var loop := ""
	var level := 0.0
	if _working and tool.active:
		loop = Settings.tool_info(tool.id).get("loop", "")
		level = clampf(_moved / maxf(delta, 0.001) / 900.0, 0.0, 1.0)
	_moved = 0.0
	_working = false
	sounds.set_loop(loop if level > 0.0 else "", level, delta)
	# Uzun süre dokunulmazsa: sırası gelen alet kıpırdar, balon parlar, korna öter
	if state == State.PLAYING and _finger == -1 and not _step_busy:
		idle_time += delta
		if idle_time >= Settings.HINT_DELAY:
			idle_time = 0.0
			_idle_hint()


func _idle_hint() -> void:
	if _current()["kind"] == Settings.Kind.STICK:
		if horn.active:
			horn.honk()
		else:
			tray.wiggle(randi() % tray.items.size())
		return
	tray.wiggle(0)
	bubble.pulse()
	customer.hop()
