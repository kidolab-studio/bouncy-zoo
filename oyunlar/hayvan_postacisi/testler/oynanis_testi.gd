extends SceneTree
# Hayvan Postacısı oynanış testi (pencereli). Proje kökünden:
#   godot --path . --fixed-fps 60 --resolution 1280x720 -s res://oyunlar/hayvan_postacisi/testler/oynanis_testi.gd -- <klasör>
# Oyun henüz menüde olmadığı için menü açıldıktan sonra SahneGecis ile açılır. Denetler:
#   - ayarlar.gd problems() boş; ekran yatay; postane açılır, günün evleri kadar göz, ilk mektup bandın ucunda;
#   - boşluğa bırakılan mektup banda döner; yanlış göze bırakılan mektup banda döner (göz sayısı değişmez); doğru göze
#     bırakılan girer; hepsi ayrılınca yola çıkma düğmesi belirir ve haritayı açar;
#   - haritada parmak bir evin önünde basılı tutulunca araba yollardan oraya gider ve durur, mektup arabanın üstüne
#     çıkar; boşluğa bırakılan mektup arabaya döner; posta kutusuna bırakılan teslim edilir, ev sahibi kapıdan çıkar;
#   - geri ile postaneye, yola çıkma düğmesiyle yine haritaya (araba yerinde, kalan mektuplar arabada);
#   - bütün mektuplar teslim edilince araba postaneye döner, gün yıldızı dolar, 2. gün postanede başlar;
#   - şekil, hayvan, numara ve karışık anahtarlı günlerde postane: mektuplar günün anahtarlarını taşır, gözler günün
#     evleri; her günde önce yanlış göz (doğru gözde anahtarın yeri parlar), sonra bütün mektuplar doğru gözlere;
#   - gişe (3. gün): mektuplar ayrılınca gişe açılır; önce yanlış kutu (hayvan başını sallar, kutu konmaz), doğru
#     kutu, eşya kutuya, iki kapak, bant, geri ile postaneye (düğmede zil) ve zil ile gişeye (kaldığı yerden), teraziye,
#     terazinin gösterdiği kadar pul, mühür; paket postanede yerde durur; haritada paket alıcının kapısına bırakılır,
#     bütün gönderiler teslim edilince gün biter;
#   - büyüyen harita ve trafik: 1. gün kapalı yoldaki eve parmak basılı tutulunca araba kapalı yola girmez; 4. gün
#     haritaya girişte köprü kurulur (açılış kutlaması), köprü yolu açılır; 5. gün araba kavşağa yaklaşınca ışık sarı /
#     kırmızı yanar, araba kavşağın önünde bekler, sonra geçer; 8. gün ördekler yaya geçidinden geçerken araba bekler;
#     bütün mektuplar teslim edilince postaneye kendiliğinden dönen araba da (yukarıdan inip köşeyi dönerek) bekler;
#   - pul albümü: 1. günün her evinin renk pulu kazanılır ve kaydedilir; postanede albüm düğmesi albümü açar, oklar ve
#     kaydırma sayfayı çevirir, kazanılmış pula dokunmak onu sallar, geri albümü kapatır (postane kalır);
#   - ipucu eli: ilk açılışta görünür; postanede, yola çıkma düğmesinde, haritada, evin önünde ve gişenin her adımında
#     bir hareket gösterir;
#   - kayıt: kayıtsız açılışta 1. gün, gün başında kaydedilir (2. gün başlayınca gun = 1);
#   - son gün F9 (geliştirici kısayolu) ile bitince final ekranı (OyunBitti) açılır, oyun tamamlandı sayılır; "sonsuz"
#     sonsuz postayı başlatır (bütün yollar ve trafik açık, paket var, kayıtlı gün değişmez), F9 ile yeni sonsuz gün;
#   - postanede çift dokunuşlu geri: ana menü.
# Kullanıcının kayıtları ve tamamlanma bilgisi yedeklenip geri yazılır.
# <klasör> içine ekran görüntüleri kaydeder. Test penceresi odağı kaybederse oyun parmağı bırakılmış sayar; test bunu
# yazar, parmağı yeniden basar ve teslimi yeniden dener.

