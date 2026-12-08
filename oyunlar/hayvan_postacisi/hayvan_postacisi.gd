extends Control
# Hayvan Postacısı (MailGame): 4-8 yaş, yatay ekran, hiç yazı yok, premium oyun (plan: kök ROADMAP.md 13. bölüm).
# Bir gün iki ekrandır:
#   Postane (postane.gd): mektuplar soldaki banttan tek tek gelir; çocuk mektubu sağdaki dolabın doğru gözüne sürükler.
#   Gözün üstünde evi görünür (renk, kapıdaki şekil, numara noktaları, sahibinin silueti), mektupta bir anahtar: renk,
#   şekil, alıcının yüzü ya da noktalar (ayarlar.gd DAYS "keys"; günün postasını posta.gd üretir). Yanlış gözde göz
#   sallanır, doğru gözde mektubun anahtarı parlar (ör. kapıdaki şekil), mektup banda döner.
#   Bütün mektuplar ayrılınca yazısız yola çıkma düğmesi belirir.
#   Gişe (gise.gd; 3. günden sonra): mektuplar ayrılınca bir hayvan gişeye eşya getirir; çocuk doğru boyda kutuyu seçer,
#   eşyayı koyar, kapakları kapatır, bantlar, tartar, terazinin gösterdiği kadar pul yapıştırır, mühür basar. Paket
#   günün dağıtımına katılır (alıcının kapısına bırakılır). Gişeden geri dönülünce postanedeki düğmede gişe zili olur.
#   Kasaba haritası (harita.gd): parmak ekrandayken posta arabası yol ağı (yol_agi.gd) üstünden parmağa en yakın yol
#   noktasına gider (sürükleme de basılı tutma da çalışır; yoldan çıkmaz). Mektup bekleyen evin önünden geçerken durur,
#   mektup arabanın üstüne çıkar; çocuk onu posta kutusuna (ya da eve) sürükler. Hayvan kapıdan çıkar, sevinir, sesini
#   çıkarır, kalpler uçar, içeri girer. Bütün mektuplar teslim edilince araba kendiliğinden postaneye döner, gün yıldızı
#   dolar, yeni gün postanede başlar. Harita günlerle büyür: kapalı yollar (bariyerli toprak yol, köprüsüz
#   dere) açıldığı gün haritaya ilk girişte kutlamayla açılır; postada yalnızca açık yoldaki evler olur. Trafik
#   (trafik.gd): 5. günden sonra araba kavşağa yaklaşınca ışık sarı / kırmızı yanar, araba bekler; 8. günden sonra
#   postanenin önündeki yaya geçidinden ördek ailesi geçer, araba bekler.
# 12 gün (ayarlar.gd DAYS); son günden sonra büyük kutlama ve ortak final ekranı (OyunBitti; karakter: postacı pelikan):
# gün seç, baştan oyna, sonsuz posta (bütün yollar, rastgele anahtarlar, her gün paket), ana menü. İlerleme gün başında
# kaydedilir (sonsuzda değil). Geliştirici kısayolu: F9 bugünü bitirir (yalnızca debug).
# Pul albümü (album.gd; postanede ve haritada sağ üstte düğme): her teslimde alıcının o türdeki pulu (mektubun anahtarı ya
# da paket) evden albüm düğmesine uçar; albümde her tür bir sayfa, her hayvanın pulu. Albüm açıkken geri albümü kapatır.
# Skor, süre, can, para yok. Geri: haritadan ve gişeden postaneye (teslim edilmemiş mektuplar arabada, yarım paket
# gişede kalır; Android geri tuşu / Escape da), postaneden ana menüye.
#
# Ayarlar ayarlar.gd'de. Dokunmayı bu script okur: aynı anda tek parmak (ikinci parmak yok sayılır), geri düğmesine
# düşen dokunuş düğmeye gider.

