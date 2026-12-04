extends RefCounted
# Tamirhane ayarları (tek yer). Oyunun kendisi ve testler bunu preload eder.

## Adımın etki türü: SCRUB aleti bölgenin üstünde gezdir (çamur köpürür, ıslak kurur, çizik silinir, cila parlar),
## SPRAY püskürt (köpük durulanır, boya kaplar), PUMP aleti lastiğin / krikonun üstünde aşağı yukarı sür (lastik
## şişer, araç kalkar), TURN anahtarı tekerin çevresinde döndür (bijon fırlar / sıkışır), PULL
## noktayı tutup dışarı çek (kırık cam, eski lastik ve egzoz elle, göçük vantuzla), TAP aleti noktaya birkaç kez vur (çekiç),
## PLACE parçayı yuvasına bırak (far, lastik, egzoz), POUR kabın ucunu ağzın üstünde tut (gösterge dolar), OPEN kapağa
## dokun / kaputu yukarı (açmak) ya da aşağı (kapatmak) kaydır, STICK çıkartmayı aracın üstüne bırak (serbest süsleme).
## TURN cıvatalarda da çalışır (motorun gevşek cıvataları sıkılır).
enum Kind { SCRUB, SPRAY, PUMP, TURN, PULL, TAP, PLACE, POUR, OPEN, STICK }

## Müşteriler bu hayvanlar arasından seçilir; hayvan verisi hayvanlar/<ad>.tres
const ANIMALS: Array[String] = ["kedi", "kopek", "tavsan", "inek", "maymun", "fare", "ayi", "sincap", "panda", "kus"]

## Araçların gövde renkleri: açık, ana, koyu (arac.gd gövdeyi bu renklerle gölgeler)
const COLORS := {
	"kirmizi": [Color("ff9aa8"), Color("ff4d6a"), Color("c92442")],
	"mavi": [Color("9ad3ff"), Color("3c9cf0"), Color("2a6fc0")],
	"sari": [Color("fff0a0"), Color("ffcc33"), Color("e0a010")],
	"yesil": [Color("b6f0a0"), Color("4cc24c"), Color("2f9a3a")],
	"turuncu": [Color("ffd0a0"), Color("ff8a3d"), Color("e0662a")],
	"mor": [Color("dcc8ff"), Color("a070f0"), Color("7448c8")],
}
const COLOR_ORDER: Array[String] = ["kirmizi", "mavi", "sari", "yesil", "turuncu", "mor"]

## Araçlar: length aracın boyu (birim; en uzun 2), wheels: tekerlerin x konumu ve boyu (WHEELS; önce arka teker).
## Çizim arac.gd'de (parts).
const VEHICLES := {
	"araba": {"length": 1.6, "wheels": [{"x": -0.48, "size": "kucuk"}, {"x": 0.48, "size": "kucuk"}]},
	"kamyonet": {"length": 1.9, "wheels": [{"x": -0.55, "size": "orta"}, {"x": 0.56, "size": "orta"}]},
	"otobus": {"length": 2.0, "wheels": [{"x": -0.6, "size": "orta"}, {"x": 0.62, "size": "orta"}]},
	"traktor": {"length": 1.7, "wheels": [{"x": -0.45, "size": "buyuk"}, {"x": 0.55, "size": "kucuk"}]},
	"kurtarici": {"length": 2.0, "wheels": [{"x": -0.52, "size": "buyuk"}, {"x": 0.56, "size": "buyuk"}]},
}
const VEHICLE_ORDER: Array[String] = ["araba", "kamyonet", "otobus", "traktor", "kurtarici"]
## Far şekilleri (seçim: boş far yuvası şeklini gösterir; arac.gd shape_points ve gorseller/svg_uret.py aynı formül)
const SHAPES: Array[String] = ["daire", "kare", "kalp", "yildiz", "damla", "altigen"]
## Teker boyları: yarıçap (birim)
const WHEELS := {"kucuk": 0.19, "orta": 0.25, "buyuk": 0.32}

