extends Control
# Hayvan Pastanesi (BakeryGame): 4-8 yaş, yatay ekran, hiç yazı yok, premium oyun (plan: kök ROADMAP.md 9. bölüm).
# Kapı zili çalar, müşteri hayvan soldan tezgahın arkasına gelir; başının yanındaki balonda istediği ürünün bitmiş
# hali görünür. Çocuk ürünü ortadaki kesme tahtasında adım adım yapar: sağdaki rafta yalnızca o adımın aleti durur
# (parlar), çocuk onu tutup ürüne sürükler.
#   Kurabiye: un dök (kasenin üstünde tut) → kaşıkla karıştır (daire çiz) → oklavayla aç → doğru kalıbı bas → ürünü
#   fırına sürükle → doğru renkte sırı sür → süsle.
#   Cupcake: karıştır → kepçeyle üç kalıbı doldur → fırın → doğru renkte kremayı her birine sık → süsle.
#   Pasta: doğru sayıda katı koy → doğru renkte kremayı sür → mumları dik (balondaki kadar yuva açılır) → süsle.
#   Meyveli tart: krema dök → meyve desenini sürdür (ilk birim hazır) → reçel sür → süsle.
#   Halka tatlı: halka kalıbını bas → fırın → doğru renkteki sır kasesine batır → şeker serp → süsle.
#   Pankek: karıştır → kepçeyle tavaya dök, pişince spatulayla çevir (balondaki kadar pankek) → bal dök → süsle.
# Seçim adımlarında rafta çeldiriciler de olur; yanlışı getirince müşteri nazikçe başını sallar, balon parlar, alet
# rafa döner. En az bir süsten sonra servis zili parlar; dokununca müşteri ürünü yer, sevinir ve gider.
# Her gün üç müşteri sırayla gelir (ayarlar.gd DAYS; üstte gün yıldızları, bugünkü yıldızın altında müşteri
# noktaları); üçü de doyunca gün biter (yıldız dolar, konfeti), yeni gün başlar. 12. günden sonra ortak final ekranı
# (OyunBitti; sonsuz pastane: rastgele ürünler). Skor, süre, can, para yok.
# Servis edilen her ürünün bir kopyası duvardaki vitrine uçar (son 8 ürün süsleriyle durur, kaydedilir); müşteri
# doyunca başından bir çıkartma çıkıp sağ üstteki albüm düğmesine uçar (hayvan x ürün; album.gd).
# Geri: albüm açıksa kapatır; yoksa ana menüye çıkar (ilerleme gün başında kaydedilir; yarıda kalan gün baştan
# açılır).
#
# Ayarlar ayarlar.gd'de. Dokunmayı bu script okur: aynı anda tek parmak alet tutar (ikinci parmak yok sayılır),
# geri düğmesine düşen dokunuş düğmeye gider. Aletin etkisi aletin ucunda (alet.gd tip_global) hesaplanır.

const Customer := preload("res://oyunlar/hayvan_pastanesi/musteri.gd")
const Pastry := preload("res://oyunlar/hayvan_pastanesi/urun.gd")
const Tool := preload("res://oyunlar/hayvan_pastanesi/alet.gd")
const Shelf := preload("res://oyunlar/hayvan_pastanesi/raf.gd")
const Background := preload("res://oyunlar/hayvan_pastanesi/arka_plan.gd")
const Counter := preload("res://oyunlar/hayvan_pastanesi/tezgah.gd")
const Oven := preload("res://oyunlar/hayvan_pastanesi/firin.gd")
const Bell := preload("res://oyunlar/hayvan_pastanesi/zil.gd")
const Bubble := preload("res://oyunlar/hayvan_pastanesi/siparis_balonu.gd")
const Effects := preload("res://oyunlar/hayvan_pastanesi/efektler.gd")
const Sounds := preload("res://oyunlar/hayvan_pastanesi/sesler.gd")
const Settings := preload("res://oyunlar/hayvan_pastanesi/ayarlar.gd")
const Order := preload("res://oyunlar/hayvan_pastanesi/siparis.gd")
const Stars := preload("res://oyunlar/hayvan_pastanesi/yildizlar.gd")
const Album := preload("res://oyunlar/hayvan_pastanesi/album.gd")
const Sticker := preload("res://oyunlar/hayvan_pastanesi/cikartma.gd")
const Vitrin := preload("res://oyunlar/hayvan_pastanesi/vitrin.gd")
const HoldButton := preload("res://ortak/basili_geri_dugmesi.gd")
const TEX_CHARACTER: Texture2D = preload("res://oyunlar/hayvan_pastanesi/gorseller/kart_asci.svg")
const SAVE_PATH := "user://hayvan_pastanesi.cfg"

enum State { TRANSITION, PLAYING, BAKING, CELEBRATING }

@export_enum("dikey", "yatay") var ekran_yonu: String = "yatay"

@onready var background: Background = $Background
@onready var oven: Oven = $Oven
@onready var customer_layer: Node2D = $Customer
@onready var counter: Counter = $Counter
@onready var bell: Bell = $Bell
@onready var product_layer: Node2D = $Product
@onready var bubble: Bubble = $Bubble
@onready var effects: Effects = $Effects
@onready var tray: Shelf = $Tray
@onready var tool: Tool = $Tool
@onready var stars: Stars = $Stars
@onready var album: Album = $Album
@onready var vitrin: Vitrin = $Vitrin
@onready var back_button: HoldButton = $BackButton
@onready var sounds: Sounds = $Sounds

var state: State = State.TRANSITION
var day: int = 0                       # gün (bölüm), 0'dan
var endless: bool = false              # sonsuz pastane (oyun bittikten sonra)
var day_info: Dictionary = {}          # bugünün tanımı (ayarlar.gd day_info)
var served: int = 0                    # bugün servis edilen müşteri
var today_animals: Array[String] = []  # bugün gelen hayvanlar (aynısı iki kez gelmez)
## Şu anki sipariş (siparis.gd): {"animal", "product", "shape", "color", "layers", "candles"}
var order: Dictionary = {}
var steps: Array = []                  # ürünün adımları (ayarlar.gd PRODUCTS)
var step: int = 0
var customer: Customer
var product: Pastry
var plan: Dictionary = {}              # yerleşim (ayarlar.gd layout)
var product_size: float = 260.0
var customer_size: float = 320.0
var idle_time: float = 0.0
var run_id: int = 0                    # müşteri değişince eski beklemeler devam etmesin

