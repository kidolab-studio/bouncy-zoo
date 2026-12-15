extends Control
# Hayvan Dedektifi (DetectiveGame): 4-8 yaş, yatay ekran, hiç yazı yok, premium oyun (plan: kök ROADMAP.md 17. bölüm).
# Bir vaka dört ekrandır:
#   büro (buro.gd: eşyasını kaybeden hayvan gelir, balonunda eşya; "yola çık" düğmesi)
#   → olay yeri (olay_yeri.gd: büyüteçle gizli ipuçlarını bul, örtüleri kaldır; kartlar üstteki şeride uçar)
#   → şüpheli sırası (supheli_sirasi.gd: ipucuna uyan hayvanlara dokun; uymayanlar banka oturur, tek hayvan kalır)
#   → buluş (bulus.gd: ödünç alan eşyayı çıkarır; çocuk eşyayı sahibine sürükler, ikisi dans eder).
# Sonra büroya dönülür, yeni vaka başlar. Bir gün iki vakadır (ayarlar.gd DAYS: şüpheli sayısı, ipucu türleri, yer);
# iki vaka bitince büroda gün sonu kutlaması (gün yıldızı dolar, baykuş dans eder), sonra yeni gün. 12. gün bitince
# büyük kutlama ve ortak final ekranı (OyunBitti; karakter: dedektif baykuş): gün seç, baştan oyna, sonsuz dedektiflik
# (her gün rastgele yer, 4-6 şüpheli, 2-3 ipucu), ana menü. İlerleme kaydedilir (gün ve günün kaçıncı vakası; sonsuzda
# değil). Geliştirici kısayolu: F9 bugünü bitirir.
# Koleksiyon: iz defteri (iz_defteri.gd; büronun sağ üstünde düğme): çözülen vakada bulunan ayak izi, tüy ve yiyecek
# ipuçları ödünç alanın sayfasına kaydedilir (büroya dönünce defter düğmesine uçar). Vaka panosu (pano.gd): çözülen
# son 8 vakanın fotoğrafı büronun duvarında; panoya dokununca büyük pano açılır. Defter ya da pano açıkken geri onu
# kapatır.
# Hırsızlık yok: eşyayı bir arkadaş ödünç almıştır. Skor, süre, can, para yok.
#
# Ayarlar ayarlar.gd'de. Dokunmayı bu script okur: aynı anda tek parmak (ikinci parmak yok sayılır), geri düğmesine
# düşen dokunuş düğmeye gider. Geri: olay yeri / şüpheli sırası / buluş → büro (vaka kaldığı yerden sürer) → ana menü
# (Android geri tuşu / Escape da).

const Settings := preload("res://oyunlar/hayvan_dedektifi/ayarlar.gd")
const Case := preload("res://oyunlar/hayvan_dedektifi/vaka.gd")
const Office := preload("res://oyunlar/hayvan_dedektifi/buro.gd")
const CrimeScene := preload("res://oyunlar/hayvan_dedektifi/olay_yeri.gd")
const Lineup := preload("res://oyunlar/hayvan_dedektifi/supheli_sirasi.gd")
const Reveal := preload("res://oyunlar/hayvan_dedektifi/bulus.gd")
const Strip := preload("res://oyunlar/hayvan_dedektifi/serit.gd")
const Book := preload("res://oyunlar/hayvan_dedektifi/iz_defteri.gd")
const Board := preload("res://oyunlar/hayvan_dedektifi/pano.gd")
const Clue := preload("res://oyunlar/hayvan_dedektifi/ipucu.gd")
const Effects := preload("res://oyunlar/hayvan_dedektifi/efektler.gd")
const Sounds := preload("res://oyunlar/hayvan_dedektifi/sesler.gd")
const HoldButton := preload("res://ortak/basili_geri_dugmesi.gd")
const TEX_CHARACTER: Texture2D = preload("res://oyunlar/hayvan_dedektifi/gorseller/kart_dedektif.svg")
const SAVE_PATH := "user://hayvan_dedektifi.cfg"

enum State { OFFICE, SCENE, LINEUP, REVEAL, TRANSITION, CELEBRATING }

@export_enum("dikey", "yatay") var ekran_yonu: String = "yatay"