const Settings := preload("res://oyunlar/hayvan_postacisi/ayarlar.gd")
const Post := preload("res://oyunlar/hayvan_postacisi/posta.gd")
const RoadNet := preload("res://oyunlar/hayvan_postacisi/yol_agi.gd")
const Letter := preload("res://oyunlar/hayvan_postacisi/zarf.gd")
const Animal := preload("res://oyunlar/hayvan_postacisi/hayvan.gd")
const Office := preload("res://oyunlar/hayvan_postacisi/postane.gd")
const Counter := preload("res://oyunlar/hayvan_postacisi/gise.gd")
const Paket := preload("res://oyunlar/hayvan_postacisi/paket.gd")
const Traffic := preload("res://oyunlar/hayvan_postacisi/trafik.gd")
const Album := preload("res://oyunlar/hayvan_postacisi/album.gd")
const Stamp := preload("res://oyunlar/hayvan_postacisi/pul.gd")
const MailMap := preload("res://oyunlar/hayvan_postacisi/harita.gd")
const Van := preload("res://oyunlar/hayvan_postacisi/posta_arabasi.gd")
const Stars := preload("res://oyunlar/hayvan_postacisi/yildizlar.gd")
const Effects := preload("res://oyunlar/hayvan_postacisi/efektler.gd")
const Sounds := preload("res://oyunlar/hayvan_postacisi/sesler.gd")
const HoldButton := preload("res://ortak/basili_geri_dugmesi.gd")
const TEX_CHARACTER: Texture2D = preload("res://oyunlar/hayvan_postacisi/gorseller/kart_postaci.svg")
const SAVE_PATH := "user://hayvan_postacisi.cfg"

enum State { OFFICE, COUNTER, MAP, DELIVER, RETURN, TRANSITION, CELEBRATING }

@export_enum("dikey", "yatay") var ekran_yonu: String = "yatay"

@onready var office: Office = $Office
@onready var counter: Counter = $Counter
@onready var mail_map: MailMap = $Map
@onready var van: Van = $Map/Van
@onready var letter: Letter = $Letter
@onready var stars: Stars = $Stars
@onready var effects: Effects = $Effects
@onready var fade: ColorRect = $Fade
@onready var back_button: HoldButton = $BackButton
@onready var sounds: Sounds = $Sounds
@onready var album: Album = $Album

var state: State = State.TRANSITION
var day: int = 0                       # gün, 0'dan
var endless: bool = false              # sonsuz posta (oyun bittikten sonra)
var day_info: Dictionary = {}          # bugünün tanımı (ayarlar.gd DAYS)
## Bugünün mektupları ({"to": alıcı, "key": anahtar}, geliş sırasıyla) ve kaçının ayrıldığı
var mail: Array[Dictionary] = []
var sorted_count: int = 0
## Günün paketi (posta.gd parcel; gişe günlerinde) ve hazırlandı mı
var parcel: Dictionary = {}
var parcel_done: bool = false
## Arabadaki mektuplar: hayvan → kalan mektupların anahtarları; teslim edilen
var bag: Dictionary = {}
var delivered: int = 0
var net: RoadNet = RoadNet.new()
var traffic: Traffic = Traffic.new()
## Bugün açılan yollar: haritaya ilk girişte kutlanır
var opening_edges: Array[int] = []
var van_at: Dictionary = {}            # arabanın yol üstündeki yeri (yol_agi.gd)
var office_plan: Dictionary = {}
var map_plan: Dictionary = {}
var counter_plan: Dictionary = {}
var idle_time: float = 0.0
var run_id: int = 0                    # ekran değişince eski beklemeler devam etmesin

var _finger: int = -1
var _driving: bool = false             # parmak arabayı sürüyor
var _drive_point: Vector2              # parmağın yeri (ekranda)
var _dragging: bool = false            # parmak mektubu tutuyor
var _letter_target: Vector2
var _letter_busy: bool = true          # mektup kayıyor / uçuyor: tutulamaz
var _stop_house: String = ""           # arabanın önünde durduğu ev (DELIVER)
var _last_stop: String = ""            # araba bu evde durdu; uzaklaşmadan yeniden durmaz
var _return_target: Dictionary = {}  # dönüşte postanenin önü
var _animals: Array[Node2D] = []       # kapıdan çıkmış hayvanlar
var _on_road: bool = false             # bugün yola çıkıldı (geri ile postaneye dönülünce araba yerinde kalır)


func _ready() -> void:
	for problem in Settings.problems():
		push_error("Hayvan Postacısı ayarları: " + problem)
	back_button.completed.connect(_on_back)
	mail_map.traffic = traffic
	album.sticker_tapped.connect(_on_stamp_tapped)
	album.page_turned.connect(func() -> void: sounds.play("sayfa", randf_range(0.95, 1.1)))
	counter.sounds = sounds
	counter.effects = effects
	counter.finished.connect(_on_parcel_done)
	stars.setup(Settings.DAYS.size())
	letter.visible = false
	fade.color.a = 0.0
	_load_progress()
	_layout()
	EkranYardimcisi.degisince(_layout)
	get_viewport().size_changed.connect(_layout)
	_start_day(day, false)
	OyunBitti.kisayol(self, _dev_finish_day)
	IpucuEli.ekle(self, "hayvan_postacisi", _ipucu)
	if OyunBitti.tamamlandi_mi("hayvan_postacisi"):
		_oyun_bitti(true)