const Settings := preload("res://oyunlar/hayvan_postacisi/ayarlar.gd")
const GAME_SCENE := "res://oyunlar/hayvan_postacisi/hayvan_postacisi.tscn"
const MENU_SCENE := "res://ana_menu/ana_menu.tscn"
const SAVE := "user://hayvan_postacisi.cfg"
const SAVES := ["user://hayvan_postacisi.cfg", "user://hayvan_postacisi.cfg.bak", "user://ipucu_eli.cfg"]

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
	_bitmisti = OyunBitti.tamamlandi_mi("hayvan_postacisi")
	OyunBitti.sifirla("hayvan_postacisi")
	for path in SAVES:
		if FileAccess.file_exists(path):
			_backups[path] = FileAccess.get_file_as_bytes(path)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(Settings.problems().is_empty(), "ayarlar: %s" % ", ".join(Settings.problems()))
	await _open()
	if game != null:
		_check(root.content_scale_size == Vector2i(1280, 720), "ekran yatay değil: %s" % root.content_scale_size)
		var first_houses: Array = await _first_day()
		await _album(first_houses)
		for i in [2, 4, 5, 10]:
			await _sort_day(i)
		await _counter_day(2)
		await _closed_roads()
		await _bridge_day()
		await _light_day()
		await _duck_day()
		await _finale_and_endless()
		await _back_to_menu()
	if _bitmisti:
		OyunBitti.tamamla("hayvan_postacisi")
	else:
		OyunBitti.sifirla("hayvan_postacisi")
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


func _first_day() -> Array:
	await _wait_letter()
	_check(game.day == 0 and not game.endless and int(_saved().get_value("ilerleme", "gun", -1)) == 0, "kayıtsız açılışta 1. gün değil")
	_check_hint("postane")
	var hand: IpucuEli = null
	for child in game.get_children():
		if child is IpucuEli:
			hand = child
	_check(hand != null, "ipucu eli eklenmemiş")
	if hand != null:
		for k in 300:
			await process_frame
			if hand._gosteriyor:
				break
		_check(hand._gosteriyor, "ipucu eli ilk açılışta görünmedi")
		await _frames(60)
		await _shot("00_ipucu")
	var houses: Array = game.office.houses
	_check(game.office.visible and not game.mail_map.visible, "postane açılmadı")
	_check(houses.size() == int(Settings.DAYS[0]["houses"]), "göz sayısı günün tanımına uymuyor: %d" % houses.size())
	await _shot("01_postane")
	# Boşluğa bırakılan mektup banda döner
	var rest: Vector2 = game.office_plan["letter"]
	await _drag(rest, Vector2(rest.x + 60.0, 160.0))
	await _wait_letter()
	_check(game.sorted_count == 0 and game.letter.position.distance_to(rest) < 2.0, "boşluğa bırakılan mektup banda dönmedi")
	# Yanlış göz
	var right: int = houses.find(game.letter.house)
	var wrong := (right + 1) % houses.size()
	await _drag(rest, game.office.cell(wrong).get_center())
	await _wait_letter()
	_check(game.sorted_count == 0 and game.office.letters[wrong].is_empty(), "yanlış göze mektup girdi")
	# Bütün mektuplar doğru gözlere
	var total: int = game.mail.size()
	_check(total == int(Settings.DAYS[0]["letters"]), "mektup sayısı günün tanımına uymuyor")
	for k in total:
		await _wait_letter()
		var i: int = houses.find(game.letter.house)
		await _drag(rest, game.office.cell(i).get_center())
		if k == 1:
			await _shot("02_surukleme")
	await _frames(40)
	_check(game.sorted_count == total, "mektupların hepsi ayrılmadı: %d" % game.sorted_count)
	_check(game.office.go_visible, "yola çıkma düğmesi belirmedi")
	_check_hint("yola çıkma düğmesi")
	await _shot("03_ayrildi")
	_tap(game.office_plan["go"])
	await _wait_state(game.State.MAP)
	_check(game.mail_map.visible, "harita açılmadı")
	_check_hint("harita")
	await _shot("04_harita")
	# İlk ev: araba gider, durur (yolda mektup bekleyen başka bir ev varsa önce orada); mektup önce boşluğa, sonra
	# posta kutusuna
	var first := await _drive_to(houses[0])
	await _wait_letter()
	_check_hint("evin önü")
	await _shot("05_evde")
	var above: Vector2 = game.letter.position
	await _drag(above, above + Vector2(-200.0, 120.0))
	await _wait_letter()
	_check(game.delivered == 0 and game.letter.position.distance_to(above) < 2.0, "boşluğa bırakılan mektup arabaya dönmedi")
	await _deliver_all(first)
	await _frames(30)
	await _shot("06_teslim")
	_check(game._animals.size() > 0, "ev sahibi kapıdan çıkmadı")
	# Geri ile postaneye, sonra yine haritaya
	await _double_back()
	await _wait_state(game.State.OFFICE)
	_check(game.office.visible and game.office.go_visible, "geri postaneye dönmedi")
	var at: Vector2 = game.van_at["point"]
	_tap(game.office_plan["go"])
	await _wait_state(game.State.MAP)
	_check(game.van_at["point"].distance_to(at) < 1.0, "araba yerinde kalmadı")
	for attempt in 12:
		var waiting: Array = houses.filter(func(h: String) -> bool: return not game.bag.get(h, []).is_empty())
		if waiting.is_empty():
			break
		await _deliver_all(await _drive_to(waiting[0]))
	_check(game.delivered == total, "mektupların hepsi teslim edilmedi")
	await _wait_state(game.State.CELEBRATING, 900)
	await _shot("07_gun_sonu")
	await _wait_state(game.State.OFFICE, 600)
	_check(game.day == 1 and game.stars.is_done(0), "2. gün başlamadı")
	_check(int(_saved().get_value("ilerleme", "gun", -1)) == 1, "2. gün kaydedilmedi")
	await _wait_letter()
	await _shot("08_ikinci_gun")
	return houses


