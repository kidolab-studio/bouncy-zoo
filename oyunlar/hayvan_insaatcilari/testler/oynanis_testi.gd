extends SceneTree
# Hayvan İnşaatçıları oynanış testi (pencereli). Proje kökünden:
#   godot --path . --fixed-fps 60 --resolution 1280x720 -s res://oyunlar/hayvan_insaatcilari/testler/oynanis_testi.gd -- <klasör>
# Oyun henüz menüde olmadığı için menü açıldıktan sonra SahneGecis ile açılır. Denetler:
#   - ayarlar.gd problems() boş; ekran yatay; kayıt yokken harita açılır, 1. gün, bugünün hayvanı (kedi) arsasında,
#     kunduz usta yolda bekler; boş arsaya dokunmak bir şey yapmaz; arsaya / iş yerine dokununca şantiye açılır,
#     sipariş günün tanımına uygun;
#   - 1. gün tuğla ev baştan sona: boşluğa bırakılan alet rafa döner; kaz, temel; tuğla deseninin ilk birimi hazır,
#     rafta desenin renkleri ve çeldiriciler, önce yanlış renk (sıra eklenmez), sonra deseni tamamla; pencereler (önce
#     yanlış şekil; balondaki kadar yuva); kapı (önce yanlış boy); çatı (önce yanlış şekil, sonra vinçle); boya (önce
#     yanlış renk); alet parmaktayken ikinci parmak bir şey yapmaz; ev bitince ışıklar yanar, evin içi açılır: raftan
#     mobilya odaya konur, sayfa oku rafı çevirir, konan eşya taşınır, odanın dışına bırakılan kalkar, tamam düğmesi
#     haritaya döner (eşyalar kaydedilir), ev arsasında; sonra yol (silindir, önce yanlış renk çizgi): gün yıldızı dolar, 2. gün kaydedilir, yol asfalt olur;
#   - 2. gün önce ağaç (kaz, önce yanlış fidan, sula), sonra kütük ev (ayı): kaz, temel, kütük yığını (önce yanlış kat
#     sayısı), çivileri çekiçle çak (çekici çiviye indir, kaldır, yeniden indir; bir çiviye dokunarak da), kapı, çatı;
#     haritada yapılmış eve dokununca odası kaydedilen eşyalarıyla açılır, geri haritaya döner;
#   - 3. gün çit iki direkten sonra geri ile bırakılır; ahır (inek): çukur hazır başlar; temel dökülünce geri haritaya,
#     arsaya yeniden dokununca kaldığı yerden sürer; üç panel, çiviler (dokunarak), kapı, duvarı boya (önce yanlış
#     renk), çatı; sonra çit kaldığı yerden sürer (direkler, çiviler, boya);
#   - öteki kasaba işleri (köprü, oyun parkı, çeşme, çiçek bahçesi, sokak lambası) belirli bir günle başlatılıp
#     bitirilir; evi F9 ile biter;
#   - yeni yapılar işsiz bir günle: ağaç ev (maymun: platform vinçle, çiviler, duvar kutusu, kapı, çatı, basamaklar),
#     kuş evi (kuş: direk, kutu vinçle, önce yanlış delik, boya), okul (kunduz: tuğla ev gibi + zil; oda açılmaz),
#     saat kulesi (kunduz: kaz, temel, üç taş kat, kapı, çatı, saat); her birinde gün biter;
#   - son gün F9 (geliştirici kısayolu) ile bitince final ekranı (OyunBitti) açılır, oyun tamamlandı sayılır; "sonsuz"
#     sonsuz kasabayı başlatır (kayıtlı gün değişmez), F9 ile yeni sonsuz gün gelir; evler ve işler kayıtta;
#   - ipucu eli: ilk açılışta görünür; haritada, şantiyede her adımın başında ve odada bir hareket gösterir;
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
		await _road()
		await _tree()
		await _log_house()
		await _barn_and_fence()
		for job in ["kopru", "park", "cesme", "cicek", "lamba"]:
			await _extra_job(job)
		for lot in ["maymun", "kus", "okul", "kule"]:
			await _new_building(lot)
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
	# Bekleyen hayvanın alt gövdesine dokunulur (ortadaki arsalarda yolun dokunma alanı da buraya taşar; arsa açılmalı)
	_tap(game.town.plan["lots"][who] - Vector2(0.0, game.town.plan["animal"] * 0.2))
	await _wait_playing()
	_check(game.site.visible and not game.town.visible, "şantiye açılmadı")
	var order: Dictionary = game.order
	_check(order["lot"] == who and order["building"] == Settings.building_of(who) and order["animal"] == Settings.owner_of(who), "%s evi başlamadı" % who)
	_check(Order.problems(order).is_empty(), "sipariş: %s" % ", ".join(Order.problems(order)))
	if not game.endless:
		_check(int(order["choices"]) == int(Settings.DAYS[game.day]["choices"]), "seçenek sayısı günün tanımına uymuyor")
	_check(game.bubble.shown, "sipariş balonu açılmadı")
	return order