func _exit_tree() -> void:
	_set_back_capture(false)


func _on_back() -> void:
	if album.shown:
		back_button.reset()
		_close_album()
		return
	if office.visible:
		SahneGecis.ana_menuye_don()
		return
	back_button.reset()                    # sahne değişmiyor: düğme yeniden çalışsın
	_go_back()


# Başlangıç ipucu eli (durumu yalnızca okur): postanede mektubu doğru göze sürükle, hepsi ayrıldıysa yola çıkma
# düğmesine dokun; gişede sırası gelen şeyi yerine sürükle (kapakta dokun, bantta kutunun üstünde gezdir); haritada
# mektup bekleyen eve basılı tut (araba gider); evin önünde mektubu posta kutusuna sürükle.
func _ipucu() -> Dictionary:
	if _finger != -1 or album.shown:
		return {}
	var lift := Vector2(0.0, Settings.LETTER_LIFT)
	match state:
		State.OFFICE:
			if office.go_visible:
				return IpucuEli.dokun(office_plan["go"])
			if letter.visible and not _letter_busy:
				var i := office.houses.find(letter.house)
				return IpucuEli.surukle(letter.position, office.cell(i).get_center() + lift)
		State.COUNTER:
			if counter.busy or counter.done():
				return {}
			var hold := Vector2(0.0, Settings.HOLD_LIFT)
			match counter.kind():
				Settings.Kind.FOLD:
					return IpucuEli.dokun(counter.hint_from())
				Settings.Kind.TAPE:
					var r: Rect2 = counter.box_rect()
					return IpucuEli.sira([IpucuEli.surukle(counter.hint_from(), r.get_center() + hold),
						IpucuEli.kaydir_yatay(r.get_center() + hold, r.size.x * 0.8)])
			return IpucuEli.surukle(counter.hint_from(), counter.hint_to() + hold)
		State.MAP:
			for id: String in bag:
				if not bag[id].is_empty():
					return IpucuEli.basili_tut(mail_map.to_global(Settings.house_stop(id)))
		State.DELIVER:
			if letter.visible and not _letter_busy:
				return IpucuEli.surukle(letter.position, mail_map.mailbox_global(_stop_house) + lift)
	return {}


# Son gün bitti (ya da tamamlanmış oyun yeniden açıldı): ortak final ekranı
func _oyun_bitti(kisa: bool) -> void:
	OyunBitti.goster(self, {
		"ad": "hayvan_postacisi", "karakter": TEX_CHARACTER, "bolum_sayisi": Settings.DAYS.size(), "kisa": kisa,
		"bolum_baslat": func(i: int) -> void: _restart_day(i, false),
		"bastan": func() -> void: _restart_day(0, false),
		"sonsuz": func() -> void: _restart_day(0, true),
	})


# Final ekranından yeni gün: önce harita / gişe temizlenir
func _restart_day(index: int, endless_mode: bool) -> void:
	_clear_animals()
	mail_map.glow_house = ""
	_finger = -1
	_dragging = false
	_driving = false
	counter.cancel()
	_start_day(index, endless_mode)


# Haritada ve gişede Android geri tuşu / Escape geri düğmesi gibi postaneye döner
func _set_back_capture(on: bool) -> void:
	if on:
		SahneGecis.geri_yakalayici = _go_back
	elif SahneGecis.geri_yakalayici.is_valid() and SahneGecis.geri_yakalayici.get_object() == self:
		SahneGecis.geri_yakalayici = Callable()


func _go_back() -> void:
	if album.shown:
		_close_album()
	elif state == State.CELEBRATING:
		run_id += 1
		_next_day()
	elif state == State.COUNTER:
		_leave_counter()
	elif state != State.TRANSITION:
		_leave_map()


# --- Yerleşim ---

func _layout() -> void:
	var screen := get_viewport_rect().size
	var area := EkranYardimcisi.tasarim_alani()
	var right := EkranYardimcisi.kenar_payi(SIDE_RIGHT, 40.0)
	var back := Rect2(back_button.position, back_button.size)
	office_plan = Settings.office_layout(screen, area, right, back, maxi(office.houses.size(), 1))
	office.layout(screen, office_plan)
	counter_plan = Settings.counter_layout(screen, area, right, back)
	counter.layout(screen, counter_plan)
	map_plan = Settings.map_layout(screen, area, right, back)
	mail_map.layout(screen, map_plan)
	stars.layout(map_plan["stars_center"], map_plan["stars_width"])
	var button := Settings.album_button(screen, right, back)
	album.layout(screen, area, button["center"], button["radius"])
	van.setup(Settings.VAN_WIDTH)
	for a in _animals:
		a.scale = Vector2.ONE * map_plan["animal"] / a.size
	if letter.visible and not _dragging and not _letter_busy:
		letter.position = _letter_rest()


