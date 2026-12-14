extends Control
# Hayvan Denizaltısı (SubGame): 4-8 yaş, yatay ekran, hiç yazı yok, premium oyun (plan: kök ROADMAP.md 16. bölüm).
# Limanda iskelede günün kaptanı (cam dalış başlıklı hayvan), suda turuncu denizaltı; sağda bir deniz canlısı sudan
# başını çıkarır ve üstte görev balonu açılır (canlı + görevin simgesi + sayı noktaları). Çocuk kaptanı denizaltının
# kapağına sürükler (biner, lombozda görünür), dalış simidine dokunur: denizaltı dalar, kamera onu izleyerek aşağı
# kayar, balon sağ üst köşeye küçülür. Çocuk denizaltıyı parmağıyla sürer (parmağı yumuşakça izler; kayalara,
# yüzeye ve kenarlara değince seker). Görev yerine yaklaşınca denizaltı kendiliğinden park eder. Görevler (gorev.gd):
#   Ağa dolanan kaplumbağa: ağın düğümlerine dokun (kıskaç uzanıp keser; düğüm sayısı balondaki noktalar kadar),
#   ağ çözülüp dibe düşer, kaplumbağa sevinir; dipteki ağa dokun, kıskaç onu sepete alır.
#   Deniz temizliği (yunus yavrusu): dipteki çöplere (şişe, kutu, terlik; balondaki noktalar kadar) tek tek dokun,
#   kıskaç her birini tutup arkadaki sepete koyar; hepsi bitince solgun mercanlar renklenir, balıklar geri gelir.
#   Karanlık mağara (ahtapot): dalınca su gittikçe loşlaşır, denizaltının burnundaki fener yanar. Görev yerinde
#   parmakla feneri gezdir: karanlıkta saklanan parlak yavru balıklar (balondaki noktalar kadar) ışıkta kalınca
#   bulunur; hepsi bulununca mağara aydınlanır, ahtapot ortaya çıkıp sevinir.
#   Kaybolan yavru (yunus / balina / fok): limanda annesi yardım ister. Görev yerinde yosun öbeklerine dokun, kıskaç
#   aralar (boş öbeğin arkasında kabuk çıkar); yavru bulununca denizaltının arkasından gelir. Onu yarı derinlikte
#   bekleyen 2-3 anneden kendi türündekine sür: yanlış anne nazikçe başını sallar; doğrusunda kavuşurlar.
#   Batık sandık (yengeç): kum yığınlarına dokun, kıskaç kazar; sandık çıkınca kaldırma balonu bağlanır; balona
#   basılı tut, şişer; dolunca sandık yükselir ve açılır (içinden kabuklar, oyuncak top).
# Görev yeri her dalışta sağda ya da solda olur; dalışın bittiği yerden renkli şamandıralı ipler iner: balondaki
# renkteki ip görev yerine gider, öbür renk (varsa) öbür yandaki büyük deniz kabuğu sürprizine. İki görevli dalışta aynı
# yerde iki görev sırayla yapılır (ör. ağdaki kaplumbağa + çöpler); iki alet de takılır.
# Kaptan binince iskelede alet rafı açılır (günün zorluğunda tools > 0): görevin aletini (balondaki simgede görünür: makas, kıskaç,
# fener) denizaltıya sürükle; yanlış alet nazikçe rafa döner. Dalış simidi alet takılınca parlar.
# Denizaltı kayalara, dibe ve yüzeye değince yumuşakça seker (boing).
# Sonunda canlı denizaltının çevresinde yüzer, kalpler; denizaltı yüzeye çıkar, sıradaki görev gelir. Skor, süre,
# can, oksijen yok.
# Günler: her gün 3 dalış (kaptan bütün gün aynı); gün bitince limanda kaptan dans eder, üstteki yıldız dolar; 12.
# günden sonra final ekranı (OyunBitti; sonsuz dalış: rastgele dalışlar, kaydedilmez). 7. günden sonra akıntı
# denizaltıyı hafifçe yana iter (ok biçimli kabarcıklar). Gün user://hayvan_denizaltisi.cfg'ye kaydedilir.
# Dalışta yarı derinlikte bir deniz canlısı yanından geçer (passer): ona dokununca flaş patlar, fotoğrafı albüme girer
# (album.gd; limanda sağ alttaki düğme). Biten her görevden bir hatıra limanın gökyüzündeki kabuk ipine asılır
# (kabuk_rafi.gd). Albüm ve ip de kaydedilir (sonsuz dalışta da).
#
# Ayarlar ayarlar.gd'de. Dünya (World) tek uzun sahne: yukarıda liman, aşağısı deniz; kamera (camera) dünyanın
# ekranın tepesindeki yeri. Dokunmayı bu script okur: aynı anda tek parmak, geri düğmesine düşen dokunuş düğmeye
# gider. Denizde geri düğmesi limana (yeni görev), limanda ana menüye döner.

const Animal := preload("res://oyunlar/hayvan_denizaltisi/hayvan.gd")
const Sub := preload("res://oyunlar/hayvan_denizaltisi/denizalti.gd")
const Sea := preload("res://oyunlar/hayvan_denizaltisi/deniz.gd")
const Net := preload("res://oyunlar/hayvan_denizaltisi/ag.gd")
const Litter := preload("res://oyunlar/hayvan_denizaltisi/copler.gd")
const Shelf := preload("res://oyunlar/hayvan_denizaltisi/aletler.gd")
const Darkness := preload("res://oyunlar/hayvan_denizaltisi/karanlik.gd")
const Glows := preload("res://oyunlar/hayvan_denizaltisi/isiltilar.gd")
const Weeds := preload("res://oyunlar/hayvan_denizaltisi/yosunlar.gd")
const Chest := preload("res://oyunlar/hayvan_denizaltisi/sandik.gd")
const Corals := preload("res://oyunlar/hayvan_denizaltisi/mercanlar.gd")
const Creature := preload("res://oyunlar/hayvan_denizaltisi/canli.gd")
const Bubble := preload("res://oyunlar/hayvan_denizaltisi/gorev_balonu.gd")
const DiveButton := preload("res://oyunlar/hayvan_denizaltisi/dalis_dugmesi.gd")
const Effects := preload("res://oyunlar/hayvan_denizaltisi/efektler.gd")
const Sounds := preload("res://oyunlar/hayvan_denizaltisi/sesler.gd")
const Settings := preload("res://oyunlar/hayvan_denizaltisi/ayarlar.gd")
const Mission := preload("res://oyunlar/hayvan_denizaltisi/gorev.gd")
const Stars := preload("res://oyunlar/hayvan_denizaltisi/yildizlar.gd")
const Album := preload("res://oyunlar/hayvan_denizaltisi/album.gd")
const Keepsakes := preload("res://oyunlar/hayvan_denizaltisi/kabuk_rafi.gd")
const TEX_CHARACTER: Texture2D = preload("res://oyunlar/hayvan_denizaltisi/gorseller/kart_kaptan.svg")
const SAVE_PATH := "user://hayvan_denizaltisi.cfg"
const HoldButton := preload("res://ortak/basili_geri_dugmesi.gd")

## Sepetteki çöplerin renkleri (görselin ana rengi)
const LITTER_COLORS := {"sise": Color("bdf0d8"), "kutu": Color("ff6b6b"), "terlik": Color("ffb347")}

enum State { TRANSITION, PLAYING, CELEBRATING }

@export_enum("dikey", "yatay") var ekran_yonu: String = "yatay"

@onready var world: Node2D = $World
@onready var sea: Sea = $World/Sea
@onready var creature: Creature = $World/Creature
@onready var net: Net = $World/Net
@onready var litter: Litter = $World/Litter
@onready var shelf: Shelf = $World/Shelf
@onready var darkness: Darkness = $World/Darkness
@onready var glows: Glows = $World/Glows
@onready var weeds: Weeds = $World/Weeds
@onready var chest: Chest = $World/Chest
@onready var stars: Stars = $Stars
@onready var album: Album = $Album
@onready var keepsakes: Keepsakes = $World/Keepsakes
@onready var corals: Corals = $World/Corals
@onready var mothers_node: Node2D = $World/Mothers
@onready var sub: Sub = $World/Sub
@onready var animals: Node2D = $World/Animals
@onready var dive_button: DiveButton = $World/DiveButton
@onready var effects: Effects = $World/Effects
@onready var bubble: Bubble = $Bubble
@onready var curtain: ColorRect = $Curtain
@onready var back_button: HoldButton = $BackButton
@onready var sounds: Sounds = $Sounds