# Haritada bugünün iş yerine dokunur, şantiye açılır (kunduz usta, işin siparişi)
func _start_job(job: String) -> Node2D:
	await _wait_map()
	_check(game.town.today_job == job, "bugünün işi %s olmalıydı: %s" % [job, game.town.today_job])
	_tap(game.town.job_center(job))
	await _wait_playing()
	_check(game.site.visible and game.work == "job", "işin şantiyesi açılmadı")
	var order: Dictionary = game.order
	_check(order.get("job", "") == job and order["animal"] == "kunduz", "%s işi başlamadı" % job)
	_check(Order.problems(order).is_empty(), "iş siparişi: %s" % ", ".join(Order.problems(order)))
	_check(game.bubble.shown, "işin balonu açılmadı")
	return game.building


# Kayıt yokken harita: 1. gün, kedi bekler; boş arsaya dokunmak bir şey yapmaz
func _first_map() -> void:
	await _wait_map()
	_check(game.day == 0 and not game.endless, "kayıt yokken 1. gün açılmadı")
	_check(game.town.today == Settings.DAYS[0]["animal"], "1. günün hayvanı arsasında değil")
	_check(game.town.today_job == Settings.DAYS[0]["job"], "1. günün işi yerinde değil")
	_check(game.stars.current == 0, "gün yıldızı yanlış")
	await _wait_hint("00a_ipucu")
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
	await _work_done(b, "08_tugla_bitti", false, true)


func _door(b: Node2D, order: Dictionary) -> void:
	_check(game.tray.items.has("kapi_" + Settings.DOOR_SIZES[order["lot"]]), "arsanın kapısı rafta yok")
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


# İş bitince (ev: ışıklar yanar; kasaba işi: ışıldar) harita döner, iş yerinde; ends_day: günün son işi (gün biter,
# yeni gün kaydedilir)
func _work_done(b: Node2D, shot: String, ends_day: bool, interior: bool = false) -> void:
	var kind: String = game.work
	var key: String = game.order.get("job", game.order.get("lot", ""))
	var start_day: int = game.day
	for k in 400:
		await process_frame
		if b.lit >= 1.0:
			break
	_check(b.lit >= 1.0, "%s bitince ışıklar yanmadı" % key)
	if shot != "":
		await _shot(shot)
	if kind == "house" and key in Settings.ANIMALS:
		# Evin içi açılır; tamam düğmesiyle kapanır
		for k in 400:
			await process_frame
			if game.state == game.State.ROOM:
				break
		_check(game.state == game.State.ROOM and game.room.visible and game.room.lot == key, "ev bitince evin içi açılmadı")
		_check_hint("oda")
		if interior:
			await _interior()
		var button: Vector2 = game.room.button_center
		await _frames(20)
		_tap(button)
	for k in 700:
		await process_frame
		if game.state == game.State.MAP and (game.day == start_day + 1 if ends_day else kind in game.done_works):
			break
	var config := _saved()
	if kind == "job":
		_check(game.town.has_job(key) and game.jobs.has(key), "iş haritaya eklenmedi: %s" % key)
		_check(config.has_section_key("kasaba", key), "iş kaydedilmedi: %s" % key)
	else:
		_check(game.town.has_house(key) and game.houses.has(key), "ev haritaya eklenmedi: %s" % key)
		_check(config.has_section_key("evler", key), "ev kaydedilmedi: %s" % key)
	if ends_day:
		_check(game.day == start_day + 1 and game.state == game.State.MAP, "günün işleri bitince yeni gün gelmedi")
		_check(game.stars.is_done(start_day), "gün yıldızı dolmadı")
		_check(int(config.get_value("ilerleme", "gun", -1)) == start_day + 1, "yeni gün kaydedilmedi")
	else:
		_check(game.day == start_day and game.state == game.State.MAP and game.served == 1, "ilk iş bitince gün bitmemeliydi")


