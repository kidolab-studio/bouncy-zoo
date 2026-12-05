extends RefCounted
# Hayvan Kuaförü ayarları (tek yer). Oyunun kendisi ve testler bunu preload eder.
# Saçla ilgili bütün uzunluklar ve uzaklıklar kafa tuvalinin biriminde (256'lık tuval; sac.gd bu tuvalde çizer).

## Adımın etki türü: SCRUB aleti saçın üstünde gezdir (şampuan köpürtür, havlu kurular, boya fırçası boyar), SPRAY
## püskürt (duş köpüğü durular), COMB tarağı düğümün üstünde gezdir (düğüm çözülür), CUT makası kesik çizginin
## dışındaki saçın üstünden geçir (tutam çizgiden kesilir), TAP yere dokun (koltuğun pedalı), PLACE parçayı başın
## tepesine bırak (toka), DAB aletin ucunu noktaya değdir (oje tırnağa), BLOW fönü saçın üstünde gezdir (ıslak tutamlar
## kurur ve kabarır), HOLD aleti tutamın üstünde tut (maşa: gösterge dolunca tutam kıvrılır), STICK aksesuarı başa bırak
## (serbest süsleme).
enum Kind { SCRUB, SPRAY, COMB, CUT, TAP, PLACE, DAB, BLOW, HOLD, STICK }

## Müşteriler bu hayvanlar arasından seçilir; hayvan verisi hayvanlar/<ad>.tres
const ANIMALS: Array[String] = ["kedi", "kopek", "tavsan", "inek", "maymun", "fare", "ayi", "sincap", "panda", "kus"]
## Saçın kafadaki yeri (256'lık tuvalde): center kafa dairesinin ortası, radius yarıçapı, span tutamların kökünün
## açı aralığı (derece; -90 tam tepe), count tutam sayısı. Yazılmayan değer HAIR_DEFAULT'tan.
const HAIR_DEFAULT := {"center": Vector2(128, 134), "radius": 64.0, "span": Vector2(-158, -22), "count": 9}
const HAIR := {
	"tavsan": {"center": Vector2(128, 136), "radius": 58.0, "span": Vector2(-150, -30)},
	"fare": {"center": Vector2(128, 140), "radius": 60.0, "span": Vector2(-150, -30)},
	"kus": {"center": Vector2(128, 140), "radius": 62.0, "count": 7},
	"inek": {"span": Vector2(-150, -30)},
}

## Saç renkleri: açık, ana, koyu (sac.gd tutamları bu renklerle gölgeler). İlk üçü doğal renkler (müşteri bunlardan
## biriyle gelir); boyada bütün renkler (COLOR_ORDER) seçenektir, istenen renk saçın şimdiki renginden farklıdır.
const HAIR_COLORS := {
	"sari": [Color("fff0a0"), Color("ffcc33"), Color("d99a16")],
	"kahve": [Color("e0b48a"), Color("a8703f"), Color("774a24")],
	"kizil": [Color("ffc89a"), Color("f07a32"), Color("c0521c")],
	"pembe": [Color("ffd0e4"), Color("ff7ab0"), Color("d94c86")],
	"mavi": [Color("bfe4ff"), Color("4fa8ff"), Color("2a6fc0")],
	"mor": [Color("dcc8ff"), Color("a070f0"), Color("7448c8")],
}
const NATURAL_COLORS: Array[String] = ["sari", "kahve", "kizil"]
const COLOR_ORDER: Array[String] = ["sari", "kahve", "kizil", "pembe", "mavi", "mor"]
## Boyada istenen renk çoğunlukla bunlardan (eğlenceli renkler); doğal renge boyama da olur
const DYE_FAVORITES: Array[String] = ["pembe", "mavi", "mor"]
## Toka şekilleri (gorseller/toka_<şekil>.svg); toka saçı tepede topuz yapar
const CLIP_SHAPES: Array[String] = ["yildiz", "kalp", "cicek", "kelebek"]
## Oje renkleri (tırnak; gorseller/oje_<renk>.svg ve svg_uret.py NAIL aynı)
const NAIL_COLORS := {
	"kirmizi": Color("ff4d6a"), "pembe": Color("ff7ab0"), "mor": Color("a070f0"),
	"mavi": Color("4fa8ff"), "yesil": Color("4cc24c"), "turuncu": Color("ff8a3d"),
}
const NAIL_ORDER: Array[String] = ["kirmizi", "pembe", "mor", "mavi", "yesil", "turuncu"]
## Patinin rengi (tırnak hizmetinde önlüğün önünde görünür; hayvanın tüyü)
const PAW_COLORS := {
	"kedi": Color("f5a443"), "kopek": Color("d9a066"), "tavsan": Color("f6f0f8"), "inek": Color("ffffff"),
	"maymun": Color("a8703f"), "fare": Color("bdb7d6"), "ayi": Color("a8703f"), "sincap": Color("d98a3f"),
	"panda": Color("3a3450"), "kus": Color("5bb0f0"),
}