@onready var office: Office = $Office
@onready var scene: CrimeScene = $Scene
@onready var lineup: Lineup = $Lineup
@onready var reveal: Reveal = $Reveal
@onready var strip: Strip = $Strip
@onready var book: Book = $Book
@onready var board: Board = $Board
@onready var effects: Effects = $Effects
@onready var flash: ColorRect = $Flash
@onready var fade: ColorRect = $Fade
@onready var back_button: HoldButton = $BackButton
@onready var sounds: Sounds = $Sounds

var state: State = State.TRANSITION
var day: int = 0                       # gün, 0'dan
var endless: bool = false
var case_index: int = 0                # günün kaçıncı vakası
var day_info: Dictionary = {}
var case: Dictionary = {}
## Vakanın vardığı ekran: "scene", "lineup", "reveal" (büroya dönülüp gelinince oradan sürer)
var phase: String = "scene"
var found: Array = []                  # olay yerinde bulunan ipuçları
var lifted: Array = []                 # kalkan örtüler
var run_id: int = 0                    # ekran değişince eski beklemeler devam etmesin
var rng := RandomNumberGenerator.new()

var _finger: int = -1
var _new_records: Array[Array] = []    # çözülen vakada dolan defter kayıtları: [hayvan, tür] (büroda uçar)


func _ready() -> void:
	for problem in Settings.problems():
		push_error("Hayvan Dedektifi ayarları: " + problem)
	rng.randomize()
	back_button.completed.connect(_on_back)
	for node in [office, scene, lineup, reveal]:
		node.sounds = sounds
		node.effects = effects
	office.go_pressed.connect(_on_go)
	scene.clue_found.connect(_on_clue_found)
	scene.all_found.connect(_on_all_found)
	lineup.clue_done.connect(_on_lineup_clue_done)
	lineup.wrong.connect(func(index: int) -> void: strip.pulse(index))
	lineup.solved.connect(_on_solved)
	reveal.returned.connect(_on_returned)
	office.board = board
	office.board_pressed.connect(_open_board)
	book.record_tapped.connect(_play_voice)
	book.page_turned.connect(func() -> void: sounds.play("pop", 1.2))
	board.photo_tapped.connect(_on_photo_tapped)
	fade.color.a = 0.0
	flash.color.a = 0.0
	_layout()
	EkranYardimcisi.degisince(_layout)
	get_viewport().size_changed.connect(_layout)
	_load()
	_start_day(day, false, case_index)
	OyunBitti.kisayol(self, _dev_finish_day)
	IpucuEli.ekle(self, "hayvan_dedektifi", _ipucu)
	if OyunBitti.tamamlandi_mi("hayvan_dedektifi"):
		_oyun_bitti(true)


func _exit_tree() -> void:
	_set_back_capture(false)


func _on_back() -> void:
	if book.shown or board.shown:
		back_button.reset()
		_close_overlays()
		return
	if office.visible:
		SahneGecis.ana_menuye_don()
		return
	back_button.reset()                    # sahne değişmiyor: düğme yeniden çalışsın
	_go_back()


# Geri (düğme, Android geri tuşu, Escape): olay yeri / sıra / buluş → büro (vaka sürer); kutlamada yeni vaka hemen
func _go_back() -> void:
	if book.shown or board.shown:
		_close_overlays()
		return
	match state:
		State.SCENE, State.LINEUP, State.REVEAL:
			_to_office(false)
		State.CELEBRATING:
			if office.visible:
				run_id += 1
				if not endless and day >= Settings.DAYS.size() - 1:
					_oyun_bitti(false)
				else:
					_next_day()
			else:
				_next_case()


func _set_back_capture(on: bool) -> void:
	if on:
		SahneGecis.geri_yakalayici = _go_back
	elif SahneGecis.geri_yakalayici.is_valid() and SahneGecis.geri_yakalayici.get_object() == self:
		SahneGecis.geri_yakalayici = Callable()


# Son gün bitti (ya da tamamlanmış oyun yeniden açıldı): ortak final ekranı
func _oyun_bitti(kisa: bool) -> void:
	OyunBitti.goster(self, {
		"ad": "hayvan_dedektifi", "karakter": TEX_CHARACTER, "bolum_sayisi": Settings.DAYS.size(), "kisa": kisa,
		"bolum_baslat": func(i: int) -> void: _restart_day(i, false),
		"bastan": func() -> void: _restart_day(0, false),
		"sonsuz": func() -> void: _restart_day(0, true),
	})


