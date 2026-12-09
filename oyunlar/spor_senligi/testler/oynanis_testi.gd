extends SceneTree
# Hayvan Spor Şenliği oynanış testi (pencereli). Proje kökünden:
#   godot --path . --fixed-fps 60 --resolution 1280x720 -s res://oyunlar/spor_senligi/testler/oynanis_testi.gd -- <klasör> [centik]
# centik: iki yanda 100, altta 30 piksellik güvensiz bölge taklit edilir (EkranYardimcisi.deneme_bosluklari).
# Oyun henüz menüde olmadığı için menü açıldıktan sonra SahneGecis ile açılır. Denetler:
#   - ayarlar.gd problems() boş; ekran yatay; kayıtsız açılışta 1. gün şenlik alanında başlar, iki mekânın kurdelesi
#     kopar (çuval, uzun atlama), öteki mekânlar kapalı; ipucu eli günün mekânını gösterir; kapalı mekâna dokunmak bir şey
#     açmaz;
#   - çuval mekânı soyunma odasını açar: varsayılan sporcu ve forma, düdükte çuval rozeti; hayvan düğmesi sporcuyu
#     değiştirir (panda); renk, desen, amblem, aksesuar sekmeleri ve seçenekleri büyük sporcunun formasına geçer; düdük
#     seçimi kaydeder ve çuvalı açar (sporcu panda, formasıyla);
#   - her dalda ipucu eli bir hareket gösterir:
#     - çuval: halka varmadan dokununca normal hop, halka hedefteyken süper hop; bitişte kurdele kopar, rekor kaydedilir;
#     - uzun atlama: tahtaya kadar basılı tutma, kısa dokunuş (daha kısa), parlak şeritte bırakma (daha uzun); rekor;
#     - yüzme: sol-sağ sırayla kulaç güçlü, aynı taraf üst üste zayıf; duvara varınca biter, rekor yok;
#     - basket: kısa çekiş atış sayılmaz, yanlış atış girmez, ipucu atışı basket olur; giren atış sayısı rekor;
#     - bisiklet: pedalın çevresinde daire çizmek bisikleti ilerletir (iki yönde), pedaldan uzakta çizmek ilerletmez;
#       bitişe varınca biter, rekor yok;
#     - kayak: ilk dokunuşla kayış başlar; kapının dışından geçen kapıyı kaçırır, kapının yüksekliğine sürüklenen
#       kayakçı geçer; geçilen kapı sayısı rekor;
#   - tören: sporcu formasıyla; uzağa bırakılan madalya askıya döner, göğse bırakılan takılır; sonra şenlik alanı: dalın
#     mekânında madalya, günün biten dalı kaydedilir, biten dalın mekânı yeniden açılmaz;
#   - madalya albümü: madalya takılınca panda x çuval madalyası kazanılır ve kaydedilir; şenlik alanındaki düğme albümü
#     açar (madalya dolu), madalyaya dokunmak onu sallar, kaydırma ve oklar sayfayı çevirir, geri albümü kapatır;
#   - iki dal bitince gün sonu: 2. gün başlar (kaydedilir), yüzme mekânı açılır; sonraki günlerde yüzme, basket,
#     bisiklet, kayak oynanır, kalan dal geliştirici kısayoluyla (F9) biter;
#   - dalın ortasında çift dokunuşlu geri: soyunma odası; soyunma odasında geri: şenlik alanı; oradan ana menü;
#   - oyun yeniden açılınca kayıtlı gün, günün biten dalları, sporcu ve forma gelir;
#   - son gün (12.) meydanda bayrak koşusu: kürsüye dokununca soyunma odası, dokundukça koşucu ilerler, arkadaşına
#     varınca durur; uzağa bırakılan sopa geri döner, arkadaşın eline bırakılan geçer; dört koşucu bitirince tören,
#     sonra kapanış töreni (on hayvan sahnede) ve final ekranı (OyunBitti), oyun tamamlandı sayılır; "sonsuz" sonsuz
#     şenliği başlatır
#     (bütün mekânlar açık, zor düzey, kayıtlı gün değişmez), F9 ile yeni sonsuz gün.
# Kullanıcının kayıtları ve tamamlanma bilgisi yedeklenip geri yazılır. <klasör> içine ekran görüntüleri kaydeder.
# Test penceresi odağı kaybederse oyun parmağı bırakılmış sayar; baskette iptal olan atış yazılır ve yeniden denenir.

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
var _bitmisti := false


