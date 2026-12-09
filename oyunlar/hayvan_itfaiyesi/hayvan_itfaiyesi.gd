extends Control
# Hayvan İtfaiyesi (FireGame): 4-8 yaş, yatay ekran, hiç yazı yok, premium oyun (plan: kök ROADMAP.md 15. bölüm).
# İstasyonda alarm çalar, üstte çağrı balonu açılır (yardım isteyen hayvan + olayın simgesi; yanan pencerede kat
# noktaları, alet gerekiyorsa aletin rozeti), itfaiyeci direkten kayar. Çocuk askıdaki takımı itfaiyeciye sürükler
# (kask, ceket, çizme giyilir); olay alet istiyorsa raftaki aletlerden balondakini seçip itfaiyeciye verir (yanlışını
# itfaiyeci gülümseyerek geri çevirir). İtfaiyeci araca biner; siren düğmesine dokununca araç yola çıkar. Olay yerleri
# (çağrıyı cagri.gd üretir):
#   Ağaçta kedi: merdivenin ucunu tutup dalın yanına uzat (merdiven döner ve bölüm bölüm uzar), hayvana dokun (sepete
#   atlar), merdiveni araca indir; hayvan sahibine koşar.
#   Çatıda mahsur: aynısı, hayvan evin çatısının eteğinde; merdiven duvara çarpmaz (ucu duvarın önünde durur).
#   Pencerede duman: merdiveni noktaları balondaki kadar olan kata uzat, pencereye dokun (kepenkler açılır), sepetteki
#   su topuyla içerideki alevlere sık, saklanan hayvan görününce ona dokun (sepete atlar), merdiveni indir.
#   Yanan çöp kutusu: itfaiyeci lansla iner; hortumun ucunu bileziğiyle aynı renkteki musluğa sürükle (yanlış musluk
#   sallanır, hortum geri kayar), pompa kolunu aşağı yukarı çekip depoyu
#   doldur, basılı tutarak suyu alevlere sık (her alev ıslandıkça küçülür, "pıf" diye dumana döner; depo biterse pompa
#   parlar), sonra fana dokun, duman dağılır.
#   Su basmış bodrum: hortumun ucunu evin lombozuna tak, pompala (su çekilir), eşyaları çamaşır ipine as.
#   Köprüde kurtarma: ipin ucundaki ağı / simidi suda bekleyen hayvana indir, tutununca köprüye çek.
# Kavşaklı çağrıda yolda tabela: balondaki evin rengini gösteren levhaya dokunulur (yanlışında araç tur atıp döner).
# İki olaylı çağrıda araç ilk olaydan sonra istasyona dönmeden ikinci olaya gider.
# Sonunda kalpler, dans; araç istasyona döner, sıradaki çağrı gelir. Her gün üç çağrı (ayarlar.gd DAYS; günün
# itfaiyecisi aynı), gün bitince üstteki yıldız dolar; 12. günden sonra final ekranı (OyunBitti; sonsuz itfaiye:
# rastgele çağrılar). Her kutlamada çağıranın o olaydaki kahraman rozeti sağ üstteki albüme uçar (album.gd), fotoğraf
# çekilir ve istasyondaki teşekkür panosuna asılır (pano.gd). Gün, albüm ve pano user://hayvan_itfaiyesi.cfg'ye
# kaydedilir. Skor, süre, can yok; yanlış yere bırakılan takım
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
const Call := preload("res://oyunlar/hayvan_itfaiyesi/cagri.gd")
const Rope := preload("res://oyunlar/hayvan_itfaiyesi/ip.gd")
const Stars := preload("res://oyunlar/hayvan_itfaiyesi/yildizlar.gd")
const Album := preload("res://oyunlar/hayvan_itfaiyesi/album.gd")
const Badge := preload("res://oyunlar/hayvan_itfaiyesi/rozet.gd")
const Board := preload("res://oyunlar/hayvan_itfaiyesi/pano.gd")
const TEX_CHARACTER: Texture2D = preload("res://oyunlar/hayvan_itfaiyesi/gorseller/kart_itfaiyeci.svg")
const SAVE_PATH := "user://hayvan_itfaiyesi.cfg"
const HoldButton := preload("res://ortak/basili_geri_dugmesi.gd")

enum State { TRANSITION, PLAYING, CELEBRATING }

@export_enum("dikey", "yatay") var ekran_yonu: String = "yatay"

@onready var background: Backdrop = $Background
@onready var truck: Truck = $Truck
@onready var ladder: Ladder = $Truck/Ladder
@onready var pump: Pump = $Truck/Pump
@onready var hydrant_layer: Node2D = $Hydrants
@onready var tool_layer: Node2D = $Tools
@onready var item_layer: Node2D = $Items
@onready var rope: Rope = $Rope
@onready var stars: Stars = $Stars
@onready var album: Album = $Album
@onready var board: Board = $Board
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
var screen: String = "station"          # "station", "road" (kavşak) ya da "scene" (olay yeri)
var incident: String = "agac"
var next_incident: String = ""          # boş değilse sıradaki çağrı bu olay olur (testler)
var next_pair: Array = []               # boş değilse sıradaki çağrı bu iki olay olur (testler)
var day: int = 0                        # gün (bölüm), 0'dan
var endless: bool = false               # sonsuz itfaiye (oyun bittikten sonra)
var day_jobs: Array = []                # günün çağrıları (cagri.gd make_day)
var served: int = 0                     # bugün biten çağrı sayısı
var job: Dictionary = {}                # çağrı (cagri.gd make)
var hydrant: Hydrant                    # doğru musluk (çöp kutusu)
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
var _held: Gear                         # tutulan takım ya da alet
var _pump_held: bool = false
var _spraying: bool = false
var _stroke: float = 0.0                # pompa vuruşu için biriken yol
var tank: float = 0.0                   # su deposu 0..1
var _rope_held: bool = false
var _pet_hold: Vector2                  # köprüde: hayvanın ipin ucuna göre yeri
var _loose: Array[Gear] = []            # bodrumda: henüz asılmamış eşyalar
var _hung: int = 0
var _road_tween: Tween                  # kavşakta yokuşa çıkan araç
var _new_photo: bool = false            # panoya yeni fotoğraf asıldı (istasyona dönünce zıplar)


