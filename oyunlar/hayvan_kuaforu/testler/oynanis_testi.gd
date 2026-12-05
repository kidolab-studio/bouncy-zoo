extends SceneTree
# Hayvan Kuaförü oynanış testi (pencereli). Proje kökünden:
#   godot --path . --fixed-fps 60 --resolution 1280x720 -s res://oyunlar/hayvan_kuaforu/testler/oynanis_testi.gd -- <klasör>
# Oyun henüz menüde olmadığı için menü açıldıktan sonra SahneGecis ile açılır. Denetler:
#   - ayarlar.gd problems() boş; ekran yatay; müşteri kapıdan gelir, koltuğa oturur, istek balonu açılır; randevu
#     randevu.gd kurallarına uygun; ilk açılışta ipucu eli görünür, her adımda bir hareket gösterir;
#   - koltuk aşağıda gelir; pedal dışına dokunmak işe yaramaz; PEDAL_TAPS basışta koltuk kalkar, müşteri onunla kalkar;
#   - boşluğa bırakılan alet rafa döner, saça etki etmez; ikinci parmak alet tutmaz;
#   - yıkama: şampuan yalnızca tozlu lekeleri köpürtür, duş köpüğü durular, havlu kurular; hizmet bitince balonda tik;
#   - düğüm: tarak düğümleri tek tek çözer (düğüm sayısı randevuyla aynı);
#   - kesim: saçta kesik çizgi çıkar; makas tutamları çizgiden keser (çizginin altını kesmez: her tutamın ucu
#     çizgide), kesilen parçalar düşer; kesim bitince çizgi kalkar;
#   - süsleme: ayna aksesuar konmadan çalışmaz; başın dışına bırakılan aksesuar rafa döner; başa konan yapışır, ayna
#     parlar; aynaya dokununca müşteri sevinir, önlüğü çıkar, gider, koltuk iner, sıradaki müşteri gelir;
#   - seçimli hizmetler (boya, toka, tırnak): rafta doğrusu ve çeldiriciler; yanlış seçim saça / patiye değince geri
#     çevrilir (alet rafa döner, hiçbir şey değişmez); boya tutamları boyar, saç istenen renk olur, boya köpüğü duş ve
#     havluyla gider; toka tepeye takılır; patide istenen sayıda tırnak çıkar, hepsi istenen renge boyanır;
#   - fön: duş tutamları ıslatır, fön kurutur ve kabartır; bukle: işaretler randevudaki desende, işaretsiz tutama tutulan
#     maşa geri çevrilir (tutam kıvrılmaz), işaretli tutamlar maşayla kıvrılır, bukle bitince işaretler kalkar;
#   - tek hizmetli ziyaretler (yalnızca düğüm, yalnızca kesim) de baştan sona oynanır;
#   - günler: her gün 3 müşteri; üçüncü müşteri gidince gün yıldızı dolar, gün kaydedilir, sıradaki gün başlar (F9
#     kısayoluyla günler hızla geçilir); günün randevuları tablodaki hizmet, seçenek ve desenlerle gelir;
#   - son gün bitince final ekranı (OyunBitti) açılır, oyun tamamlandı sayılır; "sonsuz" rastgele hizmetlerle sonsuz
#     kuaförü başlatır (kayıt değişmez), bir sonsuz ziyaret oynanır;
#   - aynadan sonra müşterinin portresi fotoğraf duvarına asılır (saçının to_dict'i), saçının son rengindeki çıkartması
#     albüme girer; albüm düğmeyle açılır, çıkartma dolu, kaydırınca sayfa çevrilir, çıkartma dokununca sallanır, ipucu
#     eli gösterilmez, çift dokunuşlu geri albümü kapatır (oyunda kalır); 1. gün sonunda albüm ve duvar kayıtta;
#   - çift dokunuşlu geri: ana menü.
# <klasör> içine ekran görüntüleri kaydeder. Kullanıcının kayıtları yedeklenip geri yazılır.

