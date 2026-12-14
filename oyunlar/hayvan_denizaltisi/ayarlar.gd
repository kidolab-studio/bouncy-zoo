extends RefCounted
# Hayvan Denizaltısı ayarları (tek yer): hayvanlar, deniz canlıları, görevler ve adımları, sürüş, eşikler, süreler ve
# dünyanın (liman ve deniz) yerleşimi. Sahneden bağımsızdır; testler de bunu kullanır. Görevi gorev.gd üretir.
#
# Dünya: limandan denizin dibine uzanan tek, uzun sahne (genişliği ekran kadar). y = 0 limanın göründüğü ekranın
# tepesi; aşağısı deniz. Dalışta kamera denizaltıyı izleyerek aşağı kayar (camera: dünyanın ekranın tepesindeki yeri).

## Adım türleri: BOARD (kaptanı denizaltının kapağına sürükle), CHOOSE (iskeledeki raftan görevin aletini denizaltıya
## sürükle), DIVE (dalış düğmesine dokun), STEER (denizaltıyı parmakla görev yerine sür), CUT (ağın düğümlerine dokun:
## makas keser), GRAB (nesneye dokun: kıskaç alır, sepete koyar; "net": düşen ağ, "litter": dipteki çöplerin hepsi tek
## tek), LIGHT (feneri parmakla gezdir: karanlıktaki ışıltıların hepsini bul), PART (yosun öbeklerine dokun: kıskaç
## aralar, arkasında saklanan yavru çıkar), LEAD (arkandan gelen yavruyu denizaltıyla kendi annesine götür), DIG (kum
## yığınlarına dokun: kıskaç kazar, sandık çıkar), INFLATE (balona basılı tut: şişer, sandık yükselir), PLANT (kumdaki
## yavru mercanları aynı renkteki yuvalara sürükle)
enum Kind { BOARD, CHOOSE, DIVE, STEER, CUT, GRAB, LIGHT, PART, LEAD, DIG, INFLATE, PLANT }

## Kaptanlar (Hayvanları Besle'deki 10 hayvan; çizimler gorseller/hayvanlar/, veri hayvanlar/<ad>.tres)
const ANIMALS: Array[String] = ["kedi", "kopek", "tavsan", "inek", "maymun", "fare", "ayi", "sincap", "panda", "kus"]
## Deniz canlıları (görseli gorseller/canli_<ad>.svg; sesi sesler/<ses>.wav; boy: hayvan boyunun katı)
const CREATURES := {
	"kaplumbaga": {"voice": "vik", "size": 0.95},
	"yunus": {"voice": "cik", "size": 1.0},
	"ahtapot": {"voice": "bulu", "size": 0.9},
	"balina": {"voice": "uuu", "size": 1.05},
	"fok": {"voice": "ork", "size": 0.95},
	"yengec": {"voice": "tikir", "size": 0.75},
	"denizati": {"voice": "piti", "size": 0.8},
	"denizanasi": {"voice": "bulu", "size": 0.7},
	"denizyildizi": {"voice": "piti", "size": 0.62},
	"kirpi": {"voice": "pop", "size": 0.62},
	"vatoz": {"voice": "uuu", "size": 0.95},
	"fener": {"voice": "isilti", "size": 0.66},
}
## Keşif albümü: dalışta yanından geçen canlıların fotoğrafı (album.gd; sırası albümdeki sıra)
const ALBUM: Array[String] = ["kaplumbaga", "yunus", "ahtapot", "balina", "fok", "yengec", "denizati", "denizanasi",
	"denizyildizi", "kirpi", "vatoz", "fener"]
## Geçen canlının hızı (px/sn) ve boyu (görev canlısının boyuna göre)
const PASSER_SPEED := 70.0
const PASSER_SIZE := 0.62
## Kabuk ipindeki hatıralar (görev türü başına bir çeşit; kabuk_rafi.gd) ve ipte en çok kaç tane
const KEEPSAKES: Array[String] = ["ag", "cop", "magara", "yavru", "sandik", "mercan"]
const SHELF_MAX := 8
## Kaybolan yavru görevinin yavruları (anneleri aynı türün büyüğü)
const BABIES: Array[String] = ["yunus", "balina", "fok"]
## Aletler (görseli gorseller/alet_<ad>.svg): makas (ağ), kıskaç (çöp), fener (karanlık mağara), balon (batık sandık)
const TOOLS: Array[String] = ["makas", "kiskac", "fener", "balon"]
## Dipteki çöp türleri (görseli gorseller/cop_<ad>.svg)
const LITTER: Array[String] = ["sise", "kutu", "terlik"]

