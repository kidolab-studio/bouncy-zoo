extends SceneTree
# Hayvan Denizaltısı oynanış testi (pencereli). Proje kökünden:
#   godot --path . --fixed-fps 60 --resolution 1280x720 -s res://oyunlar/hayvan_denizaltisi/testler/oynanis_testi.gd -- <klasör>
# Oyun henüz menüde olmadığı için menü açıldıktan sonra SahneGecis ile açılır. Denetler:
#   - ayarlar.gd problems() boş; gorev.gd: yüzlerce rastgele görev problems() boş, adımlar binişle başlar;
#   - ekran yatay; limanda canlı sudan çıkar, görev balonu açılır; ilk açılışta ipucu eli görünür, her adımda bir
#     hareket gösterir;
#   - kaptan boşluğa bırakılınca iskeleye döner; binmeden dalış simidi çalışmaz; kapağa bırakılan kaptan biner, lombozda
#     görünür; alet rafı açılır: boşluğa bırakılan alet rafa döner, yanlış alet denizaltıdan rafa döner (takılmaz),
#     doğru alet takılır; aletsiz dalınmaz; simidin dışına dokunmak işe yaramaz, simide dokununca denizaltı dalar,
#     kamera aşağı iner;
#   - parmak ekranın köşesinde tutulunca denizaltı sınırların içinde kalır; kayaya sürülünce içine girmez; görev
#     yerine sürülünce park eder;
#   - ağ görevi: boşluğa ve canlıya dokunmak düğüm kesmez; her düğüme dokununca kıskaç keser; hepsi kesilince ağ dibe
#     düşer; yığından uzağa dokunmak işe yaramaz; yığına dokununca kıskaç ağı sepete alır;
#   - çöp görevi: çöp sayısı balondaki kadar; boşluğa dokunmak çöp almaz; her çöpe dokununca kıskaç onu sepete koyar,
#     mercanlar renklenir, balıklar gelir;
#   - mağara görevi: su loşlaşır, fener yanar; ışıltı sayısı balondaki kadar; fener her ışıltıya çevrilince bulunur;
#     hepsi bulununca mağara aydınlanır;
#   - yavru görevi: boş yosun öbeği aralanınca görev sürer, doğrusunda yavru bulunur ve denizaltıyı izler; yanlış
#     anneye gidince kavuşma olmaz; doğru anneye gidince kavuşurlar;
#   - sandık görevi: yığın sayısı balondaki kadar; her yığına dokununca kıskaç kazar, balon bağlanır; kısa basılı
#     tutmak balonu biraz şişirir (sandık kalkmaz), uzun basılı tutunca sandık yükselip açılır;
#   - mercan görevi: yavru sayısı balondaki kadar; boşluğa bırakılan yavru yerine döner, yanlış renkteki yuvaya
#     bırakılan yavru oturmaz; doğru yuvaya bırakılınca oturur; hepsi oturunca bahçe renklenir;
#   - şamandıra ipleri: balondaki renkteki ip görev yerine gider; ikinci ipin yerine gidince kabuk sürprizi çıkar, görev
#     sürer; görev yeri sağda ya da solda olabilir;
#   - iki görevli dalışlar (ağ + çöp, sandık + çöp): iki alet de takılır, iki görev sırayla yapılır;
#   - kutlama, yüzeye çıkış, sıradaki görev limanda başlar (beş görev türü ve iki çift de oynanır);
#   - günler: her gün 3 dalış (kaptan aynı, yeni görev ilk dalış, çift görev ve akıntı ancak gününde); 5. günden
#     başlar (alet seçimi, iki ip); akıntı yalnızca sürerken iter; gün sonunda yıldız dolar, ertesi gün kaydedilir; son
#     günde F9 günü bitirir, final ekranı açılır, sonsuz dalış başlar (kaydedilmez);
#   - dalışta yanından canlı geçer; ona dokununca fotoğrafı albüme girer (kaydedilir); biten görevin hatırası kabuk
#     ipine asılır (kaydedilir); limanda albüm düğmesi albümü açar, çekilmiş fotoğrafa dokununca kapanmaz, dışarı
#     dokununca kapanır;
#   - denizde çift dokunuşlu geri limana döner (yeni görev); limanda ana menüye.
# <klasör> içine ekran görüntüleri kaydeder. Kullanıcının kayıtları yedeklenip geri yazılır.

const Settings := preload("res://oyunlar/hayvan_denizaltisi/ayarlar.gd")
const Mission := preload("res://oyunlar/hayvan_denizaltisi/gorev.gd")
const GAME_SCENE := "res://oyunlar/hayvan_denizaltisi/hayvan_denizaltisi.tscn"
const MENU_SCENE := "res://ana_menu/ana_menu.tscn"
const SAVES := ["user://hayvan_denizaltisi.cfg", "user://hayvan_denizaltisi.cfg.bak", "user://ipucu_eli.cfg",
	"user://ipucu_eli.cfg.bak", "user://oyun_bitti.cfg", "user://oyun_bitti.cfg.bak"]
