extends RefCounted
# Hayvan Pastanesi ayarları (tek yer). Oyunun kendisi ve testler bunu preload eder.

## Adımın etki türü: POUR kabı kasenin üstünde tut (dökülür), STIR kaşıkla kasede daire çiz, ROLL oklavayı hamurda
## gezdir, STAMP kalıbı hamura bas (seçim: şekil), OVEN ürünü fırına sürükle, SPREAD sırı ürünün üstünde gezdir
## (seçim: renk), PIPE krema torbasını her cupcake'in üstünde gezdir (seçim: renk), PLACE yuvaya bırak (pasta katı:
## seçim adet; mum: siparişteki kadar; tart meyvesi: desenin sıradaki meyvesi), DIP sır kasesini halka tatlıya götür
## (tatlı kaseye batar; seçim: renk), SPRINKLE serpme kabını ürünün üstünde salla (adımda SPRINKLE_GOAL şeker), FLIP
## pankek: kepçeyle tavaya dök, pişince spatulayı altına sokup yukarı kaldır (siparişteki kadar pankek), DECORATE süsü
## ürünün üstüne bırak (serbest).
enum Kind { POUR, STIR, ROLL, STAMP, OVEN, SPREAD, PIPE, PLACE, DIP, SPRINKLE, FLIP, DECORATE }

## Müşteriler bu hayvanlar arasından seçilir; hayvan verisi hayvanlar/<ad>.tres
const ANIMALS: Array[String] = ["kedi", "kopek", "tavsan", "inek", "maymun", "fare", "ayi", "sincap", "panda", "kus"]

## Kurabiye kalıplarının şekilleri (urun.gd shape_points; görseller gorseller/kalip_<şekil>.svg)
const SHAPES: Array[String] = ["daire", "kalp", "yildiz", "kare", "cicek", "ayi"]
## Sır renkleri: açık, ana, koyu (gorseller/svg_uret.py COLORS ile aynı; spatula görselleri sir_<renk>.svg)
const COLORS := {
	"pembe": [Color("ffd3e6"), Color("ff8fc0"), Color("e2659f")],
	"sari": [Color("fff3b8"), Color("ffd84d"), Color("e8b526")],
	"mavi": [Color("d6eeff"), Color("7cc8ff"), Color("4c9fe0")],
	"yesil": [Color("ddf7d2"), Color("8ee07a"), Color("5cb84c")],
	"mor": [Color("e9dcff"), Color("b98cff"), Color("8a60e0")],
	"cikolata": [Color("c99a78"), Color("8b5a3c"), Color("653d26")],
}
const COLOR_ORDER: Array[String] = ["pembe", "sari", "mavi", "yesil", "mor", "cikolata"]
## Serbest süslemede raftaki süsler (serpme kabı + ürünün üstüne konan şekerler)
const DECORATIONS: Array[String] = ["serpme", "seker_yildiz", "seker_kalp", "cikolata", "cilek"]

