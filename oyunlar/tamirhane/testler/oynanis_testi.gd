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
#   - kırık far: raf boş; cam az çekilip bırakılırsa yerine döner, yeterince çekilince çıkar; rafta günün sayısı kadar far
#     (doğrusu dahil, parlamaz); yanlış şekil oturmaz (yuva parlar, alet rafa döner); doğrusu oturur; bezle silinince
#     yanar;
#   - göçük: vantuz yapışıp çekilince göçük yarıya iner; çekiçle TAP_HITS vuruşta düzelir; yanlış renkteki sprey
#     boyamaz (gövde parlar); doğru renk boyar;
#   - çizik: zımpara → doğru renk boya → cila;
#   - patlak lastik: kriko kolu krikonun yanında aşağı yukarı sürülünce araç kalkar; anahtar tekerin çevresinde
#     döndükçe bijonlar tek tek fırlar; eski lastik az çekilip bırakılırsa yerine döner, yeterince çekilince çıkar;
#     rafta lastik boyları (parlamaz); yanlış boy oturmaz (boş yuva parlar); doğrusu oturur; bijonlar sıkılınca kriko
#     iner; her araçta ve her tekerde kriko tekerlerle çakışmaz, gövdenin altına dayanır;
#   - boş depo: raf boş, depo kapağı parlar; dokununca açılır; tabanca ağızdan uzakta doldurmaz, ağzın üstünde
#     tutulunca gösterge dolar, kapak kapanır;
#   - dumanlı motor: gevşek cıvata sayısı iş emriyle aynı; az kaydırılan kaput geri kapanır, yukarı kaydırılınca
#     açılır; cıvatalar anahtarla sıkılır; yağ dolar; kaput aşağı kaydırılınca kapanır, duman kesilir;
#   - kopuk egzoz: az çekilen egzoz yerine döner, yeterince çekilince çıkar; yenisi takılır, fırçayla parlar;
#   - günler: her müşterinin aracı ve arızaları DAYS'teki gibi, seçenek / bijon / cıvata sayısı günün sayısı, bir
#     günde aynı hayvan iki kez gelmez; 1. gün baştan sona oynanır: üçüncü araç gidince gün yıldızı dolar, kayıtta
#     gün 2 olur, yeni gün başlar; 2.-8. günlerin ilk ziyareti oynanır (sırayla far, göçük, çizik, patlak, motor,
#     egzoz, iki arızalı ziyaret: iki arıza da sırayla onarılır, her birinde balonda tik), günün kalanı F9 kısayoluyla;
#   - son gün bitince final ekranı (OyunBitti) açılır, oyun tamamlandı sayılır; "sonsuz" rastgele araç ve arızalarla
#     sonsuz tamirhaneyi başlatır (kayıt değişmez), bir sonsuz ziyaret oynanır;
#   - test sürüşünde aracın fotoğrafı panoya asılır (son BOARD_SLOTS araç), müşterinin çıkartması albüme gider;
#     ikisi de kaydedilir; albüm düğmesiyle açılır, kazanılan çıkartma dolu, sayfa kaydırmayla çevrilir, çıkartmaya
#     dokunulunca sallanır, geri düğmesi albümü kapatır (oyunda kalır);
#   - her aracın leke yerleri gövdenin üstünde, tekerlerin, camların ve
#     farın dışında; kaput bölmesi ve depo kapağı gövdenin üstünde, camların, tekerlerin ve farın dışında;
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
var _bitmisti := false                 # test başlamadan oyun tamamlanmış mıydı (sonunda geri yazılır)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_fails += 1
		printerr("HATA: " + message)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else OS.get_user_data_dir()
	_bitmisti = OyunBitti.tamamlandi_mi("tamirhane")
	OyunBitti.sifirla("tamirhane")
	for path in SAVES:
		if FileAccess.file_exists(path):
			_backups[path] = FileAccess.get_file_as_bytes(path)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(Settings.problems().is_empty(), "ayarlar: %s" % ", ".join(Settings.problems()))
	_check_parts()
	await _open()
	if game != null:
		_check(root.content_scale_size == Vector2i(1280, 720), "ekran yatay değil: %s" % root.content_scale_size)
		# 1. gün baştan sona: çamurlu, inik lastik, boş depo; gün sonu
		await _mud_car()
		await _flat_tire()
		await _visit("15", ["depo"])
		await _day_end(0)
		# 2.-8. günlerin ilk ziyareti (far, göçük, çizik, patlak, motor, egzoz, iki arızalı), günün kalanı F9 ile
		for d in range(1, 8):
			await _visit("%d0" % (d + 1), Settings.DAYS[d]["visits"][0][1])
			await _skip_day(d)
		for d in range(8, Settings.DAYS.size() - 1):
			await _skip_day(d)
		await _finale_and_endless()
		await _back_to_menu()
	_finish()