func _check(condition: bool, message: String) -> void:
	if not condition:
		_fails += 1
		printerr("HATA: " + message)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else OS.get_user_data_dir()
	if args.has("centik"):
		EkranYardimcisi.deneme_bosluklari = Vector4(100, 0, 100, 30)
	_bitmisti = OyunBitti.tamamlandi_mi("spor_senligi")
	OyunBitti.sifirla("spor_senligi")
	for path in SAVES:
		if FileAccess.file_exists(path):
			_backups[path] = FileAccess.get_file_as_bytes(path)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(Settings.problems().is_empty(), "ayarlar: %s" % ", ".join(Settings.problems()))
	await _open()
	if game != null:
		_check(root.content_scale_size == Vector2i(1280, 720), "ekran yatay değil: %s" % root.content_scale_size)
		await _first_day()
		await _day(1, "yuzme", _swim, true)
		await _day(2, "basket", _basket, true)
		await _day(3, "bisiklet", _bike, true)
		await _day(4, "kayak", _ski, false)
		await _back_from_event()
		await _back_to_menu()
		await _open()
		if game != null:
			await _reopened()
			await _finale_and_endless()
			await _back_to_menu()
	if _bitmisti:
		OyunBitti.tamamla("spor_senligi")
	else:
		OyunBitti.sifirla("spor_senligi")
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


func _tap_field(id: String) -> void:
	_tap(game.field.to_global(game.field.venue_center(id)))
	await _frames(8)


# 1. gün: açılış, kapalı mekân, çuval (soyunma odası seçimleriyle), uzun atlama, gün sonu, 2. gün
func _first_day() -> void:
	var field: Node2D = game.field
	await _frames(20)
	_check(game.day == 0 and not field.opening.is_empty(), "1. günün açılış kutlaması başlamadı")
	await _frames(20)
	await _shot("0_alan_acilis")
	await _wait_state(game.State.FIELD, 400)
	_check(field.is_open("cuval") and field.is_open("uzun_atlama") and not field.is_open("yuzme"), "1. günün mekânları yanlış açık")
	var hand: IpucuEli = null
	for child in game.get_children():
		if child is IpucuEli:
			hand = child
	_check(hand != null, "ipucu eli eklenmemiş")
	_check(not game._ipucu().is_empty(), "şenlik alanı: ipucu eli hareket göstermiyor")
	await _shot("0_alan")
	await _tap_field("yuzme")
	await _frames(20)
	_check(game.state == game.State.FIELD, "kapalı mekân bir şey açtı")
	await _tap_field("cuval")
	await _wait_state(game.State.LOCKER, 200)
	await _locker()
	await _sack()
	await _podium(true)
	await _wait_state(game.State.FIELD, 300)
	_check(game.done_today == ["cuval"] and _saved().get_value("ilerleme", "tamam", []) == ["cuval"], "biten dal kaydedilmedi")
	await _frames(30)
	await _shot("alan_madalya")
	await _album()
	await _tap_field("cuval")
	await _frames(20)
	_check(game.state == game.State.FIELD, "biten dalın mekânı yeniden açıldı")
	await _tap_field("uzun_atlama")
	await _wait_state(game.State.LOCKER, 200)
	_check(game.locker.next_event == "uzun_atlama", "düdükte uzun atlama rozeti yok")
	await _frames(20)
	await _tap_locker(game.locker.plan["ready"])
	await _wait_state(game.State.EVENT, 200)
	await _frames(30)
	_check(not game._ipucu().is_empty(), "uzun atlama: ipucu eli hareket göstermiyor")
	await _long_jump()
	await _podium(false)
	await _wait_state(game.State.CELEBRATING, 400)
	await _frames(30)
	await _shot("gun_sonu")
	await _wait_day(1)
	_check(int(_saved().get_value("ilerleme", "gun", -1)) == 1 and _saved().get_value("ilerleme", "tamam", ["x"]) == [],
		"2. gün kaydedilmedi")
	_check(field.is_open("yuzme") and not field.is_open("basket"), "2. günde yüzme açılmadı")