## Serbest süslemede raftaki çıkartmalar (görseller gorseller/cikartma_<ad>.svg)
const STICKERS: Array[String] = ["cikartma_yildiz", "cikartma_kalp", "cikartma_simsek", "cikartma_cicek", "cikartma_gokkusagi"]

## Aletler. kind: etki türü; tip: görselin uç noktası (genişlik / yüksekliğe oran; gorseller/svg_uret.py
## çalıştırınca yazdırır); width: parmaktaki aletin genişliği (birime oran); loop: hareket ettikçe çalan döngü sesi
## (sesler.gd LOOPS); icon: raftaki simgenin büyütmesi.
const TOOLS := {
	"sunger": {"kind": Kind.SCRUB, "tip": Vector2(0.5, 0.5), "width": 0.42, "loop": "sunger"},
	"hortum": {"kind": Kind.SPRAY, "tip": Vector2(0.0957, 0.4158), "width": 0.5, "loop": "su", "icon": 1.1},
	"bez": {"kind": Kind.SCRUB, "tip": Vector2(0.5, 0.5), "width": 0.4, "loop": "bez"},
	"pompa": {"kind": Kind.PUMP, "tip": Vector2(0.1529, 0.95), "width": 0.42},
	"zimpara": {"kind": Kind.SCRUB, "tip": Vector2(0.5, 0.5), "width": 0.4, "loop": "zimpara"},
	"cila": {"kind": Kind.SCRUB, "tip": Vector2(0.5, 0.6588), "width": 0.42, "loop": "bez"},
	"vantuz": {"kind": Kind.PULL, "tip": Vector2(0.5, 0.9), "width": 0.34},
	"cekic": {"kind": Kind.TAP, "tip": Vector2(0.2762, 0.6857), "width": 0.42},
	"kriko": {"kind": Kind.PUMP, "tip": Vector2(0.2107, 0.7893), "width": 0.5},
	"anahtar": {"kind": Kind.TURN, "tip": Vector2(0.5, 0.5), "width": 0.4},
	"tabanca": {"kind": Kind.POUR, "tip": Vector2(0.0957, 0.66), "width": 0.48, "loop": "dolum"},
	"yag": {"kind": Kind.POUR, "tip": Vector2(0.1, 0.23), "width": 0.44, "loop": "dolum"},
	"egzoz": {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.5), "width": 0.36},
	"firca": {"kind": Kind.SCRUB, "tip": Vector2(0.5, 0.7765), "width": 0.34, "loop": "zimpara"},
}
const STICKER_TOOL := {"kind": Kind.STICK, "tip": Vector2(0.5, 0.5), "width": 0.2}
## Seçim aletleri (adlarından bulunur: tool_info): far_<şekil> yuvaya oturur, sprey_<renk> gövdeyi boyar
const LIGHT_TOOL := {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.5), "width": 0.24}
const SPRAY_TOOL := {"kind": Kind.SPRAY, "tip": Vector2(0.2235, 0.2261), "width": 0.34, "loop": "sprey", "icon": 1.05}
## Yedek lastik (lastik_<boy>): parmaktaki lastik tekerin gerçek boyunda; rafta boyları simge büyütmesiyle ayrılır
const TIRE_ICON := {"kucuk": 0.56, "orta": 0.78, "buyuk": 1.0}