func _finish() -> void:
	if _bitmisti:
		OyunBitti.tamamla("tamirhane")
	else:
		OyunBitti.sifirla("tamirhane")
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
		for i in v.wheels.size():
			var gap: float = parts["light"].distance_to(v.wheel_center(i)) - float(v.wheels[i]["r"]) - float(parts["light_r"])
			_check(gap > 0.0, "%s: far tekerle çakışıyor" % type)
		var patch: Vector2 = parts["patch"]
		_check(v.body_contains(v.body_global(patch)), "%s: göçük / çizik yeri gövdenin dışında" % type)
		for i in v.wheels.size():
			_check(patch.distance_to(v.wheel_center(i)) > float(v.wheels[i]["r"]) + Settings.PATCH_R, "%s: göçük / çizik yeri tekerin altında" % type)
		# Kaput bölmesi: köşeleri gövdenin içinde, camların, tekerlerin ve farın dışında
		var bay: Rect2 = parts["hood"]
		var inner := bay.grow(-0.02)
		for corner: Vector2 in [inner.position, Vector2(inner.end.x, inner.position.y), inner.end, Vector2(inner.position.x, inner.end.y)]:
			_check(v.body_contains(v.body_global(corner), 0.01), "%s: kaput gövdenin dışına taşıyor: %s" % [type, corner])
			for poly: PackedVector2Array in parts["windows"]:
				_check(not Geometry2D.is_point_in_polygon(corner, poly), "%s: kaput camın üstünde" % type)
		for i in v.wheels.size():
			_check(_rect_distance(bay, v.wheel_center(i)) > float(v.wheels[i]["r"]) + 0.045, "%s: kaput tekerin üstünde" % type)
		_check(_rect_distance(bay, parts["light"]) >= float(parts["light_r"]) - 0.001, "%s: kaput farın üstünde" % type)
		# Depo kapağı (göstergesiyle): gövdenin üstünde, camların, tekerlerin, farın ve kaputun dışında
		var cap: Vector2 = parts["cap"]
		var cap_r: float = Vehicle.CAP_R + 0.07
		_check(v.body_contains(v.body_global(cap)), "%s: depo kapağı gövdenin dışında" % type)
		for poly: PackedVector2Array in parts["windows"]:
			_check(not Geometry2D.is_point_in_polygon(cap, poly), "%s: depo kapağı camın içinde" % type)
		for i in v.wheels.size():
			_check(cap.distance_to(v.wheel_center(i)) > float(v.wheels[i]["r"]) + 0.045 + Vehicle.CAP_R, "%s: depo kapağı tekerin üstünde" % type)
		_check(cap.distance_to(parts["light"]) > float(parts["light_r"]) + cap_r, "%s: depo kapağı farın üstünde" % type)
		if not Order.clashes("depo", "motor"):
			_check(_rect_distance(bay, cap) > cap_r, "%s: depo kapağı kaputun üstünde" % type)
		# Kriko (her teker için): tekerlerle çakışmaz, tepesi gövdenin altına dayanır
		for i in v.wheels.size():
			v.puncture = i
			var jx: float = v.jack_x()
			for j in v.wheels.size():
				_check(absf(jx - float(v.wheels[j]["x"])) > float(v.wheels[j]["r"]) + 0.1, "%s: kriko (teker %d) tekerle çakışıyor" % [type, i])
			_check(v.body_contains(v.body_global(Vector2(jx, float(parts["bottom"]) - 0.02))), "%s: kriko (teker %d) gövdenin altında değil" % [type, i])
		v.puncture = -1
		v.free()


# Noktanın dikdörtgene uzaklığı (içindeyse 0)
func _rect_distance(rect: Rect2, point: Vector2) -> float:
	return point.distance_to(point.clamp(rect.position, rect.end))


# İş emri kurallara ve günün tanımına uygun (sonsuzda yalnızca kurallar)
func _check_order() -> void:
	var order: Dictionary = game.order
	_check(Order.problems(order).is_empty(), "iş emri: %s" % ", ".join(Order.problems(order)))
	if not game.endless:
		var day: Dictionary = Settings.DAYS[game.day]
		var visit: Array = day["visits"][game.served]
		_check(order["vehicle"] == visit[0] and order["faults"] == visit[1], "%d. gün %d. müşteri: %s %s bekleniyordu: %s %s" % [game.day + 1, game.served + 1, visit[0], visit[1], order["vehicle"], order["faults"]])
		_check(int(order["choices"]) == int(day["choices"]) and int(order["nuts"]) == int(day["nuts"]) and int(order["bolts"]) == int(day["bolts"]), "iş emrinin sayıları günle uyuşmuyor")
	var animals: Array = game.today_animals
	_check(animals.size() == game.served + 1 and animals.count(order["animal"]) == 1, "bugün aynı hayvan iki kez geldi: %s" % [animals])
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
	var animal: String = game.order["animal"]
	await _drive_away("07_sevinc", "08_test_surusu")
	await _album_test(animal)


