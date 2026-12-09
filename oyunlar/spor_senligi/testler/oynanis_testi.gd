extends SceneTree
# Hayvan Spor Şenliği oynanış testi (pencereli). Proje kökünden:
#   godot --path . --fixed-fps 60 --resolution 1280x720 -s res://oyunlar/spor_senligi/testler/oynanis_testi.gd -- <klasör> [centik]
# centik: iki yanda 100, altta 30 piksellik güvensiz bölge taklit edilir (EkranYardimcisi.deneme_bosluklari).
# Oyun henüz menüde olmadığı için menü açıldıktan sonra SahneGecis ile açılır. Denetler:
#   - ayarlar.gd problems() boş; ekran yatay; kayıtsız açılışta soyunma odası varsayılan sporcu ve formayla açılır;
#     ipucu eli eklenmiş ve düdüğü gösterir;
#   - soyunma odası: hayvan düğmesi sporcuyu değiştirir (panda); renk, desen, amblem, aksesuar sekmeleri ızgarayı
#     değiştirir, seçenekler büyük sporcunun formasına geçer; düdük seçimi kaydeder ve uzun atlamayı açar (sporcu
#     panda, formasıyla); sporcu koşu başlangıcında bekler; ipucu eli basılı tutmayı gösterir;
#   - 1. deneme: tahtaya kadar basılı tutulur: sporcu hızlanır, tahtada sıçrar, kuma iner (iz kalır);
#   - 2. deneme: kısa dokunuş: sporcu yavaşlasa da tahtaya koşar ve sıçrar; atlayış 1.'den kısa;
#   - 3. deneme: parlak şeritte bırakılır: tam zamanında, atlayış 1.'den uzun;
#   - üç denemeden sonra tören açılır (sporcu formasıyla); ilk açılışta rekor kaydedilir (en iyi atlayış, panda);
#   - uzağa bırakılan madalya askıya döner; göğse bırakılan madalya takılır; kutlamadan sonra soyunma odasına dönülür
#     (son seçimle); düdükle dal yeniden başlar ve kumda rekor bayrağı vardır; rekordan kısa atlayışlarda rekor
#     değişmez;
#   - törende (madalya takılmadan) ve dalın ortasında çift dokunuşlu geri: soyunma odası (madalya yok); soyunma
#     odasında geri: ana menü;
#   - oyun yeniden açılınca soyunma odası kayıtlı sporcu ve formayla açılır.
# Kullanıcının kayıtları yedeklenip geri yazılır. <klasör> içine ekran görüntüleri kaydeder.

const Settings := preload("res://oyunlar/spor_senligi/ayarlar.gd")
const Hesap := preload("res://oyunlar/spor_senligi/hesap.gd")
const GAME_SCENE := "res://oyunlar/spor_senligi/spor_senligi.tscn"
const MENU_SCENE := "res://ana_menu/ana_menu.tscn"
const SAVE := "user://spor_senligi.cfg"
const SAVES := ["user://spor_senligi.cfg", "user://spor_senligi.cfg.bak", "user://ipucu_eli.cfg"]
const PRESS := Vector2(700, 640)       # dalda basılan yer (sporcudan ve geri düğmesinden uzak)

var out := ""
var game: Node
var _fails := 0
var _backups := {}


