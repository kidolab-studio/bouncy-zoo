extends RefCounted
# Hayvan İnşaatçıları ayarları (tek yer). Oyunun kendisi ve testler bunu preload eder.

## Adımın etki türü: DIG kepçeyi toprağın üstünde gezdir (çukur derinleşir), POUR beton mikserini çukurun üstünde tut
## (beton dolar), SMOOTH mala / silindiri ileri geri sür, PLACE parçayı yerine bırak (tuğla sırası, pencere, kapı,
## ahır paneli), CRANE vinçteki parçayı yerine indir (çatı, kütük yığını), HAMMER çekiçle çivilere vur (çekici çiviye
## indir ya da çiviye dokun; her çivi HAMMER_HITS vuruşta girer), PAINT ruloyu yüzeyde gezdir (çatı ya da ahırın
## duvarı, yolun çizgisi, çit ya da köprü korkuluğu boyanır), PLANT fidanı / çiçeği yerine bırak (PLACE gibi), DECORATE
## süsü istediği yere bırak (serbest; iç döşemeyle gelecek). SMOOTH yol silindirini yolun ya da çimenin üstünde gezdir.
enum Kind { DIG, POUR, SMOOTH, PLACE, CRANE, HAMMER, PAINT, PLANT, DECORATE }

## Hayvanlar (hayvan verisi hayvanlar/<ad>.tres)
const ANIMALS: Array[String] = ["kedi", "kopek", "tavsan", "inek", "maymun", "fare", "ayi", "sincap", "panda", "kus"]
## Kapı boyu hayvanın boyuna uyar (yapi.gd DOORS)
const DOOR_SIZES := {"fare": "kucuk", "kus": "kucuk", "sincap": "kucuk", "tavsan": "orta", "kedi": "orta",
	"kopek": "orta", "maymun": "orta", "panda": "buyuk", "ayi": "buyuk", "inek": "buyuk", "okul": "buyuk", "kule": "orta"}
## Kasaba yapılarının (okul, saat kulesi) şantiyesinde ve arsasında kunduz usta bekler
const LOT_OWNERS := {"okul": "kunduz", "kule": "kunduz"}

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
## (kapi_<boy>), çatılar (cati_<şekil>), rulolar (rulo_<renk>), kütük yığınları (kutuk_<adet>).
const TOOLS := {
	"kepce": {"kind": Kind.DIG, "tip": Vector2(0.1914, 0.8086), "width": 0.5, "loop": "kazi", "icon": 1.2},
	"mikser": {"kind": Kind.POUR, "tip": Vector2(0.06, 0.86), "width": 0.62, "time": 2.0},
	"cekic": {"kind": Kind.HAMMER, "tip": Vector2(0.2236, 0.7764), "width": 0.34, "icon": 1.25},
	"panel": {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.5), "width": 0.25},
	"silindir": {"kind": Kind.SMOOTH, "tip": Vector2(0.2231, 0.9765), "width": 0.62, "loop": "silindir"},
	"direk": {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.97), "width": 0.09, "icon": 1.3},
	"kopru_parca": {"kind": Kind.CRANE, "tip": Vector2(0.5, 0.5), "width": 0.4},
	"kova": {"kind": Kind.POUR, "tip": Vector2(0.1, 0.325), "width": 0.4, "time": 1.6},
	"lamba_direk": {"kind": Kind.PLACE, "tip": Vector2(0.3, 0.98), "width": 0.3, "icon": 1.2},
	"sayfa": {"kind": Kind.DECORATE, "tip": Vector2(0.5, 0.5), "width": 0.1, "icon": 0.85},
	"platform": {"kind": Kind.CRANE, "tip": Vector2(0.5, 0.5), "width": 0.85},
	"agac_duvar": {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.5), "width": 0.62},
	"basamak": {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.5), "width": 0.16, "icon": 1.4},
	"kus_direk": {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.98), "width": 0.06, "icon": 1.3},
	"kus_kutu": {"kind": Kind.CRANE, "tip": Vector2(0.5, 0.9767), "width": 0.5},
	"tas_kat": {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.5), "width": 0.75},
	"saat_kadran": {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.5), "width": 0.21},
	"zil": {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.97), "width": 0.18, "icon": 1.1},
}
## Tuğla sırası duvarın genişliğinde (yapi.gd WALL_HALF); uç ortada
const BRICK_TOOL := {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.5), "width": 0.75}
const WINDOW_TOOL := {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.5), "width": 0.2}
## Kapı görsellerinin tuvali en büyük kapının boyunda (küçük kapı tuvalin altında küçük durur); uç altta ortada
const DOOR_TOOL := {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.97), "width": 0.3, "icon": 1.1}
## Çatı çatının genişliğinde (yapi.gd ROOF_HALF); uç çatının alt kenarının ortası
const ROOF_TOOL := {"kind": Kind.CRANE, "tip": Vector2(0.5, 0.94), "width": 0.98}
const PAINT_TOOL := {"kind": Kind.PAINT, "tip": Vector2(0.3264, 0.6736), "width": 0.42, "loop": "rulo", "icon": 1.25}
## Kütük yığını kütüklerin genişliğinde (yapi.gd LOG_HALF); uç yığının altının ortası (temelin üstüne oturur)
const LOG_TOOL := {"kind": Kind.CRANE, "tip": Vector2(0.5, 0.97), "width": 0.82}
## Kasaba işlerinin seçim / serbest aletleri (is_yeri.gd ölçüleriyle): fidan_<ağaç>, ampul_<renk>, oyun_<eşya>,
## cesme_<havuz>, cicek_<renk>
const PREFIX_TOOLS := {
	"fidan_": {"kind": Kind.PLANT, "tip": Vector2(0.5, 0.95), "width": 0.2, "icon": 1.2},
	"ampul_": {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.5), "width": 0.15},
	"oyun_": {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.97), "width": 0.4},
	"cesme_": {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.97), "width": 0.7},
	"cicek_": {"kind": Kind.PLANT, "tip": Vector2(0.5, 0.97), "width": 0.175, "icon": 1.2},
	"delik_": {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.5), "width": 0.15},
}

