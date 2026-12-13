extends SceneTree
# Hayvan Dedektifi oynanış testi (pencereli). Proje kökünden:
#   godot --path . --fixed-fps 60 --resolution 1280x720 -s res://oyunlar/hayvan_dedektifi/testler/oynanis_testi.gd -- <klasör> [centik]
# centik: iki yanda 100, altta 30 piksellik güvensiz bölge taklit edilir (EkranYardimcisi.deneme_bosluklari).
# Oyun henüz menüde olmadığı için menü açıldıktan sonra SahneGecis ile açılır. Denetler:
#   - ayarlar.gd problems() boş; vaka üreticisi her günde ve sonsuzda 300 vakada kurallara uyar (tek çözüm, her ipucu
#     birini eler, sahibi şüpheli değil, şüpheli sayısı ve ipucu türleri günün tanımında);
#   - büro: sahibi kapıdan girer, balon açılır, yola çık düğmesi; ipucu eli düğmeyi gösterir; düğme olay yerini açar;
#   - olay yeri: ipucu olmayan örtüden sürpriz çıkar; açıktaki ipucu büyüteç üstüne gelince bulunur, örtü altındaki
#     dokununca bulunur; kart şeride uçar; hepsi bulununca şüpheli sırası;
#   - olay yerinde çift dokunuşlu geri büroya döner, yola çık kaldığı yerden açar (bulunan ipuçları ve örtüler korunur);
#   - şüpheli sırası: uymayan hayvana dokunmak onu seçmez (başını sallar), uyan hayvan öne adım atar; her ipucunda
#     uymayanlar banka oturur; tek hayvan kalınca buluş;
#   - 11. günün vakası (6 şüpheli, üç ipucu: ayak izi / tüy / aksesuar ya da tüy / ayak izi / aksesuar) uçtan uca;
#   - 9. gün oyuncak odası: ayak izi yüzeyde fırçayla belirir (önce yetmez, sürtünce bulunur), aksesuar yırtık
#     fotoğrafta: uzağa bırakılan parça yerinde kalır, çerçeveye bırakılan oturur, hepsi oturunca bulunur;
#   - 10. gün kamp gecesi: loş sahne, fenerle arama; mutfak, bahçe, plaj olay yerlerinin görüntüleri;
#   - yakalanan hayvan sırada ve buluşta utanır; buluş: uzağa bırakılan eşya ödünç alana döner, sahibine bırakılan
#     verilir, ödünç alan bir süre daha utanır, sonra affedilir ve mutlu olur; kutlama, sonra büroda yeni vaka;
#   - büroda geri ana menüye döner;
#   - iz defteri ve vaka panosu: ilk vaka çözülünce ödünç alanın ayak izi kaydı dolar ve kaydedilir, vaka panoya
#     asılır (kaydedilir); büroda defter düğmesi defteri açar (kayıt dolu), yüze dokunmak onu zıplatır, ok ve
#     kaydırma sayfayı çevirir, geri defteri kapatır; panoya dokununca büyük pano açılır, fotoğrafa dokunulur, dışına
#     dokununca kapanır; yeniden açılışta defter ve pano kayıttan gelir;
#   - günler: kayıtsız açılışta 1. gün 1. vaka; vaka bitince günün 2. vakası kaydedilir; F9 günü bitirir: büroda gün
#     sonu kutlaması, sonra 2. gün (kaydedilir); yeniden açılınca kayıtlı gün; son gün F9 → büyük kutlama ve final
#     ekranı, oyun tamamlandı sayılır; "sonsuz" sonsuz dedektifliği başlatır (bütün yıldızlar dolu, kayıtlı gün
#     değişmez), F9 ile yeni sonsuz gün.
# Kullanıcının kayıtları ve tamamlanma bilgisi yedeklenip geri yazılır. <klasör> içine ekran görüntüleri kaydeder.

