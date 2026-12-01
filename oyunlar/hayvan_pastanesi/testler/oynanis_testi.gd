extends SceneTree
# Hayvan Pastanesi oynanış testi (pencereli). Proje kökünden:
#   godot --path . --fixed-fps 60 --resolution 1280x720 -s res://oyunlar/hayvan_pastanesi/testler/oynanis_testi.gd -- <klasör>
# Oyun henüz menüde olmadığı için menü açıldıktan sonra SahneGecis ile açılır. Denetler:
#   - ayarlar.gd problems() boş; ekran yatay; kayıt yokken 1. gün açılır; müşteri gelir, sipariş balonu açılır;
#     siparişler siparis.gd kurallarına ve günün tanımına uygun, bir günde aynı hayvan iki kez gelmez;
#   - 1. gün (kolay): kurabiye hamuru hazır gelir; oklava, kalıp (önce yanlış şekil), fırın (boşluğa bırakılan ürün
#     tahtaya döner), sır (önce yanlış renk), süsleme (şeker + serpme; zil süs konmadan çalışmaz), servis; müşteri
#     noktası dolar, sıradaki müşteri gelir; F9 (geliştirici kısayolu) günü bitirir, 2. gün kaydedilir;
#   - 3. gün baştan sona: cupcake (kepçe, fırın, önce yanlış krema rengi), pasta (önce yanlış kat sayısı ve renk;
#     siparişteki kadar mum), tam kurabiye (un, karıştır, ...); üç müşteri bitince gün biter, 4. gün kaydedilir;
#   - 5. gün: meyveli tart (krema dök, önce yanlış meyve, deseni tamamla, reçel), pasta, pankek (karıştır; pişmeden
#     spatula tutulmaz; her pankek kepçeyle dökülüp spatulayla çevrilir, siparişteki kadar; bal); 6. gün: halka tatlı
#     (halka kalıbı, fırın, önce yanlış sır kasesi, batırma, serpme adımı);
#   - servis edilen her ürün vitrine konur, her müşteri albüme çıkartma verir (ikisi de kaydedilir); albüm düğmeyle
#     açılır, kaydırma ve okla sayfa çevrilir, çıkartmaya dokunulur, albüm açıkken oyun dokunuş almaz, çift
#     dokunuşlu geri albümü kapatır (oyunda kalınır);
#   - ipucu eli: ilk açılışta görünür; her adımın başında (fırın, süsleme, pankeğin iki aşaması dahil) bir hareket
#     gösterir;
#   - boşluğa bırakılan alet rafa döner; ikinci parmak alet tutmaz;
#   - son gün F9 ile bitince final ekranı (OyunBitti) açılır, oyun tamamlandı sayılır; "sonsuz" sonsuz pastaneyi
#     başlatır (rastgele ürünler; kayıt değişmez), F9 ile yeni sonsuz gün gelir;
#   - çift dokunuşlu geri: ana menü.
# <klasör> içine ekran görüntüleri kaydeder. Kullanıcının kayıtları yedeklenip geri yazılır.

const Settings := preload("res://oyunlar/hayvan_pastanesi/ayarlar.gd")
const Order := preload("res://oyunlar/hayvan_pastanesi/siparis.gd")
const GAME_SCENE := "res://oyunlar/hayvan_pastanesi/hayvan_pastanesi.tscn"
const MENU_SCENE := "res://ana_menu/ana_menu.tscn"
const SAVE := "user://hayvan_pastanesi.cfg"
const SAVES := ["user://hayvan_pastanesi.cfg", "user://hayvan_pastanesi.cfg.bak", "user://ipucu_eli.cfg"]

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
	_bitmisti = OyunBitti.tamamlandi_mi("hayvan_pastanesi")
	OyunBitti.sifirla("hayvan_pastanesi")
	for path in SAVES:
		if FileAccess.file_exists(path):
			_backups[path] = FileAccess.get_file_as_bytes(path)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(Settings.problems().is_empty(), "ayarlar: %s" % ", ".join(Settings.problems()))
	await _open()
	if game != null:
		_check(root.content_scale_size == Vector2i(1280, 720), "ekran yatay değil: %s" % root.content_scale_size)
		await _first_day()
		await _full_day()
		await _new_products()
		await _finale_and_endless()
		await _back_to_menu()
	_finish()


func _finish() -> void:
	if _bitmisti:
		OyunBitti.tamamla("hayvan_pastanesi")
	else:
		OyunBitti.sifirla("hayvan_pastanesi")
	for path in SAVES:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		if _backups.has(path):
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_buffer(_backups[path])
			file.close()
	print("hayvan_pastanesi oynanis_testi: " + ("TAMAM" if _fails == 0 else "%d hata" % _fails))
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