var _finger: int = -1
var _last_point: Vector2
var _moved: float = 0.0                # son karede parmağın aldığı yol (döngü sesi için)
var _working: bool = false             # alet bu karede ürüne etki etti (döngü sesi için)
var _step_busy: bool = false           # adım değişiyor: kısa süre etki sayılmaz
var _hold_time: float = 0.0            # kalıp / kat / mum ürünün üstünde bekliyor
var _last_angle: float = NAN           # karıştırma: kaşığın kasenin ortasına göre son açısı
var _carrying: bool = false            # fırın adımı: ürün parmakta
var _carry_offset: Vector2
var _sprinkle_path: float = 0.0
var _flip_start: float = NAN           # pankek: spatulanın tavada indiği en alçak yer
var _wrong_given: bool = false         # bu tutuşta yanlış uyarısı verildi
var _dust_wait: float = 0.0
var _lick_wait: float = 0.0


func _ready() -> void:
	for problem in Settings.problems():
		push_error("Hayvan Pastanesi ayarları: " + problem)
	_load_progress()
	back_button.completed.connect(_on_back)
	album.sticker_tapped.connect(_on_sticker_tapped)
	album.page_turned.connect(func() -> void: sounds.play("sayfa", randf_range(0.95, 1.1)))
	album.show_button = true
	stars.setup(Settings.DAYS.size())
	_layout()
	EkranYardimcisi.degisince(_layout)
	get_viewport().size_changed.connect(_layout)
	_start_day(day, false)
	IpucuEli.ekle(self, "hayvan_pastanesi", _ipucu)
	OyunBitti.kisayol(self, _dev_finish_day)
	if OyunBitti.tamamlandi_mi("hayvan_pastanesi"):
		_oyun_bitti(true)


func _exit_tree() -> void:
	_set_back_capture(false)


func _on_back() -> void:
	if album.shown:
		back_button.reset()                 # sahne değişmiyor: düğme yeniden çalışsın
		_close_album()
	else:
		SahneGecis.ana_menuye_don()


# Albüm açıkken Android geri tuşu / Escape albümü kapatır
func _set_back_capture(on: bool) -> void:
	if on:
		SahneGecis.geri_yakalayici = _close_album
	elif SahneGecis.geri_yakalayici.is_valid() and SahneGecis.geri_yakalayici.get_object() == self:
		SahneGecis.geri_yakalayici = Callable()


func _open_album() -> void:
	album.open()
	sounds.play("sayfa")
	_set_back_capture(true)


func _close_album() -> void:
	album.close()
	_finger = -1
	idle_time = 0.0
	sounds.play("pop", 0.9)
	_set_back_capture(false)


func _on_sticker_tapped(animal: String) -> void:
	sounds.set_voice(Settings.animal(animal))
	sounds.play("ses", randf_range(0.98, 1.06))
	if is_instance_valid(customer):
		sounds.set_voice(customer.data)


func _current() -> Dictionary:
	return steps[step] if step < steps.size() else {}


# Son gün bitti (ya da tamamlanmış oyun yeniden açıldı): ortak final ekranı
func _oyun_bitti(kisa: bool) -> void:
	OyunBitti.goster(self, {
		"ad": "hayvan_pastanesi", "karakter": TEX_CHARACTER, "bolum_sayisi": Settings.DAYS.size(), "kisa": kisa,
		"bolum_baslat": func(i: int) -> void: _start_day(i, false),
		"bastan": func() -> void: _start_day(0, false),
		"sonsuz": func() -> void: _start_day(0, true),
	})


# Başlangıç ipucu eli: sırası gelen aleti raftan ürüne sürükle (aletin ucu parmağın üstünde durduğu için el hedefin
# biraz altına iner; sürtülen aletlerde sonra ileri geri gezdir); fırın adımında ürünü fırına; süslemede bir süsü
# ürüne, süs konduysa zile dokun.
func _ipucu() -> Dictionary:
	if album.shown or state != State.PLAYING or _step_busy or _finger != -1 or product == null:
		return {}
	var s := _current()
	var below := Vector2(0.0, Tool.lift_for(product_size))
	match s.get("kind", -1):
		Settings.Kind.OVEN:
			return IpucuEli.surukle(IpucuEli.izle(product), oven.window_center())
		Settings.Kind.DECORATE:
			if bell.active:
				return IpucuEli.dokun(bell.global_position)
			return IpucuEli.surukle(tray.slot_position(1), product.global_position + below * 0.6)
		Settings.Kind.FLIP:
			if tray.highlight == 0:
				return IpucuEli.surukle(tray.slot_position(0), product.pan_center_global() + Vector2(0.0, -product.unit() * 0.4) + below)
			if tray.highlight == 1:
				return IpucuEli.surukle(tray.slot_position(1), product.pan_center_global() + below)
			return {}
		Settings.Kind.SPRINKLE:
			return _rub_hint(tray.slot_position(0), product.global_position + below)
		Settings.Kind.POUR:
			if product.stage == Pastry.Stage.TART:
				return IpucuEli.surukle(tray.slot_position(0), product.tart_center_global() + Vector2(0.0, -product.unit() * 0.5) + below)
			if product.stage == Pastry.Stage.STACK:
				return IpucuEli.surukle(tray.slot_position(0), product.stack_top_global() + Vector2(0.0, -product.unit() * 0.4) + below)
			if product.stage == Pastry.Stage.CUPS:
				var cup := maxi(product.cup_fill.find_custom(func(v: float) -> bool: return v < 1.0), 0)
				return IpucuEli.surukle(tray.slot_position(0), product.cup_top_global(cup) + Vector2(0.0, -product.unit() * 0.3) + below)
			return IpucuEli.surukle(tray.slot_position(0), product.bowl_mouth_global() + Vector2(0.0, -product.unit() * 0.5) + below)
		Settings.Kind.PIPE:
			var cup := maxi(product.frost.find_custom(func(v: float) -> bool: return v < 1.0), 0)
			var slot := maxi(tray.items.find(Order.choice_tool(s, order)), 0)
			return _rub_hint(tray.slot_position(slot), product.cup_top_global(cup) + below)
		Settings.Kind.STIR:
			return _rub_hint(tray.slot_position(0), product.bowl_mouth_global() + below)
	var slot := 0
	if s.get("pattern", false):
		var placed := product.fruits.size()
		slot = maxi(tray.items.find(Order.choice_tool(s, order, placed)), 0)
		return IpucuEli.surukle(tray.slot_position(slot), product.fruit_slot_global(mini(placed, Settings.TART_SLOTS - 1)) + below)
	if s.has("choice"):
		slot = maxi(tray.items.find(Order.choice_tool(s, order)), 0)
	elif s.get("tool", "") == "mum" and product.free_candle() != -1:
		return IpucuEli.surukle(tray.slot_position(0), product.candle_global(product.free_candle()) + below)
	var target := product.global_position + below
	if s["kind"] == Settings.Kind.SPREAD and product.stage == Pastry.Stage.CAKE:
		target = product.to_global(Vector2(0.0, (product.cake_top() + Pastry.CAKE_BOTTOM) / 2.0) * product.size / 2.0) + below
	if s["kind"] in [Settings.Kind.ROLL, Settings.Kind.SPREAD]:
		return _rub_hint(tray.slot_position(slot), target)
	return IpucuEli.surukle(tray.slot_position(slot), target)