## Saç uzunlukları: tutamın ucunun kafanın ortasından uzaklığı (kafa yarıçapının katı). Kesimde müşteri uzun saçla
## gelir, saçta LENGTHS'ten birinin kesik çizgisi çıkar (balonda o boy); kesim yoksa saç "orta" boydadır.
const LONG := 2.0
const LENGTHS := {"kisa": 1.3, "orta": 1.55}
const LENGTH_ORDER: Array[String] = ["kisa", "orta"]

## Serbest süslemede raftaki aksesuarlar (gorseller/aksesuar_<ad>.svg); size: başın üstündeki genişliği (tuval birimi)
const ACCESSORIES := {
	"aksesuar_fiyonk": {"size": 70.0},
	"aksesuar_sapka": {"size": 82.0},
	"aksesuar_gozluk": {"size": 104.0},
	"aksesuar_tac": {"size": 76.0},
	"aksesuar_cicek": {"size": 58.0},
}
const ACCESSORY_ORDER: Array[String] = ["aksesuar_fiyonk", "aksesuar_sapka", "aksesuar_gozluk", "aksesuar_tac", "aksesuar_cicek"]

## Aletler. kind: etki türü; tip: görselin uç noktası (genişlik / yüksekliğe oran; gorseller/svg_uret.py çalıştırınca
## yazdırır); width: parmaktaki aletin genişliği (müşteri boyuna oran); loop: hareket ettikçe çalan döngü sesi (sesler.gd
## LOOPS); icon: raftaki simgenin büyütmesi.
const TOOLS := {
	"sampuan": {"kind": Kind.SCRUB, "tip": Vector2(0.2364, 0.7636), "width": 0.42, "loop": "sunger", "icon": 1.1},
	"dus": {"kind": Kind.SPRAY, "tip": Vector2(0.2622, 0.7378), "width": 0.42, "loop": "su", "icon": 1.1},
	"havlu": {"kind": Kind.SCRUB, "tip": Vector2(0.5, 0.5), "width": 0.34, "loop": "bez"},
	"tarak": {"kind": Kind.COMB, "tip": Vector2(0.5, 0.6), "width": 0.38, "loop": "tarak"},
	"makas": {"kind": Kind.CUT, "tip": Vector2(0.2557, 0.7443), "width": 0.38, "icon": 1.1},
	"fon": {"kind": Kind.BLOW, "tip": Vector2(0.2429, 0.7571), "width": 0.42, "loop": "fon", "icon": 1.1},
	"masa": {"kind": Kind.HOLD, "tip": Vector2(0.2622, 0.7378), "width": 0.42, "icon": 1.1},
}
const ACCESSORY_TOOL := {"kind": Kind.STICK, "tip": Vector2(0.5, 0.5), "width": 0.22}
## Seçim aletleri (adlarından bulunur: tool_info): boya_<renk> saçı boyar, toka_<şekil> tepeye takılır, oje_<renk>
## tırnağı boyar
const DYE_TOOL := {"kind": Kind.SCRUB, "tip": Vector2(0.2429, 0.7571), "width": 0.38, "loop": "bez", "icon": 1.1}
const CLIP_TOOL := {"kind": Kind.PLACE, "tip": Vector2(0.5, 0.5), "width": 0.22}
const NAIL_TOOL := {"kind": Kind.DAB, "tip": Vector2(0.2429, 0.7571), "width": 0.3, "icon": 1.1}

