extends SceneTree
# Hayvan İnşaatçıları oynanış testi (pencereli). Proje kökünden:
#   godot --path . --fixed-fps 60 --resolution 1280x720 -s res://oyunlar/hayvan_insaatcilari/testler/oynanis_testi.gd -- <klasör>
# Oyun henüz menüde olmadığı için menü açıldıktan sonra SahneGecis ile açılır. Denetler:
#   - ayarlar.gd problems() boş; ekran yatay; kayıt yokken harita açılır, 1. gün, bugünün hayvanı (kedi) arsasında
#     bekler; boş arsaya dokunmak bir şey yapmaz; bugünün arsasına dokununca şantiye açılır, sipariş günün tanımına uygun;
#   - 1. gün tuğla ev baştan sona: boşluğa bırakılan alet rafa döner; kaz, temel; tuğla deseninin ilk birimi hazır,
#     rafta desenin renkleri ve çeldiriciler, önce yanlış renk (sıra eklenmez), sonra deseni tamamla; pencereler (önce
#     yanlış şekil; balondaki kadar yuva); kapı (önce yanlış boy); çatı (önce yanlış şekil, sonra vinçle); boya (önce
#     yanlış renk); alet parmaktayken ikinci parmak bir şey yapmaz; ev bitince ışıklar yanar, harita döner, ev
#     arsasında, gün yıldızı dolar, 2. gün kaydedilir;
#   - 2. gün kütük ev (ayı): kaz, temel, kütük yığını (önce yanlış kat sayısı), çivileri çekiçle çak (çekici çiviye
#     indir, kaldır, yeniden indir; bir çiviye dokunarak da), kapı, çatı; haritada yapılmış eve dokununca ev zıplar;
#   - 3. gün ahır (inek): çukur hazır başlar; temel dökülünce çift dokunuşlu geri haritaya döner, arsaya yeniden
#     dokununca ev kaldığı yerden sürer; üç panel, çiviler (dokunarak), kapı, duvarı boya (önce yanlış renk), çatı;
#   - son gün F9 (geliştirici kısayolu) ile bitince final ekranı (OyunBitti) açılır, oyun tamamlandı sayılır; "sonsuz"
#     sonsuz kasabayı başlatır (kayıtlı gün değişmez), F9 ile yeni sonsuz gün gelir; evler kayıtta;
#   - haritada çift dokunuşlu geri: ana menü.
# <klasör> içine ekran görüntüleri kaydeder. Kullanıcının kayıtları ve tamamlanma bilgisi yedeklenip geri yazılır.

const Settings := preload("res://oyunlar/hayvan_insaatcilari/ayarlar.gd")
const Order := preload("res://oyunlar/hayvan_insaatcilari/siparis.gd")
const GAME_SCENE := "res://oyunlar/hayvan_insaatcilari/hayvan_insaatcilari.tscn"
const MENU_SCENE := "res://ana_menu/ana_menu.tscn"
const SAVE := "user://hayvan_insaatcilari.cfg"
const SAVES := ["user://hayvan_insaatcilari.cfg", "user://hayvan_insaatcilari.cfg.bak", "user://ipucu_eli.cfg"]

var out := ""
var game: Node
var _fails := 0
var _backups := {}
var _bitmisti := false


func _check(condition: bool, message: String) -> void:
	if not condition:
		_fails += 1
		printerr("HATA: " + message)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else OS.get_user_data_dir()
	_bitmisti = OyunBitti.tamamlandi_mi("hayvan_insaatcilari")
	OyunBitti.sifirla("hayvan_insaatcilari")
	for path in SAVES:
		if FileAccess.file_exists(path):
			_backups[path] = FileAccess.get_file_as_bytes(path)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(Settings.problems().is_empty(), "ayarlar: %s" % ", ".join(Settings.problems()))
	await _open()
	if game != null:
		_check(root.content_scale_size == Vector2i(1280, 720), "ekran yatay değil: %s" % root.content_scale_size)
		await _first_map()
		await _brick_house()
		await _log_house()
		await _barn()
		await _finale_and_endless()
		await _back_to_menu()
	_finish()