## Liman adımları (her dalışta): bin, (alet seçimi açıksa aleti tak), dal, görev yerine sür
const DOCK_STEPS: Array[Dictionary] = [
	{"kind": Kind.BOARD, "target": "hatch"},
	{"kind": Kind.CHOOSE, "target": "tool"},
	{"kind": Kind.DIVE, "target": "dive"},
	{"kind": Kind.STEER, "target": "site"},
]
## Görevler: görevi veren canlı (creature; boşsa BABIES'ten biri), gereken alet (tool; boşsa alet seçimi yok), görev
## yerindeki adımlar (steps), karanlık mı (dark), balonda sayı noktaları var mı (dots). target: "knots" (ağın düğümleri), "net" (yere
## düşen ağ), "litter" (dipteki çöpler). Görevin sayısı (count: düğüm / çöp) balonda nokta olarak görünür.
const MISSIONS := {
	"ag": {"creature": "kaplumbaga", "tool": "makas", "steps": [
		{"kind": Kind.CUT, "target": "knots"},
		{"kind": Kind.GRAB, "target": "net"},
	]},
	"cop": {"creature": "yunus", "tool": "kiskac", "steps": [
		{"kind": Kind.GRAB, "target": "litter"},
	]},
	"magara": {"creature": "ahtapot", "tool": "fener", "dark": true, "steps": [
		{"kind": Kind.LIGHT, "target": "glows"},
	]},
	"yavru": {"creature": "", "tool": "", "dots": false, "steps": [
		{"kind": Kind.PART, "target": "weeds"},
		{"kind": Kind.LEAD, "target": "mother"},
	]},
	"sandik": {"creature": "yengec", "tool": "balon", "steps": [
		{"kind": Kind.DIG, "target": "sand"},
		{"kind": Kind.INFLATE, "target": "balloon"},
	]},
	"mercan": {"creature": "denizati", "tool": "", "steps": [
		{"kind": Kind.PLANT, "target": "beds"},
	]},
}
const MISSION_ORDER: Array[String] = ["ag", "cop", "magara", "yavru", "sandik", "mercan"]
## İki görevli dalışlar: aynı görev yerinde iki görev (ilkinin canlısı görevi verir; adımlar sırayla, aletler ikisi de)
const DOUBLE_PAIRS: Array = [["ag", "cop"], ["sandik", "cop"]]
## Şamandıra ipleri: görev yerine giden yol balondaki renkte; ikinci ip (ropes 2) küçük bir sürprize gider
const BUOY_COLORS := {"kirmizi": Color("ff6b6b"), "sari": Color("ffd23f"), "yesil": Color("7fd66b"), "mor": Color("c68bff")}
## Zorluk: görevin sayısı (düğüm / çöp / ışıltı / yığın / mercan) aralığı; tools: raftaki alet sayısı (0: seçim yok,
## denizaltıya görevin aleti kendiliğinden takılır; en çok raftaki yer kadar), mothers: yavru görevindeki anne sayısı
## (2-3), ropes: şamandıra ipi sayısı (1-2), double: iki görevli dalış olasılığı (0-1), current: akıntı var mı
## Günler (bölümler): her gün DAY_DIVES dalış. missions: o gün gelebilecek görevler; new: o gün ilk kez gelen görev
## (günün ilk dalışı olur ve o gün başka görevle birlikte gelmez); level: zorluk. Günün kaptanı bütün gün aynıdır; aynı
## görev arka arkaya gelmez.
const DAY_DIVES := 3
const DAYS: Array[Dictionary] = [
	{"missions": ["ag", "cop"], "new": "ag", "level": {"count": Vector2i(1, 2), "tools": 0, "mothers": 2, "ropes": 1,
		"double": 0.0, "current": false}},
	{"missions": ["ag", "cop", "magara"], "new": "magara", "level": {"count": Vector2i(1, 2), "tools": 2, "mothers": 2,
		"ropes": 1, "double": 0.0, "current": false}},
	{"missions": ["ag", "cop", "magara", "yavru"], "new": "yavru", "level": {"count": Vector2i(1, 3), "tools": 2,
		"mothers": 2, "ropes": 1, "double": 0.0, "current": false}},
	{"missions": ["ag", "cop", "magara", "yavru", "sandik"], "new": "sandik", "level": {"count": Vector2i(1, 3),
		"tools": 2, "mothers": 2, "ropes": 2, "double": 0.0, "current": false}},
	{"missions": ["ag", "cop", "magara", "yavru", "sandik", "mercan"], "new": "mercan", "level": {"count": Vector2i(2, 3),
		"tools": 3, "mothers": 3, "ropes": 2, "double": 0.0, "current": false}},
	{"missions": ["ag", "cop", "magara", "yavru", "sandik", "mercan"], "new": "", "level": {"count": Vector2i(2, 4),
		"tools": 3, "mothers": 3, "ropes": 2, "double": 0.0, "current": false}},
	{"missions": ["ag", "cop", "magara", "yavru", "sandik", "mercan"], "new": "", "level": {"count": Vector2i(2, 4),
		"tools": 3, "mothers": 3, "ropes": 2, "double": 0.0, "current": true}},
	{"missions": ["ag", "cop", "magara", "yavru", "sandik", "mercan"], "new": "", "level": {"count": Vector2i(2, 4),
		"tools": 3, "mothers": 3, "ropes": 2, "double": 0.0, "current": true}},
	{"missions": ["ag", "cop", "magara", "yavru", "sandik", "mercan"], "new": "", "level": {"count": Vector2i(2, 5),
		"tools": 3, "mothers": 3, "ropes": 2, "double": 0.34, "current": true}},
	{"missions": ["ag", "cop", "magara", "yavru", "sandik", "mercan"], "new": "", "level": {"count": Vector2i(3, 5),
		"tools": 3, "mothers": 3, "ropes": 2, "double": 0.34, "current": true}},
	{"missions": ["ag", "cop", "magara", "yavru", "sandik", "mercan"], "new": "", "level": {"count": Vector2i(3, 5),
		"tools": 3, "mothers": 3, "ropes": 2, "double": 0.5, "current": true}},
	{"missions": ["ag", "cop", "magara", "yavru", "sandik", "mercan"], "new": "", "level": {"count": Vector2i(3, 5),
		"tools": 3, "mothers": 3, "ropes": 2, "double": 0.67, "current": true}},
]
## Sonsuz dalış (oyun bittikten sonra): bütün görevler, rastgele zorluk bu aralıklarda
const ENDLESS_LEVEL := {"count": Vector2i(1, 5), "tools": 3, "mothers": 3, "ropes": 2, "double": 0.4, "current": true}
## Testlerde ve tek görev üretiminde kullanılan zorluk (gün seçilmezse)
const LEVEL := {"count": Vector2i(1, 3), "tools": 3, "mothers": 3, "ropes": 2, "double": 0.0, "current": false}
const MAX_COUNT := 5
## Raftaki yer (en çok bu kadar alet)
const SHELF_SLOTS := 3
## Akıntı: denizaltıyı yana iten hız (px/sn; en yüksek hızın küçük bir parçası)
const CURRENT_SPEED := 45.0