func _saved_day() -> int:
	var config := ConfigFile.new()
	config.load(SAVE)
	return int(config.get_value("ilerleme", "gun", -1))


# Müşterinin siparişi günün tanımına uygun
func _check_order() -> void:
	var order: Dictionary = game.order
	_check(Order.problems(order).is_empty(), "sipariş: %s" % ", ".join(Order.problems(order)))
	if not game.endless:
		var expected: String = Settings.DAYS[game.day]["products"][game.served]
		_check(order["product"] == expected, "%d. gün %d. müşteri: %s bekleniyordu, %s" % [game.day + 1, game.served + 1, expected, order["product"]])
	_check(int(order["candles"]) <= int(game.day_info["candles"]), "mum sayısı günün en çoğunu geçti")
	_check(game.today_animals.count(order["animal"]) == 1, "bugün aynı hayvan iki kez geldi")


# --- 1. gün (kolay) ---

func _first_day() -> void:
	await _wait_playing()
	_check(game.day == 0 and not game.endless and game.served == 0, "kayıt yokken 1. gün açılmadı")
	_check(_saved_day() == 0, "1. gün kaydedilmedi")
	_check(game.customer != null and game.bubble.shown, "müşteri ya da sipariş balonu yok")
	_check_order()
	_check(game.order["easy"] and game.product.stage == game.product.Stage.DOUGH and game.steps.size() == 5, "1. günde kurabiye hamuru hazır gelmedi")
	await _frames(40)
	await _shot("00_musteri")
	await _wait_hint("01_ipucu")
	await _empty_drop()
	await _second_finger()
	await _cookie_from_dough(0, "0")
	await _serve("09_yiyor", "10_mutlu")
	_check(game.day == 0 and game.served == 1 and game.stars.served == 1, "1. müşteriden sonra müşteri noktası dolmadı")
	_check_order()
	await _shot("11_ikinci_musteri")
	await _album()
	# Geliştirici kısayolu: günün kalanı geçilir
	game._dev_finish_day()
	await _wait_day(1)
	_check(_saved_day() == 1, "2. gün kaydedilmedi")


# Hamurdan itibaren kurabiye: oklava, kalıp, fırın, sır, süs (first: oklava adımının sırası)
func _cookie_from_dough(first: int, shot: String) -> void:
	var u: float = game.product.unit()
	await _do_step(first, func() -> void: await _zigzag(game.product.global_position, u * 0.6, shot + "3_oklava"), "oklava")
	# Kalıp: önce yanlış şekil
	var shape_tool: String = Order.choice_tool(game.steps[first + 1], game.order)
	await _wrong_choice(shape_tool, "kalıp")
	await _do_step(first + 1, func() -> void: await _place(shape_tool, game.product.global_position, shot + "4_kalip"), "kalıp")
	_check(game.product.stage == game.product.Stage.CUT and game.product.shape == game.order["shape"], "kurabiye kesilmedi")
	# Fırın: önce boşluğa bırakılır (tahtaya döner), sonra fırına
	await _wait_playing()
	_check_hint("kurabiye fırını")
	await _shot(shot + "5_firin_adimi")
	var home: Vector2 = game.product.position
	await _drag(game.product.global_position, game.product.global_position + Vector2(-u * 1.6, -u * 0.4))
	await _frames(30)
	_check(game.step == first + 2 and game.product.position.distance_to(home) < 2.0, "boşluğa bırakılan ürün tahtaya dönmedi")
	await _drag(game.product.global_position, game.oven.window_center())
	_check(game.state == game.State.BAKING, "ürün fırına girmedi")
	await _frames(70)
	await _shot(shot + "6_firinda")
	await _wait_playing()
	_check(game.step == first + 3 and game.product.bake >= 1.0, "kurabiye pişmedi")
	# Sır: önce yanlış renk
	var color_tool: String = Order.choice_tool(game.steps[first + 3], game.order)
	await _wrong_choice(color_tool, "sır")
	await _do_step(first + 3, func() -> void: await _zigzag(game.product.global_position, u * 0.5, shot + "7_sir", color_tool), "sır")
	# Süsleme: zil süs konmadan çalışmaz; şeker ve serpme
	await _wait_playing()
	_check_hint("süsleme")
	_check(game.bell.shown and not game.bell.active, "zil süslemede görünmedi ya da erken parladı")
	_tap(game.bell.global_position)
	await _frames(20)
	_check(game.state == game.State.PLAYING, "zil süs konmadan çalıştı")
	for k in 3:
		var id: String = ["seker_yildiz", "cilek", "seker_kalp"][k]
		var at: Vector2 = game.product.global_position + Vector2(cos(k * 2.1), sin(k * 2.1)) * u * 0.4
		await _place(id, at, "")
	_check(game.product.decorations.size() == 3 and game.bell.active, "süsler konmadı / zil parlamadı")
	await _shake_sprinkles()
	_check(game.product.sprinkles.size() > 5, "serpme şeker düşmedi")
	await _frames(20)
	await _shot(shot + "8_susleme")