## Arızalar: her biri sırayla adımlar. Her adım: kind (etki türü), tool (rafta o adımın tek aleti; PULL'da boşsa
## parça elle çekilir, raf boş kalır) ya da choice + prefix (seçim: rafta doğrusu ve çeldiriciler; doğrusu iş emrinin
## o alanı: shape → far_<şekil>, color → sprey_<renk>), target (aracın hangi yerine etki eder: arac.gd). Son adım
## (süsleme) arızalardan sonra kendiliğinden eklenir (is_emri.gd steps).
##   camur: çamur lekeleri süngerle köpürür ("mud"), hortumla durulanır ("foam"), bezle kurulanır ("wet").
##   inik: basık lastik pompayla şişer ("tire").
##   far: kırık cam elle çekilir ("glass"), boş yuvaya aynı şekilde far takılır ("light"), bezle silinince yanar ("shine").
##   gocuk: göçük vantuzla çekilir ("dent"), çekiçle düzlenir ("hammer"; astarı görünür), aracın renginde boyanır ("paint").
##   cizik: çizik zımparalanır ("scratch"; astarı görünür), boyanır ("paint"), cilalanır ("polish").
##   patlak: krikoyla araç kalkar ("jack"), anahtar tekerin çevresinde döndükçe bijonlar fırlar ("nuts_off"), eski lastik
##   elle çekilir ("tire_off"), boş yuvanın boyundaki lastik takılır ("tire_on"), bijonlar sıkıştırılır ("nuts_on");
##   sonra kriko kendiliğinden iner.
##   depo: depo kapağına dokununca açılır ("cap"), yakıt tabancası ağzın üstünde tutulunca gösterge dolar ("fuel"; kapak
##   kendiliğinden kapanır).
##   motor: kaput yukarı kaydırılınca açılır ("hood_open"; motordan duman çıkar), gevşek cıvatalar anahtarla sıkılır
##   ("bolts"), yağdanlık yağ kapağının üstünde tutulur ("oil"), kaput aşağı kaydırılınca kapanır ("hood_close"; duman
##   kesilir).
##   egzoz: sarkan eski egzoz elle çekilir ("exhaust_off"), yenisi yerine bırakılır ("exhaust_on"), fırçayla parlatılır
##   ("exhaust_shine").
const FAULTS := {
	"camur": {"steps": [
		{"kind": Kind.SCRUB, "tool": "sunger", "target": "mud"},
		{"kind": Kind.SPRAY, "tool": "hortum", "target": "foam"},
		{"kind": Kind.SCRUB, "tool": "bez", "target": "wet"},
	]},
	"inik": {"steps": [
		{"kind": Kind.PUMP, "tool": "pompa", "target": "tire"},
	]},
	"far": {"steps": [
		{"kind": Kind.PULL, "tool": "", "target": "glass"},
		{"kind": Kind.PLACE, "choice": "shape", "prefix": "far_", "target": "light"},
		{"kind": Kind.SCRUB, "tool": "bez", "target": "shine"},
	]},
	"gocuk": {"steps": [
		{"kind": Kind.PULL, "tool": "vantuz", "target": "dent"},
		{"kind": Kind.TAP, "tool": "cekic", "target": "hammer"},
		{"kind": Kind.SPRAY, "choice": "color", "prefix": "sprey_", "target": "paint"},
	]},
	"cizik": {"steps": [
		{"kind": Kind.SCRUB, "tool": "zimpara", "target": "scratch"},
		{"kind": Kind.SPRAY, "choice": "color", "prefix": "sprey_", "target": "paint"},
		{"kind": Kind.SCRUB, "tool": "cila", "target": "polish"},
	]},
	"patlak": {"steps": [
		{"kind": Kind.PUMP, "tool": "kriko", "target": "jack"},
		{"kind": Kind.TURN, "tool": "anahtar", "target": "nuts_off"},
		{"kind": Kind.PULL, "tool": "", "target": "tire_off"},
		{"kind": Kind.PLACE, "choice": "size", "prefix": "lastik_", "target": "tire_on"},
		{"kind": Kind.TURN, "tool": "anahtar", "target": "nuts_on"},
	]},
	"depo": {"steps": [
		{"kind": Kind.OPEN, "tool": "", "target": "cap"},
		{"kind": Kind.POUR, "tool": "tabanca", "target": "fuel"},
	]},
	"motor": {"steps": [
		{"kind": Kind.OPEN, "tool": "", "target": "hood_open"},
		{"kind": Kind.TURN, "tool": "anahtar", "target": "bolts"},
		{"kind": Kind.POUR, "tool": "yag", "target": "oil"},
		{"kind": Kind.OPEN, "tool": "", "target": "hood_close"},
	]},
	"egzoz": {"steps": [
		{"kind": Kind.PULL, "tool": "", "target": "exhaust_off"},
		{"kind": Kind.PLACE, "tool": "egzoz", "target": "exhaust_on"},
		{"kind": Kind.SCRUB, "tool": "firca", "target": "exhaust_shine"},
	]},
}
const FAULT_ORDER: Array[String] = ["camur", "inik", "far", "gocuk", "cizik", "patlak", "depo", "motor", "egzoz"]
## Bir ziyarette birlikte gelmeyen arızalar (aynı yeri, aynı boyayı ya da aynı lastiği kullanırlar: göçük / çizik
## bölgesi, kaput ve depo kapağı gövdenin aynı yerlerine, çamur lekelerinin üstüne düşebilir; traktörde ve kurtarma
## aracında depo kapağı kaputun hemen yanında)
const CLASHES := [["gocuk", "cizik"], ["patlak", "inik"], ["motor", "camur"], ["motor", "gocuk"], ["motor", "cizik"],
	["depo", "camur"], ["depo", "gocuk"], ["depo", "cizik"], ["depo", "motor"]]
