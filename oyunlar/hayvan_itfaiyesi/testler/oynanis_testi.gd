extends SceneTree
# Hayvan İtfaiyesi oynanış testi (pencereli). Proje kökünden:
#   godot --path . --fixed-fps 60 --resolution 1280x720 -s res://oyunlar/hayvan_itfaiyesi/testler/oynanis_testi.gd -- <klasör>
# Oyun henüz menüde olmadığı için menü açıldıktan sonra SahneGecis ile açılır. Denetler:
#   - ayarlar.gd problems() boş; ekran yatay; alarmda çağrı balonu açılır, itfaiyeci direkten kayar; ilk açılışta
#     ipucu eli görünür, her adımda bir hareket gösterir;
#   - boşluğa bırakılan takım askıya döner, itfaiyeci giyinmez; itfaiyeciye bırakılan takım giyilir, itfaiyeci araca
#     biner; siren düğmesinin dışına dokunmak işe yaramaz; sirene dokununca araç gider, olay yeri açılır;
#   - merdivenin ucundan uzak dokunuş merdiveni tutmaz; ucu tutup sürükleyince merdiven döner ve uzar (sınırlarda
#     kalır, bölüm sınırlarında klak); dalın yanına gelince oturur; hayvana dokununca sepete atlar; merdiven araca
#     inince hayvan sahibine koşar, kutlama; araç istasyona döner, sıradaki çağrı gelir;
#   - yanan çöp kutusu: itfaiyeci lansla iner; boşluğa bırakılan hortum yerine kayar, musluğa bırakılan takılır;
#     pompa kolu çekildikçe depo dolar, dolunca sıkma sırası gelir; basılı tutunca su akar, depo boşalır; boşluğa sıkılan
#     su alev söndürmez; alevlere sıkınca hepsi söner, dumana döner; depo biterse pompa parlar ve yeniden doldurulur;
#     fana dokununca duman dağılır, kutlama, sıradaki çağrı;
#   - çöp kutusunda yanlış renkteki musluğa götürülen hortum takılmaz, yerine kayar;
#   - pencerede duman: balonda kat noktaları ve fener rozeti; giyinince rafta aletler çıkar, yanlış alet geri çevrilir,
#     fener alınınca itfaiyeci araca biner; merdiven evin duvarını geçmez; ucu yanan katın penceresine oturur,
#     pencereye dokununca açılır, su topuyla alevler söner, hayvan pencerede belirir, sepete atlar, merdiven iner;
#   - çatıda mahsur: merdiven çatının eteğine oturur, hayvan sepete atlar, merdiven iner;
#   - kavşak: balonda çağıranın evi; yanlış levhaya dokununca araç tur atıp kavşağa döner, doğrusunda olay yeri;
#   - su basmış bodrum: hortum lomboza takılır, pompalandıkça su çekilir, eşyalar ipin dışına bırakılınca geri döner,
#     ipe bırakılınca mandala asılır; hepsi asılınca kutlama;
#   - köprüde kurtarma: ağ / halat seçilir, ipin ucu hayvana inince tutunur, yukarı çekilince köprüye çıkar, sahibine
#     koşar;
#   - iki olaylı çağrı: balonda iki simge; ilk olaydan sonra araç istasyona dönmeden ikinci olaya gider;
#   - cagri.gd: yüzlerce rastgele (tek ve iki olaylı) çağrı problems() boş; adımlar olaya uygun (aletli olayda seçim,
#     kavşaklıda kavşak adımı);
#   - günler: her günün çağrıları kurallara uygun (yeni olay ilk ve tek başına, çağıranlar farklı, itfaiyeci aynı);
#     günün son çağrısı bitince gün sonu, yıldız dolar, ertesi gün başlar ve kaydedilir; son günde F9 → final ekranı,
#     oyun tamamlandı; sonsuz itfaiye başlar (kayıt değişmez);
#   - albüm ve pano: kutlamada çağıranın o olaydaki rozeti albüme, fotoğraf panoya gelir ve kaydedilir; albüm düğmesi
#     albümü açar, kazanılmış rozete dokunulur, kaydırınca sayfa çevrilir, geri düğmesi albümü kapatır (oyun sürer);
#   - olay yerinde çift dokunuşlu geri istasyona döner (yeni çağrı); istasyonda ana menüye.
# <klasör> içine ekran görüntüleri kaydeder. Kullanıcının kayıtları yedeklenip geri yazılır.