## Yapılar. Her adım: kind (etki türü) ve tool (o adımın tek aleti) ya da part + prefix + choice (raftaki alet: prefix +
## siparişteki değer; tuğlada sıradaki sıranın rengi). part: yapının hangi parçası (yapi.gd: wall, windows, door, roof,
## logs, panels, nails, paint çatı boyası, wall_paint ahır duvarı boyası). dug: çukur kazılmış başlar (ilk adım temel).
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
	"kutuk": {"steps": [
		{"kind": Kind.DIG, "tool": "kepce"},
		{"kind": Kind.POUR, "tool": "mikser"},
		{"kind": Kind.CRANE, "part": "logs", "prefix": "kutuk_", "choice": "logs"},
		{"kind": Kind.HAMMER, "part": "nails", "tool": "cekic"},
		{"kind": Kind.PLACE, "part": "door", "prefix": "kapi_", "choice": "door"},
		{"kind": Kind.CRANE, "part": "roof", "prefix": "cati_", "choice": "roof"},
	]},
	"ahir": {"dug": true, "steps": [
		{"kind": Kind.POUR, "tool": "mikser"},
		{"kind": Kind.PLACE, "part": "panels", "tool": "panel"},
		{"kind": Kind.HAMMER, "part": "nails", "tool": "cekic"},
		{"kind": Kind.PLACE, "part": "door", "prefix": "kapi_", "choice": "door"},
		{"kind": Kind.PAINT, "part": "wall_paint", "prefix": "rulo_", "choice": "color"},
		{"kind": Kind.CRANE, "part": "roof", "prefix": "cati_", "choice": "roof"},
	]},
	"agac_ev": {"steps": [
		{"kind": Kind.CRANE, "part": "platform", "tool": "platform"},
		{"kind": Kind.HAMMER, "part": "nails", "tool": "cekic"},
		{"kind": Kind.PLACE, "part": "treewall", "tool": "agac_duvar"},
		{"kind": Kind.PLACE, "part": "door", "prefix": "kapi_", "choice": "door"},
		{"kind": Kind.CRANE, "part": "roof", "prefix": "cati_", "choice": "roof"},
		{"kind": Kind.PLACE, "part": "rungs", "tool": "basamak"},
	]},
	"kus_evi": {"steps": [
		{"kind": Kind.PLACE, "part": "pole", "tool": "kus_direk"},
		{"kind": Kind.CRANE, "part": "box", "tool": "kus_kutu"},
		{"kind": Kind.PLACE, "part": "hole", "prefix": "delik_", "choice": "hole"},
		{"kind": Kind.PAINT, "part": "box_paint", "prefix": "rulo_", "choice": "color"},
	]},
	"okul": {"steps": [
		{"kind": Kind.DIG, "tool": "kepce"},
		{"kind": Kind.POUR, "tool": "mikser"},
		{"kind": Kind.PLACE, "part": "wall", "prefix": "tugla_", "choice": "pattern"},
		{"kind": Kind.PLACE, "part": "windows", "prefix": "pencere_", "choice": "window"},
		{"kind": Kind.PLACE, "part": "door", "prefix": "kapi_", "choice": "door"},
		{"kind": Kind.CRANE, "part": "roof", "prefix": "cati_", "choice": "roof"},
		{"kind": Kind.PAINT, "part": "paint", "prefix": "rulo_", "choice": "color"},
		{"kind": Kind.PLACE, "part": "bell", "tool": "zil"},
	]},
	"kule": {"steps": [
		{"kind": Kind.DIG, "tool": "kepce"},
		{"kind": Kind.POUR, "tool": "mikser"},
		{"kind": Kind.PLACE, "part": "tiers", "tool": "tas_kat"},
		{"kind": Kind.PLACE, "part": "door", "prefix": "kapi_", "choice": "door"},
		{"kind": Kind.CRANE, "part": "roof", "prefix": "cati_", "choice": "roof"},
		{"kind": Kind.PLACE, "part": "clock", "tool": "saat_kadran"},
	]},
}
## Kasaba işleri (şantiyede kunduz usta bekler; is_yeri.gd çizer). ground: şantiyenin zemini ("cimen", "nehir"); adımlar
## yapılardaki gibi (part: is_yeri.gd parçası; free: rafta seçenekler, hangisi konsa olur, çocuk seçer)
const JOBS := {
	"yol": {"ground": "cimen", "steps": [
		{"kind": Kind.SMOOTH, "part": "road", "tool": "silindir"},
		{"kind": Kind.PAINT, "part": "line", "prefix": "rulo_", "choice": "color"},
	]},
	"cit": {"ground": "cimen", "steps": [
		{"kind": Kind.PLACE, "part": "posts", "tool": "direk"},
		{"kind": Kind.HAMMER, "part": "nails", "tool": "cekic"},
		{"kind": Kind.PAINT, "part": "fence", "prefix": "rulo_", "choice": "color"},
	]},
	"kopru": {"ground": "nehir", "steps": [
		{"kind": Kind.CRANE, "part": "deck", "tool": "kopru_parca"},
		{"kind": Kind.HAMMER, "part": "nails", "tool": "cekic"},
		{"kind": Kind.PAINT, "part": "rail", "prefix": "rulo_", "choice": "color"},
	]},
	"agac": {"ground": "cimen", "steps": [
		{"kind": Kind.DIG, "tool": "kepce"},
		{"kind": Kind.PLANT, "part": "tree", "prefix": "fidan_", "choice": "tree"},
		{"kind": Kind.POUR, "tool": "kova"},
	]},
	"lamba": {"ground": "cimen", "steps": [
		{"kind": Kind.DIG, "tool": "kepce"},
		{"kind": Kind.PLACE, "part": "post", "tool": "lamba_direk"},
		{"kind": Kind.PLACE, "part": "bulb", "prefix": "ampul_", "choice": "bulb"},
	]},
	"park": {"ground": "cimen", "steps": [
		{"kind": Kind.SMOOTH, "part": "lawn", "tool": "silindir"},
		{"kind": Kind.PLACE, "part": "park", "prefix": "oyun_", "free": "park"},
	]},
	"cesme": {"ground": "cimen", "steps": [
		{"kind": Kind.DIG, "tool": "kepce"},
		{"kind": Kind.PLACE, "part": "basin", "prefix": "cesme_", "choice": "basin"},
		{"kind": Kind.POUR, "tool": "kova"},
	]},
	"cicek": {"ground": "cimen", "steps": [
		{"kind": Kind.DIG, "tool": "kepce"},
		{"kind": Kind.PLANT, "part": "flowers", "prefix": "cicek_", "free": "flowers"},
		{"kind": Kind.POUR, "tool": "kova"},
	]},
}
const JOB_ORDER: Array[String] = ["yol", "cit", "kopru", "agac", "lamba", "park", "cesme", "cicek"]
## Kasaba işlerinin seçimleri ve serbest seçenekleri
const TREES: Array[String] = ["yuvarlak", "cam", "elma"]
const BULBS: Array[String] = ["sari", "mavi", "pembe"]
const BASINS: Array[String] = ["kase", "kare", "kat"]
## Kuş evinin deliği (görseller delik_<şekil>.svg) ve ağaç evin merdiven basamağı sayısı
const HOLE_SHAPES: Array[String] = ["daire", "kalp", "yildiz"]
const RUNG_RANGE := Vector2i(3, 5)
const FREE := {"park": ["kaydirak", "salincak", "kum", "bank"], "flowers": ["kirmizi", "sari", "mor", "pembe"]}
## Haritada kasaba işlerinin yeri: yol iki arsa sırasının arasındaki yoldur; ötekiler öndeki sıranın altındaki şeritte
## soldan sağa
const JOB_SPOTS: Array[String] = ["agac", "lamba", "cesme", "park", "kopru", "cit", "cicek"]