## Test bu günden başlar (alet seçimi, iki ip, üç anne)
const START_DAY := 4
## Oynanacak görevler sırayla (ilki rastgele gelir; sonra bu listeden sıradaki)
const SEQUENCE := ["ag", "cop", "magara", "yavru", "sandik", "mercan", "ag+cop", "sandik+cop"]

var out := ""
var game: Node
var _fails := 0
var _next := 0
var _own_day := false                   # true: sıradaki görevi test seçmez (günün kendi dalışı gelir)
var _backups := {}


func _check(condition: bool, message: String) -> void:
	if not condition:
		_fails += 1
		printerr("HATA: " + message)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else OS.get_user_data_dir()
	DirAccess.make_dir_recursive_absolute(out)
	for path in SAVES:
		if FileAccess.file_exists(path):
			_backups[path] = FileAccess.get_file_as_bytes(path)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var config := ConfigFile.new()
	config.set_value("ilerleme", "gun", START_DAY)
	config.save(SAVES[0])
	_check(Settings.problems().is_empty(), "ayarlar: %s" % ", ".join(Settings.problems()))
	_check_missions()
	await _open()
	if game != null:
		_check(root.content_scale_size == Vector2i(1280, 720), "ekran yatay değil: %s" % root.content_scale_size)
		await _wait_hint("01_ipucu")
		await _play_mission("1", true)
		await _play_mission("2", true)
		await _play_mission("3", true)
		await _play_mission("4", true)
		await _play_mission("5", true)
		await _play_mission("6", true)
		await _play_mission("7", true)
		await _play_mission("8", true)
		await _play_mission("9", false)
		await _play_days()
		await _album_test()
		await _back_from_sea()
		await _back_to_menu()
	_finish()


func _check_missions() -> void:
	for k in 300:
		var job := Mission.make(SEQUENCE[k % SEQUENCE.size()])
		for problem in Mission.problems(job):
			_check(false, "görev: " + problem)
		var steps := Mission.steps(job)
		_check(steps[0]["kind"] == Settings.Kind.BOARD, "görev binişle başlamıyor")
		var kinds := steps.map(func(step: Dictionary) -> int: return step["kind"])
		_check(kinds.find(Settings.Kind.DIVE) == 1 + (job["tools"].size() if not job["options"].is_empty() else 0), "dalış yanlış sırada")
		_check(kinds.count(Settings.Kind.CHOOSE) == (job["tools"].size() if not job["options"].is_empty() else 0), "alet seçimi sayısı yanlış")
	# Günler: her gün 30 kez üretilir (sonsuz dahil)
	for d in Settings.DAYS.size() + 1:
		var endless := d == Settings.DAYS.size()
		var info := Settings.day_info(d, endless)
		var level: Dictionary = info["level"]
		for k in 30:
			var jobs := Mission.make_day(d, endless)
			_check(jobs.size() == Settings.DAY_DIVES, "%d. gün: dalış sayısı yanlış" % (d + 1))
			for i in jobs.size():
				var job: Dictionary = jobs[i]
				for problem in Mission.problems(job):
					_check(false, "%d. gün: %s" % [d + 1, problem])
				_check(job["captain"] == jobs[0]["captain"], "%d. gün: kaptan değişti" % (d + 1))
				_check(job["mission"] in info["missions"] and (job["second"] == "" or job["second"] in info["missions"]), "%d. gün: günde olmayan görev" % (d + 1))
				if info["new"] != "":
					_check((i == 0) == (job["mission"] == info["new"]) or (i > 0 and job["mission"] == info["new"]), "%d. gün: yeni görev ilk dalış değil" % (d + 1))
					_check(i > 0 or job["second"] == "", "%d. gün: yeni görev tek başına gelmedi" % (d + 1))
				_check(job["second"] == "" or float(level["double"]) > 0.0, "%d. gün: iki görevli dalış erken geldi" % (d + 1))
				_check((job["current"] != 0.0) == bool(level["current"]), "%d. gün: akıntı ayarı uyulmadı" % (d + 1))
				_check((job["decoy"] != "") == (int(level["ropes"]) == 2), "%d. gün: ip sayısı uyulmadı" % (d + 1))
				_check(job["options"].is_empty() == (int(level["tools"]) == 0 or job["tools"].is_empty()), "%d. gün: alet seçimi uyulmadı" % (d + 1))
				_check(job["options"].size() <= Settings.SHELF_SLOTS, "%d. gün: rafa sığmıyor" % (d + 1))
				if i > 0:
					_check(job["mission"] != jobs[i - 1]["mission"], "%d. gün: aynı görev arka arkaya" % (d + 1))


