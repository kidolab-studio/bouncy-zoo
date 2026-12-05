extends Control
# Hayvan İnşaatçıları (BuilderGame): 4-8 yaş, yatay ekran, hiç yazı yok, premium oyun (plan: kök ROADMAP.md 11. bölüm).
# Kasaba haritası (kasaba.gd) oyunun merkezidir: her gün bir hayvan evini ister ve kasabada bir iş yapılır (ayarlar.gd
# DAYS; üstte gün yıldızları ve günün iki iş noktası). Hayvan baretiyle arsasında, kunduz usta işin yerinde bekler; sıra
# serbest. Birine dokununca şantiyeye geçilir: baretli hayvan (kasaba işinde kunduz usta) soldan gelir; başının
# yanındaki balonda istediği evin (işin) bitmiş hali görünür. Çocuk evi ortadaki arsada adım adım yapar: sağdaki rafta o adımın aleti (parlar) ya da seçenekleri durur,
# çocuk onu tutup arsaya sürükler. Yapı hayvana göre:
#   Tuğla ev (kedi, köpek, tavşan, panda, fare): kepçeyle çukur kaz → mikserle temel dök → tuğla desenini sürdür (ilk
#   birim hazır; sıradaki rengi seç) → pencereler (şekli seç; balondaki kadar yuva) → kapı (boyu hayvana uyar) → çatı
#   (şekli seç, vinçle indir) → çatıyı boya (rengi seç).
#   Kütük ev (ayı): kaz → temel → balondaki kadar katlı kütük yığınını seç, vinçle indir → çekiçle çivileri çak → kapı →
#   çatı.
#   Ahır (inek): çukur hazır; temel → üç tahta paneli koy → çivileri çak → kapı → duvarı boya → çatı.
#   Ağaç ev (maymun, sincap): platformu vinçle ağaca → çivileri çak → duvar kutusu → kapı → çatı → merdiven basamakları.
#   Kuş evi (kuş): direk → kutuyu vinçle → deliğin şeklini seç → kutuyu boya.
#   Okul ve saat kulesi (son iki gün, kunduz usta bekler): okul tuğla ev gibi, sonunda zil; kule üç taş kat → kapı → çatı
#   → saat.
#   Kasaba işleri (is_yeri.gd): yol (silindirle düzle → çizgiyi boya), çit (direkler → çiviler → boya), köprü (tahtaları
#   vinçle → çiviler → korkuluğu boya), ağaç (kaz → fidan → sula), sokak lambası (kaz → direk → ampul), oyun parkı
#   (çimeni düzle → eşyalar, serbest), çeşme (kaz → havuz → su doldur), çiçek bahçesi (kaz → çiçekler, serbest → sula).
# Sırası gelen parçanın yeri yarı saydam beyaz görünür. Seçim adımlarında rafta çeldiriciler de olur; yanlışı getirince
# hayvan nazikçe başını sallar, balon parlar, alet rafa döner. Ev bitince hayvan bareti çıkarır, kapıya zıplar, içeri girer;
# pencereler yanar, kalpler uçar; harita döner, ev arsasında belirir (kasaba işi bitince kunduz dans eder, iş haritada
# yerinde belirir). Ev bitince evin içi açılır (ic_mekan.gd): çocuk raftaki mobilyaları odaya sürükler (sayfa oku rafı
# çevirir), konanları taşır ya da odanın dışına bırakıp kaldırır; sağ üstteki tamam düğmesi (ya da geri) haritaya döner.
# Haritada yapılmış eve dokununca odası yeniden açılır. Günün iki işi de bitince gün yıldızı dolar, yeni gün başlar. Son günden sonra ortak final ekranı (OyunBitti; sonsuz kasaba: her gün rastgele bir hayvan evini yeniletir).
# Skor, süre, can, para yok.
# Geri: şantiyeden ve odadan haritaya (yarım kalan iş kaldığı yerden sürer; Android geri tuşu / Escape da), haritadan ana
# menüye. İlerleme gün başında kaydedilir;
# biten evler ve kasaba işleri kasabada kalır (sonsuz kasabada da).
#
# Ayarlar ayarlar.gd'de. Dokunmayı bu script okur: aynı anda tek parmak alet tutar (ikinci parmak yok sayılır), geri
# düğmesine düşen dokunuş düğmeye gider. Aletin etkisi aletin ucunda (alet.gd tip_global) hesaplanır.

const Animal := preload("res://oyunlar/hayvan_insaatcilari/hayvan.gd")
const Building := preload("res://oyunlar/hayvan_insaatcilari/yapi.gd")
const Job := preload("res://oyunlar/hayvan_insaatcilari/is_yeri.gd")
const Tool := preload("res://oyunlar/hayvan_insaatcilari/alet.gd")
const Shelf := preload("res://oyunlar/hayvan_insaatcilari/raf.gd")
const Background := preload("res://oyunlar/hayvan_insaatcilari/arka_plan.gd")
const Crane := preload("res://oyunlar/hayvan_insaatcilari/vinc.gd")
const Bubble := preload("res://oyunlar/hayvan_insaatcilari/siparis_balonu.gd")
const Effects := preload("res://oyunlar/hayvan_insaatcilari/efektler.gd")
const Sounds := preload("res://oyunlar/hayvan_insaatcilari/sesler.gd")
const Settings := preload("res://oyunlar/hayvan_insaatcilari/ayarlar.gd")
const Order := preload("res://oyunlar/hayvan_insaatcilari/siparis.gd")
const Town := preload("res://oyunlar/hayvan_insaatcilari/kasaba.gd")
const Stars := preload("res://oyunlar/hayvan_insaatcilari/yildizlar.gd")
const Room := preload("res://oyunlar/hayvan_insaatcilari/ic_mekan.gd")
const HoldButton := preload("res://ortak/basili_geri_dugmesi.gd")
const TEX_CHARACTER: Texture2D = preload("res://oyunlar/hayvan_insaatcilari/gorseller/kart_usta.svg")
const SAVE_PATH := "user://hayvan_insaatcilari.cfg"

