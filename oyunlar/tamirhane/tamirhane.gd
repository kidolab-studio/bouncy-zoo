extends Control
# Tamirhane (GarageGame): 4-8 yaş, yatay ekran, hiç yazı yok, premium oyun (plan: kök ROADMAP.md 10. bölüm).
# Garaj kapısı açılır, hayvan aracını soldan sürüp ortadaki kaldırma platformuna park eder, iner ve aracının
# yanında durur; başının yanındaki balonda arızanın simgesi görünür. Çocuk aracı adım adım tamir eder: sağdaki
# rafta yalnızca o adımın aleti durur (parlar), çocuk onu tutup araca sürükler.
#   Çamurlu: süngeri çamurun üstünde gezdir (köpürür) → hortumla durula → bezle kurula.
#   İnik lastik: pompayı basık lastiğin üstünde aşağı yukarı sür (lastik şişer).
#   Kırık far: kırık camı parmakla tutup çek → boş yuvanın şeklindeki farı tak (seçim) → bezle sil (far yanar).
#   Göçük: vantuzu göçüğe götür, çek → çekiçle vur (3 vuruş) → aracın rengindeki spreyle boya (seçim).
#   Çizik: zımparala → aracın rengindeki spreyle boya (seçim) → cilala.
#   Patlak lastik: krikonun kolunu aşağı yukarı sür (araç kalkar) → anahtarı bijona tak, parmağı tekerin çevresinde
#   döndür (bijonlar tek tek fırlar) → eski lastiği elle çek → boş yuvanın boyundaki lastiği tak (seçim) → bijonları
#   sık; kriko kendiliğinden iner.
#   Boş depo: depo kapağına dokun → yakıt tabancasını ağzın üstünde tut (gösterge yeşile dolar).
#   Dumanlı motor: kaputu yukarı kaydır → gevşek cıvataları anahtarla sık → yağdanlığı yağ kapağının üstünde tut →
#   kaputu aşağı kaydır (duman kesilir).
#   Kopuk egzoz: sarkan egzozu elle çek → yenisini yerine bırak → fırçayla parlat.
# Her gün üç müşteri sırayla gelir (ayarlar.gd DAYS: araçlar, arızalar, seçenek / bijon / cıvata sayıları; üstte gün
# yıldızları ve günün müşteri noktaları). 12. günden sonra büyük kutlama ve ortak final ekranı (OyunBitti; sonsuz
# tamirhane: rastgele araçlar ve arızalar). Gün user://tamirhane.cfg'ye kaydedilir.
# Test sürüşünde aracın fotoğrafı çekilir, duvardaki fotoğraf panosuna asılır (son 8 araç; pano.gd); müşterinin
# başından bir çıkartma çıkıp sağ üstteki albüm düğmesine uçar (hayvan x araç; album.gd). Albüm ve pano kaydedilir.
# Seçim adımında rafta doğrusu ve çeldiriciler durur, hiçbiri parlamaz; yanlışı araca gelince müşteri nazikçe başını
# sallar, aracın ipucu yeri (far yuvası, gövde) parlar, alet rafa döner.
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
const Album := preload("res://oyunlar/tamirhane/album.gd")
const Sticker := preload("res://oyunlar/tamirhane/cikartma.gd")
const PhotoBoard := preload("res://oyunlar/tamirhane/pano.gd")
const HoldButton := preload("res://ortak/basili_geri_dugmesi.gd")
const Stars := preload("res://oyunlar/tamirhane/yildizlar.gd")
const SAVE_PATH := "user://tamirhane.cfg"
const TEX_CHARACTER: Texture2D = preload("res://oyunlar/tamirhane/gorseller/kart_usta.svg")

enum State { TRANSITION, PLAYING, CELEBRATING }

@export_enum("dikey", "yatay") var ekran_yonu: String = "yatay"

@onready var background: Background = $Background
@onready var vehicle_layer: Node2D = $Vehicle
@onready var customer_layer: Node2D = $Customer
@onready var horn: Horn = $Horn
@onready var bubble: Bubble = $Bubble
@onready var effects: Effects = $Effects
@onready var tray: Shelf = $Tray
@onready var stars: Stars = $Stars
@onready var album: Album = $Album
@onready var photos: PhotoBoard = $Photos
@onready var tool: Tool = $Tool
@onready var back_button: HoldButton = $BackButton
@onready var sounds: Sounds = $Sounds

var state: State = State.TRANSITION
## Şu ana kadar tamir edilen araç (sırayla araçları ve arızaları değiştirmek için)
var served: int = 0                    # bugün tamir edilen araç
var day: int = 0                       # gün (bölüm), 0'dan
var endless: bool = false              # sonsuz tamirhane (oyun bittikten sonra)
var day_info: Dictionary = {}          # günün bilgisi (ayarlar.gd day_info)
var today_animals: Array[String] = []  # bir günde aynı hayvan iki kez gelmez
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
var _hand_pull: bool = false           # kırık cam parmakla tutuluyor
var _pull_start: Vector2               # çekmenin başladığı parmak noktası
var _attached: bool = false            # vantuz göçüğe yapıştı
var _tap_armed: bool = true            # çekiç kalktı, yeni vuruş sayılabilir
var _turn_angle: float = 0.0           # anahtar: parmağın tekerin merkezine göre son açısı
var _turn_seeded: bool = false         # anahtar: son açı geçerli (parmak merkeze çok yakın değil)
var _turned: float = 0.0               # anahtar: cırcır sesi için biriken dönüş
var _smoke_wait: float = 0.0           # dumanlı motorun duman aralığı
var _pour_fx: float = 0.0              # dökülen yakıt / yağ damlalarının aralığı