## Günler (bölümler): her gün DAY_CUSTOMERS müşteri sırayla gelir. visits: [araç, arızalar] (bir ziyarette en çok 2
## arıza, CLASHES birlikte gelmez); choices: seçim adımında raftaki seçenek sayısı (doğrusu dahil; seçimin değer
## sayısını geçmez, lastikte 3); nuts: patlak lastikteki bijon; bolts: motordaki gevşek cıvata. 1. gün yalnızca küçük
## araba ve kısa arızalar; yeni arıza ilk geldiği gün tek başına gelir; araçlar sırayla açılır (kamyonet 2., otobüs
## 4., traktör 5., kurtarma aracı 7. gün); seçenekler 2'den 4'e, bijonlar 3'ten 5'e çıkar; 8. günden sonra iki
## arızalı ziyaretler; son günlerde her şey karışık.
const DAY_CUSTOMERS := 3
const DAYS: Array[Dictionary] = [
	{"visits": [["araba", ["camur"]], ["araba", ["inik"]], ["araba", ["depo"]]], "choices": 2, "nuts": 3, "bolts": 2},
	{"visits": [["kamyonet", ["far"]], ["araba", ["camur"]], ["kamyonet", ["inik"]]], "choices": 2, "nuts": 3, "bolts": 2},
	{"visits": [["araba", ["gocuk"]], ["kamyonet", ["depo"]], ["araba", ["far"]]], "choices": 2, "nuts": 3, "bolts": 2},
	{"visits": [["otobus", ["cizik"]], ["kamyonet", ["gocuk"]], ["otobus", ["camur"]]], "choices": 3, "nuts": 3, "bolts": 2},
	{"visits": [["traktor", ["patlak"]], ["otobus", ["far"]], ["traktor", ["inik"]]], "choices": 3, "nuts": 3, "bolts": 2},
	{"visits": [["araba", ["motor"]], ["traktor", ["cizik"]], ["kamyonet", ["patlak"]]], "choices": 3, "nuts": 4, "bolts": 2},
	{"visits": [["kurtarici", ["egzoz"]], ["otobus", ["motor"]], ["kurtarici", ["depo"]]], "choices": 3, "nuts": 4, "bolts": 3},
	{"visits": [["traktor", ["camur", "far"]], ["kurtarici", ["patlak"]], ["araba", ["inik", "egzoz"]]], "choices": 3, "nuts": 4, "bolts": 3},
	{"visits": [["kamyonet", ["gocuk", "egzoz"]], ["otobus", ["depo", "far"]], ["traktor", ["motor"]]], "choices": 4, "nuts": 4, "bolts": 3},
	{"visits": [["kurtarici", ["cizik", "inik"]], ["araba", ["motor", "far"]], ["otobus", ["patlak", "camur"]]], "choices": 4, "nuts": 5, "bolts": 4},
	{"visits": [["traktor", ["depo", "patlak"]], ["kamyonet", ["motor", "egzoz"]], ["kurtarici", ["camur", "gocuk"]]], "choices": 4, "nuts": 5, "bolts": 4},
	{"visits": [["otobus", ["cizik", "egzoz"]], ["traktor", ["far", "patlak"]], ["kurtarici", ["inik", "motor"]]], "choices": 4, "nuts": 5, "bolts": 4},
]
## Sonsuz tamirhane (oyun bittikten sonra): her ziyarette rastgele araç ve ENDLESS_FAULTS kadar arıza, ENDLESS_CHOICES
## seçenek; bijon ve cıvata sayısı NUTS / BOLTS aralığında rastgele
const ENDLESS_FAULTS := Vector2i(1, 2)
const ENDLESS_CHOICES := Vector2i(3, 4)
## Patlak lastikteki bijon sayısı (sayma: 3-5)
const NUTS := Vector2i(3, 5)
## Kriko: aracın kalkacağı yükseklik (birim) ve bunun için krikonun yanında aşağı yukarı alınacak yol (birimin katı)
const JACK_LIFT := 0.14
const JACK_PATH := 2.4
## TURN: bir bijon için anahtarın tekerin çevresinde dönmesi gereken açı (radyan)
const TURN_PER_NUT := TAU * 0.7
## Motorun gevşek cıvata sayısı (sayma: 2-4)
const BOLTS := Vector2i(2, 4)
## POUR: kabın ucu ağzın bu kadar yakınındayken (birim) gösterge POUR_TIME saniyede dolar
const POUR_REACH := 0.22
const POUR_TIME := 2.2
## OPEN: kaputu açmak / kapatmak için parmağın yukarı / aşağı alması gereken yol (birim) ve kaputa dokunma alanı
const OPEN_DIST := 0.3
const HOOD_REACH := 0.32
## Adım hedefleri (arac.gd ve tamirhane.gd bunları tanır)
const TARGETS: Array[String] = ["mud", "foam", "wet", "tire", "glass", "light", "shine", "dent", "hammer", "paint", "scratch",
	"polish", "jack", "nuts_off", "tire_off", "tire_on", "nuts_on", "cap", "fuel", "hood_open", "bolts", "oil", "hood_close",
	"exhaust_off", "exhaust_on", "exhaust_shine"]