# Madalya albümü: kazanılan madalya, açma, dokunma, sayfa çevirme, geri ile kapatma
func _album() -> void:
	var al: Node2D = game.album
	_check(al.has_sticker("panda", "cuval") and _saved().get_value("album", "panda_cuval", false), "çuval madalyası kazanılmadı / kaydedilmedi")
	_check(al.show_button and al.has_new, "albüm düğmesi ya da yeni madalya noktası yok")
	_tap(al.button_center)
	await _frames(30)
	_check(al.shown and al.page == 0 and game._ipucu().is_empty(), "albüm açılmadı")
	var i := Settings.ANIMALS.find("panda")
	_check(al._slots[i].filled and not al._slots[0].filled, "albümde madalyalar yanlış")
	_tap(al.slot_point(i))
	await _frames(10)
	_check(al._slots[i]._wiggle > 0.0, "madalyaya dokunmak sallamadı")
	await _frames(20)
	await _shot("album")
	_touch(Vector2(900, 400), true, 0)
	await _frames(2)
	_touch(Vector2(600, 400), false, 0)
	await _frames(20)
	_check(al.page == 1, "kaydırma sayfayı çevirmedi")
	_tap(al._arrow_rect(-1).get_center())
	await _frames(20)
	_check(al.page == 0, "ok sayfayı çevirmedi")
	await _double_back()
	await _frames(20)
	_check(not al.shown and game.state == game.State.FIELD and game.field.visible, "geri albümü kapatmadı")


# Gün başlar (açılış kutlaması bitene kadar beklenir)
func _wait_day(index: int) -> void:
	for k in 900:
		await process_frame
		if game.day == index and game.state == game.State.FIELD:
			return
	_check(false, "%d. gün başlamadı" % (index + 1))


# Bir gün: id mekânından soyunma odası, düdük, dal (play), tören, şenlik alanı; finish ise kalan dal F9 ile biter
func _day(index: int, id: String, play: Callable, finish: bool) -> void:
	await _wait_day(index)
	_check(game.day_info["events"].has(id), "%d. günde %s yok" % [index + 1, id])
	await _frames(20)
	await _tap_field(id)
	await _wait_state(game.State.LOCKER, 200)
	await _frames(20)
	await _tap_locker(game.locker.plan["ready"])
	await _wait_state(game.State.EVENT, 200)
	_check(game.event_id == id and game.event.visible and game.event.level == int(Settings.DAYS[index]["level"]), "%s açılmadı" % id)
	await _frames(30)
	_check(not game._ipucu().is_empty(), "%s: ipucu eli hareket göstermiyor" % id)
	await play.call()
	await _podium(false)
	await _wait_state(game.State.FIELD, 300)
	_check(game.done_today.has(id), "%s bitti sayılmadı" % id)
	if finish:
		game._dev_finish_day()
		await _wait_day(index + 1)


func _locker() -> void:
	var lk: Node2D = game.locker
	await _frames(20)
	_check(game.state == game.State.LOCKER and lk.visible, "soyunma odası açılmadı")
	_check(lk.athlete_id == Settings.DEFAULT_ATHLETE and lk.kit == Settings.DEFAULT_KIT, "kayıtsız açılışta varsayılan sporcu / forma yok")
	_check(lk.next_event == "cuval", "düdükte dalın rozeti yok")
	_check(not game._ipucu().is_empty(), "soyunma odası: ipucu eli hareket göstermiyor")
	await _shot("0_soyunma_hayvan")
	await _tap_locker(lk.cell_center(Settings.ANIMALS.find("panda")))
	_check(lk.athlete_id == "panda" and lk.preview.data.id == &"panda", "hayvan düğmesi sporcuyu değiştirmedi")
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
	await _tap_locker(lk.plan["ready"])
	await _wait_state(game.State.EVENT, 200)
	var last := _saved().get_value("forma", "son", {}) as Dictionary
	_check(last.get("hayvan", "") == "panda" and last.get("color", "") == "mavi" and last.get("accessory", "") == "sapka",
		"seçim kaydedilmedi: %s" % last)
	_check(game.event_id == "cuval" and game.event.athlete_id == "panda" and game.event.athlete._body_kit.visible
		and game.event.kit["emblem"] == "kalp", "dal ya da sporcu / forma yanlış")