func _ready() -> void:
	for problem in Settings.problems():
		push_error("Hayvan İtfaiyesi ayarları: " + problem)
	_load_progress()
	back_button.completed.connect(_on_back)
	stars.setup(Settings.DAYS.size())
	album.sticker_tapped.connect(_on_badge_tapped)
	album.page_turned.connect(func() -> void: sounds.play("sayfa", randf_range(0.95, 1.1)))
	album.show_button = true
	ladder.clicked.connect(func() -> void: sounds.play("klak", randf_range(0.95, 1.1)))
	hose.hit = _water_hit
	hose.rate = Settings.WATER_RATE
	hose.splashed.connect(func(at: Vector2) -> void: effects.water(at, plan["animal"] * 0.3, Vector2.UP, 2))
	_layout()
	EkranYardimcisi.degisince(_layout)
	get_viewport().size_changed.connect(_layout)
	_start_day(day, false)
	IpucuEli.ekle(self, "hayvan_itfaiyesi", _ipucu)
	OyunBitti.kisayol(self, _dev_finish_day)
	if OyunBitti.tamamlandi_mi("hayvan_itfaiyesi"):
		_oyun_bitti(true)


func _exit_tree() -> void:
	_set_back_capture(false)


func _on_back() -> void:
	if album.shown:
		back_button.reset()                 # sahne değişmiyor: düğme yeniden çalışsın
		_close_album()
	elif screen != "station":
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


func _open_album() -> void:
	if _finger != -1:
		_release()
	album.open()
	sounds.play("sayfa")
	SahneGecis.geri_yakalayici = _close_album


func _close_album() -> void:
	album.close()
	_finger = -1
	idle_time = 0.0
	sounds.play("pop", 0.9)
	_set_back_capture(false)
	_set_back_capture(screen != "station")


# Albümde kazanılmış rozete dokunuldu: hayvanın sesi
func _on_badge_tapped(animal: String) -> void:
	sounds.voice(Settings.animal(animal))
	sounds.play("kikir", randf_range(1.0, 1.1))


func _back_to_station() -> void:
	if screen == "station":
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
	if state != State.PLAYING or _finger != -1 or album.shown:
		return {}
	var s := _current()
	match s.get("kind", -1):
		Settings.Kind.DRESS:
			if is_instance_valid(firefighter):
				return IpucuEli.surukle(gear.global_position, firefighter.center_global())
		Settings.Kind.CHOOSE:
			for item: Gear in tool_layer.get_children():
				if item.id == job["tool"] and is_instance_valid(firefighter):
					return IpucuEli.surukle(item.global_position, firefighter.center_global())
		Settings.Kind.SIREN:
			return IpucuEli.dokun(siren_button.global_position)
		Settings.Kind.EXTEND:
			return IpucuEli.surukle(ladder.tip_global(), _ladder_goal())
		Settings.Kind.TAP:
			if s["target"] == "fan":
				return IpucuEli.dokun(fan.head_global())
			if s["target"] == "window":
				return IpucuEli.dokun(background.window_rect(job["floor"]).get_center())
			if is_instance_valid(pet):
				return IpucuEli.dokun(pet.center_global())
		Settings.Kind.CONNECT:
			return IpucuEli.surukle(hose.supply_end, _hose_goal())
		Settings.Kind.ROUTE:
			return IpucuEli.dokun(background.sign_rect(job["routes"].find(job["route"])).get_center())
		Settings.Kind.DRAG:
			if s["target"] == "lower" and is_instance_valid(pet):
				return IpucuEli.surukle(rope.end, _pet_grip())
			return IpucuEli.surukle(rope.end, Vector2(rope.end.x, float(plan["deck_y"]) - 70.0))
		Settings.Kind.HANG:
			if not _loose.is_empty():
				return IpucuEli.surukle(_loose[0].global_position, _peg_spot(_loose[0]))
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
	fan.position = plan["fan"]
	fan.size = plan["fan_size"]
	siren_button.radius = plan["siren_radius"]
	siren_button.position = plan["siren"]
	stars.layout(plan["stars_center"], plan["stars_width"])
	album.layout(view, area, plan["album_at"], plan["album_radius"])
	board.layout(plan["board"])
	if state != State.PLAYING:
		return
	# Oyun sürerken ekran değişirse duran şeyler yeni yerlerine
	if screen == "road":
		truck.position = plan["road_truck"]
		bubble.position = plan["road_bubble"]
	elif screen == "station":
		truck.position = plan["station_truck"]
		bubble.position = plan["bubble"]
		if not _dressed:
			gear.setup(plan["gear_size"], plan["gear"])
		if is_instance_valid(firefighter) and not _seated:
			firefighter.position = Vector2(plan["pole_x"] + plan["animal"] * 0.45, plan["floor_y"])
	else:
		truck.position = _scene_truck()
		ladder.wall_x = background.wall_x()
		if is_instance_valid(caller):
			caller.position = _caller_spot()
		if is_instance_valid(pet) and pet.get_parent() == animals and step <= _pet_step() and _scene() in ["agac", "ev", "cati"]:
			pet.position = background.pet_seat(job["floor"])
		if is_instance_valid(firefighter) and Settings.INCIDENTS[incident]["crew"] == "ground":
			firefighter.position = _crew_spot()
		if incident == "kopru" and is_instance_valid(pet) and String(_current().get("target", "")) == "lower":
			pet.position = background.pond_seat()
			rope.end = _rope_rest()
		if incident == "bodrum":
			for item: Gear in _loose:
				item.home = background.item_spot(Settings.ITEMS.find(item.id), Settings.ITEMS.size())
				if not item.dragging:
					item.position = item.home
			for item: Gear in item_layer.get_children():
				if not item in _loose:
					item.position = _peg_spot(item)
		if not hose.connected and not _hose_held and hose.supply_on:
			hose.supply_end = _hose_rest()
		if incident == "cop":
			var spots: Array = plan["hydrant_spots"]
			for i in hydrant_layer.get_child_count():
				hydrant_layer.get_child(i).position = spots[i]
			var flames := fire.get_children()
			for i in flames.size():
				if (flames[i] as Flame).burning():
					flames[i].position = _flame_spot(i, flames.size())