## Aletler. kind: etki türü; tip: görselin uç noktası (genişlik / yüksekliğe oran; gorseller/svg_uret.py
## çalıştırınca yazdırır); width: parmaktaki aletin genişliği (ürün boyuna oran); loop: hareket ettikçe çalan döngü
## sesi (sesler.gd LOOPS); time: POUR aletinin kasenin üstünde durması gereken süre (sn); icon: raftaki simgenin
## büyütmesi (çapraz duran ince aletler rafta küçük görünmesin). Seçim aletleri adlarından tool_info() ile gelir:
## kalıplar (kalip_<şekil>), sır spatulaları (sir_<renk>), krema torbaları (krema_<renk>), pasta katları (kat_<adet>),
## sır kaseleri (sir_kase_<renk>), tart meyveleri (meyve_<meyve>).
const TOOLS := {
	"un": {"kind": Kind.POUR, "tip": Vector2(0.16, 0.3778), "width": 0.62, "time": 1.6},
	"kasik": {"kind": Kind.STIR, "tip": Vector2(0.3264, 0.6736), "width": 0.62, "loop": "karistir", "icon": 1.25},
	"oklava": {"kind": Kind.ROLL, "tip": Vector2(0.5, 0.5), "width": 0.95, "loop": "oklava"},
	"serpme": {"kind": Kind.SPRINKLE, "tip": Vector2(0.5, 0.92), "width": 0.34, "loop": "serp"},
	"seker_yildiz": {"kind": Kind.DECORATE, "tip": Vector2(0.5, 0.5), "width": 0.24},
	"seker_kalp": {"kind": Kind.DECORATE, "tip": Vector2(0.5, 0.5), "width": 0.24},
	"cikolata": {"kind": Kind.DECORATE, "tip": Vector2(0.5, 0.5), "width": 0.2},
	"cilek": {"kind": Kind.DECORATE, "tip": Vector2(0.5, 0.5), "width": 0.26},
	"kepce": {"kind": Kind.POUR, "tip": Vector2(0.2429, 0.7571), "width": 0.6, "time": 0.8, "icon": 1.25},
	"mum": {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.9318), "width": 0.13},
	"kalip_halka": {"kind": Kind.STAMP, "tip": Vector2(0.5, 0.5), "width": 0.82},
	"surahi": {"kind": Kind.POUR, "tip": Vector2(0.14, 0.2842), "width": 0.62, "time": 1.4},
	"recel": {"kind": Kind.SPREAD, "tip": Vector2(0.23, 0.77), "width": 0.6, "loop": "sir", "icon": 1.25},
	"spatula": {"kind": Kind.FLIP, "tip": Vector2(0.2429, 0.7571), "width": 0.62, "icon": 1.25},
	"bal": {"kind": Kind.POUR, "tip": Vector2(0.2557, 0.7443), "width": 0.6, "time": 1.4, "icon": 1.25},
}
const STAMP_TOOL := {"kind": Kind.STAMP, "tip": Vector2(0.5, 0.5), "width": 0.82}
const SPREAD_TOOL := {"kind": Kind.SPREAD, "tip": Vector2(0.275, 0.725), "width": 0.6, "loop": "sir", "icon": 1.3}
const PIPE_TOOL := {"kind": Kind.PIPE, "tip": Vector2(0.1979, 0.8021), "width": 0.62, "loop": "sir", "icon": 1.3}
const LAYER_TOOL := {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.5), "width": 0.8}
const DIP_TOOL := {"kind": Kind.DIP, "tip": Vector2(0.5, 0.45), "width": 0.7, "icon": 1.15}
const FRUIT_TOOL := {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.5), "width": 0.26}

## Seçimlerin değerleri (siparişte "shape", "color", "layers"; raftaki alet: adımın prefix'i + değer)
const CHOICES := {"shape": SHAPES, "color": COLOR_ORDER, "layers": [1, 2, 3]}
## Pastadaki mum sayısı (siparişte "candles"; balonda mumlar görünür, pastada o kadar yuva açılır)
const CANDLES := Vector2i(1, 5)
## Pankek yığını (siparişte "stack"; balonda o kadar pankek, hepsi pişince adım biter)
const STACK := Vector2i(2, 4)
## Tart meyveleri (görseller meyve_<ad>.svg) ve desenler: tartın ortasındaki sıranın TART_SLOTS yuvasına desen tekrar
## eder; ilk birimi hazır gelir, çocuk sıradakileri koyar (soldan sağa). "AB" kolay günlerde, diğerleri de "mixed"
## günlerde.
const FRUITS: Array[String] = ["cilek", "muz", "yaban", "kivi"]
const PATTERNS := {"AB": [0, 1], "ABC": [0, 1, 2], "AAB": [0, 0, 1], "ABB": [0, 1, 1]}
const TART_SLOTS := 6