# Evin içi: iki mobilya konur, sayfa çevrilip bir tane daha, ilk eşya taşınır, biri odanın dışına bırakılıp kalkar
func _interior() -> void:
	var room: Node2D = game.room
	var tray: Node2D = game.room_tray
	await _frames(30)
	_check(tray.items.size() == Settings.ROOM_PAGE + 1 and tray.items[-1] == "sayfa", "rafta mobilyalar ve sayfa oku yok")
	var r: Rect2 = room.rect
	await _room_drag(tray.slot_position(0), r.position + r.size * Vector2(0.45, 0.95))
	await _room_drag(tray.slot_position(1), r.position + r.size * Vector2(0.75, 0.95))
	_check(room.items.size() == 2, "mobilyalar odaya konmadı (%d)" % room.items.size())
	_tap(tray.slot_position(tray.items.size() - 1))
	await _frames(30)
	_check(tray.items[0] == "mobilya_" + Settings.FURNITURE_ORDER[Settings.ROOM_PAGE], "sayfa oku rafı çevirmedi")
	await _room_drag(tray.slot_position(3), r.position + r.size * Vector2(0.3, 0.35))
	_check(room.items.size() == 3, "ikinci sayfadan eşya konmadı")
	await _shot("08a_ic_doseme")
	# İlk eşya taşınır
	var first: Rect2 = room.item_rect(0)
	var moved_id: String = room.items[0]["id"]
	await _room_drag(first.get_center(), first.get_center() + Vector2(-120, 0), false)
	_check(room.items.size() == 3 and room.items[-1]["id"] == moved_id, "eşya taşınmadı")
	# Bir eşya odanın dışına (rafa) bırakılır: kalkar
	var second: Rect2 = room.item_rect(0)
	await _room_drag(second.get_center(), tray.slot_position(1), false)
	_check(room.items.size() == 2, "odanın dışına bırakılan eşya kalkmadı")
	await _frames(20)
	await _shot("08b_ic_doseme")


# Odada sürükler (from: raf ya da eşya; to: aletin oturacağı nokta, from_tray ise parmak aletin altında)
func _room_drag(from: Vector2, to: Vector2, from_tray: bool = true) -> void:
	_touch(from, true, 0)
	await _frames(3)
	var lift: float = game.room_tool.lift
	var finger := to + Vector2(0, lift)
	for k in 14:
		_drag_event(from.lerp(finger, (k + 1) / 14.0), 0)
		await _frames(1)
	await _frames(14)
	_touch(finger, false, 0)
	await _frames(20)


# --- Yeni yapılar (işsiz gün: yapı bitince gün biter) ---

func _new_building(lot: String) -> void:
	await _wait_map()
	var info: Dictionary = Settings.DAYS[2].duplicate()
	info["animal"] = lot
	info.erase("job")
	game._begin_day(2, false, info)
	await _wait_map()
	_check(game.town.today_job == "" and game.stars.customers == 1, "işsiz günde iş noktası olmamalı")
	var order := await _start(lot)
	var b: Node2D = game.building
	match order["building"]:
		"agac_ev":
			_check(game.tray.items.size() == 1 and game.tray.items[0] == "platform", "ağaç ev platformla başlamadı")
			await _fill_slots(b, "platform", 1)
			_check(b.free_slot("platform") == -1, "platform oturmadı")
			await _wait_playing()
			await _tap_nails(b)
			await _wait_playing()
			await _fill_slots(b, "treewall", 1)
			await _wait_playing()
			await _door(b, order)
			await _roof(b, order, false)
			_check(b.slots["rungs"].size() == int(order["rungs"]), "basamak sayısı siparişe uymuyor")
			await _fill_slots(b, "rungs", int(order["rungs"]))
			await _frames(5)
			await _shot("30_agac_ev")
		"kus_evi":
			await _fill_slots(b, "pole", 1)
			await _wait_playing()
			await _fill_slots(b, "box", 1)
			_check(b.free_slot("box") == -1, "kuş kutusu oturmadı")
			await _wait_playing()
			await _wrong_drop(b.slot_global("hole", 0), func() -> int: return 0 if b.free_slot("hole") == 0 else 1)
			await _drop(game._right_tool(), b.slot_global("hole", 0))
			_check(b.slots["hole"][0] == "delik_" + order["hole"], "delik takılmadı")
			await _wait_playing()
			var target: Vector2 = b.slot_global("hole", 0)
			await _rub(_wrong_id(), target, "", 80)
			_check(is_zero_approx(b.paint), "yanlış renk kuş evini boyadı")
			await _rub(game._right_tool(), target, "31_kus_evi")
		"okul":
			await _rub("kepce", b.pit_global(), "")
			await _wait_playing()
			await _hold_at("mikser", b.pit_global() + Vector2(0, -b.unit() * 0.6), "")
			await _wait_playing()
			for k in range(int(order["prefill"]), Settings.WALL_ROWS):
				await _drop(game._right_tool(), b.next_row_global())
				await _frames(10)
			await _wait_playing()
			_check(b.window_count == 4, "okulun dört penceresi yok")
			for k in 4:
				await _drop(game._right_tool(), b.window_global(b.free_window()))
				await _frames(10)
			await _wait_playing()
			await _door(b, order)
			await _roof(b, order, false)
			await _rub(game._right_tool(), b.roof_center_global(), "")
			await _wait_playing()
			await _fill_slots(b, "bell", 1)
			await _frames(5)
			await _shot("32_okul")
		"kule":
			await _rub("kepce", b.pit_global(), "")
			await _wait_playing()
			await _hold_at("mikser", b.pit_global() + Vector2(0, -b.unit() * 0.6), "")
			await _wait_playing()
			await _fill_slots(b, "tiers", 3)
			_check(b.free_slot("tiers") == -1, "taş katlar konmadı")
			await _wait_playing()
			await _door(b, order)
			await _roof(b, order, false)
			await _fill_slots(b, "clock", 1)
			await _frames(5)
			await _shot("33_kule")
	await _work_done(b, "", true)


