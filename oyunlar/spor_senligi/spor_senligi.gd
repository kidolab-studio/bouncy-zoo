extends Control
# Hayvan Spor Şenliği (SportsGame): 4-8 yaş, yatay ekran, hiç yazı yok, premium oyun (plan: kök ROADMAP.md 14. bölüm).
# Şenlik alanı (senlik_alani.gd) oyunun merkezidir: bir günde iki dal (ayarlar.gd DAYS), mekânları parlar, sıra serbest.
# Mekâna dokununca soyunma odası (soyunma_odasi.gd: 10 hayvandan sporcu, forma; düdük), sonra dal (dallar/; her biri ayrı
# bir dokunma hareketi: çuval yarışı dokun, okçuluk basılı tut / bırak, yüzme sol-sağ, basket sürükle-fırlat,
# bisiklet daire çiz, kayak yukarı-aşağı sürükle), sonra tören (kursu.gd: madalyayı göğse takma; rekor kırıldıysa
# bayrak). Törenden sonra şenlik alanına dönülür, dalın mekânında madalya asılıdır. İki dal bitince gün yıldızı dolar,
# yeni gün başlar; yeni mekân açıldıysa kurdelesi kopar. 12. gün meydanda bayrak koşusu (dört koşucu, sopa devri);
# bitince kapanış töreni (kursu.gd closing: on hayvan sahnede dans eder, balonlar) ve ortak final ekranı
# (OyunBitti; karakter: kanguru antrenör): gün seç, baştan oyna, sonsuz şenlik (her gün rastgele iki dal, zor düzey),
# ana menü. İlerleme kaydedilir (gün ve günün biten dalları; sonsuzda değil). Geliştirici kısayolu: F9 bugünü bitirir.
# Madalya albümü (album.gd; şenlik alanının sağ üstünde düğme): her hayvan x dal için bir madalya; madalya takılıp
# şenlik alanına dönülünce mekândan albüm düğmesine uçar. Albüm açıkken geri albümü kapatır.
# Skor, süre, can, para yok; rakip sıralaması yok, her dalın sonunda madalya.
#
# Ayarlar ayarlar.gd'de. Dokunmayı bu script okur: aynı anda tek parmak (ikinci parmak yok sayılır), geri düğmesine
# düşen dokunuş düğmeye gider. Geri: dal ya da tören → soyunma odası (dal iptal, madalya yok) → şenlik alanı → ana menü
# (Android geri tuşu / Escape da).

const Settings := preload("res://oyunlar/spor_senligi/ayarlar.gd")
## Dalların script'leri (ayarlar.gd EVENTS ile aynı adlar)
const EVENT_SCRIPTS := {
	"cuval": preload("res://oyunlar/spor_senligi/dallar/cuval.gd"),
	"okculuk": preload("res://oyunlar/spor_senligi/dallar/okculuk.gd"),
	"yuzme": preload("res://oyunlar/spor_senligi/dallar/yuzme.gd"),
	"basket": preload("res://oyunlar/spor_senligi/dallar/basket.gd"),
	"bisiklet": preload("res://oyunlar/spor_senligi/dallar/bisiklet.gd"),
	"kayak": preload("res://oyunlar/spor_senligi/dallar/kayak.gd"),
	"bayrak_kosusu": preload("res://oyunlar/spor_senligi/dallar/bayrak_kosusu.gd"),
}
const Field := preload("res://oyunlar/spor_senligi/senlik_alani.gd")
const Album := preload("res://oyunlar/spor_senligi/album.gd")
const AlbumMedal := preload("res://oyunlar/spor_senligi/album_madalyasi.gd")
const Podium := preload("res://oyunlar/spor_senligi/kursu.gd")
const Locker := preload("res://oyunlar/spor_senligi/soyunma_odasi.gd")
const Kit := preload("res://oyunlar/spor_senligi/forma.gd")
const Effects := preload("res://oyunlar/spor_senligi/efektler.gd")
const Sounds := preload("res://oyunlar/spor_senligi/sesler.gd")
const HoldButton := preload("res://ortak/basili_geri_dugmesi.gd")
const TEX_CHARACTER: Texture2D = preload("res://oyunlar/spor_senligi/gorseller/kart_antrenor.svg")
const SAVE_PATH := "user://spor_senligi.cfg"

enum State { FIELD, LOCKER, EVENT, PODIUM, TRANSITION, CELEBRATING }

@export_enum("dikey", "yatay") var ekran_yonu: String = "yatay"