## Ürünler. start: ürünün ilk hali (urun.gd begin: "bowl" boş kase, "batter" malzemeli kase, "stand" boş pasta
## tabağı, "dough" hamur topu, "cups" boş cupcake kalıpları, "shell" boş tart kabuğu, "sheet" açılmış hamur); easy: kolay günde ilk "skip" adım atlanır, ürün "start"
## haliyle başlar (kurabiye hamuru hazır, cupcake hamuru karışık gelir); steps: adımlar sırayla. Her adım: kind (etki türü), tool (o adımın tek aleti) ya da choice (rafta
## seçenekler, doğrusu siparişte; prefix + değer aletin adı). Son adım her zaman DECORATE (serbest süs).
const PRODUCTS := {
	"kurabiye": {"start": "bowl", "easy": {"start": "dough", "skip": 2}, "steps": [
		{"kind": Kind.POUR, "tool": "un"},
		{"kind": Kind.STIR, "tool": "kasik"},
		{"kind": Kind.ROLL, "tool": "oklava"},
		{"kind": Kind.STAMP, "choice": "shape", "prefix": "kalip_"},
		{"kind": Kind.OVEN},
		{"kind": Kind.SPREAD, "choice": "color", "prefix": "sir_"},
		{"kind": Kind.DECORATE},
	]},
	"cupcake": {"start": "batter", "easy": {"start": "cups", "skip": 1}, "steps": [
		{"kind": Kind.STIR, "tool": "kasik"},
		{"kind": Kind.POUR, "tool": "kepce"},
		{"kind": Kind.OVEN},
		{"kind": Kind.PIPE, "choice": "color", "prefix": "krema_"},
		{"kind": Kind.DECORATE},
	]},
	"pasta": {"start": "stand", "steps": [
		{"kind": Kind.PLACE, "choice": "layers", "prefix": "kat_"},
		{"kind": Kind.SPREAD, "choice": "color", "prefix": "sir_"},
		{"kind": Kind.PLACE, "tool": "mum"},
		{"kind": Kind.DECORATE},
	]},
	"tart": {"start": "shell", "steps": [
		{"kind": Kind.POUR, "tool": "surahi"},
		{"kind": Kind.PLACE, "pattern": true, "prefix": "meyve_"},
		{"kind": Kind.SPREAD, "tool": "recel"},
		{"kind": Kind.DECORATE},
	]},
	"halka": {"start": "sheet", "steps": [
		{"kind": Kind.STAMP, "tool": "kalip_halka"},
		{"kind": Kind.OVEN},
		{"kind": Kind.DIP, "choice": "color", "prefix": "sir_kase_"},
		{"kind": Kind.SPRINKLE, "tool": "serpme"},
		{"kind": Kind.DECORATE},
	]},
	"pankek": {"start": "batter", "steps": [
		{"kind": Kind.STIR, "tool": "kasik"},
		{"kind": Kind.FLIP, "tools": ["kepce", "spatula"]},
		{"kind": Kind.POUR, "tool": "bal"},
		{"kind": Kind.DECORATE},
	]},
}
const PRODUCT_ORDER: Array[String] = ["kurabiye", "cupcake", "pasta", "tart", "halka", "pankek"]
## Cupcake sayısı (kalıpta yan yana)
const CUPS := 3