const Settings := preload("res://oyunlar/hayvan_itfaiyesi/ayarlar.gd")
const Call := preload("res://oyunlar/hayvan_itfaiyesi/cagri.gd")
const GAME_SCENE := "res://oyunlar/hayvan_itfaiyesi/hayvan_itfaiyesi.tscn"
const MENU_SCENE := "res://ana_menu/ana_menu.tscn"
const SAVES := ["user://hayvan_itfaiyesi.cfg", "user://ipucu_eli.cfg", "user://oyun_bitti.cfg",
	"user://hayvan_itfaiyesi.cfg.bak", "user://oyun_bitti.cfg.bak"]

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
	DirAccess.make_dir_recursive_absolute(out)
	for path in SAVES:
		if FileAccess.file_exists(path):
			_backups[path] = FileAccess.get_file_as_bytes(path)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(Settings.problems().is_empty(), "ayarlar: %s" % ", ".join(Settings.problems()))
	_check_calls()
	await _open()
	if game != null:
		_check(root.content_scale_size == Vector2i(1280, 720), "ekran yatay değil: %s" % root.content_scale_size)
		game.next_incident = "agac"
		game._new_call()
		await _wait_hint("01_ipucu")
		var first_caller: String = game.caller_id
		await _play_call("1", true)
		await _check_album(first_caller)
		game.next_incident = "cop"
		game._new_call()
		await _play_call("2", true)
		game.next_incident = "cop"
		game._new_call()
		await _play_call("3", false)
		game.next_incident = "pencere"
		game._new_call()
		await _play_call("4", true)
		game.next_incident = "cati"
		game._new_call()
		await _play_call("5", true)
		game.next_incident = "pencere"
		game._new_call()
		await _play_call("6", false)
		game.next_incident = "agac"
		game._new_call()
		await _play_call("7", false)
		game.next_incident = "bodrum"
		game._new_call()
		await _play_call("8", true)
		game.next_incident = "kopru"
		game._new_call()
		await _play_call("9", true)
		game.next_pair = ["pencere", "agac"]
		game._new_call()
		await _play_call("10", false)
		game.next_pair = ["kopru", "cop"]
		game._new_call()
		await _play_call("11", false)
		await _play_days()
		await _back_from_scene()
		await _back_to_menu()
	_finish()


# cagri.gd: rastgele çağrılar kurallara uygun, adımlar olaya uygun
func _check_calls() -> void:
	for k in 400:
		var incident: String = Settings.INCIDENT_ORDER[k % Settings.INCIDENT_ORDER.size()]
		var job := Call.make(incident)
		for problem in Call.problems(job):
			_check(false, "çağrı (%s): %s" % [incident, problem])
		var steps := Call.steps(job)
		var has_choice := steps.any(func(x: Dictionary) -> bool: return x["kind"] == Settings.Kind.CHOOSE)
		_check(has_choice == (job["tool"] != ""), "çağrı (%s): alet seçimi adımı yanlış" % incident)
		var has_route := steps.any(func(x: Dictionary) -> bool: return x["kind"] == Settings.Kind.ROUTE)
		_check(has_route == (job["route"] != ""), "çağrı (%s): kavşak adımı yanlış" % incident)
	for k in 300:
		var pair: Array = Settings.DOUBLE_PAIRS[k % Settings.DOUBLE_PAIRS.size()]
		var job := Call.make_double(pair)
		for problem in Call.problems(job):
			_check(false, "iki olaylı çağrı (%s): %s" % [pair, problem])
		_check(Call.incidents(job) == pair, "iki olaylı çağrının olayları yanlış: %s" % [pair])
	# Günler: her gün 30 kez üretilir (sonsuz dahil)
	for d in Settings.DAYS.size() + 1:
		var endless := d == Settings.DAYS.size()
		var info := Settings.day_info(d, endless)
		for k in 30:
			var jobs := Call.make_day(d, endless)
			_check(jobs.size() == Settings.DAY_CALLS, "%d. gün: çağrı sayısı yanlış" % (d + 1))
			var callers: Array = []
			for i in jobs.size():
				var job: Dictionary = jobs[i]
				for problem in Call.problems(job):
					_check(false, "%d. gün çağrısı: %s" % [d + 1, problem])
				_check(job["crew"] == jobs[0]["crew"], "%d. gün: itfaiyeci değişti" % (d + 1))
				for id in Call.incidents(job):
					_check(id in info["incidents"], "%d. gün: günde olmayan olay geldi: %s" % [d + 1, id])
				if info["new"] != "":
					_check((i == 0) == (job["incident"] == info["new"]) or (i > 0 and not job.has("next")), "%d. gün: yeni olay ilk çağrı değil" % (d + 1))
					_check(not job.has("next") or not info["new"] in Call.incidents(job), "%d. gün: yeni olay tek başına gelmedi" % (d + 1))
				_check(job.has("next") == false or float(info["level"]["double"]) > 0.0, "%d. gün: iki olaylı çağrı erken geldi" % (d + 1))
				_check((job["route"] != "") == bool(info["level"]["route"]), "%d. gün: kavşak ayarı uyulmadı" % (d + 1))
				callers.append(job["caller"])
				if job.has("next"):
					callers.append(job["next"]["caller"])
			for c in callers:
				_check(callers.count(c) == 1, "%d. gün: %s iki kez çağırdı" % [d + 1, c])