enum State { MAP, TRANSITION, PLAYING, CELEBRATING, ROOM }

@export_enum("dikey", "yatay") var ekran_yonu: String = "yatay"

@onready var town: Town = $Town
@onready var stars: Stars = $Stars
@onready var site: Node2D = $Site
@onready var background: Background = $Site/Background
@onready var crane: Crane = $Site/Crane
@onready var building_layer: Node2D = $Site/Building
@onready var animal_layer: Node2D = $Site/Animal
@onready var bubble: Bubble = $Site/Bubble
@onready var tray: Shelf = $Site/Tray
@onready var tool: Tool = $Site/Tool
@onready var room: Room = $Room
@onready var room_animal_layer: Node2D = $Room/Animal
@onready var room_tray: Shelf = $Room/Tray
@onready var room_tool: Tool = $Room/Tool
@onready var effects: Effects = $Effects
@onready var fade: ColorRect = $Fade
@onready var back_button: HoldButton = $BackButton
@onready var sounds: Sounds = $Sounds

var state: State = State.TRANSITION
var day: int = 0                       # gün (bölüm), 0'dan
var endless: bool = false              # sonsuz kasaba (oyun bittikten sonra)
var day_info: Dictionary = {}          # bugünün tanımı (ayarlar.gd day_info)
var served: int = 0                    # bugün biten iş
var done_works: Array[String] = []     # bugün biten işler ("house", "job")
## Kasabadaki evler: arsa → yapi.gd to_dict; kasaba işleri: iş → is_yeri.gd to_dict (kaydedilir)
var houses: Dictionary = {}
var jobs: Dictionary = {}
## Şu anki iş: "house" (ev) ya da "job" (kasaba işi); onun siparişi, adımları, yapısı ve hayvanı aşağıda, öteki iş _works'te
## bekler (geri ile çıkılan iş kaldığı yerden sürer)
var work: String = "house"
var _works: Dictionary = {}
## Şu anki sipariş (siparis.gd make / make_job)
var order: Dictionary = {}
var steps: Array = []
var step: int = 0
var animal: Animal
var building: Building
var plan: Dictionary = {}              # şantiyenin yerleşimi (ayarlar.gd layout)
var map_plan: Dictionary = {}          # haritanın yerleşimi (ayarlar.gd map_layout)
var room_plan: Dictionary = {}         # odanın yerleşimi (ayarlar.gd room_layout)
## İç döşeme: odanın sahibi (arsa), odadaki hayvan, raftaki sayfa; ev yeni bittiyse kasabaya eklenmesi oda kapanınca
## (ev, sipariş)
var interiors: Dictionary = {}         # arsa → ic_mekan.gd to_list (kaydedilir)
var room_animal: Animal
var room_page: int = 0
var _room_pending: Dictionary = {}
var building_size: float = 340.0
var animal_size: float = 300.0
var idle_time: float = 0.0
var run_id: int = 0                    # ekran / hayvan değişince eski beklemeler devam etmesin

var _finger: int = -1
var _last_point: Vector2
var _moved: float = 0.0                # son karede parmağın aldığı yol (döngü sesi için)
var _working: bool = false             # alet bu karede yapıya etki etti (döngü sesi için)
var _step_busy: bool = false           # adım değişiyor: kısa süre etki sayılmaz
var _hold_time: float = 0.0            # parça yerinin üstünde bekliyor
var _wrong_given: bool = false         # bu tutuşta yanlış uyarısı verildi
var _bits_wait: float = 0.0
var _lowering: bool = false            # vinç çatıyı / kütükleri yerine indiriyor
var _nail_inside: int = -1             # çekiç şu an bu çivinin üstünde (yeniden vurmak için çıkıp girmeli)
var _hit_wait: float = 0.0


func _ready() -> void:
	for problem in Settings.problems():
		push_error("Hayvan İnşaatçıları ayarları: " + problem)
	_load_progress()
	back_button.completed.connect(_on_back)
	stars.setup(Settings.DAYS.size())
	site.visible = false
	room.visible = false
	fade.color.a = 0.0
	_layout()
	EkranYardimcisi.degisince(_layout)
	get_viewport().size_changed.connect(_layout)
	_start_day(day, false)
	OyunBitti.kisayol(self, _dev_finish_day)
	IpucuEli.ekle(self, "hayvan_insaatcilari", _ipucu)
	if OyunBitti.tamamlandi_mi("hayvan_insaatcilari"):
		_oyun_bitti(true)


func _exit_tree() -> void:
	_set_back_capture(false)


# Geri: şantiyeden ve odadan haritaya (ev bittiyse kutlama kısalır), haritadan ana menüye
func _on_back() -> void:
	if town.visible:
		SahneGecis.ana_menuye_don()
		return
	back_button.reset()                    # sahne değişmiyor: düğme yeniden çalışsın
	_go_back()


# Şantiyede ve odada Android geri tuşu / Escape geri düğmesi gibi haritaya döner
func _set_back_capture(on: bool) -> void:
	if on:
		SahneGecis.geri_yakalayici = _go_back
	elif SahneGecis.geri_yakalayici.is_valid() and SahneGecis.geri_yakalayici.get_object() == self:
		SahneGecis.geri_yakalayici = Callable()