## Günler (bölümler): her gün DAY_CUSTOMERS müşteri sırayla gelir. products: müşterilerin ürünleri; choices: seçim
## adımında raftaki seçenek sayısı (doğrusu + çeldiriciler; seçimin değer sayısını geçmez); candles: pastadaki en çok
## mum; stack: en çok pankek; pattern: tart deseni ("AB" yalnızca AB, "mixed" bütün desenler); easy: ilk adımlar hazır
## gelir (PRODUCTS "easy"). Yeni ürün ilk geldiği gün bilinen ürünlerle gelir; seçenekler, mumlar, pankekler ve
## desenler yavaş yavaş zorlaşır.
const DAY_CUSTOMERS := 3
const DAYS: Array[Dictionary] = [
	{"products": ["kurabiye", "kurabiye", "kurabiye"], "choices": 2, "candles": 2, "stack": 2, "pattern": "AB", "easy": true},
	{"products": ["kurabiye", "cupcake", "kurabiye"], "choices": 2, "candles": 2, "stack": 2, "pattern": "AB", "easy": true},
	{"products": ["cupcake", "pasta", "kurabiye"], "choices": 2, "candles": 2, "stack": 2, "pattern": "AB"},
	{"products": ["pankek", "kurabiye", "cupcake"], "choices": 2, "candles": 2, "stack": 2, "pattern": "AB"},
	{"products": ["tart", "pasta", "pankek"], "choices": 2, "candles": 3, "stack": 2, "pattern": "AB"},
	{"products": ["halka", "cupcake", "tart"], "choices": 3, "candles": 3, "stack": 3, "pattern": "AB"},
	{"products": ["pankek", "halka", "kurabiye"], "choices": 3, "candles": 3, "stack": 3, "pattern": "AB"},
	{"products": ["tart", "pasta", "halka"], "choices": 3, "candles": 4, "stack": 3, "pattern": "mixed"},
	{"products": ["cupcake", "pankek", "tart"], "choices": 3, "candles": 4, "stack": 3, "pattern": "mixed"},
	{"products": ["halka", "kurabiye", "pasta"], "choices": 4, "candles": 5, "stack": 4, "pattern": "mixed"},
	{"products": ["pankek", "tart", "cupcake"], "choices": 4, "candles": 5, "stack": 4, "pattern": "mixed"},
	{"products": ["pasta", "halka", "tart"], "choices": 4, "candles": 5, "stack": 4, "pattern": "mixed"},
]
## Sonsuz pastane (oyun bitince): her gün rastgele ürünler (art arda aynısı gelmez), seçenekler 3-4, en çok mum ve
## pankek, bütün desenler
const ENDLESS_CHOICES := Vector2i(3, 4)
const ENDLESS_CANDLES := 5

## POUR: alet ucunun kasenin ağzına bu kadar yakın olması yeterli (ürün boyuna oran; cömert)
const POUR_REACH := 0.42
## STIR: hamurun karışması için kaşığın kasenin ortası çevresinde dönmesi gereken toplam tur
const STIR_TURNS := 3.0
## ROLL: hamurun açılması için oklavanın hamurun üstünde alması gereken yol (ürün boyunun katı)
const ROLL_PATH := 4.0
## SPREAD: sırın ürünü kaplaması için spatulanın ürünün üstünde alması gereken yol (ürün boyunun katı)
const SPREAD_PATH := 3.0
## PIPE: bir cupcake'in kreması için torbanın onun üstünde alması gereken yol (ürün boyunun katı)
const PIPE_PATH := 1.2
## SPRINKLE adımı (halka tatlı): bu kadar şeker düşünce adım biter
const SPRINKLE_GOAL := 14
## FLIP: tavadaki pankek bu kadar sürede pişer (sn); spatula pankeğin altından bu kadar yukarı kalkınca çevrilir
## (ürün boyuna oran)
const COOK_TIME := 1.2
const FLIP_LIFT := 0.3
## STAMP / PLACE / DECORATE: alet ürünün üstünde bu kadar durursa parmak kalkmadan da yerine oturur (sn)
const PLACE_HOLD := 0.45
## OVEN: fırında pişme süresi (sn)
const BAKE_TIME := 2.2
## SPRINKLE: serpme kabı bu kadar yol alınca bir şeker düşer (ürün boyuna oran)
const SPRINKLE_STEP := 0.08
const MAX_SPRINKLES := 70
## Serbest süslemede ürüne en fazla bu kadar süs konur (şekerler; serpme ayrı sayılır)
const MAX_DECORATIONS := 12
## Bir harekette en fazla bu kadar yol sayılır (parmak sıçrarsa adım birden bitmesin)
const MAX_STEP := 90.0