# Sürtülen aletler için: aleti ürüne götür, sonra ileri geri gezdir
func _rub_hint(from: Vector2, target: Vector2) -> Dictionary:
	return IpucuEli.sira([IpucuEli.surukle(from, target), IpucuEli.kaydir_yatay(target, product_size * 0.6)])


# --- Yerleşim ---

# Yerleşim ayarlar.gd layout()'tan (tablo testi de aynısını denetler); arka plan ve tezgah ekranın tamamını kaplar
func _layout() -> void:
	var screen := get_viewport_rect().size
	var area := EkranYardimcisi.tasarim_alani()
	plan = Settings.layout(screen, area, EkranYardimcisi.kenar_payi(SIDE_RIGHT, 40.0), Rect2(back_button.position, back_button.size))
	product_size = plan["product"]
	customer_size = plan["customer"]
	background.layout(screen, plan["counter_y"], area)
	vitrin.layout(plan["vitrin"])
	counter.layout(screen, plan["counter_y"], plan["product_at"], product_size)
	oven.layout(plan["oven"])
	bell.position = plan["bell"]
	bell.radius = plan["bell_radius"]
	tray.layout(plan["tray_center"], plan["tray_radius"], plan["tray_height"])
	album.layout(screen, area, plan["album_at"], plan["album_radius"])
	stars.layout(plan["stars_center"], plan["stars_width"])
	if is_instance_valid(customer):
		customer.position = plan["customer_at"]
		customer.scale = Vector2.ONE * customer_size / customer.size
		if bubble.shown:
			bubble.position = _bubble_anchor()
	if product and not _carrying and state != State.BAKING and state != State.CELEBRATING:
		product.position = plan["product_at"]
		product.scale = Vector2.ONE * product_size / product.size


# Sipariş balonu müşterinin başının sağ üstünde
func _bubble_anchor() -> Vector2:
	return plan["customer_at"] + Vector2(customer_size * 0.2, -customer_size * 0.66)


# --- Dokunma ---

func _input(event: InputEvent) -> void:
	if SahneGecis.gecis_suruyor:
		return
	var touch := event as InputEventScreenTouch
	if touch:
		if back_button.handle_touch(touch):
			return
		if album.shown:
			# Albüm açıkken dokunuşlar albüme gider (kaydırma, oklar, çıkartmalar)
			if touch.pressed and _finger == -1:
				_finger = touch.index
				album.press(touch.position)
			elif not touch.pressed and touch.index == _finger:
				_finger = -1
				album.release(touch.position)
			return
		if touch.pressed:
			if _finger == -1:
				_touch_down(touch.index, touch.position)
		elif touch.index == _finger:
			_touch_up()
		return
	var drag := event as InputEventScreenDrag
	if drag and drag.index == _finger and not album.shown:
		_touch_move(drag.position)


# Albüm düğmesi albümü açar; raftaki alet tutulur; fırın adımında ürün tutulur; süs konduysa zile dokunulunca servis
func _touch_down(index: int, point: Vector2) -> void:
	idle_time = 0.0
	if album.button_contains(point):
		_open_album()
		return
	if state != State.PLAYING or _step_busy:
		var busy_slot := tray.slot_at(point)
		if busy_slot != -1:
			tray.wiggle(busy_slot)
		return
	var s := _current()
	if s["kind"] == Settings.Kind.DECORATE and bell.active and bell.contains(point):
		_serve()
		return
	if s["kind"] == Settings.Kind.OVEN:
		if product.contains(point, 1.3):
			_finger = index
			_last_point = point
			_carrying = true
			_carry_offset = product.position - point
			sounds.play("pop", randf_range(0.95, 1.1))
		return
	var slot := tray.slot_at(point)
	if slot == -1:
		return
	if not tray.usable(slot):
		tray.wiggle(slot)
		return
	var id: String = tray.items[slot]
	if s["kind"] == Settings.Kind.DECORATE and id != "serpme" and product.decorations.size() >= Settings.MAX_DECORATIONS:
		tray.wiggle(slot)
		return
	_finger = index
	_last_point = point
	_hold_time = 0.0
	_last_angle = NAN
	_wrong_given = false
	_sprinkle_path = 0.0
	_flip_start = NAN
	tool.set_tool(id, product_size)
	tool.begin(point, tray.slot_position(slot), tray.icon_width())
	tray.empty_slot = slot
	sounds.play("pop", randf_range(0.95, 1.1))


func _touch_move(point: Vector2) -> void:
	var distance := minf(point.distance_to(_last_point), Settings.MAX_STEP)
	_last_point = point
	idle_time = 0.0
	_moved += distance
	if _carrying:
		product.position = point + _carry_offset
		return
	tool.move(point)
	if not _can_work():
		return
	match tool.kind:
		Settings.Kind.STIR:
			_stir()
		Settings.Kind.ROLL:
			_roll(distance)
		Settings.Kind.SPREAD:
			_spread(distance)
		Settings.Kind.SPRINKLE:
			_sprinkle(distance)
		Settings.Kind.PIPE:
			_pipe(distance)
		Settings.Kind.FLIP:
			_flip_move()