## Çamur lekesi sayısı (siparişte "mud")
const MUD := Vector2i(3, 6)

## SCRUB / SPRAY: bir lekenin bitmesi için aletin onun üstünde alması gereken yol (birimin katı)
const SPOT_PATH := 1.1
## Alet ucu lekenin bu kadar yakınındaysa leke etkilenir (lekenin yarıçapının katı; cömert)
const SPOT_REACH := 1.5
## PUMP: lastiğin şişmesi için pompanın lastiğin üstünde aşağı yukarı alması gereken toplam yol (birimin katı)
const PUMP_PATH := 3.6
## PUMP: bu kadar yol bir pompa vuruşu sayılır (ses, kıpırdama)
const PUMP_STROKE := 0.22
## Göçük / çizik / boya / cila / far silme: bölgenin bitmesi için aletin onun üstünde alması gereken yol (birimin katı)
const PATCH_PATH := 1.6
## Bölgenin (göçük, çizik) yarıçapı (birim) ve aletin etki ettiği uzaklık (yarıçapın katı; cömert)
const PATCH_R := 0.15
const PATCH_REACH := 1.6
## PULL: tutulan parça bu kadar çekilince çıkar (birimin katı); parça / vantuz bu uzaklıkta tutulur (birim)
const PULL_DIST := 0.4
const PULL_REACH := 0.28
## TAP: göçüğü düzlemek için çekiç vuruşu sayısı
const TAP_HITS := 3
## PLACE: parça yuvaya bu uzaklıkta bırakılırsa oturur (birim)
const PLACE_REACH := 0.3
## STICK / PLACE: parça hedefin üstünde bu kadar durursa parmak kalkmadan da yapışır / oturur (sn)
const PLACE_HOLD := 0.45
## Serbest süslemede araca en fazla bu kadar çıkartma konur
const MAX_STICKERS := 10
## Bir harekette en fazla bu kadar yol sayılır (parmak sıçrarsa adım birden bitmesin)
const MAX_STEP := 90.0