var state: State = State.TRANSITION
var screen: String = "dock"             # "dock" (liman) ya da "sea" (dalış)
var next_mission: String = ""           # boş değilse sıradaki görev bu olur (testler)
var day: int = 0                        # bugün (0'dan)
var served: int = 0                     # bugün biten dalış
var day_jobs: Array = []                # günün dalışları (gorev.gd make_day)
var endless: bool = false               # sonsuz dalış (oyun bittikten sonra)
var passer: Creature                    # dalışta yanından geçen canlı (fotoğrafı çekilir)
var snapped: bool = false               # bu dalışta fotoğraf çekildi
var _passer_dir: float = 1.0
var _new_keepsake: bool = false
var _flash: ColorRect
var job: Dictionary = {}                # görev (gorev.gd make)
var steps: Array = []
var step: int = 0
var plan: Dictionary = {}               # yerleşim (ayarlar.gd layout)
var camera: float = 0.0                 # dünyanın ekranın tepesindeki yeri (y)
var idle_time: float = 0.0
var run_id: int = 0                     # görev değişince eski beklemeler devam etmesin

var captain: Animal                     # iskeledeki kaptan (binince silinir; lombozda yenisi görünür)

var carried: int = -1                   # kıskaçtaki çöp (-1 yok)
var mothers: Array[Creature] = []       # yavru görevindeki anneler (job["mothers"] sırasıyla)
var following: bool = false             # yavru denizaltının arkasından geliyor
var inflating: bool = false             # balona basılı tutuluyor

var _mother_wait: Array[float] = []     # yanlış anneye tekrar tepki için bekleme
var _reunited: int = -1                 # yavrusuna kavuşan anne
var _puff_time: float = 0.0
var _mounted: Array[String] = []        # takılan aletler (iki görevli dalışta iki alet)
var _decoy_seen: bool = false

var _finger: int = -1
var _holding_captain: bool = false
var _holding_tool: int = -1             # tutulan raf aleti (-1 yok)
var _holding_coral: int = -1            # tutulan yavru mercan (-1 yok)
var _view: Vector2
var _area: Rect2


func _ready() -> void:
	for problem in Settings.problems():
		push_error("Hayvan Denizaltısı ayarları: " + problem)
	passer = Creature.new()
	passer.z_index = 1
	passer.visible = false
	world.add_child(passer)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.z_index = 70
	add_child(_flash)
	album.photo_tapped.connect(func(id: String) -> void: sounds.play(Settings.CREATURES[id]["voice"], 1.1))
	_load_progress()
	back_button.completed.connect(_on_back)
	stars.setup(Settings.DAYS.size())
	sub.bumped.connect(func() -> void: sounds.play("boing", randf_range(0.95, 1.1)))
	glows.found.connect(_on_glow_found)
	_layout()
	EkranYardimcisi.degisince(_layout)
	get_viewport().size_changed.connect(_layout)
	_start_day(day, false)
	IpucuEli.ekle(self, "hayvan_denizaltisi", _ipucu)
	OyunBitti.kisayol(self, _dev_finish_day)
	if OyunBitti.tamamlandi_mi("hayvan_denizaltisi"):
		_oyun_bitti(true)


func _exit_tree() -> void:
	_set_back_capture(false)


func _on_back() -> void:
	if album.shown:
		back_button.reset()                 # sahne değişmiyor: düğme yeniden çalışsın
		_close_album()
	elif screen != "dock":
		back_button.reset()                 # sahne değişmiyor: düğme yeniden çalışsın
		_back_to_dock()
	else:
		SahneGecis.ana_menuye_don()


# Denizdeyken Android geri tuşu / Escape limana döner
func _set_back_capture(on: bool) -> void:
	if on:
		SahneGecis.geri_yakalayici = _back_to_dock
	elif SahneGecis.geri_yakalayici.is_valid() and SahneGecis.geri_yakalayici.get_object() == self:
		SahneGecis.geri_yakalayici = Callable()


func _back_to_dock() -> void:
	if screen == "dock":
		return
	_release()
	run_id += 1
	state = State.TRANSITION
	var id := run_id
	await _fade(1.0)
	if id == run_id:
		_new_mission()


func _current() -> Dictionary:
	return steps[step] if step < steps.size() else {}


## Ekrandaki bir noktanın dünyadaki yeri
func to_world(point: Vector2) -> Vector2:
	return point - world.global_position


## Dünyadaki bir noktanın ekrandaki yeri
func to_screen(point: Vector2) -> Vector2:
	return world.to_global(point)


# Başlangıç ipucu eli: kaptanı kapağa sürükle; dalış simidine dokun; denizaltıyı görev yerine sür; düğüme / ağa dokun
func _ipucu() -> Dictionary:
	if state != State.PLAYING or _finger != -1 or album.shown:
		return {}
	match _current().get("kind", -1):
		Settings.Kind.BOARD:
			if is_instance_valid(captain):
				return IpucuEli.surukle(captain.center_global(), sub.hatch_global())
		Settings.Kind.CHOOSE:
			var t := shelf.index_of(_next_tool())
			if t >= 0:
				return IpucuEli.surukle(shelf.tool_global(t), sub.global_position)
		Settings.Kind.DIVE:
			return IpucuEli.dokun(dive_button.global_position)
		Settings.Kind.STEER:
			return IpucuEli.surukle(sub.global_position, to_screen(plan["park"]))
		Settings.Kind.CUT:
			var i := net.first_knot()
			if i >= 0:
				return IpucuEli.dokun(net.knot_global(i))
		Settings.Kind.GRAB:
			if _current()["target"] == "net":
				return IpucuEli.dokun(net.pile_global())
			var k := litter.first()
			if k >= 0 and not sub.arm_busy():
				return IpucuEli.dokun(litter.item_global(k))
		Settings.Kind.LIGHT:
			var g := glows.first()
			if g >= 0:
				return IpucuEli.surukle(to_screen(sub.beam_origin()) + sub.beam_dir * 120.0, glows.glow_global(g))
		Settings.Kind.PART:
			for i in weeds.points.size():
				if weeds.opened[i] == 0.0 and not sub.arm_busy():
					return IpucuEli.dokun(weeds.clump_global(i))
		Settings.Kind.LEAD:
			var m: int = job["mothers"].find(job["creature"])
			if m >= 0 and m < mothers.size():
				return IpucuEli.surukle(sub.global_position, mothers[m].global_position)
		Settings.Kind.DIG:
			if chest.piles > 0 and not sub.arm_busy():
				return IpucuEli.dokun(chest.pile_global())
		Settings.Kind.INFLATE:
			return IpucuEli.basili_tut(to_screen(chest.position + chest.balloon_center()))
		Settings.Kind.PLANT:
			var c := corals.first()
			if c >= 0 and corals.matching_bed(c) >= 0:
				return IpucuEli.surukle(corals.piece_global(c), corals.bed_global(corals.matching_bed(c)))
	return {}


# --- Yerleşim ---

func _layout() -> void:
	_view = get_viewport_rect().size
	_area = EkranYardimcisi.tasarim_alani()
	var back := Rect2(back_button.position, back_button.size)
	plan = Settings.layout(_view, _area, EkranYardimcisi.kenar_payi(SIDE_RIGHT, 40.0), back, float(job.get("side", 1.0)))
	sea.layout(_view, _area, plan)
	curtain.size = _view
	_flash.size = _view
	album.layout(_view, _area, plan["album_at"], plan["album_radius"])
	keepsakes.layout(plan["keepsakes_from"], plan["keepsakes_to"])
	sub.setup(plan["sub"])
	sub.bounds = plan["bounds"]
	sub.obstacles = sea.obstacles()
	shelf.relayout(plan["tools"])
	stars.layout(plan["stars_center"], plan["stars_width"])
	darkness.setup(Rect2(-60.0, plan["water_y"], _view.x + 120.0, plan["floor_y"] + _view.y + 300.0 - plan["water_y"]),
		plan["water_y"] + 300.0, plan["floor_y"] - 560.0)
	darkness.set_beam_shape(Settings.BEAM_LENGTH, Settings.BEAM_HALF)
	dive_button.radius = plan["dive_radius"]
	dive_button.position = plan["dive"]
	_place_bubble()
	if state == State.PLAYING and screen == "dock":
		if not sub.steering:
			sub.position = plan["dock_sub"]
		creature.position = plan["dock_creature"]
		if is_instance_valid(captain) and not _holding_captain:
			captain.position = plan["captain"]
	elif screen == "sea" and steps.size() > 0:
		net.position = plan["site"]
		litter.position = plan["site"]
		glows.position = plan["site"]
		weeds.position = plan["site"]
		chest.position = _chest_spot()
		corals.position = plan["site"]
		for i in mothers.size():
			if i != _reunited:
				mothers[i].position = _mother_spot(i)
		if not net.fallen > 0.0 and not following and _reunited < 0 and job["mission"] != "sandik":
			creature.position = plan["site"]
		if not int(_current().get("kind", -1)) in [Settings.Kind.STEER, Settings.Kind.LEAD] and _reunited < 0:
			sub.position = plan["park"]


