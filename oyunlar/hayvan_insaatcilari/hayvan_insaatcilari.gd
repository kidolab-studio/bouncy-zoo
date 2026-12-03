extends Control
# Hayvan İnşaatçıları (BuilderGame): 4-8 yaş, yatay ekran, hiç yazı yok, premium oyun (plan: kök ROADMAP.md 11. bölüm).
# İskelet (1. adım): şantiye ve tuğla ev uçtan uca. Baretli hayvan soldan gelir; başının yanındaki balonda istediği evin
# bitmiş hali görünür. Çocuk evi ortadaki arsada adım adım yapar: sağdaki rafta yalnızca o adımın aleti durur (parlar),
# çocuk onu tutup arsaya sürükler.
#   Tuğla ev: kepçeyle çukur kaz (toprağın üstünde gezdir) → beton mikserini çukurun üstünde tut (temel dolar) → tuğla
#   sıralarını duvara bırak → pencereleri yuvalara bırak → kapıyı yerine bırak (boyu hayvana uyar) → çatıyı vinçle
#   indir → çatıyı ruloyla boya.
# Sırası gelen parçanın yeri yarı saydam beyaz görünür. Yanlış seçenekte (günler gelince rafta çeldiriciler olur) hayvan
# nazikçe başını sallar, balon parlar, alet rafa döner. Ev bitince hayvan bareti çıkarır, kapıya zıplar, içeri girer;
# pencereler yanar, kalpler uçar, sonra yeni hayvan gelir. Skor, süre, can, para yok.
# Geri: ana menüye çıkar.
#
# Ayarlar ayarlar.gd'de. Dokunmayı bu script okur: aynı anda tek parmak alet tutar (ikinci parmak yok sayılır), geri
# düğmesine düşen dokunuş düğmeye gider. Aletin etkisi aletin ucunda (alet.gd tip_global) hesaplanır.

const Animal := preload("res://oyunlar/hayvan_insaatcilari/hayvan.gd")
const Building := preload("res://oyunlar/hayvan_insaatcilari/yapi.gd")
const Tool := preload("res://oyunlar/hayvan_insaatcilari/alet.gd")
const Shelf := preload("res://oyunlar/hayvan_insaatcilari/raf.gd")
const Background := preload("res://oyunlar/hayvan_insaatcilari/arka_plan.gd")
const Crane := preload("res://oyunlar/hayvan_insaatcilari/vinc.gd")
const Bubble := preload("res://oyunlar/hayvan_insaatcilari/siparis_balonu.gd")
const Effects := preload("res://oyunlar/hayvan_insaatcilari/efektler.gd")
const Sounds := preload("res://oyunlar/hayvan_insaatcilari/sesler.gd")
const Settings := preload("res://oyunlar/hayvan_insaatcilari/ayarlar.gd")
const Order := preload("res://oyunlar/hayvan_insaatcilari/siparis.gd")
const HoldButton := preload("res://ortak/basili_geri_dugmesi.gd")

enum State { TRANSITION, PLAYING, CELEBRATING }

@export_enum("dikey", "yatay") var ekran_yonu: String = "yatay"

@onready var background: Background = $Background
@onready var crane: Crane = $Crane
@onready var building_layer: Node2D = $Building
@onready var animal_layer: Node2D = $Animal
@onready var bubble: Bubble = $Bubble
@onready var effects: Effects = $Effects
@onready var tray: Shelf = $Tray
@onready var tool: Tool = $Tool
@onready var back_button: HoldButton = $BackButton
@onready var sounds: Sounds = $Sounds

var state: State = State.TRANSITION
## Şu anki sipariş (siparis.gd make)
var order: Dictionary = {}
var steps: Array = []
var step: int = 0
var animal: Animal
var building: Building
var plan: Dictionary = {}              # yerleşim (ayarlar.gd layout)
var building_size: float = 340.0
var animal_size: float = 300.0
var idle_time: float = 0.0
var run_id: int = 0                    # hayvan değişince eski beklemeler devam etmesin
var last_animal: String = ""