# Belirli bir günün postanesi: mektuplar günün anahtarlarını taşır; önce yanlış göz, sonra hepsi doğru gözlere
func _sort_day(index: int) -> void:
	game._start_day(index, false)
	await _wait_letter()
	var info: Dictionary = Settings.DAYS[index]
	var houses: Array = game.office.houses
	_check(houses.size() == int(info["houses"]), "%d. gün: göz sayısı %d" % [index + 1, houses.size()])
	for m: Dictionary in game.mail:
		_check(m["key"] in info["keys"] and m["to"] in houses, "%d. gün: mektup günün tanımına uymuyor: %s" % [index + 1, m])
	var rest: Vector2 = game.office_plan["letter"]
	var right: int = houses.find(game.letter.house)
	await _drag(rest, game.office.cell((right + 1) % houses.size()).get_center())
	await _frames(8)
	await _shot("10_gun%d_yanlis" % (index + 1))
	await _wait_letter()
	_check(game.sorted_count == 0, "%d. gün: yanlış göze mektup girdi" % [index + 1])
	for k in game.mail.size():
		await _wait_letter()
		if k == 1:
			await _shot("11_gun%d" % (index + 1))
		await _drag(rest, game.office.cell(houses.find(game.letter.house)).get_center())
	await _frames(40)
	_check(game.sorted_count == game.mail.size() and game.office.go_visible, "%d. gün: mektuplar ayrılmadı" % [index + 1])