# Bir ziyaret: iş emri denetlenir (expected boşsa iki arıza beklenir), arızalar sırayla onarılır, her birinde balonda
# tik; sonra süsleme ve test sürüşü (ekran görüntüleri prefix_...)
func _visit(prefix: String, expected: Array) -> void:
	await _wait_playing()
	_check_order()
	var faults: Array = game.order["faults"]
	if not expected.is_empty():
		_check(faults == expected, "%s: arıza %s değil: %s" % [game.order["vehicle"], expected, faults])
	await _frames(20)
	await _shot(prefix + "_" + game.order["vehicle"])
	for i in faults.size():
		var name: String = faults[i]
		await _repair(name, prefix if faults.size() == 1 else "%s_%s" % [prefix, name])
		_check(game.bubble.done == i + 1, "%s bitince balonda tik çıkmadı" % name)
	await _decorate(prefix + "_susleme")
	await _drive_away(prefix + "_sevinc", prefix + "_surus")


func _repair(fault: String, prefix: String) -> void:
	match fault:
		"camur":
			await _fix_camur(prefix)
		"inik":
			await _fix_inik(prefix)
		"far":
			await _fix_far(prefix)
		"gocuk":
			await _fix_gocuk(prefix)
		"cizik":
			await _fix_cizik(prefix)
		"patlak":
			await _fix_patlak(prefix)
		"depo":
			await _fix_depo(prefix)
		"motor":
			await _fix_motor(prefix)
		"egzoz":
			await _fix_egzoz(prefix)
		_:
			_check(false, "testte onarımı olmayan arıza: %s" % fault)


func _fix_camur(prefix: String) -> void:
	await _wait_playing()
	var b: int = game.step
	for stage in 3:
		var tool: String = ["sunger", "hortum", "bez"][stage]
		await _do_step(b + stage, func() -> void: await _rub_spots(stage, "%s_%s" % [prefix, tool]), tool)


func _fix_inik(prefix: String) -> void:
	await _wait_playing()
	var b: int = game.step
	var wheel: int = game.order["wheel"]
	await _do_step(b, func() -> void: await _pump(wheel, prefix + "_pompa"), "pompa")
	_check(game.vehicle.wheels[wheel]["flat"] == 0.0, "%s: lastik şişmedi" % game.order["vehicle"])


# --- Kırık far ---

func _fix_far(prefix: String) -> void:
	await _wait_playing()
	var b: int = game.step
	_check(game.vehicle.light_state == "broken", "far kırık çizilmiyor")
	_check(not game.tray.shown, "elle çekmede raf açık")
	_check_hint("cam çekme")
	var light: Vector2 = game.vehicle.light_global()
	var ug: float = game.vehicle.unit_global()
	# Az çekip bırakınca cam yerine döner
	await _drag_path(light, light + Vector2(ug * 0.15, 0.0), 10, true)
	await _frames(30)
	_check(game.vehicle.light_state == "broken" and game.step == b, "az çekilen cam çıktı")
	_check(game.vehicle.glass_offset.length() < 0.01, "bırakılan cam yerine dönmedi")
	await _drag_path(light, light + Vector2(ug * 0.7, ug * 0.1), 24, true, prefix + "_cam")
	await _frames(10)
	_check(game.step == b + 1 and game.vehicle.light_state == "empty", "cam çekilince çıkmadı")
	# Far seçimi: CHOICES seçenek, doğrusu var, parlamaz; yanlışı oturmaz
	await _wait_playing()
	var right: String = "far_" + String(game.order["shape"])
	_check(game.tray.items.size() == _choices("shape") and right in game.tray.items and not game.tray.glow, "far seçenekleri yanlış: %s" % [game.tray.items])
	_check_hint("far seçimi")
	await _frames(20)
	await _shot(prefix + "_secim")
	var wrong: String = game.tray.items.filter(func(i: String) -> bool: return i != right)[0]
	await _grab_to(wrong, light)
	_touch(light + Vector2(0, game.tool.lift), false, 0)
	await _frames(8)
	_check(game.vehicle.hint == "light", "yanlış farda yuva parlamadı")
	await _shot(prefix + "_yanlis")
	await _frames(30)
	_check(game.step == b + 1 and game.vehicle.light_state == "empty" and not game.tool.active, "yanlış far oturdu / rafa dönmedi")
	await _grab_to(right, light)
	_touch(light + Vector2(0, game.tool.lift), false, 0)
	await _frames(20)
	_check(game.step == b + 2 and game.vehicle.light_state == "new", "doğru far oturmadı")
	await _wait_playing()
	await _rub_at("bez", light, prefix + "_sil")
	_check(game.step == b + 3 and game.vehicle.light_state == "ok", "far silinince yanmadı")


