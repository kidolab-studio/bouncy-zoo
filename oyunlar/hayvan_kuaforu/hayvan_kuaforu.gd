extends Control
# Hayvan Kuaförü (SalonGame): 4-8 yaş, yatay ekran, hiç yazı yok, premium oyun (plan: kök ROADMAP.md 12. bölüm).
# Kapı zili çalar, hayvan soldaki kapıdan zıplayarak gelir, ortadaki kuaför koltuğuna oturur, önlüğü takılır. Başının
# solundaki balonda istediği görünümün resmi (kafası ve hedef saçı) ve hizmetlerin simgeleri durur. Çocuk önce koltuğun
# pedalına basarak koltuğu kaldırır, sonra hizmetleri adım adım yapar: sağdaki rafta yalnızca o adımın aleti durur
# (parlar), çocuk onu tutup saça sürükler.
#   Yıkama: şampuanı tozlu lekelerin üstünde gezdir (köpürür) → duşla durula → havluyla kurula.
#   Düğümlü saç: tarağı düğümlerin üstünde gezdir (düğümler tek tek çözülür).
#   Kesim: saçta kesik çizgi çıkar; makası çizginin dışındaki saçın üstünden geçir, her tutam çizgiden kesilir ve
#   kesilen parça yere düşer (makas çizginin altını kesmez).
#   Fön: duşla saçı ıslat (tutamlar sarkar) → fönü saçın üstünde gezdir (tutamlar kurur ve kabarır).
#   Bukle: dibinde işaret olan tutamlara maşayı tut (gösterge dolunca tutam kıvrılır); desen balonda da görünür.
#   İşaretsiz tutama tutunca müşteri nazikçe başını sallar, işaretler parlar.
# Seçimli hizmetlerde rafta doğrusu ve 1-2 çeldirici durur (hiçbiri parlamaz); çocuk balondaki resme bakıp seçer.
# Yanlış seçimde ceza yok: müşteri gülümseyerek başını sallar, balon zıplar, alet rafa döner.
#   Boya: balondaki renkteki fırçayı tutamların üstünde gezdir (tutamlar o renge döner) → duşla durula → havluyla kurula.
#   Toka: balondaki şekildeki tokayı başın tepesine bırak (saç topuz olur).
#   Tırnak: müşteri patisini uzatır; balondaki renkteki ojeyi her tırnağa değdir.
# Sonra serbest süsleme: rafta aksesuarlar, çocuk istediğini başa bırakır; ilk aksesuardan sonra el aynası parlar.
# Aynaya dokununca müşteri aynaya bakar, sevinip dans eder, önlüğü çıkar, sağa doğru zıplayarak gider; sıradaki gelir.
# Skor, süre, can, para yok. Her gün üç müşteri sırayla gelir (ayarlar.gd DAYS: hizmetler, seçenek / düğüm / tırnak
# sayıları, bukle desenleri; üstte gün yıldızları ve günün müşteri noktaları). 12. günden sonra büyük kutlama ve ortak
# final ekranı (OyunBitti; sonsuz kuaför: rastgele hayvanlar ve hizmetler). Gün user://hayvan_kuaforu.cfg'ye kaydedilir.
# Aynaya bakınca müşterinin fotoğrafı çekilir (deklanşör, kopyası aynanın sağındaki fotoğraf duvarına uçar; duvar.gd) ve
# başından bir çıkartma sağ üstteki albüm düğmesine uçar (hayvan x saçın son rengi; album.gd). Albüm ve duvar kaydedilir.
#
# Ayarlar ayarlar.gd'de. Dokunmayı bu script okur: aynı anda tek parmak alet tutar (ikinci parmak yok sayılır), geri
# düğmesine düşen dokunuş düğmeye gider. Aletin etkisi aletin ucunda (alet.gd tip_global) hesaplanır; saçla ilgili
# sorgular kafa tuvalinde (customer.to_hair).