func _scene() -> String:
	return Settings.INCIDENTS[incident]["scene"]


func _scene_truck() -> Vector2:
	return plan["scene_trucks"][_scene()]


# Çağıranın yeri: ağacın önü, çöp kutusunun sağı, araçla evin arası, çamaşır ipinin altı ya da köprünün başı
func _caller_spot() -> Vector2:
	match _scene():
		"agac":
			return plan["caller"]
		"cop":
			return plan["bin_caller"]
		"bodrum":
			return plan["cellar_caller"]
		"kopru":
			return plan["bridge_caller"]
	return plan["house_caller"]


# Yerdeki itfaiyecinin yeri: lansla çöp kutusunun önü, bodrumun önü ya da köprünün üstü
func _crew_spot() -> Vector2:
	match _scene():
		"bodrum":
			return plan["cellar_crew"]
		"kopru":
			return plan["bridge_crew"]
	return plan["nozzle_crew"]


# Hortumun ucunun takılacağı yer: doğru musluk ya da bodrumun lombozu
func _hose_goal() -> Vector2:
	return hydrant.outlet_global() if hydrant else background.suction_point()


# Köprüde ipi tutan el ve ipin ucunun bekleme yeri (elin altında)
func _rope_hand() -> Vector2:
	return firefighter.position + Vector2(firefighter.size * 0.34, -firefighter.size * 0.42)


func _rope_rest() -> Vector2:
	return _rope_hand() + Vector2(plan["animal"] * 0.42, plan["animal"] * 0.22)


# İpin ucunun hayvanı tuttuğu yer (başının üstü: hayvan ağın / simidin altına tutunur, yüzü görünür)
func _pet_grip() -> Vector2:
	return pet.head_top_global() + Vector2(0.0, -rope.unit * 0.6)


# Asılan eşyanın yeri (k. mandalın altı)
func _peg_spot(item: Gear) -> Vector2:
	var k: int = item.get_meta("peg", _hung)
	return background.peg(k, Settings.ITEMS.size()) + Vector2(0.0, item.size * 0.5)


func _caller_size() -> float:
	match _scene():
		"agac":
			return plan["animal"]
		"cop":
			return plan["bin_caller_size"]
	return plan["house_caller_size"]


# Hayvana dokunma adımının sırası (bundan sonra hayvan sepette ya da sahibinin yanında)
func _pet_step() -> int:
	for i in steps.size():
		if steps[i]["kind"] == Settings.Kind.TAP and steps[i]["target"] == "pet":
			return i
	return steps.size()


# Besleme hortumunun ucunun yerdeki yeri (aracın ön tekerleğinin arkasında sarkar)
func _hose_rest() -> Vector2:
	return truck.to_global(Vector2(plan["truck"] * 0.2, -plan["truck"] * 0.025))


# Merdivenin ucunun gideceği yer (kurtarma noktası: dalın, çatının ya da pencerenin yanı; dönüş: araç üstü)
func _ladder_goal() -> Vector2:
	if String(_current().get("target", "")) == "home":
		return ladder.rest_tip_global()
	return background.rescue_point(job["floor"])


# Sepetteki su topunun ağzı
func _cannon() -> Vector2:
	return ladder.tip_global() + Vector2(plan["truck"] * 0.05, -plan["truck"] * 0.05)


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
	if not next_pair.is_empty():
		job = Call.make_double(next_pair)
		next_pair = []
	elif next_incident != "":
		job = Call.make(next_incident)
		next_incident = ""
	elif served < day_jobs.size():
		job = day_jobs[served]
	else:
		job = Call.make_day(day, endless)[0]
	incident = job["incident"]
	crew = job["crew"]
	caller_id = job["caller"]
	pet_id = job["pet"]
	steps = Call.steps(job)
	step = 0
	for child in tool_layer.get_children():
		child.queue_free()
	_reset_scene()
	background.show_mode("station")
	board.visible = true
	truck.position = plan["station_truck"]
	truck.siren = false
	truck.cab_empty = true
	siren_button.visible = true
	siren_button.active = false
	siren_button.flashing = false
	gear.setup(plan["gear_size"], plan["gear"])
	bubble.visible = false
	bubble.shown = false
	bubble.position = plan["bubble"]
	firefighter = _spawn(crew, plan["animal"], Vector2(plan["pole_x"], plan["floor_y"]))
	firefighter.visible = false
	await _fade(0.0)
	_pop_photo()
	if not await _wait(0.3, id):
		return
	background.alarm = true
	sounds.play("alarm")
	_show_bubble()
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


# Olay yerinin düğümlerini temizler (yeni çağrıda ve iki olaylı çağrının ikinci olayından önce)
func _reset_scene() -> void:
	background.smoke_floor = 0
	background.window_open = false
	background.flood = 1.0
	ladder.wall_x = INF
	ladder.setup(plan["truck"])
	ladder.handle_on = false
	truck.stop()
	if _road_tween:
		_road_tween.kill()
	truck.rotation = 0.0
	for child in hydrant_layer.get_children():
		child.queue_free()
	hydrant = null
	fan.visible = false
	fan.active = false
	pump.visible = false
	pump.active = false
	pump.level = 0.0
	tank = 0.0
	hose.clear()
	for flame in fire.get_children():
		flame.queue_free()
	for child in item_layer.get_children():
		child.queue_free()
	_loose.clear()
	_hung = 0
	rope.visible = false
	rope.active = false