func _finish() -> void:
	if _bitmisti:
		OyunBitti.tamamla("hayvan_insaatcilari")
	else:
		OyunBitti.sifirla("hayvan_insaatcilari")
	for path in SAVES:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		if _backups.has(path):
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_buffer(_backups[path])
			file.close()
	print("hayvan_insaatcilari oynanis_testi: " + ("TAMAM" if _fails == 0 else "%d hata" % _fails))
	quit(1 if _fails > 0 else 0)


func _open() -> void:
	var menu: Node = load(MENU_SCENE).instantiate()
	root.add_child(menu)
	current_scene = menu
	await _frames(90)
	root.get_node("SahneGecis").sahne_degistir(GAME_SCENE)
	for k in 400:
		await process_frame
		if current_scene and current_scene.scene_file_path == GAME_SCENE and not root.get_node("SahneGecis").gecis_suruyor:
			break
	_check(current_scene != null and current_scene.scene_file_path == GAME_SCENE, "oyun açılmadı")
	if current_scene and current_scene.has_method("_start_day"):
		game = current_scene
	else:
		_check(false, "oyun script'i yüklenemedi")


func _saved() -> ConfigFile:
	var config := ConfigFile.new()
	config.load(SAVE)
	return config


# Haritada bugünün arsasına dokunur, şantiye açılır; sipariş günün tanımına uygun
func _start(who: String) -> Dictionary:
	await _wait_map()
	_check(game.town.today == who, "bugünün hayvanı %s olmalıydı: %s" % [who, game.town.today])
	_tap(game.town.lot_center(who))
	await _wait_playing()
	_check(game.site.visible and not game.town.visible, "şantiye açılmadı")
	var order: Dictionary = game.order
	_check(order["animal"] == who and order["building"] == Settings.building_of(who), "%s evi başlamadı" % who)
	_check(Order.problems(order).is_empty(), "sipariş: %s" % ", ".join(Order.problems(order)))
	if not game.endless:
		_check(int(order["choices"]) == int(Settings.DAYS[game.day]["choices"]), "seçenek sayısı günün tanımına uymuyor")
	_check(game.bubble.shown, "sipariş balonu açılmadı")
	return order


# Kayıt yokken harita: 1. gün, kedi bekler; boş arsaya dokunmak bir şey yapmaz
func _first_map() -> void:
	await _wait_map()
	_check(game.day == 0 and not game.endless, "kayıt yokken 1. gün açılmadı")
	_check(game.town.today == Settings.DAYS[0]["animal"], "1. günün hayvanı arsasında değil")
	_check(game.stars.current == 0, "gün yıldızı yanlış")
	await _frames(40)
	await _shot("00_harita")
	_tap(game.town.lot_center("okul"))
	await _frames(20)
	_check(game.state == game.State.MAP and not game.site.visible, "boş arsaya dokununca harita değişti")


# --- Tuğla ev ---