## İç döşeme: mobilyalar (görseller mobilya_<eşya>.svg). width: odanın yüksekliğine oran; tip: görselin oturduğu nokta
## (varsayılan altın ortası; resim ve saat ortadan asılır); rug: halı gibi her şeyin altında çizilir. Raf sayfa sayfa
## (ROOM_PAGE eşya + sayfa oku); odaya en fazla MAX_FURNITURE eşya.
const FURNITURE := {
	"yatak": {"width": 0.46}, "kanepe": {"width": 0.44}, "masa": {"width": 0.3}, "sandalye": {"width": 0.14},
	"abajur": {"width": 0.13}, "hali": {"width": 0.52, "tip": Vector2(0.5, 0.5), "rug": true},
	"resim": {"width": 0.22, "tip": Vector2(0.5, 0.5)}, "bitki": {"width": 0.14}, "kitaplik": {"width": 0.22},
	"akvaryum": {"width": 0.25}, "top": {"width": 0.11, "tip": Vector2(0.5, 0.9)}, "saat": {"width": 0.13, "tip": Vector2(0.5, 0.5)},
}
const FURNITURE_ORDER: Array[String] = ["yatak", "kanepe", "masa", "sandalye", "hali", "abajur", "bitki", "resim",
	"kitaplik", "akvaryum", "top", "saat"]