var _finger: int = -1
var _last_point: Vector2
var _moved: float = 0.0                # son karede parmağın aldığı yol (döngü sesi için)
var _working: bool = false             # alet bu karede yapıya etki etti (döngü sesi için)
var _step_busy: bool = false           # adım değişiyor: kısa süre etki sayılmaz
var _hold_time: float = 0.0            # parça yerinin üstünde bekliyor
var _wrong_given: bool = false         # bu tutuşta yanlış uyarısı verildi
var _bits_wait: float = 0.0
var _lowering: bool = false            # vinç çatıyı yerine indiriyor


func _ready() -> void:
	for problem in Settings.problems():
		push_error("Hayvan İnşaatçıları ayarları: " + problem)
	back_button.completed.connect(_on_back)
	_layout()
	EkranYardimcisi.degisince(_layout)
	get_viewport().size_changed.connect(_layout)
	_next_house()


func _on_back() -> void:
	SahneGecis.ana_menuye_don()


func _current() -> Dictionary:
	return steps[step] if step < steps.size() else {}


# --- Yerleşim ---

# Yerleşim ayarlar.gd layout()'tan; arka plan ekranın tamamını kaplar
func _layout() -> void:
	var screen := get_viewport_rect().size
	var area := EkranYardimcisi.tasarim_alani()
	plan = Settings.layout(screen, area, EkranYardimcisi.kenar_payi(SIDE_RIGHT, 40.0), Rect2(back_button.position, back_button.size))
	building_size = plan["building"]
	animal_size = plan["animal"]
	background.layout(screen, plan["ground_y"], area)
	crane.layout(plan["crane_x"], plan["ground_y"], plan["jib_y"], plan["building_at"].x - building_size * 0.6)
	tray.layout(plan["tray_center"], plan["tray_radius"], plan["tray_height"])
	if is_instance_valid(animal) and state != State.CELEBRATING:
		animal.position = plan["animal_at"]
		animal.scale = Vector2.ONE * animal_size / animal.size
		if bubble.shown:
			bubble.position = _bubble_anchor()
	if building:
		building.position = plan["building_at"]
		building.setup(building_size)


# Sipariş balonu hayvanın başının sağ üstünde
func _bubble_anchor() -> Vector2:
	return plan["animal_at"] + Vector2(animal_size * 0.2, -animal_size * 0.7)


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


# Raftaki alet tutulur
func _touch_down(index: int, point: Vector2) -> void:
	idle_time = 0.0
	var slot := tray.slot_at(point)
	if state != State.PLAYING or _step_busy:
		if slot != -1:
			tray.wiggle(slot)
		return
	if slot == -1:
		return
	if not tray.usable(slot):
		tray.wiggle(slot)
		return
	_finger = index
	_last_point = point
	_hold_time = 0.0
	_wrong_given = false
	tool.set_tool(tray.items[slot], building_size)
	tool.begin(point, tray.slot_position(slot), tray.icon_width())
	tray.empty_slot = slot
	sounds.play("pop", randf_range(0.95, 1.1))


func _touch_move(point: Vector2) -> void:
	var distance := minf(point.distance_to(_last_point), Settings.MAX_STEP)
	_last_point = point
	idle_time = 0.0
	_moved += distance
	tool.move(point)
	if not _can_work():
		return
	match tool.kind:
		Settings.Kind.DIG:
			_dig(distance)
		Settings.Kind.PAINT:
			_paint(distance)


# Parmak kalktı: parça yerinin üstündeyse oturur; yoksa alet rafa döner
func _touch_up() -> void:
	if _can_work() and tool.kind in [Settings.Kind.PLACE, Settings.Kind.CRANE] and _on_target():
		_place()
		return
	_release_tool()


func _release_tool() -> void:
	_finger = -1
	if not tool.active:
		return
	if tool.kind == Settings.Kind.CRANE:
		crane.release()
	if building:
		building.stream_from = Vector2.INF
	var slot := tray.items.find(tool.id)
	tool.return_to(tray.slot_position(slot), tray.icon_width(), tray.show_slot.bind(slot))