# Başlangıç ipucu eli (durumu yalnızca okur): büroda yola çık düğmesine dokun, olay yerinde örtüye dokun ya da
# büyüteci ipucuna sürükle, sırada ipucuna uyan hayvana dokun, buluşta eşyayı sahibine sürükle
func _ipucu() -> Dictionary:
	if _finger != -1 or book.shown or board.shown:
		return {}
	match state:
		State.OFFICE:
			return office.hint()
		State.SCENE:
			return scene.hint()
		State.LINEUP:
			return lineup.hint()
		State.REVEAL:
			return reveal.hint()
	return {}


# --- Yerleşim ---

func _layout() -> void:
	var screen := get_viewport_rect().size
	var area := EkranYardimcisi.tasarim_alani()
	var local := Rect2(-area.position, screen)
	for node in [office, scene, lineup, reveal]:
		node.position = area.position
		node.layout(local)
	strip.position = area.position
	strip.layout(local, EkranYardimcisi.kenar_payi(SIDE_RIGHT, 40.0))
	var r := Settings.BOOK_BUTTON_RADIUS
	book.layout(screen, area, Vector2(screen.x - EkranYardimcisi.kenar_payi(SIDE_RIGHT, 40.0) - r, 20.0 + r), r)
	board.layout(screen, area)


# --- Dokunma ---

func _input(event: InputEvent) -> void:
	if SahneGecis.gecis_suruyor:
		return
	var touch := event as InputEventScreenTouch
	if touch:
		if back_button.handle_touch(touch):
			return
		for overlay: Node2D in [book, board]:
			if overlay.shown:
				# Defter / pano açıkken dokunuşlar ona gider
				if touch.pressed and _finger == -1:
					_finger = touch.index
					overlay.press(touch.position)
				elif not touch.pressed and touch.index == _finger:
					_finger = -1
					overlay.release(touch.position)
				return
		if touch.pressed and _finger == -1 and state == State.OFFICE and book.button_contains(touch.position):
			_open_book()
			return
		if touch.pressed:
			if _finger == -1:
				_touch_down(touch.index, touch.position)
		elif touch.index == _finger:
			_finger = -1
			var view := _view_node()
			if view:
				view.touch_up(touch.position)
		return
	var drag := event as InputEventScreenDrag
	if drag and drag.index == _finger and not book.shown and not board.shown:
		var view := _view_node()
		if view:
			view.touch_move(drag.position)


func _touch_down(index: int, point: Vector2) -> void:
	var view := _view_node()
	if view and view.touch_down(point):
		_finger = index


func _view_node() -> Node2D:
	match state:
		State.OFFICE:
			return office
		State.SCENE:
			return scene
		State.LINEUP:
			return lineup
		State.REVEAL:
			return reveal
	return null


# Uygulama arka plana giderse ya da pencere odağı kaybolursa parmak bırakılmış sayılır
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if _finger != -1:
			_finger = -1
			for node in [scene, reveal]:
				node.cancel()


# --- Vaka akışı ---

## Gün başlar: büroda yeni vaka (first_case: kayıttan açılışta günün kaçıncı vakası)
func _start_day(index: int, endless_mode: bool, first_case: int = 0) -> void:
	run_id += 1
	_finger = -1
	day = clampi(index, 0, Settings.DAYS.size() - 1)
	endless = endless_mode
	case_index = clampi(first_case, 0, Settings.CASES_PER_DAY - 1)
	day_info = {}
	_new_case()
	_show("office")
	_update_stars()
	office.start(case, true)
	state = State.OFFICE


# Final ekranının düğmeleri: perdeyle gün açılır
func _restart_day(index: int, endless_mode: bool) -> void:
	await _fade_to("office")
	_start_day(index, endless_mode)


func _update_stars() -> void:
	office.stars.set_current(Settings.DAYS.size() if endless else day)
	office.stars.set_served(case_index, Settings.CASES_PER_DAY)


func _new_case() -> void:
	var last_owner: String = case.get("owner", "")
	if case_index == 0 or day_info.is_empty():
		day_info = Settings.day_info(day, endless, rng)
	if not endless:
		_save()
	case = Case.make_case(rng, day_info, case_index, last_owner)
	for problem in Case.problems(case, day_info["suspects"]):
		push_error("Hayvan Dedektifi vakası: " + problem)
	phase = "scene"
	found = []
	found.resize(case["clues"].size())
	found.fill(false)
	lifted = []
	lifted.resize(Settings.PLACES[case["place"]]["covers"].size())
	lifted.fill(false)
	strip.setup(case, found)