## Hizmetler: her biri sırayla adımlar. Her adım: kind, tool (rafta o adımın tek aleti; "" raf boş) ya da choice +
## prefix (seçim: rafta doğrusu ve çeldiriciler, hiçbiri parlamaz; doğrusu randevunun o alanı: dye → boya_<renk>,
## clip → toka_<şekil>, nail → oje_<renk>), target (sac.gd ve oyun bunları tanır). Ziyaretin başında koltuğun pedalı
## (CHAIR_STEP), sonunda süsleme (STICK) randevu.gd steps ile kendiliğinden eklenir.
##   yikama: saçtaki toz lekeleri şampuanla köpürür ("dirt"), duşla durulanır ("foam"), havluyla kurulanır ("wet").
##   dugum: düğümlü tutamlar tarakla çözülür ("knots").
##   kesim: uzun tutamlar makasla kesik çizgiden kesilir ("cut").
##   fon: duşla tutamlar ıslanır ve sarkar ("soak"), fönle kurur ve kabarır ("dry").
##   bukle: işaretli tutamlara maşa tutulur, tutam kıvrılır ("curls"; desen PATTERNS, işaretsize tutunca nazik "hayır").
##   boya: tutamlar balondaki renkteki fırçayla boyanır ("dye"; renk köpüğü kalır), duşla durulanır, havluyla kurulanır.
##   toka: balondaki şekildeki toka başın tepesine takılır ("clip"; saç topuz olur).
##   tirnak: patideki her tırnağa balondaki renkteki oje değdirilir ("nails"; sayma: NAILS).
const SERVICES := {
	"yikama": {"steps": [
		{"kind": Kind.SCRUB, "tool": "sampuan", "target": "dirt"},
		{"kind": Kind.SPRAY, "tool": "dus", "target": "foam"},
		{"kind": Kind.SCRUB, "tool": "havlu", "target": "wet"},
	]},
	"dugum": {"steps": [
		{"kind": Kind.COMB, "tool": "tarak", "target": "knots"},
	]},
	"kesim": {"steps": [
		{"kind": Kind.CUT, "tool": "makas", "target": "cut"},
	]},
	"fon": {"steps": [
		{"kind": Kind.SPRAY, "tool": "dus", "target": "soak"},
		{"kind": Kind.BLOW, "tool": "fon", "target": "dry"},
	]},
	"bukle": {"steps": [
		{"kind": Kind.HOLD, "tool": "masa", "target": "curls"},
	]},
	"boya": {"steps": [
		{"kind": Kind.SCRUB, "choice": "dye", "prefix": "boya_", "target": "dye"},
		{"kind": Kind.SPRAY, "tool": "dus", "target": "foam"},
		{"kind": Kind.SCRUB, "tool": "havlu", "target": "wet"},
	]},
	"toka": {"steps": [
		{"kind": Kind.PLACE, "choice": "clip", "prefix": "toka_", "target": "clip"},
	]},
	"tirnak": {"steps": [
		{"kind": Kind.DAB, "choice": "nail", "prefix": "oje_", "target": "nails"},
	]},
}
const SERVICE_ORDER: Array[String] = ["yikama", "dugum", "kesim", "boya", "fon", "bukle", "toka", "tirnak"]
const CHAIR_STEP := {"kind": Kind.TAP, "tool": "", "target": "chair"}
const TARGETS: Array[String] = ["dirt", "foam", "wet", "knots", "cut", "dye", "soak", "dry", "curls", "clip", "nails", "chair", "style"]
## Seçim adımında raftaki seçenek sayısı (doğrusu dahil; günler DAYS "choices" ile verir, en çok CLIP_SHAPES kadar)
const CHOICES := Vector2i(2, 4)