const Settings := preload("res://oyunlar/hayvan_dedektifi/ayarlar.gd")
const Case := preload("res://oyunlar/hayvan_dedektifi/vaka.gd")
const GAME_SCENE := "res://oyunlar/hayvan_dedektifi/hayvan_dedektifi.tscn"
const MENU_SCENE := "res://ana_menu/ana_menu.tscn"
const SAVE := "user://hayvan_dedektifi.cfg"
const SAVES := ["user://hayvan_dedektifi.cfg", "user://hayvan_dedektifi.cfg.bak", "user://ipucu_eli.cfg"]

var out := ""
var game: Node
var _fails := 0
var _backups := {}
var _bitmisti := false
var _last_borrower := ""


func _check(condition: bool, message: String) -> void:
	if not condition:
		_fails += 1
		printerr("HATA: " + message)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else OS.get_user_data_dir()
	if args.has("centik"):
		EkranYardimcisi.deneme_bosluklari = Vector4(100, 0, 100, 30)
	_bitmisti = OyunBitti.tamamlandi_mi("hayvan_dedektifi")
	OyunBitti.sifirla("hayvan_dedektifi")
	for path in SAVES:
		if FileAccess.file_exists(path):
			_backups[path] = FileAccess.get_file_as_bytes(path)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(Settings.problems().is_empty(), "ayarlar: %s" % ", ".join(Settings.problems()))
	_check_cases()
	await _open()
	if game != null:
		_check(root.content_scale_size == Vector2i(1280, 720), "ekran yatay değil: %s" % root.content_scale_size)
		_check(game.day == 0 and game.case_index == 0, "kayıtsız açılış 1. günün 1. vakası değil")
		# İlk vakada ipucu açıkta (büyüteçle aranır); örtü altındaki ipucu sonra denenir
		_open_clues()
		await _office(true)
		await _scene("")
		await _lineup("")
		await _reveal()
		await _collection()
		# 11. günün vakası: 6 şüpheli, üç ipucu
		await _force_day(10)
		_check(game.case["suspects"].size() == 6 and game.case["clues"].size() == 3, "11. günün vakası yanlış")
		_open_clues()
		await _office(false)
		await _scene("d11_")
		await _lineup("d11_")
		await _reveal()
		# 9. gün oyuncak odası: toz ve yırtık fotoğraf
		await _force_day(8)
		game.case["place"] = "oyuncak"
		_open_clues()
		for clue: Dictionary in game.case["clues"]:
			if clue["kind"] == "foot":
				clue["find"] = "dust"
				clue["at"] = Settings.PLACES["oyuncak"]["dust"][0]
			elif clue["kind"] == "accessory":
				clue["find"] = "pieces"
				clue["at"] = Settings.PLACES["oyuncak"]["frame"]
				clue["pieces"] = 4
		await _office(false)
		await _scene("d9_")
		await _lineup("d9_")
		await _reveal()
		# 10. gün kamp gecesi; öteki yerlerin görüntüleri
		await _force_day(9)
		game.case["place"] = "kamp"
		_open_clues()
		await _office(false)
		await _scene("d10_")
		await _lineup("d10_")
		await _reveal()
		for place: String in ["mutfak", "bahce", "plaj"]:
			await _force_day(5)
			game.case["place"] = place
			_open_clues()
			await _office(false)
			await _frames(30)
			await _shot("yer_" + place)
			await _double_back()
		await _force_day(0)
		await _office(false)
		await _back_from_scene()
		await _back_to_menu()
		await _open()
		if game != null:
			await _days()
			await _back_to_menu()
	if _bitmisti:
		OyunBitti.tamamla("hayvan_dedektifi")
	else:
		OyunBitti.sifirla("hayvan_dedektifi")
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


func _check_cases() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var last := ""
	for d in Settings.DAYS.size() + 1:
		var endless := d == Settings.DAYS.size()
		for k in 300:
			var info := Settings.day_info(d, endless, rng)
			var c := Case.make_case(rng, info, k, last)
			var problems := Case.problems(c, info["suspects"])
			_check(problems.is_empty(), "gün %d vaka %d: %s" % [d + 1, k, ", ".join(problems)])
			_check(c["owner"] != last, "aynı sahibi art arda geldi")
			var kinds: Array = c["clues"].map(func(clue: Dictionary) -> String: return clue["kind"])
			_check(kinds == info["cases"][k % info["cases"].size()], "gün %d: ipucu türleri yanlış %s" % [d + 1, kinds])
			last = c["owner"]