const Customer := preload("res://oyunlar/hayvan_kuaforu/musteri.gd")
const Hair := preload("res://oyunlar/hayvan_kuaforu/sac.gd")
const Tool := preload("res://oyunlar/hayvan_kuaforu/alet.gd")
const Shelf := preload("res://oyunlar/hayvan_kuaforu/raf.gd")
const Background := preload("res://oyunlar/hayvan_kuaforu/arka_plan.gd")
const Chair := preload("res://oyunlar/hayvan_kuaforu/koltuk.gd")
const MirrorButton := preload("res://oyunlar/hayvan_kuaforu/ayna_dugmesi.gd")
const Bubble := preload("res://oyunlar/hayvan_kuaforu/istek_balonu.gd")
const Effects := preload("res://oyunlar/hayvan_kuaforu/efektler.gd")
const Sounds := preload("res://oyunlar/hayvan_kuaforu/sesler.gd")
const Settings := preload("res://oyunlar/hayvan_kuaforu/ayarlar.gd")
const Order := preload("res://oyunlar/hayvan_kuaforu/randevu.gd")
const Stars := preload("res://oyunlar/hayvan_kuaforu/yildizlar.gd")
const Wall := preload("res://oyunlar/hayvan_kuaforu/duvar.gd")
const Album := preload("res://oyunlar/hayvan_kuaforu/album.gd")
const Sticker := preload("res://oyunlar/hayvan_kuaforu/cikartma.gd")
const Portrait := preload("res://oyunlar/hayvan_kuaforu/portre.gd")
const SAVE_PATH := "user://hayvan_kuaforu.cfg"
const TEX_CHARACTER: Texture2D = preload("res://oyunlar/hayvan_kuaforu/gorseller/kart_kuafor.svg")
const HoldButton := preload("res://ortak/basili_geri_dugmesi.gd")

enum State { TRANSITION, PLAYING, CELEBRATING }

@export_enum("dikey", "yatay") var ekran_yonu: String = "yatay"

@onready var background: Background = $Background
@onready var chair: Chair = $Chair
@onready var customer_layer: Node2D = $Customer
@onready var mirror: MirrorButton = $Mirror
@onready var bubble: Bubble = $Bubble
@onready var effects: Effects = $Effects
@onready var tray: Shelf = $Tray
@onready var tool: Tool = $Tool
@onready var back_button: HoldButton = $BackButton
@onready var sounds: Sounds = $Sounds
@onready var stars: Stars = $Stars
@onready var wall: Wall = $Wall
@onready var album: Album = $Album

var state: State = State.TRANSITION
var day: int = 0                       # gün (bölüm), 0'dan
var endless: bool = false              # sonsuz kuaför (oyun bittikten sonra)
var day_info: Dictionary = {}          # günün bilgisi (ayarlar.gd day_info)
var served: int = 0                    # bugün giden müşteri
var today_animals: Array[String] = []  # bugün gelen hayvanlar (bir günde aynı hayvan iki kez gelmez)
## Şu anki randevu (randevu.gd)
var order: Dictionary = {}
var steps: Array = []                  # randevunun adımları (randevu.gd steps)
var step: int = 0
var customer: Customer
var plan: Dictionary = {}              # yerleşim (ayarlar.gd layout)
var customer_size: float = 380.0
var idle_time: float = 0.0
var run_id: int = 0                    # müşteri değişince eski beklemeler devam etmesin

var _finger: int = -1
var _last_point: Vector2
var _moved: float = 0.0                # son karede parmağın aldığı yol (döngü sesi için)
var _working: bool = false             # alet bu karede saça etki etti (döngü sesi için)
var _step_busy: bool = false           # adım değişiyor: kısa süre etki sayılmaz
var _hold_time: float = 0.0            # aksesuar başın üstünde bekliyor
var _fx_wait: float = 0.0              # su efektinin aralığı
var _seated: bool = false              # müşteri koltukta (koltuk kalkınca onunla kalkar)
var _pedal: int = 0                    # pedala basma sayısı
var _last_animal: String = ""          # son gelen hayvan (günler arasında da art arda gelmez)
var _wrong_hold: float = 0.0           # maşa işaretsiz tutamda bekliyor


func _ready() -> void:
	for problem in Settings.problems():
		push_error("Hayvan Kuaförü ayarları: " + problem)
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
	IpucuEli.ekle(self, "hayvan_kuaforu", _ipucu)
	OyunBitti.kisayol(self, _dev_finish_day)
	if OyunBitti.tamamlandi_mi("hayvan_kuaforu"):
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


# Albümde dolu çıkartmaya dokunuldu: hayvanın sesi ve kıkırdama
func _on_sticker_tapped(animal: String) -> void:
	sounds.set_voice(Settings.animal(animal))
	sounds.play("ses", randf_range(0.98, 1.06))
	sounds.play("kikir", randf_range(1.0, 1.1))
	if is_instance_valid(customer):
		sounds.set_voice(customer.data)


func _current() -> Dictionary:
	return steps[step] if step < steps.size() else {}


# Son gün bitti (ya da tamamlanmış oyun yeniden açıldı): ortak final ekranı
func _oyun_bitti(kisa: bool) -> void:
	OyunBitti.goster(self, {
		"ad": "hayvan_kuaforu", "karakter": TEX_CHARACTER, "bolum_sayisi": Settings.DAYS.size(), "kisa": kisa,
		"bolum_baslat": func(i: int) -> void: _start_day(i, false),
		"bastan": func() -> void: _start_day(0, false),
		"sonsuz": func() -> void: _start_day(0, true),
	})