# Mektubun durduğu yer: postanede bandın ucu, haritada arabanın üstü
func _letter_rest() -> Vector2:
	if office.visible:
		return office_plan["letter"]
	return mail_map.to_global(van_at["point"] + Vector2(0.0, -Settings.VAN_WIDTH * 0.85))


# --- Dokunma ---

func _input(event: InputEvent) -> void:
	if SahneGecis.gecis_suruyor:
		return
	var touch := event as InputEventScreenTouch
	if touch:
		if back_button.handle_touch(touch):
			return
		if album.shown:
			# Albüm açıkken dokunuşlar albüme gider (kaydırma, oklar, pullar)
			if touch.pressed and _finger == -1:
				_finger = touch.index
				album.press(touch.position)
			elif not touch.pressed and touch.index == _finger:
				_finger = -1
				album.release(touch.position)
			return
		if touch.pressed and _finger == -1 and album.button_contains(touch.position) and _album_allowed():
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
		idle_time = 0.0
		if state == State.COUNTER:
			counter.touch_move(drag.position)
		elif _dragging:
			_letter_target = drag.position + Vector2(0.0, -Settings.LETTER_LIFT)
		elif _driving:
			_drive_point = drag.position


func _touch_down(index: int, point: Vector2) -> void:
	idle_time = 0.0
	match state:
		State.OFFICE:
			if office.go_contains(point):
				if _parcel_waiting():
					_go_to_counter()
				else:
					_go_to_map()
			elif letter.visible and not _letter_busy and letter.contains(point):
				_grab_letter(index, point)
		State.COUNTER:
			if counter.touch_down(point):
				_finger = index
		State.MAP:
			_finger = index
			_driving = true
			_drive_point = point
		State.DELIVER:
			if letter.visible and not _letter_busy and letter.contains(point):
				_grab_letter(index, point)
			elif not _letter_busy:
				# Mektubu bırakıp sürmeye devam: mektup arabaya geri girer
				_tuck_letter()
				_finger = index
				_driving = true
				_drive_point = point


func _touch_up() -> void:
	_finger = -1
	_driving = false
	if state == State.COUNTER:
		counter.touch_up()
		return
	if not _dragging:
		return
	_dragging = false
	if state == State.OFFICE:
		_drop_in_office()
	elif state == State.DELIVER:
		_drop_at_house()