## Sürüş: en yüksek hız (px/sn), ivme (px/sn²); parmağa yaklaştıkça yavaşlar (SLOW_RADIUS içinde)
const MAX_SPEED := 520.0
const ACCEL := 1500.0
const SLOW_RADIUS := 160.0
## Görev yerine bu kadar yaklaşınca denizaltı kendiliğinden park eder
const ARRIVE_RADIUS := 230.0
## Kaptanı bırakınca kapağa bu kadar yakınsa biner (px)
const BOARD_REACH := 150.0
## Düğüme / ağa / çöpe dokunma yarıçapı (px)
const KNOT_REACH := 64.0
## Fener: ışık konisinin boyu (px) ve yarım açısı (radyan); bir ışıltı bu kadar süre ışıkta kalınca bulunur (sn);
## ışıltılar burnun önünde bu uzaklık aralığında ve açı aralığında (sağa bakışa göre; eksi yukarı) durur
const BEAM_LENGTH := 600.0
const BEAM_HALF := 0.34
const GLOW_TIME := 0.35
const GLOW_DISTANCE := Vector2(250.0, 500.0)
const GLOW_ANGLE := Vector2(-0.75, 0.3)
## Raftaki aletin boyu (px); denizaltıya bu kadar yakın bırakılınca takılır
const TOOL_SIZE := 104.0
const TOOL_REACH := 140.0
## Yavru görevi: yosun öbeği sayısı ve boyu (px); annenin boyu (yavrunun katı); denizaltı anneye bu kadar yaklaşınca
## yavruyu tanır (px)
const WEEDS := 3
const WEED_HEIGHT := 300.0
const MOTHER_SIZE := 1.3
const MOTHER_REACH := 210.0
## Sandık: balonun dolması için basılı tutma süresi (sn); sandığın yükselişi (px)
const INFLATE_TIME := 1.6
const CHEST_RISE := 300.0
## Çöplerin boyu (hayvan boyunun katı) ve dipte yayıldığı aralık (görev yerine göre x; denizaltının önü)
const LITTER_SIZE := 0.42
const LITTER_SPAN := Vector2(-440.0, -70.0)
## Mercan bahçesi: renkler (sırası biçimi de verir: dallı, beyin, yelpaze, boru, top kümesi), yavru mercanın boyu (px),
## yuvalar arası (görev yerinin altında) ve kumda bekleyen yavrular arası (öbür yanda) uzaklık; yavru yuvaya bu kadar
## yakın bırakılınca oturur (px)
const CORAL_COLORS := {"pembe": Color("ff8fa3"), "mor": Color("c68bff"), "turuncu": Color("ff9f40"),
	"mavi": Color("5ec8f2"), "sari": Color("ffd23f")}