func _finish() -> void:
	for path in SAVES:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		if _backups.has(path):
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_buffer(_backups[path])
			file.close()
	print("hayvan_itfaiyesi oynanis_testi: " + ("TAMAM" if _fails == 0 else "%d hata" % _fails))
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
	if current_scene and current_scene.has_method("_new_call"):
		game = current_scene
	else:
		_check(false, "oyun script'i yüklenemedi")


# Bir çağrı baştan sona: giyin, siren, merdiven, kurtar, indir; full: yanlış hareketler ve ekran görüntüleri
func _play_call(prefix: String, full: bool) -> void:
	await _wait_playing()
	_check(game.screen == "station" and game.bubble.shown, "%s: istasyonda çağrı balonu açık değil" % prefix)
	_check(is_instance_valid(game.firefighter) and absf(game.firefighter.position.y - game.plan["floor_y"]) < 1.0, "%s: itfaiyeci direkten inmedi (%s)" % [prefix, game.firefighter.position if is_instance_valid(game.firefighter) else "yok"])
	_check_hint(prefix + " giyinme")
	if game.job.has("next") or game.job["route"] != "" and prefix == "10":
		await _frames(20)
		await _shot(prefix + "_00_balon")
	if full:
		await _shot(prefix + "_01_istasyon")
		# Boşluğa bırakılan takım askıya döner
		await _drag(game.gear.global_position, game.plan["siren"] + Vector2(0, -200))
		await _frames(40)
		_check(not game.firefighter.dressed and game.gear.global_position.distance_to(game.plan["gear"]) < 4.0, "%s: boşluğa bırakılan takım askıya dönmedi" % prefix)
	await _drag(game.gear.global_position, game.firefighter.center_global() + Vector2(0, 30), 30, full)
	if full:
		await _shot(prefix + "_02_suruklenen_takim")
	_touch_end(game.firefighter.center_global() + Vector2(0, 30))
	await _frames(20)
	_check(is_instance_valid(game.firefighter) and game.firefighter.dressed, "%s: itfaiyeci giyinmedi" % prefix)
	if full:
		await _frames(20)
		await _shot(prefix + "_03_giyindi")
	await _wait_playing()
	if game.job["tool"] != "":
		await _choose_tool(prefix, full)
	_check(game.firefighter == null and not game.truck.cab_empty, "%s: itfaiyeci araca binmedi" % prefix)
	_check(int(game._current()["kind"]) == Settings.Kind.SIREN and game.siren_button.active, "%s: siren sırası gelmedi" % prefix)
	_check_hint(prefix + " siren")
	if full:
		_tap(game.siren_button.global_position + Vector2(-game.siren_button.radius * 3.0, 0))
		await _frames(10)
		_check(game.state == game.State.PLAYING, "%s: siren düğmesinin dışı sireni çaldı" % prefix)
		await _shot(prefix + "_04_siren")
	_tap(game.siren_button.global_position)
	await _frames(30)
	_check(game.truck.siren, "%s: siren yanmadı" % prefix)
	if full:
		await _frames(30)
		await _shot(prefix + "_05_yola_cikti")
	await _wait_playing()
	var double: bool = game.job.has("next")
	if double:
		_check(game.bubble._icons[1].visible, "%s: balonda ikinci olay simgesi yok" % prefix)
	if game.screen == "road":
		await _play_road(prefix, full)
	await _play_incident(prefix, full)
	if double:
		var second: String = game.job["next"]["incident"]
		for k in 900:
			if game.screen == "scene" and game.incident == second and game.state == game.State.PLAYING:
				break
			await process_frame
		_check(game.incident == second and game.screen == "scene", "%s: ikinci olaya gidilmedi" % prefix)
		await _shot(prefix + "_11_ikinci_olay")
		await _play_incident(prefix + "b", false)
	for k in 1400:
		if game.screen == "station" and game.state == game.State.PLAYING:
			break
		await process_frame
	_check(game.screen == "station" and game.step == 0, "%s: sıradaki çağrı gelmedi" % prefix)


# Olay yerinde: olayın adımları ve kutlama
func _play_incident(prefix: String, full: bool) -> void:
	await _wait_playing()
	_check(game.truck.global_position.distance_to(game._scene_truck()) < 2.0, "%s: araç olay yerinde durmadı" % prefix)
	match game.incident:
		"cop":
			await _play_bin(prefix, full)
		"pencere":
			await _play_window(prefix, full)
		"bodrum":
			await _play_cellar(prefix, full)
		"kopru":
			await _play_bridge(prefix, full)
		_:
			await _play_tree(prefix, full)
	for k in 300:
		if game.state == game.State.CELEBRATING:
			break
		await process_frame
	_check(game.state == game.State.CELEBRATING, "%s: kutlama başlamadı" % prefix)
	if full:
		await _frames(40)
		await _shot(prefix + "_10_kutlama")