func _go_back() -> void:
	if state == State.ROOM:
		_close_room()
	elif state == State.CELEBRATING and site.visible:
		run_id += 1
		_work_built()
	elif state != State.TRANSITION:
		_leave_site()


# Son gün bitti (ya da tamamlanmış oyun yeniden açıldı): ortak final ekranı
func _oyun_bitti(kisa: bool) -> void:
	OyunBitti.goster(self, {
		"ad": "hayvan_insaatcilari", "karakter": TEX_CHARACTER, "bolum_sayisi": Settings.DAYS.size(), "kisa": kisa,
		"bolum_baslat": func(i: int) -> void: _start_day(i, false),
		"bastan": func() -> void: _start_day(0, false),
		"sonsuz": func() -> void: _start_day(0, true),
	})


# Başlangıç ipucu eli (durumu yalnızca okur): haritada bugünün arsasına / iş yerine dokun; şantiyede sırası gelen aleti
# raftan hedefe sürükle (aletin ucu parmağın üstünde durduğu için el hedefin biraz altına iner; kazma, düzleme ve boyada
# sonra ileri geri gezdir), çivide çiviye dokun; odada bir mobilyayı odaya sürükle, eşya varsa tamam düğmesine dokun.
func _ipucu() -> Dictionary:
	if _finger != -1:
		return {}
	match state:
		State.MAP:
			if not "house" in done_works:
				return IpucuEli.dokun(town.lot_center(day_info["animal"]))
			if _works.has("job") and not "job" in done_works:
				return IpucuEli.dokun(town.job_center(day_info["job"]))
			return {}
		State.ROOM:
			if not room.items.is_empty():
				return IpucuEli.dokun(room.button_center)
			var target: Vector2 = room.rect.position + room.rect.size * Vector2(0.5, 0.92)
			return IpucuEli.surukle(room_tray.slot_position(0), target + Vector2(0.0, room_tool.lift_for(room.rect.size.y)))
		State.PLAYING:
			if _step_busy or building == null or not tray.shown:
				return {}
			return _site_hint()
	return {}


func _site_hint() -> Dictionary:
	var s := _current()
	var below := Vector2(0.0, Tool.lift_for(building_size))
	var right := _right_tool()
	var slot := maxi(tray.items.find(right), 0)
	var from := tray.slot_position(slot)
	var part: String = s.get("part", "")
	match s["kind"]:
		Settings.Kind.DIG:
			return _rub_hint(from, building.pit_global() + below)
		Settings.Kind.POUR:
			return IpucuEli.surukle(from, building.pit_global() + Vector2(0.0, -building.unit() * 0.6) + below)
		Settings.Kind.SMOOTH:
			return _rub_hint(from, building.work_global(part) + below)
		Settings.Kind.PAINT:
			var target := building.roof_center_global()
			if part == "wall_paint":
				target = building.wall_center_global()
			elif part == "box_paint":
				target = building.slot_global("hole", 0)
			elif building is Job:
				target = building.work_global(part)
			return _rub_hint(from, target + below)
		Settings.Kind.HAMMER:
			var nail := building.free_nail()
			return IpucuEli.dokun(building.nail_global(nail)) if nail != -1 else {}
	var target := _place_target(part)
	return IpucuEli.surukle(from, target + below) if target != Vector2.INF else {}


# Parçanın sıradaki yeri (ekranda; yoksa INF)
func _place_target(part: String) -> Vector2:
	match part:
		"wall":
			return building.next_row_global()
		"windows":
			var w := building.free_window()
			return building.window_global(w) if w != -1 else Vector2.INF
		"door":
			return building.door_base_global()
		"roof":
			return building.roof_global()
		"logs":
			return building.base_global()
		"panels":
			var p := building.free_panel()
			return building.panel_global(p) if p != -1 else Vector2.INF
	var free := building.free_slot(part)
	return building.slot_global(part, free) if free != -1 else Vector2.INF


# Sürtülen aletler için: aleti hedefe götür, sonra ileri geri gezdir
func _rub_hint(from: Vector2, target: Vector2) -> Dictionary:
	return IpucuEli.sira([IpucuEli.surukle(from, target), IpucuEli.kaydir_yatay(target, building_size * 0.6)])


func _current() -> Dictionary:
	return steps[step] if step < steps.size() else {}


# --- Yerleşim ---

# Yerleşim ayarlar.gd layout() ve map_layout()'tan; arka planlar ekranın tamamını kaplar
func _layout() -> void:
	var screen := get_viewport_rect().size
	var area := EkranYardimcisi.tasarim_alani()
	var right := EkranYardimcisi.kenar_payi(SIDE_RIGHT, 40.0)
	var back := Rect2(back_button.position, back_button.size)
	map_plan = Settings.map_layout(screen, area, right, back)
	town.layout(screen, area, map_plan)
	stars.layout(map_plan["stars_center"], map_plan["stars_width"])
	room_plan = Settings.room_layout(screen, area, right, back)
	room.layout(room_plan)
	room_tray.layout(room_plan["tray_center"], room_plan["tray_radius"], room_plan["tray_height"])
	if room_animal:
		room_animal.position = _room_animal_at()
		room_animal.scale = Vector2.ONE * room_plan["animal"] / room_animal.size
	plan = Settings.layout(screen, area, right, back)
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
	for d: Dictionary in _works.values():
		_place_work(d.get("building"), d.get("animal"))
	_place_work(building, animal)