@onready var field: Field = $Field
@onready var locker: Locker = $Locker
@onready var podium: Podium = $Podium
@onready var album: Album = $Album
@onready var effects: Effects = $Effects
@onready var fade: ColorRect = $Fade
@onready var back_button: HoldButton = $BackButton
@onready var sounds: Sounds = $Sounds

var state: State = State.TRANSITION
var day: int = 0                       # gün, 0'dan
var endless: bool = false              # sonsuz şenlik (oyun bittikten sonra)
var day_info: Dictionary = {}          # bugünün tanımı (ayarlar.gd DAYS)
var done_today: Array = []             # bugün biten dallar
var athlete_id: String = Settings.DEFAULT_ATHLETE
var kit: Dictionary = Settings.DEFAULT_KIT.duplicate()   # sporcunun forması (son seçim kaydedilir)
var events: Dictionary = {}            # dal → düğümü (dallar/)
var event: Node2D                      # şu anki dal
var event_id: String = ""
## Kayıtlı rekorlar: dal → {"deger": oran ya da sayı, "hayvan": rekoru kıran}
var records: Dictionary = {}
var run_id: int = 0                    # ekran değişince eski beklemeler devam etmesin
var day_ranks: Dictionary = {}         # bugün biten dal → madalyasının sırası (1 altın, 2 gümüş, 3 bronz)
var last_rank: int = 1                 # son biten dalın sırası (tören ve albüm için)

var _finger: int = -1


func _ready() -> void:
	for problem in Settings.problems():
		push_error("Hayvan Spor Şenliği ayarları: " + problem)
	back_button.completed.connect(_on_back)
	for id: String in EVENT_SCRIPTS:
		var node: Node2D = EVENT_SCRIPTS[id].new()
		node.name = id
		node.visible = false
		add_child(node)
		move_child(node, podium.get_index())
		node.finished.connect(_on_event_finished)
		events[id] = node
	event = events[Settings.EVENT_ORDER[0]]
	for node in [field, locker, podium] + events.values():
		node.sounds = sounds
		node.effects = effects
	field.records = records
	field.venue_pressed.connect(_on_venue)
	podium.finished.connect(_on_podium_finished)
	album.sticker_tapped.connect(_on_medal_tapped)
	album.page_turned.connect(func() -> void: sounds.play("pop", 1.2))
	locker.ready_pressed.connect(_on_ready)
	fade.color.a = 0.0
	_load()
	_layout()
	EkranYardimcisi.degisince(_layout)
	get_viewport().size_changed.connect(_layout)
	_start_day(day, false, true)
	OyunBitti.kisayol(self, _dev_finish_day)
	IpucuEli.ekle(self, "spor_senligi", _ipucu)
	if OyunBitti.tamamlandi_mi("spor_senligi"):
		_oyun_bitti(true)


func _exit_tree() -> void:
	_set_back_capture(false)


func _on_back() -> void:
	if album.shown:
		back_button.reset()
		_close_album()
		return
	if field.visible:
		SahneGecis.ana_menuye_don()
		return
	back_button.reset()                    # sahne değişmiyor: düğme yeniden çalışsın
	_go_back()


# Geri (düğme, Android geri tuşu, Escape): dal ya da tören → soyunma odası (madalya yok), soyunma odası → şenlik alanı;
# gün sonu kutlamasında yeni gün hemen başlar
func _go_back() -> void:
	if album.shown:
		_close_album()
		return
	match state:
		State.EVENT, State.PODIUM:
			_to_locker()
		State.LOCKER:
			_to_field()
		State.CELEBRATING:
			run_id += 1
			_next_day()


func _set_back_capture(on: bool) -> void:
	if on:
		SahneGecis.geri_yakalayici = _go_back
	elif SahneGecis.geri_yakalayici.is_valid() and SahneGecis.geri_yakalayici.get_object() == self:
		SahneGecis.geri_yakalayici = Callable()


# Başlangıç ipucu eli (durumu yalnızca okur): şenlik alanında günün mekânına dokun, soyunma odasında düdüğe dokun,
# dalda dalın hareketi (çuvalda sporcuya dokun, okçulukta basılı tut, yüzmede sol-sağ, baskette topu potaya doğru
# sürükle, bisiklette pedalın çevresinde daire, kayakta kayakçıyı kapının yüksekliğine sürükle), törende madalyayı
# göğse sürükle
func _ipucu() -> Dictionary:
	if _finger != -1 or album.shown:
		return {}
	match state:
		State.FIELD:
			return field.hint()
		State.LOCKER:
			return locker.hint()
		State.EVENT:
			return event.hint()
		State.PODIUM:
			return podium.hint()
	return {}