const CORAL_SIZE := 92.0
const BED_GAP := 118.0
const TRAY_GAP := 104.0
const BED_REACH := 95.0

## Deniz dibinin temaları (her dalışta biri; bir günün üç dalışı ayrı temada). water: orta derinliğin ve dibin suyu,
## sand: kumun açık ve koyu tonu, hill: uzaktaki tepeler; gorseller/dip adları: tall: uzun bitkiler, low: kısa bitkiler,
## corals: mercanlar, rocks: küçük kayalar, marks: arkadaki büyük simge (biri seçilir), props: yanındaki küçük eşyalar
const REALMS := {
	"resif": {"water": [Color("3fa9dc"), Color("2a74bd")], "sand": [Color("f8e0ac"), Color("dfb877")], "hill": Color("3c88c6"),
		"tall": ["serit_yesil", "egrelti_pembe", "tuy_kirmizi", "yaprakli_yesil"],
		"low": ["anemon_pembe", "cimen_yesil", "sunger_sari", "uzum_yesil", "anemon_mor"],
		"corals": ["dalli_pembe", "yelpaze_mor", "beyin_turuncu", "boru_mavi", "masa_turkuaz", "yelpaze_sari", "dalli_turuncu", "boru_pembe"],
		"rocks": ["kaya_1", "kaya_2"], "marks": ["kaya_kemer"], "props": []},
	"orman": {"water": [Color("38b3ad"), Color("1d7686")], "sand": [Color("eddca6"), Color("c9a96c")], "hill": Color("2b8f95"),
		"tall": ["yaprakli_yesil", "serit_yesil", "yaprakli_kizil", "egrelti_turkuaz", "kivrik_turkuaz"],
		"low": ["cimen_yesil", "uzum_yesil", "sunger_sari", "kivrik_turkuaz", "anemon_pembe"],
		"corals": ["beyin_yesil", "dalli_turuncu", "yelpaze_sari", "masa_pembe"],
		"rocks": ["kaya_3", "kaya_2"], "marks": ["agac"], "props": []},
	"kalinti": {"water": [Color("4ba3e0"), Color("3468b4")], "sand": [Color("fbeac2"), Color("e0c08c")], "hill": Color("4583c6"),
		"tall": ["serit_yesil", "kivrik_turkuaz", "egrelti_turkuaz", "tuy_mavi"],
		"low": ["cimen_mavi", "uzum_mavi", "anemon_mor", "sunger_mor"],
		"corals": ["yelpaze_kirmizi", "boru_mavi", "dalli_mor", "beyin_turuncu", "masa_pembe"],
		"rocks": ["kaya_2", "kaya_3"], "marks": ["kapi"], "props": ["sutun", "amfora", "sutun_yatik"]},
	"batik": {"water": [Color("3b93c9"), Color("24558f")], "sand": [Color("ecd3a2"), Color("c9a06a")], "hill": Color("2f6fa6"),
		"tall": ["yaprakli_kizil", "serit_yesil", "tuy_kirmizi", "egrelti_pembe"],
		"low": ["cimen_yesil", "anemon_pembe", "sunger_mor", "uzum_yesil"],
		"corals": ["dalli_turuncu", "yelpaze_kirmizi", "boru_pembe", "beyin_yesil", "masa_turkuaz"],
		"rocks": ["kaya_3", "kaya_1"], "marks": ["gemi"], "props": ["capa", "varil", "amfora"]},
	"isilti": {"water": [Color("5a82dc"), Color("453f9e")], "sand": [Color("e6d8f4"), Color("b7a2d8")], "hill": Color("5a5cba"),
		"tall": ["serit_mor", "kivrik_mor", "tuy_mavi", "egrelti_turkuaz"],
		"low": ["mantar_turkuaz", "uzum_mavi", "anemon_mor", "cimen_mavi", "mantar_pembe"],
		"corals": ["boru_mavi", "dalli_mor", "yelpaze_mor", "masa_turkuaz", "dalli_pembe"],
		"rocks": ["kaya_1", "kaya_2"], "marks": ["kristal_mor", "kristal_mavi", "mantar_turkuaz"], "props": ["mantar_pembe", "kristal_mavi", "kristal_mor"]},
}
## Büyük simge olunca bu kadar büyütülen küçük görseller (katı)
const MARK_SIZE := {"kristal_mor": 1.7, "kristal_mavi": 1.7, "mantar_turkuaz": 2.0}
## Kumdaki küçük şeyler, uzakta gezen balık sürüleri ve ikinci ipin sürprizleri (gorseller/dip)
const FLOOR_THINGS := ["kabuk_tarak", "kabuk_salyangoz", "kabuk_kule", "yildiz_turuncu", "yildiz_pembe", "cakil", "kestane"]
const SMALL_FISH := ["balik_sari", "balik_mavi", "balik_pembe", "balik_yesil"]
const SURPRISES := ["inci", "amfora", "sise", "yildiz"]