# Bekleyen işin yapısı ve hayvanı da yeni yerleşime
func _place_work(target: Building, who: Animal) -> void:
	if is_instance_valid(target):
		target.position = plan["building_at"]
		target.setup(building_size)
	if is_instance_valid(who) and who != animal:
		who.position = plan["animal_at"]
		who.scale = Vector2.ONE * animal_size / who.size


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
		if state == State.MAP:
			if touch.pressed:
				_map_tap(touch.position)
			return
		if state == State.ROOM:
			if touch.pressed:
				if _finger == -1:
					_room_down(touch.index, touch.position)
			elif touch.index == _finger:
				_room_up()
			return
		if touch.pressed:
			if _finger == -1:
				_touch_down(touch.index, touch.position)
		elif touch.index == _finger:
			_touch_up()
		return
	var drag := event as InputEventScreenDrag
	if drag and drag.index == _finger:
		if state == State.ROOM:
			_last_point = drag.position
			room_tool.move(drag.position)
			idle_time = 0.0
		else:
			_touch_move(drag.position)


# Haritada: bugünün arsasına ya da işin yerine dokununca şantiyeye geçilir; yapılmış eve dokununca ev zıplar, sahibi
# sesini çıkarır
func _map_tap(point: Vector2) -> void:
	idle_time = 0.0
	# Önce bugünün işleri, sonra yapılmış evler, en son yapılmış işler: yolun dokunma alanı (yolda bekleyen kunduz için
	# yüksek) arka sıradaki arsaların altına taşar, arsayı örtmesin
	var spot := town.job_at(point)
	var lot := town.lot_at(point)
	if lot != "" and lot == town.today:
		_enter_site("house")
	elif spot != "" and spot == town.today_job:
		_enter_site("job")
	elif lot != "" and town.has_house(lot):
		town.hop_house(lot)
		if lot in Settings.ANIMALS:
			sounds.set_voice(Settings.animal(lot))
			sounds.play("ses", randf_range(0.98, 1.06))
			_open_room(lot, houses[lot])
	elif spot != "" and town.has_job(spot):
		town.hop_job(spot)
		sounds.play("pop", randf_range(0.95, 1.1))


# Raftaki alet tutulur
func _touch_down(index: int, point: Vector2) -> void:
	idle_time = 0.0
	var slot := tray.slot_at(point)
	if state != State.PLAYING or _step_busy:
		if slot != -1:
			tray.wiggle(slot)
		return
	if slot == -1:
		# Çivi adımında çiviye dokunmak da vurur (çekiç kendiliğinden iner)
		if _current()["kind"] == Settings.Kind.HAMMER:
			var nail := building.nail_at(point, 0.3)
			if nail != -1:
				_swing_at(building.nail_global(nail))
				_hit_nail(nail)
		return
	if not tray.usable(slot):
		tray.wiggle(slot)
		return
	_finger = index
	_last_point = point
	_hold_time = 0.0
	_wrong_given = false
	_nail_inside = -1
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
		Settings.Kind.SMOOTH:
			_smooth(distance)


# Parmak kalktı: parça yerinin üstündeyse oturur; yoksa alet rafa döner
func _touch_up() -> void:
	if _can_work() and tool.kind in [Settings.Kind.PLACE, Settings.Kind.CRANE, Settings.Kind.PLANT] and _on_target():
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
			if state == State.ROOM:
				_room_up()
			else:
				_release_tool()


# --- İç döşeme ---

# Oda açılır (sahibi içeride, mutlu); after_build: ev yeni bitti, oda kapanınca kasabaya eklenir
func _open_room(lot: String, item: Dictionary, after_build: Dictionary = {}) -> void:
	_room_pending = after_build
	await _fade_to("room")
	room.setup(lot, item, interiors.get(lot, []))
	if room_animal:
		room_animal.queue_free()
	room_animal = Animal.new()
	room_animal_layer.add_child(room_animal)
	room_animal.setup(Settings.animal(lot), room_plan["animal"])
	room_animal.position = _room_animal_at()
	room_animal.set_happy()
	room_animal.appear(0.0)
	room_animal.remove_helmet()
	sounds.set_voice(Settings.animal(lot))
	room_page = 0
	_room_tray()
	idle_time = 0.0
	state = State.ROOM


func _room_animal_at() -> Vector2:
	var r: Rect2 = room_plan["room"]
	return Vector2(r.position.x + room_plan["animal"] * 0.45, r.end.y - 14.0)


# Rafta bu sayfanın mobilyaları ve sayfa oku
func _room_tray() -> void:
	var ids: Array[String] = []
	var start := room_page * Settings.ROOM_PAGE
	for k in Settings.ROOM_PAGE:
		if start + k < Settings.FURNITURE_ORDER.size():
			ids.append("mobilya_" + Settings.FURNITURE_ORDER[start + k])
	ids.append("sayfa")
	room_tray.set_items(ids, true)