const Settings := preload("res://oyunlar/hayvan_kuaforu/ayarlar.gd")
const Order := preload("res://oyunlar/hayvan_kuaforu/randevu.gd")
const GAME_SCENE := "res://oyunlar/hayvan_kuaforu/hayvan_kuaforu.tscn"
const MENU_SCENE := "res://ana_menu/ana_menu.tscn"
const SAVES := ["user://hayvan_kuaforu.cfg", "user://hayvan_kuaforu.cfg.bak", "user://ipucu_eli.cfg"]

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
	DirAccess.make_dir_recursive_absolute(out)
	_bitmisti = OyunBitti.tamamlandi_mi("hayvan_kuaforu")
	OyunBitti.sifirla("hayvan_kuaforu")
	for path in SAVES:
		if FileAccess.file_exists(path):
			_backups[path] = FileAccess.get_file_as_bytes(path)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(Settings.problems().is_empty(), "ayarlar: %s" % ", ".join(Settings.problems()))
	_check_orders()
	await _open()
	if game != null:
		_check(root.content_scale_size == Vector2i(1280, 720), "ekran yatay değil: %s" % root.content_scale_size)
		game._next_customer(["yikama", "dugum", "kesim"])
		await _wait_hint("01_ipucu")
		await _play_visit("1", true)
		await _album_test()
		game._next_customer(["dugum"])
		await _play_visit("2", false)
		game._next_customer(["kesim"])
		await _play_visit("3", false)
		game._next_customer(["boya", "toka", "tirnak"])
		await _play_visit("4", false)
		game._next_customer(["kesim", "fon", "bukle"])
		await _play_visit("5", false)
		_check(game.day == 1 and game.stars.is_done(0) and _saved_day() == 1, "üç müşteriden sonra 1. gün bitmedi / kaydedilmedi")
		_check_collection(5)
		for i in range(1, Settings.DAYS.size() - 1):
			await _skip_day(i)
		await _finale_and_endless()
		await _back_to_menu()
	_finish()


func _finish() -> void:
	if _bitmisti:
		OyunBitti.tamamla("hayvan_kuaforu")
	else:
		OyunBitti.sifirla("hayvan_kuaforu")
	for path in SAVES:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		if _backups.has(path):
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_buffer(_backups[path])
			file.close()
	print("hayvan_kuaforu oynanis_testi: " + ("TAMAM" if _fails == 0 else "%d hata" % _fails))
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
	if current_scene and current_scene.has_method("_next_customer"):
		game = current_scene
	else:
		_check(false, "oyun script'i yüklenemedi")


# Günün tablosundaki ve sonsuz kuaförün randevuları kurallara uygun
func _check_orders() -> void:
	for d in Settings.DAYS.size():
		var info: Dictionary = Settings.DAYS[d]
		for i in Settings.DAY_CUSTOMERS:
			var order := Order.make(Settings.ANIMALS.pick_random(), Order.visit(info, i), info)
			for problem in Order.problems(order):
				_check(false, "%d. gün randevusu: %s" % [d + 1, problem])
			_check(order["choices"] == info["choices"] and order["services"] == info["visits"][i], "%d. gün randevusu tabloya uymuyor" % (d + 1))
			if "bukle" in order["services"]:
				_check(order["pattern"] in info["patterns"], "%d. gün: desen tabloda yok" % (d + 1))
	for k in 200:
		var info := Settings.day_info(0, true)
		var order := Order.make(Settings.ANIMALS.pick_random(), Order.visit(info, 0), info)
		for problem in Order.problems(order):
			_check(false, "sonsuz randevu: %s" % problem)
		var n: int = order["services"].size()
		_check(n >= Settings.ENDLESS_SERVICES.x and n <= Settings.ENDLESS_SERVICES.y, "sonsuzda hizmet sayısı geçersiz")
	_check_random_orders()


# Rastgele randevular kurallara uygun; adımlar koltukla başlar, süslemeyle biter
func _check_random_orders() -> void:
	for k in 300:
		var services := Order.random_services()
		var order := Order.make(Settings.ANIMALS.pick_random(), services)
		for problem in Order.problems(order):
			_check(false, "randevu: %s (%s)" % [problem, order])
		var steps := Order.steps(order)
		_check(steps[0]["target"] == "chair" and steps[steps.size() - 1]["target"] == "style", "adımlar koltukla başlayıp süslemeyle bitmiyor")