# Büroda yola çık: vakanın vardığı ekran açılır
func _on_go() -> void:
	if state != State.OFFICE:
		return
	await _fade_to(phase)
	match phase:
		"scene":
			scene.setup(case, found, lifted)
			state = State.SCENE
		"lineup":
			_start_lineup()
		"reveal":
			reveal.start(case)
			state = State.REVEAL


func _on_clue_found(index: int, at: Vector2) -> void:
	strip.fly(index, at)


# Bütün ipuçları bulundu: kısa bir beklemeden sonra şüpheli sırası
func _on_all_found() -> void:
	run_id += 1
	var my_run := run_id
	await get_tree().create_timer(Settings.FOUND_PAUSE).timeout
	if my_run != run_id or state != State.SCENE:
		return
	phase = "lineup"
	await _fade_to("lineup")
	_start_lineup()


func _start_lineup() -> void:
	lineup.start(case)
	strip.used = 0
	strip.active = 0
	state = State.LINEUP


func _on_lineup_clue_done(index: int) -> void:
	strip.used = index + 1
	strip.active = index + 1 if index + 1 < case["clues"].size() else -1


# Tek hayvan kaldı: buluş
func _on_solved(_borrower: String) -> void:
	run_id += 1
	var my_run := run_id
	await get_tree().create_timer(Settings.SOLVED_PAUSE).timeout
	if my_run != run_id or state != State.LINEUP:
		return
	phase = "reveal"
	await _fade_to("reveal")
	reveal.start(case)
	state = State.REVEAL


# Eşya sahibine kavuştu: fotoğraf flaşı (fotoğraf panoya), defter kayıtları, kutlama, sonra yeni vaka
func _on_returned() -> void:
	state = State.CELEBRATING
	board.add(case)
	for k in case["clues"].size():
		var kind: String = case["clues"][k]["kind"]
		if found[k] and book.add(case["borrower"], kind):
			_new_records.append([case["borrower"], kind])
	_save_collection()
	run_id += 1
	var my_run := run_id
	await get_tree().create_timer(Settings.PHOTO_DELAY).timeout
	if my_run != run_id:
		return
	sounds.play("flas")
	var tween := create_tween()
	tween.tween_property(flash, "color:a", 0.85, 0.06)
	tween.tween_property(flash, "color:a", 0.0, 0.45)
	await get_tree().create_timer(Settings.RETURN_PARTY_TIME).timeout
	if my_run != run_id:
		return
	_next_case()


# Vaka bitti: günün sıradaki vakası, gün bittiyse büroda gün sonu (son günden sonra final)
func _next_case() -> void:
	run_id += 1
	case_index += 1
	if case_index >= Settings.CASES_PER_DAY:
		_finish_day()
		return
	_new_case()
	await _fade_to("office")
	_update_stars()
	office.start(case, true)
	state = State.OFFICE
	_fly_records()


# Gün bitti: büroda gün yıldızı dolar, baykuş dans eder, konfeti; sonra yeni gün
func _finish_day() -> void:
	await _fade_to("office")
	office.stop()
	run_id += 1
	var my_run := run_id
	state = State.CELEBRATING
	office.stars.set_served(Settings.CASES_PER_DAY, Settings.CASES_PER_DAY)
	if not endless and day >= Settings.DAYS.size() - 1:
		_finale()
		return
	if not endless:
		office.stars.complete(day)
	_fly_records()
	office.celebrate()
	sounds.play("gun_sonu")
	effects.confetti(90)
	await get_tree().create_timer(Settings.DAY_END_TIME).timeout
	if my_run != run_id:
		return
	_next_day()


func _next_day() -> void:
	_start_day(day + 1 if not endless else 0, endless)


# Son gün de bitti: büyük kutlama (bütün yıldızlar, final sesi, konfeti), sonra ortak final ekranı
func _finale() -> void:
	var my_run := run_id
	office.stars.celebrate_all()
	office.celebrate(7)
	sounds.play("final")
	effects.finale(200.0)
	await get_tree().create_timer(Settings.FINALE_TIME).timeout
	if my_run != run_id:
		return
	_oyun_bitti(false)


