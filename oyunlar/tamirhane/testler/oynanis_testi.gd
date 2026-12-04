extends SceneTree
# Tamirhane oynanış testi (pencereli). Proje kökünden:
#   godot --path . --fixed-fps 60 --resolution 1280x720 -s res://oyunlar/tamirhane/testler/oynanis_testi.gd -- <klasör>
# Oyun henüz menüde olmadığı için menü açıldıktan sonra SahneGecis ile açılır. Denetler:
#   - ayarlar.gd problems() boş; ekran yatay; araç gelir, platformda durur, müşteri iner, arıza balonu açılır; iş
#     emri is_emri.gd kurallarına uygun;
#   - ipucu eli ilk açılışta görünür; her adımın başında bir hareket gösterir;
#   - boşluğa bırakılan alet rafa döner; ikinci parmak alet tutmaz;
#   - çamurlu araç: süngerle her leke köpürür, hortumla durulanır, bezle kurulanır (her adımda yalnızca o aşamadaki
#     lekeler etkilenir); arıza bitince balonda tik;
#   - süsleme: korna çıkartma konmadan çalışmaz; çıkartmalar araca yapışır (aracın dışına bırakılan rafa döner);
#     korna: müşteri aracına biner, araç test sürüşüyle çıkar, sıradaki araç gelir;
#   - inik lastik: pompa lastiğin dışında etki etmez; lastiğin üstünde aşağı yukarı sürülünce lastik şişer;
#   - araçlar sırayla gelir (araba, kamyonet, otobüs, traktör, kurtarma aracı); her birinde arıza baştan sona
#     onarılır; her aracın leke yerleri gövdenin üstünde, tekerlerin ve camların dışında;
#   - çift dokunuşlu geri: ana menü.
# <klasör> içine ekran görüntüleri kaydeder. Kullanıcının kayıtları yedeklenip geri yazılır.

const Settings := preload("res://oyunlar/tamirhane/ayarlar.gd")
const Order := preload("res://oyunlar/tamirhane/is_emri.gd")
const Vehicle := preload("res://oyunlar/tamirhane/arac.gd")
const GAME_SCENE := "res://oyunlar/tamirhane/tamirhane.tscn"
const MENU_SCENE := "res://ana_menu/ana_menu.tscn"
const SAVES := ["user://tamirhane.cfg", "user://tamirhane.cfg.bak", "user://ipucu_eli.cfg"]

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
	_check_parts()
	await _open()
	if game != null:
		_check(root.content_scale_size == Vector2i(1280, 720), "ekran yatay değil: %s" % root.content_scale_size)
		await _mud_car()
		await _flat_tire()
		# Kalan araçlar: otobüs çamurlu, traktör inik, kurtarma aracı çamurlu
		for k in 3:
			if k % 2 == 0:
				await _mud_again("%d" % (20 + k * 10))
			else:
				await _flat_again("%d" % (20 + k * 10))
		await _back_to_menu()
	_finish()


func _finish() -> void:
	for path in SAVES:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		if _backups.has(path):
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_buffer(_backups[path])
			file.close()
	print("tamirhane oynanis_testi: " + ("TAMAM" if _fails == 0 else "%d hata" % _fails))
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


# Her aracın leke yerleri gövdenin üstünde; tekerlerin, camların ve farın dışında; en az MUD.y tane
func _check_parts() -> void:
	for type in Settings.VEHICLE_ORDER:
		var v: Vehicle = Vehicle.new()
		root.add_child(v)
		v.setup(type, 100.0)
		var parts: Dictionary = v._parts
		var spots: Array = parts["spots"]
		_check(spots.size() >= Settings.MUD.y, "%s: leke yeri az (%d)" % [type, spots.size()])
		for at: Vector2 in spots:
			_check(v.body_contains(v.body_global(at)), "%s: leke yeri gövdenin dışında: %s" % [type, at])
			for poly: PackedVector2Array in parts["windows"]:
				_check(not Geometry2D.is_point_in_polygon(at, poly), "%s: leke yeri camın içinde: %s" % [type, at])
			for i in v.wheels.size():
				var r: float = v.wheels[i]["r"]
				_check(at.distance_to(v.wheel_center(i)) > r + 0.03, "%s: leke yeri tekerin altında: %s" % [type, at])
			_check(at.distance_to(parts["light"]) > float(parts["light_r"]) + 0.05, "%s: leke yeri farın üstünde: %s" % [type, at])
		_check(float(parts["height"]) <= 1.12, "%s: araç askı panosuna değiyor" % type)
		v.free()