# Bir ziyaret baştan sona: koltuk, hizmetler, süsleme, ayna; sıradaki müşteri gelir
func _play_visit(prefix: String, full: bool) -> void:
	await _wait_playing()
	var order: Dictionary = game.order
	_check(game.bubble.shown, "istek balonu açılmadı")
	_check(game.customer.hair.strands.size() == int(order["count"]), "tutam sayısı randevuyla uyuşmuyor")
	await _shot(prefix + "_01_geldi")
	await _pedal(prefix, full)
	for k in game.steps.size():
		await _wait_playing()
		var s: Dictionary = game._current()
		if s["target"] == "style":
			break
		_check_hint(String(s["target"]))
		if full and k == 0:
			await _empty_drop()
			await _second_finger()
		match String(s["target"]):
			"dirt", "foam", "wet":
				await _work(s["tool"], prefix + "_" + String(s["target"]), 0.06)
			"knots":
				_check(game.customer.hair.strands.filter(func(t: Dictionary) -> bool: return float(t["knot"]) > 0.0).size() == order["knots"].size(), "düğüm sayısı randevuyla uyuşmuyor")
				await _work("tarak", prefix + "_dugum", 0.06)
			"dye", "clip", "nails":
				await _choice(s, order, prefix)
			"soak":
				await _work("dus", prefix + "_islat", 0.06)
			"dry":
				await _work("fon", prefix + "_fon", 0.06)
				_check(game.customer.hair.strands.all(func(t: Dictionary) -> bool: return float(t["fluff"]) >= 1.0 and float(t["damp"]) <= 0.0), "fön bitince saç kurumadı / kabarmadı")
			"curls":
				await _curls(order, prefix)
			"cut":
				await _frames(20)
				_check(game.customer.hair.guide > 0.0, "kesimde kesik çizgi çıkmadı")
				await _work("makas", prefix + "_kesim", 0.08)
				_check_cut(order)
		var service: String = s.get("service", "")
		await _frames(10)
		if service != "" and game._current().get("service", "") != service:
			_check(game.bubble.done == order["services"].find(service) + 1, "%s bitince balonda tik yok" % service)
	await _decorate(prefix, full)
	await _mirror(prefix)


# Koltuk aşağıda gelir; pedalın dışına dokunmak işe yaramaz; PEDAL_TAPS basışta kalkar (müşteri de)
func _pedal(prefix: String, full: bool) -> void:
	_check(game._current()["target"] == "chair" and game.chair.active, "ilk adım koltuk değil / pedal parlamıyor")
	_check(is_zero_approx(game.chair.lift), "koltuk aşağıda gelmedi")
	_check_hint("koltuk")
	var low: float = game.customer.global_position.y
	if full:
		_tap(game.chair.pedal_global() + Vector2(-300, -200))
		await _frames(10)
		_check(game._pedal == 0, "pedalın dışına dokunmak koltuğu kaldırdı")
	for k in Settings.PEDAL_TAPS:
		_tap(game.chair.pedal_global())
		await _frames(18)
	await _frames(20)
	_check(game.chair.lift > 0.99 and game.step == 1, "koltuk kalkmadı")
	_check(game.customer.global_position.y < low - 20.0, "müşteri koltukla kalkmadı")
	await _shot(prefix + "_02_koltuk")


