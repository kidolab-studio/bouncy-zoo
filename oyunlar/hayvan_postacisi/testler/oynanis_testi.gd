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
#   - postanede çift dokunuşlu geri: ana menü.
# <klasör> içine ekran görüntüleri kaydeder.

const Settings := preload("res://oyunlar/hayvan_postacisi/ayarlar.gd")
const GAME_SCENE := "res://oyunlar/hayvan_postacisi/hayvan_postacisi.tscn"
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
		await _first_day()
		await _back_to_menu()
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


func _first_day() -> void:
	await _wait_letter()
	var houses: Array = Settings.DAYS[0]["houses"]
	_check(game.office.visible and not game.mail_map.visible, "postane açılmadı")
	_check(game.office.houses == houses, "gözler günün evleri değil: %s" % [game.office.houses])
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
	await _shot("03_ayrildi")
	_tap(game.office_plan["go"])
	await _wait_state(game.State.MAP)
	_check(game.mail_map.visible, "harita açılmadı")
	await _shot("04_harita")
	# İlk ev: araba gider, durur; mektup önce boşluğa, sonra posta kutusuna
	var first: String = houses[0]
	await _drive_to(first)
	_check(game.state == game.State.DELIVER and game._stop_house == first, "araba %s evinde durmadı" % first)
	await _wait_letter()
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
	for id: String in houses.slice(1):
		await _drive_to(id)
		_check(game.state == game.State.DELIVER and game._stop_house == id, "araba %s evinde durmadı" % id)
		await _deliver_all(id)
	_check(game.delivered == total, "mektupların hepsi teslim edilmedi")
	await _wait_state(game.State.CELEBRATING, 900)
	await _shot("07_gun_sonu")
	await _wait_state(game.State.OFFICE, 600)
	_check(game.day == 1 and game.stars.is_done(0), "2. gün başlamadı")
	await _wait_letter()
	await _shot("08_ikinci_gun")


# Parmak evin önünde basılı tutulur; araba durana kadar beklenir
func _drive_to(id: String) -> void:
	var stop: Vector2 = game.mail_map.to_global(Settings.house_stop(id))
	_touch(stop, true, 0)
	for k in 600:
		await process_frame
		if game.state == game.State.DELIVER:
			break
	_touch(stop, false, 0)
	await _frames(2)


# Evin bütün mektupları posta kutusuna
func _deliver_all(id: String) -> void:
	for attempt in 8:
		if game.bag.get(id, 0) <= 0:
			return
		await _wait_letter()
		if game.state != game.State.DELIVER:
			_check(false, "%s: mektup bekleniyordu" % id)
			return
		var before: int = game.delivered
		await _drag(game.letter.position, game.mail_map.mailbox_global(id))
		await _frames(40)
		_check(game.delivered == before + 1, "%s: mektup teslim edilmedi" % id)


func _back_to_menu() -> void:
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