## Hiç dokunulmazsa sırası gelen alet kıpırdar / balon parlar (sn)
const HINT_DELAY := 6.0
## Müşteri ürünü yiyip sevinir (sonra gider)
const CELEBRATION_TIME := 2.4
## Vitrinde duran son ürün sayısı (2 raf x 2; vitrin.gd COLUMNS / ROWS)
const VITRIN_SLOTS := 4
## Albüm sayfasında ve çıkartmada ürünün resmi (urun.gd show_finished)
const ICONS := {
	"kurabiye": {"shape": "kalp", "color": "pembe"},
	"cupcake": {"color": "pembe"},
	"pasta": {"color": "mavi", "layers": 2, "candles": 3},
	"tart": {"pattern": ["cilek", "muz", "cilek", "muz", "cilek", "muz"]},
	"halka": {"color": "pembe"},
	"pankek": {"stack": 3},
}
## Gün sonu kutlaması (sonra yeni günün ilk müşterisi gelir)
const DAY_END_TIME := 2.6
## Son günden sonraki büyük kutlama
const FINALE_TIME := 5.0


## Yerleşim (oyun ve tablo testi aynı hesabı kullanır). screen: görünen alan, area: tasarım alanı (ortadaki
## 1280x720), right_pad: sağ kenar payı (güvenli alan), back: geri düğmesinin yeri. Tezgah ekranın altında boydan
## boya; müşteri solda tezgahın arkasında; ürün tezgahın ortasında; fırın ürünün sağında duvarda; vitrin fırının
## solunda duvarda; raf sağ kenarda; albüm düğmesi sağ üstte, gün yıldızları geri düğmesiyle onun arasında.
static func layout(screen: Vector2, area: Rect2, right_pad: float, back: Rect2) -> Dictionary:
	var top := back.end.y
	var product := clampf(area.size.y * 0.4, 220.0, 300.0)
	var counter_y := area.end.y - clampf(area.size.y * 0.27, 150.0, 200.0)
	var customer := clampf(area.size.y * 0.52, 280.0, 400.0)
	var r := clampf(product * 0.24, 56.0, 70.0)
	var tray_top := top + 20.0
	var tray_x := screen.x - right_pad - r - 14.0
	# Ürün, fırın ve zil ortadan biraz solda; dar ekranda (geniş güvenli alanla) raf yaklaşırsa birlikte sola kayar
	var tray_left := tray_x - r - 26.0
	var center_x := minf(area.get_center().x - 60.0, tray_left - product * 1.54)
	# Fırın raf tarafına yaslı; vitrin sipariş balonuyla fırının arasındaki duvarı doldurur (tentesi iki yana 14 px taşar)
	var oven_size := Vector2(product * 0.78, product * 0.7)
	var oven_right := minf(tray_left - 12.0, center_x + product * 1.66)
	# Sipariş balonunun sağ kenarı (balon müşterinin başının sağ üstünde, çapı müşterinin yarısı)
	var bubble_right := area.position.x + 66.0 + customer * 1.12
	var vitrin_left := bubble_right + 20.0
	var vitrin_right := oven_right - oven_size.x - 22.0
	var album_r := back.size.x * 0.56
	var album_at := Vector2(screen.x - right_pad - album_r - 6.0, back.get_center().y)
	var stars_left := back.end.x + 40.0
	var stars_width := minf(album_at.x - album_r - stars_left - 60.0, 560.0)
	var stars_x := clampf(screen.x / 2.0, stars_left + stars_width / 2.0, album_at.x - album_r - 30.0 - stars_width / 2.0)
	return {
		"product": product,
		"counter_y": counter_y,
		"product_at": Vector2(center_x, counter_y + product * 0.12),
		"customer": customer,
		"customer_at": Vector2(area.position.x + 60.0 + customer * 0.42, counter_y + customer * 0.06),
		"oven": Rect2(Vector2(oven_right - oven_size.x, counter_y - oven_size.y - product * 0.18), oven_size),
		"vitrin": Rect2(Vector2(vitrin_left, area.position.y + area.size.y * 0.19), Vector2(vitrin_right - vitrin_left, product * 0.92)),
		"bell": Vector2(center_x + product * 0.95, counter_y + product * 0.1),
		"bell_radius": clampf(product * 0.24, 60.0, 72.0),
		"tray_center": Vector2(tray_x, (tray_top + area.end.y) / 2.0), "tray_radius": r,
		"tray_height": area.end.y - tray_top - 20.0,
		"album_at": album_at, "album_radius": album_r,
		"stars_center": Vector2(stars_x, back.get_center().y), "stars_width": stars_width,
	}