# Gişe günü: mektuplar ayrılır, gişede paket hazırlanır, hepsi teslim edilir
func _counter_day(index: int) -> void:
	game._start_day(index, false)
	var parcel: Dictionary = game.parcel
	_check(not parcel.is_empty(), "%d. günde paket yok" % [index + 1])
	if parcel.is_empty():
		return
	var houses: Array = game.office.houses
	var rest: Vector2 = game.office_plan["letter"]
	for k in game.mail.size():
		await _wait_letter()
		await _drag(rest, game.office.cell(houses.find(game.letter.house)).get_center())
	await _wait_state(game.State.COUNTER, 400)
	var c: Node2D = game.counter
	await _frames(30)
	await _shot("20_gise")
	# Yanlış kutu
	var right: int = parcel["boxes"].find(parcel["size"])
	var wrong: int = (right + 1) % parcel["boxes"].size()
	await _cdrag(c.slot_position(wrong), c.hint_to())
	_check(c.box_at == "" and c.step == 0, "yanlış kutu kondu")
	_check_hint("gişe kutu")
	await _cdrag(c.slot_position(right), c.hint_to())
	_check(c.box_at == "counter" and c.step == 1, "doğru kutu konmadı")
	await _frames(20)
	_check_hint("gişe eşya")
	await _cdrag(c.hint_from(), c.hint_to())
	_check(c.step == 2 and c.box.get("item", "") == parcel["item"], "eşya kutuya girmedi")
	await _frames(20)
	await _shot("21_kutuda")
	_check_hint("gişe kapak")
	for k in 2:
		_tap(c.box_rect().get_center())
		await _frames(5)
	_check(c.step == 3, "kapaklar kapanmadı")
	await _frames(20)
	# Bant: kutunun üstünde sağa sola
	_check_hint("gişe bant")
	var r: Rect2 = c.box_rect()
	_touch(c.slot_position(0), true, 0)
	await _frames(3)
	for k in 40:
		var x: float = r.position.x + r.size.x * (0.5 + 0.45 * sin(k * 0.5))
		_drag_event(Vector2(x, r.position.y + r.size.y * 0.5) + Vector2(0.0, Settings.HOLD_LIFT), 0)
		await process_frame
		if c.step != 3:
			break
	_touch(r.get_center(), false, 0)
	await _frames(20)
	_check(c.step == 4, "bant bitmedi")
	# Geri: postanede zil; zil ile gişeye, kaldığı yerden
	await _double_back()
	await _wait_state(game.State.OFFICE)
	_check(game.office.go_visible and game.office.go_icon == "bell", "postanede gişe zili yok")
	await _shot("22_zil")
	_tap(game.office_plan["go"])
	await _wait_state(game.State.COUNTER)
	_check(c.step == 4, "gişe kaldığı yerden sürmedi")
	await _frames(10)
	_check_hint("gişe terazi")
	await _cdrag(c.hint_from(), c.hint_to())
	_check(c.box_at == "scale" and c.step == 5, "kutu teraziye konmadı")
	await _frames(20)
	for k in int(parcel["weight"]):
		await _cdrag(c.slot_position(0), c.box_rect().get_center())
		await _frames(5)
	_check(int(c.box.get("stamps", 0)) == int(parcel["weight"]) and c.step == 6, "pullar yapışmadı: %s" % c.box.get("stamps", 0))
	await _frames(20)
	await _shot("23_pullar")
	await _cdrag(c.slot_position(0), c.box_rect().get_center())
	await _frames(40)
	await _shot("24_hazir")
	await _wait_state(game.State.OFFICE, 600)
	_check(game.parcel_done and game.office.parcel_ready == parcel and game.office.go_icon == "van", "paket postaneye gelmedi")
	await _shot("25_postane_paket")
	_tap(game.office_plan["go"])
	await _wait_state(game.State.MAP)
	_check(game.bag[parcel["to"]].has("parcel"), "paket arabada değil")
	var all_houses: Array = houses
	for attempt in 14:
		var waiting: Array = all_houses.filter(func(h: String) -> bool: return not game.bag.get(h, []).is_empty())
		if waiting.is_empty():
			break
		var at: String = await _drive_to(waiting[0])
		if at == parcel["to"]:
			await _wait_letter()
			await _shot("26_paket_teslim")
		await _deliver_all(at)
	_check(game.delivered == game._total(), "paket günü teslimleri bitmedi")
	await _wait_state(game.State.CELEBRATING, 900)
	await _wait_state(game.State.OFFICE, 600)