# Çağrı balonu: çağıran, olay(lar), pencerenin katı, alet, kavşaktaki ev rengi
func _show_bubble() -> void:
	var floor_dots := 0
	var jobs: Array = [job]
	if job.has("next"):
		jobs.append(job["next"])
	for j: Dictionary in jobs:
		if j["incident"] == "pencere":
			floor_dots = j["floor"]
	var house: Color = Settings.ROUTE_COLORS[job["route"]] if job["route"] != "" else Color.TRANSPARENT
	bubble.show_call(caller_id, Call.incidents(job), plan["bubble_size"], floor_dots, job["tool"], house)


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
		Settings.Kind.CHOOSE:
			_show_tools()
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
			elif s["target"] == "pet":
				pet.hop()
				sounds.voice(Settings.animal(pet_id), 1.1)
		Settings.Kind.CONNECT:
			hose.end_active = true
			for h: Hydrant in hydrant_layer.get_children():
				h.active = true
		Settings.Kind.PUMP:
			pump.active = true
		Settings.Kind.SPRAY:
			if is_instance_valid(firefighter):
				firefighter.watch(background.bin_top())
			if is_instance_valid(rider):
				rider.watch(background.window_rect(job["floor"]).get_center())
		Settings.Kind.ROUTE:
			bubble.pulse()
		Settings.Kind.DRAG:
			rope.active = true
			if s["target"] == "lower":
				pet.hop()
				sounds.voice(Settings.animal(pet_id), 1.1)
		Settings.Kind.HANG:
			for item: Gear in _loose:
				item.home = item.position
				item.wiggle()
			if is_instance_valid(firefighter):
				firefighter.cheer()
			caller.watch(background.peg(0, Settings.ITEMS.size()))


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
	if steps[step + 1]["kind"] == Settings.Kind.CHOOSE:
		_finish_step()
		return
	_board()


# İtfaiyeci araca yürür ve biner; sonra siren sırası
func _board() -> void:
	var id := run_id
	state = State.TRANSITION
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
	if id != run_id:
		return
	if steps[step + 1]["kind"] == Settings.Kind.ROUTE:
		_enter_road()
	else:
		_enter_scene()


# Kavşak: araç tabelanın önünde durur, balon yeniden açılır; çocuk balondaki evin rengini gösteren levhaya dokunur
func _enter_road() -> void:
	var id := run_id
	screen = "road"
	_set_back_capture(true)
	siren_button.visible = false
	siren_button.flashing = false
	background.show_mode("yol")
	board.visible = false
	background.route_colors = job["routes"].map(func(r: String) -> Color: return Settings.ROUTE_COLORS[r])
	_road_arrive(id)


func _road_arrive(id: int) -> void:
	state = State.TRANSITION
	truck.rotation = 0.0
	truck.position = Vector2(-plan["truck"] * 0.6, plan["floor_y"])
	truck.siren = true
	bubble.position = plan["road_bubble"]
	await _fade(0.0)
	if id != run_id:
		return
	sounds.play("siren")
	truck.drive_to(plan["road_truck"], Settings.DRIVE_TIME, Callable(), false, true)
	if not await _wait(Settings.DRIVE_TIME + 0.1, id):
		return
	truck.siren = false
	truck.bounce()
	if int(_current()["kind"]) == Settings.Kind.ROUTE:
		bubble.pulse()
		state = State.PLAYING
		idle_time = 0.0
		return
	_show_bubble()
	if not await _wait(0.4, id):
		return
	_finish_step()