func _finish() -> void:
	for path in SAVES:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		if _backups.has(path):
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_buffer(_backups[path])
			file.close()
	print("hayvan_denizaltisi oynanis_testi: " + ("TAMAM" if _fails == 0 else "%d hata" % _fails))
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
	if current_scene and current_scene.has_method("_new_mission"):
		game = current_scene
	else:
		_check(false, "oyun script'i yüklenemedi")


func _kind() -> int:
	return int(game._current().get("kind", -1))


# Bir görev baştan sona; full: yanlış hareketler ve ekran görüntüleri
func _play_mission(prefix: String, full: bool) -> void:
	await _wait_playing()
	# Sıradaki görev listeden (hepsi oynansın)
	if not _own_day:
		game.next_mission = SEQUENCE[_next % SEQUENCE.size()]
		_next += 1
	_check(game.screen == "dock" and _kind() == Settings.Kind.BOARD, "%s: limanda biniş sırası yok" % prefix)
	_check(game.album.show_button, "%s: limanda albüm düğmesi yok" % prefix)
	var done_job: Dictionary = game.job
	_check(game.bubble.shown, "%s: görev balonu açılmadı" % prefix)
	_check_hint(prefix + " biniş")
	if full:
		await _shot(prefix + "_01_liman")
		# Binmeden dalış simidi çalışmaz
		_tap(game.dive_button.global_position)
		await _frames(20)
		_check(game.screen == "dock" and _kind() == Settings.Kind.BOARD, "%s: binmeden dalındı" % prefix)
		# Boşluğa bırakılan kaptan iskeleye döner
		var home: Vector2 = game.captain.global_position
		await _drag(game.captain.center_global(), Vector2(game.plan["dive"].x, 150.0), 20)
		await _frames(50)
		_check(is_instance_valid(game.captain) and game.captain.global_position.distance_to(home) < 8.0, "%s: kaptan iskeleye dönmedi" % prefix)
		_check(_kind() == Settings.Kind.BOARD, "%s: boşluğa bırakınca bindi" % prefix)
	await _drag(game.captain.center_global(), game.sub.hatch_global(), 20, true)
	if full:
		await _shot(prefix + "_02_kaptan_tasiniyor")
	_touch_end(game.sub.hatch_global())
	await _wait_playing()
	_check(is_instance_valid(game.sub.captain()), "%s: kaptan binmedi" % prefix)
	if not game.job["options"].is_empty():
		await _choose_tool(prefix, full)
	_check(_kind() == Settings.Kind.DIVE, "%s: dalış sırası gelmedi" % prefix)
	_check(game.sub.tool in game.job["tools"] or game.job["tools"].is_empty(), "%s: alet takılmadı" % prefix)
	_check(game.dive_button.active, "%s: dalış simidi parlamadı" % prefix)
	_check_hint(prefix + " dalış")
	if full:
		await _shot(prefix + "_03_bindi")
		_tap(game.dive_button.global_position + Vector2(-260, 0))
		await _frames(10)
		_check(game.screen == "dock", "%s: simidin dışına dokununca dalındı" % prefix)
	_tap(game.dive_button.global_position)
	await _frames(20)
	_check(game.screen == "sea", "%s: simide dokununca dalınmadı" % prefix)
	await _wait_playing()
	_check(_kind() == Settings.Kind.STEER, "%s: sürüş sırası gelmedi" % prefix)
	_check(game.camera > 50.0, "%s: kamera aşağı inmedi (%.0f)" % [prefix, game.camera])
	_check(game.sea.current == game.job["current"], "%s: akıntı görünmüyor" % prefix)
	_check(game.passer.visible and not game.album.show_button, "%s: yanından canlı geçmiyor / albüm düğmesi denizde" % prefix)
	if full:
		# Canlıya dokununca fotoğrafı çekilir, albüme girer (sürüş başlamaz)
		var id: String = game.passer.id
		game.passer.position = game.to_world(Vector2(game._view.x * 0.8, game._view.y * 0.62))
		await _frames(2)
		_tap(game.passer.global_position)
		await _frames(20)
		_check(game.snapped and game.album.photos.has(id) and not game.sub.steering, "%s: fotoğraf çekilmedi" % prefix)
		var saved := ConfigFile.new()
		saved.load(SAVES[0])
		_check(saved.get_value("album", id, false), "%s: fotoğraf kaydedilmedi" % prefix)
		if prefix == "1":
			await _shot(prefix + "_04_foto")
	_check(game.sub.drift.x == game.job["current"] * Settings.CURRENT_SPEED, "%s: akıntı sürerken itmiyor" % prefix)
	_check(game.sea.ropes.size() == (2 if game.job["decoy"] != "" else 1), "%s: şamandıra ipi sayısı yanlış" % prefix)
	_check(game.sea.ropes[0][0] == Settings.BUOY_COLORS[game.job["rope"]] and game.sea.ropes[0][1] == game.plan["park"], "%s: ip görev yerine gitmiyor" % prefix)
	_check_hint(prefix + " sürüş")
	if full:
		await _shot(prefix + "_04_dalis")
		# Köşede tutulan parmak: denizaltı sınırda kalır
		var corner := Vector2(4, 4)
		_touch(corner, true, 0)
		for k in 90:
			_drag_event(corner, 0)
			await _frames(1)
		_touch_end(corner)
		var bounds: Rect2 = game.plan["bounds"]
		_check(bounds.grow(2.0).has_point(game.sub.position), "%s: denizaltı sınırı aştı (%s)" % [prefix, game.sub.position])
		await _shot(prefix + "_05_kenarda")
		# Kayaya sürülen denizaltı kayanın içine girmez (mercan bahçesinde kaya yok)
		if not game.sea.garden:
			var rock: Vector2 = game.sea.site_rock()
			game.sub.position = rock + Vector2(0.0, -300.0)
			game.sub.velocity = Vector2.ZERO
			_touch(game.to_screen(rock), true, 0)
			for k in 120:
				_drag_event(game.to_screen(rock), 0)
				await _frames(1)
			_touch_end(game.to_screen(rock))
			var rel: Vector2 = (game.sub.position - rock) / Vector2(120.0, 96.0)
			_check(rel.length() > 1.2, "%s: denizaltı kayanın içine girdi" % prefix)
			_check(_kind() == Settings.Kind.STEER, "%s: kayada park etti" % prefix)
		# İkinci ipin yerinde kabuk sürprizi; görev sürer
		if game.job["decoy"] != "":
			var spot: Vector2 = game.plan["decoy"]
			# Görev yerinden geçmesin: kabuğun üstünden başla
			game.sub.position = spot + Vector2(0.0, -260.0)
			game.sub.velocity = Vector2.ZERO
			_touch(game.to_screen(spot), true, 0)
			for k in 400:
				_drag_event(game.to_screen(spot), 0)
				await _frames(1)
				if game._decoy_seen:
					break
			_touch_end(game.to_screen(spot))
			await _frames(30)
			_check(game._decoy_seen and game.sea.shell > 0.5, "%s: sürpriz kabuk çıkmadı" % prefix)
			_check(_kind() == Settings.Kind.STEER, "%s: sürprizde park etti" % prefix)
			await _shot(prefix + "_05_surpriz")
	# Görev yerine sür (parmak hep park noktasının ekrandaki yerinde)
	var goal: Vector2 = game.to_screen(game.plan["park"])
	_touch(goal, true, 0)
	for k in 900:
		if _kind() != Settings.Kind.STEER:
			break
		goal = game.to_screen(game.plan["park"])
		_drag_event(goal, 0)
		await _frames(1)
		if full and k == 40:
			await _shot(prefix + "_06_suruluyor")
	_touch_end(goal)
	await _wait_playing()
	_check(_kind() != Settings.Kind.STEER, "%s: görev yerinde park etmedi" % prefix)
	_check(game.sub.position.distance_to(game.plan["park"]) < 6.0, "%s: park yeri yanlış" % prefix)
	_check(game.sub.drift == Vector2.ZERO, "%s: park edince akıntı itiyor" % prefix)
	for mission in [game.job["mission"], game.job["second"]]:
		match mission:
			"ag":
				await _net_mission(prefix, full)
			"cop":
				await _litter_mission(prefix, full)
			"magara":
				await _cave_mission(prefix, full)
			"yavru":
				await _baby_mission(prefix, full)
			"sandik":
				await _chest_mission(prefix, full)
			"mercan":
				await _coral_mission(prefix, full)
	_check(game.state == game.State.CELEBRATING, "%s: kutlama başlamadı" % prefix)
	if full:
		await _frames(40)
		await _shot(prefix + "_10_kutlama")
	# Yüzeye çıkış ve sıradaki görev
	for k in 900:
		await process_frame
		if game.screen == "dock" and game.state == game.State.PLAYING:
			break
	_check(game.screen == "dock" and game.state == game.State.PLAYING, "%s: sıradaki görev başlamadı" % prefix)
	_check(game.camera < 5.0, "%s: kamera limana dönmedi" % prefix)
	_check(game.keepsakes.items.has(done_job["mission"]), "%s: görevin hatırası kabuk ipine asılmadı" % prefix)


