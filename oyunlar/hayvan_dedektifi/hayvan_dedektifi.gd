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
	if office.visible:
		SahneGecis.ana_menuye_don()
		return
	back_button.reset()                    # sahne değişmiyor: düğme yeniden çalışsın
	_go_back()


# Geri (düğme, Android geri tuşu, Escape): olay yeri / sıra / buluş → büro (vaka sürer); kutlamada yeni vaka hemen
func _go_back() -> void:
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
	if _finger != -1:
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
			_finger = -1
			var view := _view_node()
			if view:
				view.touch_up(touch.position)
		return
	var drag := event as InputEventScreenDrag
	if drag and drag.index == _finger:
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


# Eşya sahibine kavuştu: fotoğraf flaşı, kutlama, sonra yeni vaka
func _on_returned() -> void:
	state = State.CELEBRATING
	run_id += 1
	var my_run := run_id
	await get_tree().create_timer(0.6).timeout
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
	_set_back_capture(view != "office")


# --- Kayıt ---

func _load() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	day = clampi(int(config.get_value("ilerleme", "gun", 0)), 0, Settings.DAYS.size() - 1)
	case_index = clampi(int(config.get_value("ilerleme", "vaka", 0)), 0, Settings.CASES_PER_DAY - 1)


# Gün ve günün kaçıncı vakası (vaka başında; yarıda kalan vaka baştan açılır). Sonsuzda yazılmaz.
func _save() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("ilerleme", "gun", day)
	config.set_value("ilerleme", "vaka", case_index)
	GuvenliKayit.save_config(config, SAVE_PATH)