func _ready() -> void:
	for problem in Settings.problems():
		push_error("Tamirhane ayarları: " + problem)
	_load_progress()
	back_button.completed.connect(_on_back)
	album.sticker_tapped.connect(_on_sticker_tapped)
	album.page_turned.connect(func() -> void: sounds.play("sayfa", randf_range(0.95, 1.1)))
	album.show_button = true
	stars.setup(Settings.DAYS.size())
	_layout()
	EkranYardimcisi.degisince(_layout)
	get_viewport().size_changed.connect(_layout)
	_start_day(day, false)
	IpucuEli.ekle(self, "tamirhane", _ipucu)
	OyunBitti.kisayol(self, _dev_finish_day)
	if OyunBitti.tamamlandi_mi("tamirhane"):
		_oyun_bitti(true)


func _exit_tree() -> void:
	_set_back_capture(false)


func _on_back() -> void:
	if album.shown:
		back_button.reset()                 # sahne değişmiyor: düğme yeniden çalışsın
		_close_album()
	else:
		SahneGecis.ana_menuye_don()


# Albüm açıkken Android geri tuşu / Escape albümü kapatır
func _set_back_capture(on: bool) -> void:
	if on:
		SahneGecis.geri_yakalayici = _close_album
	elif SahneGecis.geri_yakalayici.is_valid() and SahneGecis.geri_yakalayici.get_object() == self:
		SahneGecis.geri_yakalayici = Callable()


func _open_album() -> void:
	if _finger != -1:
		_release_tool()
	album.open()
	sounds.play("sayfa")
	_set_back_capture(true)


func _close_album() -> void:
	album.close()
	_finger = -1
	idle_time = 0.0
	sounds.play("pop", 0.9)
	_set_back_capture(false)


# Albümde dolu çıkartmaya dokunuldu: hayvanın sesi ve korna
func _on_sticker_tapped(animal: String) -> void:
	sounds.set_voice(Settings.animal(animal))
	sounds.play("ses", randf_range(0.98, 1.06))
	sounds.play("korna", randf_range(1.05, 1.15))
	if is_instance_valid(customer):
		sounds.set_voice(customer.data)


func _current() -> Dictionary:
	return steps[step] if step < steps.size() else {}


# Son gün bitti (ya da tamamlanmış oyun yeniden açıldı): ortak final ekranı
func _oyun_bitti(kisa: bool) -> void:
	OyunBitti.goster(self, {
		"ad": "tamirhane", "karakter": TEX_CHARACTER, "bolum_sayisi": Settings.DAYS.size(), "kisa": kisa,
		"bolum_baslat": func(i: int) -> void: _start_day(i, false),
		"bastan": func() -> void: _start_day(0, false),
		"sonsuz": func() -> void: _start_day(0, true),
	})


# Başlangıç ipucu eli: sırası gelen aleti raftan araca sürükle (aletin ucu parmağın üstünde durduğu için el hedefin
# biraz altına iner); sürtülen aletlerde sonra ileri geri gezdir, pompada aşağı yukarı; süslemede bir çıkartmayı
# araca, çıkartma konduysa kornaya dokun.
func _ipucu() -> Dictionary:
	if album.shown or state != State.PLAYING or _step_busy or _finger != -1 or vehicle == null:
		return {}
	var s := _current()
	var below := Vector2(0.0, Tool.lift_for(unit))
	var slot := tray.slot_position(maxi(0, tray.items.find(_right_tool(s))))
	match s.get("kind", -1):
		Settings.Kind.PULL:
			var at := _target_global(s)
			if s.get("tool", "") == "":
				return IpucuEli.surukle(at, at + _hand_direction(s) * unit * 0.45)
			return IpucuEli.sira([IpucuEli.surukle(slot, at + below), IpucuEli.surukle(at + below, at + below + Vector2(-unit * 0.45, unit * 0.05))])
		Settings.Kind.TAP:
			var at := _target_global(s) + below
			var above := at + Vector2(0.0, -unit * 0.35)
			return IpucuEli.sira([IpucuEli.surukle(slot, above), IpucuEli.surukle(above, at), IpucuEli.surukle(above, at)])
		Settings.Kind.PLACE, Settings.Kind.POUR:
			return IpucuEli.surukle(slot, _target_global(s) + below)
		Settings.Kind.OPEN:
			var at := _target_global(s)
			match String(s["target"]):
				"cap":
					return IpucuEli.dokun(at)
				"hood_open":
					return IpucuEli.surukle(at, at + Vector2(0.0, -unit * 0.4))
			return IpucuEli.surukle(at + Vector2(0.0, -unit * 0.3), at + Vector2(0.0, unit * 0.15))
		Settings.Kind.STICK:
			if horn.active:
				return IpucuEli.dokun(horn.global_position)
			return IpucuEli.surukle(tray.slot_position(0), vehicle.body_global(Vector2(-0.2, -0.42)) + below * 0.6)
		Settings.Kind.PUMP:
			var at := _target_global(s)
			var up := at + below + Vector2(0.0, -unit * 0.12)
			var down := at + below + Vector2(0.0, unit * 0.12)
			return IpucuEli.sira([IpucuEli.surukle(tray.slot_position(0), up), IpucuEli.surukle(up, down), IpucuEli.surukle(down, up)])
		Settings.Kind.TURN:
			# Anahtarı bijona / cıvataya götür, sonra parmağı tekerin / motorun çevresinde döndür (dörtte bir yaylarla)
			var center := _turn_center(s)
			var around := _turn_radius(s) * 1.4
			var moves: Array = [IpucuEli.surukle(slot, _target_global(s) + below)]
			for k in 3:
				var a := -PI / 2.0 + k * PI / 2.0
				moves.append(IpucuEli.surukle(center + Vector2(cos(a), sin(a)) * around, center + Vector2(cos(a + PI / 2.0), sin(a + PI / 2.0)) * around))
			return IpucuEli.sira(moves)
		Settings.Kind.SCRUB, Settings.Kind.SPRAY:
			if _stage(s) != -1 and _first_spot(_stage(s)) == -1:
				return {}
			var target := _target_global(s) + below
			return IpucuEli.sira([IpucuEli.surukle(slot, target), IpucuEli.kaydir_yatay(target, unit * 0.4)])
	return {}