## Günler (bölümler): her gün DAY_CUSTOMERS müşteri sırayla gelir. visits: her müşterinin hizmetleri (SERVICE_ORDER
## sırasıyla yazılır); choices: seçim adımında raftaki seçenek sayısı; knots / nails: düğüm ve tırnak sayısının üst
## sınırı (alt sınır KNOTS.x / NAILS.x); patterns: bukle desenleri. 1. gün yalnızca yıkama, düğüm ve kesim, tek
## hizmet, iki seçenek; yeni hizmet ilk geldiği gün tek başına gelir (boya 2., toka 3., fön 4., tırnak 5., bukle 6.
## gün); seçenekler 2'den 4'e, düğüm ve tırnaklar 5'e çıkar, desenler AB'den AAB / ABB'ye uzar; 6. günden sonra bir
## ziyarette 2, 9. günden sonra 3 hizmet.
const DAY_CUSTOMERS := 3
const DAYS: Array[Dictionary] = [
	{"visits": [["yikama"], ["dugum"], ["kesim"]], "choices": 2, "knots": 2, "nails": 3, "patterns": ["AB"]},
	{"visits": [["boya"], ["yikama"], ["kesim"]], "choices": 2, "knots": 3, "nails": 3, "patterns": ["AB"]},
	{"visits": [["toka"], ["dugum"], ["boya"]], "choices": 2, "knots": 3, "nails": 3, "patterns": ["AB"]},
	{"visits": [["fon"], ["toka"], ["kesim"]], "choices": 3, "knots": 3, "nails": 3, "patterns": ["AB"]},
	{"visits": [["tirnak"], ["fon"], ["dugum"]], "choices": 3, "knots": 4, "nails": 3, "patterns": ["AB"]},
	{"visits": [["bukle"], ["tirnak"], ["boya"]], "choices": 3, "knots": 4, "nails": 4, "patterns": ["AB", "BA"]},
	{"visits": [["kesim", "fon"], ["yikama", "toka"], ["bukle"]], "choices": 3, "knots": 4, "nails": 4, "patterns": ["AB", "BA"]},
	{"visits": [["dugum", "boya"], ["fon", "bukle"], ["kesim", "tirnak"]], "choices": 3, "knots": 4, "nails": 4, "patterns": ["AB", "BA", "AAB"]},
	{"visits": [["yikama", "bukle"], ["boya", "toka"], ["dugum", "tirnak"]], "choices": 4, "knots": 5, "nails": 4, "patterns": ["AB", "AAB", "ABB"]},
	{"visits": [["yikama", "kesim", "toka"], ["dugum", "fon", "bukle"], ["boya", "fon", "tirnak"]], "choices": 4, "knots": 5, "nails": 5, "patterns": ["AAB", "ABB", "BAA"]},
	{"visits": [["dugum", "kesim", "boya"], ["yikama", "bukle", "toka"], ["kesim", "fon", "tirnak"]], "choices": 4, "knots": 5, "nails": 5, "patterns": ["AB", "AAB", "ABB", "BAA"]},
	{"visits": [["yikama", "dugum", "kesim"], ["boya", "fon", "bukle"], ["kesim", "toka", "tirnak"]], "choices": 4, "knots": 5, "nails": 5, "patterns": ["AB", "BA", "AAB", "ABB", "BAA"]},
]
## Sonsuz kuaför (oyun bittikten sonra): her ziyarette rastgele ENDLESS_SERVICES kadar hizmet, ENDLESS_CHOICES seçenek;
## düğüm ve tırnak sayısı KNOTS / NAILS aralığında, bütün desenler
const ENDLESS_SERVICES := Vector2i(2, 3)
const ENDLESS_CHOICES := Vector2i(3, 4)

## Saçtaki toz lekesi sayısı (yıkama) ve düğüm sayısı (sayma: 2-5)
const DIRT := Vector2i(3, 5)
const KNOTS := Vector2i(2, 5)
## Patideki tırnak sayısı (sayma: 3-5)
const NAILS := Vector2i(3, 5)
## Bukle desenleri: tutam i'nin harfi desen[i % boy]; "B" kıvrılır, "A" düz kalır (balonda ve tutamların dibindeki
## işaretlerde görünür)
const PATTERNS: Array[String] = ["AB", "BA", "AAB", "ABB", "BAA"]