# --- 3. gün: cupcake, pasta, tam kurabiye ---

func _full_day() -> void:
	game._start_day(2, false)
	await _wait_playing()
	_check(game.day == 2 and _saved_day() == 2, "3. gün açılmadı / kaydedilmedi")
	_check_order()
	await _cupcake(false)
	_check_order()
	await _cake(false)
	_check_order()
	_check(not game.order["easy"] and game.product.stage == game.product.Stage.BOWL and game.product.fill == 0.0, "3. günde kurabiye boş kaseyle başlamadı")
	var u: float = game.product.unit()
	await _do_step(0, func() -> void: await _hold_at(game.product.bowl_mouth_global() + Vector2(0, -u * 0.5), "1_un"), "un")
	_check(game.product.fill >= 1.0, "kase dolmadı")
	await _do_step(1, func() -> void: await _circles(game.product.bowl_mouth_global(), Vector2(u * 0.6, u * 0.25), "2_karistir"), "karıştır")
	_check(game.product.stage == game.product.Stage.DOUGH, "hamur tahtaya çıkmadı")
	await _cookie_from_dough(2, "1")
	await _serve_or_end(true, "24_gun_sonu")
	_check(game.day == 3 and game.served == 0 and _saved_day() == 3, "3. gün bitince 4. gün gelmedi / kaydedilmedi")
	_check(game.stars.is_done(2), "3. günün yıldızı dolmadı")
	await _shot("40_yeni_gun")
	_check_collection(4)


# --- 5. ve 6. gün: tart, pankek, halka tatlı ---

func _new_products() -> void:
	game._start_day(4, false)
	await _wait_playing()
	_check_order()
	await _tart()
	_check_order()
	await _cake(false)
	_check_order()
	await _pancake(true)
	_check(game.day == 5 and game.served == 0, "5. gün bitince 6. gün gelmedi")
	_check_order()
	await _donut()
	_check_collection(7)
	game._dev_finish_day()
	await _wait_day(6)


func _tart() -> void:
	await _wait_playing()
	_check(game.order["product"] == "tart" and game.product.stage == game.product.Stage.TART and game.product.tart_fill == 0.0, "boş tart kabuğu gelmedi")
	var u: float = game.product.unit()
	await _frames(20)
	await _shot("50_tart")
	await _do_step(0, func() -> void: await _hold_at(game.product.tart_center_global() + Vector2(0, -u * 0.5), "51_tart_krema"), "tart kreması")
	_check(game.product.tart_fill >= 1.0, "tart dolmadı")
	await _wait_playing()
	var prefill: int = game.order["prefill"]
	_check(game.product.fruits.size() == prefill, "tartta desenin ilk birimi hazır gelmedi")
	await _shot("52_tart_desen")
	# Önce yanlış meyve, sonra desenin kalanı
	var step: Dictionary = game.steps[1]
	await _wrong_choice(Order.choice_tool(step, game.order, prefill), "tart meyvesi")
	_check(game.product.fruits.size() == prefill, "yanlış meyve kondu")
	for k in range(prefill, Settings.TART_SLOTS):
		var fruit: String = Order.choice_tool(step, game.order, k)
		await _place(fruit, game.product.fruit_slot_global(k), "")
	await _frames(10)
	_check(game.step == 2 and game.product.fruits == game.order["pattern"], "tart deseni tamamlanmadı")
	await _do_step(2, func() -> void: await _zigzag(game.product.tart_center_global(), u * 0.5, "53_recel"), "reçel")
	await _wait_playing()
	await _place("seker_kalp", game.product.tart_center_global(), "")
	await _frames(20)
	await _shot("54_tart_susleme")
	await _serve_or_end(false, "55_tart_mutlu")