# 1. günün pulları; albümü açma, sayfa çevirme, pula dokunma, geri ile kapatma
func _album(houses: Array) -> void:
	for id: String in houses:
		_check(game.album.has_sticker(id, "color"), "%s renk pulu kazanılmadı" % id)
		_check(bool(_saved().get_value("album", "%s_color" % id, false)), "%s renk pulu kaydedilmedi" % id)
	_check(game.album.show_button and not game.album.shown, "postanede albüm düğmesi yok")
	_tap(game.album.button_center)
	await _frames(20)
	_check(game.album.shown and game.album.page == 0, "albüm açılmadı")
	await _shot("09_album")
	var filled := -1
	for i in game.album.slot_count():
		if game.album._slots[i].filled:
			filled = i
	_check(filled != -1, "albümün ilk sayfasında kazanılmış pul yok")
	if filled != -1:
		_tap(game.album.slot_point(filled))
		await _frames(5)
		_check(game.album._slots[filled]._wiggle > 0.0, "pula dokununca sallanmadı")
	var right: Vector2 = game.album._arrow_rect(1).get_center()
	_tap(right)
	await _frames(20)
	_check(game.album.page == 1, "ok sayfayı çevirmedi")
	var c: Vector2 = game.album._panel.get_center()
	_touch(c, true, 0)
	await _frames(3)
	_drag_event(c + Vector2(160.0, 0.0), 0)
	_touch(c + Vector2(160.0, 0.0), false, 0)
	await _frames(20)
	_check(game.album.page == 0, "kaydırma sayfayı çevirmedi")
	await _double_back()
	await _frames(20)
	_check(not game.album.shown and game.office.visible, "geri albümü kapatmadı")


# Şu an ipucu eli bir hareket gösterebilir
func _check_hint(name: String) -> void:
	_check(not game._ipucu().is_empty(), "%s: ipucu eli hareket göstermiyor" % name)


func _saved() -> ConfigFile:
	var config := ConfigFile.new()
	config.load(SAVE)
	return config


# Son gün F9 ile biter: final ekranı, tamamlandı; sonsuz posta
func _finale_and_endless() -> void:
	if not game.office.visible:
		await _double_back()
		await _wait_state(game.State.OFFICE)
	game._start_day(Settings.DAYS.size() - 1, false)
	await _wait_letter()
	game._dev_finish_day()
	for k in 900:
		await process_frame
		if OyunBitti.acik:
			break
	_check(OyunBitti.acik, "son günden sonra final ekranı açılmadı")
	_check(OyunBitti.tamamlandi_mi("hayvan_postacisi"), "oyun tamamlandı sayılmadı")
	await _frames(240)
	await _shot("40_final")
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
		if game.state == game.State.OFFICE and game.endless:
			break
	_check(game.endless and game.state == game.State.OFFICE, "sonsuz posta başlamadı")
	_check(not game.parcel.is_empty() and game.traffic.light_on and game.traffic.crossing_on, "sonsuz postada paket / trafik yok")
	_check(not false in game.net.open, "sonsuz postada kapalı yol var")
	_check(game.office.houses.size() == Settings.MAX_HOUSES, "sonsuz postada ev sayısı yanlış")
	await _wait_letter()
	await _shot("41_sonsuz")
	var endless_day: int = game.day
	game._dev_finish_day()
	for k in 600:
		await process_frame
		if game.state == game.State.OFFICE and game.day == endless_day + 1:
			break
	_check(game.endless and game.day == endless_day + 1, "sonsuz postada yeni gün gelmedi")
	_check(int(_saved().get_value("ilerleme", "gun", -1)) == saved_day, "sonsuz posta kayıtlı günü değiştirdi")


# Postaneyi atlayıp belirli günün haritasını açar (testler için: mektuplar ayrılmış, paket hazır sayılır)
func _open_map(index: int, empty_bag: bool) -> void:
	game._start_day(index, false)
	await _frames(10)
	game.sorted_count = game.mail.size()
	game.parcel_done = true
	game.letter.visible = false
	game._go_to_map()
	await _frames(40)
	if empty_bag:
		game.bag.clear()
		game._update_pending()


# 1. gün: kapalı yoldaki evin önüne basılı tutulur; araba hiçbir karede kapalı yola girmez
func _closed_roads() -> void:
	await _open_map(0, true)
	await _wait_state(game.State.MAP)
	var target: Vector2 = game.mail_map.to_global(Settings.house_stop("inek"))
	var open: Array[bool] = Settings.open_edges(0)
	_check(not open[Settings.ROAD_EDGES.find(Settings.BRIDGE_EDGE)], "1. gün köprü yolu açık olmamalı")
	_touch(target, true, 0)
	var on_closed := false
	for k in 150:
		await process_frame
		if not open[game.van_at["edge"]]:
			on_closed = true
	_touch(target, false, 0)
	_check(not on_closed, "araba kapalı yola girdi")
	await _shot("30_kapali_yollar")