## SCRUB / SPRAY: bir lekenin bir aşamayı bitirmesi için aletin onun üstünde alması gereken yol ve aletin lekeyi
## etkilediği uzaklık (tuval birimi; cömert)
const SPOT_PATH := 240.0
const SPOT_REACH := 46.0
## COMB: bir düğümün çözülmesi için tarağın onun üstünde alması gereken yol ve uzaklık (tuval birimi)
const KNOT_PATH := 260.0
const KNOT_REACH := 44.0
## Boya: bir tutamın boyanması için fırçanın onun üstünde alması gereken yol (tuval birimi)
const DYE_PATH := 150.0
## Fön: duşla bir tutamın ıslanması ve fönle kuruması için aletin onun üstünde alması gereken yol (tuval birimi)
const SOAK_PATH := 90.0
const DRY_PATH := 130.0
## HOLD: maşa tutamın kıvrılacağı yere bu kadar yakın tutulur (tuval birimi), bu kadar sürede tutam kıvrılır (sn)
const CURL_REACH := 34.0
const CURL_HOLD := 0.8
## PLACE: toka başın tepesine bu uzaklıkta bırakılırsa takılır (kafa yarıçapının katı)
const CLIP_REACH := 0.95
## DAB: ojenin ucu tırnağa bu kadar yakınsa tırnak boyanır (müşteri boyunun katı)
const NAIL_REACH := 0.09
## CUT: makasın ucu tutamın kesilecek parçasına bu kadar yakın geçince tutam kesilir (tuval birimi)
const CUT_REACH := 20.0
## Koltuk: pedala kaç kez basınca yukarı çıkar; çıktığı yükseklik (müşteri boyunun katı)
const PEDAL_TAPS := 3
const CHAIR_LIFT := 0.16
## STICK: aksesuar kafanın ortasından bu uzaklığın içine bırakılırsa yapışır (kafa yarıçapının katı); parmak
## kalkmadan bu kadar durursa da yapışır (sn)
const STICK_REACH := 1.7
const PLACE_HOLD := 0.45
## Serbest süslemede başa en fazla bu kadar aksesuar konur
const MAX_ACCESSORIES := 8
## Bir harekette en fazla bu kadar yol sayılır (parmak sıçrarsa adım birden bitmesin; ekran pikseli)
const MAX_STEP := 90.0

## Hiç dokunulmazsa sırası gelen alet kıpırdar / balon parlar (sn)
const HINT_DELAY := 6.0
## Müşteri kapıdan koltuğa yürür / aynaya baktıktan sonra sevinir / çıkışa yürür (sn)
const WALK_IN_TIME := 1.3
const CELEBRATION_TIME := 2.0
const WALK_OUT_TIME := 1.4
## Fotoğraf duvarında bu kadar portre (son müşteriler; aynanın sağında alt alta)
const WALL_SLOTS := 3
## Gün sonu kutlaması (sonra yeni gün)
const DAY_END_TIME := 2.6
## Son günden sonraki büyük kutlama (sonra OyunBitti)
const FINALE_TIME := 5.0


## Yerleşim (oyun ve testler aynı hesabı kullanır). screen: görünen alan, area: tasarım alanı (ortadaki 1280x720),
## right_pad: sağ kenar payı (güvenli alan), back: geri düğmesinin yeri. Zemin ekranın altında boydan boya; koltuk
## ortanın biraz solunda (balon müşterinin solunda, raf sağ kenarda, albüm düğmesinin altından); ayna düğmesi koltuğun
## sağ altında; fotoğraf duvarı duvar aynasıyla raf arasında (arka_plan.gd'deki ayna ve lambri hesabıyla aynı).
static func layout(screen: Vector2, area: Rect2, right_pad: float, back: Rect2) -> Dictionary:
	var floor_y := area.end.y - clampf(area.size.y * 0.11, 64.0, 84.0)
	var customer := clampf(area.size.y * 0.56, 340.0, 420.0)
	var r := clampf(area.size.y * 0.092, 58.0, 70.0)
	var album_r := back.size.x * 0.56
	var album_at := Vector2(screen.x - right_pad - album_r - 6.0, back.get_center().y)
	var tray_top := maxf(area.position.y + 30.0, album_at.y + album_r + 16.0)
	var tray_x := screen.x - right_pad - r - 14.0
	var tray_left := tray_x - r - 26.0
	var mirror_r := clampf(area.size.y * 0.085, 56.0, 64.0)
	# Koltuk: alanın ortasından biraz sağda, ama sağdaki raf ve ayna düğmesi sığsın
	var chair_x := minf(area.get_center().x + 60.0, tray_left - mirror_r * 2.0 - 30.0 - customer * 0.36)
	# Oturma yeri: müşterinin ayakları (tuvalin altı) oturağın üstünde
	var seat_y := floor_y - customer * 0.42
	# Gün yıldızları: üstte, geri düğmesinin hizasında, ekranın ortasında (geri düğmesine ve sağ kenara değmez)
	var stars_left := back.end.x + 40.0
	var stars_right := album_at.x - album_r - 30.0
	var stars_width := minf(stars_right - stars_left - 30.0, 560.0)
	var stars_x := clampf(screen.x / 2.0, stars_left + stars_width / 2.0, stars_right - stars_width / 2.0)
	# Fotoğraf duvarı: duvar aynasının çerçevesinin sağında, rafın solunda; ayna düğmesinin ve lambrinin üstünde
	var mirror_pos := Vector2(chair_x + customer * 0.36 + mirror_r + 24.0, floor_y - mirror_r - 18.0)
	var wainscot := floor_y - clampf((floor_y - area.position.y) * 0.2, 80.0, 120.0)
	var wall_left := chair_x + clampf(area.size.x * 0.27, 300.0, 360.0) / 2.0 + 16.0 + 20.0
	var wall_top := back.end.y + 30.0
	var wall_bottom := minf(wainscot - 16.0, mirror_pos.y - mirror_r - 24.0)
	return {
		"album_at": album_at, "album_radius": album_r,
		"wall": Rect2(wall_left, wall_top, tray_left - 16.0 - wall_left, wall_bottom - wall_top),
		"stars_center": Vector2(stars_x, back.get_center().y), "stars_width": stars_width,
		"floor_y": floor_y,
		"customer": customer,
		"chair_x": chair_x,
		"seat_y": seat_y,
		"chair_lift": customer * CHAIR_LIFT,
		"mirror": mirror_pos,
		"mirror_radius": mirror_r,
		"tray_center": Vector2(tray_x, (tray_top + area.end.y - 30.0) / 2.0), "tray_radius": r,
		"tray_height": area.end.y - 30.0 - tray_top,
		"door_left": area.position.x,
	}