const ROOM_PAGE := 4
const MAX_FURNITURE := 15

## Hangi arsada hangi yapı yapılır (hayvanların evleri; okul ve saat kulesi kasabanın)
const BUILDING_ANIMALS := {"tugla": ["kedi", "kopek", "tavsan", "panda", "fare"], "kutuk": ["ayi"], "ahir": ["inek"],
	"agac_ev": ["maymun", "sincap"], "kus_evi": ["kus"], "okul": ["okul"], "kule": ["kule"]}
## Seçimlerin değerleri (siparişte; raftaki alet: adımın prefix'i + değer)
const CHOICES := {"pattern": BRICK_ORDER, "window": WINDOWS, "door": DOORS, "roof": ROOFS, "color": PAINT_ORDER, "logs": [3, 4, 5],
	"tree": TREES, "bulb": BULBS, "basin": BASINS, "hole": HOLE_SHAPES}
## Tuğla duvarı: sıra sayısı ve desenler (alttan üste tekrar eder; desenin ilk birimi hazır gelir, çocuk sıradakileri
## koyar). "AB" kolay günlerde, ötekiler de "mixed" günlerde.
const WALL_ROWS := 5
const PATTERNS := {"AB": [0, 1], "ABC": [0, 1, 2], "AAB": [0, 0, 1], "ABB": [0, 1, 1]}
## Pencere sayısı aralığı (yapi.gd WINDOW_SLOTS), kütük ev kat sayısı aralığı (CHOICES logs içinden)
const WINDOW_RANGE := Vector2i(1, 4)
const LOG_RANGE := Vector2i(4, 5)
## Ahırın panel sayısı (soldan sağa) ve her çivinin girmesi için vuruş sayısı
const PANELS := 3
const HAMMER_HITS := 3