func _choose_tool(prefix: String, full: bool) -> void:
	_check(_kind() == Settings.Kind.CHOOSE, "%s: alet seçme sırası gelmedi" % prefix)
	_check(not game.dive_button.active, "%s: alet takılmadan simit parladı" % prefix)
	await _frames(30)
	_check_hint(prefix + " alet")
	var shelf: Node2D = game.shelf
	var right: int = shelf.index_of(game._next_tool())
	_check(right >= 0, "%s: rafta doğru alet yok" % prefix)
	if full:
		await _shot(prefix + "_03_raf")
		# Aletsiz dalınmaz
		_tap(game.dive_button.global_position)
		await _frames(20)
		_check(game.screen == "dock", "%s: aletsiz dalındı" % prefix)
		# Boşluğa bırakılan alet rafa döner
		var home: Vector2 = shelf.homes[right]
		await _drag(shelf.tool_global(right), Vector2(game.plan["dive"].x + 150.0, 120.0), 15)
		await _frames(40)
		_check(shelf.items[right].position.distance_to(home) < 6.0, "%s: alet rafa dönmedi" % prefix)
		# Yanlış alet denizaltıdan rafa döner
		var wrong := -1
		for t in shelf.ids.size():
			if not shelf.ids[t] in game.job["tools"]:
				wrong = t
		await _drag(shelf.tool_global(wrong), game.sub.global_position, 15)
		await _frames(45)
		_check(_kind() == Settings.Kind.CHOOSE and game._mounted.is_empty(), "%s: yanlış alet takıldı" % prefix)
		_check(shelf.items[wrong].visible and shelf.items[wrong].position.distance_to(shelf.homes[wrong]) < 6.0, "%s: yanlış alet rafa dönmedi" % prefix)
	while _kind() == Settings.Kind.CHOOSE:
		right = shelf.index_of(game._next_tool())
		await _drag(shelf.tool_global(right), game.sub.global_position, 15)
		await _wait_playing()
		await _frames(5)
	_check(game._mounted.size() == game.job["tools"].size(), "%s: aletlerin hepsi takılmadı" % prefix)