func _tap_locker(local: Vector2) -> void:
	_tap(game.locker.to_global(local))
	await _frames(8)


func _sack() -> void:
	var ev: Node2D = game.event
	await _frames(30)
	_check(not game._ipucu().is_empty(), "çuval: ipucu eli hareket göstermiyor")
	await _shot("1_cuval")
	# Halka varmadan: normal hop
	_tap(PRESS)
	await _frames(2)
	_check(ev.phase == ev.Phase.HOP and not ev.super_hop and ev.supers == 0, "erken dokunuş normal hop değil")
	await _wait_sack_phase(ev.Phase.WAIT)
	# Halka hedefteyken: süper hop (bitişe kadar)
	var shots := 0
	while ev.phase != ev.Phase.DONE:
		await _wait_beat()
		if ev.phase != ev.Phase.WAIT:
			break
		_tap(PRESS)
		await _frames(2)
		_check(ev.super_hop, "ritimde dokunuş süper hop değil")
		if shots == 1:
			await _frames(6)
			await _shot("2_cuval_super")
		shots += 1
		await _wait_sack_phase(ev.Phase.WAIT, ev.Phase.DONE)
	_check(ev.supers == shots and ev._ribbon_broken and is_equal_approx(ev.athlete.position.x, Settings.FINISH_X), "çuval bitmedi ya da süper hop sayısı yanlış")
	await _frames(20)
	await _shot("3_cuval_bitis")
	await _wait_state(game.State.PODIUM, 400)
	var saved := _saved().get_value("rekor", "cuval", {}) as Dictionary
	_check(int(saved.get("deger", -1)) == shots and saved.get("hayvan", "") == "panda", "çuval rekoru kaydedilmedi: %s" % saved)


func _wait_sack_phase(a: int, b: int = -1) -> void:
	for k in 200:
		await process_frame
		if game.event.phase == a or game.event.phase == b:
			return
	_check(false, "çuval evresi gelmedi")


func _wait_beat() -> void:
	for k in 200:
		await process_frame
		var ev: Node2D = game.event
		if ev.phase != ev.Phase.WAIT or (Hesap.on_beat(ev.beat_time) and Hesap.on_beat(ev.beat_time + 0.05)):
			return


func _long_jump() -> void:
	var ev: Node2D = game.event
	_check(ev.phase == ev.Phase.READY and is_equal_approx(ev.athlete.position.x, Settings.RUN_START_X), "sporcu koşu başlangıcında değil")
	await _shot("4_uzun_atlama")
	_touch(PRESS, true, 0)
	await _frames(30)
	_check(ev.phase == ev.Phase.RUN and ev.speed > Settings.JOG_SPEED, "basılı tutunca sporcu hızlanmıyor")
	await _wait_phase(ev.Phase.AIR)
	await _frames(12)
	await _shot("5_havada")
	_touch(PRESS, false, 0)
	await _wait_phase(ev.Phase.LANDED)
	var first: float = ev.results[0]
	_check(ev.marks.size() == 1 and absf(ev.marks[0] - (Settings.BOARD_X + Hesap.jump_length(first))) < 2.0, "iz iniş yerinde değil")
	_check(not ev.perfect and first > 0.6, "tahtaya kadar basılı tutunca atlayış kısa: %.2f" % first)
	await _wait_phase(ev.Phase.READY, 400)
	await _frames(20)
	_touch(PRESS, true, 0)
	await _frames(4)
	_touch(PRESS, false, 0)
	await _wait_phase(ev.Phase.LANDED, 600)
	_check(ev.results.size() == 2 and ev.results[1] < first, "kısa dokunuşta atlayış kısalmadı")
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
	await _wait_state(game.State.PODIUM, 600)
	var saved := _saved().get_value("rekor", "uzun_atlama", {}) as Dictionary
	_check(absf(float(saved.get("deger", -1.0)) - ev.best()) < 0.001, "uzun atlama rekoru kaydedilmedi: %s" % saved)