# Kavşak: balonda ev rengi; yanlış levha araç tur atıp döner (full), doğrusu olay yerine
func _play_road(prefix: String, full: bool) -> void:
	_check(int(game._current()["kind"]) == Settings.Kind.ROUTE, "%s: kavşak sırası gelmedi" % prefix)
	_check(game.bubble.shown and game.bubble.house == Settings.ROUTE_COLORS[game.job["route"]], "%s: balonda ev rengi yok" % prefix)
	_check_hint(prefix + " kavşak")
	var right: int = game.job["routes"].find(game.job["route"])
	if full:
		await _frames(20)
		await _shot(prefix + "_05b_kavsak")
		_tap(game.background.sign_rect(1 - right).get_center())
		await _frames(30)
		_check(game.state != game.State.PLAYING, "%s: yanlış levha aracı yürütmedi" % prefix)
		await _wait_playing()
		_check(game.screen == "road" and int(game._current()["kind"]) == Settings.Kind.ROUTE, "%s: yanlış yoldan kavşağa dönülmedi" % prefix)
	_tap(game.background.sign_rect(right).get_center())
	if full:
		await _frames(45)
		await _shot(prefix + "_05c_dogru_yol")
	for k in 600:
		if game.screen == "scene" and game.state == game.State.PLAYING:
			break
		await process_frame
	_check(game.screen == "scene", "%s: doğru levhadan olay yerine gidilmedi" % prefix)


# Su basmış bodrum: hortumu lomboza tak, pompala, eşyaları ipe as
func _play_cellar(prefix: String, full: bool) -> void:
	_check(game.item_layer.get_child_count() == Settings.ITEMS.size() and game.background.flood >= 1.0, "%s: bodrum açılmadı" % prefix)
	_check(int(game._current()["kind"]) == Settings.Kind.CONNECT, "%s: hortum sırası gelmedi" % prefix)
	_check_hint(prefix + " lomboz")
	var goal: Vector2 = game.background.suction_point()
	if full:
		await _shot(prefix + "_06_bodrum")
		await _drag(game.hose.supply_end, game._hose_rest() + Vector2(80, -240))
		await _frames(30)
		_check(not game.hose.connected, "%s: boşluğa bırakılan hortum takıldı" % prefix)
	await _drag(game.hose.supply_end, goal, 30, true)
	await _frames(5)
	_touch_end(goal)
	_check(game.hose.connected, "%s: hortum lomboza takılmadı" % prefix)
	await _wait_playing()
	_check(int(game._current()["kind"]) == Settings.Kind.PUMP, "%s: pompa sırası gelmedi" % prefix)
	await _pump_full(prefix, full)
	_check(game.background.flood <= 0.01, "%s: bodrumun suyu çekilmedi (%.2f)" % [prefix, game.background.flood])
	await _wait_playing()
	_check(int(game._current()["kind"]) == Settings.Kind.HANG, "%s: asma sırası gelmedi" % prefix)
	_check_hint(prefix + " as")
	if full:
		await _shot(prefix + "_07_su_cekildi")
		var item: Node2D = game._loose[0]
		var home: Vector2 = item.home
		await _drag(item.global_position, item.global_position + Vector2(-60, -60), 20)
		await _frames(40)
		_check(item in game._loose and item.position.distance_to(home) < 4.0, "%s: ipin dışına bırakılan eşya geri dönmedi" % prefix)
	var count: int = game._loose.size()
	for k in count:
		var item: Node2D = game._loose[0]
		var spot: Vector2 = game._peg_spot(item)
		await _drag(item.global_position, spot, 30, true)
		await _frames(10)
		if full and k == 0:
			await _shot(prefix + "_08_esya")
		_touch_end(spot)
		await _frames(20)
		_check(not item in game._loose, "%s: eşya ipe asılmadı" % prefix)
	if full:
		await _frames(10)
		await _shot(prefix + "_09_ipte")


# Köprüde kurtarma: ipi hayvana indir, tutununca yukarı çek
func _play_bridge(prefix: String, full: bool) -> void:
	var rope: Node2D = game.rope
	_check(rope.visible and rope.tool == game.job["tool"] and is_instance_valid(game.pet), "%s: köprü açılmadı" % prefix)
	_check(int(game._current()["kind"]) == Settings.Kind.DRAG, "%s: ip sırası gelmedi" % prefix)
	_check_hint(prefix + " ip")
	if full:
		await _shot(prefix + "_06_kopru")
		var far: Vector2 = rope.end + Vector2(-Settings.GRAB_REACH - 80.0, 0)
		var before: Vector2 = rope.end
		await _drag(far, far + Vector2(0, 200))
		await _frames(10)
		_check(rope.end.distance_to(before) < 2.0, "%s: uzaktan dokunuş ipi oynattı" % prefix)
	var grip: Vector2 = game._pet_grip()
	await _drag(rope.end, grip, 40, true)
	await _frames(5)
	_touch_end(grip)
	_check(String(game._current()["target"]) == "lift", "%s: hayvan ipe tutunmadı" % prefix)
	await _wait_playing()
	_check_hint(prefix + " çek")
	if full:
		await _shot(prefix + "_07_tutundu")
	var top: Vector2 = Vector2(rope.end.x, float(game.plan["deck_y"]) - 90.0)
	var start: Vector2 = rope.end
	_touch(start, true, 0)
	await _frames(2)
	for k in 40:
		_drag_event(start.lerp(top, (k + 1) / 40.0), 0)
		await _frames(1)
		if full and k == 20:
			await _shot(prefix + "_08_cekiliyor")
	_touch_end(top)
	for k in 200:
		if game.state == game.State.CELEBRATING:
			break
		await process_frame
	_check(absf(game.pet.position.y - game.plan["floor_y"]) < 2.0 and game.pet.position.distance_to(game.caller.position) < game.caller.size, "%s: hayvan sahibine koşmadı" % prefix)


