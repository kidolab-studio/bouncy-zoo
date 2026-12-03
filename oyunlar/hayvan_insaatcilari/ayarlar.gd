extends RefCounted
# Hayvan İnşaatçıları ayarları (tek yer). Oyunun kendisi ve testler bunu preload eder.

## Adımın etki türü: DIG kepçeyi toprağın üstünde gezdir (çukur derinleşir), POUR beton mikserini çukurun üstünde tut
## (beton dolar), SMOOTH mala / silindiri ileri geri sür, PLACE parçayı yerine bırak (tuğla sırası, pencere, kapı),
## CRANE vinçteki parçayı yerine indir (çatı), HAMMER çiviye dokun, PAINT ruloyu yüzeyde gezdir (çatı boyanır), PLANT
## fidanı çukura bırak, DECORATE süsü istediği yere bırak (serbest). İskelette DIG, POUR, PLACE, CRANE ve PAINT var.
enum Kind { DIG, POUR, SMOOTH, PLACE, CRANE, HAMMER, PAINT, PLANT, DECORATE }

## Hayvanlar (hayvan verisi hayvanlar/<ad>.tres)
const ANIMALS: Array[String] = ["kedi", "kopek", "tavsan", "inek", "maymun", "fare", "ayi", "sincap", "panda", "kus"]
## Kapı boyu hayvanın boyuna uyar (yapi.gd DOORS)
const DOOR_SIZES := {"fare": "kucuk", "kus": "kucuk", "sincap": "kucuk", "tavsan": "orta", "kedi": "orta",
	"kopek": "orta", "maymun": "orta", "panda": "buyuk", "ayi": "buyuk", "inek": "buyuk"}

## Tuğla renkleri: açık, ana, koyu (gorseller/svg_uret.py BRICKS ile aynı; görseller tugla_<renk>.svg)
const BRICKS := {
	"kirmizi": [Color("ffb4a2"), Color("e8674f"), Color("b84432")],
	"sari": [Color("fff1b0"), Color("ffcc4d"), Color("d9a21e")],
	"mavi": [Color("cfeaff"), Color("6fb8f0"), Color("3f86c4")],
	"yesil": [Color("d8f5c8"), Color("7fd06a"), Color("4e9e3e")],
}
const BRICK_ORDER: Array[String] = ["kirmizi", "sari", "mavi", "yesil"]
## Çatı boyaları: açık, ana, koyu (gorseller/svg_uret.py PAINTS ile aynı; görseller rulo_<renk>.svg)
const PAINTS := {
	"kirmizi": [Color("ffb0b0"), Color("f05a5a"), Color("c23a3a")],
	"mavi": [Color("c8e4ff"), Color("4f9df0"), Color("2f6fc0")],
	"yesil": [Color("d2f4c2"), Color("5cc24a"), Color("3a9030")],
	"mor": [Color("e6d8ff"), Color("a274f0"), Color("7650c4")],
	"turuncu": [Color("ffdcb4"), Color("ff9a3d"), Color("d9741e")],
}
const PAINT_ORDER: Array[String] = ["kirmizi", "mavi", "yesil", "mor", "turuncu"]
## Pencere şekilleri (görseller pencere_<şekil>.svg), çatı şekilleri (cati_<şekil>.svg), kapı boyları (kapi_<boy>.svg)
const WINDOWS: Array[String] = ["kare", "daire", "kemer"]
const ROOFS: Array[String] = ["ucgen", "kubbe", "duz"]
const DOORS: Array[String] = ["kucuk", "orta", "buyuk"]