## Günler (bölümler): her gün bir arsanın yapısı ve bir kasaba işi (sıra serbest); son iki günde kasaba yapıları
## (okul, saat kulesi) tek başına. animal: arsa (hayvanın evi ya da okul / kule; yapı tipi building_of); job: kasaba işi
## (JOBS; yoksa günün tek işi yapı); choices: seçim adımında raftaki seçenek sayısı
## (doğrusu + çeldiriciler; seçimin değer sayısını geçmez); pattern: tuğla deseni ("AB" ya da "mixed"); windows: en çok
## pencere. Yeni yapı tipi ilk geldiği gün kolay bir işle gelir; seçenekler, pencereler ve desen yavaş yavaş zorlaşır.
## Bazı kasaba işleri ikinci kez gelir (yeniden yapılır).
const DAYS: Array[Dictionary] = [
	{"animal": "kedi", "job": "yol", "choices": 2, "pattern": "AB", "windows": 2},
	{"animal": "ayi", "job": "agac", "choices": 2, "pattern": "AB", "windows": 2},
	{"animal": "inek", "job": "cit", "choices": 2, "pattern": "AB", "windows": 2},
	{"animal": "kopek", "job": "lamba", "choices": 3, "pattern": "AB", "windows": 3},
	{"animal": "maymun", "job": "cicek", "choices": 3, "pattern": "AB", "windows": 3},
	{"animal": "tavsan", "job": "kopru", "choices": 3, "pattern": "mixed", "windows": 3},
	{"animal": "kus", "job": "park", "choices": 3, "pattern": "mixed", "windows": 3},
	{"animal": "panda", "job": "cesme", "choices": 3, "pattern": "mixed", "windows": 4},
	{"animal": "sincap", "job": "agac", "choices": 3, "pattern": "mixed", "windows": 4},
	{"animal": "fare", "job": "cicek", "choices": 4, "pattern": "mixed", "windows": 4},
	{"animal": "okul", "choices": 4, "pattern": "mixed", "windows": 4},
	{"animal": "kule", "choices": 4, "pattern": "mixed", "windows": 4},
]
## Bir günün iş sayısı (yıldızların yanındaki noktalar): yapı ve (varsa) kasaba işi
static func day_jobs(day: Dictionary) -> int:
	return 2 if day.get("job", "") != "" else 1


## Arsanın şantiyesinde bekleyen (hayvanın kendisi; okul ve saat kulesinde kunduz usta)
static func owner_of(lot: String) -> String:
	return LOT_OWNERS.get(lot, lot)


## Sonsuz kasaba (oyun bitince): her gün rastgele bir hayvan evini yeniletir ve rastgele bir kasaba işi yeniden yapılır
## (art arda aynısı gelmez); seçenekler 3-4
const ENDLESS_CHOICES := Vector2i(3, 4)
## Kasabanın arsaları (haritada iki sıra, soldan sağa: önce arkadaki sıra); hayvan evleri ve iki kasaba yapısı (okul ve
## saat kulesi 6. adımda)
const LOTS: Array[String] = ["kedi", "tavsan", "kopek", "okul", "panda", "fare", "ayi", "maymun", "kule", "sincap", "kus", "inek"]
const LOT_ROW := 6