func _play_tree(prefix: String, full: bool) -> void:
	_check(game.screen == "scene" and is_instance_valid(game.pet) and is_instance_valid(game.rider), "%s: olay yeri açılmadı" % prefix)
	var ladder: Node2D = game.ladder
	if full:
		await _shot(prefix + "_06_olay_yeri")
		# Uçtan uzak dokunuş merdiveni tutmaz
		var far: Vector2 = ladder.tip_global() + Vector2(0, Settings.GRAB_REACH + 60.0)
		var before: Vector2 = ladder.tip_global()
		await _drag(far, far + Vector2(200, -200))
		await _frames(20)
		_check(ladder.tip_global().distance_to(before) < 2.0, "%s: uçtan uzak dokunuş merdiveni oynattı" % prefix)
		# Sınırların ötesine çekilen merdiven sınırda kalır
		await _drag(ladder.tip_global(), ladder.global_position + Vector2(-400, -900), 30, true)
		await _frames(30)
		var reach: float = ladder.tip_global().distance_to(ladder.global_position)
		_check(reach <= ladder.max_extent() + 2.0 and ladder.angle >= Settings.LADDER_ANGLE.x - 0.5, "%s: merdiven sınırı aştı (boy %.0f, açı %.1f)" % [prefix, reach, ladder.angle])
		await _shot(prefix + "_07_merdiven_uzun")
		_touch_end(ladder.global_position + Vector2(-400, -900))
		await _frames(10)
		_check(int(game._current()["kind"]) == Settings.Kind.EXTEND, "%s: merdiven sınırdayken yanlışlıkla oturdu" % prefix)
	if full and game.incident == "cati":
		await _check_wall(prefix)
	await _ladder_to_goal(prefix, full)
	await _take_pet_home(prefix, full)


# Merdiven evin duvarını geçmez (ucu duvara doğru çekilince duvarın önünde durur)
func _check_wall(prefix: String) -> void:
	var ladder: Node2D = game.ladder
	var inside: Vector2 = Vector2(game.ladder.wall_x + 260.0, game._ladder_goal().y)
	await _drag(ladder.tip_global(), inside, 30, true)
	await _frames(30)
	_check(ladder.tip_global().x <= ladder.wall_x + 1.0, "%s: merdiven duvarı geçti (%.0f > %.0f)" % [prefix, ladder.tip_global().x, ladder.wall_x])
	await _shot(prefix + "_07_duvar")
	_touch_end(inside)
	await _frames(10)


# Merdiveni kurtarma noktasına götürür (full: uzaktan dokunuş ve sınır denetimi)
func _ladder_to_goal(prefix: String, full: bool) -> void:
	_check_hint(prefix + " merdiven")
	var ladder: Node2D = game.ladder
	var goal: Vector2 = game._ladder_goal()
	await _drag(ladder.tip_global(), goal, 40, true)
	await _frames(30)
	_touch_end(goal)
	_check(int(game._current()["kind"]) == Settings.Kind.TAP, "%s: merdiven kurtarma noktasına oturmadı" % prefix)


# Hayvana dokun (sepete atlar), merdiveni indir
func _take_pet_home(prefix: String, full: bool) -> void:
	var ladder: Node2D = game.ladder
	await _wait_playing()
	_check_hint(prefix + " kurtar")
	if full:
		await _shot(prefix + "_08_merdiven_dalda")
		_tap(game.caller.center_global())
		await _frames(10)
		_check(game.pet.get_parent() == game.animals, "%s: sahibine dokununca hayvan atladı" % prefix)
	_tap(game.pet.center_global())
	await _wait_playing()
	_check(game.pet.get_parent() == ladder.inside, "%s: hayvan sepete girmedi" % prefix)
	_check(String(game._current()["target"]) == "home", "%s: indirme sırası gelmedi" % prefix)
	_check_hint(prefix + " indir")
	if full:
		await _shot(prefix + "_09_sepette")
	var home: Vector2 = ladder.rest_tip_global()
	await _drag(ladder.tip_global(), home, 40, true)
	await _frames(30)
	_touch_end(home)
	for k in 200:
		if game.state == game.State.CELEBRATING:
			break
		await process_frame
	_check(game.pet.get_parent() == game.animals and absf(game.pet.position.y - game.plan["floor_y"]) < 2.0, "%s: hayvan sahibinin yanına inmedi" % prefix)