func _check_order() -> void:
	_check(Order.problems(game.order).is_empty(), "iş emri: %s" % ", ".join(Order.problems(game.order)))
	var expected: String = Settings.VEHICLE_ORDER[game.served % Settings.VEHICLE_ORDER.size()]
	_check(game.order["vehicle"] == expected, "sıradaki araç %s değil: %s" % [expected, game.order["vehicle"]])
	_check(game.vehicle != null and game.customer != null and game.bubble.shown, "araç, müşteri ya da balon yok")
	_check(game.vehicle.position.distance_to(game.plan["vehicle_at"]) < 2.0, "araç platformda durmadı")


# --- Çamurlu araç ---

func _mud_car() -> void:
	await _frames(20)
	await _shot("00_geliyor")
	await _wait_playing()
	_check_order()
	_check(game.order["faults"] == ["camur"], "ilk araç çamurlu değil: %s" % [game.order["faults"]])
	_check(game.vehicle.spots.size() == int(game.order["mud"]), "çamur lekesi sayısı iş emriyle uyuşmuyor")
	await _frames(30)
	await _shot("01_camurlu")
	await _wait_hint("02_ipucu")
	await _empty_drop()
	await _second_finger()
	for stage in 3:
		var tool: String = ["sunger", "hortum", "bez"][stage]
		await _do_step(stage, func() -> void: await _rub_spots(stage, "%02d_%s" % [3 + stage, tool]), tool)
		_check(game.vehicle.spots.all(func(s: Dictionary) -> bool: return float(s["p"]) >= stage + 1.0), "%s: lekeler bir sonraki aşamaya geçmedi" % tool)
	_check(game.bubble.done == 1, "çamur bitince balonda tik çıkmadı")
	await _decorate("06_susleme")
	await _drive_away("07_sevinc", "08_test_surusu")


# Sonraki çamurlu araç: üç aşama, süsleme, test sürüşü (ekran görüntüleri prefix_...)
func _mud_again(prefix: String) -> void:
	await _wait_playing()
	_check_order()
	_check(game.order["faults"] == ["camur"], "%s: araç çamurlu değil" % game.order["vehicle"])
	await _frames(20)
	await _shot(prefix + "_" + game.order["vehicle"])
	for stage in 3:
		var tool: String = ["sunger", "hortum", "bez"][stage]
		await _do_step(stage, func() -> void: await _rub_spots(stage, "%s_%s" % [prefix, tool]), tool)
	await _decorate(prefix + "_susleme")
	await _drive_away(prefix + "_sevinc", prefix + "_surus")


func _flat_again(prefix: String) -> void:
	await _wait_playing()
	_check_order()
	_check(game.order["faults"] == ["inik"], "%s: lastiği inik değil" % game.order["vehicle"])
	var wheel: int = game.order["wheel"]
	await _frames(20)
	await _shot(prefix + "_" + game.order["vehicle"])
	await _do_step(0, func() -> void: await _pump(wheel, prefix + "_pompa"), "pompa")
	_check(game.vehicle.wheels[wheel]["flat"] == 0.0, "%s: lastik şişmedi" % game.order["vehicle"])
	await _decorate(prefix + "_susleme")
	await _drive_away(prefix + "_sevinc", prefix + "_surus")


# Süsleme: korna çıkartmasız çalışmaz; çıkartma aracın dışına bırakılırsa rafa döner; üç çıkartma
func _decorate(shot: String) -> void:
	await _wait_playing()
	_check_hint("süsleme")
	_check(game.horn.shown and not game.horn.active, "korna süslemede görünmedi ya da erken parladı")
	_tap(game.horn.global_position)
	await _frames(20)
	_check(game.state == game.State.PLAYING, "korna çıkartma konmadan çalıştı")
	await _place("cikartma_kalp", Vector2(game.plan["vehicle_at"].x, 180.0), "")
	_check(game.vehicle.stickers.is_empty() and not game.tool.active, "aracın dışına bırakılan çıkartma yapıştı / rafa dönmedi")
	var spots: Array = game.vehicle._parts["spots"]
	for k in 3:
		var id: String = ["cikartma_yildiz", "cikartma_simsek", "cikartma_gokkusagi"][k]
		await _place(id, game.vehicle.body_global(spots[k]), "")
	_check(game.vehicle.stickers.size() == 3 and game.horn.active, "çıkartmalar yapışmadı / korna parlamadı")
	await _frames(20)
	await _shot(shot)


# Korna: müşteri sevinir, aracına biner, araç gider; sıradaki araç gelir
func _drive_away(happy_shot: String, drive_shot: String) -> void:
	var served: int = game.served
	_tap(game.horn.global_position)
	await _frames(30)
	_check(game.state == game.State.CELEBRATING, "kornaya dokununca test sürüşü başlamadı")
	await _shot(happy_shot)
	for k in 240:
		await process_frame
		if game._driving:
			break
	await _frames(30)
	await _shot(drive_shot)
	for k in 600:
		await process_frame
		if game.served == served + 1 and game.state == game.State.PLAYING:
			break
	_check(game.served == served + 1, "araç gitmedi / sayılmadı")