# Uygulama arka plana giderse ya da pencere odağı kaybolursa parmak bırakılmış sayılır
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if _finger != -1:
			_release_tool()


# --- Aletin etkisi ---

func _can_work() -> bool:
	return state == State.PLAYING and not _step_busy and _finger != -1 and tool.active and building != null


func _right_tool() -> String:
	return Order.choice_tool(_current(), order, building.rows.size())


# Yanlış seçenek: hayvan nazikçe başını sallar, balon parlar, alet rafa döner
func _wrong() -> void:
	if _wrong_given:
		return
	_wrong_given = true
	animal.shake_head()
	bubble.pulse()
	sounds.play("hayir", randf_range(0.95, 1.05))
	var slot := tray.items.find(tool.id)
	_release_tool()
	tray.wiggle(slot)


# Kepçe toprağın üstünde gezdikçe çukur derinleşir, toprak saçılır
func _dig(distance: float) -> void:
	var tip := tool.tip_global()
	if not building.over_pit(tip, 0.4):
		return
	_working = true
	building.dig = minf(1.0, building.dig + distance / (Settings.DIG_PATH * building_size))
	if randf() < 0.25:
		effects.bits(tip, building_size * 0.6, Building.DIRT)
	if building.dig >= 1.0:
		_finish_step()


# Mikser çukurun üstünde durdukça öne eğilir, beton akar, temel dolar
func _pour(delta: float) -> void:
	var tip := tool.tip_global()
	var over := building.over_pit(tip, 1.5)
	tool.tilt = 1.0 if over else 0.0
	building.stream_from = tip if over else Vector2.INF
	if not over:
		return
	_working = true
	building.found = minf(1.0, building.found + delta / float(Settings.TOOLS[tool.id]["time"]))
	_bits_wait -= delta
	if _bits_wait <= 0.0:
		_bits_wait = 0.08
		effects.bits(tip, building_size * 0.4, Building.CONCRETE, 2)
	if building.found >= 1.0:
		_finish_step()


# Rulo çatının üstünde gezdikçe çatı soldan sağa boyanır (yanlış renk değince geri döner)
func _paint(distance: float) -> void:
	if not building.over_roof(tool.tip_global()):
		return
	if tool.id != _right_tool():
		_wrong()
		return
	_working = true
	building.paint = minf(1.0, building.paint + distance / (Settings.PAINT_PATH * building_size))
	if building.paint >= 1.0:
		_finish_step()


# Parmaktaki parça yerinin üstünde mi (tuğla duvarda, pencere boş yuvaya yakın, kapı kapı yerinde, çatı duvarın tepesinde)
func _on_target() -> bool:
	var tip := tool.tip_global()
	match _current().get("part", ""):
		"wall":
			return building.contains(tip, 1.0) and tip.y > building.roof_global().y - building.unit() * 0.5
		"windows":
			return building.nearest_free_window(tip, 0.6) != -1
		"door":
			return building.near_door(tip, 0.75)
		"roof":
			return tip.distance_to(building.roof_global()) <= building.unit() * 0.7
	return false