func _cave_mission(prefix: String, full: bool) -> void:
	_check(_kind() == Settings.Kind.LIGHT, "%s: fener sırası gelmedi" % prefix)
	_check(game.sub.lantern_on and game.darkness.strength > 0.9, "%s: fener yanmadı / su loşlaşmadı" % prefix)
	var glows: Node2D = game.glows
	var count: int = glows.points.size()
	_check(count == game.job["count"] and count == game.bubble.dots, "%s: ışıltı sayısı balondakinden farklı" % prefix)
	_check_hint(prefix + " fener")
	for i in count:
		var p: Vector2 = glows.glow_global(i)
		_check(Rect2(Vector2(0, 120), game.get_viewport_rect().size - Vector2(0, 120)).has_point(p), "%s: %d. ışıltı ekranın dışında (%s)" % [prefix, i + 1, p])
	if full:
		await _shot(prefix + "_07_magara")
	for i in count:
		var p: Vector2 = glows.glow_global(i)
		_touch(p, true, 0)
		for k in 90:
			_drag_event(p, 0)
			await _frames(1)
			if glows.done[i]:
				break
		_touch_end(p)
		_check(glows.done[i], "%s: %d. ışıltı bulunmadı" % [prefix, i + 1])
		if full and i == 0:
			await _frames(10)
			await _shot(prefix + "_08_isilti")
	for k in 200:
		await process_frame
		if game.state == game.State.CELEBRATING:
			break
	_check(game.darkness.strength < 0.5, "%s: mağara aydınlanmadı" % prefix)


func _baby_mission(prefix: String, full: bool) -> void:
	_check(_kind() == Settings.Kind.PART, "%s: yosun sırası gelmedi" % prefix)
	_check(game.bubble.dots == 0 and game.bubble.heart, "%s: yavru balonu yanlış" % prefix)
	_check_hint(prefix + " yosun")
	var weeds: Node2D = game.weeds
	var hide: int = game.job["hide"]
	if full:
		await _shot(prefix + "_07_yosunlar")
		var wrong := 0 if hide != 0 else 1
		_tap(weeds.clump_global(wrong))
		await _until_arm_free()
		await _frames(20)
		_check(weeds.opened[wrong] > 0.5 and _kind() == Settings.Kind.PART, "%s: boş öbek aralanmadı / görev ilerledi" % prefix)
	_tap(weeds.clump_global(hide))
	await _until_arm_free()
	await _wait_playing()
	_check(_kind() == Settings.Kind.LEAD and game.following, "%s: yavru bulunmadı" % prefix)
	_check_hint(prefix + " anne")
	var right: int = game.job["mothers"].find(game.job["creature"])
	if full:
		await _frames(20)
		await _shot(prefix + "_08_yavru_buldu")
		var wrong := 0 if right != 0 else 1
		await _steer_to(wrong, 400)
		_check(game.state == game.State.PLAYING and _kind() == Settings.Kind.LEAD, "%s: yanlış annede kavuştu" % prefix)
		await _shot(prefix + "_09_yanlis_anne")
	await _steer_to(right, 600)
	for k in 200:
		await process_frame
		if game.state == game.State.CELEBRATING:
			break
	_check(game._reunited == right, "%s: yavru annesine kavuşmadı" % prefix)