# --- Göçük ---

func _fix_gocuk(prefix: String) -> void:
	await _wait_playing()
	var b: int = game.step
	_check(float(game.vehicle.patch.get("dent", 0.0)) == 1.0, "göçük çizilmiyor")
	var at: Vector2 = game.vehicle.patch_global()
	var ug: float = game.vehicle.unit_global()
	# Vantuz: yapışır, çekilince göçük yarıya iner
	_check_hint("vantuz")
	await _grab_to("vantuz", at)
	var finger: Vector2 = at + Vector2(0, game.tool.lift)
	await _drag_path(finger, finger + Vector2(-ug * 0.6, ug * 0.05), 24, false, prefix + "_vantuz")
	_touch(finger + Vector2(-ug * 0.6, ug * 0.05), false, 0)
	await _frames(10)
	_check(game.step == b + 1 and float(game.vehicle.patch["dent"]) == 0.5, "vantuzla çekilen göçük düzelmedi")
	# Çekiç: kalkıp inerek TAP_HITS vuruş
	await _wait_playing()
	_check_hint("çekiç")
	await _grab_to("cekic", at + Vector2(0, -ug * 0.4))
	var lift := Vector2(0, game.tool.lift)
	var hits := 0
	for k in Settings.TAP_HITS + 2:
		await _drag_path(at + lift + Vector2(0, -ug * 0.4), at + lift, 5, false)
		await _frames(4)
		if k == 1:
			await _shot(prefix + "_cekic")
		if game.step != b + 1:
			hits = k + 1
			break
		await _drag_path(at + lift, at + lift + Vector2(0, -ug * 0.4), 5, false)
		await _frames(4)
	_touch(at + lift, false, 0)
	await _frames(10)
	_check(game.step == b + 2 and float(game.vehicle.patch["dent"]) == 0.0, "çekiçle göçük düzelmedi")
	_check(hits == Settings.TAP_HITS, "göçük %d vuruşta düzeldi (beklenen %d)" % [hits, Settings.TAP_HITS])
	await _paint(prefix)


# Boya seçimi: CHOICES sprey (doğrusu var, parlamaz); yanlış renk boyamaz, gövde parlar; doğrusu boyar
func _paint(prefix: String) -> void:
	await _wait_playing()
	var at: Vector2 = game.vehicle.patch_global()
	var right: String = "sprey_" + String(game.order["color"])
	_check(game.tray.items.size() == _choices("color") and right in game.tray.items and not game.tray.glow, "sprey seçenekleri yanlış: %s" % [game.tray.items])
	_check_hint("boya")
	var wrong: String = game.tray.items.filter(func(i: String) -> bool: return i != right)[0]
	await _rub_at(wrong, at, "", 40)
	_check(game.vehicle.hint == "body", "yanlış boyada gövde parlamadı")
	await _shot(prefix + "_yanlis_boya")
	await _frames(30)
	_check(float(game.vehicle.patch["paint"]) == 0.0 and not game.tool.active, "yanlış renk boyadı / rafa dönmedi")
	var start: int = game.step
	await _rub_at(right, at, prefix + "_boya")
	_check(game.step == start + 1 and float(game.vehicle.patch["paint"]) == 1.0, "doğru renk boyamadı")


# --- Çizik ---

func _fix_cizik(prefix: String) -> void:
	await _wait_playing()
	var b: int = game.step
	var at: Vector2 = game.vehicle.patch_global()
	await _do_step(b, func() -> void: await _rub_at("zimpara", at, prefix + "_zimpara"), "zımpara")
	_check(float(game.vehicle.patch["scratch"]) == 0.0, "zımparayla çizik silinmedi")
	await _paint(prefix)
	await _do_step(b + 2, func() -> void: await _rub_at("cila", at, prefix + "_cila"), "cila")
	_check(float(game.vehicle.patch["polish"]) == 1.0, "cila parlamadı")


# --- Patlak lastik ---