## Boşta bu kadar kalınca sıradaki adımın yeri parlar (sn)
const HINT_DELAY := 6.0
## Ekranlar arası kararma (sn, yarısı kararır yarısı açılır)
const FADE_TIME := 0.7
const DIVE_TIME := 1.6
const SURFACE_TIME := 2.0
const CELEBRATION_TIME := 2.4
## Gün sonu kutlaması ve final kutlaması (sn)
const DAY_END_TIME := 3.2
const FINALE_TIME := 3.4


static func animal(id: String) -> SubAnimalData:
	return load("res://oyunlar/hayvan_denizaltisi/hayvanlar/%s.tres" % id) as SubAnimalData


## Günün bilgisi (index: 0'dan; sonsuzda bütün görevler, ENDLESS_LEVEL)
static func day_info(index: int, endless: bool = false) -> Dictionary:
	if endless:
		return {"missions": MISSION_ORDER, "new": "", "level": ENDLESS_LEVEL}
	return DAYS[clampi(index, 0, DAYS.size() - 1)]


## Günün iki görevli çiftleri: iki görev de o gün gelebilir, hiçbiri o günün yeni görevi değil
static func day_pairs(info: Dictionary) -> Array:
	return DOUBLE_PAIRS.filter(func(pair: Array) -> bool:
		return pair[0] in info["missions"] and pair[1] in info["missions"] and not info["new"] in pair)


static func texture(id: String) -> Texture2D:
	return load("res://oyunlar/hayvan_denizaltisi/gorseller/%s.svg" % id) as Texture2D


## Deniz dibinin süsü (gorseller/dip)
static func decor(id: String) -> Texture2D:
	return texture("dip/" + id)