# --- İnik lastik ---

func _flat_tire() -> void:
	await _wait_playing()
	_check_order()
	_check(game.order["faults"] == ["inik"], "ikinci araç inik lastikli değil: %s" % [game.order["faults"]])
	var wheel: int = game.order["wheel"]
	_check(game.vehicle.wheels[wheel]["flat"] == 1.0, "lastik basık değil")
	await _frames(20)
	await _shot("10_inik")
	# Pompa lastiğin dışında aşağı yukarı sürülünce lastik şişmez
	var away: Vector2 = game.vehicle.body_global(Vector2(0.0, -0.8))
	await _grab_to("pompa", away)
	for k in 40:
		_drag_event(away + Vector2(0, game.tool.lift + sin(k * 0.4) * 60.0), 0)
		await _frames(1)
	_touch(away + Vector2(0, game.tool.lift), false, 0)
	await _frames(30)
	_check(game.vehicle.wheels[wheel]["flat"] == 1.0, "pompa lastiğin dışında etki etti")
	await _do_step(0, func() -> void: await _pump(wheel, "11_pompa"), "pompa")
	_check(game.vehicle.wheels[wheel]["flat"] == 0.0, "lastik şişmedi")
	await _decorate("12_susleme")
	await _drive_away("13_sevinc", "14_test_surusu")


func _pump(wheel: int, shot: String) -> void:
	var center: Vector2 = game.vehicle.wheel_center_global(wheel)
	var start: int = game.step
	await _grab_to("pompa", center)
	var lift := Vector2(0, game.tool.lift)
	var last := center
	for k in 600:
		last = center + Vector2(0.0, sin(k * 0.35) * 50.0) + lift
		_drag_event(last, 0)
		await _frames(1)
		if k == 50:
			await _shot(shot)
		if game.step != start:
			break
	_touch(last, false, 0)
	await _frames(10)


# --- Yardımcılar ---

# Sırası gelen aleti tutar, aşaması stage olan lekeleri sırayla gezdirir (her lekede küçük zikzak)
func _rub_spots(stage: int, shot: String) -> void:
	var id: String = game.tray.items[0]
	var start: int = game.step
	var first: Vector2 = game.vehicle.spot_global(0)
	await _grab_to(id, first)
	var lift := Vector2(0, game.tool.lift)
	var last := first + lift
	var shot_taken := false
	for i in game.vehicle.spots.size():
		for k in 300:
			if game.step != start or float(game.vehicle.spots[i]["p"]) >= stage + 1.0:
				break
			var r: float = float(game.vehicle.spots[i]["r"]) * game.vehicle.unit_global()
			last = game.vehicle.spot_global(i) + Vector2(sin(k * 0.5) * r, cos(k * 0.31) * r * 0.5) + lift
			_drag_event(last, 0)
			await _frames(1)
			if k == 30 and not shot_taken:
				shot_taken = true
				await _shot(shot)
	_touch(last, false, 0)
	await _frames(10)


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


func _check_hint(name: String) -> void:
	_check(not game._ipucu().is_empty(), "%s: ipucu eli hareket göstermiyor" % name)


func _do_step(index: int, action: Callable, name: String) -> void:
	await _wait_playing()
	_check(game.step == index, "%s adımı bekleniyordu (adım %d)" % [name, game.step])
	_check_hint(name)
	await action.call()
	await _frames(10)
	_check(game.step == index + 1, "%s adımı bitmedi" % name)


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


# Çıkartmayı hedefe götürüp bırakır
func _place(id: String, target: Vector2, shot: String) -> void:
	await _wait_playing()
	await _grab_to(id, target)
	if shot != "":
		await _shot(shot)
	_touch(target + Vector2(0, game.tool.lift), false, 0)
	await _frames(25)


# Boşluğa bırakılan alet rafa döner, araç değişmez
func _empty_drop() -> void:
	var from := _slot_of(game.tray.items[0])
	var empty := Vector2(game.plan["vehicle_at"].x, 150.0)
	_touch(from, true, 0)
	await _frames(3)
	_check(game.tool.active, "raftaki alet tutulamadı")
	for k in 10:
		_drag_event(from.lerp(empty, (k + 1) / 10.0), 0)
		await _frames(1)
	await _frames(30)
	_touch(empty, false, 0)
	await _frames(30)
	_check(not game.tool.active and game.step == 0, "boşluğa bırakılan alet rafa dönmedi")
	_check(game.vehicle.spots.all(func(s: Dictionary) -> bool: return float(s["p"]) == 0.0), "boşlukta gezen alet lekelere etki etti")


# Alet bir parmaktayken ikinci parmak onu almaz; bırakınca alet rafa döner
func _second_finger() -> void:
	var from := _slot_of(game.tray.items[0])
	var empty := Vector2(game.plan["vehicle_at"].x, 160.0)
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