# Parmak kalktı: kalıp hamurun, kat / mum / süs ürünün üstündeyse yerine oturur; ürün fırının önündeyse pişer; yoksa alet rafa
# (ürün tahtaya) döner
func _touch_up() -> void:
	if _carrying:
		_drop_product()
		return
	if _can_work():
		match tool.kind:
			Settings.Kind.STAMP:
				if product.contains(tool.tip_global(), 0.75):
					_stamp()
					return
			Settings.Kind.PLACE:
				if product.contains(tool.tip_global(), 1.0):
					_place()
					return
			Settings.Kind.DIP:
				if product.contains(tool.tip_global(), 1.1):
					_dip()
					return
			Settings.Kind.DECORATE:
				if product.contains(tool.tip_global(), 1.0):
					_decorate()
					return
	_release_tool()


func _release_tool() -> void:
	_finger = -1
	if not tool.active:
		return
	var slot := tray.items.find(tool.id)
	tool.return_to(tray.slot_position(slot), tray.icon_width(), tray.show_slot.bind(slot))


# Uygulama arka plana giderse ya da pencere odağı kaybolursa parmak bırakılmış sayılır
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if _carrying:
			_drop_product()
		elif _finger != -1:
			_release_tool()


# --- Aletin etkisi ---

func _can_work() -> bool:
	return state == State.PLAYING and not _step_busy and _finger != -1 and tool.active and product != null


# Yanlış seçenek (kalıp ya da sır rengi): müşteri nazikçe başını sallar, balon parlar, alet rafa döner
func _wrong() -> void:
	if _wrong_given:
		return
	_wrong_given = true
	customer.shake_head()
	bubble.pulse()
	sounds.play("hayir", randf_range(0.95, 1.05))
	var slot := tray.items.find(tool.id)
	_release_tool()
	tray.wiggle(slot)


# Un kabı kasenin üstünde durdukça eğilir, un dökülür, kase dolar; kepçe cupcake kalıbının üstünde durdukça kalıp dolar
func _pour(delta: float) -> void:
	match product.stage:
		Pastry.Stage.CUPS:
			_pour_cups(delta)
			return
		Pastry.Stage.TART:
			if _pour_over(product.tart_center_global(), 0.8):
				product.tart_fill = minf(1.0, product.tart_fill + delta / float(Settings.TOOLS[tool.id]["time"]))
				if product.tart_fill >= 1.0:
					_finish_step()
			return
		Pastry.Stage.STACK:
			if _pour_over(product.stack_top_global(), 0.7):
				product.icing = minf(1.0, product.icing + delta / float(Settings.TOOLS[tool.id]["time"]))
				if product.icing >= 1.0:
					_finish_step()
			return
		Pastry.Stage.PAN:
			_pour_pan(delta)
			return
	var mouth := product.bowl_mouth_global()
	var u := product.unit()
	var tip := tool.tip_global()
	var over := absf(tip.x - mouth.x) < u * 0.95 and tip.y < mouth.y + u * 0.25 and tip.y > mouth.y - u * 1.7
	tool.tilt = 1.0 if over else 0.0
	if not over:
		return
	_working = true
	product.fill = minf(1.0, product.fill + delta / float(Settings.TOOLS[tool.id]["time"]))
	_dust_wait -= delta
	if _dust_wait <= 0.0:
		_dust_wait = 0.07
		effects.dust(tip, product_size)
	if product.fill >= 1.0:
		_finish_step()


# Alet ucu hedefin üstünde mi (yatayda reach x u, dikeyde hedefin biraz altından yukarısı); öyleyse alet eğilir
func _pour_over(target: Vector2, reach: float) -> bool:
	var u := product.unit()
	var tip := tool.tip_global()
	var over := absf(tip.x - target.x) < u * reach and tip.y < target.y + u * 0.25 and tip.y > target.y - u * 1.6
	tool.tilt = 1.0 if over else 0.0
	_working = _working or over
	return over


# Kepçe boş tavanın üstünde durdukça hamur dökülür; dolunca pankek pişer, spatula parlar
func _pour_pan(delta: float) -> void:
	if product.pan_fill >= 1.0 or not _pour_over(product.pan_center_global(), 0.55):
		if product.pan_fill >= 1.0:
			tool.tilt = 0.0
		return
	product.pan_fill = minf(1.0, product.pan_fill + delta / float(Settings.TOOLS[tool.id]["time"]))
	if product.pan_fill < 1.0:
		return
	_release_tool()
	tray.highlight = -2
	sounds.play("sus", 0.8)
	var my_run := run_id
	var tween := create_tween()
	tween.tween_property(product, "pan_cook", 1.0, Settings.COOK_TIME)
	tween.tween_callback(func() -> void:
		if my_run != run_id:
			return
		tray.highlight = 1
		customer.lick()
		sounds.play("temiz"))


func _pour_cups(delta: float) -> void:
	var u := product.unit()
	var tip := tool.tip_global()
	var cup := -1
	for i in Settings.CUPS:
		var top := product.cup_top_global(i)
		if product.cup_fill[i] < 1.0 and absf(tip.x - top.x) < u * 0.34 and tip.y < top.y + u * 0.2 and tip.y > top.y - u * 1.3:
			cup = i
	tool.tilt = 1.0 if cup != -1 else 0.0
	if cup == -1:
		return
	_working = true
	product.cup_fill[cup] = minf(1.0, product.cup_fill[cup] + delta / float(Settings.TOOLS[tool.id]["time"]))
	if product.cup_fill[cup] >= 1.0:
		sounds.play("sus", randf_range(0.9, 1.1))
		effects.sparkle(product.cup_top_global(cup), product_size * 0.3)
		if product.cup_fill.all(func(v: float) -> bool: return v >= 1.0):
			_finish_step()