func _swim() -> void:
	var ev: Node2D = game.event
	await _shot("6_yuzme")
	var left := Vector2(300, 420)
	var right := Vector2(980, 420)
	_tap(left)
	await _frames(10)
	_tap(right)
	await _frames(10)
	_check(ev.strokes == 2 and ev.strong == 2 and ev.last_side == 1, "sol-sağ kulaç güçlü sayılmadı")
	_tap(right)
	await _frames(10)
	_check(ev.strokes == 3 and ev.strong == 2, "aynı taraf üst üste zayıf kulaç olmadı")
	await _frames(6)
	await _shot("7_yuzme_kulac")
	var side := 0
	for k in 60:
		if ev.phase == ev.Phase.DONE:
			break
		_tap(left if side == 0 else right)
		side = 1 - side
		await _frames(14)
	await _frames(60)
	_check(ev.phase == ev.Phase.DONE and ev.athlete.position.x >= ev.finish_x() - 8.0, "yüzücü duvara varmadı")
	await _shot("8_yuzme_bitis")
	await _wait_state(game.State.PODIUM, 400)
	_check(not game.podium.record and not _saved().has_section_key("rekor", "yuzme"), "yüzmede rekor yazıldı")


func _basket() -> void:
	var ev: Node2D = game.event
	var home: Vector2 = ev.to_global(Settings.BALL_HOME)
	await _shot("9_basket")
	# Kısa çekiş atış sayılmaz
	await _drag_raw(home, home + Vector2(15, -10))
	await _frames(5)
	_check(ev.phase == ev.Phase.READY and ev.shot_index == 0, "kısa çekiş atış sayıldı")
	# Yanlış atış girmez
	await _drag_raw(home, home + Vector2(60, -20))
	_check(ev.phase == ev.Phase.FLY, "atış yapılmadı")
	await _wait_basket_ready(1)
	_check(ev.results == [false], "yanlış atış basket oldu")
	# İpucu atışı basket olur (önce nişan görüntüsü)
	_touch(home, true, 0)
	await _frames(3)
	_drag_event(home + Hesap.ideal_drag(), 0)
	await _frames(10)
	await _shot("10_basket_nisan")
	_touch(home + Hesap.ideal_drag(), false, 0)
	await _frames(40)
	await _shot("11_basket_ucus")
	await _wait_basket_ready(2)
	_check(ev.results == [false, true], "ipucu atışı basket olmadı: %s" % [ev.results])
	var tries := 0
	while ev.shot_index < ev.shots() and tries < 12:
		tries += 1
		await _drag_raw(home, home + Hesap.ideal_drag())
		if ev.phase != ev.Phase.FLY:
			# Test penceresi odağı kaybederse oyun parmağı bırakılmış sayar, nişan iptal olur: yeniden dene
			print("Not: atış iptal oldu (pencere odağı?), yeniden deneniyor")
			await _frames(10)
			continue
		await _wait_basket_ready(ev.shot_index + 1)
	await _wait_state(game.State.PODIUM, 400)
	var saved := _saved().get_value("rekor", "basket", {}) as Dictionary
	_check(int(saved.get("deger", -1)) == ev.shots() - 1, "basket rekoru yanlış: %s" % saved)