# Aleti tutar, ucunu sırası gelen yerin çevresinde gezdirir (her karede yeniden hedef bulunur); adım bitince bırakır
func _work(id: String, shot: String, wiggle: float) -> void:
	await _wait_playing()
	var start: int = game.step
	var target: Vector2 = game._target_global(game._current())
	_check(target != Vector2.INF, "%s: hedef yok" % id)
	await _grab_to(id, target)
	var lift := Vector2(0, game.tool.lift)
	var r: float = game.customer_size * wiggle
	var last := target + lift
	for k in 1500:
		if game.step != start or not game.tool.active:
			break
		var t: Vector2 = game._target_global(game._current())
		if t != Vector2.INF:
			target = t
		last = target + Vector2(sin(k * 0.5) * r, cos(k * 0.31) * r * 0.5) + lift
		_drag_event(last, 0)
		await _frames(1)
		if k == (6 if id == "makas" or id.begins_with("oje_") else 40) and shot != "":
			await _shot(shot)
	_touch(last, false, 0)
	await _frames(10)
	_check(game.step != start, "%s adımı bitmedi" % id)


# Bukle: işaretler desende; işaretsiz tutama tutulan maşa geri çevrilir; işaretli tutamlar kıvrılır
func _curls(order: Dictionary, prefix: String) -> void:
	await _frames(20)
	var hair = game.customer.hair
	_check(hair.curl_marks == order["curls"], "bukle işaretleri randevuyla uyuşmuyor")
	var straight := -1
	for i in hair.strands.size():
		if not i in order["curls"]:
			straight = i
			break
	var at: Vector2 = game.customer.from_hair(hair.curl_position(straight))
	await _grab_to("masa", at)
	await _frames(40)
	_check(not game.tool.active and float(hair.strands[straight]["curl_to"]) == 0.0, "işaretsiz tutama tutulan maşa geri çevrilmedi")
	_touch(at + Vector2(0, game.tool.lift), false, 0)
	await _frames(30)
	await _work("masa", prefix + "_bukle", 0.0)
	await _frames(60)
	for i in hair.strands.size():
		_check((float(hair.strands[i]["curl"]) > 0.99) == (i in order["curls"]), "tutam %d bukle durumu yanlış" % i)
	_check(hair.curl_marks.is_empty(), "bukle bitince işaretler kalkmadı")


# Seçim adımı: rafta doğrusu ve çeldiriciler; önce yanlışı dener (geri çevrilir), sonra doğrusuyla bitirir
func _choice(s: Dictionary, order: Dictionary, prefix: String) -> void:
	await _frames(20)
	var right: String = Order.choice_tool(s, order)
	var items: Array = game.tray.items
	_check(items.size() == int(order["choices"]) and right in items, "%s: raftaki seçenekler yanlış: %s" % [s["target"], items])
	_check(not game.tray.glow, "seçim adımında raf parlıyor")
	var hair = game.customer.hair
	var target: Vector2 = game._target_global(s)
	var wrong: String = items.filter(func(i: String) -> bool: return i != right)[0]
	var before: String = str(hair.strands) + hair.clip
	if s["target"] == "nails":
		_check(game.customer.nail_count() == int(order["nails"]), "tırnak sayısı randevuyla uyuşmuyor")
	await _grab_to(wrong, target)
	for k in 30:
		if not game.tool.active:
			break
		_drag_event(target + Vector2(sin(k * 0.6) * 20.0, game.tool.lift), 0)
		await _frames(1)
	_touch(target + Vector2(0, game.tool.lift), false, 0)
	await _frames(30)
	_check(not game.tool.active and str(hair.strands) + hair.clip == before, "%s: yanlış seçim geri çevrilmedi" % s["target"])
	if s["target"] == "nails":
		_check(game.customer.first_unpainted() == 0, "yanlış oje tırnağı boyadı")
	await _wait_playing()
	match String(s["target"]):
		"dye":
			await _work(right, prefix + "_boya", 0.06)
			_check(hair.color == order["dye"] and hair.spots.size() == 3, "boya bitince saç istenen renk olmadı / köpük kalmadı")
		"clip":
			await _place(right, target)
			_check(hair.clip == order["clip"], "toka takılmadı")
		"nails":
			await _shot(prefix + "_tirnak_once")
			await _work(right, prefix + "_tirnak", 0.01)
			_check(game.customer.first_unpainted() == -1, "tırnaklar boyanmadı")