# Pencerede duman: merdiveni kata uzat, pencereyi aç, sık, hayvanı al, indir
func _play_window(prefix: String, full: bool) -> void:
	_check(game.screen == "scene" and is_instance_valid(game.rider) and game.background.smoke_floor == game.job["floor"], "%s: ev açılmadı" % prefix)
	_check(game.pet == null and game.tank >= 1.0, "%s: pencere başında hayvan görünüyor / depo boş" % prefix)
	if full:
		await _shot(prefix + "_06_ev")
		await _check_wall(prefix)
	await _ladder_to_goal(prefix, full)
	_check(String(game._current()["target"]) == "window", "%s: pencere sırası gelmedi" % prefix)
	await _wait_playing()
	_check_hint(prefix + " pencere")
	var window: Rect2 = game.background.window_rect(game.job["floor"])
	if full:
		await _shot(prefix + "_08_pencere_yaninda")
		_tap(window.get_center() + Vector2(0, -game.plan["storey"]))
		await _frames(10)
		_check(not game.background.window_open, "%s: başka kata dokununca pencere açıldı" % prefix)
	_tap(window.get_center())
	await _frames(5)
	_check(game.background.window_open and int(game._current()["kind"]) == Settings.Kind.SPRAY, "%s: pencere açılmadı" % prefix)
	_check_hint(prefix + " pencere su")
	var flames := _burning()
	_check(flames == Settings.WINDOW_FLAMES, "%s: penceredeki alev sayısı yanlış (%d)" % [prefix, flames])
	for k in flames:
		var flame: Node2D = null
		for f in game.fire.get_children():
			if f.burning():
				flame = f
				break
		if flame == null:
			break
		_touch(flame.hit_center(), true, 0)
		for n in 240:
			await process_frame
			if not flame.burning():
				break
			_drag_event(flame.hit_center(), 0)
		if full and k == 0:
			await _shot(prefix + "_09_su_topu")
		_touch_end(flame.hit_center())
		await _frames(5)
	_check(_burning() == 0, "%s: penceredeki alevler sönmedi" % prefix)
	await _wait_playing()
	_check(is_instance_valid(game.pet) and String(game._current()["target"]) == "pet", "%s: hayvan pencerede belirmedi" % prefix)
	await _take_pet_home(prefix, full)


# Alet seçimi: yanlış alet geri çevrilir, doğrusu alınır, itfaiyeci araca biner
func _choose_tool(prefix: String, full: bool) -> void:
	_check(int(game._current()["kind"]) == Settings.Kind.CHOOSE, "%s: alet seçimi sırası gelmedi" % prefix)
	_check(game.bubble.tool == game.job["tool"], "%s: balonda alet rozeti yok" % prefix)
	_check_hint(prefix + " alet")
	await _frames(30)
	var right: Node2D = null
	var wrong: Node2D = null
	for item in game.tool_layer.get_children():
		if item.id == game.job["tool"]:
			right = item
		else:
			wrong = item
	_check(right != null and game.tool_layer.get_child_count() == game.job["tools"].size(), "%s: raftaki aletler yanlış" % prefix)
	if full:
		await _shot(prefix + "_03b_aletler")
	if wrong != null:
		var home: Vector2 = wrong.home
		await _drag(wrong.global_position, game.firefighter.center_global(), 25)
		await _frames(40)
		_check(int(game._current()["kind"]) == Settings.Kind.CHOOSE and wrong.global_position.distance_to(home) < 4.0, "%s: yanlış alet geri çevrilmedi" % prefix)
	await _drag(right.global_position, game.firefighter.center_global(), 25)
	await _frames(10)
	await _wait_playing()