# Kaşık kasenin içinde döndükçe hamur karışır (açı birikir; kasenin basık elipsine göre)
func _stir() -> void:
	var u := product.unit()
	var d := tool.tip_global() - product.bowl_mouth_global()
	if absf(d.x) > u * 1.1 or d.y < -u * 0.8 or d.y > u * 0.7 or d.length() < u * 0.06:
		_last_angle = NAN
		return
	var a := atan2(d.y * 2.5, d.x)
	if is_nan(_last_angle):
		_last_angle = a
		return
	var da := clampf(wrapf(a - _last_angle, -PI, PI), -0.6, 0.6)
	_last_angle = a
	_working = true
	product.swirl += da
	product.mix = minf(1.0, product.mix + absf(da) / (TAU * Settings.STIR_TURNS))
	if product.mix >= 1.0:
		_finish_step()


# Oklava hamurun üstünde gezdikçe hamur açılır
func _roll(distance: float) -> void:
	if not product.contains(tool.tip_global(), 1.4):
		return
	_working = true
	product.roll = minf(1.0, product.roll + distance / (Settings.ROLL_PATH * product_size))
	if product.roll >= 1.0:
		_finish_step()


# Sır spatulası kurabiyenin üstünde gezdikçe sır yayılır (yanlış renk değince geri döner)
func _spread(distance: float) -> void:
	if not product.contains(tool.tip_global(), 1.05):
		return
	if _current().has("choice") and tool.id != Order.choice_tool(_current(), order):
		_wrong()
		return
	_working = true
	product.icing = minf(1.0, product.icing + distance / (Settings.SPREAD_PATH * product_size))
	if product.icing >= 1.0:
		_finish_step()


# Kalıp hamura basıldı: doğru şekilse kurabiye (halka kalıbında halka tatlı) kesilir, kalan hamur kaybolur
func _stamp() -> void:
	if _current().has("choice") and tool.id != Order.choice_tool(_current(), order):
		_wrong()
		return
	_finger = -1
	product.stage = Pastry.Stage.DONUT if order["product"] == "halka" else Pastry.Stage.CUT
	product.shape = order["shape"]
	product.leftover = 1.0
	create_tween().tween_property(product, "leftover", 0.0, 0.5).set_delay(0.25)
	sounds.play("kalip", randf_range(0.95, 1.05))
	effects.dust(product.global_position, product_size, 10)
	var slot := tray.items.find(tool.id)
	tool.stick_to(product.global_position, tray.show_slot.bind(slot))
	_finish_step()


# Krema torbası cupcake'in üstünde gezdikçe kat kat krema çıkar (yanlış renk değince geri döner)
func _pipe(distance: float) -> void:
	var cup := product.cup_at(tool.tip_global())
	if cup == -1:
		return
	if tool.id != Order.choice_tool(_current(), order):
		_wrong()
		return
	if product.frost[cup] >= 1.0:
		return
	_working = true
	product.frost[cup] = minf(1.0, product.frost[cup] + distance / (Settings.PIPE_PATH * product_size))
	if product.frost[cup] >= 1.0:
		sounds.play("temiz", randf_range(0.95, 1.1))
		effects.sparkle(product.cup_top_global(cup), product_size * 0.3)
		if product.frost.all(func(v: float) -> bool: return v >= 1.0):
			_finish_step()


# Pasta katı (doğru sayıdaysa katlar tabağa düşer), tart meyvesi (desenin sıradakiyse halkadaki boş yuvaya) ya da mum
# (en yakın boş yuvaya dikilir; hepsi dolunca adım biter)
func _place() -> void:
	var s := _current()
	var slot := tray.items.find(tool.id)
	if s.get("pattern", false):
		var placed := product.fruits.size()
		if tool.id != Order.choice_tool(s, order, placed):
			_wrong()
			return
		_finger = -1
		product.fruits.append(order["pattern"][placed])
		sounds.play("sus", randf_range(0.95, 1.15))
		effects.sparkle(product.fruit_slot_global(placed), product_size * 0.3)
		tool.stick_to(product.fruit_slot_global(placed), tray.show_slot.bind(slot))
		if product.fruits.size() >= Settings.TART_SLOTS:
			_finish_step()
		return
	if s.has("choice"):
		if tool.id != Order.choice_tool(s, order):
			_wrong()
			return
		_finger = -1
		product.set_layers(order["layers"])
		sounds.play("kalip", randf_range(0.9, 1.0))
		effects.dust(product.global_position, product_size, 10)
		tool.stick_to(product.global_position, tray.show_slot.bind(slot))
		_finish_step()
		return
	var index := product.add_candle(tool.tip_global())
	if index == -1:
		_release_tool()
		return
	_finger = -1
	sounds.play("sus", randf_range(0.95, 1.15))
	effects.sparkle(product.candle_global(index), product_size * 0.3)
	tool.stick_to(product.candle_global(index), tray.show_slot.bind(slot))
	if product.free_candle() == -1:
		_finish_step()


# Sır kasesi halka tatlıya getirildi: doğru renkse tatlı kaseye batar, sırlı çıkar
func _dip() -> void:
	if tool.id != Order.choice_tool(_current(), order):
		_wrong()
		return
	_finger = -1
	_step_busy = true
	product.icing_color = order["color"]
	var slot := tray.items.find(tool.id)
	tool.stick_to(product.global_position + Vector2(0.0, product.unit() * 0.5), tray.show_slot.bind(slot))
	var my_run := run_id
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(product, "dip", 1.0, 0.35)
	tween.tween_callback(func() -> void:
		product.icing = 1.0
		sounds.play("nom", 1.2))
	tween.tween_interval(0.15)
	tween.tween_property(product, "dip", 0.0, 0.35)
	tween.tween_callback(func() -> void:
		if my_run == run_id:
			_finish_step())


# Spatula pişmiş pankeğin altına girip yukarı kalkınca pankek çevrilir
func _flip_move() -> void:
	if product.stage != Pastry.Stage.PAN or product.pan_cook < 1.0 or product.pan_flip >= 0.0:
		return
	var u := product.unit()
	var d := tool.tip_global() - product.pan_center_global()
	if absf(d.x) > u * 0.8:
		_flip_start = NAN
		return
	if absf(d.y) < u * 0.4:
		_flip_start = d.y if is_nan(_flip_start) else maxf(_flip_start, d.y)
	if not is_nan(_flip_start) and d.y < _flip_start - Settings.FLIP_LIFT * product_size:
		_flip()


