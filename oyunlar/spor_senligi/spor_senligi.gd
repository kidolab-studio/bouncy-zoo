extends Control
# Hayvan Spor Şenliği (SportsGame): 4-8 yaş, yatay ekran, hiç yazı yok, premium oyun (plan: kök ROADMAP.md 14. bölüm).
# Şimdiki hali (4. adım): soyunma odası (soyunma_odasi.gd): çocuk 10 hayvandan sporcuyu seçer, formasını giydirir
# (renk, desen, amblem, aksesuar; forma.gd), düdüğe basar. Dallar (dallar/; her biri ayrı bir dokunma hareketi):
# çuval yarışı (dokun, ritim), uzun atlama (basılı tut / bırak), yüzme (sol-sağ sırayla), basket (sürükle-fırlat),
# bisiklet (pedalın çevresinde daire çiz), kayak (yukarı-aşağı sürükleyerek kapılardan geç).
# Şenlik alanı gelene kadar dallar ayarlar.gd EVENT_ORDER sırasıyla gelir (düdükte sıradaki dalın simgesi). Dal bitince
# tören (kursu.gd): çocuk madalyayı sporcunun göğsüne sürükler, kutlama; rekor kırıldıysa rekor bayrağı. Kutlamadan
# sonra soyunma odasına dönülür (son seçimle). İleride: şenlik alanı, 12 gün, bayrak koşusu, madalya albümü.
# Skor, süre, can, para yok; rakip sıralaması yok, her dalın sonunda madalya.
#
# Ayarlar ayarlar.gd'de. Dokunmayı bu script okur: aynı anda tek parmak (ikinci parmak yok sayılır), geri düğmesine
# düşen dokunuş düğmeye gider. Geri: dal ya da tören → soyunma odası (dal iptal, madalya yok) → ana menü (Android geri
# tuşu / Escape da).

const Settings := preload("res://oyunlar/spor_senligi/ayarlar.gd")
## Dalların script'leri (ayarlar.gd EVENTS ile aynı adlar)
const EVENT_SCRIPTS := {
	"cuval": preload("res://oyunlar/spor_senligi/dallar/cuval.gd"),
	"uzun_atlama": preload("res://oyunlar/spor_senligi/dallar/uzun_atlama.gd"),
	"yuzme": preload("res://oyunlar/spor_senligi/dallar/yuzme.gd"),
	"basket": preload("res://oyunlar/spor_senligi/dallar/basket.gd"),
	"bisiklet": preload("res://oyunlar/spor_senligi/dallar/bisiklet.gd"),
	"kayak": preload("res://oyunlar/spor_senligi/dallar/kayak.gd"),
}
const Podium := preload("res://oyunlar/spor_senligi/kursu.gd")
const Locker := preload("res://oyunlar/spor_senligi/soyunma_odasi.gd")
const Kit := preload("res://oyunlar/spor_senligi/forma.gd")
const Effects := preload("res://oyunlar/spor_senligi/efektler.gd")
const Sounds := preload("res://oyunlar/spor_senligi/sesler.gd")
const HoldButton := preload("res://ortak/basili_geri_dugmesi.gd")
const SAVE_PATH := "user://spor_senligi.cfg"

enum State { LOCKER, EVENT, PODIUM, TRANSITION }

@export_enum("dikey", "yatay") var ekran_yonu: String = "yatay"

@onready var locker: Locker = $Locker
@onready var podium: Podium = $Podium
@onready var effects: Effects = $Effects
@onready var fade: ColorRect = $Fade
@onready var back_button: HoldButton = $BackButton
@onready var sounds: Sounds = $Sounds

var state: State = State.TRANSITION
var athlete_id: String = Settings.DEFAULT_ATHLETE
var kit: Dictionary = Settings.DEFAULT_KIT.duplicate()   # sporcunun forması (son seçim kaydedilir)
var events: Dictionary = {}            # dal → düğümü (dallar/)
var event: Node2D                      # şu anki dal
var event_id: String = ""
var event_index: int = 0                # EVENT_ORDER'da sıradaki dal
## Kayıtlı rekorlar: dal → {"deger": oran ya da sayı, "hayvan": rekoru kıran}
var records: Dictionary = {}
var run_id: int = 0                    # ekran değişince eski beklemeler devam etmesin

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
	for node in [locker, podium] + events.values():
		node.sounds = sounds
		node.effects = effects
	podium.finished.connect(_on_podium_finished)
	locker.ready_pressed.connect(_on_ready)
	fade.color.a = 0.0
	_load()
	_layout()
	EkranYardimcisi.degisince(_layout)
	get_viewport().size_changed.connect(_layout)
	_show("locker")
	locker.next_event = next_event()
	locker.open(athlete_id, kit)
	state = State.LOCKER
	IpucuEli.ekle(self, "spor_senligi", _ipucu)