static func animal(id: String) -> SalonAnimalData:
	return load("res://oyunlar/hayvan_kuaforu/hayvanlar/%s.tres" % id) as SalonAnimalData


static func texture(id: String) -> Texture2D:
	return load("res://oyunlar/hayvan_kuaforu/gorseller/%s.svg" % id) as Texture2D


## Hayvanın saç yeri (HAIR_DEFAULT + HAIR)
static func hair_info(id: String) -> Dictionary:
	var info := HAIR_DEFAULT.duplicate()
	info.merge(HAIR.get(id, {}), true)
	return info


## Aletin bilgisi (aksesuarlar ve seçenekler adlarından)
static func tool_info(id: String) -> Dictionary:
	if id.begins_with("aksesuar_"):
		return ACCESSORY_TOOL
	if id.begins_with("boya_"):
		return DYE_TOOL
	if id.begins_with("toka_"):
		return CLIP_TOOL
	if id.begins_with("oje_"):
		return NAIL_TOOL
	return TOOLS[id]


## Seçim adımında seçeneklerin değerleri
static func choice_values(choice: String) -> Array[String]:
	match choice:
		"dye":
			return COLOR_ORDER
		"clip":
			return CLIP_SHAPES
		"nail":
			return NAIL_ORDER
	return []


## Günün bilgisi (randevu.gd make bunu kullanır); sonsuzda rastgele seçenek sayısı, en geniş sınırlar
static func day_info(index: int, endless: bool) -> Dictionary:
	if not endless:
		return DAYS[clampi(index, 0, DAYS.size() - 1)]
	return {"visits": [], "choices": randi_range(ENDLESS_CHOICES.x, ENDLESS_CHOICES.y), "knots": KNOTS.y, "nails": NAILS.y,
		"patterns": PATTERNS, "endless": true}