# Levhaya dokunuldu: araç o yoldan gider; doğruysa olay yeri, değilse kısa bir tur atıp kavşağa döner
func _take_road(way: int) -> void:
	var id := run_id
	state = State.TRANSITION
	var right: bool = job["routes"][way] == job["route"]
	var plate := background.sign_rect(way)
	effects.sparkle(plate.get_center(), plan["animal"] * 0.5)
	sounds.play("pop" if right else "hayir")
	truck.siren = right
	truck.bounce()
	if right:
		sounds.play("siren")
		bubble.pop_out()
	if not await _wait(0.3, id):
		return
	sounds.play("motor")
	var time := 1.5
	if way == 0:
		var path := background.ramp()
		_road_tween = create_tween()
		var tween := _road_tween
		tween.tween_property(truck, "global_position", path[0], 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tween.tween_property(truck, "rotation", (path[1] - path[0]).angle(), 0.2)
		tween.parallel().tween_property(truck, "global_position", path[0].lerp(path[1], 0.12), 0.2)
		tween.tween_property(truck, "global_position", path[1], 0.7)
	else:
		var view := get_viewport_rect().size
		truck.drive_to(Vector2(view.x + plan["truck"] * 0.6, plan["floor_y"]), time, Callable(), true, false)
	if not await _wait(time * 0.8, id):
		return
	await _fade(1.0)
	if id != run_id:
		return
	if right:
		_enter_scene()
	else:
		_road_arrive(id)


func _enter_scene() -> void:
	var id := run_id
	screen = "scene"
	_set_back_capture(true)
	siren_button.visible = false
	siren_button.flashing = false
	bubble.visible = false
	truck.rotation = 0.0
	background.tree = job["tree"]
	background.show_mode(_scene())
	board.visible = false
	ladder.wall_x = background.wall_x()
	caller = _spawn(caller_id, _caller_size(), _caller_spot())
	caller.worried = true
	match incident:
		"cop":
			_set_up_bin()
		"pencere":
			_set_up_window()
		"bodrum":
			_set_up_cellar()
		"kopru":
			pet = _spawn(pet_id, plan["pet"], background.pond_seat())
			pet.worried = true
			caller.watch(pet.center_global())
		_:
			pet = _spawn(pet_id, plan["pet"], background.pet_seat())
			pet.worried = true
			caller.watch(pet.center_global())
	truck.position = Vector2(-plan["truck"] * 0.6, plan["floor_y"])
	truck.siren = true
	await _fade(0.0)
	if id != run_id:
		return
	sounds.play("siren")
	truck.drive_to(_scene_truck(), Settings.DRIVE_TIME, Callable(), false, true)
	if not await _wait(Settings.DRIVE_TIME + 0.2, id):
		return
	truck.siren = false
	truck.bounce()
	sounds.voice(Settings.animal(caller_id))
	caller.hop()
	truck.cab_empty = true
	if Settings.INCIDENTS[incident]["crew"] == "ground":
		# İtfaiyeci kabinden iner: lansla çöp kutusunun önüne, bodrumun önüne ya da ipiyle köprüye
		firefighter = _spawn(crew, plan["crew_ground"], truck.door_global())
		firefighter.dress(true)
		firefighter.step_out(truck.door_global() + Vector2(0.0, -plan["truck"] * 0.2), _crew_spot())
		sounds.play("kapi")
		if not await _wait(0.8, id):
			return
		match incident:
			"cop":
				hose.attack_on = true
				hose.aim = background.bin_top()
				hose.supply_on = true
				hose.supply_end = _hose_rest()
				firefighter.watch(background.bin_top())
			"bodrum":
				hose.supply_on = true
				hose.supply_end = _hose_rest()
				firefighter.watch(background.suction_point())
			"kopru":
				rope.unit = plan["animal"] * 0.5
				rope.tool = job["tool"]
				rope.anchor = _rope_hand()
				rope.end = _rope_rest()
				rope.visible = true
				firefighter.watch(pet.center_global())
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
	var spot := Vector2(caller.position.x + caller.size * 0.5, plan["floor_y"])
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
	_take_photo()
	_give_badge()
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
		var reel := hose.supply_on
		hose.clear()
		hose.supply_on = reel
		hose.supply_end = _hose_rest()
		rope.visible = false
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
	if id != run_id:
		return
	if job.has("next"):
		_next_incident()
	else:
		_call_done()


# İki olaylı çağrı: aynı ekip ikinci olaya gider (istasyona dönmeden)
func _next_incident() -> void:
	var second: Dictionary = job["next"]
	_clear_animals()
	_reset_scene()
	job = second
	incident = job["incident"]
	caller_id = job["caller"]
	pet_id = job["pet"]
	steps = [Settings.STATION_STEPS[1]] + Settings.INCIDENTS[incident]["steps"]
	step = 0
	truck.cab_empty = false
	_enter_scene()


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
	_rope_held = false
	_pump_held = false
	_spraying = false
	if _hose_held:
		_hose_held = false
		hose.supply_end = _hose_rest()
	if is_instance_valid(_held) and _held.dragging:
		_held.return_home(0.3, false)
	_held = null


# --- Dokunma ---

func _input(event: InputEvent) -> void:
	if SahneGecis.gecis_suruyor:
		return
	var touch := event as InputEventScreenTouch
	if touch:
		if back_button.handle_touch(touch):
			return
		if album.shown:
			if touch.pressed:
				album.press(touch.position)
			else:
				album.release(touch.position)
			return
		if touch.pressed and _finger == -1 and state == State.PLAYING and album.button_contains(touch.position):
			_open_album()
			return
		if touch.pressed:
			if _finger == -1:
				_touch_down(touch.index, touch.position)
		elif touch.index == _finger:
			_touch_up()
		return
	var drag := event as InputEventScreenDrag
	if drag and drag.index == _finger and not album.shown:
		_touch_move(drag.position)


func _touch_down(index: int, point: Vector2) -> void:
	idle_time = 0.0
	if state != State.PLAYING:
		return
	match _current()["kind"]:
		Settings.Kind.DRESS:
			if gear.grab_distance(point, 1.4) < INF:
				_grab_item(gear, index, point)
		Settings.Kind.CHOOSE:
			for item: Gear in tool_layer.get_children():
				if item.visible and item.grab_distance(point, 1.3) < INF:
					_grab_item(item, index, point)
					break
		Settings.Kind.SIREN:
			if siren_button.contains(point):
				_press_siren()
		Settings.Kind.EXTEND:
			if point.distance_to(ladder.tip_global()) <= Settings.GRAB_REACH:
				_finger = index
				_ladder_held = true
				_grab_offset = ladder.tip_global() - point
		Settings.Kind.TAP:
			match String(_current()["target"]):
				"fan":
					if fan.contains(point):
						_blow()
				"window":
					if background.window_rect(job["floor"]).grow(40.0).has_point(point):
						_open_window()
				"pet":
					if is_instance_valid(pet) and pet.contains(point):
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
		Settings.Kind.ROUTE:
			for way in 2:
				if background.sign_rect(way).grow(24.0).has_point(point):
					_take_road(way)
					break
		Settings.Kind.DRAG:
			if rope.end_contains(point, Settings.GRAB_REACH):
				_finger = index
				_rope_held = true
				_grab_offset = rope.end - point
				sounds.play("pop", 1.2)
		Settings.Kind.HANG:
			for item: Gear in _loose:
				if item.grab_distance(point, 1.4) < INF:
					_grab_item(item, index, point)
					break


# Takım ya da alet tutuldu
func _grab_item(item: Gear, index: int, point: Vector2) -> void:
	_finger = index
	_held = item
	item.grab(point, item.size * 0.15, 1.12)
	sounds.play("pop", 1.2)


func _touch_move(point: Vector2) -> void:
	if is_instance_valid(_held) and _held.dragging:
		_held.drag_to(point)
	elif _ladder_held:
		ladder.aim(point + _grab_offset)
	elif _rope_held:
		_move_rope(point + _grab_offset)
	elif _hose_held:
		hose.supply_end = Vector2(point.x, minf(point.y, plan["floor_y"] - 10.0))
	elif _pump_held:
		_add_water(pump.drag(point))
	elif _spraying:
		hose.aim = point


func _touch_up() -> void:
	_finger = -1
	if is_instance_valid(_held) and _held.dragging:
		_drop_item(_held)
	_held = null
	if _hose_held:
		_hose_held = false
		var wrong: Hydrant = null
		for h: Hydrant in hydrant_layer.get_children():
			if h != hydrant and hose.supply_end.distance_to(h.outlet_global()) <= Settings.CONNECT_REACH:
				wrong = h
		if wrong:
			_wrong_hydrant(wrong)
		else:
			_hose_back()
	_ladder_held = false
	_rope_held = false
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
	if is_instance_valid(firefighter) and is_instance_valid(_held) and _held.dragging and screen == "station":
		firefighter.watch(_held.global_position)
	if rope.visible and is_instance_valid(firefighter):
		rope.anchor = _rope_hand()
	# Bodrum: eşyalar suyun üstünde yüzer (su çekildikçe iner)
	if incident == "bodrum" and screen == "scene" and int(_current().get("kind", -1)) != Settings.Kind.HANG:
		for item: Gear in _loose:
			item.position = background.item_spot(Settings.ITEMS.find(item.id), Settings.ITEMS.size())
	_process_water(delta)
	# Uzun süre dokunulmazsa sırası gelen şey kıpırdar / parlar
	if state == State.PLAYING and _finger == -1 and not album.shown:
		idle_time += delta
		if idle_time >= Settings.HINT_DELAY:
			idle_time = 0.0
			_idle_hint()


func _idle_hint() -> void:
	match _current()["kind"]:
		Settings.Kind.DRESS:
			gear.wiggle()
			bubble.pulse()
		Settings.Kind.CHOOSE:
			for item: Gear in tool_layer.get_children():
				item.wiggle()
			bubble.pulse()
		Settings.Kind.SIREN:
			siren_button.shine()
		Settings.Kind.EXTEND:
			if is_instance_valid(caller):
				caller.hop()
		Settings.Kind.TAP:
			if _current()["target"] == "fan":
				fan.shine()
			elif _current()["target"] == "window":
				rider.hop()
			else:
				pet.hop()
		Settings.Kind.CONNECT:
			for h: Hydrant in hydrant_layer.get_children():
				h.bounce()
		Settings.Kind.PUMP:
			truck.bounce()
		Settings.Kind.SPRAY:
			if is_instance_valid(caller):
				caller.hop()
		Settings.Kind.ROUTE:
			bubble.pulse()
		Settings.Kind.DRAG:
			if is_instance_valid(pet):
				pet.hop()
		Settings.Kind.HANG:
			for item: Gear in _loose:
				item.wiggle()


# --- Çöp kutusu: hortum, pompa, su, alevler, fan ---

func _set_up_bin() -> void:
	caller.watch(background.bin_top())
	var count: int = job["flames"]
	for i in count:
		var flame := Flame.new()
		flame.setup(plan["flame_size"] * randf_range(0.92, 1.08), Settings.FLAME_DROPS)
		flame.position = _flame_spot(i, count)
		flame.went_out.connect(_on_flame_out.bind(flame))
		fire.add_child(flame)
	var spots: Array = plan["hydrant_spots"]
	var names: Array = job["hydrants"]
	for i in names.size():
		var h := Hydrant.new()
		h.setup(plan["hydrant_size"], Settings.HYDRANT_COLORS[names[i]])
		h.position = spots[i]
		hydrant_layer.add_child(h)
		if names[i] == job["hydrant"]:
			hydrant = h
	hose.clear()
	hose.ring = Settings.HYDRANT_COLORS[job["hydrant"]]
	pump.visible = true
	pump.level = 0.0
	tank = 0.0


# Hortumun ucu musluğa takıldı
func _connect() -> void:
	_hose_held = false
	_finger = -1
	hose.connected = true
	hose.end_active = false
	for h: Hydrant in hydrant_layer.get_children():
		h.active = false
	if hydrant:
		hydrant.bounce()
	sounds.play("baglan")
	effects.sparkle(_hose_goal(), plan["animal"] * 0.5)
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
		hose.supply_end = _hose_goal()
	elif _hose_held and hose.supply_end.distance_to(_hose_goal()) <= Settings.CONNECT_REACH:
		_connect()
	if incident == "bodrum" and screen == "scene":
		background.flood = 1.0 - tank
	if hose.attack_on:
		if not hose.attack_line:
			hose.nozzle = _cannon()
		elif is_instance_valid(firefighter):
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
	if incident == "pencere":
		_window_clear()
		return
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


# --- Alet seçimi (istasyon) ---

# Raftaki aletler askının üstünde yan yana belirir
func _show_tools() -> void:
	var names: Array = job["tools"]
	var size: float = plan["animal"] * 0.38
	for i in names.size():
		var item := Gear.new()
		tool_layer.add_child(item)
		var at: Vector2 = plan["gear"] + Vector2((i - (names.size() - 1) * 0.5) * plan["animal"] * 0.4, 0.0)
		item.setup(size, at, Settings.texture("alet_" + names[i]), names[i])
		item.appear(0.1 * i)
	bubble.pulse()
	sounds.play("pop")
	if is_instance_valid(firefighter):
		firefighter.watch(plan["gear"])


# Tutulan takım / alet bırakıldı: itfaiyeciye değdiyse giyilir / alınır, değilse yerine kayar
func _drop_item(item: Gear) -> void:
	if int(_current().get("kind", -1)) == Settings.Kind.HANG:
		_drop_on_line(item)
		return
	var near: bool = is_instance_valid(firefighter) and item.global_position.distance_to(firefighter.center_global()) <= plan["animal"] * 0.6
	if near and item == gear:
		_dress()
		return
	if near and item.id == job["tool"]:
		_take_tool(item)
		return
	item.return_home(0.35, true)
	if near:
		sounds.play("hayir")
		bubble.pulse()
	if is_instance_valid(firefighter):
		firefighter.shake_head()


func _take_tool(item: Gear) -> void:
	state = State.TRANSITION
	for other: Gear in tool_layer.get_children():
		other.vanish()
	sounds.play("giyin")
	effects.sparkle(firefighter.center_global(), plan["animal"])
	firefighter.cheer()
	firefighter.unwatch()
	var id := run_id
	if not await _wait(0.6, id):
		return
	_board()


# --- Çöp kutusu: yanlış musluk ---

# Hortum yanlış renkteki musluğa bırakıldı: musluk sallanır, hortum geri kayar
func _wrong_hydrant(h: Hydrant) -> void:
	h.bounce()
	sounds.play("hayir")
	if is_instance_valid(firefighter):
		firefighter.shake_head()
	_hose_back()


func _hose_back() -> void:
	var tween := create_tween()
	tween.tween_property(hose, "supply_end", _hose_rest(), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- Pencerede duman ---

# Yanan kat dumanlı; alevler kepenklerin arkasında (görünmez), araç dolu depoyla gelir
func _set_up_window() -> void:
	background.smoke_floor = job["floor"]
	background.window_open = false
	caller.watch(background.window_rect(job["floor"]).get_center())
	var window := background.window_rect(job["floor"])
	for i in Settings.WINDOW_FLAMES:
		var flame := Flame.new()
		flame.setup(plan["flame_size"] * 0.8, Settings.FLAME_DROPS)
		flame.position = Vector2(window.get_center().x + (i - (Settings.WINDOW_FLAMES - 1) * 0.5) * 34.0, window.end.y - 4.0)
		flame.visible = false
		flame.went_out.connect(_on_flame_out.bind(flame))
		fire.add_child(flame)
	tank = 1.0
	pump.visible = true
	hose.clear()


# Pencereye dokunuldu: kepenkler açılır, alevler görünür, su topu hazır
func _open_window() -> void:
	background.window_open = true
	for flame: Flame in fire.get_children():
		flame.visible = true
	sounds.play("kapi")
	effects.sparkle(background.window_rect(job["floor"]).get_center(), plan["animal"] * 0.5)
	hose.attack_on = true
	hose.attack_line = false
	hose.aim = background.window_rect(job["floor"]).get_center()
	rider.cheer()
	_finish_step()


# Penceredeki alevler söndü: duman dağılır, saklanan hayvan pencerede belirir
func _window_clear() -> void:
	var id := run_id
	state = State.TRANSITION
	hose.attack_on = false
	rider.cheer()
	var k := 0
	for flame: Flame in fire.get_children():
		flame.blow_away(0.3 + 0.15 * k)
		k += 1
	if not await _wait(0.8, id):
		return
	pet = _spawn(pet_id, plan["pet"], background.pet_seat(job["floor"]))
	pet.worried = true
	pet.shrink = 0.0
	create_tween().tween_property(pet, "shrink", 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	caller.watch(pet.center_global())
	sounds.play("pop")
	if not await _wait(0.4, id):
		return
	_finish_step()


# --- Su basmış bodrum ---

# Bodrum suyla dolu, eşyalar suda yüzer; hortumun ucu aracın yanında (gri bilezik: musluk yok)
func _set_up_cellar() -> void:
	caller.watch(background.suction_point())
	background.flood = 1.0
	_loose.clear()
	_hung = 0
	var count := Settings.ITEMS.size()
	for i in count:
		var item := Gear.new()
		item_layer.add_child(item)
		item.setup(plan["item_size"], background.item_spot(i, count), Settings.texture("esya_" + Settings.ITEMS[i]), Settings.ITEMS[i])
		_loose.append(item)
	hose.clear()
	hose.ring = Color("c9c3d6")
	pump.visible = true
	pump.level = 0.0
	tank = 0.0


# Eşya bırakıldı: ipin yakınındaysa sıradaki mandala asılır, değilse yerine döner
func _drop_on_line(item: Gear) -> void:
	var at := item.global_position
	var left: float = plan["line_left"]
	var right: float = plan["line_right"]
	var line_y: float = float(plan["line_y"]) + item.size * 0.5
	if at.x < left - Settings.HANG_REACH * 0.5 or at.x > right + Settings.HANG_REACH * 0.5 or absf(at.y - line_y) > Settings.HANG_REACH:
		item.return_home(0.35, true)
		return
	item.set_meta("peg", _hung)
	_hung += 1
	_loose.erase(item)
	item.home = _peg_spot(item)
	item.return_home(0.25, false)
	sounds.play("yapis")
	effects.sparkle(item.home, plan["animal"] * 0.4)
	effects.water(item.home + Vector2(0.0, item.size * 0.45), plan["animal"] * 0.2, Vector2.DOWN, 4)
	caller.cheer()
	if _loose.is_empty():
		_all_hung()


func _all_hung() -> void:
	var id := run_id
	state = State.TRANSITION
	if is_instance_valid(firefighter):
		firefighter.cheer()
	if not await _wait(0.6, id):
		return
	_finish_step()


# --- Köprüde kurtarma ---

# İpin ucu parmağı izler (elin altında, yanlara biraz salınır, sudan aşağı inmez); hayvan tutunduysa onu da taşır
func _move_rope(point: Vector2) -> void:
	var hand := _rope_hand()
	var low := background.pond_y()
	if is_instance_valid(pet) and pet.get_parent() == animals and String(_current()["target"]) == "lift":
		low = minf(low, background.pond_seat().y - _pet_hold.y)
	rope.end = Vector2(clampf(point.x, hand.x - Settings.ROPE_SWING, hand.x + Settings.ROPE_SWING),
		clampf(point.y, hand.y + 40.0, low))
	match String(_current()["target"]):
		"lower":
			if rope.end.distance_to(_pet_grip()) <= Settings.ROPE_REACH:
				_pet_grabs()
		"lift":
			pet.global_position = rope.end + _pet_hold
			if rope.end.y <= float(plan["deck_y"]) - 40.0:
				_pet_up()


# Hayvan ipin ucuna tutundu: sevinir; sıra yukarı çekmede
func _pet_grabs() -> void:
	_rope_held = false
	_finger = -1
	rope.end = _pet_grip()
	rope.active = false
	_pet_hold = pet.global_position - rope.end
	pet.unwatch()
	pet.set_happy()
	pet.cheer()
	firefighter.cheer()
	sounds.play("kurtar")
	effects.sparkle(rope.end, plan["animal"] * 0.5)
	_finish_step()


# Hayvan köprüye çekildi: itfaiyecinin yanına atlar, sonra sahibine koşar
func _pet_up() -> void:
	var id := run_id
	state = State.TRANSITION
	_rope_held = false
	_finger = -1
	rope.active = false
	sounds.play("pop")
	pet.jump_to(Vector2(firefighter.position.x + plan["animal"] * 0.42, plan["deck_y"]), 0.45)
	var tween := create_tween()
	tween.tween_property(rope, "end", _rope_rest(), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	firefighter.cheer()
	sounds.voice(Settings.animal(pet_id), 1.1)
	if not await _wait(0.8, id):
		return
	pet.jump_to(Vector2(caller.position.x + caller.size * 0.5, plan["floor_y"]), 0.7)
	caller.watch(pet.center_global())
	if not await _wait(0.75, id):
		return
	_finish_step()


# --- Günler, final, kayıt ---

func _start_day(index: int, endless_mode: bool) -> void:
	endless = endless_mode
	day = index
	served = 0
	day_jobs = Call.make_day(day, endless)
	stars.set_current(Settings.DAYS.size() if endless else day)
	if not endless:
		_save_progress()
	stars.set_served(0, Settings.DAY_CALLS)
	_new_call()


# Bir çağrı (iki olaylıda ikisi de) bitti ve araç döndü: günün noktası dolar; üçü de bittiyse gün sonu
func _call_done() -> void:
	served += 1
	stars.set_served(served, Settings.DAY_CALLS)
	if served >= Settings.DAY_CALLS:
		_finish_day()
	else:
		_new_call()


# Gün sonu: istasyonda araç park etmiş, günün itfaiyecisi dans eder, yıldız dolar, konfeti; son günden sonra final
func _finish_day() -> void:
	run_id += 1
	var id := run_id
	state = State.CELEBRATING
	_set_back_capture(false)
	_release()
	if curtain.color.a < 0.99:
		await _fade(1.0)
		if id != run_id:
			return
	screen = "station"
	_clear_animals()
	_reset_scene()
	for child in tool_layer.get_children():
		child.queue_free()
	background.show_mode("station")
	board.visible = true
	background.alarm = false
	truck.position = plan["station_truck"]
	truck.siren = false
	truck.cab_empty = true
	siren_button.visible = false
	gear.visible = false
	bubble.visible = false
	bubble.shown = false
	firefighter = _spawn(crew, plan["animal"], Vector2(plan["pole_x"] + plan["animal"] * 0.9, plan["floor_y"]))
	firefighter.dress(true)
	firefighter.set_happy()
	await _fade(0.0)
	if id != run_id:
		return
	_pop_photo()
	if not endless:
		stars.complete(day)
	sounds.play("gun_sonu")
	sounds.voice(Settings.animal(crew))
	effects.confetti(90)
	firefighter.dance(0.0, 4)
	if not await _wait(Settings.DAY_END_TIME, id):
		return
	if not endless and day >= Settings.DAYS.size() - 1:
		_finale()
		return
	await _fade(1.0)
	if id == run_id:
		_start_day(day + 1, endless)


# Son gün de bitti: büyük kutlama, sonra ortak final ekranı (gün seç / baştan oyna / sonsuz itfaiye / ana menü)
func _finale() -> void:
	var id := run_id
	sounds.play("final")
	effects.finale(plan["animal"] * 0.6)
	stars.celebrate_all()
	if is_instance_valid(firefighter):
		firefighter.dance(0.3, 6)
	if not await _wait(Settings.FINALE_TIME, id):
		return
	_oyun_bitti(false)


func _oyun_bitti(kisa: bool) -> void:
	OyunBitti.goster(self, {
		"ad": "hayvan_itfaiyesi", "karakter": TEX_CHARACTER, "bolum_sayisi": Settings.DAYS.size(), "kisa": kisa,
		"bolum_baslat": func(i: int) -> void: _restart(i, false),
		"bastan": func() -> void: _restart(0, false),
		"sonsuz": func() -> void: _restart(0, true),
	})


# Final ekranından seçilen gün (ya da sonsuz itfaiye): ekran kararır, gün baştan başlar
func _restart(index: int, endless_mode: bool) -> void:
	run_id += 1
	var id := run_id
	state = State.TRANSITION
	_set_back_capture(false)
	_release()
	await _fade(1.0)
	if id == run_id:
		_start_day(index, endless_mode)


# Geliştirici kısayolu (F9): bugünün kalan çağrıları bitmiş sayılır, gün biter
func _dev_finish_day() -> void:
	if state != State.PLAYING:
		return
	served = Settings.DAY_CALLS
	stars.set_served(served, Settings.DAY_CALLS)
	_finish_day()


func _load_progress() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	day = clampi(int(config.get_value("ilerleme", "gun", 0)), 0, Settings.DAYS.size() - 1)
	if config.has_section("album"):
		for key in config.get_section_keys("album"):
			if config.get_value("album", key, false):
				album.stickers[key] = true
	var saved = config.get_value("pano", "fotograflar", [])
	board.set_items(saved if saved is Array else [])


# Albüm ve pano sonsuz itfaiyede de kaydedilir
func _save_collection() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	for key: String in album.stickers:
		config.set_value("album", key, true)
	config.set_value("pano", "fotograflar", board.items)
	GuvenliKayit.save_config(config, SAVE_PATH)


# Sonsuz itfaiyede yazılmaz
func _save_progress() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("ilerleme", "gun", day)
	GuvenliKayit.save_config(config, SAVE_PATH)


# --- Rozet albümü ve teşekkür panosu ---

# Kutlamada fotoğraf: ekran beyaz parlar, deklanşör; fotoğraf istasyondaki panoya asılır (dönünce zıplar)
func _take_photo() -> void:
	var saved_animal := pet_id if is_instance_valid(pet) else caller_id
	board.add({"crew": crew, "animal": saved_animal, "incident": incident})
	_new_photo = true
	_save_collection()
	sounds.play("foto")
	var flash := ColorRect.new()
	flash.color = Color(1.0, 1.0, 1.0, 0.0)
	flash.size = get_viewport_rect().size
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.z_index = 36
	add_child(flash)
	var tween := flash.create_tween()
	tween.tween_property(flash, "color:a", 0.75, 0.06)
	tween.tween_property(flash, "color:a", 0.0, 0.35)
	tween.tween_callback(flash.queue_free)


func _pop_photo() -> void:
	if _new_photo:
		_new_photo = false
		board.pop()


# Kahraman rozeti: çağıranın başının üstünde büyür, sağ üstteki albüm düğmesine uçup küçülür; kaydedilir
func _give_badge() -> void:
	album.add(caller_id, incident)
	_save_collection()
	var badge := Badge.new()
	badge.z_index = 25
	add_child(badge)
	badge.setup(caller_id, incident, plan["animal"] * 0.5, true)
	badge.position = caller.head_top_global() + Vector2(0.0, -plan["animal"] * 0.25)
	badge.scale = Vector2.ZERO
	var tween := badge.create_tween()
	tween.tween_interval(0.6)
	tween.tween_callback(sounds.play.bind("cikartma"))
	tween.tween_property(badge, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.6)
	tween.tween_property(badge, "position", album.button_center, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(badge, "scale", Vector2.ONE * 0.3, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(badge.queue_free)