func _grab_letter(index: int, point: Vector2) -> void:
	_finger = index
	_dragging = true
	_letter_target = point + Vector2(0.0, -Settings.LETTER_LIFT)
	letter.z_index = 31
	var tween := letter.create_tween()
	tween.tween_property(letter, "scale", Vector2.ONE * 1.12, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sounds.play("zarf", randf_range(0.95, 1.08))


# Mektup yerine (bandın ucu / arabanın üstü) kayarak döner
func _return_letter() -> void:
	_letter_busy = true
	var tween := letter.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(letter, "position", _letter_rest(), 0.3)
	tween.parallel().tween_property(letter, "scale", Vector2.ONE, 0.3)
	tween.tween_callback(func() -> void: _letter_busy = false)


# Uygulama arka plana giderse ya da pencere odağı kaybolursa parmak bırakılmış sayılır
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if _finger != -1:
			_finger = -1
			_driving = false
			counter.cancel()
			if _dragging:
				_dragging = false
				_return_letter()


# --- Postane ---

# Sıradaki mektup soldan bantla gelir; hepsi ayrıldıysa yola çıkma düğmesi belirir (gişe günlerinde önce gişe açılır)
func _next_letter() -> void:
	stars.set_served(_office_count(), _total())
	if sorted_count >= mail.size():
		letter.visible = false
		sounds.play("temiz")
		if _parcel_waiting():
			office.set_go(true, "bell")
			var my_run := run_id
			await get_tree().create_timer(0.8).timeout
			if my_run == run_id and state == State.OFFICE:
				_go_to_counter()
		else:
			office.set_go(true)
		return
	letter.setup(mail[sorted_count]["to"], mail[sorted_count]["key"], office_plan["letter_width"])
	letter.scale = Vector2.ONE
	letter.z_index = 30
	letter.visible = true
	letter.position = Vector2(-Settings.LETTER_WIDTH, office_plan["letter"].y)
	_letter_busy = true
	office.roll(0.6)
	sounds.play("bant")
	var my_run := run_id
	var tween := letter.create_tween()
	tween.tween_property(letter, "position", office_plan["letter"], 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		if my_run == run_id:
			_letter_busy = false)


func _drop_in_office() -> void:
	var i := office.cell_at(letter.position, Settings.SLOT_TOLERANCE)
	if i == -1:
		_return_letter()
		return
	if office.houses[i] != letter.house:
		office.wiggle(i)
		office.pulse(office.houses.find(letter.house), letter.key)
		sounds.play("hayir")
		_return_letter()
		return
	# Doğru göz: mektup ağızdan içeri kayar
	_letter_busy = true
	var mouth := office.mouth(i)
	var color := letter.fill_color()
	var my_run := run_id
	var tween := letter.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(letter, "position", mouth.get_center(), 0.22)
	tween.parallel().tween_property(letter, "scale", Vector2.ONE * mouth.size.x / Settings.LETTER_WIDTH, 0.22)
	tween.tween_callback(func() -> void:
		if my_run != run_id:
			return
		letter.visible = false
		office.add_letter(i, color)
		effects.sparkle(mouth.get_center(), 120.0)
		office.cheer()
		sounds.play("goz", randf_range(0.95, 1.08))
		sorted_count += 1
		_next_letter())


# Gönderilecek her şey (mektuplar + paket) ve postanede hazır olanlar
func _total() -> int:
	return mail.size() + (0 if parcel.is_empty() else 1)


func _office_count() -> int:
	return sorted_count + (1 if parcel_done else 0)


func _parcel_waiting() -> bool:
	return not parcel.is_empty() and not parcel_done


# --- Gişe ---

func _go_to_counter() -> void:
	sounds.play("pop")
	await _fade_to("counter")
	state = State.COUNTER


func _leave_counter() -> void:
	_finger = -1
	counter.cancel()
	await _fade_to("office")
	state = State.OFFICE


# Paket hazır: postaneye dönülür, paket dolabın yanında; yola çıkma düğmesi
func _on_parcel_done() -> void:
	parcel_done = true
	_finger = -1
	await _fade_to("office")
	office.parcel_ready = parcel
	office.set_go(true)
	stars.set_served(_office_count(), _total())
	state = State.OFFICE


# --- Harita ---

# Yola çık: gün yeni başladıysa arabaya her evin mektupları konur, araba postanenin önünde; geri ile dönüldüyse araba
# yerinde, kalan mektuplar arabada
func _go_to_map() -> void:
	sounds.play("korna")
	if not _on_road:
		_on_road = true
		bag.clear()
		for m: Dictionary in mail:
			if not bag.has(m["to"]):
				bag[m["to"]] = []
			bag[m["to"]].append(m["key"])
		if not parcel.is_empty():
			if not bag.has(parcel["to"]):
				bag[parcel["to"]] = []
			bag[parcel["to"]].append("parcel")
		delivered = 0
		_update_pending()
		van_at = net.at_node(Settings.OFFICE_NODE)
		van.position = van_at["point"]
		van.facing = 1.0
	await _fade_to("map")
	_enter_map()


# Haritaya girildi (yola çıkınca ya da postaneden geri dönünce); bugün açılan yol varsa önce kutlanır
func _enter_map() -> void:
	stars.set_served(delivered, _total())
	_last_stop = ""
	if not opening_edges.is_empty():
		await _celebrate_opening()
	state = State.MAP
	_check_stop(van_at["point"], van_at["point"])


# Yeni yollar açılır: bariyerler kalkar, köprü kurulur, yıldızlar
func _celebrate_opening() -> void:
	state = State.TRANSITION
	var my_run := run_id
	await get_tree().create_timer(0.4).timeout
	if my_run != run_id:
		return
	sounds.play("temiz")
	for i in opening_edges:
		var e: Vector2i = Settings.ROAD_EDGES[i]
		var mid := (Settings.ROAD_NODES[e.x] + Settings.ROAD_NODES[e.y]) / 2.0
		effects.stars(mail_map.to_global(mid), 170.0)
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void:
		for i in opening_edges:
			mail_map.opening[i] = v, 0.0, 1.0, 1.0).set_trans(Tween.TRANS_SINE)
	await tween.finished
	if my_run != run_id:
		return
	sounds.play("adim")
	mail_map.opening.clear()
	opening_edges.clear()
	await get_tree().create_timer(0.3).timeout