## DIG: çukur için kepçenin toprağın üstünde alması gereken yol (yapı boyunun katı)
const DIG_PATH := 3.0
## SMOOTH: yolun / çimenin düzlenmesi için silindirin üstünde alması gereken yol (yapı boyunun katı)
const SMOOTH_PATH := 3.0
## PAINT: çatının ya da duvarın boyanması için rulonun çatının üstünde alması gereken yol (yapı boyunun katı)
const PAINT_PATH := 3.0
## Kasaba işlerinin yuvaları: parça yuvaya bu kadar yakınsa (yapı boyunun yarısının katı) oturur
const SLOT_REACH := 0.55
## PLACE / CRANE: parça yerinin üstünde bu kadar durursa parmak kalkmadan da yerine oturur (sn)
const PLACE_HOLD := 0.45
## Bir harekette en fazla bu kadar yol sayılır (parmak sıçrarsa adım birden bitmesin)
const MAX_STEP := 90.0

## Hiç dokunulmazsa sırası gelen alet kıpırdar / balon parlar (sn)
const HINT_DELAY := 6.0
## Ev bitince hayvan içine girer, kutlama (sonra haritaya dönülür)
const CELEBRATION_TIME := 2.4
## Gün sonu kutlaması (sonra yeni gün) ve son günden sonraki büyük kutlama
const DAY_END_TIME := 2.6
const FINALE_TIME := 5.0
## Ekranlar arası geçişte kararma süresi (yarısı kararma, yarısı açılma)
const FADE_TIME := 0.5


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
	# Sipariş balonu (hayvanın sağ üstünde) çatının köşesine binmesin
	center_x = maxf(center_x, animal_x + animal * 0.8 + u * 1.0)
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


## Kasaba haritasının yerleşimi (oyun ve testler aynı hesabı kullanır): iki sıra arsa (arkadaki sıra yolun üstünde,
## öndeki altında), aralarında yol; evler ve bekleyen hayvanın boyu; üstte gün yıldızları. lots: arsa → evin zemin
## noktası (ortası).
static func map_layout(screen: Vector2, area: Rect2, right_pad: float, back: Rect2) -> Dictionary:
	var house := clampf(area.size.y * 0.21, 130.0, 160.0)
	var spacing := minf((area.size.x - 160.0) / LOT_ROW, house * 1.3)
	var rows := [area.position.y + area.size.y * 0.41, area.position.y + area.size.y * 0.75]
	var lots := {}
	for i in LOTS.size():
		var row := i / LOT_ROW
		var col := i % LOT_ROW
		# Öndeki sıra yarım arsa kayık (evler arkadakilerin arasına düşer)
		var x := area.get_center().x + (col - (LOT_ROW - 1) / 2.0 + (0.25 if row == 1 else -0.25)) * spacing
		lots[LOTS[i]] = Vector2(x, rows[row])
	var road := Vector2(rows[0] + house * 0.22, rows[0] + house * 0.55)
	# Kasaba işleri: yol yolun ortasında; ötekiler öndeki sıranın altında soldan sağa
	var jobs := {"yol": Vector2(area.get_center().x, (road.x + road.y) / 2.0 + house * 0.12)}
	var job_spacing := minf((area.size.x - 160.0) / JOB_SPOTS.size(), house * 1.2)
	var strip := area.position.y + area.size.y * 0.965
	for i in JOB_SPOTS.size():
		jobs[JOB_SPOTS[i]] = Vector2(area.get_center().x + (i - (JOB_SPOTS.size() - 1) / 2.0) * job_spacing, strip)
	var stars_left := back.end.x + 40.0
	var stars_right := screen.x - right_pad - 40.0
	var stars_width := minf(stars_right - stars_left, 620.0)
	return {
		"lots": lots, "house": house, "animal": house * 0.85, "spacing": spacing,
		"jobs": jobs, "job": house * 0.62, "job_spacing": job_spacing,
		"rows": rows, "road": road,
		"stars_center": Vector2(clampf(screen.x / 2.0, stars_left + stars_width / 2.0, stars_right - stars_width / 2.0), back.get_center().y),
		"stars_width": stars_width,
	}


