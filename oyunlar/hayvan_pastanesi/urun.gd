extends Node2D
# Tezgahta yapılan ürün (Pastry): hepsi kodla, katmanlarla çizilir. Düğümün merkezi ürünün ortası; u = size / 2.
# Aşamalar:
#   BOWL  kase: dökülen un (fill) kasede yükselir, kaşıkla karıştırıldıkça (mix) hamur rengi gelir, girdap döner
#         (cupcake'te kase malzemeli başlar: un ve yumurta sarısı; karışınca kek hamuru olur)
#   DOUGH kurabiye hamuru: önce top; oklavayla açıldıkça (roll) yassı, büyük bir tabakaya döner
#   CUT   kesilmiş kurabiye: kalıbın şekli (shape); kalan hamur (leftover) kaybolur; fırında pişer (bake: altın rengi,
#         hafifçe kabarır); üstüne sır sürülür (icing: ortadan dışa yayılır, renk icing_color). Fırına giderken
#         tepsinin üstündedir (on_tray).
#   CUPS  cupcake kalıbı: yan yana CUPS kağıt kalıp; kepçeyle dolar (cup_fill), fırında kubbe gibi kabarır (bake),
#         krema torbasıyla her birinin üstüne kat kat krema sıkılır (frost, renk icing_color)
#   CAKE  pasta tabağı: katlar (layers; layer_drop ile yukarıdan düşer), krema yukarıdan aşağı kaplar (icing),
#         mum yuvaları (candle_slots) ve dikilen mumlar (candles)
#   TART  tart kabuğu: krema dolar (tart_fill), ortadaki sıranın TART_SLOTS yuvasına meyveler dizilir (fruits), reçel sürülünce
#         parlar (icing)
#   DONUT halka tatlı: açılmış hamurdan halka kalıbıyla kesilir, fırında pişer (bake), sır kasesine batırılır (dip:
#         kaseye iner, çıkınca sırlı; icing, renk icing_color)
#   PAN   pankek tavası ve yanında tabak: kepçeyle dökülen hamur (pan_fill) pişer (pan_cook), spatulayla çevrilince
#         tabaktaki yığına uçar (pan_flip; stack)
#   STACK tabakta pankek yığını (stack), üstüne bal dökülür (icing)
# Süsler (decorations) ve serpme şekerler (sprinkles) her ürünün üstünde durur (inside_point ürünün içine çeker).
# Sipariş balonu da bunu kullanır: show_finished(sipariş) bitmiş ürünü süssüz çizer.
# Şekiller shape_points'te (gorseller/svg_uret.py'deki kalıp görselleriyle aynı formüller).

const Settings := preload("res://oyunlar/hayvan_pastanesi/ayarlar.gd")

enum Stage { BOWL, DOUGH, CUT, CUPS, CAKE, TART, DONUT, PAN, STACK }

const OUT := Color("3b2f6b")
const FLOUR := Color("fffaf0")
const DOUGH := Color("f6d9a8")
const DOUGH_DARK := Color("e2b878")
const BATTER := Color("fbe3a6")
const YOLK := Color("ffc93d")
const BAKED := Color("e6a656")
const BAKED_DARK := Color("b8742f")
const BOWL := Color("9fd4ff")
const BOWL_INSIDE := Color("dcefff")
const TRAY := Color("c9d3ea")
const TRAY_DARK := Color("98a6c8")
const LINER := Color("ff9fc0")
const LINER_DARK := Color("e27aa3")
const SPONGE := Color("f8d796")
const SPONGE_DARK := Color("e0b35e")
const CREAM := Color("fffaf0")
const STAND := Color("ffffff")
const STAND_DARK := Color("d9d3ee")
const FLAME := Color("ffc93d")
const SPRINKLE_COLORS := [Color("ff5a6e"), Color("ffd23f"), Color("5cc95c"), Color("4fa8ff"), Color("a66bff"), Color("ff9f40")]
## Kurabiyenin yarıçapı (u biriminde) ve sırın kurabiyeye oranı
const COOKIE := 0.8
const ICING := 0.84
## Cupcake kalıpları (u biriminde): ortaları, kalıbın üst kenarı ve alt kenarı, yarım genişlikler
const CUP_X := [-0.64, 0.0, 0.64]
const CUP_TOP := 0.18
const CUP_BOTTOM := 0.66
const CUP_HALF := 0.28
const CUP_HALF_BOTTOM := 0.2
## Pasta (u biriminde): yarım genişlik, kat yüksekliği, alt katın dibi
const CAKE_HALF := 0.78
const LAYER_H := 0.32
const CAKE_BOTTOM := 0.42
## Tart (u biriminde): ortası, kabuğun ve içinin yarıçapları; meyveler ortada soldan sağa tek sıra (desen okunsun)
const TART_CENTER := Vector2(0.0, 0.12)
const TART_OUTER := Vector2(1.1, 0.6)
const TART_INNER := Vector2(0.92, 0.47)
const FRUIT_ROW := 0.76
const FRUIT_SIZE := 0.29
const CRUST := Color("f2c37e")
const CRUST_DARK := Color("d99a4e")
const CUSTARD := Color("fff1b0")
## Halka tatlı (u biriminde): halkanın orta yarıçapı ve kalınlığı
const DONUT_MID := 0.52
const DONUT_WIDTH := 0.42
## Pankek tavası ve tabağı (u biriminde)
const PAN_CENTER := Vector2(-0.42, 0.15)
const PAN_RADIUS := Vector2(0.5, 0.32)
const PLATE_CENTER := Vector2(0.62, 0.45)
const PANCAKE := Color("f7c26b")
const PANCAKE_DARK := Color("d9913a")
const HONEY := Color("ffb830")
const PAN_COLOR := Color("4a4566")
## Süslerin ürüne göre büyüklüğü (cupcake'ler küçük)
## Küçük çizilen ürün bu kat büyük kurulur (setup_small): çerçeve çizgileri ürünle orantılı incelir; küçük boyla
## kurulunca 5 px'lik çizgiler ürünü koyulaştırıyordu (cupcake kalıbı, pankek katları kararıyordu)
const SMALL_SCALE := 2.0
const DECO_SCALE := {"kurabiye": 1.0, "cupcake": 0.6, "pasta": 0.75, "tart": 0.7, "halka": 0.8, "pankek": 0.8}