# Kesimden sonra her tutamın ucu kesik çizgide (çizginin altı kesilmez)
func _check_cut(order: Dictionary) -> void:
	var hair = game.customer.hair
	var guide: float = float(Settings.LENGTHS[order["length"]]) * float(hair.radius)
	for i in hair.strands.size():
		var pts: PackedVector2Array = hair.points(i)
		var reach: float = pts[pts.size() - 1].distance_to(hair.center)
		_check(absf(reach - guide) < 8.0, "tutam %d çizgide kesilmedi (uç %.0f, çizgi %.0f)" % [i, reach, guide])
	_check(is_zero_approx(hair.guide), "kesim bitince kesik çizgi kalkmadı")


# Süsleme: ayna aksesuarsız çalışmaz; başın dışına bırakılan aksesuar rafa döner; başa konanlar yapışır, ayna parlar
func _decorate(prefix: String, full: bool) -> void:
	await _wait_playing()
	_check(game._current()["target"] == "style", "süsleme adımı gelmedi")
	_check_hint("süsleme")
	_check(game.mirror.shown and not game.mirror.active, "ayna süslemede görünmedi ya da erken parladı")
	_tap(game.mirror.global_position)
	await _frames(20)
	_check(game.state == game.State.PLAYING, "ayna aksesuar konmadan çalıştı")
	if full:
		await _place("aksesuar_tac", Vector2(game.customer.head_global().x, game.plan["floor_y"] - 20.0))
		_check(game.customer.hair.accessories.is_empty() and not game.tool.active, "başın dışına bırakılan aksesuar yapıştı / rafa dönmedi")
	var head: Vector2 = game.customer.head_global()
	var k: float = game.customer.hair_scale()
	await _place("aksesuar_fiyonk", head + Vector2(-50, -60) * k)
	await _place("aksesuar_gozluk", head + Vector2(0, -8) * k)
	if full:
		await _place("aksesuar_tac", head + Vector2(10, -95) * k)
	_check(game.customer.hair.accessories.size() == (3 if full else 2) and game.mirror.active, "aksesuarlar yapışmadı / ayna parlamadı")
	await _frames(20)
	await _shot(prefix + "_08_susleme")


# Ayna: müşteri sevinir, gider; koltuk iner; sıradaki müşteri gelir
func _mirror(prefix: String) -> void:
	var served: int = game.served
	var look: Dictionary = game.customer.hair.to_dict()
	var key := "%s_%s" % [look["animal"], look["color"]]
	_tap(game.mirror.global_position)
	await _frames(40)
	_check(game.state == game.State.CELEBRATING, "aynaya dokununca kutlama başlamadı")
	await _shot(prefix + "_09_ayna")
	await _frames(int((Settings.CELEBRATION_TIME + 0.6) * 60.0))
	await _shot(prefix + "_10_gidiyor")
	for i in 400:
		if game.served == served + 1:
			break
		await process_frame
	_check(game.served == served + 1, "müşteri gitmedi")
	_check(game.album.stickers.has(key), "çıkartma albüme girmedi: %s" % key)
	_check(not game.wall.items.is_empty() and game.wall.items[0] == look, "portre duvara asılmadı / saçı farklı")
	await _wait_playing()
	_check(is_zero_approx(game.chair.lift) and game._current()["target"] == "chair", "sıradaki müşteri gelmedi / koltuk inmedi")


# Albüm ve duvar kayıtta (repaired: şu ana kadar gelen müşteri)
func _check_collection(served: int) -> void:
	var config := ConfigFile.new()
	config.load("user://hayvan_kuaforu.cfg")
	var saved: int = config.get_section_keys("album").size() if config.has_section("album") else 0
	_check(saved > 0 and saved == game.album.stickers.size(), "albüm kaydı tutmuyor (%d / %d)" % [saved, game.album.stickers.size()])
	var items: Array = config.get_value("duvar", "portreler", [])
	var expected := mini(served, Settings.WALL_SLOTS)
	_check(game.wall.items.size() == expected and items.size() == expected, "duvarda %d portre bekleniyordu (%d, kayıtta %d)" % [expected, game.wall.items.size(), items.size()])