# Adımın doğru aleti: seçimde iş emrinin değeri, değilse adımın aleti ("" elle çekme)
func _right_tool(s: Dictionary) -> String:
	if s.has("choice"):
		return Order.choice_tool(s, order)
	return s.get("tool", "")


# Adımın etki ettiği yer (ekranda): far, göçük / çizik bölgesi, lastik ya da ilk bekleyen leke
func _target_global(s: Dictionary) -> Vector2:
	match s.get("target", ""):
		"glass", "light", "shine":
			return vehicle.light_global()
		"dent", "hammer", "paint", "scratch", "polish":
			return vehicle.patch_global()
		"tire", "tire_off", "tire_on":
			return vehicle.wheel_center_global(int(order["wheel"]))
		"jack":
			return vehicle.jack_global()
		"nuts_off", "nuts_on":
			var nut := vehicle.next_nut(s["target"] == "nuts_off")
			return vehicle.nut_global(nut) if nut != -1 else vehicle.wheel_center_global(vehicle.puncture)
		"cap", "fuel":
			return vehicle.cap_global()
		"hood_open", "hood_close":
			return vehicle.hood_global()
		"bolts":
			var bolt := vehicle.next_bolt()
			return vehicle.bolt_global(bolt) if bolt != -1 else vehicle.hood_global()
		"oil":
			return vehicle.oil_global()
		"exhaust_off", "exhaust_on", "exhaust_shine":
			return vehicle.exhaust_center_global()
	var spot := _first_spot(_stage(s))
	return vehicle.spot_global(spot) if spot != -1 else vehicle.body_global(Vector2(0.0, -0.5))


# Sürtülen adımın etki ettiği leke aşaması (çamur 0, köpük 1, ıslak 2)
# Elle çekilen parçanın çekileceği yön: kırık cam öne, eski lastik ve egzoz aracın dışına doğru
func _hand_direction(s: Dictionary) -> Vector2:
	match String(s.get("target", "")):
		"tire_off":
			return Vector2(signf(float(vehicle.wheels[vehicle.puncture]["x"])), 0.15).normalized()
		"exhaust_off":
			return (vehicle.exhaust_center_global() - vehicle.body_global(Vector2(0.0, -0.5))).normalized()
	return Vector2(1.0, 0.1).normalized()


# Elle tutulan parçanın tutma alanı (ekranda): lastik ve kaput büyük, cam küçük
func _hand_reach(s: Dictionary) -> float:
	var reach := Settings.PULL_REACH
	match String(s.get("target", "")):
		"tire_off":
			reach = maxf(reach, float(vehicle.wheels[vehicle.puncture]["r"]) * 1.1)
		"hood_open", "hood_close":
			reach = Settings.HOOD_REACH
	return reach * vehicle.unit_global()


# Elle yapılan adımda parlayan yer
func _hand_hint(s: Dictionary) -> String:
	match String(s.get("target", "")):
		"tire_off":
			return "tire"
		"exhaust_off":
			return "exhaust"
		"cap":
			return "cap"
		"hood_open", "hood_close":
			return "hood"
	return "light"


# Anahtarın döndüğü yerin ortası ve büyüklüğü (ekranda): patlak teker ya da motor
func _turn_center(s: Dictionary) -> Vector2:
	if s.get("target", "") == "bolts":
		return vehicle.hood_global()
	return vehicle.wheel_center_global(vehicle.puncture)


func _turn_radius(s: Dictionary) -> float:
	if s.get("target", "") == "bolts":
		return Settings.HOOD_REACH * vehicle.unit_global()
	return float(vehicle.wheels[vehicle.puncture]["r"]) * vehicle.unit_global()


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
	stars.layout(plan["stars_center"], plan["stars_width"])
	photos.layout(plan["photos"])
	album.layout(screen, area, plan["album_at"], plan["album_radius"])
	if is_instance_valid(customer):
		customer.position = plan["customer_at"]
		customer.scale = Vector2.ONE * customer_size / customer.size
		if bubble.shown:
			bubble.position = _bubble_anchor()
	if is_instance_valid(vehicle) and not _driving:
		vehicle.position = plan["vehicle_at"]
		vehicle.scale = Vector2.ONE * unit / vehicle.unit