# Odada parmak indi: tamam düğmesi; sayfa oku; raftaki mobilya (oda doluysa kıpırdar); odadaki eşya (yeniden tutulur)
func _room_down(index: int, point: Vector2) -> void:
	idle_time = 0.0
	if room.button_contains(point):
		_close_room()
		return
	var slot := room_tray.slot_at(point)
	if slot != -1:
		var id: String = room_tray.items[slot]
		if id == "sayfa":
			room_page = (room_page + 1) % int(ceil(Settings.FURNITURE_ORDER.size() / float(Settings.ROOM_PAGE)))
			sounds.play("pop", 1.2)
			_room_tray()
			return
		if room.items.size() >= Settings.MAX_FURNITURE:
			room_tray.wiggle(slot)
			room.pulse_button()
			return
		_finger = index
		_last_point = point
		room_tool.set_tool(id, room.rect.size.y)
		room_tool.begin(point, room_tray.slot_position(slot), room_tray.icon_width())
		room_tray.empty_slot = slot
		sounds.play("pop", randf_range(0.95, 1.1))
		return
	var picked := room.item_at(point)
	if picked == -1:
		return
	# Odadaki eşya yeniden tutulur: olduğu yerden parmağa gelir, odadan kalkar
	var r := room.item_rect(picked)
	var item := room.remove(picked)
	_finger = index
	_last_point = point
	room_tool.set_tool(item["id"], room.rect.size.y)
	room_tool.begin(point, r.get_center(), r.size.x)
	sounds.play("pop", randf_range(0.95, 1.1))


# Parmak kalktı: eşya odanın içindeyse oraya konur (hayvan sevinir), değilse kalkar (rafa uçar ya da kaybolur)
func _room_up() -> void:
	_finger = -1
	if not room_tool.active:
		return
	var tip := room_tool.tip_global()
	var id := room_tool.id
	var slot := room_tray.items.find(id)
	var done := room_tray.show_slot.bind(slot)
	if room.contains(tip):
		var index := room.add(id, tip)
		room_tool.stick_to(room.item_point(index), done, 0.08)
		sounds.play("sus", randf_range(0.95, 1.15))
		effects.sparkle(room.item_point(index), room_plan["animal"] * 0.4)
		if room_animal:
			room_animal.cheer()
			room_animal.watch(room.item_point(index))
		return
	sounds.play("pop", 0.9)
	if slot != -1:
		room_tool.return_to(room_tray.slot_position(slot), room_tray.icon_width(), done)
	else:
		room_tool.return_to(room_tool.position + Vector2(0.0, 40.0), 1.0, Callable())


# Oda kapanır: eşyalar kaydedilir, harita döner; ev yeni bittiyse kasabaya eklenir (günün işleri bittiyse gün biter)
func _close_room() -> void:
	if state != State.ROOM:
		return
	if room_tool.active:
		_finger = -1
		room_tool.return_to(room_tool.position, 1.0, Callable())
	interiors[room.lot] = room.to_list()
	_save_town()
	sounds.play("adim")
	await _fade_to("map")
	room_tray.hide_tray()
	if room_animal:
		room_animal.queue_free()
		room_animal = null
	if _room_pending.is_empty():
		state = State.MAP
		return
	var pending := _room_pending
	_room_pending = {}
	_complete_work("house", pending["order"], pending["item"])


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
		effects.bits(tip, building_size * 0.4, Building.CONCRETE if tool.id == "mikser" else Job.WATER, 2)
	if building.found >= 1.0:
		_finish_step()


# Rulo boyanacak parçanın (çatı, ahır duvarı, yol çizgisi, çit, korkuluk) üstünde gezdikçe soldan sağa boyanır (yanlış
# renk değince geri döner)
func _paint(distance: float) -> void:
	var part: String = _current()["part"]
	if not building.over_paint(part, tool.tip_global()):
		return
	if tool.id != _right_tool():
		_wrong()
		return
	_working = true
	building.add_paint(part, distance / (Settings.PAINT_PATH * building_size))
	if building.paint_of(part) >= 1.0:
		_finish_step()


# Silindir yolun / çimenin üstünde gezdikçe soldan sağa düzlenir
func _smooth(distance: float) -> void:
	var tip := tool.tip_global()
	if not building.over_smooth(tip):
		return
	_working = true
	building.smooth = minf(1.0, building.smooth + distance / (Settings.SMOOTH_PATH * building_size))
	if randf() < 0.15:
		effects.puff(tip, building_size * 0.3, 2)
	if building.smooth >= 1.0:
		_finish_step()


# Çekiç (her karede) bir çivinin üstüne gelince vurur (aynı çiviye yeniden vurmak için çekiç çıkıp yeniden girmeli)
func _hammer() -> void:
	var nail := building.nail_at(tool.tip_global(), 0.24)
	if nail == -1 or nail == _nail_inside or _hit_wait > 0.0:
		_nail_inside = nail if nail == _nail_inside else -1
		return
	_nail_inside = nail
	tool.knock()
	_hit_nail(nail)


# Çiviye bir vuruş: biraz girer; HAMMER_HITS vuruşta tamamen girer; hepsi girince adım biter
func _hit_nail(index: int) -> void:
	_hit_wait = 0.12
	building.nail_hits[index] += 1
	var at := building.nail_global(index)
	sounds.play("cekic", randf_range(0.92, 1.1))
	effects.puff(at, building_size * 0.25, 3)
	if building.nail_hits[index] >= Settings.HAMMER_HITS:
		effects.sparkle(at, building_size * 0.3)
		sounds.play("sus", randf_range(0.95, 1.1))
		if building.free_nail() == -1:
			_finish_step()


# Çiviye dokunulunca o noktada kısa bir çekiç sallanır
func _swing_at(point: Vector2) -> void:
	var info := Settings.tool_info("cekic")
	var texture := Settings.texture("cekic")
	var hammer := Sprite2D.new()
	hammer.texture = texture
	hammer.scale = Vector2.ONE * building_size * float(info["width"]) / texture.get_width()
	var tip: Vector2 = info["tip"]
	hammer.offset = texture.get_size() * (Vector2(0.5, 0.5) - tip)
	hammer.position = point
	hammer.rotation = 0.7
	effects.add_child(hammer)
	var tween := hammer.create_tween()
	tween.tween_property(hammer, "rotation", -0.1, 0.09).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(hammer, "rotation", 0.3, 0.12)
	tween.tween_property(hammer, "modulate:a", 0.0, 0.15)
	tween.tween_callback(hammer.queue_free)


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
		"logs":
			return tip.distance_to(building.base_global()) <= building.unit() * 0.7
		"panels":
			return building.nearest_free_panel(tip, 0.4) != -1
	return building.nearest_free_slot(_current().get("part", ""), tip, Settings.SLOT_REACH) != -1