func _pancake(last_of_day: bool) -> void:
	await _wait_playing()
	_check(game.order["product"] == "pankek" and game.product.stage == game.product.Stage.BOWL, "pankek kasesi gelmedi")
	var u: float = game.product.unit()
	await _do_step(0, func() -> void: await _circles(game.product.bowl_mouth_global(), Vector2(u * 0.6, u * 0.25), ""), "karıştır")
	await _wait_playing()
	_check(game.product.stage == game.product.Stage.PAN and game.tray.highlight == 0, "pankek tavası gelmedi")
	await _shot("60_tava")
	# Pişmeden spatula tutulmaz
	_tap(game.tray.slot_position(1))
	await _frames(5)
	_check(not game.tool.active, "pişmeden spatula tutuldu")
	for k in game.order["stack"]:
		_check_hint("pankek dökme")
		await _fill_pan(k == 0)
		for f in 300:
			await process_frame
			if game.tray.highlight == 1:
				break
		_check(game.tray.highlight == 1 and game.product.pan_cook >= 1.0, "pankek pişmedi")
		_check_hint("pankek çevirme")
		await _flip_pan(k == 0)
		for f in 120:
			await process_frame
			if game.product.pan_flip < 0.0 and game.product.stack == k + 1:
				break
		_check(game.product.stack == k + 1, "pankek çevrilmedi (%d)" % game.product.stack)
	await _frames(10)
	_check(game.step == 2, "pankekler bitince adım geçmedi")
	await _wait_playing()
	_check(game.product.stage == game.product.Stage.STACK, "pankek yığını gelmedi")
	await _do_step(2, func() -> void: await _hold_at(game.product.stack_top_global() + Vector2(0, -u * 0.4), "63_bal"), "bal")
	await _wait_playing()
	await _place("cilek", game.product.stack_top_global(), "")
	await _frames(20)
	await _shot("64_pankek_susleme")
	await _serve_or_end(last_of_day, "65_pankek_gun_sonu")


func _fill_pan(shot: bool) -> void:
	var target: Vector2 = game.product.pan_center_global() + Vector2(0, -game.product.unit() * 0.4)
	await _grab_to("kepce", target)
	var finger := target + Vector2(0, game.tool.lift)
	for k in 200:
		_drag_event(finger + Vector2(sin(k * 0.3) * 2.0, 0), 0)
		await _frames(1)
		if shot and k == 20:
			await _shot("61_tavaya_dok")
		if game.product.pan_fill >= 1.0:
			break
	_touch(finger, false, 0)
	await _frames(5)
	_check(game.product.pan_fill >= 1.0 and not game.tool.active, "tava dolmadı ya da kepçe bırakılmadı")


func _flip_pan(shot: bool) -> void:
	var u: float = game.product.unit()
	var pan: Vector2 = game.product.pan_center_global()
	await _grab_to("spatula", pan + Vector2(0, u * 0.1))
	var lift := Vector2(0, game.tool.lift)
	for k in 30:
		_drag_event(pan + Vector2(0, u * 0.1 - k * u * 0.04) + lift, 0)
		await _frames(1)
		if shot and k == 12:
			await _shot("62_cevir")
	_touch(pan + lift, false, 0)
	await _frames(5)


func _donut() -> void:
	await _wait_playing()
	_check(game.order["product"] == "halka" and game.product.stage == game.product.Stage.DOUGH and game.product.roll >= 1.0, "halka tatlı için açılmış hamur gelmedi")
	await _do_step(0, func() -> void: await _place("kalip_halka", game.product.global_position, "70_halka_kalip"), "halka kalıbı")
	_check(game.product.stage == game.product.Stage.DONUT, "halka tatlı kesilmedi")
	await _wait_playing()
	await _drag(game.product.global_position, game.oven.window_center())
	await _wait_playing()
	_check(game.step == 2 and game.product.bake >= 1.0, "halka tatlı pişmedi")
	var bowl: String = Order.choice_tool(game.steps[2], game.order)
	await _wrong_choice(bowl, "sır kasesi")
	await _place(bowl, game.product.global_position, "")
	await _frames(20)
	await _shot("71_batir")
	await _wait_playing()
	_check(game.step == 3 and game.product.icing >= 1.0 and game.product.icing_color == game.order["color"], "halka tatlı sıra batmadı")
	# Serpme adımı: yeterince şeker düşünce biter
	var center: Vector2 = game.product.global_position
	var u: float = game.product.unit()
	await _grab_to("serpme", center)
	var last := center
	for k in 400:
		last = center + Vector2(sin(k * 0.5) * u * 0.5, cos(k * 0.23) * u * 0.4) + Vector2(0, game.tool.lift)
		_drag_event(last, 0)
		await _frames(1)
		if game.step != 3:
			break
	_touch(last, false, 0)
	await _frames(20)
	_check(game.step == 4 and game.product.sprinkles.size() >= Settings.SPRINKLE_GOAL, "serpme adımı bitmedi")
	await _wait_playing()
	await _place("seker_yildiz", center + Vector2(u * 0.5, 0), "")
	await _frames(20)
	await _shot("72_halka_susleme")