## Aletler. kind: etki türü; tip: görselin uç noktası (genişlik / yüksekliğe oran; gorseller/svg_uret.py çalıştırınca
## yazdırır); width: parmaktaki aletin genişliği (yapı boyuna oran); loop: hareket ettikçe çalan döngü sesi (sesler.gd
## LOOPS); time: POUR aletinin çukurun üstünde durması gereken süre (sn); icon: raftaki simgenin büyütmesi. Seçim
## aletleri adlarından tool_info() ile gelir: tuğla sıraları (tugla_<renk>), pencereler (pencere_<şekil>), kapılar
## (kapi_<boy>), çatılar (cati_<şekil>), rulolar (rulo_<renk>).
const TOOLS := {
	"kepce": {"kind": Kind.DIG, "tip": Vector2(0.1914, 0.8086), "width": 0.5, "loop": "kazi", "icon": 1.2},
	"mikser": {"kind": Kind.POUR, "tip": Vector2(0.06, 0.86), "width": 0.62, "time": 2.0},
}
## Tuğla sırası duvarın genişliğinde (yapi.gd WALL_HALF); uç ortada
const BRICK_TOOL := {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.5), "width": 0.75}
const WINDOW_TOOL := {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.5), "width": 0.2}
## Kapı görsellerinin tuvali en büyük kapının boyunda (küçük kapı tuvalin altında küçük durur); uç altta ortada
const DOOR_TOOL := {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.97), "width": 0.3, "icon": 1.1}
## Çatı çatının genişliğinde (yapi.gd ROOF_HALF); uç çatının alt kenarının ortası
const ROOF_TOOL := {"kind": Kind.CRANE, "tip": Vector2(0.5, 0.94), "width": 0.98}
const PAINT_TOOL := {"kind": Kind.PAINT, "tip": Vector2(0.3264, 0.6736), "width": 0.42, "loop": "rulo", "icon": 1.25}

## Yapılar. Her adım: kind (etki türü) ve tool (o adımın tek aleti) ya da part + prefix + choice (raftaki alet: prefix +
## siparişteki değer; tuğlada sıradaki sıranın rengi). part: yapının hangi parçası (yapi.gd).
const BUILDINGS := {
	"tugla": {"steps": [
		{"kind": Kind.DIG, "tool": "kepce"},
		{"kind": Kind.POUR, "tool": "mikser"},
		{"kind": Kind.PLACE, "part": "wall", "prefix": "tugla_", "choice": "pattern"},
		{"kind": Kind.PLACE, "part": "windows", "prefix": "pencere_", "choice": "window"},
		{"kind": Kind.PLACE, "part": "door", "prefix": "kapi_", "choice": "door"},
		{"kind": Kind.CRANE, "part": "roof", "prefix": "cati_", "choice": "roof"},
		{"kind": Kind.PAINT, "part": "paint", "prefix": "rulo_", "choice": "color"},
	]},
}
## Tuğla evde oturan hayvanlar (öteki yapı tipleri sonraki adımlarda)
const BUILDING_ANIMALS := {"tugla": ["kedi", "kopek", "tavsan", "panda", "fare"]}
## Seçimlerin değerleri (siparişte; raftaki alet: adımın prefix'i + değer)
const CHOICES := {"pattern": BRICK_ORDER, "window": WINDOWS, "door": DOORS, "roof": ROOFS, "color": PAINT_ORDER}
## Seçim adımında raftaki seçenek sayısı (iskelette yalnızca doğrusu; günler gelince günün tanımından)
const CHOICE_COUNT := 1
## Duvardaki tuğla sırası ve pencere sayısı (iskelette sabit)
const WALL_ROWS := 4
const WINDOW_COUNT := 2

## DIG: çukur için kepçenin toprağın üstünde alması gereken yol (yapı boyunun katı)
const DIG_PATH := 3.0
## PAINT: çatının boyanması için rulonun çatının üstünde alması gereken yol (yapı boyunun katı)
const PAINT_PATH := 3.0
## PLACE / CRANE: parça yerinin üstünde bu kadar durursa parmak kalkmadan da yerine oturur (sn)
const PLACE_HOLD := 0.45
## Bir harekette en fazla bu kadar yol sayılır (parmak sıçrarsa adım birden bitmesin)
const MAX_STEP := 90.0

## Hiç dokunulmazsa sırası gelen alet kıpırdar / balon parlar (sn)
const HINT_DELAY := 6.0
## Ev bitince hayvan içine girer, kutlama (sonra yeni ev)
const CELEBRATION_TIME := 3.0