## Tablodaki hataları bulur (oyun açılırken ve testlerde çalışır)
static func problems() -> PackedStringArray:
	var out := PackedStringArray()
	for id in ANIMALS:
		if not ResourceLoader.exists("res://oyunlar/hayvan_kuaforu/hayvanlar/%s.tres" % id):
			out.append("hayvan verisi yok: %s" % id)
		var info := hair_info(id)
		if int(info["count"]) < 3 or float(info["span"].x) >= float(info["span"].y):
			out.append("%s: saç yeri geçersiz" % id)
	for id in HAIR:
		if not id in ANIMALS:
			out.append("HAIR: bilinmeyen hayvan: %s" % id)
	var images: Array[String] = []
	images.append_array(TOOLS.keys())
	images.append_array(ACCESSORY_ORDER)
	for service in SERVICE_ORDER:
		images.append("hizmet_" + service)
	for color in COLOR_ORDER:
		images.append("boya_" + color)
		if not HAIR_COLORS.has(color):
			out.append("COLOR_ORDER: tanımsız renk: %s" % color)
	for shape in CLIP_SHAPES:
		images.append("toka_" + shape)
	for color in NAIL_ORDER:
		images.append("oje_" + color)
		if not NAIL_COLORS.has(color):
			out.append("NAIL_ORDER: tanımsız oje: %s" % color)
	for i in DAYS.size():
		var day: Dictionary = DAYS[i]
		var visits: Array = day["visits"]
		if visits.size() != DAY_CUSTOMERS:
			out.append("%d. gün: %d müşteri olmalı" % [i + 1, DAY_CUSTOMERS])
		for visit: Array in visits:
			var sorted := visit.duplicate()
			sorted.sort_custom(func(a: String, b: String) -> bool: return SERVICE_ORDER.find(a) < SERVICE_ORDER.find(b))
			if visit.is_empty() or visit != sorted or visit.any(func(v: String) -> bool: return not v in SERVICE_ORDER):
				out.append("%d. gün: hizmetler geçersiz ya da sırasız: %s" % [i + 1, visit])
		if int(day["choices"]) < CHOICES.x or int(day["choices"]) > CHOICES.y:
			out.append("%d. gün: seçenek sayısı geçersiz" % (i + 1))
		if int(day["knots"]) < KNOTS.x or int(day["knots"]) > KNOTS.y or int(day["nails"]) < NAILS.x or int(day["nails"]) > NAILS.y:
			out.append("%d. gün: düğüm / tırnak sayısı geçersiz" % (i + 1))
		for pattern: String in day["patterns"]:
			if not pattern in PATTERNS:
				out.append("%d. gün: bilinmeyen desen: %s" % [i + 1, pattern])
	if ENDLESS_CHOICES.x < CHOICES.x or ENDLESS_CHOICES.y > CHOICES.y or ENDLESS_SERVICES.x < 1 or ENDLESS_SERVICES.y > SERVICE_ORDER.size():
		out.append("sonsuz kuaför ayarları geçersiz")
	if CHOICES.y > CLIP_SHAPES.size():
		out.append("CHOICES: en çok %d seçenek olabilir" % CLIP_SHAPES.size())
	for pattern in PATTERNS:
		if not ("A" in pattern and "B" in pattern) or pattern.replace("A", "").replace("B", "") != "":
			out.append("bukle deseni geçersiz: %s" % pattern)
	for id in ANIMALS:
		if not PAW_COLORS.has(id):
			out.append("patinin rengi yok: %s" % id)
	for id in images:
		if not ResourceLoader.exists("res://oyunlar/hayvan_kuaforu/gorseller/%s.svg" % id):
			out.append("görsel yok: %s" % id)
	for id in ACCESSORY_ORDER:
		if not ACCESSORIES.has(id):
			out.append("ACCESSORY_ORDER: tanımsız aksesuar: %s" % id)
	for color in NATURAL_COLORS:
		if not HAIR_COLORS.has(color):
			out.append("doğal renk HAIR_COLORS'ta yok: %s" % color)
	for name in LENGTH_ORDER:
		if not LENGTHS.has(name) or float(LENGTHS[name]) >= LONG:
			out.append("saç boyu geçersiz: %s" % name)
	for name in SERVICE_ORDER:
		if not SERVICES.has(name):
			out.append("SERVICE_ORDER: tanımsız hizmet: %s" % name)
			continue
		for s: Dictionary in SERVICES[name]["steps"]:
			var tool: String = s.get("tool", "")
			if s.has("choice"):
				var values := choice_values(s["choice"])
				if values.size() < CHOICES.y:
					out.append("%s: seçim değeri az: %s" % [name, s["choice"]])
				elif tool_info(s["prefix"] + values[0])["kind"] != s["kind"]:
					out.append("%s: %s seçeneklerinin türü adımla uyuşmuyor" % [name, s["prefix"]])
			elif tool != "" and not TOOLS.has(tool):
				out.append("%s: alet TOOLS'ta yok: %s" % [name, tool])
			elif tool != "" and TOOLS[tool]["kind"] != s["kind"]:
				out.append("%s: %s aletinin türü adımla uyuşmuyor" % [name, tool])
			if not s.get("target", "") in TARGETS:
				out.append("%s: bilinmeyen hedef: %s" % [name, s.get("target", "")])
	return out