# Yanan çöp kutusu: hortumu tak, pompala, sık, fana dokun
func _play_bin(prefix: String, full: bool) -> void:
	_check(game.screen == "scene" and is_instance_valid(game.firefighter) and game.hose.attack_on, "%s: çöp kutusu açılmadı" % prefix)
	var flames: int = game.fire.get_child_count()
	_check(flames == game.job["flames"] and flames <= Settings.MAX_FLAMES, "%s: alev sayısı çağrıya uymuyor (%d)" % [prefix, flames])
	_check(int(game._current()["kind"]) == Settings.Kind.CONNECT, "%s: hortum sırası gelmedi" % prefix)
	_check_hint(prefix + " hortum")
	var outlet: Vector2 = game.hydrant.outlet_global()
	if full:
		await _shot(prefix + "_06_cop")
		await _drag(game.hose.supply_end, game._hose_rest() + Vector2(-60, -260))
		await _frames(30)
		_check(not game.hose.connected and game.hose.supply_end.distance_to(game._hose_rest()) < 3.0, "%s: boşluğa bırakılan hortum yerine dönmedi" % prefix)
		# Yanlış renkteki musluk hortumu almaz
		for h in game.hydrant_layer.get_children():
			if h != game.hydrant:
				# Yukarıdan yaklaş (yol doğru musluğun yanından geçmesin)
				var above: Vector2 = h.outlet_global() + Vector2(0, -230)
				await _drag(game.hose.supply_end, above, 20, true)
				for n in 10:
					_drag_event(above.lerp(h.outlet_global(), (n + 1) / 10.0), 0)
					await _frames(1)
				await _frames(5)
				_check(not game.hose.connected, "%s: yanlış musluğa takıldı" % prefix)
				_touch_end(h.outlet_global())
				await _frames(30)
				_check(not game.hose.connected and game.hose.supply_end.distance_to(game._hose_rest()) < 3.0, "%s: yanlış musluğa takıldı" % prefix)
				break
	await _drag(game.hose.supply_end, outlet, 25, true)
	await _frames(5)
	_touch_end(outlet)
	_check(game.hose.connected, "%s: hortum musluğa takılmadı" % prefix)
	await _wait_playing()
	_check(int(game._current()["kind"]) == Settings.Kind.PUMP and game.pump.active, "%s: pompa sırası gelmedi" % prefix)
	_check_hint(prefix + " pompa")
	await _pump_full(prefix, full)
	_check(game.tank >= 1.0 and int(game._current()["kind"]) == Settings.Kind.SPRAY, "%s: depo dolmadı / sıkma sırası gelmedi" % prefix)
	_check_hint(prefix + " sık")
	# Boşluğa sıkılan su alevleri söndürmez, depo boşalır
	var empty_spot: Vector2 = game.plan["nozzle_crew"] + Vector2(-120, -420)
	_touch(empty_spot, true, 0)
	await _frames(40)
	if full:
		await _shot(prefix + "_07_bosluga_su")
	_touch_end(empty_spot)
	_check(game.tank < 1.0 and _burning() == flames, "%s: boşluğa sıkılan su depo / alev hatası" % prefix)
	# Depoyu bitir: pompa parlar, su akmaz; yeniden doldur
	if full:
		game.tank = 0.02
		_touch(empty_spot, true, 0)
		await _frames(20)
		_touch_end(empty_spot)
		_check(game.tank == 0.0 and game.pump.active and not game.hose.spraying, "%s: boş depoda pompa parlamadı" % prefix)
		_check_hint(prefix + " boş depo")
		await _pump_full(prefix + "b", false)
		_check(game.tank >= 1.0 and not game.pump.active, "%s: depo yeniden dolmadı" % prefix)
	# Alevlere sırayla sık
	for k in flames:
		var flame: Node2D = null
		for f in game.fire.get_children():
			if f.burning():
				flame = f
				break
		if flame == null:
			break
		var at: Vector2 = flame.hit_center()
		_touch(at, true, 0)
		for n in 240:
			await process_frame
			if not flame.burning():
				break
			_drag_event(flame.hit_center(), 0)
			if game.tank <= 0.0:
				_touch_end(at)
				await _pump_full(prefix + "c", false)
				_touch(flame.hit_center(), true, 0)
		if full and k == 0:
			await _shot(prefix + "_08_su")
		_touch_end(at)
		await _frames(5)
	_check(_burning() == 0, "%s: alevler sönmedi" % prefix)
	await _wait_playing()
	_check(int(game._current()["kind"]) == Settings.Kind.TAP and game.fan.visible, "%s: fan sırası gelmedi" % prefix)
	_check_hint(prefix + " fan")
	if full:
		await _frames(20)
		await _shot(prefix + "_09_duman")
	_tap(game.fan.head_global())
	await _frames(30)
	_check(game.fan.spinning, "%s: fan dönmedi" % prefix)


func _burning() -> int:
	var n := 0
	for f in game.fire.get_children():
		if f.burning():
			n += 1
	return n


# Pompa kolunu aşağı yukarı çekerek depoyu doldurur
func _pump_full(prefix: String, shot: bool) -> void:
	var top: Vector2 = game.pump.knob_global()
	var bottom: Vector2 = top + Vector2(0, game.plan["truck"] * 0.17)
	_touch(top, true, 0)
	await _frames(2)
	for k in 30:
		if game.tank >= 1.0:
			break
		for n in 6:
			_drag_event(top.lerp(bottom, (n + 1) / 6.0), 0)
			await _frames(1)
		if shot and k == 1:
			await _shot(prefix + "_pompa")
		for n in 6:
			_drag_event(bottom.lerp(top, (n + 1) / 6.0), 0)
			await _frames(1)
	_touch_end(top)
	await _frames(5)
	_check(game.tank >= 1.0, "%s: pompa depoyu doldurmadı (%.2f)" % [prefix, game.tank])