var size: float = 260.0
var product: String = "kurabiye"
var stage: Stage = Stage.BOWL
var fill: float = 0.0                 # kasedeki un (0..1)
var mix: float = 0.0                  # karışma (0..1)
var swirl: float = 0.0                # karıştırma girdabının açısı
var roll: float = 0.0                 # hamurun açılması (0..1)
var shape: String = "daire"
var leftover: float = 0.0             # kesimden sonra kalan hamur (1 → 0 kaybolur)
var bake: float = 0.0                 # pişme (0..1)
var icing: float = 0.0                # sır / pasta kreması (0..1)
var icing_color: String = "pembe"
var on_tray: bool = false
var cup_fill: Array[float] = [0.0, 0.0, 0.0]
var frost: Array[float] = [0.0, 0.0, 0.0]
var layers: int = 0
var layer_drop: float = 1.0           # katlar yukarıdan düşerken (0 → 1)
var candle_slots: int = 0
var candles: Array[bool] = []
var tart_fill: float = 0.0
var fruits: Array[String] = []
var dip: float = 0.0                  # halka tatlı sır kasesine batarken (0 → 1 → 0)
var pan_fill: float = 0.0
var pan_cook: float = 0.0
var pan_flip: float = -1.0            # çevrilen pankek tavadan tabağa uçarken (0 → 1); -1: uçmuyor
var stack: int = 0
## Süsler: {"id", "pos" (u biriminde), "rot", "scale"}
var decorations: Array[Dictionary] = []
## Serpme şekerler: {"pos" (u biriminde), "rot", "color"}
var sprinkles: Array[Dictionary] = []
var bowl_alpha: float = 1.0           # kase kaybolurken

var _phases: Array[float] = []
var _textures := {}
var _time: float = 0.0


func setup(product_size: float) -> void:
	size = product_size
	_phases = [randf() * TAU, randf() * TAU]
	queue_redraw()


## Ekranda display_size boyunda görünen küçük ürün (vitrin, albüm, çıkartma): SMALL_SCALE kat büyük kurulup düğüm
## ölçeğiyle küçültülür (scale sonradan değiştirilecekse draw_scale'e bölünür); çok küçükte (çıkartma) daha büyük kat
func setup_small(display_size: float, draw_scale: float = SMALL_SCALE) -> void:
	setup(display_size * draw_scale)
	scale = Vector2.ONE / draw_scale


## Siparişin ürünü ilk haliyle başlar (ayarlar.gd PRODUCTS "start"; kolay siparişte "easy" "start")
func begin(order: Dictionary) -> void:
	product = order["product"]
	var start: String = Settings.PRODUCTS[product]["start"]
	if order.get("easy", false):
		start = Settings.PRODUCTS[product]["easy"]["start"]
	match start:
		"bowl":
			stage = Stage.BOWL
			fill = 0.0
		"batter":
			stage = Stage.BOWL
			fill = 1.0
		"stand":
			stage = Stage.CAKE
			layers = 0
		"dough":
			stage = Stage.DOUGH
			roll = 0.0
		"cups":
			stage = Stage.CUPS
		"shell":
			stage = Stage.TART
		"sheet":
			stage = Stage.DOUGH
			roll = 1.0
	candle_slots = order["candles"]
	candles.clear()
	candles.resize(candle_slots)
	candles.fill(false)


## Sipariş balonundaki bitmiş ürün (süssüz)
func show_finished(order: Dictionary) -> void:
	begin(order)
	icing_color = order["color"]
	bake = 1.0
	icing = 1.0
	match product:
		"kurabiye":
			stage = Stage.CUT
			shape = order["shape"]
		"cupcake":
			stage = Stage.CUPS
			cup_fill.fill(1.0)
			frost.fill(1.0)
		"pasta":
			layers = order["layers"]
			candles.fill(true)
		"tart":
			tart_fill = 1.0
			fruits.assign(order["pattern"])
		"halka":
			stage = Stage.DONUT
		"pankek":
			stage = Stage.STACK
			stack = order["stack"]
	queue_redraw()


## Kurabiyenin şekli: birim yarıçaplı çokgen (y aşağı)
static func shape_points(name: String) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match name:
		"kalp":
			for k in 72:
				var t := TAU * k / 72.0
				var x := 16.0 * pow(sin(t), 3)
				var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
				pts.append(Vector2(x / 16.0, (y - 2.5) / 16.0))
		"yildiz":
			for k in 10:
				var a := -PI / 2.0 + PI * k / 5.0
				pts.append(Vector2.from_angle(a) * (1.0 if k % 2 == 0 else 0.5))
		"kare":
			for k in 64:
				var a := TAU * k / 64.0
				var c := cos(a)
				var s := sin(a)
				pts.append(0.88 * Vector2(signf(c) * sqrt(absf(c)), signf(s) * sqrt(absf(s))))
		"cicek":
			var petals := [[Vector2.ZERO, 0.5]]
			for k in 6:
				petals.append([Vector2.from_angle(-PI / 2.0 + TAU * k / 6.0) * 0.56, 0.4])
			pts = _union(petals)
		"ayi":
			pts = _union([[Vector2(0.0, 0.1), 0.78], [Vector2(-0.6, -0.6), 0.32], [Vector2(0.6, -0.6), 0.32]])
		_:
			for k in 64:
				pts.append(Vector2.from_angle(TAU * k / 64.0))
	return pts