# --- Kasaba işleri ---

# Yol: silindirle düzle, önce yanlış renkte çizgi, sonra doğrusu; gün biter, haritadaki yol asfalt olur
func _road() -> void:
	var b := await _start_job("yol")
	await _shot("15_yol_baslangic")
	await _rub("silindir", b.work_global("road"), "16_silindir")
	_check(b.smooth >= 1.0, "yol düzlenmedi")
	await _wait_playing()
	await _paint_wrong_then_right(b, "line", "17_yol_cizgi")
	await _work_done(b, "18_yol_bitti", true)
	await _frames(30)
	await _shot("19_harita_yol")


func _paint_wrong_then_right(b: Node2D, part: String, shot: String) -> void:
	var wrong := _wrong_id()
	await _rub(wrong, b.work_global(part), "", 80)
	_check(is_zero_approx(b.paint), "yanlış renk boyadı (%s)" % part)
	await _rub(game._right_tool(), b.work_global(part), shot)
	_check(b.paint >= 1.0, "boyanmadı: %s" % part)


# Ağaç: kaz, önce yanlış fidan, sonra doğrusu; sula, ağaç büyür
func _tree() -> void:
	var b := await _start_job("agac")
	await _rub("kepce", b.pit_global(), "")
	_check(b.dig >= 1.0, "ağacın çukuru kazılmadı")
	await _wait_playing()
	await _wrong_drop(b.slot_global("tree", 0), func() -> int: return 0 if b.free_slot("tree") == 0 else 1)
	await _drop(game._right_tool(), b.slot_global("tree", 0))
	_check(b.slots["tree"][0] == "fidan_" + game.order["tree"], "fidan dikilmedi")
	await _wait_playing()
	await _hold_at("kova", b.pit_global() + Vector2(0, -b.unit() * 0.7), "20_sulama")
	_check(b.found >= 1.0, "ağaç sulanmadı")
	await _work_done(b, "21_agac_bitti", false)


# Yuvaları sırayla doldurur (ids: her yuvaya konacak alet; "" ise raftaki doğru alet)
func _fill_slots(b: Node2D, part: String, count: int, ids: Array = []) -> void:
	for k in count:
		var slot: int = b.free_slot(part)
		if slot == -1:
			break
		var id: String = ids[k] if k < ids.size() else game._right_tool()
		await _drop(id, b.slot_global(part, slot))
		for f in 60:
			await process_frame
			if b.slots[part][slot] != "":
				break
		await _frames(8)