# Parça yerine oturur (yanlış seçenekse hayvan başını sallar)
func _place() -> void:
	if tool.id != _right_tool():
		_wrong()
		return
	var s := _current()
	var slot := tray.items.find(tool.id)
	var done := tray.show_slot.bind(slot)
	_finger = -1
	match s["part"]:
		"wall":
			var target := building.next_row_global()
			building.rows.append(order["pattern"][building.rows.size()])
			tool.stick_to(target, done)
			sounds.play("tugla", randf_range(0.95, 1.1))
			effects.puff(target, building_size * 0.6, 6)
			if building.rows.size() >= Settings.WALL_ROWS:
				_finish_step()
			else:
				_refresh_tray()
		"windows":
			var index := building.nearest_free_window(tool.tip_global(), 0.6)
			building.window_slots.append(index)
			tool.stick_to(building.window_global(index), done)
			sounds.play("pencere", randf_range(0.95, 1.1))
			effects.sparkle(building.window_global(index), building_size * 0.3)
			if building.free_window() == -1:
				_finish_step()
		"door":
			building.door = order["door"]
			tool.stick_to(building.door_base_global(), done)
			sounds.play("kapi")
			effects.sparkle(building.door_global(), building_size * 0.4)
			_finish_step()
		"roof":
			# Vinç çatıyı yavaşça indirir; oturunca toz kalkar
			_step_busy = true
			_lowering = true
			var my_run := run_id
			tool.stick_to(building.roof_global(), func() -> void:
				done.call()
				_lowering = false
				if my_run != run_id:
					return
				building.roof = order["roof"]
				sounds.play("cati")
				effects.puff(building.roof_global(), building_size, 14)
				crane.release()
				_finish_step(), 0.35)
	sounds.play("sus", randf_range(0.95, 1.1))


# Tuğlada sıradaki sıranın rengi raftaki seçeneklerde yoksa raf yenilenir
func _refresh_tray() -> void:
	if not _right_tool() in tray.items:
		_set_tray()


# --- Adım ve ev akışı ---

func _set_tray() -> void:
	var s := _current()
	if s.has("tool"):
		var ids: Array[String] = [s["tool"]]
		tray.set_items(ids, true)
	else:
		tray.set_items(Order.choice_tools(s, order, Settings.CHOICE_COUNT, building.rows.size()), Settings.CHOICE_COUNT == 1)


# Adımın aletleri rafa gelir; parçanın yeri yapıda belirir
func _start_step() -> void:
	idle_time = 0.0
	_step_busy = false
	var s := _current()
	building.ghost = {Settings.Kind.DIG: "pit"}.get(s["kind"], s.get("part", ""))
	if building.ghost == "paint":
		building.ghost = ""
	_set_tray()
	state = State.PLAYING


# Adım bitti: alet rafa döner, hayvan sevinir, kısa ara, sıradaki adım (son adımdan sonra ev biter)
func _finish_step() -> void:
	step += 1
	if _finger != -1:
		_release_tool()
	var my_run := run_id
	_step_busy = true
	building.ghost = ""
	building.stream_from = Vector2.INF
	sounds.play("adim")
	animal.cheer()
	effects.sparkle(building.wall_center_global(), building_size * 0.8)
	tray.hide_tray()
	await get_tree().create_timer(0.7).timeout
	if my_run != run_id:
		return
	if step >= steps.size():
		_finish_house()
	else:
		_start_step()


# Yeni hayvan: soldan gelir, balonda istediği ev belirir, arsa boş başlar
func _next_house() -> void:
	run_id += 1
	var my_run := run_id
	state = State.TRANSITION
	if _finger != -1:
		_release_tool()
	tray.hide_tray()
	bubble.hide_bubble()
	crane.release()
	_lowering = false
	if building:
		building.queue_free()
		building = null
	if is_instance_valid(animal):
		animal.queue_free()
	var kind := "tugla"
	var choices: Array = Settings.BUILDING_ANIMALS[kind].filter(func(a: String) -> bool: return a != last_animal)
	var who: String = choices.pick_random()
	last_animal = who
	order = Order.make(kind, who)
	steps = Order.steps(order)
	step = 0
	animal = Animal.new()
	animal_layer.add_child(animal)
	animal.setup(Settings.animal(who), animal_size)
	animal.position = plan["animal_at"]
	animal.appear(0.0)
	sounds.set_voice(Settings.animal(who))
	building = Building.new()
	building_layer.add_child(building)
	building.setup(building_size)
	building.begin(order)
	building.position = plan["building_at"]
	await get_tree().create_timer(0.8).timeout
	if my_run != run_id:
		return
	bubble.show_order(order, _bubble_anchor(), animal_size * 0.55)
	animal.hop()
	sounds.play("ses", randf_range(0.98, 1.06))
	await get_tree().create_timer(0.5).timeout
	if my_run != run_id:
		return
	_start_step()


