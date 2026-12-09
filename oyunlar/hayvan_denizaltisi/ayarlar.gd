extends RefCounted
# Hayvan Denizaltısı ayarları (tek yer): hayvanlar, deniz canlıları, görevler ve adımları, sürüş, eşikler, süreler ve
# dünyanın (liman ve deniz) yerleşimi. Sahneden bağımsızdır; testler de bunu kullanır. Görevi gorev.gd üretir.
#
# Dünya: limandan denizin dibine uzanan tek, uzun sahne (genişliği ekran kadar). y = 0 limanın göründüğü ekranın
# tepesi; aşağısı deniz. Dalışta kamera denizaltıyı izleyerek aşağı kayar (camera: dünyanın ekranın tepesindeki yeri).

## Adım türleri: BOARD (kaptanı denizaltının kapağına sürükle), CHOOSE (iskeledeki raftan görevin aletini denizaltıya
## sürükle), DIVE (dalış düğmesine dokun), STEER (denizaltıyı parmakla görev yerine sür), CUT (ağın düğümlerine dokun:
## makas keser), GRAB (nesneye dokun: kıskaç alır, sepete koyar; "net": düşen ağ, "litter": dipteki çöplerin hepsi tek
## tek), LIGHT (feneri parmakla gezdir: karanlıktaki ışıltıların hepsini bul)
enum Kind { BOARD, CHOOSE, DIVE, STEER, CUT, GRAB, LIGHT }

## Kaptanlar (Hayvanları Besle'deki 10 hayvan; çizimler gorseller/hayvanlar/, veri hayvanlar/<ad>.tres)
const ANIMALS: Array[String] = ["kedi", "kopek", "tavsan", "inek", "maymun", "fare", "ayi", "sincap", "panda", "kus"]
## Deniz canlıları (görseli gorseller/canli_<ad>.svg; sesi sesler/<ses>.wav; boy: hayvan boyunun katı)
const CREATURES := {
	"kaplumbaga": {"voice": "vik", "size": 0.95},
	"yunus": {"voice": "cik", "size": 1.0},
	"ahtapot": {"voice": "bulu", "size": 0.9},
}
## Aletler (görseli gorseller/alet_<ad>.svg): makas (ağ), kıskaç (çöp), fener (karanlık mağara)
const TOOLS: Array[String] = ["makas", "kiskac", "fener"]
## Dipteki çöp türleri (görseli gorseller/cop_<ad>.svg)
const LITTER: Array[String] = ["sise", "kutu", "terlik"]

## Liman adımları (her dalışta): bin, (alet seçimi açıksa aleti tak), dal, görev yerine sür
const DOCK_STEPS: Array[Dictionary] = [
	{"kind": Kind.BOARD, "target": "hatch"},
	{"kind": Kind.CHOOSE, "target": "tool"},
	{"kind": Kind.DIVE, "target": "dive"},
	{"kind": Kind.STEER, "target": "site"},
]
## Görevler: görevi veren canlı (creature), gereken alet (tool), görev yerindeki adımlar (steps), karanlık mı (dark). target: "knots" (ağın düğümleri), "net" (yere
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
}
const MISSION_ORDER: Array[String] = ["ag", "cop", "magara"]
## Zorluk (şimdilik tek): görevin sayısı (düğüm / çöp / ışıltı) aralığı; tools: raftaki alet sayısı (0: seçim yok,
## denizaltıya görevin aleti kendiliğinden takılır)
const LEVEL := {"count": Vector2i(1, 3), "tools": 3}
const MAX_COUNT := 5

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
## Çöplerin boyu (hayvan boyunun katı) ve dipte yayıldığı aralık (görev yerine göre x; denizaltının önü)
const LITTER_SIZE := 0.42
const LITTER_SPAN := Vector2(-440.0, -70.0)

## Boşta bu kadar kalınca sıradaki adımın yeri parlar (sn)
const HINT_DELAY := 6.0
## Ekranlar arası kararma (sn, yarısı kararır yarısı açılır)
const FADE_TIME := 0.7
const DIVE_TIME := 1.6
const SURFACE_TIME := 2.0
const CELEBRATION_TIME := 2.4


static func animal(id: String) -> SubAnimalData:
	return load("res://oyunlar/hayvan_denizaltisi/hayvanlar/%s.tres" % id) as SubAnimalData


static func texture(id: String) -> Texture2D:
	return load("res://oyunlar/hayvan_denizaltisi/gorseller/%s.svg" % id) as Texture2D


## Yerleşim (oyun ve testler aynı hesabı kullanır). screen: görünen alan, area: tasarım alanı (ortadaki 1280x720),
## right_pad: sağ kenar payı (güvenli alan), back: geri düğmesinin yeri. Değerler dünya koordinatında (kamera 0'da
## ekranla aynı).
## Liman: solda iskele (pier_right: ucu, deck_y: üstü) ve üstünde kaptan; ortada suda yüzen denizaltı (dock_sub);
## yanında dalış düğmesi; sağda sudan başını çıkaran canlı (dock_creature); görev balonu üstte.
## Deniz: water_y yüzey, floor_y dip; görev yeri (site: canlının yeri) dibe yakın, park (park: denizaltının görev
## yerindeki yeri) onun solunda. Kamera en çok camera_max'a iner (dip, tasarım alanının altına yakın görünür).
static func layout(screen: Vector2, area: Rect2, right_pad: float, back: Rect2) -> Dictionary:
	var x0 := area.position.x
	var top := area.position.y
	var water_y := top + 330.0
	var animal_size := clampf(area.size.y * 0.32, 200.0, 240.0)
	var sub := clampf(area.size.x * 0.24, 280.0, 320.0)
	var floor_y := water_y + 1250.0
	var camera_max := floor_y - area.end.y + 100.0
	var site := Vector2(x0 + 900.0, floor_y - 190.0)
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
		"bubble": Vector2(x0 + 800.0, maxf(top + 175.0, back.end.y + 100.0)),
		"bubble_size": clampf(area.size.y * 0.27, 180.0, 210.0),
		# Deniz
		"dive_to": Vector2(x0 + 600.0, water_y + 300.0),
		"site": site,
		"park": site + Vector2(-sub * 1.05, -10.0),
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
		if not CREATURES.has(MISSIONS[id]["creature"]):
			out.append("%s: canlı tanımsız" % id)
		if (MISSIONS[id]["steps"] as Array).is_empty():
			out.append("%s: adımsız" % id)
		if not MISSIONS[id].get("tool", "") in TOOLS:
			out.append("%s: alet tanımsız" % id)
	var count: Vector2i = LEVEL["count"]
	if count.x < 1 or count.y > MAX_COUNT or count.x > count.y:
		out.append("sayı aralığı geçersiz")
	if LEVEL["tools"] < 0 or LEVEL["tools"] > TOOLS.size():
		out.append("alet sayısı geçersiz")
	for id in MISSIONS:
		if not id in MISSION_ORDER:
			out.append("görev sırada yok: %s" % id)
	return out