# Parmağı hedefin ekrandaki yerinde tutar: denizaltı oraya gider (tepki ya da kavuşma olana dek)
func _steer_to(i: int, frames: int) -> void:
	var target: Node2D = game.mothers[i]
	_touch(target.global_position, true, 0)
	for k in frames:
		_drag_event(target.global_position, 0)
		await _frames(1)
		if game.state != game.State.PLAYING or game._mother_wait[i] > 0.0:
			break
	_touch_end(target.global_position)
	await _frames(10)


func _until_arm_free() -> void:
	await _frames(3)
	for k in 200:
		if not game.sub.arm_busy():
			return
		await process_frame


func _chest_mission(prefix: String, full: bool) -> void:
	_check(_kind() == Settings.Kind.DIG, "%s: kazma sırası gelmedi" % prefix)
	var chest: Node2D = game.chest
	_check(chest.piles == game.job["count"] and chest.piles == game.bubble.dots, "%s: yığın sayısı balondakinden farklı" % prefix)
	_check_hint(prefix + " kaz")
	if full:
		await _shot(prefix + "_07_sandik")
	for i in game.job["count"]:
		_tap(chest.pile_global())
		await _until_arm_free()
		if full and i == 0:
			await _shot(prefix + "_08_kazildi")
	await _wait_playing()
	_check(_kind() == Settings.Kind.INFLATE and chest.attached, "%s: balon bağlanmadı" % prefix)
	_check_hint(prefix + " şişir")
	var at: Vector2 = game.to_screen(chest.position + chest.balloon_center())
	if full:
		_touch(at, true, 0)
		await _frames(30)
		_touch_end(at)
		await _frames(10)
		_check(chest.fill > 0.2 and chest.fill < 0.6 and chest.rise == 0.0, "%s: kısa basış yanlış (%.2f)" % [prefix, chest.fill])
		await _shot(prefix + "_09_balon")
	_touch(at, true, 0)
	for k in 200:
		await process_frame
		if game.state != game.State.PLAYING:
			break
	_touch_end(at)
	for k in 200:
		await process_frame
		if game.state == game.State.CELEBRATING:
			break
	_check(chest.rise > Settings.CHEST_RISE * 0.9 and chest.opened > 0.9, "%s: sandık yükselip açılmadı" % prefix)


func _litter_mission(prefix: String, full: bool) -> void:
	_check(_kind() == Settings.Kind.GRAB, "%s: çöp sırası gelmedi" % prefix)
	_check_hint(prefix + " çöp")
	var litter: Node2D = game.litter
	_check(litter.visible, "%s: çöpler görünmüyor" % prefix)
	var count: int = litter.items.size()
	var shown: int = game.bubble.dots if game.job["mission"] == "cop" else game.bubble.second_dots
	_check(count == game.job["litter"].size() and count == shown, "%s: çöp sayısı balondakinden farklı" % prefix)
	_check(game.sea.bloom < 0.01, "%s: mercanlar baştan renkli" % prefix)
	if full:
		await _shot(prefix + "_07_copler")
		_tap(game.to_screen(game.plan["site"]) + Vector2(-200, -260))
		await _frames(30)
		_check(litter.remaining() == count, "%s: boşluğa dokununca çöp alındı" % prefix)
	for i in count:
		_tap(litter.item_global(i))
		await _frames(30)
		if full and i == 0:
			await _shot(prefix + "_08_cop_tasiniyor")
		for k in 200:
			await process_frame
			if not game.sub.arm_busy():
				break
		_check(litter.taken[i] and not litter.items[i].visible, "%s: %d. çöp sepete girmedi" % [prefix, i + 1])
		if i < count - 1:
			_check_hint(prefix + " çöp %d" % (i + 1))
	_check(game.sub.basket_colors.size() == count, "%s: sepetteki çöp sayısı yanlış" % prefix)
	for k in 200:
		await process_frame
		if game.state == game.State.CELEBRATING:
			break
	await _frames(80)
	_check(game.sea.bloom > 0.5 and game.sea.fish > 0.5, "%s: mercanlar renklenmedi / balıklar gelmedi" % prefix)