# Günler: kayıtlı gün, F9 ile gün sonu, sonraki gün, son gün ve final, sonsuz dedektiflik
func _days() -> void:
	await _wait_state(game.State.OFFICE, 300)
	_check(game.day == 0 and int(_saved().get_value("ilerleme", "gun", -1)) == 0, "kayıtlı gün açılmadı")
	_key(KEY_F9)
	await _wait_state(game.State.CELEBRATING, 200)
	await _frames(40)
	await _shot("gun_sonu")
	_check(game.office.stars.is_done(0), "gün sonunda yıldız dolmadı")
	await _wait_state(game.State.OFFICE, 400)
	_check(game.day == 1 and game.case_index == 0, "gün sonundan sonra 2. gün gelmedi")
	_check(int(_saved().get_value("ilerleme", "gun", -1)) == 1, "2. gün kaydedilmedi")
	# Yeniden açılınca kayıtlı gün
	await _back_to_menu()
	await _open()
	await _wait_state(game.State.OFFICE, 300)
	_check(game.day == 1, "yeniden açılınca kayıtlı gün gelmedi")
	_check(not game.book.records.is_empty() and not game.board.cases.is_empty(), "yeniden açılınca defter / pano boş")
	# Son gün: F9 → büyük kutlama, final ekranı
	game._start_day(Settings.DAYS.size() - 1, false)
	await _frames(30)
	_key(KEY_F9)
	await _wait_state(game.State.CELEBRATING, 200)
	await _frames(60)
	await _shot("final_kutlama")
	for k in 600:
		await process_frame
		if OyunBitti.acik:
			break
	_check(OyunBitti.acik, "son günden sonra final ekranı açılmadı")
	_check(OyunBitti.tamamlandi_mi("hayvan_dedektifi"), "oyun tamamlandı sayılmadı")
	await _frames(240)
	await _shot("final_ekrani")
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
	_check(game.endless and game.state == game.State.OFFICE, "sonsuz dedektiflik başlamadı")
	_check(game.office.stars.current == Settings.DAYS.size(), "sonsuzda yıldızlar dolu değil")
	await _frames(60)
	await _shot("sonsuz")
	var first_owner: String = game.case["owner"]
	_key(KEY_F9)
	await _wait_state(game.State.CELEBRATING, 200)
	await _wait_state(game.State.OFFICE, 400)
	_check(game.endless and game.case_index == 0, "sonsuzda yeni gün gelmedi")
	_check(int(_saved().get_value("ilerleme", "gun", -1)) == saved_day, "sonsuz dedektiflik kayıtlı günü değiştirdi")


func _saved() -> ConfigFile:
	var config := ConfigFile.new()
	config.load(SAVE)
	return config


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
	var up := InputEventKey.new()
	up.keycode = code
	up.pressed = false
	root.push_input(up, true)