# 4. gün: haritaya girişte köprü kurulur
func _bridge_day() -> void:
	game._start_day(3, false)
	await _frames(10)
	_check(game.opening_edges.has(Settings.ROAD_EDGES.find(Settings.BRIDGE_EDGE)), "4. gün köprü açılmıyor")
	game.sorted_count = game.mail.size()
	game.parcel_done = true
	game.letter.visible = false
	game._go_to_map()
	await _frames(70)
	await _shot("31_kopru_kuruluyor")
	await _wait_state(game.State.MAP, 300)
	_check(game.opening_edges.is_empty() and game.mail_map.opening.is_empty(), "açılış kutlaması bitmedi")
	_check(game.net.open[Settings.ROAD_EDGES.find(Settings.BRIDGE_EDGE)], "köprü yolu açılmadı")
	await _shot("32_kopru")


# 5. gün: kavşağa giden araba ışıkta bekler, sonra geçer
func _light_day() -> void:
	await _open_map(4, true)
	await _wait_state(game.State.MAP)
	var node: Vector2 = Settings.ROAD_NODES[Settings.LIGHT_NODE]
	var target: Vector2 = game.mail_map.to_global(node + Vector2(150.0, 0.0))
	_touch(target, true, 0)
	var saw_red := false
	var inside_red := false
	var shot := false
	for k in 600:
		await process_frame
		var d: float = game.van_at["point"].distance_to(node)
		if game.traffic.light == "red":
			saw_red = true
			if not shot:
				shot = true
				await _shot("33_kirmizi_isik")
		if game.traffic.light != "green" and d < Settings.LIGHT_ZONE - 1.0 and not inside_red:
			inside_red = game.van_at["point"].x < node.x
		if game.van_at["point"].distance_to(node + Vector2(150.0, 0.0)) < 2.0:
			break
	_touch(target, false, 0)
	_check(saw_red, "ışık kırmızı yanmadı")
	_check(not inside_red, "araba kırmızı ışıkta kavşağa girdi")
	_check(game.van_at["point"].distance_to(node + Vector2(150.0, 0.0)) < 2.0, "araba ışıktan sonra geçmedi")


# 8. gün: araba yola çıkınca ördekler geçer, araba geçidin önünde bekler
func _duck_day() -> void:
	await _open_map(7, true)
	await _wait_state(game.State.MAP)
	var target: Vector2 = game.mail_map.to_global(Settings.ROAD_NODES[1])
	_touch(target, true, 0)
	var waited := false
	var shot := false
	for k in 400:
		await process_frame
		if game.traffic.ducks >= 0.0:
			if game.van_at["point"].distance_to(Settings.CROSSING) <= Settings.CROSSING_ZONE - 1.0:
				_check(false, "ördekler geçerken araba geçide girdi")
				break
			waited = true
			if not shot and game.traffic.ducks > 0.4:
				shot = true
				await _shot("34_ordekler")
		if game.van_at["point"].distance_to(Settings.ROAD_NODES[1]) < 2.0:
			break
	_touch(target, false, 0)
	_check(waited, "ördekler geçmedi")
	_check(game.van_at["point"].distance_to(Settings.ROAD_NODES[1]) < 2.0, "araba ördeklerden sonra geçmedi")
	# Dönüş: araba yukarıdaki yoldan kendiliğinden postaneye döner; ördekler geçerken geçide girmez
	game.van_at = game.net.nearest(Settings.ROAD_NODES[1] + Vector2(0.0, -170.0))
	game.van.position = game.van_at["point"]
	game.traffic.ducks = -1.0
	game.traffic._duck_cool = 0.0
	game._return_to_office()
	var returned_inside := false
	var duck_seen := false
	for k in 900:
		await process_frame
		if game.traffic.ducks >= 0.0:
			duck_seen = true
			if game.van_at["point"].distance_to(Settings.CROSSING) < Settings.CROSSING_ZONE - 1.0:
				returned_inside = true
		if game.state != game.State.RETURN:
			break
	_check(duck_seen, "dönüşte ördekler geçmedi")
	_check(not returned_inside, "dönüşte araba ördekler geçerken geçide girdi")
	_check(game.state == game.State.CELEBRATING or game.state == game.State.TRANSITION or game.state == game.State.OFFICE, "dönüşte araba postaneye varmadı")
	await _wait_state(game.State.OFFICE, 600)