# Arıza balonu müşterinin başının üstünde (kuyruğu başa iner); sağa doğru açılır ama uzun araçların arkasını
# (otobüsün ve traktörün camları, vincin kancası) kapatmasın diye yukarıda durur (tablo_testi.gd denetler)
func _bubble_anchor() -> Vector2:
	return plan["customer_at"] + Vector2(-customer_size * 0.2, -customer_size * 1.0)


# --- Dokunma ---

func _input(event: InputEvent) -> void:
	if SahneGecis.gecis_suruyor:
		return
	var touch := event as InputEventScreenTouch
	if touch:
		if back_button.handle_touch(touch):
			return
		if album.shown:
			# Albüm açıkken dokunuşlar albüme gider (kaydırma, oklar, çıkartmalar)
			if touch.pressed and _finger == -1:
				_finger = touch.index
				album.press(touch.position)
			elif not touch.pressed and touch.index == _finger:
				_finger = -1
				album.release(touch.position)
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


# Raftaki alet tutulur; süslemede çıkartma konduysa kornaya dokununca test sürüşü
func _touch_down(index: int, point: Vector2) -> void:
	idle_time = 0.0
	if album.button_contains(point):
		_open_album()
		return
	if state != State.PLAYING or _step_busy:
		var busy_slot := tray.slot_at(point)
		if busy_slot != -1:
			tray.wiggle(busy_slot)
		return
	var s := _current()
	if s["kind"] == Settings.Kind.STICK and horn.active and horn.contains(point):
		_test_drive()
		return
	# Kırık cam, eski lastik, egzoz ve kaput elle tutulur, depo kapağına dokunulur (raf boş)
	if s["kind"] in [Settings.Kind.PULL, Settings.Kind.OPEN] and s.get("tool", "") == "":
		if point.distance_to(_target_global(s)) <= _hand_reach(s):
			if s["target"] == "cap":
				_open_cap()
				return
			_finger = index
			_hand_pull = true
			_pull_start = point
			sounds.play("pop", 1.2)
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
	_attached = false
	_tap_armed = true
	_turn_seeded = false
	_turned = 0.0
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
	if _hand_pull:
		_pull_hand(point)
		return
	tool.move(point)
	if not _can_work():
		return
	match tool.kind:
		Settings.Kind.SCRUB, Settings.Kind.SPRAY:
			_rub(distance)
		Settings.Kind.PUMP:
			_pump(minf(absf(motion.y), Settings.MAX_STEP))
		Settings.Kind.PULL:
			_pull_tool(point)
		Settings.Kind.TURN:
			_turn(point)


# Parmak kalktı: çıkartma aracın üstündeyse yapışır; yoksa alet rafa döner
func _touch_up() -> void:
	if _hand_pull:
		_drop_hand()
		return
	if _can_work() and tool.kind == Settings.Kind.STICK and vehicle.body_contains(tool.tip_global(), 0.03):
		_stick()
		return
	if _can_work() and tool.kind == Settings.Kind.PLACE and _near_socket():
		_place_part()
		return
	_release_tool()


func _release_tool() -> void:
	_finger = -1
	if _hand_pull:
		_drop_hand()
	if _attached and not vehicle.patch.is_empty():
		vehicle.patch["stretch"] = 0.0
	_attached = false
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


# Sünger / hortum / bez lekenin üstünde gezdikçe leke bir sonraki aşamaya geçer (çamur → köpük → ıslak → temiz);
# far, çizik, boya ve cila ayrı (_rub_patch)
func _rub(distance: float) -> void:
	var s := _current()
	var tip := tool.tip_global()
	if tool.kind == Settings.Kind.SPRAY:
		_fx_wait -= distance
		if _fx_wait <= 0.0:
			_fx_wait = unit * 0.08
			if tool.id == "hortum":
				effects.water(tip, unit * 0.5, Vector2(-0.35, 1.0))
			else:
				effects.paint(tip, unit * 0.5, Settings.COLORS[tool.id.trim_prefix("sprey_")][1])
	if s["target"] in ["shine", "scratch", "paint", "polish", "exhaust_shine"]:
		_rub_patch(s, distance, tip)
		return
	var stage := _stage(s)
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


# Far silme, zımpara, boya ve cila: alet yerin yakınında gezdikçe ilerler. Yanlış renkteki sprey boyamaz: müşteri
# başını sallar, gövde parlar (doğrusu aracın rengi)
func _rub_patch(s: Dictionary, distance: float, tip: Vector2) -> void:
	var target: String = s["target"]
	var at := _target_global(s)
	var reach := Settings.PATCH_R * Settings.PATCH_REACH * vehicle.unit_global()
	if target == "shine":
		reach = maxf(reach, vehicle.light_radius() * 2.2 * vehicle.unit_global())
	elif target == "exhaust_shine":
		reach = maxf(reach, 0.22 * vehicle.unit_global())
	if tip.distance_to(at) > reach:
		return
	if s.has("choice") and tool.id != _right_tool(s):
		_wrong("body")
		return
	_working = true
	var gain := distance / (Settings.PATCH_PATH * vehicle.unit_global())
	var done := false
	match target:
		"shine":
			vehicle.light_shine = minf(1.0, vehicle.light_shine + gain)
			done = vehicle.light_shine >= 1.0
			if done:
				vehicle.light_state = "ok"
		"scratch":
			vehicle.patch["scratch"] = maxf(0.0, float(vehicle.patch["scratch"]) - gain)
			done = float(vehicle.patch["scratch"]) <= 0.0
			if randf() < 0.3:
				effects.air(tip, unit * 0.3)
		"paint":
			vehicle.patch["paint"] = minf(1.0, float(vehicle.patch["paint"]) + gain)
			done = float(vehicle.patch["paint"]) >= 1.0
		"polish":
			vehicle.patch["polish"] = minf(1.0, float(vehicle.patch["polish"]) + gain)
			done = float(vehicle.patch["polish"]) >= 1.0
		"exhaust_shine":
			vehicle.exhaust_shine = minf(1.0, vehicle.exhaust_shine + gain)
			done = vehicle.exhaust_shine >= 1.0
			if done:
				vehicle.exhaust_state = ""
	if done:
		sounds.play("temiz", randf_range(0.95, 1.15))
		effects.sparkle(at, unit * 0.7)
		_finish_step()