# Son gün bitti (ya da tamamlanmış oyun yeniden açıldı): ortak final ekranı
func _oyun_bitti(kisa: bool) -> void:
	OyunBitti.goster(self, {
		"ad": "spor_senligi", "karakter": TEX_CHARACTER, "bolum_sayisi": Settings.DAYS.size(), "kisa": kisa,
		"bolum_baslat": func(i: int) -> void: _start_day(i, false),
		"bastan": func() -> void: _start_day(0, false),
		"sonsuz": func() -> void: _start_day(0, true),
	})


# --- Yerleşim ---

func _layout() -> void:
	var screen := get_viewport_rect().size
	var area := EkranYardimcisi.tasarim_alani()
	var local := Rect2(-area.position, screen)
	var pads := Vector2(EkranYardimcisi.kenar_payi(SIDE_LEFT, 40.0), EkranYardimcisi.kenar_payi(SIDE_RIGHT, 40.0))
	for node: Node2D in events.values():
		node.side_pad = pads
	for node in [field, podium] + events.values():
		node.position = area.position
		node.layout(local)
	locker.position = area.position
	locker.layout(local, EkranYardimcisi.kenar_payi(SIDE_RIGHT, 40.0))
	var back := Rect2(back_button.position, back_button.size)
	album.layout(screen, area, Settings.album_button(screen, EkranYardimcisi.kenar_payi(SIDE_RIGHT, 40.0), back), Settings.ALBUM_BUTTON_RADIUS)


# --- Dokunma ---

func _input(event_in: InputEvent) -> void:
	if SahneGecis.gecis_suruyor:
		return
	var touch := event_in as InputEventScreenTouch
	if touch:
		if back_button.handle_touch(touch):
			return
		if album.shown:
			# Albüm açıkken dokunuşlar albüme gider (kaydırma, oklar, madalyalar)
			if touch.pressed and _finger == -1:
				_finger = touch.index
				album.press(touch.position)
			elif not touch.pressed and touch.index == _finger:
				_finger = -1
				album.release(touch.position)
			return
		if touch.pressed and _finger == -1 and state == State.FIELD and album.button_contains(touch.position):
			_open_album()
			return
		if touch.pressed:
			if _finger == -1:
				_touch_down(touch.index, touch.position)
		elif touch.index == _finger:
			_finger = -1
			match state:
				State.EVENT:
					event.touch_up(touch.position)
				State.PODIUM:
					podium.touch_up(touch.position)
		return
	var drag := event_in as InputEventScreenDrag
	if drag and drag.index == _finger and not album.shown:
		match state:
			State.EVENT:
				event.touch_move(drag.position)
			State.PODIUM:
				podium.touch_move(drag.position)


func _touch_down(index: int, point: Vector2) -> void:
	var used := false
	match state:
		State.FIELD:
			field.touch_down(point)
		State.LOCKER:
			locker.touch_down(point)
		State.EVENT:
			used = event.touch_down(point)
		State.PODIUM:
			used = podium.touch_down(point)
	if used:
		_finger = index


# Uygulama arka plana giderse ya da pencere odağı kaybolursa parmak bırakılmış sayılır
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if _finger != -1:
			_finger = -1
			event.cancel()
			podium.cancel()


# --- Gün akışı ---

## Gün başlar: kaydedilir (sonsuzda değil), şenlik alanı açılır; bugün açılan mekânların kurdelesi kopar.
## keep_done: kayıttan açılışta günün biten dalları korunur
func _start_day(index: int, endless_mode: bool, keep_done: bool = false) -> void:
	run_id += 1
	_finger = -1
	day = clampi(index, 0, Settings.DAYS.size() - 1)
	endless = endless_mode
	day_info = Settings.day_info(day, endless)
	if not keep_done:
		done_today = []
		day_ranks = {}
	done_today = done_today.filter(func(id: String) -> bool: return day_info["events"].has(id))
	for id: String in day_ranks.keys():
		if not done_today.has(id):
			day_ranks.erase(id)
	field.ranks = day_ranks
	field.relay_open = endless
	field.setup(day_info["events"], done_today, Settings.open_venues(day, endless))
	if endless:
		field.stars.set_current(Settings.DAYS.size())
	else:
		field.stars.set_current(day)
		_save()
	_show("field")
	state = State.FIELD
	var opened := Settings.opened_today(day) if not endless and done_today.is_empty() else ([] as Array[String])
	if not opened.is_empty():
		state = State.TRANSITION
		var my_run := run_id
		field.opening.clear()
		for id in opened:
			field.opening[id] = 0.0
		await get_tree().create_timer(0.5).timeout
		if my_run != run_id:
			field.opening.clear()
			return
		await field.open_venues(opened)
		if my_run != run_id:
			return
		state = State.FIELD
	if done_today.size() >= day_info["events"].size():
		_finish_day()