## Yerleşim (oyun ve testler aynı hesabı kullanır). screen: görünen alan, area: tasarım alanı (ortadaki 1280x720),
## right_pad: sağ kenar payı (güvenli alan), back: geri düğmesinin yeri. Zemin ekranın altında boydan boya; hayvan
## solda; yapı ortada; vinç kulesi yapının sağında, kolu yapının üstünden geçer; raf sağ kenarda.
static func layout(screen: Vector2, area: Rect2, right_pad: float, back: Rect2) -> Dictionary:
	var top := back.end.y
	var ground_y := area.end.y - clampf(area.size.y * 0.21, 130.0, 170.0)
	var animal := clampf(area.size.y * 0.42, 260.0, 340.0)
	var r := clampf(area.size.y * 0.09, 56.0, 70.0)
	var tray_top := top + 20.0
	var tray_x := screen.x - right_pad - r - 14.0
	var tray_left := tray_x - r - 26.0
	# Yapı: çatının tepesi geri düğmesinin altında kalsın (yapı yüksekliği 2.0 x u)
	var building := clampf((ground_y - top - 90.0), 300.0, 380.0)
	var u := building / 2.0
	var animal_x := area.position.x + 50.0 + animal * 0.42
	# Yapı ortadan biraz solda; dar ekranda raf yaklaşırsa sola kayar (vinç kulesi aralarına sığsın)
	var center_x := minf(area.get_center().x - 50.0, tray_left - u * 1.55 - 70.0)
	center_x = maxf(center_x, animal_x + animal * 0.45 + u * 1.0)
	return {
		"building": building,
		"ground_y": ground_y,
		"building_at": Vector2(center_x, ground_y),
		"animal": animal,
		"animal_at": Vector2(animal_x, ground_y + animal * 0.04),
		"crane_x": center_x + u * 1.3,
		"jib_y": top + 26.0,
		"tray_center": Vector2(tray_x, (tray_top + area.end.y) / 2.0), "tray_radius": r,
		"tray_height": area.end.y - tray_top - 20.0,
	}


static func animal(id: String) -> BuilderAnimalData:
	return load("res://oyunlar/hayvan_insaatcilari/hayvanlar/%s.tres" % id) as BuilderAnimalData


static func texture(id: String) -> Texture2D:
	return load("res://oyunlar/hayvan_insaatcilari/gorseller/%s.svg" % id) as Texture2D


## Aletin bilgisi (seçim aletlerinin adlarından da)
static func tool_info(id: String) -> Dictionary:
	if id.begins_with("tugla_"):
		return BRICK_TOOL
	if id.begins_with("pencere_"):
		return WINDOW_TOOL
	if id.begins_with("kapi_"):
		return DOOR_TOOL
	if id.begins_with("cati_"):
		return ROOF_TOOL
	if id.begins_with("rulo_"):
		return PAINT_TOOL
	return TOOLS[id]


## Tablodaki hataları bulur (oyun açılırken ve testlerde çalışır)
static func problems() -> PackedStringArray:
	var out := PackedStringArray()
	for id in ANIMALS:
		if not ResourceLoader.exists("res://oyunlar/hayvan_insaatcilari/hayvanlar/%s.tres" % id):
			out.append("hayvan verisi yok: %s" % id)
		if not DOOR_SIZES.get(id, "") in DOORS:
			out.append("kapı boyu yok: %s" % id)
	var images: Array[String] = []
	images.append_array(TOOLS.keys())
	for choice: String in CHOICES:
		var prefix := ""
		for b: Dictionary in BUILDINGS.values():
			for s: Dictionary in b["steps"]:
				if s.get("choice", "") == choice:
					prefix = s["prefix"]
		for value: String in CHOICES[choice]:
			images.append(prefix + value)
	for id in images:
		if not ResourceLoader.exists("res://oyunlar/hayvan_insaatcilari/gorseller/%s.svg" % id):
			out.append("görsel yok: %s" % id)
	for color in BRICK_ORDER:
		if not BRICKS.has(color):
			out.append("tuğla rengi BRICKS'te yok: %s" % color)
	for color in PAINT_ORDER:
		if not PAINTS.has(color):
			out.append("boya PAINTS'te yok: %s" % color)
	for id: String in TOOLS:
		if TOOLS[id]["kind"] == Kind.POUR and not TOOLS[id].has("time"):
			out.append("%s: dökme süresi (time) yok" % id)
	for name: String in BUILDINGS:
		if not BUILDING_ANIMALS.has(name):
			out.append("%s: hayvanları yok" % name)
		for a: String in BUILDING_ANIMALS.get(name, []):
			if not a in ANIMALS:
				out.append("%s: tanımsız hayvan: %s" % [name, a])
		for s: Dictionary in BUILDINGS[name]["steps"]:
			if s.has("tool") and not TOOLS.has(s["tool"]):
				out.append("%s: alet TOOLS'ta yok: %s" % [name, s["tool"]])
			if s.has("choice") and (not CHOICES.has(s["choice"]) or not s.has("prefix") or not s.has("part")):
				out.append("%s: bilinmeyen seçim ya da prefix / part yok: %s" % [name, s["choice"]])
			if not s.has("tool") and not s.has("choice"):
				out.append("%s: adımın aleti yok" % name)
	return out