func _fix_patlak(prefix: String) -> void:
	await _wait_playing()
	var b: int = game.step
	var v: Vehicle = game.vehicle
	var wheel: int = game.order["wheel"]
	_check(v.puncture == wheel and v.tire_state == "nail" and v.jack_on, "patlak lastik çizilmiyor")
	_check(v.nuts.size() == int(game.order["nuts"]), "bijon sayısı iş emriyle uyuşmuyor")
	await _do_step(b, func() -> void: await _jack(prefix + "_kriko"), "kriko")
	_check(is_equal_approx(v.lift, Settings.JACK_LIFT), "araç kalkmadı")
	await _do_step(b + 1, func() -> void: await _turn_nuts(prefix + "_bijon_sok"), "bijon sökme")
	_check(v.nuts.all(func(n: float) -> bool: return n == 0.0), "bijonlar sökülmedi")
	# Eski lastik: az çekilip bırakılınca yerine döner, yeterince çekilince çıkar
	await _wait_playing()
	_check(not game.tray.shown, "lastik çekmede raf açık")
	_check_hint("lastik çekme")
	var c: Vector2 = v.wheel_center_global(wheel)
	var ug: float = v.unit_global()
	var dir: Vector2 = game._hand_direction(game._current())
	await _drag_path(c, c + dir * ug * 0.12, 10, true)
	await _frames(30)
	_check(game.step == b + 2 and v.tire_state == "nail", "az çekilen lastik çıktı")
	_check(v.tire_offset.length() < 0.01, "bırakılan lastik yerine dönmedi")
	await _drag_path(c, c + dir * ug * 0.7, 24, true, prefix + "_lastik_cek")
	await _frames(10)
	_check(game.step == b + 3 and v.tire_state == "off", "lastik çekilince çıkmadı")
	await _frames(20)
	await _shot(prefix + "_bos_yuva")
	# Lastik seçimi: üç boy, doğrusu var, parlamaz; yanlışı oturmaz, boş yuva parlar
	await _wait_playing()
	var right: String = "lastik_" + String(game.order["size"])
	_check(game.tray.items.size() == _choices("size") and right in game.tray.items and not game.tray.glow, "lastik seçenekleri yanlış: %s" % [game.tray.items])
	_check_hint("lastik seçimi")
	await _shot(prefix + "_secim")
	var wrong: String = game.tray.items.filter(func(i: String) -> bool: return i != right)[0]
	await _grab_to(wrong, c)
	_touch(c + Vector2(0, game.tool.lift), false, 0)
	await _frames(8)
	_check(v.hint == "wheel", "yanlış lastikte yuva parlamadı")
	await _shot(prefix + "_yanlis")
	await _frames(30)
	_check(game.step == b + 3 and v.tire_state == "off" and not game.tool.active, "yanlış lastik oturdu / rafa dönmedi")
	await _grab_to(right, c)
	await _shot(prefix + "_lastik_tak")
	_touch(c + Vector2(0, game.tool.lift), false, 0)
	await _frames(20)
	_check(game.step == b + 4 and v.tire_state == "new", "doğru lastik oturmadı")
	_check(v.nuts.all(func(n: float) -> bool: return n == 0.25), "yeni lastikte bijonlar gevşek durmuyor")
	await _do_step(b + 4, func() -> void: await _turn_nuts(prefix + "_bijon_sik"), "bijon sıkma")
	await _frames(50)
	_check(v.lift == 0.0 and not v.jack_on and v.tire_state == "", "kriko inmedi")
	_check(v.wheels[wheel]["flat"] == 0.0, "yeni lastik basık")
	await _shot(prefix + "_bitti")


# --- Boş depo ---

func _fix_depo(prefix: String) -> void:
	await _wait_playing()
	var b: int = game.step
	var v: Vehicle = game.vehicle
	_check(not v.fuel.is_empty() and float(v.fuel["level"]) == 0.0 and float(v.fuel["cap"]) == 0.0, "boş depo çizilmiyor")
	_check(not game.tray.shown, "depo kapağında raf açık")
	_check(v.hint == "cap", "depo kapağı parlamıyor")
	_check_hint("depo kapağı")
	var cap: Vector2 = v.cap_global()
	_tap(cap)
	await _frames(20)
	_check(game.step == b + 1 and float(v.fuel["cap"]) > 0.9, "depo kapağı açılmadı")
	await _shot(prefix + "_kapak")
	# Tabanca: ağızdan uzakta doldurmaz; ağzın üstünde tutulunca gösterge dolar, kapak kapanır
	await _wait_playing()
	_check_hint("yakıt")
	await _grab_to("tabanca", v.body_global(Vector2(0.0, -0.8)))
	await _frames(60)
	_check(float(v.fuel["level"]) == 0.0, "tabanca ağızdan uzakta doldurdu")
	await _hold_at(cap, prefix + "_dolum")
	_check(game.step == b + 2 and float(v.fuel["level"]) == 1.0, "depo dolmadı")
	await _frames(30)
	_check(float(v.fuel["cap"]) < 0.05, "depo dolunca kapak kapanmadı")