# Zile dokunulur: günün son müşterisiyse gün sonu ve yeni günün ilk müşterisi, değilse sıradaki müşteri beklenir
func _serve_or_end(last_of_day: bool, shot: String) -> void:
	if not last_of_day:
		await _serve("", shot)
		return
	var today: int = game.day
	_tap(game.bell.global_position)
	await _frames(260)
	if shot != "":
		await _shot(shot)
	await _wait_day(today + 1)


# --- Cupcake ---

func _cupcake(last_of_day: bool) -> void:
	await _wait_playing()
	_check(game.order["product"] == "cupcake", "cupcake siparişi bekleniyordu")
	var u: float = game.product.unit()
	_check(game.product.stage == game.product.Stage.BOWL and game.product.fill >= 1.0, "cupcake kasesi malzemeli gelmedi")
	await _do_step(0, func() -> void: await _circles(game.product.bowl_mouth_global(), Vector2(u * 0.6, u * 0.25), "20_cupcake_karistir"), "karıştır")
	_check(game.product.stage == game.product.Stage.CUPS, "cupcake kalıpları gelmedi")
	# Kepçe: her kalıbın üstünde tutulur
	await _do_step(1, func() -> void: await _fill_cups(), "kepçe")
	_check(game.product.cup_fill.all(func(v: float) -> bool: return v >= 1.0), "kalıplar dolmadı")
	await _wait_playing()
	await _drag(game.product.global_position, game.oven.window_center())
	_check(game.state == game.State.BAKING, "cupcake fırına girmedi")
	await _wait_playing()
	_check(game.step == 3 and game.product.bake >= 1.0, "cupcake pişmedi")
	# Krema: önce yanlış renk, sonra her cupcake'in üstünde gezdirilir
	var bag: String = Order.choice_tool(game.steps[3], game.order)
	await _wrong_choice(bag, "krema torbası")
	await _do_step(3, func() -> void: await _pipe_cups(bag), "krema")
	_check(game.product.frost.all(func(v: float) -> bool: return v >= 1.0), "kremalar bitmedi")
	await _wait_playing()
	await _place("seker_kalp", game.product.cup_top_global(0), "")
	await _place("cilek", game.product.cup_top_global(2), "")
	_check(game.product.decorations.size() == 2 and game.bell.active, "cupcake süslenmedi")
	await _frames(20)
	await _shot("23_cupcake_susleme")
	await _serve_or_end(last_of_day, "24_cupcake_mutlu")


func _fill_cups() -> void:
	var lift_at := func(i: int) -> Vector2: return game.product.cup_top_global(i) + Vector2(0, -game.product.unit() * 0.3)
	await _grab_to("kepce", lift_at.call(0))
	for i in Settings.CUPS:
		var finger: Vector2 = lift_at.call(i) + Vector2(0, game.tool.lift)
		for k in 200:
			_drag_event(finger + Vector2(sin(k * 0.3) * 2.0, 0), 0)
			await _frames(1)
			if i == 1 and k == 20:
				await _shot("21_cupcake_kepce")
			if game.product.cup_fill[i] >= 1.0:
				break
	_touch(game.product.cup_top_global(2), false, 0)
	await _frames(10)


func _pipe_cups(bag: String) -> void:
	await _grab_to(bag, game.product.cup_top_global(0))
	var lift := Vector2(0, game.tool.lift)
	var last := Vector2.ZERO
	for i in Settings.CUPS:
		var top: Vector2 = game.product.cup_top_global(i)
		var w: float = game.product.unit() * 0.18
		for k in 300:
			last = top + Vector2(sin(k * 0.4) * w, cos(k * 0.4) * w * 0.4) + lift
			_drag_event(last, 0)
			await _frames(1)
			if i == 1 and k == 30:
				await _shot("22_cupcake_krema")
			if game.product.frost[i] >= 1.0:
				break
	_touch(last, false, 0)
	await _frames(10)


# --- Pasta ---