# Parça yerine oturur (yanlış seçenekse hayvan başını sallar; serbest adımda her seçenek olur)
func _place() -> void:
	var s := _current()
	if not s.has("free") and tool.id != _right_tool():
		_wrong()
		return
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
		"panels":
			var index := building.nearest_free_panel(tool.tip_global(), 0.4)
			building.panels.append(index)
			tool.stick_to(building.panel_global(index), done)
			sounds.play("tahta", randf_range(0.95, 1.1))
			effects.puff(building.base_global(), building_size * 0.4, 6)
			if building.free_panel() == -1:
				_finish_step()
		"door":
			building.door = order["door"]
			tool.stick_to(building.door_base_global(), done)
			sounds.play("kapi")
			effects.sparkle(building.door_global(), building_size * 0.4)
			_finish_step()
		"roof", "logs":
			# Vinç çatıyı / kütük yığınını yavaşça indirir; oturunca toz kalkar
			var roof: bool = s["part"] == "roof"
			var target := building.roof_global() if roof else building.base_global()
			_step_busy = true
			_lowering = true
			var my_run := run_id
			tool.stick_to(target, func() -> void:
				done.call()
				_lowering = false
				if my_run != run_id:
					return
				if roof:
					building.roof = order["roof"]
				else:
					building.logs = building.log_count
				sounds.play("cati")
				effects.puff(target, building_size, 14)
				crane.release()
				_finish_step(), 0.35)
		_:
			_place_slot(s, done)
	sounds.play("sus", randf_range(0.95, 1.1))


# Kasaba işinin yuvası: parça en yakın boş yuvaya oturur (vinçteki köprü tahtası yavaşça iner); yuvalar dolunca adım biter
func _place_slot(s: Dictionary, done: Callable) -> void:
	var part: String = s["part"]
	var index := building.nearest_free_slot(part, tool.tip_global(), Settings.SLOT_REACH)
	var target := building.slot_global(part, index)
	var id := tool.id
	if s["kind"] != Settings.Kind.CRANE:
		building.fill_slot(part, index, id)
		tool.stick_to(target, done)
		sounds.play({"posts": "tahta", "bulb": "pencere", "basin": "cati", "tiers": "tugla", "rungs": "tahta", "treewall": "tahta",
			"pole": "tahta", "clock": "pencere", "bell": "pencere"}.get(part, "pop"), randf_range(0.95, 1.1))
		effects.puff(target, building_size * 0.4, 6)
		if building.free_slot(part) == -1:
			_finish_step()
		return
	_step_busy = true
	_lowering = true
	var my_run := run_id
	tool.stick_to(target, func() -> void:
		done.call()
		_lowering = false
		if my_run != run_id:
			return
		building.fill_slot(part, index, id)
		sounds.play("tahta")
		effects.puff(target, building_size * 0.6, 10)
		crane.release()
		if building.free_slot(part) == -1:
			_finish_step()
		else:
			_step_busy = false, 0.35)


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
	elif s.has("free"):
		tray.set_items(Order.choice_tools(s, order, 0), true)
	else:
		var count := Settings.choice_count(order, s["choice"])
		tray.set_items(Order.choice_tools(s, order, count, building.rows.size()), count == 1)


# Adımın aletleri rafa gelir; parçanın yeri yapıda belirir
func _start_step() -> void:
	idle_time = 0.0
	_step_busy = false
	var s := _current()
	building.ghost = {Settings.Kind.DIG: "pit"}.get(s["kind"], s.get("part", ""))
	if building.ghost in ["paint", "wall_paint", "box_paint", "line", "fence", "rail", "road", "lawn"]:
		building.ghost = ""
	if s["kind"] == Settings.Kind.HAMMER:
		# Çiviler belirir (biraz dışarıda)
		building.show_nails = true
		sounds.play("pop", 1.2)
	if s.get("part", "") == "wall" and building.rows.is_empty():
		# Tuğla deseninin ilk birimi hazır gelir
		building.rows.assign(order["pattern"].slice(0, int(order["prefill"])))
		effects.puff(building.base_global(), building_size, 8)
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
		_finish_work()
	else:
		_start_step()


func _finish_work() -> void:
	if work == "job":
		_finish_job()
	else:
		_finish_house()


# Şantiye hazırlanır: bugünün hayvanı (kasaba işinde kunduz usta) soldan gelir, balonda istediği ev (iş) belirir, arsa
# boş başlar
func _setup_house() -> void:
	run_id += 1
	var my_run := run_id
	state = State.TRANSITION
	_clear_site()
	var who: String = order["animal"]
	steps = Order.steps(order)
	step = 0
	animal = Animal.new()
	animal_layer.add_child(animal)
	animal.setup(Settings.animal(who), animal_size)
	animal.position = plan["animal_at"]
	animal.appear(0.0)
	sounds.set_voice(Settings.animal(who))
	building = Job.new() if work == "job" else Building.new()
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


func _clear_site() -> void:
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
	animal = null