## En uzun aracın yarı boyu (tamponlarıyla; birim): korna ve raf bunun dışında durur
const HALF_LENGTH := 1.1
## Fotoğraf panosu: son tamir edilen araçlardan kaç fotoğraf durur; en çok bu kadar yüksek (piksel)
const BOARD_SLOTS := 8
const PHOTOS_HEIGHT := 200.0

## Hiç dokunulmazsa sırası gelen alet kıpırdar / balon parlar (sn)
const HINT_DELAY := 6.0
## Müşteri sevinir (sonra aracına biner)
const CELEBRATION_TIME := 1.6
## Araç gelir / test sürüşüyle gider (sn)
const DRIVE_IN_TIME := 1.4
const DRIVE_OUT_TIME := 1.6
## Gün sonu kutlaması (sonra yeni gün)
const DAY_END_TIME := 2.6
## Son günden sonraki büyük kutlama (sonra OyunBitti)
const FINALE_TIME := 5.0


## Yerleşim (oyun ve testler aynı hesabı kullanır). screen: görünen alan, area: tasarım alanı (ortadaki 1280x720),
## right_pad: sağ kenar payı (güvenli alan), back: geri düğmesinin yeri. Zemin ekranın altında boydan boya; araç
## ortada kaldırma platformunun üstünde (en uzun araca göre); müşteri solda zeminde; korna aracın sağ altında; raf sağ
## kenarda.
static func layout(screen: Vector2, area: Rect2, right_pad: float, back: Rect2) -> Dictionary:
	var top := back.end.y
	var unit := clampf(area.size.y * 0.41, 240.0, 300.0)
	var floor_y := area.end.y - clampf(area.size.y * 0.11, 64.0, 84.0)
	var ground_y := floor_y - unit * 0.07
	var customer := clampf(area.size.y * 0.44, 260.0, 330.0)
	var r := clampf(unit * 0.24, 58.0, 70.0)
	# Raf sağda: albüm düğmesinin altından alanın altına kadar
	# Albüm düğmesi sağ üstte (geri düğmesinin hizasında); raf onun altından başlar
	var album_r := back.size.x * 0.56
	var album_at := Vector2(screen.x - right_pad - album_r - 6.0, back.get_center().y)
	var tray_top := maxf(area.position.y + 30.0, album_at.y + album_r + 16.0)
	var tray_x := screen.x - right_pad - r - 14.0
	# Araç ortadan biraz sağda; dar ekranda (geniş güvenli alanla) raf yaklaşırsa sola kayar
	var tray_left := tray_x - r - 26.0
	var horn_r := clampf(unit * 0.22, 58.0, 66.0)
	var center_x := minf(area.get_center().x + 40.0, tray_left - horn_r * 2.0 - 22.0 - unit * HALF_LENGTH)
	# Askı panosu aracın üstünde duvarda (en uzun aracın tavanından yukarıda)
	var roof := ground_y - unit * 1.12
	var board_h := clampf(roof - 20.0 - (top + 30.0), 70.0, 120.0)
	var board := Rect2(center_x - unit * 0.4, roof - 20.0 - board_h, unit * 0.8, board_h)
	# Fotoğraf panosu askı panosunun sağında: sağ kapının ve rafın solunda, yıldız şeridinin altında, araçların tavanının
	# üstünde (en çok PHOTOS_HEIGHT yüksek)
	var door_w := clampf(area.size.x * 0.17, 180.0, 240.0)
	var photos_right := minf(area.end.x - door_w * 0.65 - 12.0, tray_left) - 16.0
	var photos_bottom := roof - 8.0
	var photos_top := maxf(top - 8.0, photos_bottom - PHOTOS_HEIGHT)
	var photos := Rect2(board.end.x + 24.0, photos_top, photos_right - board.end.x - 24.0, photos_bottom - photos_top)
	# Gün yıldızları üstte, geri düğmesiyle sağ üstteki albüm düğmesinin (5. adım) arasında
	var stars_left := back.end.x + 40.0
	var stars_width := minf(album_at.x - album_r - stars_left - 60.0, 560.0)
	var stars_x := clampf(screen.x / 2.0, stars_left + stars_width / 2.0, album_at.x - album_r - 30.0 - stars_width / 2.0)
	return {
		"album_at": album_at, "album_radius": album_r,
		"stars_center": Vector2(stars_x, back.get_center().y), "stars_width": stars_width,
		"board": board,
		"photos": photos,
		"unit": unit,
		"floor_y": floor_y,
		"ground_y": ground_y,
		"vehicle_at": Vector2(center_x, ground_y),
		"platform": Rect2(center_x - unit * 1.12, ground_y, unit * 2.24, floor_y - ground_y),
		"customer": customer,
		"customer_at": Vector2(area.position.x + 50.0 + customer * 0.4, floor_y + customer * 0.02),
		"horn": Vector2(center_x + unit * HALF_LENGTH + horn_r + 8.0, floor_y - horn_r - 16.0),
		"horn_radius": horn_r,
		"tray_center": Vector2(tray_x, (tray_top + area.end.y - 30.0) / 2.0), "tray_radius": r,
		"tray_height": area.end.y - 30.0 - tray_top,
		"door_left": area.position.x,
	}