## Gün tanımı; sonsuz pastanede rastgele
static func day_info(index: int, endless: bool) -> Dictionary:
	if not endless:
		return DAYS[clampi(index, 0, DAYS.size() - 1)]
	var products: Array[String] = []
	for k in DAY_CUSTOMERS:
		var choices := PRODUCT_ORDER.filter(func(p: String) -> bool: return products.is_empty() or p != products[-1])
		products.append(choices.pick_random())
	return {"products": products, "choices": randi_range(ENDLESS_CHOICES.x, ENDLESS_CHOICES.y), "candles": ENDLESS_CANDLES,
		"stack": STACK.y, "pattern": "mixed"}


## Seçim adımında raftaki seçenek sayısı (günün sayısı, seçimin değer sayısını geçmez)
static func choice_count(day: Dictionary, choice: String) -> int:
	return mini(int(day["choices"]), CHOICES[choice].size())


## Ürünün simgesi için sipariş (albüm, çıkartma)
static func icon_order(product: String) -> Dictionary:
	var order := {"animal": "", "product": product, "shape": "daire", "color": "pembe", "layers": 1, "candles": 1,
		"stack": 2, "pattern": ["cilek", "muz", "cilek", "muz", "cilek", "muz"], "prefill": 2, "easy": false}
	order.merge(ICONS.get(product, {}), true)
	return order


static func animal(id: String) -> BakeryAnimalData:
	return load("res://oyunlar/hayvan_pastanesi/hayvanlar/%s.tres" % id) as BakeryAnimalData


static func texture(id: String) -> Texture2D:
	return load("res://oyunlar/hayvan_pastanesi/gorseller/%s.svg" % id) as Texture2D


## Aletin bilgisi (kalıp ve spatula adlarından da)
static func tool_info(id: String) -> Dictionary:
	if id.begins_with("kalip_"):
		return STAMP_TOOL
	if id.begins_with("sir_") and not id.begins_with("sir_kase_"):
		return SPREAD_TOOL
	if id.begins_with("krema_"):
		return PIPE_TOOL
	if id.begins_with("kat_"):
		return LAYER_TOOL
	if id.begins_with("sir_kase_"):
		return DIP_TOOL
	if id.begins_with("meyve_"):
		return FRUIT_TOOL
	return TOOLS[id]