func _check(condition: bool, message: String) -> void:
	if not condition:
		_fails += 1
		printerr("HATA: " + message)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else OS.get_user_data_dir()
	if args.has("centik"):
		EkranYardimcisi.deneme_bosluklari = Vector4(100, 0, 100, 30)
	for path in SAVES:
		if FileAccess.file_exists(path):
			_backups[path] = FileAccess.get_file_as_bytes(path)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(Settings.problems().is_empty(), "ayarlar: %s" % ", ".join(Settings.problems()))
	await _open()
	if game != null:
		_check(root.content_scale_size == Vector2i(1280, 720), "ekran yatay değil: %s" % root.content_scale_size)
		await _locker()
		await _long_jump()
		await _podium()
		await _second_round()
		await _back_from_event()
		await _back_to_menu()
		await _open()
		if game != null:
			await _reopened()
			await _back_to_menu()
	for path in SAVES:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		if _backups.has(path):
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_buffer(_backups[path])
			file.close()
	if _fails == 0:
		print("Oynanış testi: hepsi tamam")
	else:
		print("Oynanış testi: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


func _open() -> void:
	game = null
	if current_scene == null or current_scene.scene_file_path != MENU_SCENE:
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
	if current_scene and current_scene.has_method("_start_event"):
		game = current_scene
	else:
		_check(false, "oyun script'i yüklenemedi")


func _locker() -> void:
	var lk: Node2D = game.locker
	await _frames(40)
	_check(game.state == game.State.LOCKER and lk.visible and not game.event.visible, "soyunma odası açılmadı")
	_check(lk.athlete_id == Settings.DEFAULT_ATHLETE and lk.kit == Settings.DEFAULT_KIT, "kayıtsız açılışta varsayılan sporcu / forma yok")
	var hand: IpucuEli = null
	for child in game.get_children():
		if child is IpucuEli:
			hand = child
	_check(hand != null, "ipucu eli eklenmemiş")
	_check(not game._ipucu().is_empty(), "soyunma odası: ipucu eli hareket göstermiyor")
	await _shot("0_soyunma_hayvan")
	# Hayvan seç
	await _tap_locker(lk.cell_center(Settings.ANIMALS.find("panda")))
	_check(lk.athlete_id == "panda" and lk.preview.data.id == &"panda", "hayvan düğmesi sporcuyu değiştirmedi")
	# Sekmeler ve forma seçenekleri
	var picks := {"color": "mavi", "pattern": "cizgili", "emblem": "kalp", "accessory": "sapka"}
	for tab: String in picks:
		await _tap_locker(lk.tab_center(tab))
		_check(lk.tab == tab, "sekme açılmadı: %s" % tab)
		var i := Settings.tab_options(tab).find(picks[tab])
		await _tap_locker(lk.cell_center(i))
		_check(lk.kit[tab] == picks[tab] and lk.selected_index() == i, "seçenek formaya geçmedi: %s" % tab)
		await _frames(20)
		await _shot("0_soyunma_%s" % tab)
	_check(lk.preview._body_kit.visible and lk.preview._body_kit.kit["color"] == "mavi" and lk.preview._head_kit.kit["accessory"] == "sapka",
		"büyük sporcunun forması değişmedi")
	# Düdük: kaydedilir, uzun atlama açılır
	await _tap_locker(lk.plan["ready"])
	await _wait_state(game.State.EVENT, 200)
	var last := _saved().get_value("forma", "son", {}) as Dictionary
	_check(last.get("hayvan", "") == "panda" and last.get("color", "") == "mavi" and last.get("accessory", "") == "sapka",
		"seçim kaydedilmedi: %s" % last)
	_check(game.event.athlete_id == "panda" and game.event.athlete._body_kit.visible and game.event.kit["emblem"] == "kalp",
		"dalda sporcu ya da forması yanlış")


func _tap_locker(local: Vector2) -> void:
	_tap(game.locker.to_global(local))
	await _frames(8)


func _long_jump() -> void:
	var ev: Node2D = game.event
	await _frames(40)
	_check(game.state == game.State.EVENT and ev.visible, "uzun atlama açılmadı")
	_check(ev.phase == ev.Phase.READY and is_equal_approx(ev.athlete.position.x, Settings.RUN_START_X), "sporcu koşu başlangıcında değil")
	_check(not game._ipucu().is_empty(), "uzun atlama: ipucu eli hareket göstermiyor")
	await _shot("1_uzun_atlama")

	# 1. deneme: tahtaya kadar basılı tut
	_touch(PRESS, true, 0)
	await _frames(30)
	_check(ev.phase == ev.Phase.RUN and ev.speed > Settings.JOG_SPEED, "basılı tutunca sporcu hızlanmıyor")
	await _shot("2_kosu")
	await _wait_phase(ev.Phase.AIR)
	await _frames(12)
	await _shot("3_havada")
	_touch(PRESS, false, 0)
	await _wait_phase(ev.Phase.LANDED)
	var first: float = ev.results[0]
	_check(ev.marks.size() == 1 and absf(ev.marks[0] - (Settings.BOARD_X + Hesap.jump_length(first))) < 2.0, "iz iniş yerinde değil")
	_check(not ev.perfect and first > 0.6, "tahtaya kadar basılı tutunca atlayış kısa: %.2f" % first)
	await _frames(20)
	await _shot("4_kuma_indi")

	# 2. deneme: kısa dokunuş, sporcu yine de tahtaya koşar
	await _wait_phase(ev.Phase.READY, 400)
	await _frames(20)
	_touch(PRESS, true, 0)
	await _frames(4)
	_touch(PRESS, false, 0)
	await _wait_phase(ev.Phase.LANDED, 600)
	_check(ev.results.size() == 2 and ev.results[1] < first, "kısa dokunuşta atlayış kısalmadı")

	# 3. deneme: parlak şeritte bırak
	await _wait_phase(ev.Phase.READY, 400)
	await _frames(20)
	_touch(PRESS, true, 0)
	for k in 400:
		await process_frame
		if ev.athlete.position.x >= Settings.BOARD_X - Settings.ZONE_LENGTH * 0.5:
			break
	_touch(PRESS, false, 0)
	await _frames(2)
	_check(ev.perfect, "parlak şeritte bırakınca tam zamanında sayılmadı")
	await _wait_phase(ev.Phase.LANDED, 600)
	_check(ev.results.size() == 3 and ev.results[2] > first, "tam zamanında atlayış daha uzun değil")


func _podium() -> void:
	await _wait_state(game.State.PODIUM, 600)
	await _frames(40)
	var pod: Node2D = game.podium
	var saved := _saved().get_value("rekor", "uzun_atlama", {}) as Dictionary
	_check(pod.record and absf(float(saved.get("deger", -1.0)) - game.event.best()) < 0.001 and saved.get("hayvan", "") == "panda",
		"ilk dalda rekor kaydedilmedi: %s" % saved)
	_check(not game._ipucu().is_empty(), "tören: ipucu eli hareket göstermiyor")
	_check(pod.athlete.data.id == &"panda" and pod.athlete._head_kit.visible, "törende sporcu ya da forması yok")
	await _shot("5_toren")
	# Uzağa bırakılan madalya askıya döner
	var medal_at: Vector2 = pod.medal.global_position
	await _drag(medal_at, Vector2(300, 640))
	await _frames(40)
	_check(not pod.worn and pod.medal.global_position.distance_to(medal_at) < 3.0, "uzağa bırakılan madalya askıya dönmedi")
	# Göğse bırakılan takılır
	await _drag(medal_at, pod.athlete.chest_global())
	await _frames(30)
	_check(pod.worn and pod.medal.get_parent() != pod, "göğse bırakılan madalya takılmadı")
	await _frames(40)
	await _shot("6_madalya")


# Kutlamadan sonra soyunma odası (son seçimle); düdükle dal yeniden başlar: kumda rekor bayrağı; kısa atlayışlarla
# rekor değişmez
func _second_round() -> void:
	await _wait_state(game.State.LOCKER, 600)
	_check(game.locker.athlete_id == "panda" and game.locker.kit["color"] == "mavi", "törenden sonra soyunma odası son seçimle açılmadı")
	await _frames(30)
	await _tap_locker(game.locker.plan["ready"])
	await _wait_state(game.State.EVENT, 200)
	var ev: Node2D = game.event
	var record: float = game.record_value("uzun_atlama")
	_check(ev.record > 0.0 and is_equal_approx(ev.record, record) and ev.results.is_empty(), "dal yeniden başlamadı ya da rekor bayrağı yok")
	await _frames(40)
	await _shot("7_rekor_bayragi")
	for i in 3:
		await _wait_phase(ev.Phase.READY, 400)
		await _frames(10)
		_touch(PRESS, true, 0)
		await _frames(3)
		_touch(PRESS, false, 0)
		await _wait_phase(ev.Phase.LANDED, 600)
	await _wait_state(game.State.PODIUM, 600)
	_check(not game.podium.record and is_equal_approx(game.record_value("uzun_atlama"), record), "kısa atlayışlar rekoru değiştirdi")


# Törende ve dalın ortasında geri: soyunma odası, madalya yok
func _back_from_event() -> void:
	await _frames(40)
	await _double_back()
	await _wait_state(game.State.LOCKER, 200)
	_check(not game.podium.worn and game.locker.visible, "törende geri soyunma odasına dönmedi")
	await _frames(30)
	await _tap_locker(game.locker.plan["ready"])
	await _wait_state(game.State.EVENT, 200)
	await _frames(30)
	_touch(PRESS, true, 0)
	await _frames(10)
	_touch(PRESS, false, 0)
	await _double_back()
	await _wait_state(game.State.LOCKER, 200)
	_check(current_scene == game and game.locker.visible and not game.podium.visible, "dalda geri soyunma odasına dönmedi")


# Yeniden açılış: kayıtlı sporcu ve forma
func _reopened() -> void:
	await _frames(30)
	_check(game.state == game.State.LOCKER and game.locker.athlete_id == "panda" and game.locker.kit["pattern"] == "cizgili"
		and game.locker.kit["emblem"] == "kalp", "yeniden açılışta kayıtlı sporcu / forma yok")


func _back_to_menu() -> void:
	await _frames(30)
	var c: Vector2 = game.back_button.get_global_rect().get_center()
	_tap(c)
	await _frames(30)
	_tap(c)
	for k in 300:
		await process_frame
		if current_scene and current_scene.scene_file_path == MENU_SCENE and not root.get_node("SahneGecis").gecis_suruyor:
			break
	_check(current_scene != null and current_scene.scene_file_path == MENU_SCENE, "geri ana menüye dönmedi")


func _double_back() -> void:
	var c: Vector2 = game.back_button.get_global_rect().get_center()
	_tap(c)
	await _frames(30)
	_tap(c)


func _wait_phase(p: int, frames: int = 300) -> void:
	for k in frames:
		await process_frame
		if game.event.phase == p:
			return
	_check(false, "beklenen dal evresine geçilmedi: %d (şu an %d)" % [p, game.event.phase])


func _wait_state(s: int, frames: int = 300) -> void:
	for k in frames:
		await process_frame
		if game.state == s:
			return
	_check(false, "beklenen duruma geçilmedi: %d (şu an %d)" % [s, game.state])


func _saved() -> ConfigFile:
	var config := ConfigFile.new()
	config.load(SAVE)
	return config


func _drag(from: Vector2, to: Vector2) -> void:
	_touch(from, true, 0)
	await _frames(3)
	for k in 12:
		_drag_event(from.lerp(to, (k + 1) / 12.0) + Vector2(0.0, Settings.MEDAL_LIFT), 0)
		await process_frame
	await _frames(12)
	_touch(to + Vector2(0.0, Settings.MEDAL_LIFT), false, 0)
	await _frames(3)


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
