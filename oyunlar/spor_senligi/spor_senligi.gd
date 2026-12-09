extends Control
# Hayvan Spor Şenliği (SportsGame): 4-8 yaş, yatay ekran, hiç yazı yok, premium oyun (plan: kök ROADMAP.md 14. bölüm).
# Şimdiki hali (1. adım, iskelet): tek dal, Uzun atlama (dallar/uzun_atlama.gd): çocuk basılı tutunca sporcu koşup
# hızlanır, tahtada sıçrar, kuma iner; üç deneme. Sonra tören (kursu.gd): çocuk madalyayı sporcunun göğsüne sürükler,
# kutlama; rekor kırıldıysa rekor bayrağı. Kutlamadan sonra dal yeniden başlar. Sporcu şimdilik hep kedi.
# İleride: soyunma odası ve forma, öteki dallar, şenlik alanı, 12 gün, madalya albümü (ROADMAP 14. bölüm).
# Skor, süre, can, para yok; rakip sıralaması yok, her dalın sonunda madalya.
#
# Ayarlar ayarlar.gd'de. Dokunmayı bu script okur: aynı anda tek parmak (ikinci parmak yok sayılır), geri düğmesine
# düşen dokunuş düğmeye gider. Geri: ana menü.

const Settings := preload("res://oyunlar/spor_senligi/ayarlar.gd")
const LongJump := preload("res://oyunlar/spor_senligi/dallar/uzun_atlama.gd")
const Podium := preload("res://oyunlar/spor_senligi/kursu.gd")
const Effects := preload("res://oyunlar/spor_senligi/efektler.gd")
const Sounds := preload("res://oyunlar/spor_senligi/sesler.gd")
const HoldButton := preload("res://ortak/basili_geri_dugmesi.gd")
const SAVE_PATH := "user://spor_senligi.cfg"

enum State { EVENT, PODIUM, TRANSITION }

@export_enum("dikey", "yatay") var ekran_yonu: String = "yatay"

@onready var event: LongJump = $Event
@onready var podium: Podium = $Podium
@onready var effects: Effects = $Effects
@onready var fade: ColorRect = $Fade
@onready var back_button: HoldButton = $BackButton
@onready var sounds: Sounds = $Sounds

var state: State = State.TRANSITION
var athlete_id: String = "kedi"
var event_id: String = "uzun_atlama"
## Kayıtlı rekorlar: dal → {"deger": oran ya da sayı, "hayvan": rekoru kıran}
var records: Dictionary = {}
var run_id: int = 0                    # ekran değişince eski beklemeler devam etmesin

var _finger: int = -1


func _ready() -> void:
	for problem in Settings.problems():
		push_error("Hayvan Spor Şenliği ayarları: " + problem)
	back_button.completed.connect(SahneGecis.ana_menuye_don)
	for node in [event, podium]:
		node.sounds = sounds
		node.effects = effects
	event.finished.connect(_on_event_finished)
	podium.finished.connect(_on_podium_finished)
	fade.color.a = 0.0
	_load()
	_layout()
	EkranYardimcisi.degisince(_layout)
	get_viewport().size_changed.connect(_layout)
	_show("event")
	_start_event()
	IpucuEli.ekle(self, "spor_senligi", _ipucu)


# Başlangıç ipucu eli (durumu yalnızca okur): dalda dalın hareketi (uzun atlamada sporcuya basılı tut), törende
# madalyayı göğse sürükle
func _ipucu() -> Dictionary:
	if _finger != -1:
		return {}
	match state:
		State.EVENT:
			return event.hint()
		State.PODIUM:
			return podium.hint()
	return {}


# --- Yerleşim ---

func _layout() -> void:
	var screen := get_viewport_rect().size
	var area := EkranYardimcisi.tasarim_alani()
	for node in [event, podium]:
		node.position = area.position
		node.layout(Rect2(-area.position, screen))


# --- Dokunma ---

func _input(event_in: InputEvent) -> void:
	if SahneGecis.gecis_suruyor:
		return
	var touch := event_in as InputEventScreenTouch
	if touch:
		if back_button.handle_touch(touch):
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
	if drag and drag.index == _finger:
		match state:
			State.EVENT:
				event.touch_move(drag.position)
			State.PODIUM:
				podium.touch_move(drag.position)


func _touch_down(index: int, point: Vector2) -> void:
	var used := false
	match state:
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


# --- Akış ---

func _start_event() -> void:
	run_id += 1
	event.record = record_value(event_id)
	event.start(athlete_id)
	state = State.EVENT


# Dal bitti: rekor mu, kaydedilir; tören başlar
func _on_event_finished(result: Dictionary) -> void:
	var value: float = result["value"]
	var is_record := value > record_value(event_id)
	if is_record:
		records[event_id] = {"deger": value, "hayvan": athlete_id}
		_save()
	_finger = -1
	await _fade_to("podium")
	podium.start(athlete_id, is_record)
	state = State.PODIUM


func _on_podium_finished() -> void:
	_finger = -1
	await _fade_to("event")
	_start_event()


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
	event.visible = view == "event"
	podium.visible = view == "podium"
	if view != "event":
		event.stop()
	if view != "podium":
		podium.stop()


# --- Kayıt ---

func _load() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK or not config.has_section("rekor"):
		return
	for id in config.get_section_keys("rekor"):
		var value: Variant = config.get_value("rekor", id, {})
		if value is Dictionary and value.has("deger"):
			records[id] = value


func _save() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	for id: String in records:
		config.set_value("rekor", id, records[id])
	GuvenliKayit.save_config(config, SAVE_PATH)