func _bike() -> void:
	var ev: Node2D = game.event
	var c: Vector2 = ev.to_global(Settings.CRANK)
	await _shot("15_bisiklet")
	# Pedaldan uzakta daire: ilerlemez
	var x0: float = ev.bike_x
	await _circle(Vector2(400, 300), 60.0, 1.0, 1)
	_check(is_equal_approx(ev.bike_x, x0), "pedaldan uzakta çizilen daire bisikleti ilerletti")
	# Pedalın çevresinde saat yönünde ve tersine: ilerler
	await _circle(c, 70.0, 1.0, 1)
	var x1: float = ev.bike_x
	_check(x1 > x0 + 50.0, "pedal çevirmek ilerletmedi")
	await _circle(c, 70.0, -1.0, 1)
	_check(ev.bike_x > x1 + 50.0, "ters yönde pedal ilerletmedi")
	await _shot("16_bisiklet_pedal")
	var laps := 0
	while ev.phase != ev.Phase.DONE and laps < 40:
		await _circle(c, 70.0, 1.0, 1)
		laps += 1
		if laps == 4:
			await _shot("17_bisiklet_tepe")
	_check(ev.phase == ev.Phase.DONE and ev.bike_x >= Settings.ROAD_END - 1.0, "bisiklet bitişe varmadı")
	await _wait_state(game.State.PODIUM, 400)
	_check(not game.podium.record and not _saved().has_section_key("rekor", "bisiklet"), "bisiklette rekor yazıldı")


# Parmakla daire: merkez çevresinde dir yönünde (1 saat yönü) laps tur, sonra parmak kalkar
func _circle(center: Vector2, r: float, dir: float, laps: int) -> void:
	_touch(center + Vector2(r, 0), true, 0)
	await _frames(2)
	for k in laps * 16:
		_drag_event(center + Vector2(r, 0).rotated(dir * TAU * (k + 1) / 16.0), 0)
		await process_frame
	_touch(center + Vector2(r, 0), false, 0)
	await _frames(2)


func _ski() -> void:
	var ev: Node2D = game.event
	_check(ev.phase == ev.Phase.READY and not ev._stands.visible, "kayak hazır değil ya da tribün görünüyor")
	await _shot("18_kayak")
	# İlk kapı: kapının dışında kal (kaçır); sonra her kapının yüksekliğine sürükle
	var g0: float = ev.gates[0]
	var away: float = Settings.SKI_TOP if g0 > 560.0 else Settings.SKI_BOTTOM
	var finger := Vector2(700, away)
	_touch(ev.to_global(finger), true, 0)
	await _frames(2)
	_check(ev.phase == ev.Phase.SKI, "dokununca kayış başlamadı")
	var shot_taken := false
	for k in 3000:
		if ev.phase == ev.Phase.DONE:
			break
		var i: int = ev.next_gate()
		var want: float = away if i == 0 else (ev.gates[i] if i > 0 else finger.y)
		if want != finger.y:
			finger.y = want
			_drag_event(ev.to_global(finger), 0)
		if i == 3 and not shot_taken and ev.gate_x(3) < Settings.SKIER_X + 120.0:
			shot_taken = true
			await _shot("19_kayak_kapi")
		await process_frame
	_touch(ev.to_global(finger), false, 0)
	_check(ev.results.size() == Settings.GATES and not ev.results[0] and ev.passed() == Settings.GATES - 1,
		"kayak kapıları yanlış sayıldı: %s" % [ev.results])
	await _frames(10)
	await _shot("20_kayak_bitis")
	await _wait_state(game.State.PODIUM, 400)
	var saved := _saved().get_value("rekor", "kayak", {}) as Dictionary
	_check(int(saved.get("deger", -1)) == Settings.GATES - 1, "kayak rekoru yanlış: %s" % saved)


func _wait_basket_ready(count: int) -> void:
	for k in 400:
		await process_frame
		var ev: Node2D = game.event
		if ev.results.size() >= count and (ev.phase == ev.Phase.READY or ev.shot_index >= ev.shots()):
			return
	_check(false, "basket atışı bitmedi")