# Şenlik alanında açık bir mekâna dokunuldu: soyunma odası (düdükte o dalın simgesi). Günün dalı değilse ya da bugün
# bittiyse serbest oyun: günün düzeyinde oynanır, albüm ve rekor sayılır, günü ilerletmez (_on_podium_finished)
func _on_venue(id: String) -> void:
	if state != State.FIELD:
		return
	event_id = id
	event = events[id]
	locker.next_event = id
	await _fade_to("locker")
	locker.open(athlete_id, kit)
	state = State.LOCKER


## Bir dalı doğrudan açar (geliştirme ve testler için): şenlik alanından soyunma odasını atlar
func play_event(id: String) -> void:
	event_id = id
	event = events[id]
	await _fade_to("event")
	_start_event()


# Soyunma odasında düdük: seçim kaydedilir, dal başlar
func _on_ready(animal_id: String, new_kit: Dictionary) -> void:
	if state != State.LOCKER:
		return
	athlete_id = animal_id
	kit = new_kit
	_save()
	await _fade_to("event")
	_start_event()


func _to_locker() -> void:
	_finger = -1
	await _fade_to("locker")
	locker.next_event = event_id
	locker.open(athlete_id, kit)
	state = State.LOCKER


func _to_field() -> void:
	_finger = -1
	await _fade_to("field")
	state = State.FIELD


func _start_event() -> void:
	run_id += 1
	event.record = record_value(event_id)
	event.start(athlete_id, kit, int(day_info.get("level", 0)))
	SesYoneticisi.muzik(Settings.EVENTS[event_id]["music"], self)
	state = State.EVENT


# Dal bitti: rekor mu, kaydedilir; tören başlar
func _on_event_finished(result: Dictionary) -> void:
	var value: float = result["value"]
	last_rank = clampi(int(result.get("rank", 1)), 1, Settings.RANK_PARTICIPATION)
	var is_record: bool = Settings.EVENTS[event_id]["record"] and value > record_value(event_id)
	if is_record:
		records[event_id] = {"deger": value, "hayvan": athlete_id}
		_save()
	_finger = -1
	await _fade_to("podium")
	podium.start(athlete_id, kit, is_record, last_rank)
	state = State.PODIUM


# Madalya takıldı: 1-3. olunca dal bugün bitti sayılır (katılım rozetinde dal açık kalır, yeniden denenir); şenlik
# alanına dönülür, madalya albüme uçar; iki dal da bittiyse gün sonu
func _on_podium_finished() -> void:
	var awarded := Settings.EVENT_ORDER.has(event_id) and last_rank < Settings.RANK_PARTICIPATION
	if awarded:
		album.add(athlete_id, event_id, last_rank)
		_save_album()
	var won := last_rank < Settings.RANK_PARTICIPATION
	if won and day_info["events"].has(event_id) and not done_today.has(event_id):
		done_today.append(event_id)
		day_ranks[event_id] = last_rank
		if not endless:
			_save()
	field.setup(day_info["events"], done_today, Settings.open_venues(day, endless))
	await _to_field()
	if awarded:
		_fly_medal(athlete_id, event_id, last_rank)
	if done_today.size() >= day_info["events"].size():
		if awarded:
			var my_run := run_id
			await get_tree().create_timer(1.4).timeout
			if my_run != run_id:
				return
		_finish_day()


# Gün bitti: gün yıldızı dolar, konfeti; sonra yeni gün (son günden sonra final)
func _finish_day() -> void:
	run_id += 1
	var my_run := run_id
	state = State.CELEBRATING
	if not endless:
		field.stars.complete(day)
	sounds.play("gun_sonu")
	effects.confetti(90)
	await get_tree().create_timer(Settings.DAY_END_TIME).timeout
	if my_run != run_id:
		return
	_next_day()


func _next_day() -> void:
	if not endless and day >= Settings.DAYS.size() - 1:
		_finale()
		return
	await _fade_to("field")
	_start_day(day + 1 if not endless else 0, endless)


# Son gün de bitti: kapanış töreni (bütün sporcular sahnede dans eder), büyük kutlama, sonra ortak final ekranı
func _finale() -> void:
	field.stars.celebrate_all()
	await _fade_to("podium")
	state = State.CELEBRATING
	var my_run := run_id
	podium.closing(athlete_id, kit)
	sounds.play("final")
	effects.finale(200.0)
	await get_tree().create_timer(Settings.CLOSING_TIME).timeout
	if my_run != run_id:
		return
	_oyun_bitti(false)