func _cake(last_of_day: bool) -> void:
	await _wait_playing()
	_check(game.order["product"] == "pasta", "pasta siparişi bekleniyordu")
	_check(game.product.stage == game.product.Stage.CAKE and game.product.layers == 0, "boş pasta tabağı gelmedi")
	await _frames(20)
	await _shot("30_pasta")
	var u: float = game.product.unit()
	# Kat: önce yanlış sayı
	var layer_tool: String = Order.choice_tool(game.steps[0], game.order)
	await _wrong_choice(layer_tool, "pasta katı")
	_check(game.product.layers == 0, "yanlış kat sayısı kondu")
	await _do_step(0, func() -> void: await _place(layer_tool, game.product.global_position, ""), "kat")
	_check(game.product.layers == game.order["layers"], "kat sayısı siparişle aynı değil")
	# Krema: önce yanlış renk
	var color_tool: String = Order.choice_tool(game.steps[1], game.order)
	await _wrong_choice(color_tool, "pasta kreması")
	var middle: Vector2 = game.product.to_global(Vector2(0, (game.product.cake_top() + game.product.CAKE_BOTTOM) / 2.0) * game.product.size / 2.0)
	await _do_step(1, func() -> void: await _zigzag(middle, u * 0.55, "31_pasta_krema", color_tool), "pasta kreması")
	# Mumlar: her biri bir boş yuvaya; hepsi dolunca adım biter
	await _wait_playing()
	_check(game.product.candle_slots == game.order["candles"], "mum yuvası sayısı siparişle aynı değil")
	for k in game.order["candles"]:
		var free: int = game.product.free_candle()
		_check(free != -1 and game.step == 2, "boş mum yuvası yok ya da adım erken bitti")
		await _place("mum", game.product.candle_global(maxi(free, 0)), "32_mum" if k == 0 else "")
	await _frames(10)
	_check(game.step == 3 and game.product.free_candle() == -1, "mumlar bitince adım geçmedi")
	await _wait_playing()
	await _place("seker_yildiz", game.product.global_position + Vector2(-u * 0.3, 0), "")
	await _shake_sprinkles()
	await _frames(20)
	await _shot("33_pasta_susleme")
	await _serve_or_end(last_of_day, "34_pasta_mutlu")


# --- Final ve sonsuz pastane ---

func _finale_and_endless() -> void:
	game._start_day(Settings.DAYS.size() - 1, false)
	await _wait_playing()
	_check_order()
	game._dev_finish_day()
	for k in 900:
		await process_frame
		if OyunBitti.acik:
			break
	_check(OyunBitti.acik, "son günden sonra final ekranı açılmadı")
	_check(OyunBitti.tamamlandi_mi("hayvan_pastanesi"), "oyun tamamlandı sayılmadı")
	await _frames(240)
	await _shot("50_final")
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
	_check(game.endless and game.served == 0, "sonsuz pastane başlamadı")
	_check_order()
	await _frames(30)
	await _shot("51_sonsuz")
	var endless_day: int = game.day
	game._dev_finish_day()
	await _wait_day(endless_day + 1)
	_check(game.endless and game.day == endless_day + 1, "sonsuz pastanede yeni gün gelmedi")
	_check_order()
	_check(_saved_day() == saved, "sonsuz pastane kaydı değiştirdi")


# Albüm ve vitrin kaydı: vitrinde servis edilen ürün sayısı kadar ürün, albümde kayıtla aynı çıkartmalar
func _check_collection(served_count: int) -> void:
	var config := ConfigFile.new()
	config.load(SAVE)
	var saved: int = config.get_section_keys("album").size() if config.has_section("album") else 0
	var items: Array = config.get_value("vitrin", "urunler", [])
	var expected := mini(served_count, Settings.VITRIN_SLOTS)
	_check(game.vitrin.items.size() == expected and items.size() == expected, "vitrinde %d ürün bekleniyordu (%d, kayıtta %d)" % [expected, game.vitrin.items.size(), items.size()])
	_check(saved == game.album.stickers.size() and saved >= 1 and saved <= served_count, "albüm kaydı tutmuyor (%d / %d)" % [saved, game.album.stickers.size()])