# Başlangıç ipucu eli: koltukta pedala dokun; sonra sırası gelen aleti raftan saça sürükle (aletin ucu parmağın
# üstünde durduğu için el hedefin biraz altına iner) ve ileri geri gezdir; süslemede bir aksesuarı başa, aksesuar
# konduysa aynaya dokun.
func _ipucu() -> Dictionary:
	if state != State.PLAYING or _step_busy or _finger != -1 or customer == null or album.shown:
		return {}
	var s := _current()
	var below := Vector2(0.0, Tool.lift_for(customer_size))
	var slot := tray.slot_position(maxi(0, _right_slot(s)))
	match String(s.get("target", "")):
		"chair":
			return IpucuEli.dokun(chair.pedal_global())
		"style":
			if mirror.active:
				return IpucuEli.dokun(mirror.global_position)
			return IpucuEli.surukle(tray.slot_position(0), customer.head_top_global() + below * 0.6)
	var at := _target_global(s)
	if at == Vector2.INF:
		return {}
	if s["kind"] in [Settings.Kind.PLACE, Settings.Kind.DAB, Settings.Kind.HOLD]:
		return IpucuEli.surukle(slot, at + below)
	return IpucuEli.sira([IpucuEli.surukle(slot, at + below), IpucuEli.kaydir_yatay(at + below, customer_size * 0.22)])


# Adımın etki edeceği ilk yer (ekranda): bekleyen leke, düğüm ya da kesik çizginin dışındaki saç; yoksa INF
func _target_global(s: Dictionary) -> Vector2:
	var hair := customer.hair
	match String(s.get("target", "")):
		"dirt", "foam", "wet":
			var spot := hair.first_spot(_stage(s))
			return customer.from_hair(hair.spot_position(spot)) if spot != -1 else Vector2.INF
		"knots":
			var knot := hair.first_knot()
			return customer.from_hair(hair.knot_position(knot)) if knot != -1 else Vector2.INF
		"cut":
			var strand := hair.first_long()
			return customer.from_hair(hair.long_part_center(strand)) if strand != -1 else Vector2.INF
		"soak":
			var dry := hair.first_dry()
			return customer.from_hair(hair.damp_position(dry)) if dry != -1 else Vector2.INF
		"dry":
			var damp := hair.first_damp()
			return customer.from_hair(hair.damp_position(damp)) if damp != -1 else Vector2.INF
		"curls":
			var curl := hair.first_curl_target()
			return customer.from_hair(hair.curl_position(curl)) if curl != -1 else Vector2.INF
		"dye":
			var undyed := hair.first_undyed()
			return customer.from_hair(hair.dye_position(undyed)) if undyed != -1 else Vector2.INF
		"clip":
			return customer.from_hair(hair.clip_position()) if hair.clip == "" else Vector2.INF
		"nails":
			var nail := customer.first_unpainted()
			return customer.nail_global(nail) if nail != -1 else Vector2.INF
	return Vector2.INF


# Seçim adımında raftaki doğru aletin yuvası (seçim değilse 0; raf hazır değilse -1)
func _right_slot(s: Dictionary) -> int:
	if not s.has("choice"):
		return 0
	return tray.items.find(Order.choice_tool(s, order))


# Tutulan alet seçim adımının doğrusu mu (seçim olmayan adımda hep doğru)
func _choice_ok() -> bool:
	var s := _current()
	return not s.has("choice") or tool.id == Order.choice_tool(s, order)


# Yanlış seçim: ceza yok; müşteri gülümseyerek başını sallar, balon zıplar, alet rafa döner
func _wrong() -> void:
	customer.shake_head()
	bubble.pulse()
	sounds.play("hayir")
	_release_tool()


# Yıkamanın etki ettiği leke aşaması (toz 0, köpük 1, ıslak 2)
func _stage(s: Dictionary) -> int:
	return {"dirt": 0, "foam": 1, "wet": 2}.get(s.get("target", ""), -1)


# --- Yerleşim ---

# Yerleşim ayarlar.gd layout()'tan; arka plan ve zemin ekranın tamamını kaplar
func _layout() -> void:
	var screen := get_viewport_rect().size
	var area := EkranYardimcisi.tasarim_alani()
	var back := Rect2(back_button.position, back_button.size)
	plan = Settings.layout(screen, area, EkranYardimcisi.kenar_payi(SIDE_RIGHT, 40.0), back)
	customer_size = plan["customer"]
	background.layout(screen, plan["floor_y"], area, plan["chair_x"], back.end.y)
	chair.layout(Vector2(plan["chair_x"], plan["floor_y"]), customer_size, plan["seat_y"], plan["chair_lift"])
	mirror.position = plan["mirror"]
	mirror.radius = plan["mirror_radius"]
	tray.layout(plan["tray_center"], plan["tray_radius"], plan["tray_height"])
	stars.layout(plan["stars_center"], plan["stars_width"])
	wall.layout(plan["wall"])
	album.layout(screen, area, plan["album_at"], plan["album_radius"])
	if is_instance_valid(customer) and _seated:
		customer.position = chair.seat_global()
		if bubble.shown:
			bubble.position = _bubble_anchor()


