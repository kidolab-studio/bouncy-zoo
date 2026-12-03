extends SceneTree
# Hayvan İnşaatçıları oynanış testi (pencereli). Proje kökünden:
#   godot --path . --fixed-fps 60 --resolution 1280x720 -s res://oyunlar/hayvan_insaatcilari/testler/oynanis_testi.gd -- <klasör>
# Oyun henüz menüde olmadığı için menü açıldıktan sonra SahneGecis ile açılır. Denetler (iskelet):
#   - ayarlar.gd problems() boş; ekran yatay; hayvan gelir, sipariş balonu açılır, sipariş siparis.gd kurallarına uygun;
#   - tuğla ev baştan sona: boşluğa bırakılan alet rafa döner; kepçeyle kaz, mikseri çukurun üstünde tut, tuğla
#     sıraları (siparişteki renkler), pencereler, kapı (hayvanın boyunda), çatı vinçle (siparişteki şekil), boya
#     (siparişteki renk); ikinci parmak alet tutmaz;
#   - ev bitince hayvan içeri girer, pencereler yanar, sonra yeni (başka) hayvan gelir;
#   - çift dokunuşlu geri: ana menü.
# <klasör> içine ekran görüntüleri kaydeder.

const Settings := preload("res://oyunlar/hayvan_insaatcilari/ayarlar.gd")
const Order := preload("res://oyunlar/hayvan_insaatcilari/siparis.gd")
const GAME_SCENE := "res://oyunlar/hayvan_insaatcilari/hayvan_insaatcilari.tscn"
const MENU_SCENE := "res://ana_menu/ana_menu.tscn"

var out := ""
var game: Node
var _fails := 0


func _check(condition: bool, message: String) -> void:
	if not condition:
		_fails += 1
		printerr("HATA: " + message)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else OS.get_user_data_dir()
	_check(Settings.problems().is_empty(), "ayarlar: %s" % ", ".join(Settings.problems()))
	await _open()
	if game != null:
		_check(root.content_scale_size == Vector2i(1280, 720), "ekran yatay değil: %s" % root.content_scale_size)
		await _build_house()
		await _back_to_menu()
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
	if current_scene and current_scene.has_method("_next_house"):
		game = current_scene
	else:
		_check(false, "oyun script'i yüklenemedi")


# --- Tuğla ev baştan sona ---

func _build_house() -> void:
	await _wait_playing()
	var order: Dictionary = game.order
	_check(Order.problems(order).is_empty(), "sipariş: %s" % ", ".join(Order.problems(order)))
	_check(game.bubble.shown, "sipariş balonu açılmadı")
	await _shot("01_baslangic")
	var b: Node2D = game.building
	# Boşluğa bırakılan alet rafa döner
	await _grab_to("kepce", Vector2(b.global_position.x, 200.0))
	_touch(_finger_for(Vector2(b.global_position.x, 200.0)), false, 0)
	await _frames(30)
	_check(not game.tool.active and game.step == 0 and is_equal_approx(b.dig, 0.0), "boşluğa bırakılan kepçe bir şey yaptı")
	# Kaz
	await _rub("kepce", b.pit_global(), "02_kazi")
	_check(b.dig >= 1.0 and game.step == 1, "çukur kazılmadı")
	await _wait_playing()
	# Temel
	await _hold_at("mikser", b.pit_global() + Vector2(0, -b.unit() * 0.6), "03_beton")
	_check(b.found >= 1.0 and game.step == 2, "temel dökülmedi")
	await _wait_playing()
	# Tuğla sıraları
	for k in Settings.WALL_ROWS:
		var id: String = game.tray.items[0]
		_check(id == "tugla_" + order["pattern"][k], "%d. sırada yanlış tuğla rafta: %s" % [k + 1, id])
		await _drop(id, b.next_row_global())
		if k == 1:
			await _shot("04_tugla")
		await _frames(10)
	_check(b.rows == order["pattern"], "tuğla sıraları siparişe uymuyor: %s" % [b.rows])
	await _wait_playing()
	# Pencereler (alet parmaktayken ikinci parmak bir şey yapmaz)
	await _grab_to(game.tray.items[0], Vector2(b.global_position.x, 200.0))
	_touch(_slot_of(game.tray.items[0]), true, 1)
	await _frames(5)
	_check(game._finger == 0, "ikinci parmak aleti aldı")
	_touch(_slot_of(game.tray.items[0]), false, 1)
	_touch(_finger_for(Vector2(b.global_position.x, 200.0)), false, 0)
	await _frames(30)
	for k in int(order["windows"]):
		var id: String = game.tray.items[0]
		_check(id == "pencere_" + order["window"], "yanlış pencere rafta: %s" % id)
		await _drop(id, b.window_global(b.free_window()))
		await _frames(10)
	_check(b.window_slots.size() == int(order["windows"]), "pencereler takılmadı")
	await _wait_playing()
	# Kapı
	_check(game.tray.items.size() == 1 and game.tray.items[0] == "kapi_" + Settings.DOOR_SIZES[order["animal"]], "kapı hayvanın boyunda değil")
	await _drop(game.tray.items[0], b.door_base_global())
	_check(b.door == order["door"], "kapı takılmadı")
	await _wait_playing()
	# Çatı (vinç)
	_check(game.tray.items[0] == "cati_" + order["roof"], "yanlış çatı rafta")
	await _grab_to(game.tray.items[0], b.roof_global() + Vector2(-80, -120))
	await _shot("05_vinc")
	await _drop(game.tray.items[0], b.roof_global(), false)
	for k in 90:
		await process_frame
		if b.roof != "":
			break
	_check(b.roof == order["roof"], "çatı oturmadı")
	await _wait_playing()
	# Boya
	_check(game.tray.items[0] == "rulo_" + order["color"], "yanlış rulo rafta")
	await _rub(game.tray.items[0], b.roof_center_global(), "06_boya")
	_check(b.paint >= 1.0, "çatı boyanmadı")
	# Ev biter: hayvan içeri girer, pencereler yanar, yeni hayvan gelir
	var first: String = order["animal"]
	for k in 300:
		await process_frame
		if b.lit >= 1.0:
			break
	_check(b.lit >= 1.0, "pencereler yanmadı")
	await _shot("07_ev_bitti")
	await _wait_playing()
	_check(game.order["animal"] != first, "aynı hayvan art arda geldi")
	_check(game.step == 0 and game.building.dig == 0.0, "yeni ev boş başlamadı")
	await _shot("08_yeni_hayvan")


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
		_drag_event(finger + Vector2(sin(k * 0.3) * 2.0, 0), 0)
		await _frames(1)
		if k == 50 and shot != "":
			await _shot(shot)
		if game.step != start:
			break
	_touch(finger, false, 0)
	await _frames(10)


# Aleti hedefin üstünde ileri geri gezdirir (kazma, boyama), adım bitince bırakır
func _rub(id: String, target: Vector2, shot: String) -> void:
	var start: int = game.step
	await _grab_to(id, target)
	var finger := _finger_for(target)
	var reach: float = game.building.unit() * 0.6
	for k in 600:
		_drag_event(finger + Vector2(sin(k * 0.25) * reach, cos(k * 0.5) * 6.0), 0)
		await _frames(1)
		if k == 60 and shot != "":
			await _shot(shot)
		if game.step != start:
			break
	_touch(finger, false, 0)
	await _frames(10)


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