func _brick_house() -> void:
	var order := await _start("kedi")
	await _shot("01_baslangic")
	var b: Node2D = game.building
	# Boşluğa bırakılan alet rafa döner
	await _grab_to("kepce", Vector2(b.global_position.x, 200.0))
	_touch(_finger_for(Vector2(b.global_position.x, 200.0)), false, 0)
	await _frames(30)
	_check(not game.tool.active and game.step == 0 and is_equal_approx(b.dig, 0.0), "boşluğa bırakılan kepçe bir şey yaptı")
	await _rub("kepce", b.pit_global(), "02_kazi")
	_check(b.dig >= 1.0 and game.step == 1, "çukur kazılmadı")
	await _wait_playing()
	await _hold_at("mikser", b.pit_global() + Vector2(0, -b.unit() * 0.6), "03_beton")
	_check(b.found >= 1.0 and game.step == 2, "temel dökülmedi")
	await _wait_playing()
	# Tuğla deseni: ilk birim hazır, rafta desenin bütün renkleri
	var prefill := int(order["prefill"])
	_check(b.rows == order["pattern"].slice(0, prefill), "desenin ilk birimi hazır gelmedi: %s" % [b.rows])
	for color: String in order["pattern"]:
		_check(game.tray.items.has("tugla_" + color), "rafta desenin rengi yok: %s" % color)
	_check(game.tray.items.size() >= Settings.choice_count(order, "pattern"), "rafta seçenek az")
	await _frames(30)
	await _shot("04_desen")
	await _wrong_drop(b.next_row_global(), func() -> int: return b.rows.size())
	for k in range(prefill, Settings.WALL_ROWS):
		await _drop(game._right_tool(), b.next_row_global())
		await _frames(10)
	_check(b.rows == order["pattern"], "tuğla sıraları siparişe uymuyor: %s" % [b.rows])
	await _wait_playing()
	# Pencereler (alet parmaktayken ikinci parmak bir şey yapmaz)
	_check(game.tray.items.size() == Settings.choice_count(order, "window"), "pencere seçenekleri eksik: %s" % [game.tray.items])
	await _grab_to(game.tray.items[0], Vector2(b.global_position.x, 200.0))
	_touch(_slot_of(game.tray.items[0]), true, 1)
	await _frames(5)
	_check(game._finger == 0, "ikinci parmak aleti aldı")
	_touch(_slot_of(game.tray.items[0]), false, 1)
	_touch(_finger_for(Vector2(b.global_position.x, 200.0)), false, 0)
	await _frames(30)
	await _wrong_drop(b.window_global(b.free_window()), func() -> int: return b.window_slots.size())
	for k in int(order["windows"]):
		await _drop(game._right_tool(), b.window_global(b.free_window()))
		await _frames(10)
	_check(b.window_slots.size() == int(order["windows"]), "pencereler takılmadı")
	await _wait_playing()
	await _door(b, order)
	await _roof(b, order, true)
	# Boya (önce yanlış renk)
	var wrong := _wrong_id()
	await _rub(wrong, b.roof_center_global(), "", 80)
	_check(is_zero_approx(b.paint) and game.step < game.steps.size(), "yanlış renk boyadı")
	await _rub(game._right_tool(), b.roof_center_global(), "07_boya")
	_check(b.paint >= 1.0, "çatı boyanmadı")
	await _house_done(b, "08_tugla_bitti")


func _door(b: Node2D, order: Dictionary) -> void:
	_check(game.tray.items.has("kapi_" + Settings.DOOR_SIZES[order["animal"]]), "hayvanın kapısı rafta yok")
	await _wrong_drop(b.door_base_global(), func() -> int: return 0 if b.door == "" else 1)
	await _drop(game._right_tool(), b.door_base_global())
	_check(b.door == order["door"], "kapı takılmadı")
	await _wait_playing()


func _roof(b: Node2D, order: Dictionary, shot: bool) -> void:
	await _wrong_drop(b.roof_global(), func() -> int: return 0 if b.roof == "" else 1)
	var id: String = game._right_tool()
	await _grab_to(id, b.roof_global() + Vector2(-80, -120))
	if shot:
		await _shot("06_vinc")
	await _drop(id, b.roof_global(), false)
	for k in 90:
		await process_frame
		if b.roof != "":
			break
	_check(b.roof == order["roof"], "çatı oturmadı")
	if game.step < game.steps.size():
		await _wait_playing()


# Ev bitince hayvan içeri girer, ışıklar yanar; harita döner, ev arsasında, gün biter, yeni gün kaydedilir
func _house_done(b: Node2D, shot: String) -> void:
	var lot: String = game.order["animal"]
	var start_day: int = game.day
	for k in 300:
		await process_frame
		if b.lit >= 1.0:
			break
	_check(b.lit >= 1.0, "ev bitince ışıklar yanmadı")
	await _shot(shot)
	for k in 600:
		await process_frame
		if game.state == game.State.MAP and game.day == start_day + 1:
			break
	_check(game.day == start_day + 1 and game.state == game.State.MAP, "ev bitince yeni gün gelmedi")
	_check(game.town.has_house(lot) and game.houses.has(lot), "ev haritaya eklenmedi")
	_check(game.stars.is_done(start_day), "gün yıldızı dolmadı")
	var config := _saved()
	_check(int(config.get_value("ilerleme", "gun", -1)) == start_day + 1, "yeni gün kaydedilmedi")
	_check(config.has_section_key("evler", lot), "ev kaydedilmedi: %s" % lot)