# --- Dumanlı motor ---

func _fix_motor(prefix: String) -> void:
	await _wait_playing()
	var b: int = game.step
	var v: Vehicle = game.vehicle
	_check(not v.engine.is_empty() and bool(v.engine["smoke"]) and float(v.engine["open"]) == 0.0, "dumanlı motor çizilmiyor")
	_check(v.engine["bolts"].count(0.25) == int(game.order["bolts"]), "gevşek cıvata sayısı iş emriyle uyuşmuyor")
	_check(not game.tray.shown, "kaputta raf açık")
	_check_hint("kaput açma")
	var hood: Vector2 = v.hood_global()
	var ug: float = v.unit_global()
	# Az kaydırıp bırakınca kaput geri kapanır; yeterince yukarı kaydırınca açılır
	await _drag_path(hood, hood + Vector2(0, -ug * 0.1), 8, true)
	await _frames(30)
	_check(game.step == b and float(v.engine["open"]) < 0.01, "az kaydırılan kaput açık kaldı")
	await _drag_path(hood, hood + Vector2(0, -ug * 0.5), 20, true, prefix + "_kaput_ac")
	await _frames(10)
	_check(game.step == b + 1 and float(v.engine["open"]) == 1.0, "kaput açılmadı")
	await _frames(20)
	await _shot(prefix + "_motor")
	await _do_step(b + 1, func() -> void: await _turn_nuts(prefix + "_civata"), "cıvata")
	_check(v.next_bolt() == -1, "cıvatalar sıkılmadı")
	await _wait_playing()
	_check_hint("yağ")
	await _grab_to("yag", v.oil_global())
	await _hold_at(v.oil_global(), prefix + "_yag")
	_check(game.step == b + 3 and float(v.engine["oil"]) == 1.0, "yağ dolmadı")
	await _wait_playing()
	_check_hint("kaput kapama")
	_check(bool(v.engine["smoke"]), "kaput kapanmadan duman kesildi")
	await _drag_path(hood + Vector2(0, -ug * 0.3), hood + Vector2(0, ug * 0.2), 20, true, prefix + "_kaput_kapa")
	await _frames(10)
	_check(game.step == b + 4 and float(v.engine["open"]) == 0.0, "kaput kapanmadı")
	_check(not bool(v.engine["smoke"]), "kaput kapanınca duman kesilmedi")


# --- Kopuk egzoz ---

func _fix_egzoz(prefix: String) -> void:
	await _wait_playing()
	var b: int = game.step
	var v: Vehicle = game.vehicle
	_check(v.exhaust_state == "loose", "kopuk egzoz çizilmiyor")
	_check(not game.tray.shown, "egzoz çekmede raf açık")
	_check_hint("egzoz çekme")
	var at: Vector2 = v.exhaust_center_global()
	var ug: float = v.unit_global()
	var dir: Vector2 = game._hand_direction(game._current())
	await _drag_path(at, at + dir * ug * 0.12, 10, true)
	await _frames(30)
	_check(game.step == b and v.exhaust_state == "loose", "az çekilen egzoz çıktı")
	_check(v.exhaust_offset.length() < 0.01, "bırakılan egzoz yerine dönmedi")
	await _drag_path(at, at + dir * ug * 0.7, 24, true, prefix + "_egzoz_cek")
	await _frames(10)
	_check(game.step == b + 1 and v.exhaust_state == "off", "egzoz çekilince çıkmadı")
	await _frames(20)
	await _shot(prefix + "_bos")
	await _wait_playing()
	_check_hint("egzoz takma")
	var socket: Vector2 = v.exhaust_center_global()
	await _grab_to("egzoz", socket)
	_touch(socket + Vector2(0, game.tool.lift), false, 0)
	await _frames(20)
	_check(game.step == b + 2 and v.exhaust_state == "new", "yeni egzoz takılmadı")
	await _do_step(b + 2, func() -> void: await _rub_at("firca", v.exhaust_center_global(), prefix + "_firca"), "fırça")
	_check(v.exhaust_state == "" and v.exhaust_shine == 1.0, "egzoz parlamadı")


# Tutulan aleti noktanın üstüne götürür ve adım bitene dek orada tutar (döküm)
func _hold_at(point: Vector2, shot: String) -> void:
	var start: int = game.step
	var finger := point + Vector2(0, game.tool.lift)
	_drag_event(finger, 0)
	for k in 400:
		await _frames(1)
		if k % 10 == 0:
			_drag_event(finger + Vector2(k % 20 - 5, 0), 0)
		if k == 40 and shot != "":
			await _shot(shot)
		if game.step != start:
			break
	_touch(finger, false, 0)
	await _frames(10)