# İz defteri ve vaka panosu (ilk vaka çözüldükten sonra büroda)
func _collection() -> void:
	await _wait_state(game.State.OFFICE, 400)
	var borrower: String = _last_borrower
	_check(game.book.has_record(borrower, "foot"), "defterde ödünç alanın ayak izi kaydı yok")
	_check(_saved().get_value("defter", borrower + "_foot", false) == true, "defter kaydı yazılmadı")
	_check(game.board.cases.size() == 1 and game.board.cases[0]["borrower"] == borrower, "vaka panoya asılmadı")
	_check((_saved().get_value("pano", "vakalar", []) as Array).size() == 1, "pano kaydedilmedi")
	await _frames(90)
	await _shot("11_buro_pano")
	# Defter
	_tap(game.book.button_center)
	await _frames(10)
	_check(game.book.shown, "defter düğmesi defteri açmadı")
	var page: int = Settings.ANIMALS.find(borrower) / 2
	while game.book.page < page:
		_tap(game.book._arrow_rect(1).get_center())
		await _frames(6)
	_check(game.book.page == page, "defterin oku sayfayı çevirmedi")
	var slot: int = Settings.ANIMALS.find(borrower) % 2
	_tap(game.book.face_point(slot))
	await _frames(12)
	await _shot("12_defter")
	if page > 0:
		await _drag(Vector2(400, 400), Vector2(700, 400))
		await _frames(6)
		_check(game.book.page == page - 1, "kaydırma defter sayfasını çevirmedi")
	_check(game._ipucu().is_empty(), "defter açıkken ipucu eli görünüyor")
	await _double_back()
	await _frames(10)
	_check(not game.book.shown and game.state == game.State.OFFICE, "geri defteri kapatmadı")
	# Büyük pano
	_tap(game.office.to_global(Settings.BOARD_RECT.get_center()))
	await _frames(10)
	_check(game.board.shown, "panoya dokununca büyük pano açılmadı")
	_tap(game.board.photo_point(0))
	await _frames(15)
	await _shot("13_pano")
	_tap(Vector2(30, 700))
	await _frames(10)
	_check(not game.board.shown, "panonun dışına dokununca pano kapanmadı")


# Büroda vakayı verilen günün ilk vakasıyla değiştirir
func _force_day(d: int) -> void:
	await _wait_state(game.State.OFFICE, 400)
	game.day = d
	game.case_index = 0
	game.day_info = {}
	game._new_case()
	game.office.start(game.case, false)


# Vakanın ipuçlarını açıktaki yerlere koyar (büyüteçle aranır); vakanın yeri değiştiyse sürprizler de o yerin
func _open_clues() -> void:
	var info: Dictionary = Settings.PLACES[game.case["place"]]
	var spots: Array = info["spots"]
	for k in game.case["clues"].size():
		game.case["clues"][k]["find"] = "scan"
		game.case["clues"][k]["cover"] = -1
		game.case["clues"][k]["at"] = spots[k]
	game.case["surprises"] = {}
	for k in info["covers"].size():
		game.case["surprises"][k] = info["surprises"][k % info["surprises"].size()]
	game.lifted.resize(info["covers"].size())
	game.lifted.fill(false)


func _open() -> void:
	game = null
	if current_scene == null or current_scene.scene_file_path != MENU_SCENE:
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
	if current_scene and current_scene.has_method("_new_case"):
		game = current_scene
	else:
		_check(false, "oyun script'i yüklenemedi")


# Büro: sahibi girer, balon açılır; yola çık
func _office(first: bool) -> void:
	await _wait_state(game.State.OFFICE, 300)
	for k in 300:
		await process_frame
		if game.office.ready_to_go:
			break
	_check(game.office.ready_to_go, "büroda yola çık düğmesi hazır olmadı")
	_check(not game._ipucu().is_empty(), "büroda ipucu eli bir şey göstermiyor")
	if first:
		await _shot("0_buro")
	_tap(game.office.to_global(game.office.go_center()))
	await _wait_state(game.State.SCENE, 120)