func _coral_mission(prefix: String, full: bool) -> void:
	_check(_kind() == Settings.Kind.PLANT, "%s: mercan sırası gelmedi" % prefix)
	_check_hint(prefix + " mercan")
	var corals: Node2D = game.corals
	var count: int = corals.pieces.size()
	_check(corals.visible and count == game.job["count"] and count == game.bubble.dots, "%s: mercan sayısı balondakinden farklı" % prefix)
	_check(game.sea.bloom < 0.01, "%s: bahçe baştan renkli" % prefix)
	for i in count:
		var p: Vector2 = corals.piece_global(i)
		_check(p.x > 40.0 and p.x < game._view.x - 40.0 and p.y < game._view.y, "%s: yavru mercan ekran dışında (%s)" % [prefix, p])
		var b: Vector2 = corals.bed_global(i)
		_check(b.x > 40.0 and b.x < game._view.x - 40.0 and b.y < game._view.y, "%s: yuva ekran dışında (%s)" % [prefix, b])
	if full:
		await _shot(prefix + "_07_mercanlar")
		# Boşluğa bırakılan yavru yerine döner
		var home: Vector2 = corals.pieces[0].position
		await _drag(corals.piece_global(0), game.to_screen(game.plan["site"]) + Vector2(0, -300), 15)
		await _frames(40)
		_check(corals.remaining() == count and corals.pieces[0].position.distance_to(home) < 4.0, "%s: boşluğa bırakılan mercan dönmedi" % prefix)
		# Yanlış renkteki yuvaya oturmaz
		if count >= 2:
			var wrong := -1
			for j in count:
				if corals.bed_ids[j] != corals.ids[0]:
					wrong = j
			await _drag(corals.piece_global(0), corals.bed_global(wrong) + Vector2(0, 30), 15)
			await _frames(40)
			_check(corals.remaining() == count and not corals.filled[wrong], "%s: yanlış yuvaya oturdu" % prefix)
			_check(game.bubble.scale.x < 0.7, "%s: denizde balon büyüdü" % prefix)
	for i in count:
		var bed: int = corals.matching_bed(i)
		await _drag(corals.piece_global(i), corals.bed_global(bed) + Vector2(0, 30), 15)
		await _frames(30)
		if full and i == 0:
			await _shot(prefix + "_08_mercan_oturdu")
		_check(corals.planted[i] == bed and corals.filled[bed], "%s: %d. mercan oturmadı" % [prefix, i + 1])
		if i < count - 1:
			_check_hint(prefix + " mercan %d" % (i + 1))
	for k in 200:
		await process_frame
		if game.state == game.State.CELEBRATING:
			break
	await _frames(80)
	_check(game.sea.bloom > 0.5 and game.sea.fish > 0.5, "%s: bahçe renklenmedi / balıklar gelmedi" % prefix)


func _net_mission(prefix: String, full: bool) -> void:
	_check(_kind() == Settings.Kind.CUT, "%s: düğüm sırası gelmedi" % prefix)
	_check_hint(prefix + " kes")
	var net: Node2D = game.net
	if full:
		await _shot(prefix + "_07_gorev_yeri")
		var before: int = net.remaining()
		_tap(game.to_screen(game.plan["site"]) + Vector2(0, -game.plan["creature"] * 1.3))
		await _frames(30)
		_tap(game.creature.global_position)
		await _frames(30)
		_check(net.remaining() == before, "%s: boşluğa / canlıya dokununca düğüm kesildi" % prefix)
	var count: int = net.knots.size()
	_check(count == game.job["count"] and count == game.bubble.dots, "%s: düğüm sayısı balondakinden farklı" % prefix)
	for i in count:
		_tap(net.knot_global(i))
		for k in 120:
			await process_frame
			if not game.sub.arm_busy():
				break
		_check(net.cut[i], "%s: %d. düğüm kesilmedi" % [prefix, i + 1])
		if full and i == 0:
			await _shot(prefix + "_08_kesildi")
	await _wait_playing()
	_check(_kind() == Settings.Kind.GRAB and net.fallen >= 1.0, "%s: ağ dibe düşmedi" % prefix)
	_check_hint(prefix + " ağı al")
	if full:
		await _shot(prefix + "_09_ag_dustu")
		_tap(net.pile_global() + Vector2(0, -260))
		await _frames(30)
		_check(not net.taken, "%s: uzağa dokununca ağ alındı" % prefix)
	_tap(net.pile_global())
	for k in 200:
		await process_frame
		if game.state == game.State.CELEBRATING or (game.sub.carrying and game.state == game.State.PLAYING):
			break
	_check(net.taken and game.sub.carrying, "%s: ağ sepete alınmadı" % prefix)