# Kırık cam / eski lastik parmakla çekilir: parça parmağı izler (biraz), yeterince çekilince çıkar
func _pull_hand(point: Vector2) -> void:
	var target := String(_current()["target"])
	if target in ["hood_open", "hood_close"]:
		_slide_hood(point, target == "hood_open")
		return
	var offset := point - _pull_start
	var limit := Settings.PULL_DIST * vehicle.unit_global()
	var moved := offset.limit_length(limit * 0.6) / vehicle.unit_global()
	match target:
		"tire_off":
			vehicle.tire_offset = moved
		"exhaust_off":
			vehicle.exhaust_offset = moved
		_:
			vehicle.glass_offset = moved
	_working = true
	if offset.length() < limit:
		return
	_hand_pull = false
	_finger = -1
	if target == "tire_off":
		var at := vehicle.wheel_center_global(vehicle.puncture)
		vehicle.remove_tire(offset)
		sounds.play("boing")
		effects.stars(at, unit * 0.5)
	elif target == "exhaust_off":
		var at := vehicle.exhaust_center_global()
		vehicle.remove_exhaust(offset)
		sounds.play("klonk")
		effects.stars(at, unit * 0.4)
	else:
		vehicle.glass_offset = Vector2.ZERO
		vehicle.light_state = "empty"
		sounds.play("cam")
		effects.shards(vehicle.light_global() + offset * 0.5, unit * 0.5)
	_finish_step()