# İstek balonu müşterinin başının solunda (uzun saçın ucunun dışında)
func _bubble_anchor() -> Vector2:
	return customer.head_global() + Vector2(-customer_size * 0.62, -customer_size * 0.02)


# Kapının önü (müşteri buradan girer) ve çıkış (ekranın sağ dışı)
func _door_point() -> Vector2:
	return Vector2(background.door_center_x(), plan["floor_y"])


func _ground() -> float:
	return plan["floor_y"] - chair.seat_global().y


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


# Raftaki alet tutulur; koltuk adımında pedala, süslemede (aksesuar konduysa) aynaya dokunulur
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
	if s["target"] == "chair":
		if chair.pedal_contains(point):
			_press_pedal()
		return
	if s["kind"] == Settings.Kind.STICK and mirror.active and mirror.contains(point):
		_look_in_mirror()
		return
	var slot := tray.slot_at(point)
	if slot == -1:
		return
	if not tray.usable(slot):
		tray.wiggle(slot)
		return
	if s["kind"] == Settings.Kind.STICK and customer.hair.accessories.size() >= Settings.MAX_ACCESSORIES:
		tray.wiggle(slot)
		return
	_finger = index
	_last_point = point
	_hold_time = 0.0
	tool.set_tool(tray.items[slot], customer_size)
	tool.begin(point, tray.slot_position(slot), tray.icon_width())
	tray.empty_slot = slot
	sounds.play("pop", randf_range(0.95, 1.1))


func _touch_move(point: Vector2) -> void:
	var distance := minf((point - _last_point).length(), Settings.MAX_STEP)
	_last_point = point
	idle_time = 0.0
	_moved += distance
	tool.move(point)
	if not _can_work():
		return
	match tool.kind:
		Settings.Kind.SCRUB, Settings.Kind.SPRAY:
			_rub(distance)
		Settings.Kind.COMB:
			_comb(distance)
		Settings.Kind.CUT:
			_cut()
		Settings.Kind.DAB:
			_dab()
		Settings.Kind.BLOW:
			_blow(distance)


# Parmak kalktı: aksesuar başın üstündeyse yapışır, toka tepedeyse takılır; yoksa alet rafa döner
func _touch_up() -> void:
	if _can_work() and tool.kind == Settings.Kind.STICK and _over_head():
		_stick()
		return
	if _can_work() and tool.kind == Settings.Kind.PLACE and _over_clip():
		_place_clip()
		return
	_release_tool()


func _release_tool() -> void:
	_finger = -1
	_wrong_hold = 0.0
	if is_instance_valid(customer):
		customer.hair.hold_strand = -1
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
	return state == State.PLAYING and not _step_busy and _finger != -1 and tool.active and customer != null


func _over_head() -> bool:
	return customer.hair.on_head(customer.to_hair(tool.tip_global()))


func _over_clip() -> bool:
	return customer.hair.clip_near(customer.to_hair(tool.tip_global()))


# Şampuan / duş / havlu lekenin üstünde gezdikçe leke bir sonraki aşamaya geçer (toz → köpük → ıslak → temiz)
func _rub(distance: float) -> void:
	var s := _current()
	if s["target"] == "dye":
		_dye(distance)
		return
	var tip := tool.tip_global()
	var hair := customer.hair
	if tool.kind == Settings.Kind.SPRAY:
		_fx_wait -= distance
		if _fx_wait <= 0.0:
			_fx_wait = customer_size * 0.06
			effects.water(tip, customer_size * 0.35, Vector2(-0.4, 1.0))
	if s["target"] == "soak":
		_soak(distance)
		return
	var stage := _stage(s)
	var index := hair.spot_near(customer.to_hair(tip), stage)
	if index == -1:
		return
	_working = true
	var spot: Dictionary = hair.spots[index]
	spot["p"] = minf(stage + 1.0, float(spot["p"]) + distance / customer.hair_scale() / Settings.SPOT_PATH)
	if tool.id == "sampuan" and randf() < 0.3:
		effects.bubbles(tip, customer_size * 0.35)
	if float(spot["p"]) < stage + 1.0:
		return
	sounds.play("temiz", randf_range(0.95, 1.15))
	effects.sparkle(customer.from_hair(hair.spot_position(index)), customer_size * 0.3)
	if hair.first_spot(stage) == -1:
		_finish_step()