func _flip() -> void:
	_release_tool()
	tray.highlight = -2
	sounds.play("pop", 1.2)
	sounds.play("kikir", 1.1)
	var my_run := run_id
	product.pan_flip = 0.0
	var tween := create_tween()
	tween.tween_property(product, "pan_flip", 1.0, 0.55).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		if my_run != run_id:
			return
		product.pan_flip = -1.0
		product.pan_fill = 0.0
		product.pan_cook = 0.0
		product.stack += 1
		sounds.play("sus", 0.9)
		if product.stack >= int(order["stack"]):
			_finish_step()
		else:
			tray.highlight = 0)


# Süs ürünün üstüne kondu
func _decorate() -> void:
	var tip := tool.tip_global()
	_finger = -1
	product.add_decoration(tool.id, tip)
	sounds.play("sus", randf_range(0.9, 1.15))
	effects.sparkle(tip, product_size * 0.35)
	if randf() < 0.5:
		customer.cheer()
	var slot := tray.items.find(tool.id)
	tool.stick_to(tip, tray.show_slot.bind(slot))
	_decorated()


# Serpme kabı ürünün üstünde sallandıkça renkli şekerler düşer (serpme adımında SPRINKLE_GOAL şekerde adım biter)
func _sprinkle(distance: float) -> void:
	var tip := tool.tip_global()
	if not product.contains(tip, 1.1) or product.sprinkles.size() >= Settings.MAX_SPRINKLES:
		return
	_working = true
	_sprinkle_path += distance
	var length := Settings.SPRINKLE_STEP * product_size
	var goal: bool = _current()["kind"] == Settings.Kind.SPRINKLE
	while _sprinkle_path >= length and product.sprinkles.size() < Settings.MAX_SPRINKLES:
		_sprinkle_path -= length
		product.add_sprinkle(tip)
		if goal:
			if product.sprinkles.size() >= Settings.SPRINKLE_GOAL:
				_finish_step()
				return
		else:
			_decorated()


# İlk süs konunca servis zili parlar
func _decorated() -> void:
	if not bell.active:
		bell.active = true
		bell.ring()


# Fırın adımı: ürün bırakıldı; fırının önündeyse pişer, değilse tahtaya döner
func _drop_product() -> void:
	_finger = -1
	_carrying = false
	if oven.contains(product.position) or oven.contains(_last_point):
		_bake()
		return
	create_tween().tween_property(product, "position", plan["product_at"], 0.3).set_trans(Tween.TRANS_SINE)
	sounds.play("pop", 0.9)


# Ürün fırına girer, kapak kapanır, ışık yanar, ürün pişer (altın rengi), "ding", tahtaya geri gelir
func _bake() -> void:
	state = State.BAKING
	oven.glow = false
	var my_run := run_id
	sounds.play("firin")
	var window := oven.window_size()
	var inside := minf(window.x, window.y) * 0.95 / product.size
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(product, "position", oven.window_center(), 0.3)
	tween.parallel().tween_property(product, "scale", Vector2.ONE * inside, 0.3)
	tween.tween_callback(func() -> void: oven.baking = true)
	tween.tween_property(product, "bake", 1.0, Settings.BAKE_TIME)
	tween.tween_callback(func() -> void:
		oven.baking = false
		oven.ding()
		sounds.play("ding"))
	tween.tween_interval(0.3)
	tween.tween_callback(sounds.play.bind("firin"))
	tween.tween_property(product, "position", plan["product_at"], 0.35)
	tween.parallel().tween_property(product, "scale", Vector2.ONE * product_size / product.size, 0.35)
	tween.tween_callback(func() -> void:
		if my_run != run_id:
			return
		product.on_tray = false
		state = State.PLAYING
		_finish_step())


# --- Adım ve müşteri akışı ---

# Adımın aletleri rafa gelir (seçimde çeldiricilerle karışık); fırında fırın parlar; süslemede süsler ve zil
func _start_step() -> void:
	idle_time = 0.0
	_step_busy = false
	oven.glow = false
	var s := _current()
	match s["kind"]:
		Settings.Kind.OVEN:
			tray.hide_tray()
			oven.glow = true
			product.on_tray = true
		Settings.Kind.DECORATE:
			tray.set_items(Settings.DECORATIONS, true)
			bell.show_bell()
		_:
			if s.get("pattern", false):
				# Tart deseni: ilk birim hazır gelir, rafta desenin meyveleri ve çeldiriciler
				product.fruits.assign(order["pattern"].slice(0, order["prefill"]))
				tray.set_items(Order.choice_tools(s, order, mini(int(day_info["choices"]), Settings.FRUITS.size())), false)
			elif s.has("choice"):
				tray.set_items(Order.choice_tools(s, order, Settings.choice_count(day_info, s["choice"])), false)
			elif s.has("tools"):
				# Pankek: kepçe ve spatula birlikte; sırası gelen parlar
				var both: Array[String] = []
				both.assign(s["tools"])
				tray.set_items(both, true)
				tray.highlight = 0
			else:
				var ids: Array[String] = [s["tool"]]
				tray.set_items(ids, true)
			if s["kind"] in [Settings.Kind.SPREAD, Settings.Kind.PIPE]:
				product.icing_color = order["color"]
	state = State.PLAYING