# Bırakılan cam / lastik yerine geri oturur
func _drop_hand() -> void:
	_hand_pull = false
	_finger = -1
	var tween := create_tween().set_parallel()
	tween.tween_property(vehicle, "glass_offset", Vector2.ZERO, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(vehicle, "tire_offset", Vector2.ZERO, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(vehicle, "exhaust_offset", Vector2.ZERO, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Yarım açılan / kapanan kaput geri döner
	var target := String(_current().get("target", ""))
	if target in ["hood_open", "hood_close"] and not vehicle.engine.is_empty():
		var back := 0.0 if target == "hood_open" else 1.0
		tween.tween_method(func(v: float) -> void: vehicle.engine["open"] = v, float(vehicle.engine["open"]), back, 0.25)


# Kaput: parmak yukarı (açarken) ya da aşağı (kapatırken) kaydıkça kaput açılır / kapanır; sonuna gelince oturur.
# Kapanınca duman kesilir
func _slide_hood(point: Vector2, opening: bool) -> void:
	var dy := point.y - _pull_start.y
	var progress := clampf((-dy if opening else dy) / (Settings.OPEN_DIST * vehicle.unit_global()), 0.0, 1.0)
	vehicle.engine["open"] = progress if opening else 1.0 - progress
	_working = true
	if progress < 1.0:
		return
	_hand_pull = false
	_finger = -1
	sounds.play("kaput", 1.0 if opening else 0.85)
	var at := vehicle.hood_global()
	if opening:
		effects.stars(at, unit * 0.4)
	else:
		vehicle.engine["smoke"] = false
		effects.sparkle(at, unit * 0.7)
	_finish_step()


# Depo kapağına dokunuldu: kapak açılır
func _open_cap() -> void:
	sounds.play("kapak")
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void: vehicle.fuel["cap"] = v, 0.0, 1.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	effects.sparkle(vehicle.cap_global(), unit * 0.35)
	_finish_step()


# Yakıt tabancası / yağdanlık (her kare): ucu ağzın yakınındayken kap eğilir, damlalar düşer, gösterge dolar. Depo
# dolunca kapağı kendiliğinden kapanır
func _pour(delta: float) -> void:
	var fuel := String(_current()["target"]) == "fuel"
	var at := _target_global(_current())
	var near := tool.tip_global().distance_to(at) <= Settings.POUR_REACH * vehicle.unit_global()
	tool.twist = -0.35 if near else 0.0
	if not near:
		return
	_working = true
	_moved += 700.0 * delta
	_pour_fx -= delta
	if _pour_fx <= 0.0:
		_pour_fx = 0.12
		effects.paint(at, unit * 0.25, Vehicle.GREEN if fuel else Vehicle.OIL)
	var done := false
	if fuel:
		vehicle.fuel["level"] = minf(1.0, float(vehicle.fuel["level"]) + delta / Settings.POUR_TIME)
		done = float(vehicle.fuel["level"]) >= 1.0
	else:
		vehicle.engine["oil"] = minf(1.0, float(vehicle.engine["oil"]) + delta / Settings.POUR_TIME)
		done = float(vehicle.engine["oil"]) >= 1.0
	if not done:
		return
	sounds.play("temiz", randf_range(0.95, 1.15))
	effects.sparkle(at, unit * 0.5)
	if fuel:
		var tween := create_tween()
		tween.tween_interval(0.3)
		tween.tween_callback(func() -> void: sounds.play("kapak", 0.9))
		tween.tween_method(func(v: float) -> void: vehicle.fuel["cap"] = v, 1.0, 0.0, 0.2)
	_finish_step()


# Vantuz: ucu göçüğe değince yapışır ("plop"), sonra parmak uzaklaştıkça göçük kabarır; yeterince çekilince göçük
# yarı yarıya düzelir, vantuz rafa döner
func _pull_tool(point: Vector2) -> void:
	var at := _target_global(_current())
	var ug := vehicle.unit_global()
	if not _attached:
		if tool.tip_global().distance_to(at) <= Settings.PULL_REACH * ug:
			_attached = true
			_pull_start = point
			sounds.play("plop", 0.9)
		return
	var offset := point - _pull_start
	var stretch := clampf(offset.length() / (Settings.PULL_DIST * ug), 0.0, 1.0)
	vehicle.patch["stretch"] = stretch
	tool.move(at + Vector2(0.0, tool.lift) + offset * 0.25)
	_working = true
	if stretch >= 1.0:
		vehicle.patch["stretch"] = 0.0
		vehicle.patch["dent"] = 0.5
		_attached = false
		sounds.play("plop", 1.15)
		effects.stars(at, unit * 0.4)
		_finish_step()


# Çekiç (her kare): ucu göçüğe her inişinde bir vuruş (kalkıp yeniden inmeli); göçük azalır, astar görünür
func _tap() -> void:
	var at := _target_global(_current())
	var reach := Settings.PATCH_R * Settings.PATCH_REACH * vehicle.unit_global()
	var d := tool.tip_global().distance_to(at)
	if d > reach * 1.15:
		_tap_armed = true
		return
	if d > reach or not _tap_armed:
		return
	_tap_armed = false
	tool.hit()
	var dent := maxf(0.0, float(vehicle.patch["dent"]) - 0.5 / Settings.TAP_HITS)
	if dent < 0.01:
		dent = 0.0
	vehicle.patch["dent"] = dent
	sounds.play("tik", randf_range(0.9, 1.1))
	effects.stars(at, unit * 0.3)
	customer.cheer()
	if dent <= 0.0:
		effects.sparkle(at, unit * 0.6)
		_finish_step()


# Anahtar: ucu tekerin göbeğine gelince sıradaki bijona takılır; sonra parmak tekerin çevresinde döndükçe (hangi
# yöne olursa olsun) bijon döner. Sökerken bijon gevşeyip fırlar, sıkarken yerine oturur; anahtar kendiliğinden
# sıradaki bijona geçer. Hepsi sıkılınca kriko iner.
func _turn(point: Vector2) -> void:
	var s := _current()
	var bolts := String(s["target"]) == "bolts"
	var loosen := String(s["target"]) == "nuts_off"
	var list: Array = vehicle.engine["bolts"] if bolts else vehicle.nuts
	var nut := vehicle.next_bolt() if bolts else vehicle.next_nut(loosen)
	if nut == -1:
		return
	var center := _turn_center(s)
	var r := _turn_radius(s)
	if not _attached:
		if tool.tip_global().distance_to(center) <= r * 0.9:
			_attached = true
			_turn_seeded = false
			sounds.play("bijon", 0.8)
		else:
			return
	var at := vehicle.bolt_global(nut) if bolts else vehicle.nut_global(nut)
	tool.move(at + Vector2(0.0, tool.lift))
	var rel := point - center
	if rel.length() < r * 0.25:
		_turn_seeded = false
		return
	if not _turn_seeded:
		_turn_seeded = true
		_turn_angle = rel.angle()
		return
	var turn := minf(absf(wrapf(rel.angle() - _turn_angle, -PI, PI)), 0.6)
	_turn_angle = rel.angle()
	tool.twist += -turn if loosen else turn
	_working = true
	_turned += turn
	if _turned >= 0.7:
		_turned = 0.0
		sounds.play("circir", randf_range(0.92, 1.08))
	var gain := turn / Settings.TURN_PER_NUT * 0.75
	if loosen:
		vehicle.nuts[nut] = maxf(0.25, vehicle.nuts[nut] - gain)
		if vehicle.nuts[nut] <= 0.25:
			vehicle.fling_nut(nut)
			sounds.play("bijon", 1.15)
			effects.stars(at, unit * 0.25)
			if vehicle.next_nut(true) == -1:
				_finish_step()
	else:
		list[nut] = minf(1.0, float(list[nut]) + gain)
		if float(list[nut]) >= 1.0:
			sounds.play("bijon", 1.3)
			effects.sparkle(at, unit * 0.25)
			if (vehicle.next_bolt() if bolts else vehicle.next_nut(false)) == -1:
				if not bolts:
					_lower_jack()
				_finish_step()


# Bijonlar sıkıldı: kriko iner, araç yere oturup yaylanır, kriko kaybolur
func _lower_jack() -> void:
	sounds.play("kriko", 0.8)
	var tween := create_tween()
	tween.tween_property(vehicle, "lift", 0.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		vehicle.jack_on = false
		vehicle.tire_state = ""
		sounds.play("pop", 0.8))
	tween.tween_property(vehicle, "bounce", 0.03, 0.08)
	tween.tween_property(vehicle, "bounce", 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# Takılacak parçanın yuvası (ekranda) ve aletin ucu ona yakın mı (bırakınca oturur): far yuvası ya da boş teker
func _near_socket() -> bool:
	var s := _current()
	var reach := Settings.PLACE_REACH
	if s.get("target", "") == "tire_on":
		reach = maxf(reach, float(vehicle.wheels[vehicle.puncture]["r"]) * 1.3)
	return tool.tip_global().distance_to(_target_global(s)) <= reach * vehicle.unit_global()


# Far / lastik yuvaya bırakıldı: doğrusuysa oturur, değilse müşteri başını sallar, yuva parlar
func _place_part() -> void:
	var tire := String(_current()["target"]) == "tire_on"
	if tool.id != _right_tool(_current()):
		_wrong("wheel" if tire else "light")
		return
	_finger = -1
	var at := _target_global(_current())
	var slot := tray.items.find(tool.id)
	tool.stick_to(at, tray.show_slot.bind(slot))
	if tire:
		vehicle.put_tire()
	elif String(_current()["target"]) == "exhaust_on":
		vehicle.put_exhaust()
	else:
		vehicle.light_state = "new"
		vehicle.light_shine = 0.0
	sounds.play("otur")
	effects.sparkle(at, unit * 0.5)
	_finish_step()


# Yanlış seçim: ceza yok; müşteri nazikçe başını sallar, ipucu yeri parlar, balon zıplar, alet rafa döner
func _wrong(hint: String) -> void:
	sounds.play("hayir")
	customer.shake_head()
	vehicle.flash(hint)
	bubble.pulse()
	idle_time = 0.0
	_release_tool()


# Pompa basık lastiğin üstünde aşağı yukarı gidip geldikçe lastik şişer; her vuruşta "pış" ve hava. Kriko kolu
# krikonun yanında aşağı yukarı gidip geldikçe araç kalkar
func _pump(dy: float) -> void:
	if String(_current()["target"]) == "jack":
		_jack(dy)
		return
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


func _jack(dy: float) -> void:
	var at := vehicle.jack_global()
	var ug := vehicle.unit_global()
	if tool.tip_global().distance_to(at) > ug * 0.4:
		return
	_working = true
	vehicle.lift = minf(Settings.JACK_LIFT, vehicle.lift + dy / (Settings.JACK_PATH * ug) * Settings.JACK_LIFT)
	_stroke += dy
	if _stroke >= Settings.PUMP_STROKE * ug:
		_stroke = 0.0
		sounds.play("kriko", randf_range(0.95, 1.1))
	if vehicle.lift >= Settings.JACK_LIFT:
		effects.sparkle(at, unit * 0.5)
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
	elif s.has("choice"):
		# Seçim: doğrusu ve çeldiriciler, hiçbiri parlamaz
		tray.set_items(Order.choice_tools(s, order, int(order["choices"])), false)
	elif s.get("tool", "") == "":
		# Elle çekme: raf boş, yer parlar
		vehicle.flash(_hand_hint(s))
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
	# Bir günde aynı hayvan iki kez, art arda iki gün arasında da aynı hayvan art arda gelmez
	var animal: String = Settings.ANIMALS.filter(func(a: String) -> bool: return not a in today_animals and a != _last_animal).pick_random()
	_last_animal = animal
	today_animals.append(animal)
	var last_vehicle: String = order.get("vehicle", "")
	var visit: Array = Order.visit(day_info, served, last_vehicle)
	order = Order.make(visit[0], animal, visit[1], day_info)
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
	_take_photo()
	_give_sticker(String(order["animal"]), String(order["vehicle"]), customer.head_top_global())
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
	stars.set_served(served, Settings.DAY_CUSTOMERS)
	if served >= Settings.DAY_CUSTOMERS:
		_finish_day()
	else:
		_next_customer()


# Aracın fotoğrafı: deklanşör, araç bembeyaz parlar, kopyası küçülerek panoya uçar, sol üste asılır; kaydedilir
func _take_photo() -> void:
	var item := vehicle.to_dict()
	sounds.play("foto")
	var copy := Vehicle.new()
	copy.z_index = 6
	add_child(copy)
	copy.unit = vehicle.unit
	copy.from_dict(item)
	copy.position = vehicle.position
	copy.scale = vehicle.scale
	copy.modulate = Color(3.0, 3.0, 3.0, 0.0)
	var target := photos.slot_position(0) + photos.vehicle_offset()
	var size := Vector2.ONE * photos.vehicle_unit(vehicle.vehicle) / copy.unit
	var tween := copy.create_tween()
	tween.tween_property(copy, "modulate", Color(3.0, 3.0, 3.0, 1.0), 0.08)
	tween.tween_property(copy, "modulate", Color.WHITE, 0.3)
	tween.tween_interval(0.25)
	tween.tween_property(copy, "position", target, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(copy, "scale", size, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		photos.add(item)
		_save_collection()
		effects.sparkle(photos.slot_position(0), unit * 0.35)
		sounds.play("pop", 1.2)
		copy.queue_free())


# Çıkartma kazanıldı: müşterinin başından büyüyerek çıkar, albüm düğmesine uçup küçülür; kaydedilir
func _give_sticker(animal: String, type: String, from: Vector2) -> void:
	album.add(animal, type)
	_save_collection()
	var sticker := Sticker.new()
	sticker.z_index = 25
	add_child(sticker)
	sticker.setup(animal, type, customer_size * 0.45, true)
	sticker.position = from + Vector2(0.0, -customer_size * 0.1)
	sticker.scale = Vector2.ZERO
	var tween := sticker.create_tween()
	tween.tween_interval(0.5)
	tween.tween_callback(sounds.play.bind("cikartma"))
	tween.tween_property(sticker, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.5)
	tween.tween_property(sticker, "position", album.button_center, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(sticker, "scale", Vector2.ONE * 0.3, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(sticker.queue_free)


# --- Gün akışı ---

# Yeni gün: kaydedilir (sonsuzda değil), yıldızlar güncellenir, günün ilk müşterisi gelir
func _start_day(index: int, endless_mode: bool) -> void:
	endless = endless_mode
	day = index
	served = 0
	today_animals.clear()
	day_info = Settings.day_info(day, endless)
	if endless:
		stars.set_current(Settings.DAYS.size())
	else:
		stars.set_current(day)
		_save_progress()
	stars.set_served(0, Settings.DAY_CUSTOMERS)
	_next_customer()


# Üç araç da tamir edildi: gün yıldızı dolar, konfeti; son günden sonra final, yoksa yeni gün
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


# Son gün de bitti: büyük kutlama, sonra ortak final ekranı (gün seç / baştan oyna / sonsuz tamirhane / ana menü)
func _finale() -> void:
	var my_run := run_id
	sounds.play("final")
	effects.finale(customer_size * 0.6)
	stars.celebrate_all()
	await get_tree().create_timer(Settings.FINALE_TIME).timeout
	if my_run != run_id:
		return
	_oyun_bitti(false)


# Geliştirici kısayolu (F9): bugünün kalan araçları tamir edilmiş sayılır, gün biter
func _dev_finish_day() -> void:
	if state == State.TRANSITION or state == State.CELEBRATING:
		return
	run_id += 1
	if _finger != -1:
		_release_tool()
	tray.hide_tray()
	horn.hide_button()
	bubble.hide_bubble()
	_driving = false
	if is_instance_valid(vehicle):
		vehicle.queue_free()
	vehicle = null
	if is_instance_valid(customer):
		customer.queue_free()
	customer = null
	served = Settings.DAY_CUSTOMERS
	stars.set_served(served, Settings.DAY_CUSTOMERS)
	_finish_day()


# --- Kayıt ---

func _load_progress() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	day = clampi(int(config.get_value("ilerleme", "gun", 0)), 0, Settings.DAYS.size() - 1)
	if config.has_section("album"):
		for key in config.get_section_keys("album"):
			if config.get_value("album", key, false):
				album.stickers[key] = true
	var saved = config.get_value("pano", "araclar", [])
	photos.set_items(saved if saved is Array else [])


# Albüm ve pano sonsuz tamirhanede de kaydedilir
func _save_collection() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	for key: String in album.stickers:
		config.set_value("album", key, true)
	config.set_value("pano", "araclar", photos.items)
	GuvenliKayit.save_config(config, SAVE_PATH)


func _save_progress() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("ilerleme", "gun", day)
	GuvenliKayit.save_config(config, SAVE_PATH)


# --- Her kare: çıkartmanın beklemesi, müşterinin bakışı, tekerlerin dönüşü, döngü sesi, ipucu ---

func _process(delta: float) -> void:
	# Çekiç parmağı biraz geriden izler: vuruş her karede aletin ucuna göre denetlenir
	if _can_work() and tool.kind == Settings.Kind.TAP:
		_tap()
	if _can_work() and tool.kind == Settings.Kind.POUR:
		_pour(delta)
	# Dumanlı motor: kaput kapanana dek yumuşak gri duman yükselir
	if is_instance_valid(vehicle) and bool(vehicle.engine.get("smoke", false)) and not _driving:
		_smoke_wait -= delta
		if _smoke_wait <= 0.0:
			# Kaput açıkken seyrek ve bölmenin üstünden (cıvatalar görünsün)
			var open := float(vehicle.engine["open"]) > 0.5
			_smoke_wait = 1.5 if open else 0.8
			effects.smoke(vehicle.hood_global() + Vector2(0.0, -unit * (0.12 if open else 0.0)), unit * 0.6)
	if _can_work() and tool.kind in [Settings.Kind.STICK, Settings.Kind.PLACE]:
		var over := vehicle.body_contains(tool.tip_global(), 0.03) if tool.kind == Settings.Kind.STICK else _near_socket()
		if over:
			_hold_time += delta
			if _hold_time >= Settings.PLACE_HOLD:
				if tool.kind == Settings.Kind.STICK:
					_stick()
				else:
					_place_part()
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
	if _working and tool.active and tool.kind != Settings.Kind.PULL:
		loop = Settings.tool_info(tool.id).get("loop", "")
		level = clampf(_moved / maxf(delta, 0.001) / 900.0, 0.0, 1.0)
	_moved = 0.0
	_working = false
	sounds.set_loop(loop if level > 0.0 else "", level, delta)
	# Uzun süre dokunulmazsa: sırası gelen alet kıpırdar, balon parlar, korna öter
	if state == State.PLAYING and _finger == -1 and not _step_busy and not album.shown:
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
	var s := _current()
	if s["kind"] == Settings.Kind.PULL and s.get("tool", "") == "":
		vehicle.flash(_hand_hint(s))
	else:
		tray.wiggle(maxi(0, tray.items.find(_right_tool(s))))
	bubble.pulse()
	customer.hop()