# Kriko kolu: krikodan uzakta işe yaramaz; krikonun yanında aşağı yukarı sürülünce araç kalkar
func _jack(shot: String) -> void:
	var at: Vector2 = game.vehicle.jack_global()
	var start: int = game.step
	var away: Vector2 = game.vehicle.body_global(Vector2(0.0, -0.8))
	await _grab_to("kriko", away)
	var lift := Vector2(0, game.tool.lift)
	for k in 40:
		_drag_event(away + lift + Vector2(0.0, sin(k * 0.4) * 50.0), 0)
		await _frames(1)
	_check(game.vehicle.lift == 0.0, "kriko kolu krikodan uzakta etki etti")
	var last := at + lift
	for k in 600:
		last = at + Vector2(0.0, sin(k * 0.35) * 40.0) + lift
		_drag_event(last, 0)
		await _frames(1)
		if k == 50:
			await _shot(shot)
		if game.step != start:
			break
	_touch(last, false, 0)
	await _frames(10)


# Anahtar: sıradaki bijona / cıvataya götürülür, sonra parmak tekerin / motorun çevresinde döner (adım bitene dek)
func _turn_nuts(shot: String) -> void:
	var start: int = game.step
	var center: Vector2 = game._turn_center(game._current())
	var around: float = game._turn_radius(game._current()) * 1.4
	await _grab_to("anahtar", game._target_global(game._current()))
	var last := center
	for k in 1200:
		var a := k * 0.12
		last = center + Vector2(cos(a), sin(a)) * around
		_drag_event(last, 0)
		await _frames(1)
		if k == 60:
			await _shot(shot)
		if game.step != start:
			break
	_touch(last, false, 0)
	await _frames(10)


# Aleti tutar, ucunu noktanın çevresinde zikzakla gezdirir; adım bitince (ya da frames kare sonra) bırakır
func _rub_at(id: String, point: Vector2, shot: String, frames: int = 400) -> void:
	await _grab_to(id, point)
	var start: int = game.step
	var lift := Vector2(0, game.tool.lift)
	var r: float = game.vehicle.unit_global() * 0.1
	var last := point + lift
	for k in frames:
		if game.step != start or not game.tool.active:
			break
		last = point + Vector2(sin(k * 0.5) * r, cos(k * 0.31) * r * 0.5) + lift
		_drag_event(last, 0)
		await _frames(1)
		if k == 30 and shot != "":
			await _shot(shot)
	_touch(last, false, 0)
	await _frames(10)


# Parmağı from'dan to'ya steps adımda sürükler (press: önce basar); release: sonunda kaldırır
func _drag_path(from: Vector2, to: Vector2, steps: int, press: bool, shot: String = "") -> void:
	if press:
		_touch(from, true, 0)
		await _frames(3)
	for k in steps:
		_drag_event(from.lerp(to, (k + 1) / float(steps)), 0)
		await _frames(1)
		if k == steps / 2 and shot != "":
			await _shot(shot)
	if press:
		_touch(to, false, 0)
		await _frames(3)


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
	var day: int = game.day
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
	# Günün son aracıysa gün biter (served sıfırlanır); değilse sıradaki araç gelir
	for k in 600:
		await process_frame
		if game.served == served + 1 and (game.state == game.State.PLAYING or served + 1 >= Settings.DAY_CUSTOMERS):
			break
		if game.day != day:
			break
	_check(game.served == served + 1 or game.day != day, "araç gitmedi / sayılmadı")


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


# Seçim adımında raftaki seçenek sayısı: günün sayısı, seçimin değer sayısını geçmez (lastikte 3 boy)
func _choices(choice: String) -> int:
	return mini(int(game.order["choices"]), Settings.choice_values(choice).size())


# --- Günler ---

func _saved_day() -> int:
	var config := ConfigFile.new()
	config.load("user://tamirhane.cfg")
	return int(config.get_value("ilerleme", "gun", -1))


func _wait_day(index: int) -> void:
	for k in 900:
		await process_frame
		if game.day == index and game.state == game.State.PLAYING and not game._step_busy:
			return
	_check(false, "%d. gün başlamadı (gün %d)" % [index + 1, game.day + 1])