# Tören: sporcu formasıyla; uzağa bırakılan madalya döner (first: yalnızca ilk törende denenir), göğse takılır
func _podium(first: bool) -> void:
	await _frames(40)
	var pod: Node2D = game.podium
	_check(pod.athlete.data.id == &"panda" and pod.athlete._head_kit.visible, "törende sporcu ya da forması yok")
	_check(not game._ipucu().is_empty(), "tören: ipucu eli hareket göstermiyor")
	var medal_at: Vector2 = pod.medal.global_position
	if first:
		_check(pod.record, "ilk çuvalda rekor sayılmadı")
		await _shot("12_toren")
		await _drag(medal_at, Vector2(300, 640))
		await _frames(40)
		_check(not pod.worn and pod.medal.global_position.distance_to(medal_at) < 3.0, "uzağa bırakılan madalya askıya dönmedi")
	await _drag(medal_at, pod.athlete.chest_global())
	await _frames(30)
	_check(pod.worn and pod.medal.get_parent() != pod, "göğse bırakılan madalya takılmadı")
	if first:
		await _frames(40)
		await _shot("13_madalya")


# Bayrak koşusu: dokunarak koş, arkadaşa varınca sopayı uzağa (geri döner), sonra arkadaşın eline; dört koşucu
func _relay() -> void:
	var ev: Node2D = game.event
	await _frames(30)
	_check(ev.team.size() == 4 and ev.team[1]._body_kit.visible, "takım ya da forması yok")
	_check(not game._ipucu().is_empty(), "bayrak koşusu: ipucu eli hareket göstermiyor")
	await _shot("26_bayrak")
	var first_handoff := true
	for k in 400:
		if ev.phase == ev.Phase.DONE:
			break
		if ev.phase == ev.Phase.RUN:
			_tap(PRESS)
			await _frames(6)
			continue
		# Devir: sopa parlar
		await _frames(10)
		var from: Vector2 = ev.to_global(ev.baton)
		var to: Vector2 = ev.to_global(ev.hand(ev.runner + 1))
		var before: int = ev.runner
		if first_handoff:
			first_handoff = false
			await _shot("27_bayrak_devir")
			await _drag_baton(from, from + Vector2(-200, 120))
			await _frames(30)
			_check(ev.phase == ev.Phase.HANDOFF and ev.runner == before, "uzağa bırakılan sopa geçti")
			from = ev.to_global(ev.baton)
		await _drag_baton(from, to)
		await _frames(4)
		_check(ev.runner == before + 1, "arkadaşın eline bırakılan sopa geçmedi")
	_check(ev.phase == ev.Phase.DONE and ev.runner == 3 and ev._ribbon_broken, "bayrak koşusu bitmedi")
	await _wait_state(game.State.PODIUM, 400)


func _drag_baton(from: Vector2, to: Vector2) -> void:
	_touch(from, true, 0)
	await _frames(3)
	for k in 10:
		_drag_event(from.lerp(to, (k + 1) / 10.0) + Vector2(0.0, Settings.BATON_LIFT), 0)
		await process_frame
	await _frames(10)
	_touch(to + Vector2(0.0, Settings.BATON_LIFT), false, 0)
	await _frames(3)


# Dalın ortasında geri: soyunma odası; soyunma odasında geri: şenlik alanı
func _back_from_event() -> void:
	await _frames(30)
	var other: String = game.field.next_venue()
	_check(other != "", "günün kalan dalı yok")
	await _tap_field(other)
	await _wait_state(game.State.LOCKER, 200)
	await _frames(20)
	await _tap_locker(game.locker.plan["ready"])
	await _wait_state(game.State.EVENT, 200)
	await _frames(30)
	_touch(PRESS, true, 0)
	await _frames(10)
	_touch(PRESS, false, 0)
	await _double_back()
	await _wait_state(game.State.LOCKER, 200)
	_check(current_scene == game and game.locker.visible and not game.done_today.has(other), "dalda geri soyunma odasına dönmedi")
	await _frames(20)
	await _double_back()
	await _wait_state(game.State.FIELD, 200)
	_check(game.field.visible, "soyunma odasında geri şenlik alanına dönmedi")