# Geliştirici kısayolu (F9): bugünün dalları biter (şenlik alanında ya da soyunma odasında)
func _dev_finish_day() -> void:
	if state != State.FIELD and state != State.LOCKER:
		return
	done_today = day_info["events"].duplicate()
	field.setup(day_info["events"], done_today, Settings.open_venues(day, endless))
	if state == State.LOCKER:
		await _to_field()
	_finish_day()


# --- Madalya albümü ---

func _open_album() -> void:
	album.open()
	sounds.play("pop")
	SahneGecis.geri_yakalayici = _go_back


func _close_album() -> void:
	album.close()
	_finger = -1
	sounds.play("pop", 0.9)
	_set_back_capture(not field.visible)


func _on_medal_tapped(animal: String) -> void:
	sounds.set_voice(Settings.animal(animal))
	sounds.play("ses", randf_range(0.98, 1.06))


# Kazanılan madalya mekânın üstünde büyüyerek belirir, albüm düğmesine uçup küçülür
func _fly_medal(animal: String, id: String, rank: int = 1) -> void:
	var medal := AlbumMedal.new()
	medal.z_index = 36
	add_child(medal)
	medal.setup(animal, id, 110.0, true, rank)
	medal.position = field.to_global(field.venue_center(id))
	medal.scale = Vector2.ZERO
	var tween := medal.create_tween()
	tween.tween_interval(0.2)
	tween.tween_callback(sounds.play.bind("madalya"))
	tween.tween_property(medal, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.35)
	tween.tween_property(medal, "position", album.button_center, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(medal, "scale", Vector2.ONE * 0.3, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(medal.queue_free)


func _save_album() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	for key: String in album.stickers:
		config.set_value("album", key, album.sticker_rank(key.get_slice("_", 0), key.substr(key.find("_") + 1)))
	GuvenliKayit.save_config(config, SAVE_PATH)


## Dalın kayıtlı rekoru (yoksa -1)
func record_value(id: String) -> float:
	if not records.has(id):
		return -1.0
	return float(records[id].get("deger", -1.0))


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
	field.visible = view == "field"
	album.show_button = view == "field"
	locker.visible = view == "locker"
	podium.visible = view == "podium"
	for node: Node2D in events.values():
		node.visible = view == "event" and node == event
		if not node.visible:
			node.stop()
	if view != "podium":
		podium.stop()
	if view != "event" and SesYoneticisi.muzik_caliyor() != "":
		SesYoneticisi.muzik_durdur()          # dalın müziği yalnızca dalda (tören, şenlik alanı, soyunma odası sessiz)
	_set_back_capture(view != "field")


# --- Kayıt ---

func _load() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	day = clampi(int(config.get_value("ilerleme", "gun", 0)), 0, Settings.DAYS.size() - 1)
	var saved_done: Variant = config.get_value("ilerleme", "tamam", [])
	if saved_done is Array:
		done_today = saved_done.filter(func(id: Variant) -> bool: return id is String and Settings.EVENTS.has(id))
		var saved_ranks: Variant = config.get_value("ilerleme", "siralar", {})
		if saved_ranks is Dictionary:
			for id: Variant in saved_ranks:
				if id is String and saved_ranks[id] is int:
					day_ranks[id] = clampi(saved_ranks[id], 1, 3)
	var last: Variant = config.get_value("forma", "son", {})
	if last is Dictionary:
		if Settings.ANIMALS.has(last.get("hayvan", "")):
			athlete_id = last["hayvan"]
		kit = Kit.normalize(last)
	if config.has_section("album"):
		for key in config.get_section_keys("album"):
			var value: Variant = config.get_value("album", key, false)
			if value is int and value > 0:
				album.stickers[key] = clampi(value, 1, 3)
			elif value == true:
				album.stickers[key] = 1       # eski kayıt: altın
	if config.has_section("rekor"):
		for id in config.get_section_keys("rekor"):
			var value: Variant = config.get_value("rekor", id, {})
			if value is Dictionary and value.has("deger"):
				records[id] = value


func _save() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	if not endless:
		config.set_value("ilerleme", "gun", day)
		config.set_value("ilerleme", "tamam", done_today)
		config.set_value("ilerleme", "siralar", day_ranks)
	for id: String in records:
		config.set_value("rekor", id, records[id])
	var last := kit.duplicate()
	last["hayvan"] = athlete_id
	config.set_value("forma", "son", last)
	GuvenliKayit.save_config(config, SAVE_PATH)