# Albüm: düğmeyle açılır, ilk müşterinin çıkartması dolu, kaydırınca sayfa çevrilir, çıkartmaya dokunulunca sallanır,
# ipucu eli gösterilmez, geri düğmesi albümü kapatır
func _album_test() -> void:
	await _wait_playing()
	_check(game.album.show_button and game.album.has_new, "albüm düğmesinde yeni çıkartma işareti yok")
	_check(game.wall.items.size() == 1, "portre duvara asılmadı")
	var first: Dictionary = game.wall.items[0]
	await _shot("1_11_duvar")
	_tap(game.album.button_center)
	await _frames(30)
	_check(game.album.shown and not game.album.has_new, "albüm açılmadı")
	_check(game._ipucu().is_empty(), "albüm açıkken ipucu eli gösteriliyor")
	var page: int = Settings.COLOR_ORDER.find(first["color"])
	game.album.page = page
	game.album.open()
	await _frames(20)
	var index: int = Settings.ANIMALS.find(first["animal"])
	_check(index != -1 and game.album.slot(index).filled, "ilk müşterinin çıkartması albümde dolu değil")
	await _shot("1_12_album")
	# Kaydırma sayfayı çevirir (son sayfada geri, değilse ileri)
	var direction := -1 if page < Settings.COLOR_ORDER.size() - 1 else 1
	var center := Vector2(640, 360)
	_touch(center, true, 0)
	for k in 8:
		_drag_event(center + Vector2(direction * 25.0 * (k + 1), 0), 0)
		await process_frame
	_touch(center + Vector2(direction * 200.0, 0), false, 0)
	await _frames(20)
	_check(game.album.page == page - direction, "albüm sayfası kaydırmayla çevrilmedi")
	await _shot("1_13_album_sayfa")
	game.album.turn(direction)
	await _frames(20)
	_tap(game.album.slot_point(index))
	await _frames(5)
	_check(game.album.slot(index)._wiggle > 0.0, "çıkartma dokununca sallanmadı")
	await _frames(30)
	var button: Control = game.back_button
	var at := button.global_position + button.size / 2.0
	_tap(at)
	await _frames(25)
	_tap(at)
	await _frames(30)
	_check(not game.album.shown and current_scene == game, "geri düğmesi albümü kapatmadı")


# Günün kalanı F9 kısayoluyla biter; sonraki gün başlar ve kaydedilir
func _skip_day(index: int) -> void:
	await _wait_playing()
	_check(game.day == index, "%d. gün bekleniyordu: %d" % [index + 1, game.day + 1])
	game._dev_finish_day()
	await _wait_day(index + 1)
	_check(game.stars.is_done(index) and _saved_day() == index + 1, "%d. gün sayılmadı / kaydedilmedi" % (index + 1))
	var info: Dictionary = Settings.DAYS[index + 1]
	_check(game.order["services"] == info["visits"][0] and game.order["choices"] == info["choices"], "%d. günün ilk randevusu tabloya uymuyor" % (index + 2))


func _wait_day(index: int) -> void:
	for k in 900:
		if game.day == index and game.state == game.State.PLAYING:
			return
		await process_frame
	_check(false, "%d. gün başlamadı" % (index + 1))


func _saved_day() -> int:
	var config := ConfigFile.new()
	if config.load("user://hayvan_kuaforu.cfg") != OK:
		return -1
	return int(config.get_value("ilerleme", "gun", -1))