func _extra_job(job: String) -> void:
	await _wait_map()
	var info: Dictionary = Settings.DAYS[2].duplicate()
	info["job"] = job
	game._begin_day(2, false, info)
	var b := await _start_job(job)
	match job:
		"kopru":
			await _fill_slots(b, "deck", 3)
			_check(b.free_slot("deck") == -1, "köprü tahtaları konmadı")
			await _wait_playing()
			await _tap_nails(b)
			await _wait_playing()
			await _paint_wrong_then_right(b, "rail", "22_kopru")
		"park":
			await _rub("silindir", b.work_global("lawn"), "")
			await _wait_playing()
			_check(game.tray.items.size() == Settings.FREE["park"].size(), "parkın bütün eşyaları rafta değil")
			await _fill_slots(b, "park", 3, [game.tray.items[3], game.tray.items[0], game.tray.items[3]])
			_check(b.free_slot("park") == -1, "park eşyaları konmadı")
		"cesme":
			await _rub("kepce", b.pit_global(), "")
			await _wait_playing()
			await _wrong_drop(b.slot_global("basin", 0), func() -> int: return 0 if b.free_slot("basin") == 0 else 1)
			await _drop(game._right_tool(), b.slot_global("basin", 0))
			await _wait_playing()
			await _hold_at("kova", b.pit_global() + Vector2(0, -b.unit() * 0.9), "23_cesme_su")
		"cicek":
			await _rub("kepce", b.pit_global(), "")
			await _wait_playing()
			await _fill_slots(b, "flowers", 4, [game.tray.items[1], game.tray.items[1], game.tray.items[2], game.tray.items[0]])
			await _wait_playing()
			await _hold_at("kova", b.pit_global() + Vector2(0, -b.unit() * 0.7), "")
		"lamba":
			await _rub("kepce", b.pit_global(), "")
			await _wait_playing()
			await _drop("lamba_direk", b.slot_global("post", 0))
			await _wait_playing()
			await _wrong_drop(b.slot_global("bulb", 0), func() -> int: return 0 if b.free_slot("bulb") == 0 else 1)
			await _drop(game._right_tool(), b.slot_global("bulb", 0))
	await _work_done(b, "24_%s_bitti" % job, false)
	game._dev_finish_day()
	for k in 600:
		await process_frame
		if game.state == game.State.MAP and game.day == 3:
			break
	_check(game.day == 3, "%s gününden sonra yeni gün gelmedi" % job)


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
	await _work_done(b, "11_kutuk_bitti", true)
	# Haritada yapılmış eve dokununca odası kaydedilen eşyalarıyla açılır; geri haritaya döner
	await _frames(20)
	await _shot("12_harita_iki_ev")
	_check(_saved().get_value("ic", "kedi", []).size() == 2, "evin içi kaydedilmedi")
	_tap(game.town.lot_center("kedi"))
	for k in 200:
		await process_frame
		if game.state == game.State.ROOM:
			break
	_check(game.state == game.State.ROOM and game.room.lot == "kedi" and game.room.items.size() == 2, "eve dokununca odası açılmadı")
	await _double_tap_back()
	await _wait_map()
	_check(game.town.visible and not game.room.visible, "odadan geri haritaya dönmedi")


func _tap_nails(b: Node2D) -> void:
	for k in 40:
		var nail: int = b.free_nail()
		if nail == -1:
			break
		_tap(b.nail_global(nail))
		await _frames(10)


# --- Ahır ---

func _barn_and_fence() -> void:
	# Çit: iki direkten sonra geri ile haritaya (iş kaldığı yerde bekler)
	var fence := await _start_job("cit")
	await _fill_slots(fence, "posts", 2)
	await _double_tap_back()
	await _wait_map()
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
	await _work_done(b, "14_ahir_bitti", false)
	# Çit kaldığı yerden: iki direk konmuş, sıradaki direkler, çiviler, boya
	fence = await _start_job("cit")
	_check(game.building == fence and fence.free_slot("posts") == 2, "çit kaldığı yerden sürmedi")
	await _fill_slots(fence, "posts", 2)
	await _wait_playing()
	await _tap_nails(fence)
	await _wait_playing()
	await _paint_wrong_then_right(fence, "fence", "25_cit")
	await _work_done(fence, "26_cit_bitti", true)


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
	await _shot("27_kasaba")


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
			_check_hint("harita")
			return
		await process_frame
	_check(false, "harita açılmadı (durum %d)" % game.state)


func _wait_playing() -> void:
	for k in 900:
		if game.state == game.State.PLAYING and not game._step_busy:
			if game.tray.shown:
				_check_hint("%s adım %d" % [game.order.get("job", game.order.get("lot", "")), game.step])
			return
		await process_frame
	_check(false, "oyun oynanır duruma gelmedi (durum %d)" % game.state)


# İlk açılışta ipucu eli görünür (oyun başına bir kez; kaydı test başında silindi)
func _wait_hint(shot: String) -> void:
	var hand: IpucuEli = null
	for child in game.get_children():
		if child is IpucuEli:
			hand = child
	_check(hand != null, "ipucu eli eklenmemiş")
	if hand == null:
		return
	for k in 600:
		await process_frame
		if hand._gosteriyor:
			break
	_check(hand._gosteriyor, "ilk açılışta ipucu eli görünmedi")
	await _frames(70)
	await _shot(shot)


# Şu an ipucu eli bir hareket gösterebilir
func _check_hint(name: String) -> void:
	_check(not game._ipucu().is_empty(), "%s: ipucu eli hareket göstermiyor" % name)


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