# Albüm ve pano: ilk çağrının rozeti ve fotoğrafı; albüm açılır, sayfa çevrilir, geri düğmesi kapatır
func _check_album(caller: String) -> void:
	await _wait_playing()
	_check(game.album.has_sticker(caller, "agac"), "albüme rozet gelmedi")
	_check(not game.board.items.is_empty() and game.board.items[0]["incident"] == "agac" and game.board.visible, "panoya fotoğraf asılmadı")
	var config := ConfigFile.new()
	_check(config.load(SAVES[0]) == OK and config.get_value("album", caller + "_agac", false) and config.get_value("pano", "fotograflar", []).size() >= 1, "albüm / pano kaydedilmedi")
	await _frames(30)
	await _shot("01b_pano")
	_tap(game.album.button_center)
	await _frames(20)
	_check(game.album.shown and game._ipucu().is_empty(), "albüm açılmadı")
	game.album.turn(-10)
	var filled: Node2D = null
	for i in game.album.slot_count():
		if game.album.slot(i).filled:
			filled = game.album.slot(i)
	_check(filled != null and filled.animal == caller, "albümde kazanılan rozet görünmüyor")
	if filled:
		_tap(filled.global_position)
		await _frames(10)
	await _shot("01c_album")
	_drag(game.album.slot_point(7), game.album.slot_point(7) + Vector2(-250, 0), 10)
	await _frames(30)
	_check(game.album.page == 1, "albüm sayfası çevrilmedi")
	await _shot("01d_album_sayfa2")
	var button: Control = game.back_button
	var center := button.global_position + button.size / 2.0
	_tap(center)
	await _frames(25)
	_tap(center)
	await _frames(20)
	_check(not game.album.shown and game.screen == "station" and game.state == game.State.PLAYING and current_scene == game, "geri düğmesi albümü kapatmadı")
	game.album.page = 0


# Günler: günün son çağrısı bitince gün sonu ve ertesi gün (kayıt); son günde F9 → final; sonsuz itfaiye
func _play_days() -> void:
	await _wait_playing()
	var before: int = game.day
	_check(not game.stars.is_done(before), "gün yıldızı erken doldu")
	game.served = Settings.DAY_CALLS - 1
	game.next_incident = "cati"
	game._new_call()
	await _play_call("12", false)
	_check(game.day == before + 1 and game.stars.is_done(before) and game.served == 0, "gün sonunda ertesi gün başlamadı (gün %d)" % game.day)
	var config := ConfigFile.new()
	_check(config.load(SAVES[0]) == OK and int(config.get_value("ilerleme", "gun", -1)) == game.day, "gün kaydedilmedi")
	_check(game.job == game.day_jobs[0], "ertesi günün ilk çağrısı gelmedi")
	# Son gün: F9 kısayolu günü bitirir, gün sonu, final ve ortak final ekranı
	game._start_day(Settings.DAYS.size() - 1, false)
	await _wait_playing()
	_check(game.day_jobs.size() == Settings.DAY_CALLS, "son günün çağrıları yok")
	game._dev_finish_day()
	await _frames(100)
	_check(game.state == game.State.CELEBRATING and game.screen == "station", "F9 günü bitirmedi")
	await _shot("13_gun_sonu")
	var screen: Node = null
	for k in 900:
		await process_frame
		for child in root.get_children():
			if child is OyunBitti:
				screen = child
		if screen:
			break
	_check(screen != null and OyunBitti.tamamlandi_mi("hayvan_itfaiyesi"), "final ekranı açılmadı / oyun tamamlanmadı")
	if screen == null:
		return
	await _frames(240)
	await _shot("14_final")
	screen._ayar["sonsuz"].call()
	screen.queue_free()
	await _wait_playing()
	_check(game.endless and game.screen == "station" and game.stars.current == Settings.DAYS.size(), "sonsuz itfaiye başlamadı")
	config = ConfigFile.new()
	config.load(SAVES[0])
	_check(int(config.get_value("ilerleme", "gun", -1)) == Settings.DAYS.size() - 1, "sonsuz itfaiye günü kaydetti")


# Olay yerinde çift dokunuşlu geri istasyona döner
func _back_from_scene() -> void:
	await _wait_playing()
	game.next_incident = "cop"
	game._new_call()
	await _wait_playing()
	await _drag(game.gear.global_position, game.firefighter.center_global(), 20)
	_touch_end(game.firefighter.center_global())
	await _wait_playing()
	_tap(game.siren_button.global_position)
	for k in 900:
		if game.screen == "scene" and game.state == game.State.PLAYING:
			break
		if game.screen == "road" and game.state == game.State.PLAYING:
			_tap(game.background.sign_rect(game.job["routes"].find(game.job["route"])).get_center())
		await process_frame
	_check(game.screen == "scene", "geri testi: olay yeri açılmadı")
	var button: Control = game.back_button
	var center := button.global_position + button.size / 2.0
	_tap(center)
	await _frames(25)
	_tap(center)
	for k in 300:
		if game.screen == "station" and game.state == game.State.PLAYING:
			break
		await process_frame
	_check(game.screen == "station" and current_scene == game, "olay yerinde geri istasyona dönmedi")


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