# Boya fırçası tutamların üstünde gezdikçe tutamlar boyanın rengine döner; hepsi boyanınca saç o renk olur ve
# boya köpüğü kalır (sonra duş). Yanlış renk saça değince geri çevrilir.
func _dye(distance: float) -> void:
	var hair := customer.hair
	var tip := tool.tip_global()
	var point := customer.to_hair(tip)
	if not hair.on_hair(point):
		return
	if not _choice_ok():
		_wrong()
		return
	if hair.dye_at(point, distance / customer.hair_scale() / Settings.DYE_PATH) == 0:
		return
	_working = true
	if randf() < 0.25:
		effects.sparkle(tip, customer_size * 0.12)
	if hair.first_undyed() != -1:
		return
	hair.finish_dye()
	sounds.play("temiz", 1.1)
	effects.stars(customer.head_top_global(), customer_size * 0.35)
	_finish_step()


# Duş tutamların üstünde gezdikçe tutamlar ıslanıp sarkar; hepsi ıslanınca sıra föne gelir
func _soak(distance: float) -> void:
	var hair := customer.hair
	if hair.soak_at(customer.to_hair(tool.tip_global()), distance / customer.hair_scale() / Settings.SOAK_PATH) == 0:
		return
	_working = true
	if hair.first_dry() != -1:
		return
	sounds.play("temiz", 0.95)
	_finish_step()


# Fön ıslak tutamların üstünde gezdikçe tutamlar kurur ve kabarır; ağzından hava çıkar
func _blow(distance: float) -> void:
	var hair := customer.hair
	var tip := tool.tip_global()
	_fx_wait -= distance
	if _fx_wait <= 0.0:
		_fx_wait = customer_size * 0.08
		effects.air(tip, customer_size * 0.4)
	if hair.dry_at(customer.to_hair(tip), distance / customer.hair_scale() / Settings.DRY_PATH) == 0:
		return
	_working = true
	if hair.first_damp() != -1:
		return
	sounds.play("temiz", 1.15)
	effects.stars(customer.head_top_global(), customer_size * 0.35)
	_finish_step()


# Maşa tutamın üstünde tutuldukça gösterge dolar; dolunca tutam kıvrılır. İşaretsiz tutamda biraz durunca nazik "hayır"
func _hold_curl(delta: float) -> void:
	var hair := customer.hair
	var index := hair.curl_near(customer.to_hair(tool.tip_global()))
	if index != -1 and not index in hair.curl_marks:
		hair.hold_strand = -1
		_wrong_hold += delta
		if _wrong_hold >= 0.35:
			hair.flash()
			_wrong()
		return
	_wrong_hold = 0.0
	if index != hair.hold_strand:
		hair.hold_strand = index
		hair.hold_progress = 0.0
	if index == -1:
		return
	hair.hold_progress += delta / Settings.CURL_HOLD
	if hair.hold_progress < 1.0:
		return
	hair.hold_strand = -1
	hair.set_curl(index)
	sounds.play("fis", randf_range(0.95, 1.1))
	effects.sparkle(customer.from_hair(hair.curl_position(index)), customer_size * 0.25)
	if hair.first_curl_target() != -1:
		return
	sounds.play("kikir")
	_finish_step()


# Oje tırnağa değince tırnak boyanır (pıt); yanlış renk patiye değince geri çevrilir
func _dab() -> void:
	var tip := tool.tip_global()
	var index := customer.nail_near(tip, Settings.NAIL_REACH * customer_size)
	if index == -1 and not customer.on_paw(tip):
		return
	if not _choice_ok():
		_wrong()
		return
	if index == -1:
		return
	customer.paint_nail(index, Settings.NAIL_COLORS[order["nail"]])
	sounds.play("pop", 1.0 + 0.08 * index)
	effects.sparkle(customer.nail_global(index), customer_size * 0.15)
	if customer.first_unpainted() != -1:
		return
	sounds.play("kikir")
	_finish_step()


# Toka başın tepesine bırakıldı: doğruysa saç topuz olur, toka üstüne takılır
func _place_clip() -> void:
	if not _choice_ok():
		_wrong()
		return
	var tip := tool.tip_global()
	_finger = -1
	customer.hair.put_clip(tool.id.trim_prefix("toka_"))
	sounds.play("yapis", randf_range(0.95, 1.1))
	effects.sparkle(customer.from_hair(customer.hair.clip_position()), customer_size * 0.35)
	tool.stick_to(tip, tray.show_slot.bind(tray.items.find(tool.id)))
	_finish_step()