# Günler: günün son dalışı bitince gün sonu ve ertesi gün (kayıt); son günde F9 → final; sonsuz dalış
func _play_days() -> void:
	await _wait_playing()
	var before: int = game.day
	_check(before > START_DAY, "test günleri ilerlemedi (gün %d)" % before)
	_check(game.stars.is_done(START_DAY) and not game.stars.is_done(before), "gün yıldızları yanlış")
	game.served = Settings.DAY_DIVES - 1
	game.next_mission = "cop"
	game._new_mission()
	_own_day = true
	await _play_mission("10", false)
	_own_day = false
	_check(game.day == before + 1 and game.stars.is_done(before) and game.served == 0, "gün sonunda ertesi gün başlamadı (gün %d)" % game.day)
	var config := ConfigFile.new()
	_check(config.load(SAVES[0]) == OK and int(config.get_value("ilerleme", "gun", -1)) == game.day, "gün kaydedilmedi")
	_check(game.job == game.day_jobs[0], "ertesi günün ilk dalışı gelmedi")
	# Son gün: F9 kısayolu günü bitirir, gün sonu, final ve ortak final ekranı
	game._start_day(Settings.DAYS.size() - 1, false)
	await _wait_playing()
	game._dev_finish_day()
	await _frames(100)
	_check(game.state == game.State.CELEBRATING and game.screen == "dock", "F9 günü bitirmedi")
	await _shot("11_gun_sonu")
	var screen: Node = null
	for k in 900:
		await process_frame
		for child in root.get_children():
			if child is OyunBitti:
				screen = child
		if screen:
			break
	_check(screen != null and OyunBitti.tamamlandi_mi("hayvan_denizaltisi"), "final ekranı açılmadı / oyun tamamlanmadı")
	if screen == null:
		return
	await _frames(240)
	await _shot("12_final")
	screen._ayar["sonsuz"].call()
	screen.queue_free()
	await _wait_playing()
	_check(game.endless and game.screen == "dock" and game.stars.current == Settings.DAYS.size(), "sonsuz dalış başlamadı")
	config = ConfigFile.new()
	config.load(SAVES[0])
	_check(int(config.get_value("ilerleme", "gun", -1)) == Settings.DAYS.size() - 1, "sonsuz dalış günü kaydetti")


# Limanda albüm düğmesi albümü açar; çekilmiş fotoğrafa dokununca kapanmaz; dışarı dokununca kapanır
func _album_test() -> void:
	await _wait_playing()
	var album: Node2D = game.album
	_check(album.photos.size() > 0, "albümde fotoğraf yok")
	_tap(album.button_center)
	await _frames(30)
	_check(album.shown, "albüm açılmadı")
	_check(game._ipucu().is_empty(), "albüm açıkken ipucu eli")
	await _shot("13_album")
	var i: int = Settings.ALBUM.find(album.photos.keys()[0])
	_tap(album.cell_center(i))
	await _frames(20)
	_check(album.shown, "fotoğrafa dokununca albüm kapandı")
	_tap(Vector2(game._view.x * 0.5, 12.0))
	await _frames(20)
	_check(not album.shown and game.state == game.State.PLAYING, "dışarı dokununca albüm kapanmadı")
	var saved := ConfigFile.new()
	saved.load(SAVES[0])
	_check((saved.get_value("raf", "kabuklar", []) as Array).size() == game.keepsakes.items.size(), "kabuk ipi kaydedilmedi")
	await _shot("14_kabuk_ipi")


func _back_from_sea() -> void:
	await _wait_playing()
	await _drag(game.captain.center_global(), game.sub.hatch_global(), 15)
	await _wait_playing()
	await _frames(30)
	while _kind() == Settings.Kind.CHOOSE:
		await _drag(game.shelf.tool_global(game.shelf.index_of(game._next_tool())), game.sub.global_position, 15)
		await _wait_playing()
		await _frames(5)
	_tap(game.dive_button.global_position)
	for k in 300:
		await process_frame
		if game.screen == "sea" and game.state == game.State.PLAYING:
			break
	_check(game.screen == "sea", "geri testi: dalınmadı")
	var button: Control = game.back_button
	var center := button.global_position + button.size / 2.0
	_tap(center)
	await _frames(25)
	_tap(center)
	for k in 300:
		if game.screen == "dock" and game.state == game.State.PLAYING:
			break
		await process_frame
	_check(game.screen == "dock" and current_scene == game, "denizde geri limana dönmedi")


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


func _wait_playing() -> void:
	for k in 900:
		if game.state == game.State.PLAYING:
			return
		await process_frame
	_check(false, "oyun oynanır duruma gelmedi (durum %d)" % game.state)


# Parmağı from'dan to'ya sürükler; hold: bırakmaz (sonra _touch_end)
func _drag(from: Vector2, to: Vector2, steps: int = 20, hold: bool = false) -> void:
	_touch(from, true, 0)
	await _frames(2)
	for k in steps:
		_drag_event(from.lerp(to, (k + 1) / float(steps)), 0)
		await _frames(1)
	if not hold:
		_touch(to, false, 0)


func _touch_end(pos: Vector2) -> void:
	_touch(pos, false, 0)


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