# Albüm: ilk müşterinin çıkartması kazanılmış, düğmede yeni noktası; açılır, sayfa çevrilir, çıkartmaya dokunulur;
# açıkken alet tutulmaz; çift dokunuşlu geri albümü kapatır
func _album() -> void:
	_check_collection(1)
	_check(game.album.has_new and game.album.show_button, "albüm düğmesi yeni çıkartmayı göstermiyor")
	await _wait_playing()
	await _shot("12_vitrin")
	_tap(game.album.button_center)
	await _frames(30)
	_check(game.album.shown and not game.album.has_new, "albüm açılmadı")
	await _shot("13_album")
	var filled := 0
	for i in game.album.slot_count():
		filled += 1 if game.album._slots[i].filled else 0
	_check(game.album.slot_count() == Settings.ANIMALS.size() and filled == 1, "albümün ilk sayfası yanlış (%d çıkartma, %d dolu)" % [game.album.slot_count(), filled])
	# Kaydırma: sonraki sayfa; ok: geri
	var middle: Vector2 = game.album._panel.get_center()
	_touch(middle, true, 0)
	for k in 8:
		_drag_event(middle - Vector2(k * 30.0, 0), 0)
		await _frames(1)
	_touch(middle - Vector2(240, 0), false, 0)
	await _frames(20)
	_check(game.album.page == 1, "kaydırınca sayfa çevrilmedi")
	await _shot("14_album_sayfa2")
	_tap(game.album._arrow_rect(-1).get_center())
	await _frames(20)
	_check(game.album.page == 0, "okla sayfa çevrilmedi")
	# Çıkartmaya dokunma; albüm açıkken raftaki alet tutulmaz
	for i in game.album.slot_count():
		if game.album._slots[i].filled:
			_tap(game.album.slot_point(i))
	await _frames(10)
	_tap(game.tray.slot_position(0))
	await _frames(5)
	_check(not game.tool.active and game.album.shown, "albüm açıkken alet tutuldu")
	# Çift dokunuşlu geri: albüm kapanır, oyunda kalınır
	var button: Control = game.back_button
	var center := button.global_position + button.size / 2.0
	_tap(center)
	await _frames(25)
	_tap(center)
	await _frames(30)
	_check(not game.album.shown and current_scene == game, "geri albümü kapatmadı")
	await _wait_playing()


# Zile dokunulur: müşteri yer, sevinir, gider; sıradaki müşteri gelir
func _serve(eat_shot: String, happy_shot: String) -> void:
	var first: Node = game.customer
	_tap(game.bell.global_position)
	await _frames(5)
	_check(game.state == game.State.CELEBRATING, "zil servis etmedi")
	await _frames(70)
	if eat_shot != "":
		await _shot(eat_shot)
	await _frames(70)
	if happy_shot != "":
		await _shot(happy_shot)
	for k in 500:
		await process_frame
		if game.customer != first and game.customer != null and game.state == game.State.PLAYING and not game._step_busy:
			break
	_check(game.customer != first and game.step == 0, "yeni müşteri gelmedi")
	await _frames(30)


# Yeni günün ilk müşterisi oynanır duruma gelene kadar bekler
func _wait_day(wanted: int) -> void:
	for k in 900:
		await process_frame
		if game.day == wanted and game.served == 0 and game.state == game.State.PLAYING and not game._step_busy:
			return
	_check(false, "%d. gün başlamadı (gün %d)" % [wanted + 1, game.day + 1])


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


# Şu anki adımda ipucu eli bir hareket gösterebilir
func _check_hint(name: String) -> void:
	_check(not game._ipucu().is_empty(), "%s: ipucu eli hareket göstermiyor" % name)


# Adımı yapan fonksiyonu çalıştırır, adımın bittiğini denetler
func _do_step(index: int, action: Callable, name: String) -> void:
	await _wait_playing()
	_check(game.step == index, "%s adımı bekleniyordu (adım %d)" % [name, game.step])
	_check_hint(name)
	await action.call()
	await _frames(10)
	_check(game.step == index + 1, "%s adımı bitmedi" % name)


# Raftaki aletin yuvası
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


func _hold_at(target: Vector2, shot: String) -> void:
	var id: String = game.tray.items[0]
	var start: int = game.step
	await _grab_to(id, target)
	var finger := target + Vector2(0, game.tool.lift)
	for k in 240:
		_drag_event(finger + Vector2(sin(k * 0.3) * 2.0, 0), 0)
		await _frames(1)
		if k == 40 and shot != "":
			await _shot(shot)
		if game.step != start:
			break
	_touch(finger, false, 0)
	await _frames(10)


func _circles(center: Vector2, radius: Vector2, shot: String) -> void:
	var id: String = game.tray.items[0]
	var start: int = game.step
	await _grab_to(id, center + Vector2(radius.x, 0))
	var lift := Vector2(0, game.tool.lift)
	var last := center
	for k in 400:
		var a := k * 0.25
		last = center + Vector2(cos(a) * radius.x, sin(a) * radius.y) + lift
		_drag_event(last, 0)
		await _frames(1)
		if k == 40 and shot != "":
			await _shot(shot)
		if game.step != start:
			break
	_touch(last, false, 0)
	await _frames(10)