# Balon: limanda üstte büyük; denizde sağ üst köşede küçük
func _place_bubble() -> void:
	var size: float = plan["bubble_size"]
	if screen == "dock":
		bubble.position = plan["bubble"]
		return
	var k := 0.55
	var back := Rect2(back_button.position, back_button.size)
	var pad := EkranYardimcisi.kenar_payi(SIDE_RIGHT, 40.0)
	bubble.position = Vector2(_view.x - pad - size * 1.75 * k * 0.5 - 6.0, back.position.y + size * k * 0.5 + 4.0)


# --- Görev akışı ---

func _new_mission() -> void:
	run_id += 1
	var id := run_id
	state = State.TRANSITION
	screen = "dock"
	_set_back_capture(false)
	_release()
	if next_mission != "":
		var level: Dictionary = (Settings.day_info(day, endless)["level"] as Dictionary).duplicate()
		level["double"] = 0.0
		job = Mission.make(next_mission, level, day_jobs[0]["captain"] if not day_jobs.is_empty() else "")
		next_mission = ""
	elif served < day_jobs.size():
		job = day_jobs[served]
	else:
		job = Mission.make_day(day, endless)[0]
	for problem in Mission.problems(job):
		push_error("Hayvan Denizaltısı görevi: " + problem)
	steps = Mission.steps(job)
	step = 0
	sea.garden = _has("mercan")             # bahçede görev yerinin kayası yok (engeller _layout'ta)
	sea.realm = job["realm"]
	sea.seed_value = job["seed"]
	sea.surprise = job["surprise"]
	sea.clear = _clear_ranges()
	_layout()                               # görev yerinin yanı (side) bu görevle değişir
	idle_time = 0.0
	camera = 0.0
	world.position = Vector2.ZERO
	# Denizaltı limanda, boş
	sub.steering = false
	sub.velocity = Vector2.ZERO
	sub.floating = true
	sub.facing = 1.0
	sub.carrying = false
	sub.hatch_open = 0.0
	sub.arm_t = 0.0
	sub.set_captain("")
	sub.position = plan["dock_sub"]
	dive_button.visible = true
	dive_button.active = false
	# Kaptan iskelede (dalış başlığıyla)
	if is_instance_valid(captain):
		captain.queue_free()
	captain = Animal.new()
	captain.setup(Settings.animal(job["captain"]), plan["animal"])
	captain.position = plan["captain"]
	captain.dress(true)
	captain.set_happy()
	animals.add_child(captain)
	# Canlı suyun altında bekler; ağ görev yerinde
	var baby_mission: bool = job["mission"] == "yavru"
	creature.setup(job["creature"], _creature_size() * (Settings.MOTHER_SIZE if baby_mission else 1.0))
	creature.facing = -1.0
	creature.struggling = false
	creature.visible = true
	creature.scale = Vector2.ONE
	creature.position = plan["dock_creature"] + Vector2(0.0, plan["creature"] * 0.6)
	net.setup(job["count"], Vector2(plan["creature"] * 0.62, plan["creature"] * 0.44),
		Vector2(_side() * 110.0, 150.0), Vector2(0.0, sea.sand_y(plan["site"].x) - plan["site"].y - 14.0))
	net.position = plan["site"]
	net.visible = false
	_setup_litter()
	litter.visible = false
	carried = -1
	sub.basket_colors.clear()
	sea.bloom = 0.0 if _has("cop") or _has("mercan") else 1.0
	_setup_corals()
	sea.fish = 0.0
	sea.ropes.clear()
	sea.shell = 0.0
	sea.current = 0.0
	sub.drift = Vector2.ZERO
	_decoy_seen = false
	# Alet rafı (kaptan binince açılır); seçim yoksa alet baştan takılı
	shelf.setup(job["options"], plan["tools"], Settings.TOOL_SIZE)
	_mounted.clear()
	sub.tool = "" if not job["options"].is_empty() else job["tool"]
	sub.lantern_on = false
	sub.beam_dir = Vector2.RIGHT
	darkness.strength = 0.0
	glows.setup(_glow_points() if job["mission"] == "magara" else [], plan["animal"] * 0.13)
	glows.position = plan["site"]
	glows.visible = false
	# Yavru görevi: yosun öbekleri ve anneler (dalınca görünür)
	following = false
	_reunited = -1
	var bases: Array = []
	if baby_mission:
		for i in Settings.WEEDS:
			var x := (-150.0 + i * 170.0) * _side()
			bases.append(Vector2(x, sea.sand_y(plan["site"].x + x) - plan["site"].y + 10.0))
	weeds.setup(bases, Settings.WEED_HEIGHT)
	weeds.position = plan["site"]
	for m in mothers:
		m.queue_free()
	mothers.clear()
	_mother_wait.clear()
	for i in job["mothers"].size():
		var mother := Creature.new()
		mother.setup(job["mothers"][i], float(plan["creature"]) * float(Settings.CREATURES[job["mothers"][i]]["size"]) * Settings.MOTHER_SIZE)
		mothers_node.add_child(mother)
		mother.position = _mother_spot(i)
		mother.facing = -1.0 if mother.position.x > _view.x * 0.5 else 1.0
		mothers.append(mother)
		_mother_wait.append(0.0)
	mothers_node.visible = false
	# Batık sandık
	inflating = false
	chest.setup(job["count"] if job["mission"] == "sandik" else 0, plan["animal"] * 0.62)
	chest.position = _chest_spot()
	chest.sand = Settings.REALMS[job["realm"]]["sand"][0]
	chest.sand_dark = Settings.REALMS[job["realm"]]["sand"][1]
	weeds.sand = chest.sand
	corals.sand = chest.sand_dark
	chest.visible = false
	bubble.pop_out()
	_place_bubble()
	passer.visible = false
	album.show_button = true
	await _fade(0.0)
	if id != run_id:
		return
	_pop_keepsake()
	# Canlı sudan başını çıkarır, balon açılır
	var tween := creature.create_tween()
	tween.tween_property(creature, "position", plan["dock_creature"], 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sounds.play("kabarcik")
	effects.bubbles(plan["dock_creature"], plan["creature"] * 0.5, 6)
	if not await _wait(0.45, id):
		return
	bubble.show_mission(job["creature"], job["mission"], plan["bubble_size"], job["dots"], Settings.BUOY_COLORS[job["rope"]],
		job["second"], job["second_dots"])
	_creature_voice(randf_range(0.95, 1.05))
	if not await _wait(0.3, id):
		return
	captain.watch(sub.hatch_global())
	state = State.PLAYING


# Görevin oynandığı yerler (görev yerine göre x aralıkları): dipteki süsler buraya konmaz
func _clear_ranges() -> Array:
	var side: float = job["side"]
	var out: Array = [[-190.0, 190.0]]
	if _has("cop"):
		out.append([side * (Settings.LITTER_SPAN.x - 40.0), side * Settings.LITTER_SPAN.y])
	if _has("yavru"):
		out.append([side * -240.0, side * 290.0])
	if _has("sandik"):
		out.append([side * -230.0, 0.0])
	if _has("mercan"):
		var n := float(job["corals"].size())
		var bed := n * 0.5 * Settings.BED_GAP + 20.0
		var tray := n * 0.5 * Settings.TRAY_GAP + 20.0
		out.append([side * 20.0 - bed, side * 20.0 + bed])
		out.append([-side * 610.0 - tray, -side * 610.0 + tray])
	return out


# Çöpler görev yerinin solunda, denizaltının önündeki kumda (eşit aralıklı, biraz kaydırılmış)
func _setup_litter() -> void:
	var site: Vector2 = plan["site"]
	var count: int = job["litter"].size()
	var item := float(plan["animal"]) * Settings.LITTER_SIZE
	var points: Array = []
	for i in count:
		var t := (i + 0.5) / maxf(1.0, count)
		var x := (lerpf(Settings.LITTER_SPAN.x, Settings.LITTER_SPAN.y, t) + randf_range(-14.0, 14.0)) * _side()
		points.append(Vector2(x, sea.sand_y(site.x + x) - site.y - item * 0.22))
	litter.setup(job["litter"], points, item)
	litter.position = site


# Işıltılar: parkta burnun önünde, fener açısının içinde, ekranda görünür ve birbirinden uzak (görev yerine göre)
func _glow_points() -> Array:
	var site: Vector2 = plan["site"]
	var nose: Vector2 = plan["park"] + Vector2(0.44 * _side(), -0.06) * float(plan["sub"])
	var left := maxf(_area.position.x + 60.0, EkranYardimcisi.kenar_payi(SIDE_LEFT, 40.0) + 40.0)
	var view_top: float = plan["camera_max"] + _area.position.y + 150.0
	var right := minf(_area.end.x - 60.0, _view.x - EkranYardimcisi.kenar_payi(SIDE_RIGHT, 40.0) - 40.0)
	var out: Array = []
	for attempt in 400:
		if out.size() >= job["count"]:
			break
		var a := randf_range(Settings.GLOW_ANGLE.x, Settings.GLOW_ANGLE.y)
		var dir := Vector2.from_angle(a) * Vector2(_side(), 1.0)
		var p := nose + dir * randf_range(Settings.GLOW_DISTANCE.x, Settings.GLOW_DISTANCE.y)
		if p.y < view_top or p.y > sea.sand_y(p.x) - 50.0 or p.x > right or p.x < left:
			continue
		if p.distance_to(site) < plan["creature"] * 0.6:
			continue
		var near := false
		for q: Vector2 in out:
			if (q + site).distance_to(p) < 120.0:
				near = true
		if not near:
			out.append(p - site)
	# Yedek: yay üstünde eşit aralıklı (çok dar ekranda)
	var k := 0
	while out.size() < job["count"]:
		var a := lerpf(Settings.GLOW_ANGLE.x, Settings.GLOW_ANGLE.y, (k + 0.5) / float(job["count"]))
		out.append(nose + Vector2.from_angle(a) * Vector2(_side(), 1.0) * Settings.GLOW_DISTANCE.x - site)
		k += 1
	return out


func _side() -> float:
	return float(plan.get("side", 1.0))


## Bu dalışta (ana ya da ikinci) bu görev var mı
func _has(mission: String) -> bool:
	return job.get("mission", "") == mission or job.get("second", "") == mission


## Raftan takılacak sıradaki alet
func _next_tool() -> String:
	for t in job["tools"]:
		if not t in _mounted:
			return t
	return ""


func _creature_size() -> float:
	return float(plan["creature"]) * float(Settings.CREATURES[job["creature"]]["size"])


# Annelerin yeri: 3 anne üç yerde; 2 anne ilk ve son yerde
func _mother_spot(i: int) -> Vector2:
	var spots: Array = plan["mothers"]
	if job["mothers"].size() == 2:
		return spots[0] if i == 0 else spots[2]
	return spots[i]


# Sandık denizaltının önünde, kumda
func _chest_spot() -> Vector2:
	var x: float = plan["site"].x - _side() * 110.0
	return Vector2(x, sea.sand_y(x) + plan["animal"] * 0.1)


func _creature_voice(pitch: float = 1.0) -> void:
	sounds.play(Settings.CREATURES[job["creature"]]["voice"], pitch)


func _advance() -> void:
	step += 1
	idle_time = 0.0
	_active_tool()
	_update_drift()
	if step >= steps.size():
		_finish_mission()


# Akıntı yalnızca sürerken iter (görev yerinde park edince durur)
func _update_drift() -> void:
	var kind := int(_current().get("kind", -1))
	var on: bool = screen == "sea" and (kind == Settings.Kind.STEER or kind == Settings.Kind.LEAD)
	sub.drift = Vector2(float(job.get("current", 0.0)) * Settings.CURRENT_SPEED, 0.0) if on else Vector2.ZERO


# İki aletli dalışta kolun ucu sıradaki işe göre değişir (makas keser, kıskaç tutar)
func _active_tool() -> void:
	if job["tools"].size() < 2 or not job["tools"].all(func(t: String) -> bool: return t in _mounted or job["options"].is_empty()):
		return
	match int(_current().get("kind", -1)):
		Settings.Kind.CUT:
			sub.tool = "makas"
		Settings.Kind.GRAB:
			sub.tool = "kiskac"
		Settings.Kind.DIG, Settings.Kind.INFLATE:
			sub.tool = "" if chest.attached else "balon"


func _board() -> void:
	var id := run_id
	state = State.TRANSITION
	_holding_captain = false
	sounds.play("binis")
	var tween := sub.create_tween()
	tween.tween_property(sub, "hatch_open", 1.0, 0.2)
	captain.unwatch()
	captain.step_in(sub.hatch_global(), func() -> void:
		sub.set_captain(job["captain"])
		var close := sub.create_tween()
		close.tween_property(sub, "hatch_open", 0.0, 0.2))
	captain = null
	if not await _wait(0.75, id):
		return
	sub.captain().cheer()
	state = State.PLAYING
	_advance()
	if _current()["kind"] == Settings.Kind.CHOOSE:
		shelf.appear()
		sounds.play("pop")
	_active_tool()
	dive_button.active = _current()["kind"] == Settings.Kind.DIVE


# Doğru alet denizaltıya takılır
func _mount_tool(i: int) -> void:
	var id := run_id
	state = State.TRANSITION
	shelf.stow(i, sub.global_position)
	if not await _wait(0.4, id):
		return
	_mounted.append(shelf.ids[i])
	sub.tool = shelf.ids[i]
	sounds.play("fener")
	sounds.play("tut")
	effects.sparkle(sub.position, plan["animal"] * 0.5)
	if _next_tool() == "":
		shelf.vanish()
	var hero := sub.captain()
	if is_instance_valid(hero):
		hero.cheer()
	if not await _wait(0.3, id):
		return
	state = State.PLAYING
	_advance()
	dive_button.active = _current()["kind"] == Settings.Kind.DIVE


# Yanlış alet: nazikçe rafa döner
func _wrong_tool(i: int) -> void:
	shelf.send_home(i)
	sounds.play("hayir")
	bubble.pulse()


func _dive() -> void:
	var id := run_id
	state = State.TRANSITION
	screen = "sea"
	_set_back_capture(true)
	dive_button.press()
	sounds.play("blup")
	effects.bubbles(sub.position, plan["sub"] * 0.5, 10)
	# Balon köşeye küçülür
	var corner := bubble.create_tween()
	var k := 0.55
	var size: float = plan["bubble_size"]
	var back := Rect2(back_button.position, back_button.size)
	var pad := EkranYardimcisi.kenar_payi(SIDE_RIGHT, 40.0)
	corner.tween_property(bubble, "position", Vector2(_view.x - pad - size * 1.75 * k * 0.5 - 6.0, back.position.y + size * k * 0.5 + 4.0), 0.5)
	corner.parallel().tween_property(bubble, "scale", Vector2.ONE * k, 0.5)
	bubble.base = k
	# Canlı dalar; ağıyla görev yerinde bekler
	var down := creature.create_tween()
	down.tween_property(creature, "position:y", creature.position.y + plan["creature"], 0.4)
	down.tween_callback(func() -> void:
		creature.position = plan["site"]
		creature.facing = -_side()
		creature.struggling = job["mission"] == "ag"
		net.visible = job["mission"] == "ag"
		litter.visible = _has("cop")
		if job["mission"] == "magara":
			creature.visible = false            # mağarada saklanır; ışıltılar bulununca çıkar
			creature.scale = Vector2.ZERO
		elif job["mission"] == "yavru":
			# Yavru bir yosun öbeğinin arkasında saklanır; anneler yarı derinlikte bekler
			creature.setup(job["creature"], _creature_size())
			creature.position = plan["site"] + weeds.points[job["hide"]] + Vector2(0.0, -Settings.WEED_HEIGHT * 0.4)
			creature.facing = -_side()
			mothers_node.visible = true
		elif job["mission"] == "sandik":
			# Yengeç kayanın üstünde bekler; sandık kumda
			creature.position = sea.site_rock() + Vector2(0.0, -plan["creature"] * 0.42)
			chest.visible = true
		corals.visible = _has("mercan"))
	sub.floating = false
	# Akıntı (varsa): ok biçimli kabarcıklar; sürerken denizaltıyı hafifçe yana iter
	sea.current = job["current"]
	# Şamandıra ipleri: balondaki renk görev yerine, öbürü sürpriz yerine
	sea.ropes = [[Settings.BUOY_COLORS[job["rope"]], plan["park"]]]
	if job["decoy"] != "":
		sea.ropes.append([Settings.BUOY_COLORS[job["decoy"]], plan["decoy"]])
	if job["mission"] == "magara":
		# Su loşlaşır, fener yanar
		sub.lantern_on = true
		sounds.play("fener")
		glows.visible = true
		darkness.strength = 1.0
	var tween := sub.create_tween()
	tween.tween_interval(0.2)
	tween.tween_property(sub, "position", plan["dive_to"], Settings.DIVE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not await _wait(0.5, id):
		return
	dive_button.visible = false
	album.show_button = false
	if not await _wait(Settings.DIVE_TIME - 0.3, id):
		return
	state = State.PLAYING
	_spawn_passer()
	_advance()


# Görev yerine yetişti: denizaltı canlının soluna park eder, sağa döner
func _arrive() -> void:
	var id := run_id
	_release()
	state = State.TRANSITION
	sub.steering = false
	sub.velocity = Vector2.ZERO             # eski hız yönü çevirmesin
	sub.facing = _side()
	var tween := sub.create_tween()
	tween.tween_property(sub, "position", plan["park"], 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	sounds.play("kabarcik")
	if not await _wait(0.55, id):
		return
	sub.velocity = Vector2.ZERO
	state = State.PLAYING
	_advance()


func _cut(i: int) -> void:
	var id := run_id
	sub.reach(net.knot_global(i), func() -> void:
		if id != run_id:
			return
		net.cut_knot(i)
		sounds.play("cit", randf_range(0.95, 1.1))
		effects.bubbles(net.position + net.knots[i], plan["animal"] * 0.25, 4)
		effects.sparkle(net.position + net.knots[i], plan["animal"] * 0.4)
		if net.remaining() == 0:
			_net_free())


func _net_free() -> void:
	var id := run_id
	state = State.TRANSITION
	creature.struggling = false
	net.fall()
	sounds.play("kopus")
	if not await _wait(0.5, id):
		return
	creature.cheer()
	_creature_voice()
	effects.hearts(creature.position + Vector2(0.0, -plan["creature"] * 0.3), plan["animal"], 5)
	if not await _wait(0.6, id):
		return
	state = State.PLAYING
	_advance()


func _grab_net() -> void:
	var id := run_id
	state = State.TRANSITION
	sub.reach(net.pile_global(), func() -> void:
		if id != run_id:
			return
		net.take()
		sounds.play("tut")
		effects.bubbles(net.position + net.pile, plan["animal"] * 0.3, 5), func() -> void:
		if id != run_id:
			return
		sub.carrying = true
		sounds.play("pop")
		state = State.PLAYING
		_advance())


# Çöpe dokunuldu: kıskaç tutar, sepete taşır; hepsi bitince sıradaki adım
func _fetch_litter(i: int) -> void:
	var id := run_id
	sub.fetch(litter.item_global(i), func() -> void:
		if id != run_id:
			return
		litter.take(i)
		carried = i
		sounds.play("tut")
		effects.bubbles(to_world(litter.item_global(i)), plan["animal"] * 0.25, 4), func() -> void:
		if id != run_id:
			return
		carried = -1
		litter.drop(i)
		sub.basket_colors.append(LITTER_COLORS.get(job["litter"][i], Color.WHITE))
		sounds.play("sepet", randf_range(0.95, 1.1))
		effects.sparkle(to_world(sub.basket_global()), plan["animal"] * 0.35)
		if litter.remaining() == 0:
			_litter_done())


func _on_glow_found(i: int) -> void:
	var found := glows.points.size() - glows.remaining()
	sounds.play("isilti", 1.0 + found * 0.08)
	effects.sparkle(glows.position + glows.points[i], plan["animal"] * 0.45)
	if glows.remaining() == 0:
		_cave_lit()


# Hepsi bulundu: mağara aydınlanır, ahtapot ortaya çıkıp sevinir
func _cave_lit() -> void:
	var id := run_id
	_release()
	state = State.TRANSITION
	var tween := darkness.create_tween()
	tween.tween_property(darkness, "strength", 0.3, 0.8)
	if not await _wait(0.5, id):
		return
	# Ahtapot kayanın arkasından çıkar
	creature.visible = true
	creature.position = plan["site"] + Vector2(_side() * 60.0, 40.0)
	var out := creature.create_tween()
	out.tween_property(creature, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	out.parallel().tween_property(creature, "position", plan["site"], 0.5).set_trans(Tween.TRANS_SINE)
	effects.bubbles(plan["site"], plan["creature"] * 0.4, 8)
	sounds.play("kabarcik")
	if not await _wait(0.5, id):
		return
	creature.cheer()
	_creature_voice()
	effects.hearts(creature.position + Vector2(0.0, -plan["creature"] * 0.3), plan["animal"], 5)
	if not await _wait(0.6, id):
		return
	state = State.PLAYING
	_advance()


# Yosun öbeğine dokunuldu: kıskaç aralar; yavru oradaysa bulunur
func _part(i: int) -> void:
	var id := run_id
	var found: bool = i == job["hide"]
	sub.reach(weeds.clump_global(i), func() -> void:
		if id != run_id:
			return
		weeds.part(i, not found)
		sounds.play("kum", 1.3)
		effects.bubbles(plan["site"] + weeds.points[i] + Vector2(0.0, -Settings.WEED_HEIGHT * 0.5), plan["animal"] * 0.3, 5)
		if found:
			_baby_found()
		else:
			sounds.play("kikir")
			effects.sparkle(plan["site"] + weeds.points[i] + Vector2(0.0, -20.0), plan["animal"] * 0.35))


func _baby_found() -> void:
	var id := run_id
	state = State.TRANSITION
	if not await _wait(0.35, id):
		return
	creature.cheer()
	_creature_voice(1.15)
	effects.hearts(creature.position + Vector2(0.0, -plan["creature"] * 0.25), plan["animal"] * 0.7, 3)
	if not await _wait(0.7, id):
		return
	following = true
	state = State.PLAYING
	_advance()


# Denizaltı bir anneye yaklaştı (yavru arkasında)
func _meet_mother(i: int) -> void:
	if job["mothers"][i] != job["creature"]:
		_mother_wait[i] = 2.0
		mothers[i].struggling = true
		sounds.play("hayir")
		sounds.play(Settings.CREATURES[job["mothers"][i]]["voice"], 0.85)
		var id := run_id
		if await _wait(0.6, id):
			mothers[i].struggling = false
		return
	_reunite(i)


func _reunite(i: int) -> void:
	var id := run_id
	_release()
	state = State.TRANSITION
	sub.steering = false
	following = false
	_reunited = i
	var mother := mothers[i]
	var side := 1.0 if mother.position.x < _view.x * 0.5 else -1.0
	creature.swim_to([mother.position + Vector2(side * plan["creature"] * 0.75, plan["creature"] * 0.15)], 0.7)
	if not await _wait(0.75, id):
		return
	creature.facing = -side
	mother.facing = side
	mother.cheer()
	creature.cheer()
	_creature_voice()
	effects.hearts(mother.position + Vector2(side * plan["creature"] * 0.4, -plan["creature"] * 0.3), plan["animal"], 6)
	if not await _wait(0.8, id):
		return
	state = State.PLAYING
	_advance()


# Kum yığınına dokunuldu: kıskaç kazar; hepsi bitince balon bağlanır
func _dig() -> void:
	var id := run_id
	sub.reach(chest.pile_global(), func() -> void:
		if id != run_id:
			return
		chest.dig()
		sounds.play("kum", randf_range(0.95, 1.1))
		if chest.piles == 0:
			_tie_balloon())


func _tie_balloon() -> void:
	var id := run_id
	state = State.TRANSITION
	if not await _wait(0.45, id):
		return
	sub.reach(chest.top_global(), func() -> void:
		if id != run_id:
			return
		chest.attached = true
		sub.tool = ""
		sounds.play("tut")
		effects.sparkle(to_world(chest.top_global()), plan["animal"] * 0.4), func() -> void:
		if id != run_id:
			return
		state = State.PLAYING
		_advance())


# Balon doldu: sandık yükselir ve açılır
func _chest_up() -> void:
	var id := run_id
	_release()
	state = State.TRANSITION
	sounds.play("yuzey")
	var tween := chest.create_tween()
	tween.tween_property(chest, "rise", Settings.CHEST_RISE, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not await _wait(1.45, id):
		return
	var open := chest.create_tween()
	open.tween_property(chest, "opened", 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sounds.play("isilti")
	var top := to_world(chest.top_global())
	effects.stars(top, plan["animal"])
	effects.sparkle(top, plan["animal"] * 0.6)
	creature.cheer()
	_creature_voice()
	if not await _wait(0.6, id):
		return
	state = State.PLAYING
	_advance()


# İkinci ipin götürdüğü yer: kumdan bir sürpriz çıkıp parlar (görev sürer)
func _decoy_surprise() -> void:
	_decoy_seen = true
	var tween := sea.create_tween()
	tween.tween_property(sea, "shell", 1.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var at: Vector2 = plan["decoy"] + Vector2(0.0, 20.0)
	effects.sparkle(at, plan["animal"] * 0.6)
	effects.bubbles(at, plan["animal"] * 0.4, 6)
	sounds.play("kikir")
	sounds.play("isilti", 0.9)


# Mercan bahçesi: yavrular görev yerinin öbür yanında kumda, yuvalar görev yerinin altında
func _setup_corals() -> void:
	var n: int = job["corals"].size()
	var homes: Array = []
	var beds: Array = []
	var site: Vector2 = plan["site"]
	for i in n:
		var x: float = plan["tray_x"] + (i - (n - 1) * 0.5) * Settings.TRAY_GAP
		homes.append(Vector2(x, sea.sand_y(site.x + x) - site.y + 8.0 - Settings.CORAL_SIZE * Corals.POT))
		var bx: float = plan["beds_x"] + (i - (n - 1) * 0.5) * Settings.BED_GAP
		beds.append(Vector2(bx, sea.sand_y(site.x + bx) - site.y + 8.0))
	corals.setup(job["corals"], job["beds"], homes, beds, Settings.CORAL_SIZE)
	corals.position = site
	corals.visible = false
	_holding_coral = -1


# Yavru mercan doğru yuvaya oturdu; hepsi oturunca bahçe canlanır (görev biter)
func _plant(c: int, bed: int) -> void:
	corals.plant(c, bed)
	var done: int = corals.planted.size() - corals.remaining()
	sounds.play("isilti", 1.0 + done * 0.08)
	effects.sparkle(to_world(corals.bed_global(bed)), plan["animal"] * 0.45)
	effects.bubbles(to_world(corals.bed_global(bed)), plan["animal"] * 0.25, 4)
	if corals.remaining() == 0:
		_litter_done()


func _litter_done() -> void:
	var id := run_id
	state = State.TRANSITION
	if not await _wait(0.45, id):
		return
	state = State.PLAYING
	_advance()


func _finish_mission() -> void:
	var id := run_id
	state = State.CELEBRATING
	# Görevin hatırası kabuk ipine (limana dönünce görünür)
	for m: String in [job["mission"], job["second"]]:
		if m != "":
			keepsakes.add(m)
	_new_keepsake = true
	_save_collection()
	# Canlı denizaltının çevresinde bir tur yüzer, kalpler
	var site: Vector2 = plan["site"]
	var c: float = plan["creature"]
	if job["mission"] == "yavru" and _reunited >= 0:
		# Anne ve yavru birlikte bir tur yüzer
		site = mothers[_reunited].position
		var side := 1.0 if site.x < _view.x * 0.5 else -1.0     # ekranın içine doğru
		mothers[_reunited].swim_to([site + Vector2(side * c * 0.5, -c * 0.4), site + Vector2(side * c * 0.2, c * 0.2), site], 1.8)
		creature.swim_to([site + Vector2(side * c * 1.2, -c * 0.5), site + Vector2(side * c * 0.4, -c * 0.8),
			site + Vector2(side * c * 0.8, c * 0.2)], 1.8)
	elif job["mission"] == "sandik":
		site = creature.position
		creature.cheer()
	else:
		creature.swim_to([site + Vector2(c * 0.6, -c * 0.7), site + Vector2(-c * 0.2, -c * 1.1), site + Vector2(-c * 0.6, -c * 0.4), site], 1.8)
	sounds.play("tamam")
	effects.hearts(site + Vector2(0.0, -c * 0.5), plan["animal"])
	if _has("cop") or _has("mercan"):
		var bloom := sea.create_tween()
		bloom.tween_property(sea, "bloom", 1.0, 1.2)
		bloom.parallel().tween_property(sea, "fish", 1.0, 1.0)
	var hero := sub.captain()
	if is_instance_valid(hero):
		hero.cheer()
	if not await _wait(0.6, id):
		return
	_creature_voice(1.1)
	effects.stars(site + Vector2(-c * 0.3, -c * 0.6), plan["animal"])
	if not await _wait(Settings.CELEBRATION_TIME - 0.6, id):
		return
	# Yüzeye çıkış
	state = State.TRANSITION
	sounds.play("yuzey")
	var tween := sub.create_tween()
	tween.tween_property(sub, "position", plan["dock_sub"], Settings.SURFACE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not await _wait(Settings.SURFACE_TIME * 0.7, id):
		return
	await _fade(1.0)
	if id == run_id:
		_dive_done()


func _wait(sec: float, id: int) -> bool:
	await get_tree().create_timer(sec).timeout
	return id == run_id and is_inside_tree()


func _fade(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(curtain, "color:a", alpha, Settings.FADE_TIME * 0.5)
	await tween.finished


# --- Günler, final, kayıt ---

func _start_day(index: int, endless_mode: bool) -> void:
	endless = endless_mode
	day = index
	served = 0
	day_jobs = Mission.make_day(day, endless)
	stars.set_current(Settings.DAYS.size() if endless else day)
	if not endless:
		_save_progress()
	stars.set_served(0, Settings.DAY_DIVES)
	_new_mission()


# Bir dalış (iki görevlide ikisi de) bitti ve denizaltı limana döndü: günün noktası dolar; üçü de bittiyse gün sonu
func _dive_done() -> void:
	served += 1
	stars.set_served(served, Settings.DAY_DIVES)
	if served >= Settings.DAY_DIVES:
		_finish_day()
	else:
		_new_mission()


# Gün sonu: limanda denizaltı yüzer, günün kaptanı iskelede dans eder, yıldız dolar, konfeti; son günden sonra final
func _finish_day() -> void:
	run_id += 1
	var id := run_id
	state = State.CELEBRATING
	_set_back_capture(false)
	_release()
	if curtain.color.a < 0.99:
		await _fade(1.0)
		if id != run_id:
			return
	_dock_scene()
	await _fade(0.0)
	if id != run_id:
		return
	_pop_keepsake()
	if not endless:
		stars.complete(day)
	sounds.play("gun_sonu")
	effects.confetti(90)
	if is_instance_valid(captain):
		captain.dance(0.0, 4)
	if not await _wait(Settings.DAY_END_TIME, id):
		return
	if not endless and day >= Settings.DAYS.size() - 1:
		_finale()
		return
	await _fade(1.0)
	if id == run_id:
		_start_day(day + 1, endless)


# Gün sonu ve final için boş liman: denizaltı iskelenin yanında, kaptan iskelede; görev nesneleri gizli
func _dock_scene() -> void:
	screen = "dock"
	camera = 0.0
	world.position = Vector2.ZERO
	sub.steering = false
	sub.velocity = Vector2.ZERO
	sub.drift = Vector2.ZERO
	sub.floating = true
	sub.facing = 1.0
	sub.set_captain("")
	sub.lantern_on = false
	sub.position = plan["dock_sub"]
	for node: CanvasItem in [creature, net, litter, chest, corals, glows, weeds, mothers_node, dive_button]:
		node.visible = false
	following = false
	darkness.strength = 0.0
	sea.ropes.clear()
	sea.shell = 0.0
	sea.current = 0.0
	shelf.vanish()
	passer.visible = false
	album.show_button = true
	bubble.visible = false
	bubble.shown = false
	if is_instance_valid(captain):
		captain.queue_free()
	captain = Animal.new()
	captain.setup(Settings.animal(job["captain"]), plan["animal"])
	captain.position = plan["captain"]
	captain.dress(true)
	captain.set_happy()
	animals.add_child(captain)


# Son gün de bitti: büyük kutlama, sonra ortak final ekranı (gün seç / baştan oyna / sonsuz dalış / ana menü)
func _finale() -> void:
	var id := run_id
	sounds.play("final")
	effects.finale(plan["animal"] * 0.6)
	stars.celebrate_all()
	if is_instance_valid(captain):
		captain.dance(0.3, 6)
	if not await _wait(Settings.FINALE_TIME, id):
		return
	_oyun_bitti(false)


func _oyun_bitti(kisa: bool) -> void:
	OyunBitti.goster(self, {
		"ad": "hayvan_denizaltisi", "karakter": TEX_CHARACTER, "bolum_sayisi": Settings.DAYS.size(), "kisa": kisa,
		"bolum_baslat": func(i: int) -> void: _restart(i, false),
		"bastan": func() -> void: _restart(0, false),
		"sonsuz": func() -> void: _restart(0, true),
	})


# Final ekranından seçilen gün (ya da sonsuz dalış): ekran kararır, gün baştan başlar
func _restart(index: int, endless_mode: bool) -> void:
	run_id += 1
	var id := run_id
	state = State.TRANSITION
	_set_back_capture(false)
	_release()
	await _fade(1.0)
	if id == run_id:
		_start_day(index, endless_mode)


# Geliştirici kısayolu (F9): bugünün kalan dalışları bitmiş sayılır, gün biter
func _dev_finish_day() -> void:
	if state != State.PLAYING:
		return
	served = Settings.DAY_DIVES
	stars.set_served(served, Settings.DAY_DIVES)
	_finish_day()


func _load_progress() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	day = clampi(int(config.get_value("ilerleme", "gun", 0)), 0, Settings.DAYS.size() - 1)
	if config.has_section("album"):
		for key in config.get_section_keys("album"):
			if key in Settings.ALBUM and config.get_value("album", key, false):
				album.photos[key] = true
	var saved = config.get_value("raf", "kabuklar", [])
	keepsakes.set_items(saved if saved is Array else [])


# Albüm ve kabuk ipi sonsuz dalışta da kaydedilir
func _save_collection() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	for key: String in album.photos:
		config.set_value("album", key, true)
	config.set_value("raf", "kabuklar", Array(keepsakes.items))
	GuvenliKayit.save_config(config, SAVE_PATH)


# --- Keşif albümü, fotoğraf, kabuk ipi ---

func _open_album() -> void:
	_release()
	album.open()
	sounds.play("pop", 1.1)
	SahneGecis.geri_yakalayici = _close_album


func _close_album() -> void:
	album.close()
	sounds.play("pop", 0.9)
	if SahneGecis.geri_yakalayici.is_valid() and SahneGecis.geri_yakalayici.get_object() == self:
		SahneGecis.geri_yakalayici = Callable()
	_set_back_capture(screen == "sea")


# Dalınca yarı derinlikte bir canlı ekranın bir yanından girip yavaşça öbür yana yüzer (önce albümde olmayanlar)
func _spawn_passer() -> void:
	var missing: Array = Settings.ALBUM.filter(func(id: String) -> bool: return not album.photos.has(id))
	var pool: Array = missing if not missing.is_empty() else Settings.ALBUM
	var id: String = pool[randi() % pool.size()]
	passer.setup(id, float(plan["creature"]) * Settings.PASSER_SIZE * float(Settings.CREATURES[id]["size"]))
	passer.scale = Vector2.ONE
	passer.hop_y = 0.0
	passer.spin = 0.0
	_passer_dir = 1.0 if randf() < 0.5 else -1.0
	passer.facing = _passer_dir
	var range_: Vector2 = plan["passer_y"]
	passer.position = Vector2(-passer.size if _passer_dir > 0.0 else _view.x + passer.size, randf_range(range_.x, range_.y))
	passer.visible = true
	snapped = false


func _move_passer(delta: float) -> void:
	if not passer.visible or screen != "sea":
		return
	passer.position.x += _passer_dir * Settings.PASSER_SPEED * delta
	if (_passer_dir > 0.0 and passer.position.x > _view.x + passer.size) or (_passer_dir < 0.0 and passer.position.x < -passer.size):
		_passer_dir = -_passer_dir
		passer.facing = _passer_dir
		var range_: Vector2 = plan["passer_y"]
		passer.position.y = randf_range(range_.x, range_.y)


# Fotoğraf: flaş, deklanşör; canlı sevinir, küçük fotoğrafı sağ üste uçar; yeni canlıysa albüme girer
func _snap() -> void:
	snapped = true
	sounds.play("foto")
	_flash.color.a = 0.8
	var flash := _flash.create_tween()
	flash.tween_property(_flash, "color:a", 0.0, 0.35)
	passer.cheer()
	sounds.play(Settings.CREATURES[passer.id]["voice"], 1.1)
	effects.sparkle(passer.position, plan["animal"] * 0.5)
	var fresh := album.add(passer.id)
	# Küçük fotoğraf (beyaz çerçeveli) sağ üste uçup kaybolur
	var photo := Node2D.new()
	photo.z_index = 70
	var border := ColorRect.new()
	border.color = Color("3b2f6b")
	border.size = Vector2(118, 104)
	border.position = -border.size * 0.5
	photo.add_child(border)
	var frame := ColorRect.new()
	frame.color = Color.WHITE
	frame.size = Vector2(110, 96)
	frame.position = -frame.size * 0.5
	photo.add_child(frame)
	var pic := Sprite2D.new()
	pic.texture = passer._sprite.texture
	pic.scale = Vector2.ONE * 90.0 / pic.texture.get_width()
	pic.position = Vector2(0, -4)
	photo.add_child(pic)
	photo.position = passer.global_position
	add_child(photo)
	var fly := photo.create_tween()
	fly.tween_property(photo, "scale", Vector2.ONE * 1.2, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	fly.tween_property(photo, "position", Vector2(_view.x - 90.0, _view.y * 0.32), 0.6).set_trans(Tween.TRANS_SINE)
	fly.parallel().tween_property(photo, "scale", Vector2.ONE * 0.5, 0.6)
	fly.tween_property(photo, "modulate:a", 0.0, 0.25)
	fly.tween_callback(photo.queue_free)
	if fresh:
		sounds.play("cikartma")
		_save_collection()


func _pop_keepsake() -> void:
	if _new_keepsake:
		_new_keepsake = false
		keepsakes.pop()
		sounds.play("sepet", 1.2)


# Sonsuz dalışta yazılmaz
func _save_progress() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("ilerleme", "gun", day)
	GuvenliKayit.save_config(config, SAVE_PATH)


func _release() -> void:
	_finger = -1
	sub.steering = false
	if _holding_captain and is_instance_valid(captain):
		captain.jump_to(to_screen(plan["captain"]), 0.35)
	_holding_captain = false
	if _holding_tool >= 0:
		shelf.send_home(_holding_tool)
	_holding_tool = -1
	if _holding_coral >= 0:
		corals.send_home(_holding_coral)
	_holding_coral = -1
	inflating = false


# --- Dokunma ---

func _input(event: InputEvent) -> void:
	if SahneGecis.gecis_suruyor:
		return
	var touch := event as InputEventScreenTouch
	if touch:
		if back_button.handle_touch(touch):
			return
		if album.shown:
			if touch.pressed:
				album.press(touch.position)
			elif album.release(touch.position):
				_close_album()
			return
		if touch.pressed and _finger == -1 and state == State.PLAYING and album.button_contains(touch.position):
			_open_album()
			return
		if touch.pressed:
			if _finger == -1:
				_touch_down(touch.index, touch.position)
		elif touch.index == _finger:
			_touch_up(touch.position)
		return
	var drag := event as InputEventScreenDrag
	if drag and drag.index == _finger and not album.shown:
		_touch_move(drag.position)


func _touch_down(index: int, point: Vector2) -> void:
	idle_time = 0.0
	if state != State.PLAYING:
		return
	if screen == "sea" and passer.visible and not snapped and passer.contains(point):
		_snap()
		return
	var at := point - world.global_position
	match _current()["kind"]:
		Settings.Kind.BOARD:
			if is_instance_valid(captain) and captain.contains(point):
				_finger = index
				_holding_captain = true
				captain.unwatch()
				captain.hop()
				sounds.play("pop", 1.1)
				_touch_move(point)
		Settings.Kind.CHOOSE:
			var t := shelf.tool_at(point)
			if t >= 0:
				_finger = index
				_holding_tool = t
				shelf.grab(t)
				sounds.play("pop", 1.1)
				_touch_move(point)
		Settings.Kind.DIVE:
			if dive_button.contains(point):
				_dive()
		Settings.Kind.STEER, Settings.Kind.LEAD:
			_finger = index
			sub.target = at
			sub.steering = true
		Settings.Kind.CUT:
			if sub.arm_busy():
				return
			var i := net.knot_at(point, Settings.KNOT_REACH)
			if i >= 0:
				_cut(i)
			elif creature.contains(point):
				_creature_voice(1.2)
		Settings.Kind.GRAB:
			if _current()["target"] == "net":
				if net.pile_contains(point, Settings.KNOT_REACH * 1.4):
					_grab_net()
			elif not sub.arm_busy():
				var i := litter.item_at(point, Settings.KNOT_REACH)
				if i >= 0:
					_fetch_litter(i)
				elif creature.contains(point):
					_creature_voice(1.2)
		Settings.Kind.LIGHT:
			_finger = index
			_aim(at)
		Settings.Kind.PART:
			if sub.arm_busy():
				return
			var w := weeds.clump_at(point)
			if w >= 0:
				_part(w)
		Settings.Kind.DIG:
			if not sub.arm_busy() and chest.pile_contains(point, Settings.KNOT_REACH):
				_dig()
			elif creature.contains(point):
				_creature_voice(1.2)
		Settings.Kind.INFLATE:
			if chest.contains(point):
				_finger = index
				inflating = true
				_puff_time = 0.0
		Settings.Kind.PLANT:
			var c := corals.piece_at(point)
			if c >= 0:
				_finger = index
				_holding_coral = c
				corals.grab(c)
				sounds.play("pop", 1.1)
				_touch_move(point)
			elif creature.contains(point):
				_creature_voice(1.2)


func _touch_move(point: Vector2) -> void:
	idle_time = 0.0
	var at := point - world.global_position
	if _holding_captain and is_instance_valid(captain):
		captain.position = at + Vector2(0.0, plan["animal"] * 0.4)
	elif _holding_tool >= 0:
		shelf.move_to(_holding_tool, point + Vector2(0.0, -30.0))
	elif _holding_coral >= 0:
		corals.move_to(_holding_coral, point + Vector2(0.0, -30.0))
	elif sub.steering:
		sub.target = at
	elif _finger != -1 and state == State.PLAYING and _current().get("kind", -1) == Settings.Kind.LIGHT:
		_aim(at)


# Feneri dünyadaki bir noktaya çevirir (öne doğru; çok geriye dönmez)
func _aim(at: Vector2) -> void:
	var v := at - sub.beam_origin()
	if v.length() < 10.0:
		return
	var a := clampf(Vector2(sub.facing, 0.0).angle_to(v), -1.2, 1.0)
	sub.beam_dir = Vector2(sub.facing, 0.0).rotated(a)


func _touch_up(point: Vector2) -> void:
	if _holding_coral >= 0:
		var c := _holding_coral
		_holding_coral = -1
		_finger = -1
		var bed := corals.bed_at(point + Vector2(0.0, -30.0), Settings.BED_REACH)
		if bed >= 0 and corals.bed_ids[bed] == corals.ids[c]:
			_plant(c, bed)
		elif bed >= 0:
			corals.send_home(c, true)
			sounds.play("hayir")
			bubble.pulse()
		else:
			corals.send_home(c)
			sounds.play("pop", 0.9)
		return
	if _holding_tool >= 0:
		var t := _holding_tool
		_holding_tool = -1
		_finger = -1
		if sub.contains(point) or point.distance_to(sub.global_position) <= Settings.TOOL_REACH:
			if shelf.ids[t] in job["tools"] and not shelf.ids[t] in _mounted:
				_mount_tool(t)
			else:
				_wrong_tool(t)
		else:
			shelf.send_home(t)
			sounds.play("pop", 0.9)
		return
	if _holding_captain and is_instance_valid(captain):
		_holding_captain = false
		_finger = -1
		if captain.center_global().distance_to(sub.hatch_global()) <= Settings.BOARD_REACH or sub.contains(point):
			_board()
		else:
			captain.jump_to(to_screen(plan["captain"]), 0.4)
			captain.watch(sub.hatch_global())
			sounds.play("pop", 0.9)
		return
	_release()


func _process(delta: float) -> void:
	# Kamera denizaltıyı izler (limanda 0)
	if screen == "sea":
		var want := clampf(sub.position.y - _view.y * 0.45, 0.0, plan["camera_max"])
		camera = lerpf(camera, want, 1.0 - exp(-5.0 * delta))
	else:
		camera = lerpf(camera, 0.0, 1.0 - exp(-5.0 * delta))
	world.position = Vector2(0.0, -camera)
	sea.follow(sub.position, float(plan["camera_max"]) - camera)
	if carried >= 0:
		litter.hold_at(carried, sub.claw_global())
	# Fener: görev yerinden önce gidilen yöne bakar; örtü ışığı ve denizaltının halesini izler
	if sub.lantern_on:
		var kind := int(_current().get("kind", -1))
		if kind != Settings.Kind.LIGHT:
			sub.beam_dir = sub.beam_dir.slerp(Vector2(sub.facing, 0.0), 1.0 - exp(-6.0 * delta))
		elif state == State.PLAYING:
			glows.shine(delta, sub.in_beam)
	# Yavru denizaltının arkasından gelir; denizaltı annelere yaklaşınca tanışır
	if following:
		var behind: Vector2 = sub.position + Vector2(-sub.facing * plan["sub"] * 0.72, plan["sub"] * 0.08)
		creature.position = creature.position.lerp(behind, 1.0 - exp(-3.0 * delta))
		if absf(sub.velocity.x) > 30.0:
			creature.facing = signf(sub.velocity.x)
	if state == State.PLAYING and int(_current().get("kind", -1)) == Settings.Kind.LEAD:
		for i in mothers.size():
			_mother_wait[i] = maxf(0.0, _mother_wait[i] - delta)
			if _mother_wait[i] <= 0.0 and sub.position.distance_to(mothers[i].position) <= Settings.MOTHER_REACH:
				_meet_mother(i)
				break
	# Balon basılı tutulunca şişer
	if inflating and state == State.PLAYING:
		chest.fill = minf(1.0, chest.fill + delta / Settings.INFLATE_TIME)
		_puff_time -= delta
		if _puff_time <= 0.0:
			_puff_time = 0.28
			sounds.play("sisir", 0.9 + chest.fill * 0.5)
		if chest.fill >= 1.0:
			_chest_up()
	if darkness.visible:
		darkness.beam(sub.beam_origin(), sub.beam_dir, sub.lantern_on)
		darkness.halo(sub.position, plan["sub"] * 0.75)
	sounds.set_loop(clampf(sub.velocity.length() / Settings.MAX_SPEED * 1.4, 0.0, 1.0) if screen == "sea" else 0.0, delta)
	if state == State.PLAYING and int(_current().get("kind", -1)) == Settings.Kind.STEER:
		if sub.position.distance_to(plan["park"]) <= Settings.ARRIVE_RADIUS:
			_arrive()
		elif job["decoy"] != "" and not _decoy_seen and sub.position.distance_to(plan["decoy"]) <= Settings.ARRIVE_RADIUS:
			_decoy_surprise()
	# Uzun süre dokunulmazsa sırası gelen şey kıpırdar / parlar
	_move_passer(delta)
	if state == State.PLAYING and _finger == -1 and not album.shown:
		idle_time += delta
		if idle_time >= Settings.HINT_DELAY:
			idle_time = 0.0
			_idle_hint()


func _idle_hint() -> void:
	match _current()["kind"]:
		Settings.Kind.BOARD:
			if is_instance_valid(captain):
				captain.hop()
		Settings.Kind.DIVE:
			dive_button.press()
		Settings.Kind.STEER, Settings.Kind.CUT, Settings.Kind.GRAB, Settings.Kind.DIG, Settings.Kind.INFLATE:
			creature.cheer()
		Settings.Kind.LEAD:
			creature.cheer()
			var m: int = job["mothers"].find(job["creature"])
			if m >= 0:
				mothers[m].cheer()
		Settings.Kind.PLANT:
			corals.wiggle(corals.first())
	bubble.pulse()