# Şu anki iş bekleyen işlere konur (yapısı ve hayvanı gizlenir)
func _stash() -> void:
	_works[work] = {"order": order, "steps": steps, "step": step, "building": building, "animal": animal}
	if building:
		building.visible = false
	if is_instance_valid(animal):
		animal.visible = false


# Bekleyen işe geçilir (yapısı ve hayvanı görünür; şantiyenin zemini işe göre)
func _switch_to(next: String) -> void:
	if next != work:
		_stash()
		work = next
		var d: Dictionary = _works.get(work, {})
		order = d.get("order", {})
		steps = d.get("steps", [])
		step = int(d.get("step", 0))
		building = d.get("building")
		animal = d.get("animal") if is_instance_valid(d.get("animal")) else null
		if building:
			building.visible = true
		if animal:
			animal.visible = true
	background.set_ground(Settings.JOBS[order["job"]]["ground"] if order.has("job") else "kum")


# Bütün işlerin yapıları ve hayvanları silinir (yeni gün)
func _clear_all() -> void:
	_clear_site()
	for d: Dictionary in _works.values():
		if is_instance_valid(d.get("building")):
			d["building"].queue_free()
		if is_instance_valid(d.get("animal")):
			d["animal"].queue_free()
	_works.clear()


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
	_work_built()


# Kasaba işi bitti: iş ışıldar (lamba yanar, çeşme fışkırır), kunduz sevinip dans eder, kalpler uçar; sonra harita
func _finish_job() -> void:
	var my_run := run_id
	state = State.CELEBRATING
	bubble.hide_bubble()
	sounds.play("ev")
	effects.stars(building.center_global(), building_size * 0.6)
	create_tween().tween_property(building, "lit", 1.0, 0.4)
	animal.set_happy()
	animal.dance(0.2, 3)
	sounds.play("ses", randf_range(0.98, 1.06))
	effects.hearts(building.roof_center_global(), building_size, 7)
	await get_tree().create_timer(Settings.CELEBRATION_TIME + 0.6).timeout
	if my_run != run_id:
		return
	_work_built()


# İş kaydedilir; ev bittiyse önce evin içi açılır (oda kapanınca kasabaya eklenir), kasaba işi bittiyse harita döner, iş
# yerinde belirir; günün işleri bittiyse gün biter
func _work_built() -> void:
	var item := building.to_dict()
	var finished := work
	var item_order := order
	if work == "job":
		jobs[order["job"]] = item
	else:
		houses[order["lot"]] = item
	_save_town()
	if finished == "house" and item_order["lot"] in Settings.ANIMALS:
		await _open_room(item_order["lot"], item, {"order": item_order, "item": item})
		_clear_site()
		return
	await _fade_to("map")
	_clear_site()
	_complete_work(finished, item_order, item)


func _complete_work(finished: String, item_order: Dictionary, item: Dictionary) -> void:
	_add_to_town(finished, item_order, item)
	served += 1
	done_works.append(finished)
	stars.set_served(served, Settings.day_jobs(day_info))
	if served >= Settings.day_jobs(day_info):
		_finish_day()
	else:
		state = State.MAP


func _add_to_town(kind: String, item_order: Dictionary, item: Dictionary) -> void:
	if kind == "job":
		var id: String = item_order["job"]
		town.set_job("")
		town.add_job(id, item)
		effects.stars(town.job_center(id), map_plan["job"])
	else:
		var lot: String = item_order["lot"]
		town.set_today("")
		town.add_house(lot, item)
		effects.stars(town.lot_center(lot), map_plan["house"])
	sounds.play("sus")


# --- Ekranlar ---

# Kararır, ekran değişir (view: "map" harita, "site" şantiye, "room" evin içi), açılır
func _fade_to(view: String) -> void:
	state = State.TRANSITION
	run_id += 1
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, Settings.FADE_TIME / 2.0)
	await tween.finished
	_show(view)
	tween = create_tween()
	tween.tween_property(fade, "color:a", 0.0, Settings.FADE_TIME / 2.0)


func _show(view: String) -> void:
	site.visible = view == "site"
	room.visible = view == "room"
	town.visible = view == "map"
	stars.visible = view == "map"
	_set_back_capture(view != "map")


# Haritadan şantiyeye (next: "house" ya da "job"): iş başlamadıysa hazırlanır, yarım kaldıysa kaldığı yerden sürer
func _enter_site(next: String) -> void:
	sounds.play("pop")
	await _fade_to("site")
	_switch_to(next)
	if building == null:
		_setup_house()
		return
	bubble.show_order(order, _bubble_anchor(), animal_size * 0.55)
	sounds.set_voice(Settings.animal(order["animal"]))
	if step >= steps.size():
		_finish_work()
	else:
		_start_step()


# Şantiyeden haritaya: alet bırakılır, yapı olduğu gibi kalır
func _leave_site() -> void:
	if _finger != -1:
		_release_tool()
	tray.hide_tray()
	crane.release()
	_lowering = false
	if building:
		building.ghost = ""
		building.stream_from = Vector2.INF
	await _fade_to("map")
	state = State.MAP


# --- Gün akışı ---

# Yeni gün: kaydedilir (sonsuzda değil), yıldızlar güncellenir, günün hayvanı arsasında, kunduz usta işin yerinde
# bekler
func _start_day(index: int, endless_mode: bool) -> void:
	var last: String = day_info.get("animal", "")
	var last_job: String = day_info.get("job", "")
	_begin_day(index, endless_mode, Settings.day_info(index, endless_mode, last, last_job))