# --- Kütük ev ---

func _log_house() -> void:
	var order := await _start("ayi")
	var b: Node2D = game.building
	await _rub("kepce", b.pit_global(), "")
	await _wait_playing()
	await _hold_at("mikser", b.pit_global() + Vector2(0, -b.unit() * 0.6), "")
	await _wait_playing()
	# Kütük yığını: önce yanlış kat sayısı
	_check(game.tray.items.has("kutuk_%d" % order["logs"]), "doğru kütük yığını rafta yok")
	await _wrong_drop(b.base_global(), func() -> int: return b.logs)
	var id: String = game._right_tool()
	await _grab_to(id, b.base_global() + Vector2(60, -150))
	await _shot("09_kutuk_vinc")
	await _drop(id, b.base_global(), false)
	for k in 90:
		await process_frame
		if b.logs > 0:
			break
	_check(b.logs == int(order["logs"]), "kütükler oturmadı")
	await _wait_playing()
	# Çiviler: çekici çiviye indir, kaldır, yeniden indir; sonuncuya dokunarak
	_check(b.show_nails and b.free_nail() == 0, "çiviler belirmedi")
	await _frames(30)
	await _shot("10_civiler")
	var nails: int = b.nail_hits.size()
	await _grab_to("cekic", b.nail_global(0) + Vector2(0, -90))
	for i in nails - 1:
		for k in Settings.HAMMER_HITS:
			_drag_event(_finger_for(b.nail_global(i)), 0)
			await _frames(7)
			_drag_event(_finger_for(b.nail_global(i) + Vector2(0, -90)), 0)
			await _frames(7)
	_touch(_finger_for(b.nail_global(0) + Vector2(0, -90)), false, 0)
	await _frames(10)
	for i in nails - 1:
		_check(b.nail_hits[i] >= Settings.HAMMER_HITS, "çekiçle %d. çivi girmedi (%d vuruş)" % [i + 1, b.nail_hits[i]])
	await _tap_nails(b)
	_check(b.free_nail() == -1, "çiviler bitmedi")
	await _wait_playing()
	await _door(b, order)
	await _roof(b, order, false)
	await _house_done(b, "11_kutuk_bitti")
	# Haritada yapılmış eve dokununca ev zıplar, oyun haritada kalır
	await _frames(20)
	await _shot("12_harita_iki_ev")
	_tap(game.town.lot_center("kedi"))
	await _frames(10)
	_check(game.state == game.State.MAP and game.town._nodes["kedi"].scale != Vector2.ONE, "eve dokununca ev zıplamadı")


func _tap_nails(b: Node2D) -> void:
	for k in 40:
		var nail: int = b.free_nail()
		if nail == -1:
			break
		_tap(b.nail_global(nail))
		await _frames(10)


# --- Ahır ---