# Dairelerin birleşimi: merkezden çıkan her ışında dairelerin en uzak kesişimi ([merkez, yarıçap] listesi)
static func _union(circles: Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 120:
		var d := Vector2.from_angle(TAU * k / 120.0)
		var best := 0.0
		for circle: Array in circles:
			var c: Vector2 = circle[0]
			var r: float = circle[1]
			var b := d.dot(c)
			var disc := b * b - c.length_squared() + r * r
			if disc >= 0.0:
				best = maxf(best, b + sqrt(disc))
		pts.append(d * best)
	return pts


# --- Sorgular (ekran koordinatı) ---

func unit() -> float:
	return size / 2.0 * global_scale.x


## Kasenin ağzının ortası
func bowl_mouth_global() -> Vector2:
	return to_global(Vector2(0.0, -0.2 * size / 2.0))


## Açılan hamurun yarıçapı (u biriminde)
func dough_radius() -> float:
	return lerpf(0.42, 1.0, roll)


## Cupcake'in tepesi (kalıbın ağzı; pişince kubbenin üstü)
func cup_top_global(index: int) -> Vector2:
	return to_global(Vector2(CUP_X[index], CUP_TOP - 0.24 * bake) * size / 2.0)


## Noktanın üstünde olduğu cupcake (cömert); yoksa -1
func cup_at(point: Vector2) -> int:
	var local := to_local(point) / (size / 2.0)
	if local.y < -0.85 or local.y > CUP_BOTTOM + 0.1:
		return -1
	for i in CUP_X.size():
		if absf(local.x - CUP_X[i]) < 0.32:
			return i
	return -1


## Pastanın üst yüzü (u biriminde)
func cake_top() -> float:
	return CAKE_BOTTOM - layers * LAYER_H


## Mum yuvasının yeri (u biriminde)
func candle_slot(index: int) -> Vector2:
	var gap := minf(0.3, 1.3 / maxf(candle_slots, 1))
	return Vector2((index - (candle_slots - 1) / 2.0) * gap, cake_top() + (0.025 if index % 2 == 1 else -0.01))


func candle_global(index: int) -> Vector2:
	return to_global(candle_slot(index) * size / 2.0)


## İlk boş mum yuvası; yoksa -1
func free_candle() -> int:
	return candles.find(false)


## Tartın ortası, meyve yuvası, tavanın ortası, yığının üstü (ekran)
func tart_center_global() -> Vector2:
	return to_global(TART_CENTER * size / 2.0)


func fruit_slot(index: int) -> Vector2:
	var t := index / float(Settings.TART_SLOTS - 1)
	return TART_CENTER + Vector2(lerpf(-FRUIT_ROW, FRUIT_ROW, t), 0.0)


func fruit_slot_global(index: int) -> Vector2:
	return to_global(fruit_slot(index) * size / 2.0)


func pan_center_global() -> Vector2:
	return to_global(PAN_CENTER * size / 2.0)


func stack_top() -> float:
	return 0.58 - stack * 0.13


func stack_top_global() -> Vector2:
	return to_global(Vector2(0.0, stack_top()) * size / 2.0)


## Nokta ürünün üstünde mi (kurabiyede şeklin biraz dışı da sayılır)
func contains(point: Vector2, margin: float = 1.15) -> bool:
	var local := to_local(point) / (size / 2.0)
	match stage:
		Stage.BOWL:
			return absf(local.x) < 1.05 * margin and local.y > -0.6 * margin and local.y < 0.6 * margin
		Stage.DOUGH:
			return local.length() < dough_radius() * margin
		Stage.CUPS:
			return absf(local.x) < 0.95 * margin and local.y > -0.7 * margin and local.y < 0.75 * margin
		Stage.CAKE:
			var top := minf(cake_top(), CAKE_BOTTOM - LAYER_H)
			return absf(local.x) < 0.95 * margin and local.y > top - 0.45 * margin and local.y < 0.8 * margin
		Stage.TART:
			return absf(local.x) < 1.1 * margin and local.y > -0.5 * margin and local.y < 0.8 * margin
		Stage.PAN:
			return absf(local.x) < 1.3 * margin and local.y > -0.6 * margin and local.y < 0.75 * margin
		Stage.STACK:
			return absf(local.x) < 0.95 * margin and local.y > stack_top() - 0.5 * margin and local.y < 0.8 * margin
	return local.length() < COOKIE * margin


## Ürünün içindeki en yakın nokta (u biriminde; süs ve şeker üründen taşmasın)
func inside_point(point: Vector2) -> Vector2:
	var local := to_local(point) / (size / 2.0)
	match stage:
		Stage.CUPS:
			var best := 0
			for i in CUP_X.size():
				if absf(local.x - CUP_X[i]) < absf(local.x - CUP_X[best]):
					best = i
			var c := Vector2(CUP_X[best], CUP_TOP - 0.24 * bake - 0.1)
			var d := (local - c) / Vector2(0.2, 0.12)
			return c + d.limit_length(1.0) * Vector2(0.2, 0.12)
		Stage.CAKE:
			return Vector2(clampf(local.x, -CAKE_HALF * 0.85, CAKE_HALF * 0.85), clampf(local.y, cake_top() + 0.08, CAKE_BOTTOM - 0.06))
		Stage.TART:
			var d := (local - TART_CENTER) / (TART_INNER * 0.85)
			return TART_CENTER + d.limit_length(1.0) * TART_INNER * 0.85
		Stage.DONUT:
			var r := clampf(local.length(), DONUT_MID - DONUT_WIDTH * 0.38, DONUT_MID + DONUT_WIDTH * 0.38)
			return (local.normalized() if local.length() > 0.01 else Vector2.RIGHT) * r
		Stage.STACK:
			var c := Vector2(0.0, stack_top() - 0.02)
			var e := (local - c) / Vector2(0.55, 0.13)
			return c + e.limit_length(1.0) * Vector2(0.55, 0.13)
	var poly := _scaled(shape_points(shape), COOKIE * ICING * 0.86)
	var p := local
	for k in 12:
		if Geometry2D.is_point_in_polygon(p, poly):
			return p
		p *= 0.85
	return Vector2.ZERO


# --- Kayıt (vitrin) ---

## Bitmiş ürünün çizim bilgisi (vitrin kaydı; süsler ve şekerler dahil)
func to_dict() -> Dictionary:
	var decos: Array = []
	for d in decorations:
		decos.append({"id": d["id"], "pos": d["pos"], "rot": d["rot"]})
	return {
		"product": product, "stage": stage, "shape": shape, "icing_color": icing_color, "bake": bake, "icing": icing,
		"cup_fill": cup_fill.duplicate(), "frost": frost.duplicate(), "layers": layers, "candle_slots": candle_slots,
		"candles": candles.duplicate(), "decorations": decos, "sprinkles": sprinkles.duplicate(true),
		"tart_fill": tart_fill, "fruits": fruits.duplicate(), "stack": stack,
	}


func from_dict(data: Dictionary) -> void:
	product = data.get("product", "kurabiye")
	stage = data.get("stage", Stage.CUT)
	shape = data.get("shape", "daire")
	icing_color = data.get("icing_color", "pembe")
	bake = data.get("bake", 1.0)
	icing = data.get("icing", 1.0)
	cup_fill.assign(data.get("cup_fill", [1.0, 1.0, 1.0]))
	frost.assign(data.get("frost", [1.0, 1.0, 1.0]))
	layers = data.get("layers", 1)
	candle_slots = data.get("candle_slots", 0)
	candles.assign(data.get("candles", []))
	tart_fill = data.get("tart_fill", 1.0)
	fruits.assign(data.get("fruits", []))
	stack = data.get("stack", 0)
	decorations.clear()
	for d: Dictionary in data.get("decorations", []):
		decorations.append({"id": d["id"], "pos": d["pos"], "rot": d["rot"], "scale": 1.0})
	sprinkles.assign(data.get("sprinkles", []))
	queue_redraw()


# --- Değişiklikler ---

func add_decoration(id: String, point: Vector2) -> void:
	decorations.append({"id": id, "pos": inside_point(point), "rot": randf_range(-0.35, 0.35), "scale": 0.0})
	var index := decorations.size() - 1
	create_tween().tween_method(func(v: float) -> void: _set_deco_scale(index, v), 1.6, 1.0, 0.25).set_trans(Tween.TRANS_BACK)


func _set_deco_scale(index: int, value: float) -> void:
	if index < decorations.size():
		decorations[index]["scale"] = value


func add_sprinkle(point: Vector2) -> void:
	var p := inside_point(point + Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * size * 0.08)
	sprinkles.append({"pos": p, "rot": randf() * PI, "color": SPRINKLE_COLORS.pick_random()})


## Pastaya kat konur: katlar yukarıdan düşer
func set_layers(count: int) -> void:
	layers = count
	layer_drop = 0.0
	create_tween().tween_property(self, "layer_drop", 1.0, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## Mum en yakın boş yuvaya dikilir; yuvanın sırası (yoksa -1)
func add_candle(point: Vector2) -> int:
	var local := to_local(point) / (size / 2.0)
	var best := -1
	for i in candle_slots:
		if not candles[i] and (best == -1 or absf(candle_slot(i).x - local.x) < absf(candle_slot(best).x - local.x)):
			best = i
	if best != -1:
		candles[best] = true
	return best


func _texture(id: String) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = Settings.texture(id)
	return _textures[id]


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


# --- Çizim ---

func _draw() -> void:
	var u := size / 2.0
	match stage:
		Stage.BOWL:
			_draw_bowl(u)
		Stage.DOUGH:
			_draw_dough(u, dough_radius())
		Stage.CUT:
			if on_tray:
				_draw_tray(u)
			if leftover > 0.01:
				_draw_dough(u, 1.0, leftover)
			_draw_cookie(u)
		Stage.CUPS:
			_draw_cups(u)
		Stage.CAKE:
			_draw_cake(u)
		Stage.TART:
			_draw_tart(u)
		Stage.DONUT:
			if leftover > 0.01:
				_draw_dough(u, 1.0, leftover)
			_draw_donut(u)
		Stage.PAN:
			_draw_pan(u)
		Stage.STACK:
			_draw_stack(u, Vector2(0.0, 0.55), 1.0, stack)
	_draw_toppings(u)


func _draw_bowl(u: float) -> void:
	var a := bowl_alpha
	var c := Vector2(0.0, -0.2 * u)
	var rim := Vector2(0.98 * u, 0.26 * u)
	var final := DOUGH if product == "kurabiye" else BATTER
	# Gölge
	_ellipse(Vector2(0.0, 0.62 * u), Vector2(0.8 * u, 0.1 * u), Color(OUT, 0.15 * a))
	# Kasenin içi (arka)
	_ellipse(c, rim + Vector2(5, 5), Color(OUT, a))
	_ellipse(c, rim, Color(BOWL_INSIDE, a))
	# İçindekiler: un yükselir, karıştıkça hamur rengi gelir
	if fill > 0.01:
		var top := c + Vector2(0.0, (1.0 - fill) * 0.3 * u)
		var r := Vector2(0.86 * u * (0.75 + 0.25 * fill), 0.21 * u)
		if mix >= 1.0 and product == "kurabiye":
			# Hamur topu: kasenin ortasında kabarık
			_ellipse(top + Vector2(0.0, -0.08 * u), Vector2(0.55 * u, 0.3 * u), Color(DOUGH_DARK, a))
			_ellipse(top + Vector2(0.0, -0.12 * u), Vector2(0.5 * u, 0.27 * u), Color(DOUGH, a))
		else:
			_ellipse(top, r, Color(FLOUR.lerp(final, mix), a))
			# Un tepeciği ve (cupcake'te) yumurta sarıları karışmadan önce görünür
			if mix < 0.3:
				var fade := a * (1.0 - mix / 0.3)
				_ellipse(top + Vector2(0.0, -0.06 * u * fill), r * Vector2(0.45, 0.6), Color(Color.WHITE, fade))
				if product != "kurabiye":
					for side in [-1.0, 1.0]:
						var yolk := top + Vector2(side * r.x * 0.45, r.y * 0.1)
						_ellipse(yolk, Vector2(0.13, 0.07) * u, Color(Color.WHITE, fade))
						_ellipse(yolk, Vector2(0.07, 0.045) * u, Color(YOLK, fade))
			if mix > 0.0 and mix < 1.0:
				for k in 3:
					var start := swirl + TAU * k / 3.0
					var points := PackedVector2Array()
					for j in 12:
						var t := j / 11.0
						var ang := start + t * 2.2
						var rr := lerpf(0.15, 0.75, t)
						points.append(top + Vector2(cos(ang) * r.x * rr, sin(ang) * r.y * rr))
					draw_polyline(points, Color(final.darkened(0.15), a * 0.8), 4.0, true)
	# Kasenin ön yüzü: ağzın alt yarısı ve yuvarlak gövde
	var body := PackedVector2Array()
	for k in 17:
		var ang := PI * k / 16.0
		body.append(c + Vector2(cos(ang) * rim.x, sin(ang) * rim.y))
	for k in 17:
		var ang := PI - PI * k / 16.0
		body.append(Vector2(cos(ang) * 0.92 * u, 0.0) + Vector2(0.0, 0.08 * u) + Vector2(0.0, sin(ang) * 0.52 * u))
	draw_colored_polygon(body, Color(BOWL, a))
	# Beyaz şerit ve parıltı
	var stripe := PackedVector2Array()
	for k in 17:
		var ang := PI * k / 16.0
		stripe.append(Vector2(cos(ang) * 0.93 * u, 0.12 * u + sin(ang) * 0.2 * u))
	draw_polyline(stripe, Color(1, 1, 1, 0.7 * a), 0.07 * u, true)
	_ellipse(Vector2(-0.55 * u, 0.12 * u), Vector2(0.08 * u, 0.18 * u), Color(1, 1, 1, 0.5 * a))
	body.append(body[0])
	draw_polyline(body, Color(OUT, a), 6.0, true)


# Hamur: r yarıçaplı (u biriminde), hafif tümsekli disk; r küçükken top gibi kalın ve gölgeli
func _draw_dough(u: float, r: float, alpha: float = 1.0) -> void:
	var ball := clampf((0.6 - r) / 0.18, 0.0, 1.0)
	var points := PackedVector2Array()
	for k in 48:
		var ang := TAU * k / 48.0
		var f := 1.0 + 0.04 * sin(5.0 * ang + _phases[0]) + 0.025 * sin(7.0 * ang + _phases[1])
		points.append(Vector2(cos(ang), sin(ang) * lerpf(1.0, 0.85, ball)) * r * u * f)
	_ellipse(Vector2(0.0, r * u * 0.9), Vector2(r * u * 0.95, r * u * 0.15), Color(OUT, 0.12 * alpha))
	draw_colored_polygon(points, Color(DOUGH_DARK, alpha))
	var top := PackedVector2Array()
	for p in points:
		top.append(p * 0.94 + Vector2(0.0, -r * u * 0.06 * (1.0 + ball * 2.0)))
	draw_colored_polygon(top, Color(DOUGH, alpha))
	var outline := points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, Color(OUT, alpha), 5.0, true)
	# Unlu benekler ve parıltı
	for k in 7:
		var ang := TAU * k / 7.0 + _phases[0]
		Cizim.daire(self, Vector2(cos(ang), sin(ang) * 0.8) * r * u * 0.55, maxf(2.0, r * u * 0.03), Color(1, 1, 1, 0.55 * alpha))
	_ellipse(Vector2(-0.35, -0.4) * r * u, Vector2(0.22, 0.09) * r * u, Color(1, 1, 1, 0.45 * alpha))


func _draw_tray(u: float) -> void:
	var rect := Rect2(Vector2(-1.0, -0.95) * u, Vector2(2.0, 1.9) * u)
	_rounded(rect, TRAY, int(0.16 * u), OUT, 6)
	_rounded(rect.grow(-0.1 * u), TRAY_DARK.lerp(TRAY, 0.5), int(0.1 * u), Color(0, 0, 0, 0), 0)


func _draw_cookie(u: float) -> void:
	var puff := 1.0 + 0.06 * bake
	var unit_shape := shape_points(shape)
	var cookie := _scaled(unit_shape, COOKIE * u * puff)
	var color := DOUGH.lerp(BAKED, bake)
	var dark := DOUGH_DARK.lerp(BAKED_DARK, bake)
	# Gölge, kalınlık (alt kenar) ve üst yüz
	draw_colored_polygon(_moved(cookie, Vector2(0.0, 0.08 * u)), dark)
	draw_colored_polygon(cookie, color)
	_outline(_moved(cookie, Vector2(0.0, 0.08 * u)), 5.0)
	_outline(cookie, 5.0)
	if icing < 0.02:
		# Hamur benekleri (sırın altında kalır)
		for k in 6:
			var ang := TAU * k / 6.0 + _phases[0]
			Cizim.daire(self, Vector2(cos(ang), sin(ang)) * u * 0.4, maxf(2.0, u * 0.025), Color(dark, 0.6))
	else:
		var grow := ICING * (0.3 + 0.7 * clampf(icing, 0.0, 1.0))
		var colors: Array = Settings.COLORS[icing_color]
		var alpha := clampf(icing * 4.0, 0.0, 1.0)
		var glaze := _scaled(unit_shape, COOKIE * u * puff * grow)
		draw_colored_polygon(glaze, Color(colors[1], alpha))
		_outline(glaze, 3.0, Color(colors[2], alpha))
		var shine := _moved(_scaled(unit_shape, COOKIE * u * puff * grow * 0.55), Vector2(-0.12, -0.14) * u * grow)
		draw_colored_polygon(shine, Color(colors[0], alpha * 0.55))


# Cupcake kalıbı: metal tepsi, kağıt kalıplar, içlerindeki hamur, pişince kubbe, üstte kat kat krema
func _draw_cups(u: float) -> void:
	var tin := Rect2(Vector2(-1.0, CUP_TOP + 0.08) * u, Vector2(2.0, CUP_BOTTOM - CUP_TOP + 0.04) * u)
	_rounded(Rect2(tin.position + Vector2(0, 0.05 * u), tin.size), TRAY_DARK, int(0.12 * u), OUT, 5)
	_rounded(tin, TRAY, int(0.12 * u), OUT, 5)
	var colors: Array = Settings.COLORS[icing_color]
	for i in CUP_X.size():
		var x: float = CUP_X[i] * u
		var top := CUP_TOP * u
		# Kağıt kalıp: aşağı doğru daralan, dikey çizgili
		var liner := PackedVector2Array([Vector2(x - CUP_HALF * u, top), Vector2(x + CUP_HALF * u, top),
			Vector2(x + CUP_HALF_BOTTOM * u, CUP_BOTTOM * u), Vector2(x - CUP_HALF_BOTTOM * u, CUP_BOTTOM * u)])
		draw_colored_polygon(liner, LINER)
		for k in 5:
			var t := (k + 1) / 6.0
			draw_line(Vector2(x + lerpf(-CUP_HALF, CUP_HALF, t) * u, top + 4.0),
				Vector2(x + lerpf(-CUP_HALF_BOTTOM, CUP_HALF_BOTTOM, t) * u, CUP_BOTTOM * u - 3.0), LINER_DARK, 3.0)
		_outline(liner, 4.5)
		# Kalıbın ağzı ve içindeki hamur (dolu kısmı ortadan büyür)
		var mouth := Vector2(CUP_HALF * u, 0.07 * u)
		if bake < 0.05:
			_ellipse(Vector2(x, top), mouth, Color("ffd9e8"))
			if cup_fill[i] > 0.01:
				_ellipse(Vector2(x, top), mouth * sqrt(cup_fill[i]) * 0.95, BATTER)
			_ellipse_outline(Vector2(x, top), mouth, 4.0)
		else:
			# Pişen kubbe: kalıbın üstünde yükselir, rengi koyulaşır
			var dome := PackedVector2Array()
			var h := 0.26 * bake * u
			for k in 17:
				var ang := PI + PI * k / 16.0
				dome.append(Vector2(x + cos(ang) * (CUP_HALF + 0.03) * u, top + sin(ang) * h))
			draw_colored_polygon(dome, BATTER.lerp(BAKED, bake))
			_outline(dome, 4.5)
			Cizim.daire(self, Vector2(x - CUP_HALF * 0.4 * u, top - h * 0.6), u * 0.035, Color(1, 1, 1, 0.5))
		# Krema: ortadan yukarı doğru üç kat ve sivri tepe
		var f: float = frost[i]
		if f > 0.01:
			var base := top - 0.2 * bake * u
			for k in 3:
				var grow := clampf(f * 3.0 - k, 0.0, 1.0)
				if grow <= 0.0:
					break
				var r := Vector2((0.3 - 0.07 * k) * u, 0.1 * u) * (0.5 + 0.5 * grow)
				var c := Vector2(x, base - k * 0.1 * u)
				_ellipse(c + Vector2(0, 4), r + Vector2(4, 4), colors[2])
				_ellipse(c, r, colors[1])
				_ellipse(c + Vector2(-r.x * 0.3, -r.y * 0.35), r * Vector2(0.45, 0.35), Color(colors[0], 0.8))
			if f >= 1.0:
				var tip := PackedVector2Array([Vector2(x - 0.07 * u, base - 0.28 * u), Vector2(x + 0.07 * u, base - 0.28 * u), Vector2(x + 0.02 * u, base - 0.4 * u)])
				draw_colored_polygon(tip, colors[1])
				_outline(tip, 3.0, colors[2])


# Pasta: tabak ve ayak, üst üste katlar (aralarında krema), yukarıdan aşağı akan krema, mumlar
func _draw_cake(u: float) -> void:
	# Pasta tabağı
	_rounded(Rect2(Vector2(-0.18, CAKE_BOTTOM + 0.06) * u, Vector2(0.36, 0.2) * u), STAND_DARK, int(0.05 * u), OUT, 4)
	_ellipse(Vector2(0.0, CAKE_BOTTOM + 0.27) * u, Vector2(0.4, 0.06) * u, STAND_DARK)
	_ellipse(Vector2(0.0, CAKE_BOTTOM * u + 0.04 * u), Vector2(1.0, 0.13) * u + Vector2(4, 4), OUT)
	_ellipse(Vector2(0.0, CAKE_BOTTOM * u + 0.04 * u), Vector2(1.0, 0.13) * u, STAND)
	if layers == 0:
		return
	var drop := (1.0 - layer_drop) * 0.6 * u
	var ry := 0.1 * u
	var w := CAKE_HALF * u
	for k in layers:
		var bottom := (CAKE_BOTTOM - k * LAYER_H) * u - drop * (k + 1) / layers
		var top := bottom - LAYER_H * u
		var body := PackedVector2Array()
		for j in 13:
			var ang := PI * j / 12.0
			body.append(Vector2(cos(ang) * w, bottom + sin(ang) * ry))
		body.append(Vector2(-w, top))
		body.append(Vector2(w, top))
		draw_colored_polygon(body, SPONGE)
		_outline(body, 4.5)
		_ellipse(Vector2(0.0, top), Vector2(w, ry), SPONGE.lightened(0.25))
		_ellipse_outline(Vector2(0.0, top), Vector2(w, ry), 4.5)
		# Katlar arasında krema
		if k > 0:
			draw_line(Vector2(-w + 4.0, bottom), Vector2(w - 4.0, bottom), CREAM, 0.06 * u)
	var top_y := cake_top() * u - drop
	var colors: Array = Settings.COLORS[icing_color]
	if icing > 0.01:
		var total := layers * LAYER_H * u + ry
		var depth := total * clampf(icing, 0.0, 1.0)
		# Krema perdesi: üstten aşağı akar, alt kenarı dalgalı damlalar
		var coat := PackedVector2Array([Vector2(-w - 3.0, top_y), Vector2(w + 3.0, top_y)])
		for j in 25:
			var x := w + 3.0 - (2.0 * w + 6.0) * j / 24.0
			var wave := 0.035 * u * (1.0 + sin(x / u * 14.0 + _phases[0]))
			coat.append(Vector2(x, top_y + depth + wave))
		draw_colored_polygon(coat, colors[1])
		_outline(coat, 4.0, colors[2])
		# Katların arası krema boncuklarıyla belli olur (kat sayısı kremanın altında da görünsün)
		for k in range(1, layers):
			var y := (CAKE_BOTTOM - k * LAYER_H) * u - drop + ry * 0.6
			if y > top_y + depth:
				break
			for j in 9:
				var bead := Vector2(lerpf(-w * 0.9, w * 0.9, j / 8.0), y + sin(j * 0.7) * 1.5)
				Cizim.daire(self, bead, 0.055 * u + 2.0, colors[2])
				Cizim.daire(self, bead, 0.055 * u, colors[0])
		_ellipse(Vector2(0.0, top_y), Vector2(w + 3.0, ry), colors[1])
		_ellipse(Vector2(-w * 0.3, top_y - ry * 0.2), Vector2(w * 0.4, ry * 0.4), Color(colors[0], 0.7))
		_ellipse_outline(Vector2(0.0, top_y), Vector2(w + 3.0, ry), 4.0, colors[2])
	# Mum yuvaları (krema bitince) ve mumlar
	if icing >= 1.0:
		for i in candle_slots:
			var p := candle_slot(i) * u
			if candles[i]:
				_draw_candle(p, u, i)
			else:
				draw_arc(p, 0.05 * u, 0.0, TAU, 16, Color(1, 1, 1, 0.9), 3.0, true)


func _draw_candle(p: Vector2, u: float, index: int) -> void:
	var w := 0.07 * u
	var h := 0.3 * u
	var stick := Rect2(p.x - w / 2.0, p.y - h, w, h)
	_rounded(stick, Color.WHITE, int(w * 0.3), OUT, 3)
	for k in 3:
		var y := p.y - h + h * (0.2 + 0.3 * k)
		draw_line(Vector2(p.x - w / 2.0 + 2.0, y + w * 0.4), Vector2(p.x + w / 2.0 - 2.0, y), Color("ff8fc0"), 4.0)
	draw_line(Vector2(p.x, p.y - h), Vector2(p.x, p.y - h - 0.04 * u), OUT, 3.0)
	var flicker := 1.0 + 0.12 * sin(_time * 14.0 + index * 1.7)
	var tip := Vector2(p.x, p.y - h - 0.04 * u)
	var flame := PackedVector2Array()
	for k in 20:
		var ang := TAU * k / 20.0
		var r := Vector2(0.045, 0.08 * flicker) * u
		var q := Vector2(sin(ang) * r.x * (1.0 - 0.5 * maxf(0.0, -cos(ang))), -cos(ang) * r.y)
		flame.append(tip + Vector2(0, -0.07 * u) + q)
	draw_colored_polygon(flame, FLAME)
	_outline(flame, 2.5, Color("ff7a3d"))


# Tart: kabuk (tırtıklı kenar, yan duvar), içinde krema, halkada meyveler, reçel parlaklığı
func _draw_tart(u: float) -> void:
	var c := TART_CENTER * u
	_ellipse(c + Vector2(0.0, 0.3 * u), TART_OUTER * u * Vector2(0.95, 0.5), Color(OUT, 0.15))
	# Yan duvar ve tırtıklı kenar
	var wall := PackedVector2Array()
	for k in 17:
		var a := PI * k / 16.0
		wall.append(c + Vector2(cos(a) * TART_OUTER.x, sin(a) * TART_OUTER.y) * u + Vector2(0.0, 0.16 * u))
	for k in 17:
		var a := PI - PI * k / 16.0
		wall.append(c + Vector2(cos(a) * TART_OUTER.x, sin(a) * TART_OUTER.y) * u)
	draw_colored_polygon(wall, CRUST_DARK)
	_outline(wall, 4.5)
	for k in 28:
		var a := TAU * k / 28.0
		Cizim.daire(self, c + Vector2(cos(a) * TART_OUTER.x, sin(a) * TART_OUTER.y) * u, 0.09 * u + 3.0, OUT)
	_ellipse(c, TART_OUTER * u, CRUST)
	for k in 28:
		var a := TAU * k / 28.0
		Cizim.daire(self, c + Vector2(cos(a) * TART_OUTER.x, sin(a) * TART_OUTER.y) * u, 0.09 * u, CRUST)
	_ellipse(c, TART_INNER * u, CRUST_DARK)
	_ellipse_outline(c, TART_INNER * u, 3.5)
	# Krema ortadan dolar
	if tart_fill > 0.01:
		_ellipse(c, TART_INNER * u * sqrt(tart_fill) * 0.97, CUSTARD)
		_ellipse(c + Vector2(-0.2, -0.08) * u, Vector2(0.22, 0.06) * u * sqrt(tart_fill), Color(1, 1, 1, 0.6))
	# Meyve yuvaları ve meyveler
	if tart_fill >= 1.0:
		for i in Settings.TART_SLOTS:
			var p := fruit_slot(i) * u
			if i < fruits.size():
				var tex := _texture("meyve_" + fruits[i])
				var w := FRUIT_SIZE * u
				draw_texture_rect(tex, Rect2(p - Vector2(w, w) / 2.0, Vector2(w, w)), false)
			else:
				draw_arc(p, FRUIT_SIZE * 0.4 * u, 0.0, TAU, 20, Color(OUT, 0.4), 3.5, true)
	# Reçel: kırmızımsı parlak cila
	if icing > 0.01:
		_ellipse(c, TART_INNER * u * 0.97, Color(1.0, 0.3, 0.42, 0.22 * icing))
		for k in 3:
			var a := -2.4 + k * 0.35
			draw_arc(c, TART_INNER.x * u * 0.8, a, a + 0.25, 8, Color(1, 1, 1, 0.7 * icing), 4.0, true)


# Halka tatlı: hamur halkası, pişince altın rengi; sırlıysa üstte renkli sır ve damlalar; batırılırken kaseye iner
func _draw_donut(u: float) -> void:
	var down := Vector2(0.0, dip * 0.45 * u)
	var color := DOUGH.lerp(BAKED, bake)
	var dark := DOUGH_DARK.lerp(BAKED_DARK, bake)
	var mid := DONUT_MID * u
	var width := DONUT_WIDTH * u
	draw_arc(down + Vector2(0.0, 0.07 * u), mid, 0.0, TAU, 64, dark, width, true)
	draw_arc(down, mid, 0.0, TAU, 64, color, width, true)
	draw_arc(down, mid + width / 2.0, 0.0, TAU, 64, OUT, 5.0, true)
	draw_arc(down, mid - width / 2.0, 0.0, TAU, 64, OUT, 5.0, true)
	if icing > 0.01:
		var colors: Array = Settings.COLORS[icing_color]
		draw_arc(down, mid, 0.0, TAU, 64, colors[1], width * 0.8, true)
		# Dış kenarda damlalar
		for k in 9:
			var a := TAU * k / 9.0 + _phases[0]
			var p := down + Vector2.from_angle(a) * (mid + width * 0.38)
			Cizim.daire(self, p, width * 0.12, colors[1])
		draw_arc(down, mid - width * 0.15, -2.5, -1.4, 12, Color(colors[0], 0.9), width * 0.14, true)
	if bake < 0.02 and icing < 0.02:
		for k in 6:
			Cizim.daire(self, down + Vector2.from_angle(TAU * k / 6.0 + _phases[0]) * mid, maxf(2.0, u * 0.025), Color(dark, 0.6))
	# Sır kasesinin önü (batırılırken)
	if dip > 0.01 and icing_color != "":
		var colors: Array = Settings.COLORS[icing_color]
		var top := 0.38 * u
		var a := clampf(dip * 3.0, 0.0, 1.0)
		var bowl := PackedVector2Array()
		for k in 17:
			var t := PI * k / 16.0
			bowl.append(Vector2(cos(t) * 0.95 * u, top + sin(t) * 0.5 * u))
		_ellipse(Vector2(0.0, top), Vector2(0.95, 0.2) * u, Color(colors[1], a))
		draw_colored_polygon(bowl, Color(1, 1, 1, a))
		bowl.append(bowl[0])
		draw_polyline(bowl, Color(OUT, a), 5.0, true)


# Pankek tavası (solda) ve tabak (sağda): tavada hamur pişer, çevrilen pankek yay çizip yığına uçar
func _draw_pan(u: float) -> void:
	var c := PAN_CENTER * u
	var r := PAN_RADIUS * u
	# Sap, tava, kenar
	draw_line(c + Vector2(-r.x * 0.9, r.y * 0.4), c + Vector2(-r.x * 1.7, r.y * 1.1), OUT, 0.17 * u)
	draw_line(c + Vector2(-r.x * 0.9, r.y * 0.4), c + Vector2(-r.x * 1.7, r.y * 1.1), Color("ff7a7a"), 0.1 * u)
	_ellipse(c + Vector2(0.0, 0.06 * u), r + Vector2(5, 5), OUT)
	_ellipse(c + Vector2(0.0, 0.06 * u), r, PAN_COLOR.darkened(0.2))
	_ellipse(c, r + Vector2(4, 4), OUT)
	_ellipse(c, r, PAN_COLOR)
	_ellipse(c, r * 0.86, PAN_COLOR.lightened(0.12))
	# Tavadaki hamur / pankek
	if pan_fill > 0.01 and pan_flip < 0.0:
		var pr := r * 0.78 * sqrt(pan_fill)
		_ellipse(c, pr + Vector2(3, 3), PANCAKE_DARK.lerp(OUT, 0.3))
		_ellipse(c, pr, BATTER.lerp(PANCAKE, pan_cook * 0.6))
		if pan_cook > 0.2:
			for k in 6:
				var a := TAU * k / 6.0 + _phases[1]
				draw_arc(c + Vector2(cos(a) * pr.x * 0.55, sin(a) * pr.y * 0.55), 0.03 * u, 0.0, TAU, 10, Color(PANCAKE_DARK, pan_cook), 2.5, true)
	# Tabak ve yığın
	_draw_stack(u, PLATE_CENTER, 0.62, stack)
	# Uçan pankek: tavadan tabağa yay, dönerek (dikey basılarak) çevrilir
	if pan_flip >= 0.0:
		var top := PLATE_CENTER + Vector2(0.0, (0.5 - stack * 0.13) * 0.62 - 0.55 * 0.62)
		var p := (PAN_CENTER.lerp(top, pan_flip) + Vector2(0.0, -0.8 * sin(pan_flip * PI))) * u
		var squash := absf(cos(pan_flip * TAU))
		var pr := Vector2(r.x * 0.78, r.y * 0.78 * maxf(squash, 0.15))
		_ellipse(p, pr + Vector2(3, 3), PANCAKE_DARK)
		_ellipse(p, pr, PANCAKE)


# Tabakta pankek yığını: at (u biriminde) tabağın ortası, s ölçek; balda bal üstte ve yanlardan damlar
func _draw_stack(u: float, at: Vector2, s: float, count: int) -> void:
	var c := at * u
	_ellipse(c + Vector2(0.0, 0.05 * u * s), Vector2(0.9, 0.2) * u * s + Vector2(4, 4), OUT)
	_ellipse(c + Vector2(0.0, 0.05 * u * s), Vector2(0.9, 0.2) * u * s, STAND)
	_ellipse(c, Vector2(0.62, 0.12) * u * s, STAND_DARK.lerp(STAND, 0.5))
	var rx := 0.7 * u * s
	var ry := 0.17 * u * s
	var h := 0.13 * u * s
	for k in count:
		var y := c.y - k * h - 0.04 * u * s
		_ellipse(Vector2(c.x, y), Vector2(rx, ry) + Vector2(3, 3), OUT)
		_ellipse(Vector2(c.x, y), Vector2(rx, ry), PANCAKE_DARK)
		_ellipse(Vector2(c.x, y - h * 0.45), Vector2(rx, ry) + Vector2(3, 3), OUT)
		_ellipse(Vector2(c.x, y - h * 0.45), Vector2(rx, ry), PANCAKE)
	if count > 0 and icing > 0.01 and stage == Stage.STACK:
		var top := c.y - (count - 1) * h - 0.04 * u * s - h * 0.45
		_ellipse(Vector2(c.x, top), Vector2(rx, ry) * (0.4 + 0.5 * icing), Color(HONEY, 0.9))
		for k in 5:
			var x := c.x + (k - 2) * rx * 0.38
			var length := (0.1 + 0.25 * fmod(k * 0.37 + _phases[0], 1.0)) * u * s * count * 0.5 * icing
			draw_line(Vector2(x, top + ry * 0.6), Vector2(x, top + ry * 0.6 + length), Color(HONEY, 0.95), 0.07 * u * s)
			Cizim.daire(self, Vector2(x, top + ry * 0.6 + length), 0.045 * u * s, HONEY)
		_ellipse(Vector2(c.x - rx * 0.25, top - ry * 0.25), Vector2(rx * 0.2, ry * 0.25), Color(1, 1, 1, 0.6 * icing))


# Süsler ve serpme şekerler (her ürünün üstünde)
func _draw_toppings(u: float) -> void:
	var scale_by: float = DECO_SCALE.get(product, 1.0)
	for s: Dictionary in sprinkles:
		# Kenar çizgisi şekerin boyuyla küçülür: küçük çizilen üründe (vitrin) şeker kenar rengine boğulmaz
		var p: Vector2 = s["pos"] * u
		var w := u * 0.13 * scale_by
		var h := u * 0.05 * scale_by
		draw_colored_polygon(_capsule(p, s["rot"], w + h * 0.3, h * 1.3), Color(OUT, 0.6))
		draw_colored_polygon(_capsule(p, s["rot"], w, h), s["color"])
	for d: Dictionary in decorations:
		var tex := _texture(d["id"])
		var w: float = u * 2.0 * float(Settings.TOOLS[d["id"]]["width"]) * float(d["scale"]) * scale_by
		var h := w * tex.get_height() / tex.get_width()
		draw_set_transform(d["pos"] * u, d["rot"])
		draw_texture_rect(tex, Rect2(-w / 2.0, -h / 2.0, w, h), false)
	draw_set_transform(Vector2.ZERO)


# --- Yardımcılar ---

func _scaled(points: PackedVector2Array, s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in points:
		out.append(p * s)
	return out


func _moved(points: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in points:
		out.append(p + by)
	return out


func _outline(points: PackedVector2Array, width: float, color: Color = OUT) -> void:
	var closed := points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, color, width, true)


func _ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for k in 36:
		var ang := TAU * k / 36.0
		points.append(center + Vector2(cos(ang) * radius.x, sin(ang) * radius.y))
	draw_colored_polygon(points, color)


# Uçları yuvarlak çubuk (serpme şeker): ortası center, açısı angle, boyu length, kalınlığı thickness
func _capsule(center: Vector2, angle: float, length: float, thickness: float) -> PackedVector2Array:
	var r := thickness / 2.0
	var along := Vector2.from_angle(angle) * maxf(length / 2.0 - r, 0.0)
	var points := PackedVector2Array()
	for k in 7:
		points.append(center + along + Vector2.from_angle(angle - PI / 2.0 + PI * k / 6.0) * r)
	for k in 7:
		points.append(center - along + Vector2.from_angle(angle + PI / 2.0 + PI * k / 6.0) * r)
	return points


func _ellipse_outline(center: Vector2, radius: Vector2, width: float, color: Color = OUT) -> void:
	var points := PackedVector2Array()
	for k in 37:
		var ang := TAU * k / 36.0
		points.append(center + Vector2(cos(ang) * radius.x, sin(ang) * radius.y))
	draw_polyline(points, color, width, true)


func _rounded(rect: Rect2, color: Color, radius: int, border: Color, border_width: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	draw_style_box(box, rect)