# Tarak düğümün üstünde gezdikçe düğüm küçülür; çözülünce "fiyuv" ve ışıltı
func _comb(distance: float) -> void:
	var hair := customer.hair
	var index := hair.knot_near(customer.to_hair(tool.tip_global()))
	if index == -1:
		return
	_working = true
	var strand: Dictionary = hair.strands[index]
	strand["knot"] = maxf(0.0, float(strand["knot"]) - distance / customer.hair_scale() / Settings.KNOT_PATH)
	if float(strand["knot"]) > 0.0:
		return
	var at := customer.from_hair(hair.knot_position(index))
	sounds.play("cozuldu", randf_range(0.95, 1.1))
	effects.sparkle(at, customer_size * 0.35)
	customer.hop()
	if hair.first_knot() == -1:
		_finish_step()


# Makas kesik çizginin dışındaki saçın üstünden geçince tutam çizgiden kesilir, uç parçası yere düşer
func _cut() -> void:
	var hair := customer.hair
	var pieces := hair.cut_at(customer.to_hair(tool.tip_global()))
	if pieces.is_empty():
		return
	var color: Color = Settings.HAIR_COLORS[hair.color][1]
	var width := Hair.WIDTH * 0.6 * customer.hair_scale()
	for piece in pieces:
		var points := PackedVector2Array()
		for p in piece:
			points.append(customer.from_hair(p))
		effects.hair_piece(points, width, color, plan["floor_y"] + customer_size * 0.05)
	sounds.play("makas", randf_range(0.95, 1.1))
	tool.hit()
	if randf() < 0.4:
		sounds.play("kikir", randf_range(1.0, 1.15))
	if hair.cut_done():
		_finish_step()