func _barn() -> void:
	var order := await _start("inek")
	var b: Node2D = game.building
	_check(b.dig >= 1.0 and game.tray.items.size() == 1 and game.tray.items[0] == "mikser", "ahır çukuru hazır başlamadı")
	await _hold_at("mikser", b.pit_global() + Vector2(0, -b.unit() * 0.6), "")
	await _wait_playing()
	# Geri: harita; arsaya yeniden dokununca ev kaldığı yerden sürer
	await _double_tap_back()
	await _wait_map()
	_check(not game.site.visible and game.building != null, "şantiyeden geri haritaya dönmedi")
	_tap(game.town.lot_center("inek"))
	await _wait_playing()
	b = game.building
	_check(game.site.visible and b.found >= 1.0 and game.step == 1, "ev kaldığı yerden sürmedi (adım %d)" % game.step)
	for k in Settings.PANELS:
		await _drop("panel", b.panel_global(b.free_panel()))
		await _frames(10)
	_check(b.panels.size() == Settings.PANELS, "paneller konmadı")
	await _wait_playing()
	await _tap_nails(b)
	_check(b.free_nail() == -1, "ahırın çivileri bitmedi")
	await _wait_playing()
	await _door(b, order)
	var wrong := _wrong_id()
	await _rub(wrong, b.wall_center_global(), "", 80)
	_check(is_zero_approx(b.wall_paint), "yanlış renk duvarı boyadı")
	await _rub(game._right_tool(), b.wall_center_global(), "13_ahir_boya")
	_check(b.wall_paint >= 1.0, "ahır boyanmadı")
	await _wait_playing()
	await _roof(b, order, false)
	await _house_done(b, "14_ahir_bitti")


# Son gün F9 ile biter: final ekranı, tamamlanma; sonsuz kasaba (kayıtlı gün değişmez), F9 ile yeni sonsuz gün
func _finale_and_endless() -> void:
	await _wait_map()
	game._start_day(Settings.DAYS.size() - 1, false)
	await _wait_map()
	game._dev_finish_day()
	for k in 900:
		await process_frame
		if OyunBitti.acik:
			break
	_check(OyunBitti.acik, "son günden sonra final ekranı açılmadı")
	_check(OyunBitti.tamamlandi_mi("hayvan_insaatcilari"), "oyun tamamlandı sayılmadı")
	await _frames(240)
	await _shot("20_final")
	var screen: OyunBitti = null
	for child in root.get_children():
		if child is OyunBitti:
			screen = child
	_check(screen != null, "final ekranı düğümü bulunamadı")
	if screen == null:
		return
	var saved_day := int(_saved().get_value("ilerleme", "gun", -1))
	screen._eylem("sonsuz")
	await _wait_map()
	_check(game.endless and game.served == 0, "sonsuz kasaba başlamadı")
	var first: String = game.town.today
	_check(Settings.building_of(first) != "", "sonsuz kasabada yapısız hayvan geldi")
	await _start(first)
	await _frames(30)
	await _shot("21_sonsuz")
	var endless_day: int = game.day
	game._dev_finish_day()
	for k in 600:
		await process_frame
		if game.state == game.State.MAP and game.day == endless_day + 1:
			break
	_check(game.endless and game.day == endless_day + 1, "sonsuz kasabada yeni gün gelmedi")
	_check(game.town.today != first, "sonsuz kasabada aynı hayvan art arda geldi")
	_check(int(_saved().get_value("ilerleme", "gun", -1)) == saved_day, "sonsuz kasaba kayıtlı günü değiştirdi")
	_check(_saved().has_section_key("evler", first), "sonsuz kasabanın evi kaydedilmedi")


func _double_tap_back() -> void:
	var button: Control = game.back_button
	var center := button.global_position + button.size / 2.0
	_tap(center)
	await _frames(25)
	_tap(center)
	await _frames(5)


func _back_to_menu() -> void:
	await _wait_map()
	await _double_tap_back()
	for k in 200:
		await process_frame
		if current_scene and current_scene.scene_file_path == MENU_SCENE and not root.get_node("SahneGecis").gecis_suruyor:
			break
	_check(current_scene != null and current_scene.scene_file_path == MENU_SCENE, "geri düğmesi ana menüye dönmedi")


# --- Yardımcılar ---

# Raftaki yanlış seçeneklerden biri
func _wrong_id() -> String:
	var right: String = game._right_tool()
	for id: String in game.tray.items:
		if id != right:
			return id
	_check(false, "rafta çeldirici yok: %s" % [game.tray.items])
	return right