# Son gün bitince final ekranı; "sonsuz" sonsuz kuaförü başlatır (kayıt değişmez), bir sonsuz ziyaret oynanır
func _finale_and_endless() -> void:
	await _wait_playing()
	_check(game.day == Settings.DAYS.size() - 1, "son gün gelmedi")
	await _shot("20_son_gun")
	game._dev_finish_day()
	for k in 900:
		await process_frame
		if OyunBitti.acik:
			break
	_check(OyunBitti.acik, "son günden sonra final ekranı açılmadı")
	_check(OyunBitti.tamamlandi_mi("hayvan_kuaforu"), "oyun tamamlandı sayılmadı")
	await _frames(240)
	await _shot("21_final")
	var screen: OyunBitti = null
	for child in root.get_children():
		if child is OyunBitti:
			screen = child
	_check(screen != null, "final ekranı düğümü bulunamadı")
	if screen == null:
		return
	var saved := _saved_day()
	screen._eylem("sonsuz")
	await _wait_playing()
	_check(game.endless and game.served == 0, "sonsuz kuaför başlamadı")
	var n: int = game.order["services"].size()
	_check(n >= Settings.ENDLESS_SERVICES.x and n <= Settings.ENDLESS_SERVICES.y, "sonsuzda hizmet sayısı geçersiz")
	await _play_visit("22_sonsuz", false)
	_check(_saved_day() == saved, "sonsuz kuaför kaydı değiştirdi")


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
	await _frames(40)
	await _shot(shot)


func _check_hint(name: String) -> void:
	_check(not game._ipucu().is_empty(), "%s: ipucu eli hareket göstermiyor" % name)


func _slot_of(id: String) -> Vector2:
	var i: int = game.tray.items.find(id)
	_check(i != -1, "rafta yok: %s" % id)
	return game.tray.slot_position(maxi(i, 0))


# Aleti tutar ve ucunu hedefe götürür (parmak ucun lift kadar altında)
func _grab_to(id: String, target: Vector2) -> void:
	var from := _slot_of(id)
	_touch(from, true, 0)
	await _frames(3)
	var finger := target + Vector2(0, game.tool.lift)
	for k in 12:
		_drag_event(from.lerp(finger, (k + 1) / 12.0), 0)
		await _frames(1)
	await _frames(12)


# Aksesuarı hedefe götürüp bırakır
func _place(id: String, target: Vector2) -> void:
	await _wait_playing()
	await _grab_to(id, target)
	_touch(target + Vector2(0, game.tool.lift), false, 0)
	await _frames(25)


# Boşluğa bırakılan alet rafa döner, saç değişmez
func _empty_drop() -> void:
	var from := _slot_of(game.tray.items[0])
	var empty := Vector2(game.plan["chair_x"], game.plan["floor_y"] - 10.0)
	var before := str(game.customer.hair.spots) + str(game.customer.hair.strands)
	_touch(from, true, 0)
	await _frames(3)
	_check(game.tool.active, "raftaki alet tutulamadı")
	for k in 10:
		_drag_event(from.lerp(empty, (k + 1) / 10.0), 0)
		await _frames(1)
	await _frames(30)
	_touch(empty, false, 0)
	await _frames(30)
	_check(not game.tool.active and game.step == 1, "boşluğa bırakılan alet rafa dönmedi")
	_check(str(game.customer.hair.spots) + str(game.customer.hair.strands) == before, "boşlukta gezen alet saça etki etti")


# Alet bir parmaktayken ikinci parmak onu almaz; bırakınca alet rafa döner
func _second_finger() -> void:
	var from := _slot_of(game.tray.items[0])
	var empty := Vector2(game.plan["chair_x"], game.plan["floor_y"] - 10.0)
	_touch(from, true, 0)
	await _frames(3)
	_drag_event(empty, 0)
	await _frames(10)
	_touch(from, true, 1)
	_drag_event(from + Vector2(-200, 0), 1)
	await _frames(10)
	_check(game._finger == 0, "ikinci parmak aleti aldı")
	_touch(from, false, 1)
	await _frames(5)
	_check(game.tool.active, "ikinci parmak kalkınca alet bırakıldı")
	_touch(empty, false, 0)
	await _frames(30)
	_check(not game.tool.active, "alet rafa dönmedi")


func _back_to_menu() -> void:
	await _wait_playing()
	var button: Control = game.back_button
	var center := button.global_position + button.size / 2.0
	_tap(center)
	await _frames(25)
	_tap(center)
	for k in 200:
		await process_frame
		if current_scene and current_scene.scene_file_path == MENU_SCENE and not root.get_node("SahneGecis").gecis_suruyor:
			break
	_check(current_scene != null and current_scene.scene_file_path == MENU_SCENE, "geri düğmesi ana menüye dönmedi")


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