# Olay yeri: sürpriz, açıktaki ipucu büyüteçle, örtü altındaki dokununca
func _scene(prefix: String) -> void:
	var scene: Node2D = game.scene
	var case: Dictionary = game.case
	await _frames(20)
	await _shot(prefix + "1_olay_yeri")
	_check(not game._ipucu().is_empty(), "olay yerinde ipucu eli bir şey göstermiyor")
	var clue_covers: Array = case["clues"].map(func(c: Dictionary) -> int: return c["cover"])
	for k in game.lifted.size():
		if not clue_covers.has(k):
			_tap(scene.cover_point(k))
			await _frames(30)
			_check(game.lifted[k] and not game.found.has(true), "ipucu olmayan örtü kalkmadı ya da ipucu buldu")
			await _shot(prefix + "2_surpriz")
			break
	for i in case["clues"].size():
		var clue: Dictionary = case["clues"][i]
		if clue["find"] == "dust":
			var at: Vector2 = scene.to_global(clue["at"])
			_touch(at, true, 0)
			for s in 8:
				_drag_event(at + Vector2(-50 + 100 * (s % 2), 10), 0)
				await process_frame
			_check(not game.found[i], "toz: kısa fırçalama izi hemen buldu")
			await _shot(prefix + "3_toz")
			for s in 30:
				_drag_event(at + Vector2(-60 + 120 * (s % 2), -20 + s), 0)
				await process_frame
			_touch(at, false, 0)
			await _frames(5)
		elif clue["find"] == "pieces":
			var pieces: Array[Dictionary] = scene.pieces_of(i)
			await _shot(prefix + "3_parcalar")
			await _drag(pieces[0]["at"], Vector2(640, 600))
			await _frames(5)
			_check(not scene.pieces_of(i)[0]["placed"], "uzağa bırakılan parça oturdu")
			for p in scene.pieces_of(i).size():
				var piece: Dictionary = scene.pieces_of(i)[p]
				await _drag(piece["at"], piece["slot"])
				await _frames(12)
				if p < scene.pieces_of(i).size() - 1:
					_check(not game.found[i], "fotoğraf bitmeden ipucu bulundu")
			_check(scene.pieces_of(i).all(func(piece: Dictionary) -> bool: return piece["placed"]), "parçalar oturmadı")
			await _shot(prefix + "3_fotograf")
		elif clue["cover"] != -1:
			_tap(scene.cover_point(clue["cover"]))
			await _frames(10)
		else:
			var start: Vector2 = scene.to_global(Settings.finger_for_lens(Settings.LENS_REST, scene._view.end.y))
			start.y = minf(start.y, 700.0)
			var target: Vector2 = scene.finger_for(i)
			_touch(start, true, 0)
			for s in 20:
				_drag_event(start.lerp(target, (s + 1) / 20.0), 0)
				await process_frame
			await _frames(4)
			_check(not game.found[i], "ipucu cam gelir gelmez bulundu (bekleme yok)")
			await _shot(prefix + "3_buyutec")
			await _frames(30)
			_touch(target, false, 0)
		_check(game.found[i], "ipucu bulunamadı: %d" % i)
	await _frames(40)
	await _shot(prefix + "4_kart_seritte")
	await _wait_state(game.State.LINEUP, 200)


func _lineup(prefix: String) -> void:
	var lineup: Node2D = game.lineup
	var case: Dictionary = game.case
	await _frames(50)
	await _shot(prefix + "5_supheliler")
	_check(lineup.active.size() == game.day_info["suspects"], "sırada şüpheli sayısı yanlış")
	_check(not game._ipucu().is_empty(), "sırada ipucu eli bir şey göstermiyor")
	for index in case["clues"].size():
		for k in 200:
			if not lineup._busy and lineup.clue_index == index:
				break
			await process_frame
		var clue: Dictionary = lineup.current_clue()
		var before: int = lineup.active.size()
		for id: String in lineup.active:
			if not Case.matches(case, id, clue):
				_tap(lineup.animals[id].center_global())
				await _frames(10)
				_check(not lineup.chosen.has(id), "uymayan hayvan seçildi: " + id)
				await _shot(prefix + "6_yanlis_%d" % index)
				break
		var right: Array = lineup.remaining()
		var expected := Case.filter(case, lineup.active, clue).size()
		for id: String in right:
			_tap(lineup.animals[id].center_global())
			await _frames(12)
		await _shot(prefix + "7_dogru_%d" % index)
		await _frames(140)
		if index < case["clues"].size() - 1:
			_check(lineup.active.size() == expected and expected < before, "%d. ipucunda eleme yanlış" % index)
			await _shot(prefix + "7_bank_%d" % index)
	await _wait_state(game.State.REVEAL, 300)