# Adım bitti: alet rafa döner, müşteri sevinir, kısa ara, sıradaki adım
func _finish_step() -> void:
	var finished: Dictionary = _current()
	step += 1
	if _finger != -1:
		_release_tool()
	var my_run := run_id
	_step_busy = true
	sounds.play("adim")
	customer.cheer()
	effects.sparkle(product.global_position, product_size * 0.8)
	tray.hide_tray()
	if finished["kind"] == Settings.Kind.FLIP:
		# Tava kalkar, pankek yığını tabağıyla ortaya gelir
		var pop := create_tween()
		pop.tween_property(product, "scale", Vector2.ONE * product_size / product.size * 0.7, 0.15)
		pop.tween_callback(func() -> void: product.stage = Pastry.Stage.STACK)
		pop.tween_property(product, "scale", Vector2.ONE * product_size / product.size, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if finished["kind"] == Settings.Kind.STIR:
		# Karışan hamur kaseden tahtaya top olarak çıkar (cupcake'te kase yerine kalıplar gelir)
		var next: Pastry.Stage = {"kurabiye": Pastry.Stage.DOUGH, "cupcake": Pastry.Stage.CUPS, "pankek": Pastry.Stage.PAN}[product.product]
		var tween := create_tween()
		tween.tween_property(product, "bowl_alpha", 0.0, 0.25)
		tween.tween_callback(func() -> void:
			product.stage = next
			product.scale = Vector2.ONE * product_size / product.size * 0.6
			effects.dust(product.global_position, product_size, 8))
		tween.tween_property(product, "scale", Vector2.ONE * product_size / product.size, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.7).timeout
	if my_run != run_id:
		return
	_start_step()


# --- Gün akışı ---

# Yeni gün: kaydedilir (sonsuzda değil), yıldızlar güncellenir, günün ilk müşterisi gelir
func _start_day(index: int, endless_mode: bool) -> void:
	endless = endless_mode
	day = index
	served = 0
	today_animals.clear()
	day_info = Settings.day_info(day, endless)
	if endless:
		stars.set_current(Settings.DAYS.size())
	else:
		stars.set_current(day)
		_save_progress()
	stars.set_served(0, Settings.DAY_CUSTOMERS)
	_next_customer()


# Üç müşteri de doydu: gün yıldızı dolar, konfeti; son günden sonra final, yoksa yeni gün
func _finish_day() -> void:
	run_id += 1
	var my_run := run_id
	state = State.CELEBRATING
	if not endless:
		stars.complete(day)
	sounds.play("gun_sonu")
	effects.confetti(90)
	await get_tree().create_timer(Settings.DAY_END_TIME).timeout
	if my_run != run_id:
		return
	if not endless and day >= Settings.DAYS.size() - 1:
		_finale()
		return
	_start_day(day + 1, endless)


# Son gün de bitti: büyük kutlama, sonra ortak final ekranı (gün seç / baştan oyna / sonsuz pastane / ana menü)
func _finale() -> void:
	var my_run := run_id
	sounds.play("final")
	effects.finale(customer_size * 0.6)
	stars.celebrate_all()
	await get_tree().create_timer(Settings.FINALE_TIME).timeout
	if my_run != run_id:
		return
	_oyun_bitti(false)


# Geliştirici kısayolu (F9): bugünün kalan müşterileri doymuş sayılır, gün biter
func _dev_finish_day() -> void:
	if state == State.TRANSITION or state == State.CELEBRATING:
		return
	run_id += 1
	if _finger != -1:
		_release_tool()
	_carrying = false
	tray.hide_tray()
	bell.hide_bell()
	bubble.hide_bubble()
	oven.glow = false
	oven.baking = false
	if product:
		product.queue_free()
		product = null
	if is_instance_valid(customer):
		customer.leave(0.0)
	customer = null
	served = Settings.DAY_CUSTOMERS
	stars.set_served(served, Settings.DAY_CUSTOMERS)
	_finish_day()


# --- Kayıt ---

func _load_progress() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	day = clampi(int(config.get_value("ilerleme", "gun", 0)), 0, Settings.DAYS.size() - 1)
	if config.has_section("album"):
		for key in config.get_section_keys("album"):
			if config.get_value("album", key, false):
				album.stickers[key] = true
	vitrin.set_items(config.get_value("vitrin", "urunler", []))


# Albüm ve vitrin sonsuz pastanede de kaydedilir
func _save_collection() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	for key: String in album.stickers:
		config.set_value("album", key, true)
	config.set_value("vitrin", "urunler", vitrin.items)
	GuvenliKayit.save_config(config, SAVE_PATH)


func _save_progress() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("ilerleme", "gun", day)
	GuvenliKayit.save_config(config, SAVE_PATH)


# --- Müşteri akışı ---

# Yeni müşteri: kapı zili, hayvan soldan gelir, balonda siparişi belirir, tezgahta ürünün ilk hali belirir
func _next_customer() -> void:
	run_id += 1
	var my_run := run_id
	state = State.TRANSITION
	if _finger != -1:
		_release_tool()
	tray.hide_tray()
	bell.hide_bell()
	bubble.hide_bubble()
	oven.glow = false
	if product:
		product.queue_free()
		product = null
	if is_instance_valid(customer):
		customer.queue_free()
	var animal: String = Settings.ANIMALS.filter(func(a: String) -> bool: return not a in today_animals).pick_random()
	today_animals.append(animal)
	order = Order.make(day_info["products"][served], animal, day_info)
	steps = Order.steps(order)
	step = 0
	customer = Customer.new()
	customer_layer.add_child(customer)
	customer.setup(Settings.animal(animal), customer_size)
	customer.position = plan["customer_at"]
	customer.appear(0.0)
	sounds.set_voice(Settings.animal(animal))
	sounds.play("kapi")
	await get_tree().create_timer(0.8).timeout
	if my_run != run_id:
		return
	bubble.show_order(order, _bubble_anchor(), customer_size * 0.5)
	customer.hop()
	sounds.play("ses", randf_range(0.98, 1.06))
	product = Pastry.new()
	product_layer.add_child(product)
	product.setup(product_size)
	product.begin(order)
	product.position = plan["product_at"]
	product.scale = Vector2.ZERO
	create_tween().tween_property(product, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sounds.play("pop")
	await get_tree().create_timer(0.5).timeout
	if my_run != run_id:
		return
	_start_step()


# Servis zili: ürün müşteriye uçar, müşteri üç ısırıkta yer, sevinir, dans eder, gider; yeni müşteri gelir
func _serve() -> void:
	var my_run := run_id
	state = State.CELEBRATING
	bell.ring()
	sounds.play("zil")
	tray.hide_tray()
	bubble.hide_bubble()
	_to_vitrin()
	var front := customer.mouth_global() + Vector2(customer_size * 0.14, customer_size * 0.1)
	var tween := create_tween()
	tween.tween_interval(0.35)
	tween.tween_callback(bell.hide_bell)
	tween.tween_property(product, "position", front, 0.5).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(product, "scale", Vector2.ONE * customer_size * 0.4 / product.size, 0.5).set_trans(Tween.TRANS_SINE)
	for k in 3:
		tween.tween_callback(customer.open_mouth)
		tween.tween_interval(0.25)
		tween.tween_callback(_bite.bind(k))
		tween.tween_interval(0.4)
	await tween.finished
	if my_run != run_id:
		return
	if product:
		product.queue_free()
		product = null
	customer.set_happy()
	customer.dance(0.0, 3)
	sounds.play("ses", randf_range(0.98, 1.06))
	sounds.play("afiyet")
	effects.hearts(customer.head_top_global(), customer_size)
	effects.stars(customer.center_global(), customer_size * 0.5)
	_give_sticker(order["animal"], order["product"], customer.head_top_global())
	await get_tree().create_timer(Settings.CELEBRATION_TIME).timeout
	if my_run != run_id:
		return
	customer.leave(0.0)
	customer = null
	served += 1
	stars.set_served(served, Settings.DAY_CUSTOMERS)
	await get_tree().create_timer(0.8).timeout
	if my_run != run_id:
		return
	if served >= Settings.DAY_CUSTOMERS:
		_finish_day()
	else:
		_next_customer()


# Ürünün bir kopyası vitrine uçar (sol üst yere), varınca vitrinde durur ve kaydedilir
func _to_vitrin() -> void:
	var item := product.to_dict()
	var copy := Pastry.new()
	copy.z_index = 6
	add_child(copy)
	copy.setup(product.size)
	copy.from_dict(item)
	copy.position = product.position
	copy.scale = product.scale
	var target := vitrin.item_size() / product.size
	var tween := copy.create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(copy, "scale", product.scale * 1.12, 0.15)
	tween.tween_property(copy, "position", vitrin.slot_position(0), 0.55).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(copy, "scale", Vector2.ONE * target, 0.55)
	tween.tween_callback(func() -> void:
		vitrin.add(item)
		_save_collection()
		effects.sparkle(vitrin.slot_position(0), product_size * 0.4)
		sounds.play("sus", 1.2)
		copy.queue_free())


# Çıkartma kazanıldı: müşterinin başından büyüyerek çıkar, albüm düğmesine uçup küçülür; kaydedilir
func _give_sticker(animal: String, name: String, from: Vector2) -> void:
	album.add(animal, name)
	_save_collection()
	var sticker := Sticker.new()
	sticker.z_index = 25
	add_child(sticker)
	sticker.setup(animal, name, customer_size * 0.4, true)
	sticker.position = from + Vector2(0.0, -customer_size * 0.1)
	sticker.scale = Vector2.ZERO
	var tween := sticker.create_tween()
	tween.tween_interval(0.5)
	tween.tween_callback(sounds.play.bind("cikartma"))
	tween.tween_property(sticker, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.5)
	tween.tween_property(sticker, "position", album.button_center, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(sticker, "scale", Vector2.ONE * 0.3, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(sticker.queue_free)


# Bir ısırık: müşteri çiğner, ürün küçülür, kırıntılar düşer; üçüncüde ürün biter
func _bite(index: int) -> void:
	if not product:
		return
	customer.chew()
	sounds.play("nom", randf_range(0.95, 1.1))
	var crumb: Color = {"pasta": Pastry.SPONGE, "tart": Pastry.CRUST, "pankek": Pastry.PANCAKE}.get(product.product, Pastry.BAKED)
	effects.crumbs(product.global_position, customer_size * 0.5, crumb)
	var target := Vector2.ZERO if index == 2 else product.scale * 0.72
	create_tween().tween_property(product, "scale", target, 0.15).set_trans(Tween.TRANS_SINE)


# --- Her kare: dökme, kalıbın beklemesi, müşterinin bakışı, döngü sesi, ipucu ---

func _process(delta: float) -> void:
	if _can_work():
		match tool.kind:
			Settings.Kind.POUR:
				_pour(delta)
			Settings.Kind.STAMP, Settings.Kind.PLACE, Settings.Kind.DIP:
				var margin := 0.75 if tool.kind == Settings.Kind.STAMP else 1.0
				if product.contains(tool.tip_global(), margin):
					_hold_time += delta
					if _hold_time >= Settings.PLACE_HOLD:
						match tool.kind:
							Settings.Kind.STAMP:
								_stamp()
							Settings.Kind.DIP:
								_dip()
							_:
								_place()
				else:
					_hold_time = 0.0
	if is_instance_valid(customer):
		if state == State.BAKING:
			customer.watch(oven.window_center())
			_lick_wait -= delta
			if _lick_wait <= 0.0:
				_lick_wait = 1.2
				customer.lick()
		elif _finger != -1 and tool.active:
			customer.watch(tool.tip_global())
		elif product:
			customer.watch(product.global_position)
		else:
			customer.unwatch()
	# Aletin döngü sesi: ürüne etki ettikçe (dökerken sürekli, diğerlerinde parmağın hızıyla)
	var loop := ""
	var level := 0.0
	if _working and tool.active:
		if tool.kind == Settings.Kind.POUR:
			loop = "dok"
			level = 1.0
		else:
			loop = Settings.tool_info(tool.id).get("loop", "")
			level = clampf(_moved / maxf(delta, 0.001) / 900.0, 0.0, 1.0)
	_moved = 0.0
	_working = false
	sounds.set_loop(loop if level > 0.0 else "", level, delta)
	# Uzun süre dokunulmazsa: sırası gelen alet kıpırdar, seçimde balon parlar, fırında ürün zıplar, zil çalar
	if state == State.PLAYING and _finger == -1 and not _step_busy and not album.shown:
		idle_time += delta
		if idle_time >= Settings.HINT_DELAY:
			idle_time = 0.0
			_idle_hint()


func _idle_hint() -> void:
	var s := _current()
	match s["kind"]:
		Settings.Kind.OVEN:
			var tween := create_tween()
			tween.tween_property(product, "position:y", plan["product_at"].y - product_size * 0.08, 0.15)
			tween.tween_property(product, "position:y", plan["product_at"].y, 0.25).set_trans(Tween.TRANS_BOUNCE)
		Settings.Kind.DECORATE:
			if bell.active:
				bell.ring()
			else:
				tray.wiggle(randi() % tray.items.size())
		Settings.Kind.FLIP:
			if tray.highlight >= 0:
				tray.wiggle(tray.highlight)
		_:
			if s.has("choice") or s.get("pattern", false):
				bubble.pulse()
				customer.hop()
			else:
				tray.wiggle(0)