## Yerleşim (oyun ve testler aynı hesabı kullanır). screen: görünen alan, area: tasarım alanı (ortadaki 1280x720),
## right_pad: sağ kenar payı (güvenli alan), back: geri düğmesinin yeri, side: görev yeri sağda (1) ya da solda (-1). Değerler dünya koordinatında (kamera 0'da
## ekranla aynı).
## Liman: solda iskele (pier_right: ucu, deck_y: üstü) ve üstünde kaptan; ortada suda yüzen denizaltı (dock_sub);
## yanında dalış düğmesi; sağda sudan başını çıkaran canlı (dock_creature); görev balonu üstte.
## Deniz: water_y yüzey, floor_y dip; görev yeri (site: canlının yeri) dibe yakın, park (park: denizaltının görev
## yerindeki yeri) onun solunda. Kamera en çok camera_max'a iner (dip, tasarım alanının altına yakın görünür).
static func layout(screen: Vector2, area: Rect2, right_pad: float, back: Rect2, side: float = 1.0) -> Dictionary:
	var x0 := area.position.x
	var top := area.position.y
	var water_y := top + 330.0
	var animal_size := clampf(area.size.y * 0.32, 200.0, 240.0)
	var sub := clampf(area.size.x * 0.24, 280.0, 320.0)
	var floor_y := water_y + 1250.0
	var camera_max := floor_y - area.end.y + 100.0
	var site := Vector2(x0 + 640.0 + side * 260.0, floor_y - 190.0)
	var left := right_pad                   # EkranYardimcisi yatayda iki yana aynı boşluğu verir
	var tool_x := maxf(x0 + 70.0, left + 56.0)
	return {
		"water_y": water_y,
		"floor_y": floor_y,
		"camera_max": camera_max,
		"animal": animal_size,
		"sub": sub,
		# Liman
		"pier_right": maxf(x0 + 330.0, tool_x + 280.0),
		"deck_y": water_y - 34.0,
		"captain": Vector2(maxf(x0 + 235.0, back.end.x + 105.0), water_y - 34.0),
		"dock_sub": Vector2(x0 + 600.0, water_y + 6.0),
		# Raf: iskelenin üstünde (kaptan binince açılır); en çok 3 alet
		"tools": [Vector2(tool_x, water_y - 92.0), Vector2(tool_x + 112.0, water_y - 92.0), Vector2(tool_x + 224.0, water_y - 92.0)],
		"dive": Vector2(x0 + 850.0, water_y + 110.0),
		"dive_radius": clampf(area.size.y * 0.088, 58.0, 66.0),
		"dock_creature": Vector2(x0 + 1100.0, water_y + 18.0),
		"bubble": Vector2(x0 + 800.0, maxf(top + 190.0, back.end.y + 112.0)),
		# Üstte günün yıldızları (geri düğmesi hizasında, ortada)
		"stars_center": Vector2(x0 + 640.0, back.get_center().y),
		"stars_width": 560.0,
		# Albüm düğmesi (limanda sağ altta) ve kabuk ipi (gökyüzünde sağ üstte)
		"album_at": Vector2(minf(x0 + 1180.0, screen.x - right_pad - 66.0), area.end.y - 90.0),
		"album_radius": 56.0,
		"keepsakes_from": Vector2(x0 + 985.0, top + 124.0),
		"keepsakes_to": Vector2(minf(x0 + 1235.0, screen.x - right_pad - 14.0), top + 114.0),
		# Yanından geçen canlının yüksekliği (yarı derinlik)
		"passer_y": Vector2(water_y + 450.0, water_y + 740.0),
		"bubble_size": clampf(area.size.y * 0.27, 180.0, 210.0),
		# Deniz
		"dive_to": Vector2(x0 + 600.0, water_y + 300.0),
		# Yavru görevinde annelerin yeri (yarı derinlikte; 2 anne: ilk ve son)
		"mothers": [Vector2(x0 + 230.0, water_y + 620.0), Vector2(x0 + 650.0, water_y + 680.0), Vector2(x0 + 1040.0, water_y + 620.0)],
		"side": side,
		"site": site,
		"park": site + Vector2(-side * sub * 1.05, -10.0),
		# Şamandıra iplerinin başı (dalışın bittiği yerin altı) ve ikinci ipin götürdüğü sürpriz yeri (öbür yanda)
		"rope_start": Vector2(x0 + 600.0, water_y + 380.0),
		"decoy": Vector2(x0 + 640.0 - side * 430.0, floor_y - 210.0),
		# Mercan bahçesi: yuvaların ortası (görev yerinin altı) ve yavru mercanların ortası (öbür yanda); x, görev yerine göre
		"beds_x": side * 20.0,
		"tray_x": -side * 610.0,
		"creature": animal_size * 1.05,
		"bounds": Rect2(Vector2(left + sub * 0.5, water_y + sub * 0.55),
			Vector2(screen.x - right_pad - sub * 0.5 - (left + sub * 0.5), floor_y - sub * 0.28 - (water_y + sub * 0.55))),
	}