func _zigzag(center: Vector2, width: float, shot: String, id: String = "") -> void:
	if id == "":
		id = game.tray.items[0]
	var start: int = game.step
	await _grab_to(id, center)
	var lift := Vector2(0, game.tool.lift)
	var last := center
	for k in 600:
		var t := k * 0.12
		last = center + Vector2(sin(t) * width, sin(t * 0.37) * width * 0.5) + lift
		_drag_event(last, 0)
		await _frames(1)
		if k == 40 and shot != "":
			await _shot(shot)
		if game.step != start:
			break
	_touch(last, false, 0)
	await _frames(10)


# Kalıbı ya da süsü hedefe götürüp bırakır
func _place(id: String, target: Vector2, shot: String) -> void:
	await _wait_playing()
	await _grab_to(id, target)
	if shot != "":
		await _shot(shot)
	_touch(target + Vector2(0, game.tool.lift), false, 0)
	await _frames(25)


# Yanlış seçenek: müşteri başını sallar, alet rafa döner, adım değişmez
func _wrong_choice(correct: String, name: String) -> void:
	await _wait_playing()
	var start: int = game.step
	var wrong := ""
	for id: String in game.tray.items:
		if id != correct:
			wrong = id
			break
	var current: Dictionary = game._current()
	if current.has("choice"):
		var count := Settings.choice_count(game.day_info, current["choice"])
		_check(wrong != "" and game.tray.items.size() == count, "%s: rafta %d seçenek bekleniyordu" % [name, count])
	else:
		_check(wrong != "" and game.tray.items.size() >= 2, "%s: rafta çeldirici yok" % name)
	await _grab_to(wrong, game.product.global_position)
	var finger: Vector2 = game.product.global_position + Vector2(0, game.tool.lift)
	for k in 30:
		_drag_event(finger + Vector2(sin(k * 0.4) * 30.0, 0), 0)
		await _frames(1)
	_touch(finger, false, 0)
	await _frames(30)
	_check(game.step == start, "%s: yanlış seçenek adımı geçirdi" % name)
	_check(game._wrong_given, "%s: yanlış seçenekte müşteri tepki vermedi" % name)
	_check(not game.tool.active, "%s: yanlış alet rafa dönmedi" % name)
	_check(game.product.icing == 0.0, "%s: yanlış renk sürüldü" % name)


func _shake_sprinkles() -> void:
	var center: Vector2 = game.product.global_position
	var u: float = game.product.unit()
	await _grab_to("serpme", center)
	var lift := Vector2(0, game.tool.lift)
	var last := center
	for k in 90:
		last = center + Vector2(sin(k * 0.5) * u * 0.4, cos(k * 0.23) * u * 0.3) + lift
		_drag_event(last, 0)
		await _frames(1)
	_touch(last, false, 0)
	await _frames(20)


# Boşluğa bırakılan alet rafa döner, ürün değişmez
func _empty_drop() -> void:
	var from := _slot_of(game.tray.items[0])
	var empty := Vector2(game.plan["product_at"].x, 200.0)
	_touch(from, true, 0)
	await _frames(3)
	_check(game.tool.active, "raftaki alet tutulamadı")
	for k in 10:
		_drag_event(from.lerp(empty, (k + 1) / 10.0), 0)
		await _frames(1)
	await _frames(30)
	_touch(empty, false, 0)
	await _frames(30)
	_check(not game.tool.active and game.product.fill == 0.0 and game.step == 0, "boşluğa bırakılan alet rafa dönmedi")


# Alet bir parmaktayken ikinci parmak onu almaz, hareket ettiremez; bırakınca alet rafa döner
func _second_finger() -> void:
	var from := _slot_of(game.tray.items[0])
	var empty := Vector2(game.plan["product_at"].x, 220.0)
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
	_check(not game.tool.active and game.product.fill == 0.0, "alet rafa dönmedi")


func _drag(from: Vector2, to: Vector2) -> void:
	_touch(from, true, 0)
	await _frames(3)
	for k in 15:
		_drag_event(from.lerp(to, (k + 1) / 15.0), 0)
		await _frames(1)
	await _frames(5)
	_touch(to, false, 0)
	await _frames(5)


func _back_to_menu() -> void:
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


# --- Yardımcılar ---

func _wait_playing() -> void:
	for k in 600:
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