static func animal(id: String) -> GarageAnimalData:
	return load("res://oyunlar/tamirhane/hayvanlar/%s.tres" % id) as GarageAnimalData


static func texture(id: String) -> Texture2D:
	return load("res://oyunlar/tamirhane/gorseller/%s.svg" % id) as Texture2D


## Aletin bilgisi (çıkartmalar adlarından)
static func tool_info(id: String) -> Dictionary:
	if id.begins_with("cikartma_"):
		return STICKER_TOOL
	if id.begins_with("far_"):
		return LIGHT_TOOL
	if id.begins_with("sprey_"):
		return SPRAY_TOOL
	if id.begins_with("lastik_"):
		var size := id.trim_prefix("lastik_")
		return {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.5), "width": float(WHEELS[size]) * 2.1, "icon": TIRE_ICON[size]}
	return TOOLS[id]


## Seçim adımında seçeneklerin değerleri (shape → SHAPES, color → COLOR_ORDER)
static func choice_values(choice: String) -> Array[String]:
	match choice:
		"shape":
			return SHAPES
		"color":
			return COLOR_ORDER
		"size":
			return ["kucuk", "orta", "buyuk"]
	return []


## Tablodaki hataları bulur (oyun açılırken ve testlerde çalışır)
static func problems() -> PackedStringArray:
	var out := PackedStringArray()
	for id in ANIMALS:
		if not ResourceLoader.exists("res://oyunlar/tamirhane/hayvanlar/%s.tres" % id):
			out.append("hayvan verisi yok: %s" % id)
		if not ResourceLoader.exists("res://oyunlar/tamirhane/gorseller/surucu_%s.svg" % id):
			out.append("sürücü görseli yok: %s" % id)
	var images: Array[String] = []
	images.append_array(TOOLS.keys())
	images.append_array(STICKERS)
	for shape in SHAPES:
		images.append("far_" + shape)
	for color in COLOR_ORDER:
		images.append("sprey_" + color)
	for size in WHEELS:
		images.append("lastik_" + size)
	for fault in FAULT_ORDER:
		images.append("ariza_" + fault)
	for id in images:
		if not ResourceLoader.exists("res://oyunlar/tamirhane/gorseller/%s.svg" % id):
			out.append("görsel yok: %s" % id)
	for color in COLOR_ORDER:
		if not COLORS.has(color):
			out.append("renk COLORS'ta yok: %s" % color)
	for name in VEHICLE_ORDER:
		if not VEHICLES.has(name):
			out.append("VEHICLE_ORDER: tanımsız araç: %s" % name)
			continue
		for wheel: Dictionary in VEHICLES[name]["wheels"]:
			if not WHEELS.has(wheel["size"]):
				out.append("%s: bilinmeyen teker boyu: %s" % [name, wheel["size"]])
	for name in FAULT_ORDER:
		if not FAULTS.has(name):
			out.append("FAULT_ORDER: tanımsız arıza: %s" % name)
			continue
		for s: Dictionary in FAULTS[name]["steps"]:
			if s.has("choice"):
				var values := choice_values(s["choice"])
				if values.is_empty():
					out.append("%s: bilinmeyen seçim: %s" % [name, s["choice"]])
				elif tool_info(s["prefix"] + values[0])["kind"] != s["kind"]:
					out.append("%s: %s seçeneklerinin türü adımla uyuşmuyor" % [name, s["prefix"]])
			elif s["kind"] in [Kind.PULL, Kind.OPEN] and s.get("tool", "") == "":
				pass
			elif not TOOLS.has(s.get("tool", "")):
				out.append("%s: alet TOOLS'ta yok: %s" % [name, s.get("tool", "")])
			elif TOOLS[s["tool"]]["kind"] != s["kind"]:
				out.append("%s: %s aletinin türü adımla uyuşmuyor" % [name, s["tool"]])
			if not s.get("target", "") in TARGETS:
				out.append("%s: bilinmeyen hedef: %s" % [name, s.get("target", "")])
	# Günler: müşteri sayısı, araçlar, arızalar, birlikte gelmeyenler, sayılar; her arıza ve araç en az bir kez
	var seen := {}
	for i in DAYS.size():
		var day: Dictionary = DAYS[i]
		var visits: Array = day.get("visits", [])
		if visits.size() != DAY_CUSTOMERS:
			out.append("%d. gün: %d müşteri olmalı" % [i + 1, DAY_CUSTOMERS])
		for visit: Array in visits:
			if not VEHICLES.has(visit[0]):
				out.append("%d. gün: bilinmeyen araç: %s" % [i + 1, visit[0]])
			seen[visit[0]] = true
			var faults: Array = visit[1]
			if faults.is_empty() or faults.size() > 2:
				out.append("%d. gün: arıza sayısı geçersiz: %s" % [i + 1, faults])
			for fault: String in faults:
				seen[fault] = true
				if not FAULTS.has(fault):
					out.append("%d. gün: bilinmeyen arıza: %s" % [i + 1, fault])
			for pair: Array in CLASHES:
				if pair[0] in faults and pair[1] in faults:
					out.append("%d. gün: birlikte gelmeyen arızalar: %s" % [i + 1, ", ".join(pair)])
		if int(day.get("choices", 0)) < 2 or int(day.get("choices", 0)) > SHAPES.size():
			out.append("%d. gün: seçenek sayısı geçersiz" % (i + 1))
		if int(day.get("nuts", 0)) < NUTS.x or int(day.get("nuts", 0)) > NUTS.y:
			out.append("%d. gün: bijon sayısı geçersiz" % (i + 1))
		if int(day.get("bolts", 0)) < BOLTS.x or int(day.get("bolts", 0)) > BOLTS.y:
			out.append("%d. gün: cıvata sayısı geçersiz" % (i + 1))
	for name in FAULT_ORDER + VEHICLE_ORDER:
		if not seen.has(name):
			out.append("günlerde hiç gelmiyor: %s" % name)
	if ENDLESS_CHOICES.x < 2 or ENDLESS_CHOICES.y > SHAPES.size() or ENDLESS_FAULTS.x < 1 or ENDLESS_FAULTS.y > 2:
		out.append("sonsuz mod ayarları geçersiz")
	return out


## Günün bilgisi; sonsuzda ziyaretler boştur (is_emri.gd visit her müşteride rastgele seçer)
static func day_info(index: int, endless: bool) -> Dictionary:
	if not endless:
		return DAYS[clampi(index, 0, DAYS.size() - 1)]
	return {"visits": [], "choices": randi_range(ENDLESS_CHOICES.x, ENDLESS_CHOICES.y), "endless": true}