# Günün son aracı gitti: gün yıldızı dolar, kayıtta sonraki gün, yeni günün ilk müşterisi gelir
func _day_end(index: int) -> void:
	_check(game.state == game.State.CELEBRATING, "%d. gün bitince kutlama başlamadı" % (index + 1))
	await _frames(40)
	await _shot("%02d_gun_sonu" % (index + 1))
	_check(game.stars.is_done(index), "%d. günün yıldızı dolmadı" % (index + 1))
	await _wait_day(index + 1)
	_check(_saved_day() == index + 1, "kayıtta gün %d değil: %d" % [index + 2, _saved_day() + 1])
	_check(game.served == 0 and game.today_animals.size() == 1, "yeni gün baştan başlamadı")
	_check_order()
	_check_collection(Settings.DAY_CUSTOMERS)


# Albüm ve pano: panoda tamir edilen araç kadar fotoğraf (en çok BOARD_SLOTS), albümde kayıtla aynı çıkartmalar;
# kayıttaki fotoğraflar oyundakilerle aynı
func _check_collection(repaired: int) -> void:
	var config := ConfigFile.new()
	config.load("user://tamirhane.cfg")
	var saved: int = config.get_section_keys("album").size() if config.has_section("album") else 0
	_check(saved > 0 and saved == game.album.stickers.size(), "albüm kaydı tutmuyor (%d / %d)" % [saved, game.album.stickers.size()])
	var items: Array = config.get_value("pano", "araclar", [])
	var expected := mini(repaired, Settings.BOARD_SLOTS)
	_check(game.photos.items.size() == expected and items.size() == expected, "panoda %d fotoğraf bekleniyordu (%d, kayıtta %d)" % [expected, game.photos.items.size(), items.size()])


# Albüm: düğmeyle açılır, ilk aracın çıkartması dolu, kaydırınca sayfa çevrilir, çıkartmaya dokunulunca sallanır,
# ipucu eli gösterilmez, geri düğmesi albümü kapatır
func _album_test(animal: String) -> void:
	await _wait_playing()
	_check(game.album.show_button and game.album.has_new, "albüm düğmesinde yeni çıkartma işareti yok")
	_check(game.photos.items.size() == 1, "fotoğraf panoya asılmadı")
	await _shot("09_pano")
	_tap(game.album.button_center)
	await _frames(30)
	_check(game.album.shown and not game.album.has_new, "albüm açılmadı")
	_check(game._ipucu().is_empty(), "albüm açıkken ipucu eli gösteriliyor")
	var index: int = Settings.ANIMALS.find(animal)
	_check(game.album.page == 0 and index != -1 and game.album.slot(index).filled, "ilk aracın çıkartması albümde dolu değil")
	await _shot("09_album")
	# Kaydırma sayfayı çevirir; geri kaydırma geri getirir
	var center := Vector2(640, 360)
	await _drag_path(center, center + Vector2(-200, 0), 8, true)
	await _frames(20)
	_check(game.album.page == 1, "albüm sayfası kaydırmayla çevrilmedi")
	await _shot("09_album_sayfa")
	await _drag_path(center, center + Vector2(200, 0), 8, true)
	await _frames(20)
	_check(game.album.page == 0, "albüm sayfası geri çevrilmedi")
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


# Günün kalanı F9 kısayoluyla biter; sonraki gün başlar
func _skip_day(index: int) -> void:
	await _wait_playing()
	_check(game.day == index, "%d. gün bekleniyordu: %d" % [index + 1, game.day + 1])
	game._dev_finish_day()
	await _wait_day(index + 1)
	_check(game.stars.is_done(index) and _saved_day() == index + 1, "%d. gün sayılmadı / kaydedilmedi" % (index + 1))
	_check_order()


# Son gün bitince final ekranı; "sonsuz" sonsuz tamirhaneyi başlatır (kayıt değişmez), bir sonsuz ziyaret oynanır
func _finale_and_endless() -> void:
	await _wait_playing()
	_check(game.day == Settings.DAYS.size() - 1, "son gün gelmedi")
	await _shot("120_son_gun")
	game._dev_finish_day()
	for k in 900:
		await process_frame
		if OyunBitti.acik:
			break
	_check(OyunBitti.acik, "son günden sonra final ekranı açılmadı")
	_check(OyunBitti.tamamlandi_mi("tamirhane"), "oyun tamamlandı sayılmadı")
	await _frames(240)
	await _shot("121_final")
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
	_check(game.endless and game.served == 0, "sonsuz tamirhane başlamadı")
	_check_order()
	var faults: Array = game.order["faults"]
	_check(faults.size() >= Settings.ENDLESS_FAULTS.x and faults.size() <= Settings.ENDLESS_FAULTS.y, "sonsuzda arıza sayısı geçersiz: %s" % [faults])
	await _visit("130", [])
	_check(_saved_day() == saved, "sonsuz tamirhane kaydı değiştirdi")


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