func _leave_map() -> void:
	_driving = false
	_dragging = false
	_finger = -1
	letter.visible = false
	mail_map.glow_house = ""
	_clear_animals()
	await _fade_to("office")
	stars.set_served(_office_count(), _total())
	state = State.OFFICE


# Araba her karede parmağa doğru (ya da dönüşte postaneye) ilerler; mektup bekleyen evin önünden geçerken durur
func _drive(delta: float) -> void:
	var before: Vector2 = van_at["point"]
	var target := _return_target if state == State.RETURN else net.nearest(mail_map.to_local(_drive_point))
	var path := net.route(van_at, target)
	if path.size() < 2:
		sounds.set_loop("", 0.0, delta)
		return
	var next := net.advance(path, Settings.VAN_SPEED * minf(delta, 0.05))
	var heading: Vector2 = (next["point"] - before).normalized()
	if traffic.blocked(before + heading * Settings.VAN_NOSE, next["point"] + heading * Settings.VAN_NOSE):
		# Kırmızı / sarı ışık ya da geçen ördekler: araba bekler
		sounds.set_loop("", 0.0, delta)
		return
	van_at = next
	van.move_to(van_at["point"])
	sounds.set_loop("motor" if before.distance_to(van_at["point"]) > 0.5 else "", 1.0, delta)
	if state == State.MAP:
		_check_stop(before, van_at["point"])
	elif van_at["point"].distance_to(target["point"]) < 1.0:
		_arrive_office()


func _check_stop(from: Vector2, to: Vector2) -> void:
	if _last_stop != "" and to.distance_to(Settings.house_stop(_last_stop)) > Settings.LEAVE_RADIUS:
		_last_stop = ""
	for id: String in bag:
		if bag[id].is_empty() or id == _last_stop:
			continue
		var stop := Settings.house_stop(id)
		if Geometry2D.get_closest_point_to_segment(stop, from, to).distance_to(stop) <= Settings.STOP_RADIUS:
			van_at = net.nearest(stop)
			van.move_to(van_at["point"])
			_arrive(id)
			return


# Araba evin önünde durdu: posta kutusu parlar, mektup arabanın üstüne çıkar
func _arrive(id: String) -> void:
	state = State.DELIVER
	_driving = false
	_stop_house = id
	_last_stop = id
	mail_map.glow_house = id
	_pop_letter()


func _pop_letter() -> void:
	letter.parcel = parcel
	letter.setup(_stop_house, bag[_stop_house][0], Settings.LETTER_WIDTH * 0.8)
	letter.z_index = 30
	letter.visible = true
	letter.position = mail_map.to_global(van_at["point"])
	letter.scale = Vector2.ONE * 0.2
	_letter_busy = true
	sounds.play("pop", randf_range(0.95, 1.1))
	var my_run := run_id
	var tween := letter.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(letter, "position", _letter_rest(), 0.35)
	tween.parallel().tween_property(letter, "scale", Vector2.ONE, 0.35)
	tween.tween_callback(func() -> void:
		if my_run == run_id:
			_letter_busy = false)


# Çocuk mektubu almadan sürmeye devam etti: mektup arabaya geri girer
func _tuck_letter() -> void:
	state = State.MAP
	mail_map.glow_house = ""
	var tween := letter.create_tween()
	tween.tween_property(letter, "scale", Vector2.ONE * 0.1, 0.15)
	tween.tween_callback(func() -> void: letter.visible = false)


func _drop_at_house() -> void:
	var local := mail_map.to_local(letter.position)
	var near_box := letter.position.distance_to(mail_map.mailbox_global(_stop_house)) <= Settings.DELIVER_REACH
	if not near_box and not mail_map.house_rect(_stop_house).has_point(local):
		_return_letter()
		return
	_deliver(_stop_house)


# Mektup posta kutusuna girer; hayvan kapıdan çıkar, sevinir, içeri girer. Evin mektubu kaldıysa sıradaki çıkar.
func _deliver(id: String) -> void:
	_letter_busy = true
	var key: String = bag[id].pop_front()
	delivered += 1
	_update_pending()
	stars.set_served(delivered, _total())
	# Mektup posta kutusuna, paket kapıya
	var box := mail_map.door_global(id) + Vector2(0.0, -30.0) if key == "parcel" else mail_map.mailbox_global(id)
	var tween := letter.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(letter, "position", box, 0.25)
	tween.parallel().tween_property(letter, "scale", Vector2.ONE * 0.25, 0.25)
	tween.tween_callback(func() -> void: letter.visible = false)
	sounds.play("karton" if key == "parcel" else "kutu")
	_greet(id, key)
	_give_stamp(id, key, mail_map.to_global(Settings.house_base(id) + Vector2(0.0, -Settings.HOUSE_WIDTH * 1.3)))
	var my_run := run_id
	await get_tree().create_timer(0.45).timeout
	if my_run != run_id:
		return
	if not bag[id].is_empty():
		_pop_letter()
		return
	state = State.MAP
	mail_map.glow_house = ""
	_letter_busy = false
	if delivered >= _total():
		_return_to_office()