# Gişede sürükle (raftaki şey parmağın HOLD_LIFT üstünde durur)
func _cdrag(from: Vector2, to: Vector2) -> void:
	_touch(from, true, 0)
	await _frames(3)
	for k in 12:
		_drag_event(from.lerp(to, (k + 1) / 12.0) + Vector2(0.0, Settings.HOLD_LIFT), 0)
		await process_frame
	await _frames(3)
	_touch(to + Vector2(0.0, Settings.HOLD_LIFT), false, 0)
	await _frames(12)


# Parmak evin önünde basılı tutulur; araba durana kadar beklenir. Durduğu ev (yolda mektup bekleyen bir evde de
# durabilir; durduğu evin mektubu olmalı)
func _drive_to(id: String) -> String:
	var stop: Vector2 = game.mail_map.to_global(Settings.house_stop(id))
	_touch(stop, true, 0)
	for k in 600:
		await process_frame
		if game.state == game.State.DELIVER:
			break
		if game.state == game.State.MAP and not game._driving:
			print("not: parmak bırakılmış sayıldı (pencere odağı?), yeniden basılıyor")
			_touch(stop, false, 0)
			_touch(stop, true, 0)
	_touch(stop, false, 0)
	await _frames(2)
	var at: String = game._stop_house if game.state == game.State.DELIVER else ""
	_check(at != "" and not game.bag.get(at, []).is_empty(), "araba %s yolunda mektup bekleyen bir evde durmadı (durum %d, araba %s, son durak %s, çanta %s, album %s)" % [id, game.state, game.van_at.get("point"), game._last_stop, game.bag, game.album.shown])
	return at


# Evin bütün mektupları posta kutusuna
func _deliver_all(id: String) -> void:
	for attempt in 10:
		if game.bag.get(id, []).is_empty():
			return
		await _wait_letter()
		if game.state != game.State.DELIVER:
			_check(false, "%s: mektup bekleniyordu" % id)
			return
		var before: int = game.delivered
		await _drag(game.letter.position, game.mail_map.mailbox_global(id))
		await _frames(40)
		if game.delivered != before + 1:
			print("not: %s mektubu teslim edilmedi (pencere odağı?), yeniden deneniyor" % id)
	_check(game.bag.get(id, []).is_empty(), "%s: mektuplar teslim edilmedi" % id)


func _back_to_menu() -> void:
	if not game.office.visible:
		await _double_back()
		await _wait_state(game.State.OFFICE)
		await _frames(20)
	await _double_back()
	for k in 300:
		await process_frame
		if current_scene and current_scene.scene_file_path == MENU_SCENE and not root.get_node("SahneGecis").gecis_suruyor:
			break
	_check(current_scene != null and current_scene.scene_file_path == MENU_SCENE, "postaneden geri ana menüye dönmedi")


func _double_back() -> void:
	var c: Vector2 = game.back_button.get_global_rect().get_center()
	_tap(c)
	await _frames(30)
	_tap(c)
	await _frames(5)


func _wait_letter() -> void:
	for k in 300:
		await process_frame
		if game.letter.visible and not game._letter_busy:
			return


func _wait_state(s: int, frames: int = 300) -> void:
	for k in frames:
		await process_frame
		if game.state == s:
			return
	_check(false, "beklenen duruma geçilmedi: %d (şu an %d)" % [s, game.state])


func _drag(from: Vector2, to: Vector2) -> void:
	_touch(from, true, 0)
	await _frames(3)
	for k in 12:
		_drag_event(from.lerp(to, (k + 1) / 12.0) + Vector2(0.0, Settings.LETTER_LIFT), 0)
		await process_frame
	await _frames(12)
	_touch(to + Vector2(0.0, Settings.LETTER_LIFT), false, 0)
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