# Yanlış seçeneği hedefe bırakır: parça eklenmez (count değişmez), hayvan başını sallar, alet rafa döner
func _wrong_drop(target: Vector2, count: Callable) -> void:
	var before: int = count.call()
	var step: int = game.step
	await _drop(_wrong_id(), target)
	await _frames(20)
	_check(count.call() == before and game.step == step, "yanlış seçenek yerine oturdu (adım %d)" % step)
	_check(not game.tool.active, "yanlış seçenek rafa dönmedi")


func _slot_of(id: String) -> Vector2:
	var slot: int = game.tray.items.find(id)
	_check(slot != -1, "rafta yok: %s" % id)
	return game.tray.slot_position(maxi(slot, 0))


func _finger_for(target: Vector2) -> Vector2:
	return target + Vector2(0, game.tool.lift)


func _grab_to(id: String, target: Vector2) -> void:
	var from := _slot_of(id)
	_touch(from, true, 0)
	await _frames(3)
	var finger := _finger_for(target)
	for k in 12:
		_drag_event(from.lerp(finger, (k + 1) / 12.0), 0)
		await _frames(1)
	await _frames(12)


# Aleti hedefe götürüp bırakır (grab: önce raftan tutar)
func _drop(id: String, target: Vector2, grab: bool = true) -> void:
	if grab:
		await _grab_to(id, target)
	var finger := _finger_for(target)
	for k in 6:
		_drag_event(finger, 0)
		await _frames(1)
	_touch(finger, false, 0)
	await _frames(12)


# Aleti hedefin üstünde tutar (dökme), adım bitince bırakır
func _hold_at(id: String, target: Vector2, shot: String) -> void:
	var start: int = game.step
	await _grab_to(id, target)
	var finger := _finger_for(target)
	for k in 400:
		if not game.tool.active:
			await _regrab(id, target)
		_drag_event(finger + Vector2(sin(k * 0.3) * 2.0, 0), 0)
		await _frames(1)
		if k == 50 and shot != "":
			await _shot(shot)
		if game.step != start:
			break
	_touch(finger, false, 0)
	await _frames(10)


# Aleti hedefin üstünde ileri geri gezdirir (kazma, boyama), adım bitince (ya da limit karede) bırakır. Yanlış seçenek
# denenirken (limit küçük) alet bırakılınca durur; yoksa yeniden tutar.
func _rub(id: String, target: Vector2, shot: String, limit: int = 600) -> void:
	var start: int = game.step
	await _grab_to(id, target)
	var finger := _finger_for(target)
	var reach: float = game.building.unit() * 0.6
	for k in limit:
		if not game.tool.active:
			if limit < 600:
				break
			await _regrab(id, target)
		_drag_event(finger + Vector2(sin(k * 0.25) * reach, cos(k * 0.5) * 6.0), 0)
		await _frames(1)
		if k == 40 and shot != "":
			await _shot(shot)
		if game.step != start:
			break
	_touch(finger, false, 0)
	await _frames(20)


# Alet beklenmedik şekilde bırakıldı (ör. test penceresi odağı kaybetti): yazar ve yeniden tutar
func _regrab(id: String, target: Vector2) -> void:
	print("not: alet bırakılmış (%s), yeniden tutuluyor" % id)
	_touch(_finger_for(target), false, 0)
	await _frames(25)
	await _grab_to(id, target)


func _wait_map() -> void:
	for k in 900:
		if game.state == game.State.MAP:
			return
		await process_frame
	_check(false, "harita açılmadı (durum %d)" % game.state)


func _wait_playing() -> void:
	for k in 900:
		if game.state == game.State.PLAYING and not game._step_busy:
			return
		await process_frame
	_check(false, "oyun oynanır duruma gelmedi (durum %d)" % game.state)


func _touch(pos: Vector2, pressed: bool, index: int) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = pos
	event.pressed = pressed
	root.push_input(event, true)


func _tap(pos: Vector2) -> void:
	_touch(pos, true, 0)
	_touch(pos, false, 0)


func _drag_event(pos: Vector2, index: int) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = pos
	root.push_input(event, true)


func _frames(count: int) -> void:
	for k in count:
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