# Koltuğun pedalı: her basışta koltuk biraz kalkar; PEDAL_TAPS basışta yukarıdadır
func _press_pedal() -> void:
	_pedal += 1
	chair.press()
	sounds.play("pedal", randf_range(0.95, 1.1))
	var tween := create_tween()
	tween.tween_property(chair, "lift", minf(1.0, _pedal / float(Settings.PEDAL_TAPS)), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	customer.hop()
	if _pedal >= Settings.PEDAL_TAPS:
		_finish_step()


# Aksesuar başa kondu; ilk aksesuarda ayna parlar
func _stick() -> void:
	var tip := tool.tip_global()
	_finger = -1
	customer.hair.add_accessory(tool.id, customer.to_hair(tip))
	sounds.play("yapis", randf_range(0.9, 1.15))
	effects.sparkle(tip, customer_size * 0.3)
	if randf() < 0.5:
		customer.cheer()
	var slot := tray.items.find(tool.id)
	tool.stick_to(tip, tray.show_slot.bind(slot))
	if not mirror.active:
		mirror.active = true
		mirror.shine()


# --- Adım ve müşteri akışı ---

# Adımın aleti rafa gelir; koltukta pedal parlar; kesimde saçta kesik çizgi çıkar; süslemede aksesuarlar ve ayna
func _start_step() -> void:
	idle_time = 0.0
	_step_busy = false
	var s := _current()
	match String(s["target"]):
		"chair":
			_pedal = 0
			chair.active = true
		"style":
			tray.set_items(Settings.ACCESSORY_ORDER, true)
			mirror.show_button()
		_:
			match String(s["target"]):
				"cut":
					customer.hair.guide = float(Settings.LENGTHS[order["length"]]) * customer.hair.radius
					customer.hair.flash()
				"dye":
					customer.hair.dye_color = order["dye"]
				"curls":
					customer.hair.curl_marks = order["curls"].duplicate()
					customer.hair.flash()
				"nails":
					customer.show_paw(order["nails"])
					sounds.play("pop", 1.2)
			if s.has("choice"):
				tray.set_items(Order.choice_tools(s, order, order["choices"]), false)
			else:
				var ids: Array[String] = [s["tool"]]
				tray.set_items(ids, true)
	state = State.PLAYING


# Adım bitti: alet rafa döner, müşteri sevinir; hizmet bittiyse balonda tik; kısa ara, sıradaki adım
func _finish_step() -> void:
	var finished: Dictionary = _current()
	step += 1
	if _finger != -1:
		_release_tool()
	var my_run := run_id
	_step_busy = true
	sounds.play("adim")
	customer.cheer()
	tray.hide_tray()
	match String(finished["target"]):
		"chair":
			chair.active = false
		"cut":
			customer.hair.guide = 0.0
		"curls":
			customer.hair.curl_marks.clear()
	var service: String = finished.get("service", "")
	if service != "" and _current().get("service", "") != service:
		bubble.set_done(order["services"].find(service) + 1)
		sounds.play("tamam")
		effects.stars(customer.head_top_global(), customer_size * 0.4)
	await get_tree().create_timer(0.7).timeout
	if my_run != run_id:
		return
	_start_step()


# Yeni müşteri: kapı zili, hayvan kapıdan zıplayarak koltuğa gelir (koltuk aşağıda), önlüğü takılır, balon açılır.
# services boşsa hizmetler günün tablosundan (sonsuzda rastgele; testler belirli hizmetlerle çağırır)
func _next_customer(services: Array = []) -> void:
	run_id += 1
	var my_run := run_id
	state = State.TRANSITION
	if _finger != -1:
		_release_tool()
	tray.hide_tray()
	mirror.hide_button()
	bubble.hide_bubble()
	if is_instance_valid(customer):
		customer.queue_free()
	# Bir günde aynı hayvan iki kez, art arda iki gün arasında da aynı hayvan art arda gelmez
	var free := Settings.ANIMALS.filter(func(a: String) -> bool: return not a in today_animals and a != _last_animal)
	if free.is_empty():
		free = Settings.ANIMALS.filter(func(a: String) -> bool: return a != _last_animal)
	var animal: String = free.pick_random()
	_last_animal = animal
	today_animals.append(animal)
	order = Order.make(animal, services if not services.is_empty() else Order.visit(day_info, served), day_info)
	steps = Order.steps(order)
	step = 0
	chair.lift = 0.0
	chair.active = false
	customer = Customer.new()
	customer_layer.add_child(customer)
	customer.setup(Settings.animal(animal), customer_size, Order.start_hair(order))
	customer.position = chair.seat_global()
	_seated = true
	sounds.set_voice(Settings.animal(animal))
	sounds.play("zil")
	customer.walk_in(_door_point(), Settings.WALK_IN_TIME, _ground())
	await get_tree().create_timer(Settings.WALK_IN_TIME + 0.1).timeout
	if my_run != run_id:
		return
	customer.put_cape(true)
	sounds.play("pop")
	await get_tree().create_timer(0.35).timeout
	if my_run != run_id:
		return
	bubble.show_order(order, _bubble_anchor(), customer_size * 0.5)
	customer.hop()
	sounds.play("ses", randf_range(0.98, 1.06))
	await get_tree().create_timer(0.5).timeout
	if my_run != run_id:
		return
	_start_step()


# Ayna: müşteri aynaya bakar, sevinip dans eder; önlüğü çıkar, koltuktan iner, sağa doğru zıplayarak gider; koltuk
# iner, sıradaki müşteri gelir
func _look_in_mirror() -> void:
	var my_run := run_id
	state = State.CELEBRATING
	mirror.shine()
	sounds.play("ayna")
	tray.hide_tray()
	bubble.hide_bubble()
	customer.set_happy()
	customer.dance(0.0, 3)
	sounds.play("ses", randf_range(0.98, 1.06))
	sounds.play("tamam")
	effects.hearts(customer.head_top_global(), customer_size)
	effects.stars(customer.head_global(), customer_size * 0.6)
	_take_photo()
	_give_sticker(String(order["animal"]), customer.hair.color, customer.head_top_global())
	await get_tree().create_timer(Settings.CELEBRATION_TIME).timeout
	if my_run != run_id:
		return
	mirror.hide_button()
	customer.put_cape(false)
	sounds.play("pop", 1.1)
	await get_tree().create_timer(0.35).timeout
	if my_run != run_id:
		return
	_seated = false
	var exit := Vector2(get_viewport_rect().size.x + customer_size * 0.6, plan["floor_y"])
	customer.walk_out(exit, Settings.WALK_OUT_TIME, _ground(), func() -> void: pass)
	customer = null
	create_tween().tween_property(chair, "lift", 0.0, 0.5).set_delay(0.3)
	await get_tree().create_timer(Settings.WALK_OUT_TIME + 0.2).timeout
	if my_run != run_id:
		return
	served += 1
	stars.set_served(served, Settings.DAY_CUSTOMERS)
	if served >= Settings.DAY_CUSTOMERS:
		_finish_day()
	else:
		_next_customer()


# Müşterinin fotoğrafı: deklanşör, portresi bembeyaz parlar, küçülerek duvara uçar, en üste asılır; kaydedilir
func _take_photo() -> void:
	var item := customer.hair.to_dict()
	sounds.play("foto")
	var copy := Portrait.new()
	copy.z_index = 6
	add_child(copy)
	copy.setup(item)
	copy.position = customer.head_global()
	copy.set_radius(Portrait.REACH * customer.hair_scale())
	copy.modulate = Color(3.0, 3.0, 3.0, 0.0)
	var size := copy.scale * wall.portrait_radius() / (Portrait.REACH * customer.hair_scale())
	var tween := copy.create_tween()
	tween.tween_property(copy, "modulate", Color(3.0, 3.0, 3.0, 1.0), 0.08)
	tween.tween_property(copy, "modulate", Color.WHITE, 0.3)
	tween.tween_interval(0.25)
	tween.tween_property(copy, "position", wall.slot_position(0), 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(copy, "scale", size, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		wall.add(item)
		_save_collection()
		effects.sparkle(wall.slot_position(0), customer_size * 0.25)
		sounds.play("pop", 1.2)
		copy.queue_free())


# Çıkartma kazanıldı: müşterinin başından büyüyerek çıkar, albüm düğmesine uçup küçülür; kaydedilir
func _give_sticker(animal: String, color: String, from: Vector2) -> void:
	album.add(animal, color)
	_save_collection()
	var sticker := Sticker.new()
	sticker.z_index = 25
	add_child(sticker)
	sticker.setup(animal, color, customer_size * 0.4, true)
	sticker.position = from + Vector2(0.0, -customer_size * 0.12)
	sticker.scale = Vector2.ZERO
	var tween := sticker.create_tween()
	tween.tween_interval(0.5)
	tween.tween_callback(sounds.play.bind("cikartma"))
	tween.tween_property(sticker, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.5)
	tween.tween_property(sticker, "position", album.button_center, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(sticker, "scale", Vector2.ONE * 0.3, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(sticker.queue_free)


# --- Günler ---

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


# Üç müşteri de gitti: gün yıldızı dolar, konfeti; son günden sonra final, yoksa yeni gün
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


# Son gün de bitti: büyük kutlama, sonra ortak final ekranı (gün seç / baştan oyna / sonsuz kuaför / ana menü)
func _finale() -> void:
	var my_run := run_id
	sounds.play("final")
	effects.finale(customer_size * 0.6)
	stars.celebrate_all()
	await get_tree().create_timer(Settings.FINALE_TIME).timeout
	if my_run != run_id:
		return
	_oyun_bitti(false)


# Geliştirici kısayolu (F9): bugünün kalan müşterileri bitmiş sayılır, gün biter
func _dev_finish_day() -> void:
	if state == State.TRANSITION or state == State.CELEBRATING:
		return
	run_id += 1
	if _finger != -1:
		_release_tool()
	tray.hide_tray()
	mirror.hide_button()
	bubble.hide_bubble()
	if is_instance_valid(customer):
		customer.queue_free()
	customer = null
	_seated = false
	chair.lift = 0.0
	chair.active = false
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
	var saved = config.get_value("duvar", "portreler", [])
	wall.set_items(saved if saved is Array else [])


# Albüm ve duvar sonsuz kuaförde de kaydedilir
func _save_collection() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	for key: String in album.stickers:
		config.set_value("album", key, true)
	config.set_value("duvar", "portreler", wall.items)
	GuvenliKayit.save_config(config, SAVE_PATH)


func _save_progress() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("ilerleme", "gun", day)
	GuvenliKayit.save_config(config, SAVE_PATH)


# --- Her kare: koltukla kalkan müşteri, aksesuarın beklemesi, bakış, döngü sesi, ipucu ---

func _process(delta: float) -> void:
	if is_instance_valid(customer) and _seated:
		customer.position = chair.seat_global()
		if bubble.shown and state == State.PLAYING:
			bubble.position = _bubble_anchor()
	if _can_work() and tool.kind == Settings.Kind.HOLD:
		_hold_curl(delta)
	if _can_work() and tool.kind in [Settings.Kind.STICK, Settings.Kind.PLACE]:
		if _over_head() if tool.kind == Settings.Kind.STICK else _over_clip():
			_hold_time += delta
			if _hold_time >= Settings.PLACE_HOLD:
				if tool.kind == Settings.Kind.STICK:
					_stick()
				else:
					_place_clip()
		else:
			_hold_time = 0.0
	if is_instance_valid(customer):
		if _finger != -1 and tool.active:
			customer.watch(tool.tip_global())
		else:
			customer.unwatch()
	# Aletin döngü sesi: saça etki ettikçe (parmağın hızıyla)
	var loop := ""
	var level := 0.0
	if _working and tool.active:
		loop = Settings.tool_info(tool.id).get("loop", "")
		level = clampf(_moved / maxf(delta, 0.001) / 900.0, 0.0, 1.0)
	_moved = 0.0
	_working = false
	sounds.set_loop(loop if level > 0.0 else "", level, delta)
	# Uzun süre dokunulmazsa: sırası gelen alet kıpırdar, saçta yerler parlar, balon zıplar
	if state == State.PLAYING and _finger == -1 and not _step_busy and not album.shown:
		idle_time += delta
		if idle_time >= Settings.HINT_DELAY:
			idle_time = 0.0
			_idle_hint()


func _idle_hint() -> void:
	var s := _current()
	match String(s["target"]):
		"chair":
			chair.press()
		"style":
			if mirror.active:
				mirror.shine()
			else:
				tray.wiggle(randi() % tray.items.size())
			return
		_:
			tray.wiggle(maxi(0, _right_slot(s)))
			customer.hair.flash()
	bubble.pulse()
	customer.hop()