## Tablodaki hataları bulur (oyun açılırken ve testlerde çalışır)
static func problems() -> PackedStringArray:
	var out := PackedStringArray()
	for id in ANIMALS:
		if not ResourceLoader.exists("res://oyunlar/hayvan_pastanesi/hayvanlar/%s.tres" % id):
			out.append("hayvan verisi yok: %s" % id)
	var images: Array[String] = []
	images.append_array(TOOLS.keys())
	for shape in SHAPES:
		images.append("kalip_" + shape)
	for count: int in CHOICES["layers"]:
		images.append("kat_%d" % count)
	for color in COLOR_ORDER:
		images.append("sir_" + color)
		images.append("krema_" + color)
		images.append("sir_kase_" + color)
		if not COLORS.has(color):
			out.append("renk COLORS'ta yok: %s" % color)
	for fruit in FRUITS:
		images.append("meyve_" + fruit)
	for id in images:
		if not ResourceLoader.exists("res://oyunlar/hayvan_pastanesi/gorseller/%s.svg" % id):
			out.append("görsel yok: %s" % id)
	for id: String in TOOLS:
		if TOOLS[id]["kind"] == Kind.POUR and not TOOLS[id].has("time"):
			out.append("%s: dökme süresi (time) yok" % id)
	for id in DECORATIONS:
		if not TOOLS.has(id):
			out.append("süs TOOLS'ta yok: %s" % id)
	var seen := {}
	for i in DAYS.size():
		var day: Dictionary = DAYS[i]
		var products: Array = day["products"]
		if products.size() != DAY_CUSTOMERS:
			out.append("%d. gün: %d müşteri olmalı" % [i + 1, DAY_CUSTOMERS])
		for name: String in products:
			seen[name] = true
			if not PRODUCTS.has(name):
				out.append("%d. gün: tanımsız ürün: %s" % [i + 1, name])
			elif day.get("easy", false) and not PRODUCTS[name].has("easy"):
				out.append("%d. gün: %s kolay başlayamaz" % [i + 1, name])
		if int(day["choices"]) < 2:
			out.append("%d. gün: en az 2 seçenek olmalı" % (i + 1))
		if int(day["candles"]) < CANDLES.x or int(day["candles"]) > CANDLES.y:
			out.append("%d. gün: mum sayısı aralığın dışında" % (i + 1))
		if int(day.get("stack", 0)) < STACK.x or int(day.get("stack", 0)) > STACK.y:
			out.append("%d. gün: pankek sayısı aralığın dışında" % (i + 1))
		if not day.get("pattern", "") in ["AB", "mixed"]:
			out.append("%d. gün: bilinmeyen desen: %s" % [i + 1, day.get("pattern", "")])
	for name in PRODUCT_ORDER:
		if not seen.has(name):
			out.append("hiçbir günde yok: %s" % name)
		if not ICONS.has(name):
			out.append("simgesi (ICONS) yok: %s" % name)
	for key: String in PATTERNS:
		if PATTERNS[key].max() >= FRUITS.size() or TART_SLOTS % PATTERNS[key].size() != 0:
			out.append("desen tart yuvalarına uymuyor: %s" % key)
	for name in PRODUCT_ORDER:
		if not PRODUCTS.has(name):
			out.append("PRODUCT_ORDER: tanımsız ürün: %s" % name)
			continue
		var steps: Array = PRODUCTS[name]["steps"]
		if steps.is_empty() or steps[-1]["kind"] != Kind.DECORATE:
			out.append("%s: son adım DECORATE olmalı" % name)
		for s: Dictionary in steps:
			if s.has("tool") and not TOOLS.has(s["tool"]):
				out.append("%s: alet TOOLS'ta yok: %s" % [name, s["tool"]])
			if s.has("choice") and (not CHOICES.has(s["choice"]) or not s.has("prefix")):
				out.append("%s: bilinmeyen seçim ya da prefix yok: %s" % [name, s["choice"]])
			for id: String in s.get("tools", []):
				if not TOOLS.has(id):
					out.append("%s: alet TOOLS'ta yok: %s" % [name, id])
			if not s.has("tool") and not s.has("tools") and not s.has("choice") and not s.has("pattern") and not s["kind"] in [Kind.OVEN, Kind.DECORATE]:
				out.append("%s: adımın aleti yok" % name)
		if not PRODUCTS[name].get("start", "") in ["bowl", "batter", "stand", "shell", "sheet"]:
			out.append("%s: bilinmeyen başlangıç: %s" % [name, PRODUCTS[name].get("start", "")])
		var easy: Dictionary = PRODUCTS[name].get("easy", {})
		if not easy.is_empty() and (not easy.get("start", "") in ["dough", "cups"] or int(easy.get("skip", 0)) >= steps.size()):
			out.append("%s: kolay başlangıç hatalı" % name)
	return out