func _exit_tree() -> void:
	_set_back_capture(false)


func _on_back() -> void:
	if locker.visible:
		SahneGecis.ana_menuye_don()
		return
	back_button.reset()                    # sahne değişmiyor: düğme yeniden çalışsın
	_go_back()


# Dalda ve törende geri (düğme, Android geri tuşu, Escape): soyunma odasına; dal iptal olur, madalya verilmez
func _go_back() -> void:
	if state == State.EVENT or state == State.PODIUM:
		_to_locker()


func _set_back_capture(on: bool) -> void:
	if on:
		SahneGecis.geri_yakalayici = _go_back
	elif SahneGecis.geri_yakalayici.is_valid() and SahneGecis.geri_yakalayici.get_object() == self:
		SahneGecis.geri_yakalayici = Callable()


# Başlangıç ipucu eli (durumu yalnızca okur): soyunma odasında düdüğe dokun, dalda dalın hareketi (çuvalda sporcuya
# dokun, uzun atlamada basılı tut, yüzmede sol-sağ, baskette topu potaya doğru sürükle, bisiklette pedalın çevresinde
# daire, kayakta kayakçıyı kapının yüksekliğine sürükle), törende madalyayı göğse sürükle
func _ipucu() -> Dictionary:
	if _finger != -1:
		return {}
	match state:
		State.LOCKER:
			return locker.hint()
		State.EVENT:
			return event.hint()
		State.PODIUM:
			return podium.hint()
	return {}


# --- Yerleşim ---

func _layout() -> void:
	var screen := get_viewport_rect().size
	var area := EkranYardimcisi.tasarim_alani()
	var local := Rect2(-area.position, screen)
	for node in [podium] + events.values():
		node.position = area.position
		node.layout(local)
	locker.position = area.position
	locker.layout(local, EkranYardimcisi.kenar_payi(SIDE_RIGHT, 40.0))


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


# --- Akış ---

## Sıradaki dal (şenlik alanı gelene kadar EVENT_ORDER sırasıyla)
func next_event() -> String:
	return Settings.EVENT_ORDER[event_index % Settings.EVENT_ORDER.size()]


## Sıradaki dalı seçer (geliştirme ve testler için)
func choose_event(id: String) -> void:
	event_index = maxi(Settings.EVENT_ORDER.find(id), 0)
	locker.next_event = next_event()


# Soyunma odasında düdük: seçim kaydedilir, sıradaki dal başlar
func _on_ready(animal_id: String, new_kit: Dictionary) -> void:
	if state != State.LOCKER:
		return
	athlete_id = animal_id
	kit = new_kit
	_save()
	event_id = next_event()
	event_index += 1
	event = events[event_id]
	await _fade_to("event")
	_start_event()


func _to_locker() -> void:
	_finger = -1
	await _fade_to("locker")
	locker.next_event = next_event()
	locker.open(athlete_id, kit)
	state = State.LOCKER


func _start_event() -> void:
	run_id += 1
	event.record = record_value(event_id)
	event.start(athlete_id, kit)
	state = State.EVENT


# Dal bitti: rekor mu, kaydedilir; tören başlar
func _on_event_finished(result: Dictionary) -> void:
	var value: float = result["value"]
	var is_record: bool = Settings.EVENTS[event_id]["record"] and value > record_value(event_id)
	if is_record:
		records[event_id] = {"deger": value, "hayvan": athlete_id}
		_save()
	_finger = -1
	await _fade_to("podium")
	podium.start(athlete_id, kit, is_record)
	state = State.PODIUM


func _on_podium_finished() -> void:
	_to_locker()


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
	locker.visible = view == "locker"
	podium.visible = view == "podium"
	for node: Node2D in events.values():
		node.visible = view == "event" and node == event
		if not node.visible:
			node.stop()
	if view != "podium":
		podium.stop()
	_set_back_capture(view != "locker")


# --- Kayıt ---

func _load() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	var last: Variant = config.get_value("forma", "son", {})
	if last is Dictionary:
		if Settings.ANIMALS.has(last.get("hayvan", "")):
			athlete_id = last["hayvan"]
		kit = Kit.normalize(last)
	if not config.has_section("rekor"):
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
	var last := kit.duplicate()
	last["hayvan"] = athlete_id
	config.set_value("forma", "son", last)
	GuvenliKayit.save_config(config, SAVE_PATH)