## Tablodaki hatalar (açılışta denetlenir)
static func problems() -> Array[String]:
	var out: Array[String] = []
	for id in MISSION_ORDER:
		if not MISSIONS.has(id):
			out.append("görev tanımsız: %s" % id)
			continue
		if MISSIONS[id]["creature"] != "" and not CREATURES.has(MISSIONS[id]["creature"]):
			out.append("%s: canlı tanımsız" % id)
		if (MISSIONS[id]["steps"] as Array).is_empty():
			out.append("%s: adımsız" % id)
		if MISSIONS[id].get("tool", "") != "" and not MISSIONS[id]["tool"] in TOOLS:
			out.append("%s: alet tanımsız" % id)
	out.append_array(level_problems(LEVEL, "LEVEL"))
	out.append_array(level_problems(ENDLESS_LEVEL, "ENDLESS_LEVEL"))
	var seen: Array = []
	for i in DAYS.size():
		var info: Dictionary = DAYS[i]
		var name := "%d. gün" % (i + 1)
		out.append_array(level_problems(info["level"], name))
		for id: String in info["missions"]:
			if not MISSIONS.has(id):
				out.append("%s: görev tanımsız: %s" % [name, id])
		var new: String = info["new"]
		if new != "" and (not new in info["missions"] or new in seen):
			out.append("%s: yeni görev geçersiz: %s" % [name, new])
		for id: String in info["missions"]:
			if not id in seen and id != new and i > 0:
				out.append("%s: %s ilk kez geliyor ama yeni görev değil" % [name, id])
			if not id in seen:
				seen.append(id)
		if (info["missions"] as Array).size() < 2:
			out.append("%s: görev az (arka arkaya aynısı gelir)" % name)
		if float(info["level"]["double"]) > 0.0 and day_pairs(info).is_empty():
			out.append("%s: iki görevli dalış için uygun çift yok" % name)
	for id in MISSION_ORDER:
		if not id in seen:
			out.append("görev hiçbir günde gelmiyor: %s" % id)
	for pair in DOUBLE_PAIRS:
		for id in pair:
			if not MISSIONS.has(id):
				out.append("çift görev tanımsız: %s" % id)
	for id in ALBUM:
		if not CREATURES.has(id):
			out.append("albüm canlısı tanımsız: %s" % id)
		elif not ResourceLoader.exists("res://oyunlar/hayvan_denizaltisi/gorseller/canli_%s.svg" % id):
			out.append("albüm canlısının görseli yok: %s" % id)
	for id in MISSION_ORDER:
		if not id in KEEPSAKES:
			out.append("görevin hatırası yok: %s" % id)
	if MAX_COUNT > CORAL_COLORS.size():
		out.append("mercan rengi az")
	for baby in BABIES:
		if not CREATURES.has(baby):
			out.append("yavru tanımsız: %s" % baby)
	for id in MISSIONS:
		if not id in MISSION_ORDER:
			out.append("görev sırada yok: %s" % id)
	return out


static func level_problems(level: Dictionary, name: String) -> Array[String]:
	var out: Array[String] = []
	for key in ["count", "tools", "mothers", "ropes", "double", "current"]:
		if not level.has(key):
			out.append("%s: %s yok" % [name, key])
			return out
	var count: Vector2i = level["count"]
	if count.x < 1 or count.y > MAX_COUNT or count.x > count.y:
		out.append("%s: sayı aralığı geçersiz" % name)
	if level["tools"] < 0 or level["tools"] > SHELF_SLOTS:
		out.append("%s: alet sayısı geçersiz" % name)
	if level["ropes"] < 1 or level["ropes"] > 2:
		out.append("%s: ip sayısı geçersiz" % name)
	if level["mothers"] < 2 or level["mothers"] > BABIES.size():
		out.append("%s: anne sayısı geçersiz" % name)
	if float(level["double"]) < 0.0 or float(level["double"]) > 1.0:
		out.append("%s: iki görev olasılığı geçersiz" % name)
	return out