func _update_pending() -> void:
	var counts := {}
	for id: String in bag:
		counts[id] = bag[id].size()
	mail_map.set_pending(counts)


# --- Pul albümü ---

# Albüm postanede ve haritada (sürerken, mektup tutarken değil) açılabilir
func _album_allowed() -> bool:
	return state == State.OFFICE or state == State.MAP or (state == State.DELIVER and not _letter_busy)


func _open_album() -> void:
	album.open()
	sounds.play("sayfa")
	SahneGecis.geri_yakalayici = _go_back


func _close_album() -> void:
	album.close()
	_finger = -1
	idle_time = 0.0
	sounds.play("pop", 0.9)
	_set_back_capture(not office.visible)


func _on_stamp_tapped(animal: String) -> void:
	sounds.set_voice(Settings.animal(animal))
	sounds.play("ses", randf_range(0.98, 1.06))


# Pul kazanıldı: evin üstünde büyüyerek çıkar, albüm düğmesine uçup küçülür; kaydedilir
func _give_stamp(animal: String, kind: String, from: Vector2) -> void:
	album.add(animal, kind)
	_save_album()
	var stamp := Stamp.new()
	stamp.z_index = 26
	add_child(stamp)
	stamp.setup(animal, kind, 90.0, true)
	stamp.position = from
	stamp.scale = Vector2.ZERO
	var tween := stamp.create_tween()
	tween.tween_interval(0.6)
	tween.tween_callback(sounds.play.bind("cikartma"))
	tween.tween_property(stamp, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.45)
	tween.tween_property(stamp, "position", album.button_center, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(stamp, "scale", Vector2.ONE * 0.3, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(stamp.queue_free)


func _save_album() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	for key: String in album.stickers:
		config.set_value("album", key, true)
	GuvenliKayit.save_config(config, SAVE_PATH)


# Ev sahibi kapıdan çıkar, sesini çıkarır, kalpler uçar (paketse eşya kutudan fırlar); biraz sonra içeri girer
func _greet(id: String, key: String) -> void:
	var who := Animal.new()
	mail_map.add_child(who)
	who.z_index = 4
	who.setup(Settings.animal(id), 256.0)
	who.scale = Vector2.ONE * map_plan["animal"] / who.size
	who.position = Settings.house_base(id) + Vector2(-Settings.HOUSE_WIDTH * 0.21, 6.0)
	_animals.append(who)
	mail_map.open_doors[id] = true
	who.come_out(0.35)
	who.set_happy()
	who.watch(mail_map.to_global(van_at["point"]))
	sounds.set_voice(Settings.animal(id))
	sounds.play("ses", randf_range(0.98, 1.06))
	var my_run := run_id
	await get_tree().create_timer(0.35).timeout
	if my_run != run_id or not is_instance_valid(who):
		return
	who.dance(0.0, 2)
	effects.hearts(who.global_position + Vector2(0.0, -60.0), 140.0)
	if key == "parcel":
		_pop_item(who.global_position + Vector2(40.0, -40.0))
	await get_tree().create_timer(Settings.DELIVER_TIME).timeout
	if my_run != run_id or not is_instance_valid(who):
		return
	await who.enter(0.35).finished
	if not is_instance_valid(who):
		return
	_animals.erase(who)
	who.queue_free()
	mail_map.open_doors.erase(id)


# Paketten çıkan eşya yukarı fırlar, döner, kaybolur
func _pop_item(at: Vector2) -> void:
	var sprite := Sprite2D.new()
	var tex := Paket.item_texture(parcel["item"])
	sprite.texture = tex
	sprite.scale = Vector2.ONE * 70.0 / tex.get_height()
	sprite.position = at
	sprite.z_index = 25
	add_child(sprite)
	var tween := sprite.create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(sprite, "position:y", at.y - 90.0, 0.5).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(sprite, "scale", sprite.scale * 1.5, 0.5)
	tween.tween_interval(0.6)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.3)
	tween.tween_callback(sprite.queue_free)


func _clear_animals() -> void:
	for a in _animals:
		if is_instance_valid(a):
			a.queue_free()
	_animals.clear()
	mail_map.open_doors.clear()


# Bütün mektuplar teslim edildi: araba kendiliğinden postaneye döner
func _return_to_office() -> void:
	state = State.RETURN
	_return_target = net.at_node(Settings.OFFICE_NODE)
	sounds.play("korna")


func _arrive_office() -> void:
	sounds.play("korna")
	_finish_day()


# --- Gün akışı ---

## Gün başlar: kaydedilir (sonsuzda değil), postane açılır
func _start_day(index: int, endless_mode: bool) -> void:
	run_id += 1
	day = index
	endless = endless_mode
	day_info = Settings.day_info(day, endless)
	var open := Settings.open_edges(day, endless)
	net.setup(Settings.ROAD_NODES, Settings.ROAD_EDGES, open)
	opening_edges = Settings.opened_today(day)
	if endless:
		opening_edges.clear()
	mail_map.open = open
	mail_map.opening.clear()
	for i in opening_edges:
		mail_map.opening[i] = 0.0
	traffic.setup(day, endless)
	var made := Post.make_day(day_info, Settings.open_houses(day, endless))
	mail = made["letters"]
	parcel = made["parcel"]
	parcel_done = false
	if not parcel.is_empty():
		counter.setup(parcel)
	sorted_count = 0
	bag.clear()
	delivered = 0
	_on_road = false
	office.setup(made["houses"])
	_layout()
	if endless:
		stars.set_current(Settings.DAYS.size())
	else:
		stars.set_current(day)
		_save_progress()
	_show("office")
	state = State.OFFICE
	_next_letter()


# Gün bitti: gün yıldızı dolar, konfeti; sonra yeni gün postanede başlar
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
	_next_day()


func _next_day() -> void:
	_clear_animals()
	mail_map.glow_house = ""
	if not endless and day >= Settings.DAYS.size() - 1:
		_finale()
		return
	await _fade_to("office")
	_start_day(day + 1, endless)


# Son gün de bitti: büyük kutlama, sonra ortak final ekranı
func _finale() -> void:
	state = State.CELEBRATING
	var my_run := run_id
	sounds.play("final")
	effects.finale(200.0)
	stars.celebrate_all()
	await get_tree().create_timer(Settings.FINALE_TIME).timeout
	if my_run != run_id:
		return
	_oyun_bitti(false)


# Geliştirici kısayolu (F9): bugün hemen biter
func _dev_finish_day() -> void:
	if state == State.TRANSITION or state == State.CELEBRATING:
		return
	_clear_animals()
	letter.visible = false
	counter.cancel()
	_finger = -1
	_dragging = false
	_driving = false
	_finish_day()


# --- Kayıt ---

func _load_progress() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		day = clampi(int(config.get_value("ilerleme", "gun", 0)), 0, Settings.DAYS.size() - 1)
		if config.has_section("album"):
			for key in config.get_section_keys("album"):
				if config.get_value("album", key, false):
					album.stickers[key] = true


func _save_progress() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("ilerleme", "gun", day)
	GuvenliKayit.save_config(config, SAVE_PATH)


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
	office.visible = view == "office"
	counter.visible = view == "counter"
	mail_map.visible = view == "map"
	album.show_button = view == "office" or view == "map"
	_set_back_capture(view == "map" or view == "counter")


# --- Her kare: mektubun parmağı izlemesi, arabanın sürüşü, motor sesi, boşta ipucu ---

func _process(delta: float) -> void:
	if mail_map.visible and not van_at.is_empty():
		traffic.update(delta, van_at["point"])
	if _dragging:
		letter.position = letter.position.lerp(_letter_target, 1.0 - exp(-28.0 * delta))
	if album.shown:
		sounds.set_loop("", 0.0, delta)
	elif (state == State.MAP and _driving) or state == State.RETURN:
		_drive(delta)
	elif state != State.COUNTER:
		sounds.set_loop("", 0.0, delta)
	if (state == State.OFFICE or state == State.MAP or state == State.DELIVER) and _finger == -1 and not album.shown:
		idle_time += delta
		if idle_time >= Settings.HINT_DELAY:
			idle_time = 0.0
			_idle_hint()


# Uzun süre dokunulmazsa: postanede mektup zıplar, teslimde mektup zıplar
func _idle_hint() -> void:
	if letter.visible and not _letter_busy and not _dragging:
		var tween := letter.create_tween()
		tween.tween_property(letter, "position:y", letter.position.y - 24.0, 0.15).set_trans(Tween.TRANS_SINE)
		tween.tween_property(letter, "position:y", letter.position.y, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