func _reveal() -> void:
	var reveal: Node2D = game.reveal
	for k in 200:
		await process_frame
		if reveal._ready_to_give:
			break
	_check(reveal._ready_to_give, "buluşta eşya verilmeye hazır olmadı")
	_check(reveal.borrower_animal.ashamed and not reveal.borrower_animal.happy, "yakalanan hayvan utanmıyor")
	await _shot("8_bulus_%d" % game.day)
	_check(not game._ipucu().is_empty(), "buluşta ipucu eli bir şey göstermiyor")
	var from: Vector2 = reveal.item.global_position
	await _drag(from, Vector2(640, 250))
	await _frames(30)
	_check(not reveal.given and reveal.item.get_parent() != reveal, "uzağa bırakılan eşya ödünç alana dönmedi")
	from = reveal.item.global_position
	await _drag(from, reveal.owner_animal.chest_global() + Vector2(0, Settings.DRAG_LIFT))
	await _frames(20)
	_check(reveal.given, "eşya sahibine verilmedi")
	_check(reveal.borrower_animal.ashamed, "ödünç alan eşyayı verince hemen utanmaktan vazgeçti")
	await _shot("9_kavusma_utanc")
	await _frames(int(Settings.FORGIVE_DELAY * 60.0) + 20)
	_check(not reveal.borrower_animal.ashamed and reveal.borrower_animal.happy, "sahibi affedince ödünç alan sevinmedi")
	await _shot("9_kavusma")
	var first_owner: String = game.case["owner"]
	_last_borrower = game.case["borrower"]
	await _wait_state(game.State.OFFICE, 400)
	_check(game.case["owner"] != first_owner, "yeni vaka başlamadı")


# Olay yerinde geri büroya döner; yola çık kaldığı yerden açar
func _back_from_scene() -> void:
	var scene: Node2D = game.scene
	var case: Dictionary = game.case
	await _frames(20)
	var lifted_cover := -1
	for k in game.lifted.size():
		var under := false
		for c: Dictionary in case["clues"]:
			under = under or c["cover"] == k
		if not under:
			_tap(scene.cover_point(k))
			lifted_cover = k
			break
	await _frames(20)
	await _double_back()
	await _wait_state(game.State.OFFICE, 200)
	_check(game.office.owner_animal != null, "büroda sahibi yok")
	for k in 100:
		await process_frame
		if game.office.ready_to_go:
			break
	_tap(game.office.to_global(game.office.go_center()))
	await _wait_state(game.State.SCENE, 120)
	_check(lifted_cover == -1 or game.lifted[lifted_cover], "geri dönünce kalkan örtü kayboldu")
	# Örtünün altındaki ipucu dokununca bulunur (ipucu, kalkmamış bir örtünün altına konur)
	for k in game.lifted.size():
		if not game.lifted[k]:
			case["clues"][0]["cover"] = k
			case["clues"][0]["at"] = Settings.PLACES["park"]["covers"][k]["at"]
			_tap(scene.cover_point(k))
			await _frames(30)
			_check(game.found[0], "örtünün altındaki ipucu dokununca bulunmadı")
			await _shot("10_ortu_alti")
			break
	# Son ipucu bulununca şüpheli sırası açılır; oradan geri de büroya döner
	await _wait_state(game.State.LINEUP, 200)
	await _frames(40)
	await _double_back()
	await _wait_state(game.State.OFFICE, 200)


func _back_to_menu() -> void:
	await _frames(30)
	await _double_back()
	for k in 300:
		await process_frame
		if current_scene and current_scene.scene_file_path == MENU_SCENE and not root.get_node("SahneGecis").gecis_suruyor:
			break
	_check(current_scene != null and current_scene.scene_file_path == MENU_SCENE, "geri ana menüye dönmedi")


func _double_back() -> void:
	var c: Vector2 = game.back_button.get_global_rect().get_center()
	_tap(c)
	await _frames(30)
	_tap(c)


func _wait_state(s: int, frames: int = 300) -> void:
	for k in frames:
		await process_frame
		if game.state == s:
			return
	_check(false, "beklenen duruma geçilmedi: %d (şu an %d)" % [s, game.state])


func _drag(from: Vector2, to: Vector2) -> void:
	_touch(from, true, 0)
	await process_frame
	for s in 15:
		_drag_event(from.lerp(to, (s + 1) / 15.0), 0)
		await process_frame
	_touch(to, false, 0)
	await process_frame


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