# Yeniden açılış: kayıtlı gün, günün biten dalı, sporcu ve forma
func _reopened() -> void:
	await _wait_state(game.State.FIELD, 300)
	_check(game.day == 4 and game.done_today == ["kayak"] and game.field.done.has("kayak"), "yeniden açılışta gün / biten dal yok")
	_check(game.athlete_id == "panda" and game.kit["pattern"] == "cizgili" and game.kit["emblem"] == "kalp", "yeniden açılışta sporcu / forma yok")
	_check(game.field.records.has("kayak") and game.field.records.has("cuval"), "rekor bayrakları yok")
	await _frames(20)
	await _shot("21_alan_kayitli")


# Son gün: bayrak koşusu, tören, kapanış töreni, final ekranı, tamamlandı; sonsuz şenlik
func _finale_and_endless() -> void:
	game._start_day(Settings.DAYS.size() - 1, false)
	await _wait_day(Settings.DAYS.size() - 1)
	_check(game.day_info["events"] == [Settings.RELAY] and not game._ipucu().is_empty(), "son günde bayrak koşusu / ipucu yok")
	await _shot("22_alan_son_gun")
	_tap(game.field.to_global(Settings.PLAZA))
	await _wait_state(game.State.LOCKER, 200)
	await _frames(20)
	await _tap_locker(game.locker.plan["ready"])
	await _wait_state(game.State.EVENT, 200)
	_check(game.event_id == Settings.RELAY, "bayrak koşusu açılmadı")
	await _relay()
	await _podium(false)
	for k in 600:
		await process_frame
		if game.podium.closing_mode:
			break
	_check(game.podium.closing_mode and game.podium.cast.size() == Settings.ANIMALS.size(), "kapanış töreni başlamadı")
	await _frames(60)
	await _shot("23_kapanis")
	for k in 900:
		await process_frame
		if OyunBitti.acik:
			break
	_check(OyunBitti.acik, "son günden sonra final ekranı açılmadı")
	_check(OyunBitti.tamamlandi_mi("spor_senligi"), "oyun tamamlandı sayılmadı")
	await _frames(240)
	await _shot("24_final")
	var screen: OyunBitti = null
	for child in root.get_children():
		if child is OyunBitti:
			screen = child
	_check(screen != null, "final ekranı düğümü bulunamadı")
	if screen == null:
		return
	var saved_day := int(_saved().get_value("ilerleme", "gun", -1))
	screen._eylem("sonsuz")
	for k in 300:
		await process_frame
		if game.state == game.State.FIELD and game.endless:
			break
	_check(game.endless and game.state == game.State.FIELD, "sonsuz şenlik başlamadı")
	_check(game.field.open.size() == Settings.EVENT_ORDER.size() and int(game.day_info["level"]) == Settings.ENDLESS_LEVEL,
		"sonsuz şenlikte mekânlar / düzey yanlış")
	await _shot("25_sonsuz")
	game._dev_finish_day()
	await _wait_state(game.State.CELEBRATING, 200)
	await _wait_state(game.State.FIELD, 400)
	_check(game.endless and game.done_today.is_empty(), "sonsuz şenlikte yeni gün gelmedi")
	_check(int(_saved().get_value("ilerleme", "gun", -1)) == saved_day, "sonsuz şenlik kayıtlı günü değiştirdi")


func _back_to_menu() -> void:
	await _frames(30)
	await _double_back()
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


# Madalya sürükleme (madalya parmağın MEDAL_LIFT üstünde durur)
func _drag(from: Vector2, to: Vector2) -> void:
	_touch(from, true, 0)
	await _frames(3)
	for k in 12:
		_drag_event(from.lerp(to, (k + 1) / 12.0) + Vector2(0.0, Settings.MEDAL_LIFT), 0)
		await process_frame
	await _frames(12)
	_touch(to + Vector2(0.0, Settings.MEDAL_LIFT), false, 0)
	await _frames(3)


# Düz sürükleme (top)
func _drag_raw(from: Vector2, to: Vector2) -> void:
	_touch(from, true, 0)
	await _frames(3)
	for k in 8:
		_drag_event(from.lerp(to, (k + 1) / 8.0), 0)
		await process_frame
	_touch(to, false, 0)
	await _frames(2)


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