## Günün tanımıyla gün başlar (testler belirli bir işle de başlatır)
func _begin_day(index: int, endless_mode: bool, info: Dictionary) -> void:
	run_id += 1
	_clear_all()
	endless = endless_mode
	day = index
	served = 0
	done_works.clear()
	day_info = info
	_works = {}
	if day_info.get("job", "") != "":
		_works["job"] = {"order": Order.make_job(day_info["job"], day_info)}
	work = "house"
	order = Order.make(day_info["animal"], day_info)
	steps = []
	step = 0
	if endless:
		stars.set_current(Settings.DAYS.size())
	else:
		stars.set_current(day)
		_save_progress()
	stars.set_served(0, Settings.day_jobs(day_info))
	town.set_today(day_info["animal"])
	town.set_job(day_info.get("job", ""))
	_show("map")
	fade.color.a = 0.0
	state = State.MAP


# Günün işleri bitti: gün yıldızı dolar, konfeti; son günden sonra final, yoksa yeni gün
func _finish_day() -> void:
	run_id += 1
	var my_run := run_id
	state = State.CELEBRATING
	if not endless:
		stars.complete(day)
	sounds.play("gun_sonu")
	effects.confetti(90)
	await get_tree().create_timer(Settings.DAY_END_TIME).timeout
	if my_run != run_id:
		return
	if not endless and day >= Settings.DAYS.size() - 1:
		_finale()
		return
	_start_day(day + 1, endless)


# Son gün de bitti: büyük kutlama, sonra ortak final ekranı (gün seç / baştan oyna / sonsuz kasaba / ana menü)
func _finale() -> void:
	var my_run := run_id
	sounds.play("final")
	effects.finale(map_plan["house"])
	stars.celebrate_all()
	await get_tree().create_timer(Settings.FINALE_TIME).timeout
	if my_run != run_id:
		return
	_oyun_bitti(false)


# Geliştirici kısayolu (F9): bugünün bitmemiş işleri siparişteki haliyle kasabaya eklenir, gün biter
func _dev_finish_day() -> void:
	if state == State.TRANSITION or state == State.CELEBRATING or state == State.ROOM:
		return
	run_id += 1
	_stash()
	for kind in ["house", "job"]:
		if kind in done_works or not _works.has(kind):
			continue
		var item_order: Dictionary = _works[kind]["order"]
		var finished: Building = Job.new() if kind == "job" else Building.new()
		finished.show_finished(item_order)
		var item := finished.to_dict()
		finished.free()
		if kind == "job":
			jobs[item_order["job"]] = item
		else:
			houses[item_order["lot"]] = item
		_add_to_town(kind, item_order, item)
	_save_town()
	_clear_all()
	building = null
	animal = null
	_show("map")
	fade.color.a = 0.0
	served = Settings.day_jobs(day_info)
	stars.set_served(served, served)
	_finish_day()


# --- Kayıt ---

func _load_progress() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		day = clampi(int(config.get_value("ilerleme", "gun", 0)), 0, Settings.DAYS.size() - 1)
		if config.has_section("evler"):
			for lot in config.get_section_keys("evler"):
				if lot in Settings.LOTS:
					houses[lot] = config.get_value("evler", lot, {})
		if config.has_section("kasaba"):
			for id in config.get_section_keys("kasaba"):
				if Settings.JOBS.has(id):
					jobs[id] = config.get_value("kasaba", id, {})
		if config.has_section("ic"):
			for lot in config.get_section_keys("ic"):
				interiors[lot] = config.get_value("ic", lot, [])
	town.set_houses(houses)
	town.set_jobs(jobs)


func _save_progress() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("ilerleme", "gun", day)
	GuvenliKayit.save_config(config, SAVE_PATH)


# Evler ve kasaba işleri sonsuz kasabada da kaydedilir
func _save_town() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	for lot: String in houses:
		config.set_value("evler", lot, houses[lot])
	for id: String in jobs:
		config.set_value("kasaba", id, jobs[id])
	for lot: String in interiors:
		config.set_value("ic", lot, interiors[lot])
	GuvenliKayit.save_config(config, SAVE_PATH)




# --- Her kare: dökme, parçanın beklemesi, vinç, hayvanın bakışı, döngü sesi, ipucu ---

func _process(delta: float) -> void:
	if _can_work():
		match tool.kind:
			Settings.Kind.POUR:
				_pour(delta)
			Settings.Kind.HAMMER:
				_hammer()
			Settings.Kind.PLACE, Settings.Kind.CRANE, Settings.Kind.PLANT:
				if _on_target():
					_hold_time += delta
					if _hold_time >= Settings.PLACE_HOLD:
						_place()
				else:
					_hold_time = 0.0
	_hit_wait = maxf(_hit_wait - delta, 0.0)
	if tool.kind == Settings.Kind.CRANE and (tool.active or _lowering):
		crane.carry(tool.top_global())
	if is_instance_valid(animal) and state == State.PLAYING:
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
			loop = "beton" if tool.id == "mikser" else "su"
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
	if (state == State.PLAYING or state == State.MAP or state == State.ROOM) and _finger == -1 and not _step_busy:
		idle_time += delta
		if idle_time >= Settings.HINT_DELAY:
			idle_time = 0.0
			_idle_hint()


func _idle_hint() -> void:
	if state == State.ROOM:
		room_tray.wiggle(randi() % maxi(room_tray.items.size() - 1, 1))
		return
	if not site.visible:
		town.hop_waiting()
		return
	if _current().has("choice") and Settings.choice_count(order, _current()["choice"]) > 1:
		bubble.pulse()
		animal.hop()
	else:
		tray.wiggle(0)