# Ev bitti: ev sevinçle zıplar; hayvan bareti çıkarır, kapıya zıplar, kapı açılır, içeri girer; pencereler yanar,
# kalpler uçar; sonra yeni hayvan
func _finish_house() -> void:
	var my_run := run_id
	state = State.CELEBRATING
	bubble.hide_bubble()
	sounds.play("ev")
	effects.stars(building.wall_center_global(), building_size * 0.6)
	var bounce := create_tween().set_trans(Tween.TRANS_SINE)
	bounce.tween_property(building, "scale", Vector2(1.06, 0.94), 0.12)
	bounce.tween_property(building, "scale", Vector2(0.96, 1.05), 0.12)
	bounce.tween_property(building, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	animal.set_happy()
	animal.take_off_helmet()
	await get_tree().create_timer(0.7).timeout
	if my_run != run_id:
		return
	var door_x := animal_layer.to_local(building.door_global()).x
	await animal.walk_to(door_x, 1.0).finished
	if my_run != run_id:
		return
	sounds.play("kapi")
	var door := create_tween()
	door.tween_property(building, "door_open", 1.0, 0.25)
	await animal.enter(0.45).finished
	if my_run != run_id:
		return
	door = create_tween()
	door.tween_property(building, "door_open", 0.0, 0.25)
	door.tween_property(building, "lit", 1.0, 0.4)
	sounds.play("ses", randf_range(0.98, 1.06))
	sounds.play("temiz")
	effects.hearts(building.roof_center_global(), building_size, 9)
	effects.confetti(60)
	await get_tree().create_timer(Settings.CELEBRATION_TIME).timeout
	if my_run != run_id:
		return
	var fade := create_tween()
	fade.tween_property(building, "modulate:a", 0.0, 0.4)
	await fade.finished
	if my_run != run_id:
		return
	_next_house()


# --- Her kare: dökme, parçanın beklemesi, vinç, hayvanın bakışı, döngü sesi, ipucu ---

func _process(delta: float) -> void:
	if _can_work():
		match tool.kind:
			Settings.Kind.POUR:
				_pour(delta)
			Settings.Kind.PLACE, Settings.Kind.CRANE:
				if _on_target():
					_hold_time += delta
					if _hold_time >= Settings.PLACE_HOLD:
						_place()
				else:
					_hold_time = 0.0
	if tool.kind == Settings.Kind.CRANE and (tool.active or _lowering):
		crane.carry(tool.top_global())
	if is_instance_valid(animal) and state != State.CELEBRATING:
		if _finger != -1 and tool.active:
			animal.watch(tool.tip_global())
		elif building:
			animal.watch(building.wall_center_global())
		else:
			animal.unwatch()
	# Aletin döngü sesi: yapıya etki ettikçe (dökerken sürekli, diğerlerinde parmağın hızıyla); vinç taşırken motor
	var loop := ""
	var level := 0.0
	if _working and tool.active:
		if tool.kind == Settings.Kind.POUR:
			loop = "beton"
			level = 1.0
		else:
			loop = Settings.tool_info(tool.id).get("loop", "")
			level = clampf(_moved / maxf(delta, 0.001) / 900.0, 0.0, 1.0)
	elif tool.active and tool.kind == Settings.Kind.CRANE:
		loop = "vinc"
		level = clampf(0.35 + _moved / maxf(delta, 0.001) / 900.0, 0.0, 1.0)
	_moved = 0.0
	_working = false
	sounds.set_loop(loop if level > 0.0 else "", level, delta)
	# Uzun süre dokunulmazsa: sırası gelen alet kıpırdar, seçimde balon parlar
	if state == State.PLAYING and _finger == -1 and not _step_busy:
		idle_time += delta
		if idle_time >= Settings.HINT_DELAY:
			idle_time = 0.0
			_idle_hint()


func _idle_hint() -> void:
	if Settings.CHOICE_COUNT > 1 and _current().has("choice"):
		bubble.pulse()
		animal.hop()
	else:
		tray.wiggle(0)