## İç döşemenin yerleşimi: oda (sol ve orta), sağda raf (şantiyedekiyle aynı), sağ üstte tamam düğmesi, odada hayvan
static func room_layout(screen: Vector2, area: Rect2, right_pad: float, back: Rect2) -> Dictionary:
	var site := layout(screen, area, right_pad, back)
	var r: float = site["tray_radius"]
	var tray_left: float = site["tray_center"].x - r - 30.0
	var top := back.end.y + 10.0
	var room := Rect2(Vector2(area.position.x + 50.0, top), Vector2(tray_left - 30.0 - (area.position.x + 50.0), area.end.y - 30.0 - top))
	var button_r := back.size.x * 0.56
	return {
		"screen": screen, "room": room, "floor": room.position.y + room.size.y * 0.72,
		"tray_center": site["tray_center"], "tray_radius": r, "tray_height": site["tray_height"],
		"button": Vector2(screen.x - right_pad - button_r - 6.0, back.get_center().y), "button_radius": button_r,
		"animal": room.size.y * 0.42,
	}


## Gün tanımı; sonsuz kasabada rastgele (last / last_job: önceki günün hayvanı ve işi, art arda gelmesin)
static func day_info(index: int, endless: bool, last: String = "", last_job: String = "") -> Dictionary:
	if not endless:
		return DAYS[clampi(index, 0, DAYS.size() - 1)]
	var animals: Array = ANIMALS.filter(func(a: String) -> bool: return a != last and building_of(a) != "")
	var jobs: Array = JOB_ORDER.filter(func(j: String) -> bool: return j != last_job)
	return {"animal": animals.pick_random(), "job": jobs.pick_random(), "choices": randi_range(ENDLESS_CHOICES.x, ENDLESS_CHOICES.y),
		"pattern": "mixed", "windows": WINDOW_RANGE.y}


static func animal(id: String) -> BuilderAnimalData:
	return load("res://oyunlar/hayvan_insaatcilari/hayvanlar/%s.tres" % id) as BuilderAnimalData


static func texture(id: String) -> Texture2D:
	return load("res://oyunlar/hayvan_insaatcilari/gorseller/%s.svg" % id) as Texture2D


## Raftaki simge: <ad>_ikon.svg varsa o (ince uzun tuğla sırası rafta küçük kalmasın), yoksa aletin kendi görseli
static func icon(id: String) -> Texture2D:
	var path := "res://oyunlar/hayvan_insaatcilari/gorseller/%s_ikon.svg" % id
	return load(path) as Texture2D if ResourceLoader.exists(path) else texture(id)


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
	if id.begins_with("kutuk_"):
		return LOG_TOOL
	if id.begins_with("mobilya_"):
		var f: Dictionary = FURNITURE[id.trim_prefix("mobilya_")]
		return {"kind": Kind.DECORATE, "tip": f.get("tip", Vector2(0.5, 0.97)), "width": f["width"]}
	for prefix: String in PREFIX_TOOLS:
		if id.begins_with(prefix):
			return PREFIX_TOOLS[prefix]
	return TOOLS[id]


## Yapının ya da kasaba işinin adımları
static func steps_of(order: Dictionary) -> Array:
	if order.has("job"):
		return JOBS[order["job"]]["steps"]
	return BUILDINGS[order["building"]]["steps"]


## Seçim adımında raftaki seçenek sayısı (zorluğun sayısı, seçimin değer sayısını geçmez)
static func choice_count(level: Dictionary, choice: String) -> int:
	return mini(int(level["choices"]), CHOICES[choice].size())


