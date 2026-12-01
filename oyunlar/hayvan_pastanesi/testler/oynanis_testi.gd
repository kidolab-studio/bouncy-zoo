extends SceneTree
# Hayvan Pastanesi oynanış testi (pencereli). Proje kökünden:
#   godot --path . --fixed-fps 60 --resolution 1280x720 -s res://oyunlar/hayvan_pastanesi/testler/oynanis_testi.gd -- <klasör>
# Oyun henüz menüde olmadığı için menü açıldıktan sonra SahneGecis ile açılır. Denetler:
#   - ayarlar.gd problems() boş; ekran yatay; müşteri gelir, sipariş balonu açılır;
#   - kurabiye baştan sona: un dök (kasenin üstünde tut), kaşıkla karıştır (daire), oklavayla aç, kalıp bas (önce
#     yanlış şekil: müşteri başını sallar, adım değişmez), fırına sürükle (boşluğa bırakılan ürün tahtaya döner),
#     sır sür (önce yanlış renk), süsle (şeker + serpme), servis zili; müşteri yer, gider, yeni müşteri gelir;
#   - cupcake: karıştır, kepçeyle üç kalıbı doldur, fırın, krema sık (önce yanlış renk), süsle, servis;
#   - pasta: kat koy (önce yanlış sayı), krema sür (önce yanlış renk), siparişteki kadar mum dik, süsle, servis;
#   - siparişler siparis.gd kurallarına uygun;
#   - boşluğa bırakılan alet rafa döner; ikinci parmak alet tutmaz; zil süs konmadan çalışmaz;
#   - çift dokunuşlu geri: ana menü.
# <klasör> içine ekran görüntüleri kaydeder. Kullanıcının kayıtları yedeklenip geri yazılır.

const Settings := preload("res://oyunlar/hayvan_pastanesi/ayarlar.gd")
const Order := preload("res://oyunlar/hayvan_pastanesi/siparis.gd")
const GAME_SCENE := "res://oyunlar/hayvan_pastanesi/hayvan_pastanesi.tscn"
const MENU_SCENE := "res://ana_menu/ana_menu.tscn"
const SAVES := ["user://ipucu_eli.cfg"]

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
	for path in SAVES:
		if FileAccess.file_exists(path):
			_backups[path] = FileAccess.get_file_as_bytes(path)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(Settings.problems().is_empty(), "ayarlar: %s" % ", ".join(Settings.problems()))
	await _open()
	if game != null:
		_check(root.content_scale_size == Vector2i(1280, 720), "ekran yatay değil: %s" % root.content_scale_size)
		# İlk müşteri rastgele geldi: sıra kurabiye, cupcake, pasta olacak şekilde baştan başlatılır
		game.queue.assign(["kurabiye", "cupcake", "pasta", "kurabiye"])
		game._next_customer()
		await _cookie()
		await _cupcake()
		await _cake()
		await _back_to_menu()
	_finish()


func _finish() -> void:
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


# --- Kurabiye ---

func _cookie() -> void:
	await _wait_playing()
	_check(game.customer != null and game.bubble.shown, "müşteri ya da sipariş balonu yok")
	_check(game.order["product"] == "kurabiye", "kurabiye siparişi bekleniyordu")
	_check(Order.problems(game.order).is_empty(), "sipariş: %s" % ", ".join(Order.problems(game.order)))
	await _frames(40)
	await _shot("00_musteri")
	var u: float = game.product.unit()
	# Un: kasenin üstünde tutulur
	await _empty_drop()
	await _second_finger()
	await _do_step(0, func() -> void: await _hold_at(game.product.bowl_mouth_global() + Vector2(0, -u * 0.5), "01_un"), "un")
	_check(game.product.fill >= 1.0, "kase dolmadı")
	# Karıştır: kasede daireler
	await _do_step(1, func() -> void: await _circles(game.product.bowl_mouth_global(), Vector2(u * 0.6, u * 0.25), "02_karistir"), "karıştır")
	_check(game.product.stage == game.product.Stage.DOUGH, "hamur tahtaya çıkmadı")
	# Oklava: hamurun üstünde ileri geri
	await _do_step(2, func() -> void: await _zigzag(game.product.global_position, u * 0.6, "03_oklava"), "oklava")
	# Kalıp: önce yanlış şekil
	var shape_tool: String = Order.choice_tool(game.steps[3], game.order)
	await _wrong_choice(shape_tool, "kalıp")
	await _do_step(3, func() -> void: await _place(shape_tool, game.product.global_position, "04_kalip"), "kalıp")
	_check(game.product.stage == game.product.Stage.CUT and game.product.shape == game.order["shape"], "kurabiye kesilmedi")
	# Fırın: önce boşluğa bırakılır (tahtaya döner), sonra fırına
	await _wait_playing()
	await _shot("05_firin_adimi")
	var home: Vector2 = game.product.position
	await _drag(game.product.global_position, game.product.global_position + Vector2(-u * 1.6, -u * 0.4))
	await _frames(30)
	_check(game.step == 4 and game.product.position.distance_to(home) < 2.0, "boşluğa bırakılan ürün tahtaya dönmedi")
	await _drag(game.product.global_position, game.oven.window_center())
	_check(game.state == game.State.BAKING, "ürün fırına girmedi")
	await _frames(70)
	await _shot("06_firinda")
	await _wait_playing()
	_check(game.step == 5 and game.product.bake >= 1.0, "kurabiye pişmedi")
	# Sır: önce yanlış renk
	var color_tool: String = Order.choice_tool(game.steps[5], game.order)
	await _wrong_choice(color_tool, "sır")
	await _do_step(5, func() -> void: await _zigzag(game.product.global_position, u * 0.5, "07_sir", color_tool), "sır")
	# Süsleme: zil süs konmadan çalışmaz; şeker ve serpme
	await _wait_playing()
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
	await _shot("08_susleme")
	# Servis: müşteri yer, gider, yeni müşteri gelir
	await _serve("09_yiyor", "10_mutlu")
	_check(game.product.stage == game.product.Stage.BOWL and game.product.fill >= 1.0, "cupcake kasesi malzemeli gelmedi")
	await _shot("11_yeni_musteri")


# --- Cupcake ---

func _cupcake() -> void:
	await _wait_playing()
	_check(game.order["product"] == "cupcake", "cupcake siparişi bekleniyordu")
	var u: float = game.product.unit()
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
	await _serve("", "24_cupcake_mutlu")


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

func _cake() -> void:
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
	await _serve("", "34_pasta_mutlu")


# Zile dokunulur: müşteri yer, sevinir, gider; yeni müşteri gelir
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


# Adımı yapan fonksiyonu çalıştırır, adımın bittiğini denetler
func _do_step(index: int, action: Callable, name: String) -> void:
	await _wait_playing()
	_check(game.step == index, "%s adımı bekleniyordu (adım %d)" % [name, game.step])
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
	await _grab_to(id, target)
	var finger := target + Vector2(0, game.tool.lift)
	for k in 240:
		_drag_event(finger + Vector2(sin(k * 0.3) * 2.0, 0), 0)
		await _frames(1)
		if k == 40 and shot != "":
			await _shot(shot)
		if game.step != 0:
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
	_check(wrong != "" and game.tray.items.size() == Settings.CHOICE_COUNT, "%s: rafta çeldirici yok" % name)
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