# Geliştirici kısayolu (F9): bugünün vakaları biter (büroda ya da bir vakanın ortasında)
func _dev_finish_day() -> void:
	if state == State.TRANSITION or state == State.CELEBRATING:
		return
	case_index = Settings.CASES_PER_DAY
	_finish_day()


func _to_office(fresh: bool) -> void:
	_finger = -1
	await _fade_to("office")
	office.start(case, fresh)
	state = State.OFFICE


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
	scene.visible = view == "scene"
	lineup.visible = view == "lineup"
	reveal.visible = view == "reveal"
	strip.visible = view != "office"
	scene.set_process(scene.visible)
	if view != "office":
		office.stop()
	if view != "lineup":
		lineup.stop()
		strip.active = -1
	if view != "reveal":
		reveal.stop()
	book.show_button = view == "office"
	_set_back_capture(view != "office")


# --- İz defteri ve vaka panosu ---

func _open_book() -> void:
	book.open()
	sounds.play("pop")
	SahneGecis.geri_yakalayici = _go_back


func _open_board() -> void:
	if state != State.OFFICE or board.cases.is_empty():
		return
	board.open()
	sounds.play("pop")
	SahneGecis.geri_yakalayici = _go_back


func _close_overlays() -> void:
	book.close()
	board.close()
	_finger = -1
	sounds.play("pop", 0.9)
	_set_back_capture(not office.visible)


func _play_voice(animal: String) -> void:
	sounds.set_voice(Settings.animal(animal))
	sounds.play("ses", randf_range(0.98, 1.06))


# Fotoğrafa dokununca önce sahibi, sonra ödünç alan sesini çıkarır
func _on_photo_tapped(owner_id: String, borrower_id: String) -> void:
	_play_voice(owner_id)
	await get_tree().create_timer(0.45).timeout
	if board.shown:
		_play_voice(borrower_id)


# Çözülen vakada dolan defter kayıtları ekranın ortasından defter düğmesine uçar
func _fly_records() -> void:
	var records := _new_records.duplicate()
	_new_records.clear()
	for k in records.size():
		var record: Array = records[k]
		var icon := Node2D.new()
		icon.z_index = 36
		icon.draw.connect(func() -> void:
			Cizim.daire(icon, Vector2.ZERO, 50.0, Color("3b2f6b"))
			Cizim.daire(icon, Vector2.ZERO, 46.0, Color("fffdf6"))
			Clue.draw_clue(icon, record[1], Settings.trait_of(record[0], record[1]), Vector2.ZERO, 66.0))
		add_child(icon)
		icon.position = get_viewport_rect().size / 2.0 + Vector2((k - (records.size() - 1) / 2.0) * 120.0, 0)
		icon.scale = Vector2.ZERO
		var tween := icon.create_tween()
		tween.tween_interval(0.3 + k * 0.2)
		tween.tween_callback(sounds.play.bind("bulundu", 1.2))
		tween.tween_property(icon, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_interval(0.4)
		tween.tween_property(icon, "position", book.button_center, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(icon, "scale", Vector2.ONE * 0.3, 0.55)
		tween.tween_callback(icon.queue_free)


func _save_collection() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	for key: String in book.records:
		config.set_value("defter", key, true)
	config.set_value("pano", "vakalar", board.cases)
	GuvenliKayit.save_config(config, SAVE_PATH)


# --- Kayıt ---

func _load() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	day = clampi(int(config.get_value("ilerleme", "gun", 0)), 0, Settings.DAYS.size() - 1)
	case_index = clampi(int(config.get_value("ilerleme", "vaka", 0)), 0, Settings.CASES_PER_DAY - 1)
	if config.has_section("defter"):
		for key in config.get_section_keys("defter"):
			if config.get_value("defter", key, false) == true:
				book.records[key] = true
	var saved: Variant = config.get_value("pano", "vakalar", [])
	if saved is Array:
		for entry: Variant in saved:
			if entry is Dictionary and Settings.ANIMALS.has(entry.get("owner", "")) and Settings.ANIMALS.has(entry.get("borrower", "")) \
					and Settings.ITEMS.has(entry.get("item", "")) and board.cases.size() < board.MAX_CASES:
				board.cases.append(entry)


# Gün ve günün kaçıncı vakası (vaka başında; yarıda kalan vaka baştan açılır). Sonsuzda yazılmaz.
func _save() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("ilerleme", "gun", day)
	config.set_value("ilerleme", "vaka", case_index)
	GuvenliKayit.save_config(config, SAVE_PATH)