## Hayvanın oturduğu yapı
static func building_of(animal_id: String) -> String:
	for b: String in BUILDING_ANIMALS:
		if animal_id in BUILDING_ANIMALS[b]:
			return b
	return ""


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
		for b: Dictionary in JOBS.values():
			for st: Dictionary in b["steps"]:
				if st.get("choice", "") == choice:
					prefix = st["prefix"]
		for value in CHOICES[choice]:
			images.append(prefix + str(value))
	for job: String in JOBS:
		for st: Dictionary in JOBS[job]["steps"]:
			if st.has("free"):
				if not FREE.has(st["free"]):
					out.append("%s: bilinmeyen serbest seçenekler: %s" % [job, st["free"]])
				else:
					for value: String in FREE[st["free"]]:
						images.append(st["prefix"] + value)
			elif st.has("tool") and not TOOLS.has(st["tool"]):
				out.append("%s: alet TOOLS'ta yok: %s" % [job, st["tool"]])
			elif not st.has("tool") and not st.has("choice"):
				out.append("%s: adımın aleti yok" % job)
			if st["kind"] in [Kind.PLACE, Kind.CRANE, Kind.PAINT, Kind.HAMMER, Kind.PLANT, Kind.SMOOTH] and not st.has("part"):
				out.append("%s: parçası (part) yok" % job)
		if not JOBS[job].get("ground", "") in ["cimen", "nehir"]:
			out.append("%s: bilinmeyen zemin" % job)
		if job != "yol" and not job in JOB_SPOTS:
			out.append("%s: haritada yeri yok" % job)
	for job in JOB_ORDER:
		if not JOBS.has(job):
			out.append("JOB_ORDER: tanımsız iş: %s" % job)
	images.append("hayvanlar/kunduz_govde")
	for f in FURNITURE_ORDER:
		images.append("mobilya_" + f)
		if not FURNITURE.has(f):
			out.append("mobilya FURNITURE'da yok: %s" % f)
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
	for key: String in PATTERNS:
		if PATTERNS[key].max() >= BRICK_ORDER.size() or PATTERNS[key].size() >= WALL_ROWS:
			out.append("desen duvara uymuyor: %s" % key)
	for i in DAYS.size():
		var day: Dictionary = DAYS[i]
		if building_of(day.get("animal", "")) == "":
			out.append("%d. gün: hayvanın yapısı yok: %s" % [i + 1, day.get("animal", "")])
		if not day.get("animal", "") in LOTS:
			out.append("%d. gün: hayvanın arsası yok" % (i + 1))
		if day.get("job", "") != "" and not JOBS.has(day["job"]):
			out.append("%d. gün: tanımsız kasaba işi: %s" % [i + 1, day["job"]])
		if int(day.get("choices", 0)) < 2:
			out.append("%d. gün: en az 2 seçenek olmalı" % (i + 1))
		if not day.get("pattern", "") in ["AB", "mixed"]:
			out.append("%d. gün: bilinmeyen desen" % (i + 1))
		if int(day.get("windows", 0)) < WINDOW_RANGE.x or int(day.get("windows", 0)) > WINDOW_RANGE.y:
			out.append("%d. gün: pencere sayısı aralığın dışında" % (i + 1))
	for a in ANIMALS:
		if not a in LOTS:
			out.append("hayvanın arsası yok: %s" % a)
		if building_of(a) == "":
			out.append("hayvanın yapısı yok: %s" % a)
	var seen := {}
	for day: Dictionary in DAYS:
		seen[day["animal"]] = true
		seen[day.get("job", "")] = true
	for lot in LOTS:
		if not seen.has(lot):
			out.append("hiçbir günde yok: %s" % lot)
	for job in JOB_ORDER:
		if not seen.has(job):
			out.append("hiçbir günde yok: %s" % job)
	for n in range(LOG_RANGE.x, LOG_RANGE.y + 1):
		if not n in CHOICES["logs"]:
			out.append("kütük sayısı seçeneklerde yok: %d" % n)
	for name: String in BUILDINGS:
		if not BUILDING_ANIMALS.has(name):
			out.append("%s: hayvanları yok" % name)
		for a: String in BUILDING_ANIMALS.get(name, []):
			if not a in LOTS:
				out.append("%s: tanımsız arsa: %s" % [name, a])
		for s: Dictionary in BUILDINGS[name]["steps"]:
			if s.has("tool") and not TOOLS.has(s["tool"]):
				out.append("%s: alet TOOLS'ta yok: %s" % [name, s["tool"]])
			if s["kind"] in [Kind.PLACE, Kind.CRANE, Kind.PAINT, Kind.HAMMER] and not s.has("part"):
				out.append("%s: parçası (part) yok" % name)
			if s.has("choice") and (not CHOICES.has(s["choice"]) or not s.has("prefix") or not s.has("part")):
				out.append("%s: bilinmeyen seçim ya da prefix / part yok: %s" % [name, s["choice"]])
			if not s.has("tool") and not s.has("choice"):
				out.append("%s: adımın aleti yok" % name)
	return out
