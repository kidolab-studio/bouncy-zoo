extends RefCounted
# Hayvan İtfaiyesi ayarları (tek yer): hayvanlar, olaylar ve adımları, aletler, musluk renkleri, zorluk, merdiven
# sınırları, eşikler, süreler ve ekranların (istasyon, olay yerleri) yerleşimi. Sahneden bağımsızdır; testler de bunu
# kullanır. Çağrıyı (hayvanlar, alev / kat / musluk / alet seçimi) cagri.gd üretir.

## Etki türleri: DRESS (takımı itfaiyeciye sürükle), SIREN (siren düğmesine dokun), EXTEND (merdivenin ucunu tutup
## hedefe uzat / döndür), TAP (hedefe dokun), CONNECT (hortumun ucunu musluğa sürükle), PUMP (pompa kolunu aşağı yukarı
## çek: depo dolar), SPRAY (basılı tut: hortum parmağa doğru su sıkar, alevler söner), CHOOSE (raftaki aletlerden
## çağrı balonundakini itfaiyeciye sürükle), ROUTE (kavşakta balondaki evin rengini gösteren tabelaya dokun), DRAG
## (ipin ucunu sürükle: köprüden aşağı indir / yukarı çek), HANG (bodrumdan çıkan eşyaları ipe as).
enum Kind { DRESS, SIREN, EXTEND, TAP, CONNECT, PUMP, SPRAY, CHOOSE, ROUTE, DRAG, HANG }

## Hayvanlar (Hayvanları Besle'deki 10 hayvan; çizimler gorseller/hayvanlar/, veri hayvanlar/<ad>.tres)
const ANIMALS: Array[String] = ["kedi", "kopek", "tavsan", "inek", "maymun", "fare", "ayi", "sincap", "panda", "kus"]
## Kurtarılan küçük hayvanlar (dalda, çatıda, pencerede; sepete atlar)
const PETS: Array[String] = ["kedi", "sincap", "kus"]

## Bir çağrının adımları: önce istasyonda giyinme, (olayın aleti varsa) alet seçimi ve siren, sonra olayın adımları
## (cagri.gd steps). target: "rescue" (merdivenin ucu kurtarma noktasına: dalın, çatının, pencerenin yanı), "pet"
## (hayvana dokun: sepete atlar), "home" (merdiveni araca indir), "window" (pencereye dokun: açılır), "hydrant"
## (hortumu doğru renkteki musluğa tak), "pump" (depoyu doldur), "flames" (alevleri söndür), "fan" (fana dokun),
## "basement" (hortumu bodrum penceresine tak), "drain" (pompala: bodrumun suyu çekilir), "line" (eşyaları ipe as),
## "lower" (ipin ucunu suda bekleyen hayvana indir), "lift" (hayvanı köprüye çek)
const STATION_STEPS: Array[Dictionary] = [
	{"kind": Kind.DRESS, "target": "gear"},
	{"kind": Kind.SIREN, "target": "siren"},
]
const CHOOSE_STEP := {"kind": Kind.CHOOSE, "target": "tool"}
const ROUTE_STEP := {"kind": Kind.ROUTE, "target": "road"}
## Olaylar: sahne, adımlar, olay yerinde itfaiyecinin yeri ("basket": merdivenin sepetinde, "ground": yerde) ve
## istasyondan alınacak alet ("tool"; dizi ise çağrı birini seçer; yoksa alet seçimi yok). "water": araç dolu depoyla
## gelir (pompa gerekmez)
const INCIDENTS := {
	"agac": {"scene": "agac", "crew": "basket", "steps": [
		{"kind": Kind.EXTEND, "target": "rescue"},
		{"kind": Kind.TAP, "target": "pet"},
		{"kind": Kind.EXTEND, "target": "home"},
	]},
	"cop": {"scene": "cop", "crew": "ground", "steps": [
		{"kind": Kind.CONNECT, "target": "hydrant"},
		{"kind": Kind.PUMP, "target": "pump"},
		{"kind": Kind.SPRAY, "target": "flames"},
		{"kind": Kind.TAP, "target": "fan"},
	]},
	"pencere": {"scene": "ev", "crew": "basket", "tool": "fener", "water": true, "steps": [
		{"kind": Kind.EXTEND, "target": "rescue"},
		{"kind": Kind.TAP, "target": "window"},
		{"kind": Kind.SPRAY, "target": "flames"},
		{"kind": Kind.TAP, "target": "pet"},
		{"kind": Kind.EXTEND, "target": "home"},
	]},
	"cati": {"scene": "cati", "crew": "basket", "steps": [
		{"kind": Kind.EXTEND, "target": "rescue"},
		{"kind": Kind.TAP, "target": "pet"},
		{"kind": Kind.EXTEND, "target": "home"},
	]},
	"bodrum": {"scene": "bodrum", "crew": "ground", "steps": [
		{"kind": Kind.CONNECT, "target": "basement"},
		{"kind": Kind.PUMP, "target": "drain"},
		{"kind": Kind.HANG, "target": "line"},
	]},
	"kopru": {"scene": "kopru", "crew": "ground", "tool": ["ag", "halat"], "steps": [
		{"kind": Kind.DRAG, "target": "lower"},
		{"kind": Kind.DRAG, "target": "lift"},
	]},
}
const INCIDENT_ORDER: Array[String] = ["agac", "cop", "pencere", "cati", "bodrum", "kopru"]
## İki olaylı çağrılar (aynı mahallede art arda; en çok biri alet ister)
const DOUBLE_PAIRS: Array = [["pencere", "agac"], ["agac", "cop"], ["cati", "cop"], ["bodrum", "cati"], ["kopru", "agac"],
	["cop", "bodrum"]]
## Rozet albümü: her çağıran hayvan x olay türü bir kalkan rozet (albümde her olay bir sayfa); kalkanın rengi
const INCIDENT_COLORS := {"agac": Color("5cc95c"), "cop": Color("ff9f40"), "pencere": Color("ff6a5c"), "cati": Color("a66bff"),
	"bodrum": Color("4fa8ff"), "kopru": Color("2ec4b6")}
## Teşekkür panosu: istasyonun duvarında son çağrıların fotoğrafları
const BOARD_SLOTS := 6
## Bodrumdan çıkan eşyalar (gorseller/esya_<ad>.svg); hepsi ipe asılır
const ITEMS: Array[String] = ["top", "kitap", "ayicik"]
## Kavşak tabelasındaki ev renkleri (çağrı balonunda çağıranın evi bu renkte)
const ROUTE_COLORS := {"turuncu": Color("ff9f40"), "mor": Color("a66bff"), "turkuaz": Color("2ec4b6"), "pembe": Color("ff6fa8")}
## İstasyonda seçilen aletler (simgeleri gorseller/alet_<ad>.svg)
const TOOLS: Array[String] = ["fener", "halat", "ag"]

## Yangın musluklarının renkleri (hortumun ucundaki bilezik de bu renkte)
const HYDRANT_COLORS := {"kirmizi": Color("f0483c"), "mavi": Color("4fa8ff"), "sari": Color("ffd23f"), "yesil": Color("5cc95c")}
## Zorluk: çöp kutusundaki alev sayısı (en az, en çok), pencerenin katı, musluk ve alet seçeneklerinin sayısı (1: seçim
## yok), kavşak (route), iki olaylı çağrı olasılığı (double, 0..1), ağacın dalının yüksekliği (tree: 0 alçak .. 1 yüksek,
## aralıktan rastgele)
## Günler (bölümler): her gün DAY_CALLS çağrı. incidents: o gün gelebilecek olaylar; new: o gün ilk kez gelen olay
## (günün ilk çağrısı olur ve o gün başka olayla birlikte gelmez); level: zorluk. Günün itfaiyecisi bütün gün aynıdır,
## bir günde aynı hayvan iki kez çağırmaz.
const DAY_CALLS := 3
const DAYS: Array[Dictionary] = [
	{"incidents": ["agac", "cop"], "new": "agac", "level": {"flames": Vector2i(1, 2), "floors": Vector2i(1, 1),
		"hydrants": 1, "tools": 1, "route": false, "double": 0.0, "tree": Vector2(0.0, 0.2)}},
	{"incidents": ["agac", "cop", "cati"], "new": "cati", "level": {"flames": Vector2i(1, 2), "floors": Vector2i(1, 1),
		"hydrants": 1, "tools": 1, "route": false, "double": 0.0, "tree": Vector2(0.2, 0.4)}},
	{"incidents": ["agac", "cop", "cati", "pencere"], "new": "pencere", "level": {"flames": Vector2i(1, 3),
		"floors": Vector2i(1, 2), "hydrants": 2, "tools": 2, "route": false, "double": 0.0, "tree": Vector2(0.3, 0.5)}},
	{"incidents": ["agac", "cop", "cati", "pencere"], "new": "", "level": {"flames": Vector2i(1, 3), "floors": Vector2i(1, 3),
		"hydrants": 2, "tools": 2, "route": true, "double": 0.0, "tree": Vector2(0.4, 0.6)}},
	{"incidents": ["agac", "cop", "cati", "pencere", "bodrum"], "new": "bodrum", "level": {"flames": Vector2i(2, 3),
		"floors": Vector2i(1, 3), "hydrants": 2, "tools": 2, "route": true, "double": 0.0, "tree": Vector2(0.5, 0.7)}},
	{"incidents": ["agac", "cop", "cati", "pencere", "bodrum", "kopru"], "new": "kopru", "level": {"flames": Vector2i(2, 3),
		"floors": Vector2i(1, 3), "hydrants": 2, "tools": 2, "route": true, "double": 0.0, "tree": Vector2(0.5, 0.8)}},
	{"incidents": ["agac", "cop", "cati", "pencere", "bodrum", "kopru"], "new": "", "level": {"flames": Vector2i(2, 4),
		"floors": Vector2i(2, 4), "hydrants": 2, "tools": 3, "route": true, "double": 0.0, "tree": Vector2(0.6, 0.9)}},
	{"incidents": ["agac", "cop", "cati", "pencere", "bodrum", "kopru"], "new": "", "level": {"flames": Vector2i(2, 4),
		"floors": Vector2i(2, 4), "hydrants": 2, "tools": 3, "route": true, "double": 0.0, "tree": Vector2(0.7, 1.0)}},
	{"incidents": ["agac", "cop", "cati", "pencere", "bodrum", "kopru"], "new": "", "level": {"flames": Vector2i(2, 4),
		"floors": Vector2i(2, 4), "hydrants": 2, "tools": 3, "route": true, "double": 0.34, "tree": Vector2(0.7, 1.0)}},
	{"incidents": ["agac", "cop", "cati", "pencere", "bodrum", "kopru"], "new": "", "level": {"flames": Vector2i(3, 5),
		"floors": Vector2i(2, 4), "hydrants": 2, "tools": 3, "route": true, "double": 0.34, "tree": Vector2(0.8, 1.0)}},
	{"incidents": ["agac", "cop", "cati", "pencere", "bodrum", "kopru"], "new": "", "level": {"flames": Vector2i(3, 5),
		"floors": Vector2i(2, 4), "hydrants": 2, "tools": 3, "route": true, "double": 0.5, "tree": Vector2(0.8, 1.0)}},
	{"incidents": ["agac", "cop", "cati", "pencere", "bodrum", "kopru"], "new": "", "level": {"flames": Vector2i(3, 5),
		"floors": Vector2i(2, 4), "hydrants": 2, "tools": 3, "route": true, "double": 0.67, "tree": Vector2(0.9, 1.0)}},
]
## Sonsuz itfaiye (oyun bittikten sonra): bütün olaylar, rastgele zorluk bu aralıklarda
const ENDLESS_LEVEL := {"flames": Vector2i(1, 5), "floors": Vector2i(1, 4), "hydrants": 2, "tools": 3, "route": true,
	"double": 0.4, "tree": Vector2(0.0, 1.0)}
const MAX_FLAMES := 5
const MAX_FLOORS := 4
const MAX_HYDRANTS := 2
## Penceredeki alev sayısı
const WINDOW_FLAMES := 2

## Merdiven (araç boyunun katı): en kısa (dinlenirken, araç üstünde) ve en uzun boy, bölüm sayısı; açı sınırları
## (derece; 0 sağa yatay, -90 tam yukarı): çocuk merdiveni bu aralıkta döndürür
const LADDER_MIN := 0.56
const LADDER_MAX := 1.32
const LADDER_SECTIONS := 4
const LADDER_ANGLE := Vector2(-75.0, 8.0)
## Merdivenin ucu hedefe bu kadar yaklaşınca (piksel, tasarım) oturur
const LADDER_REACH := 46.0
## Merdivenin ucunu tutmak için parmak bu kadar yakın olmalı (piksel; cömert)
const GRAB_REACH := 110.0

## Hortumun ucu musluğun ağzına bu kadar yaklaşınca takılır (piksel)
const CONNECT_REACH := 80.0
## Pompa: depoyu doldurmak için kolun aşağı yukarı alması gereken toplam yol ve bir vuruş (aracın boyunun katı)
const PUMP_PATH := 1.5
const PUMP_STROKE := 0.14
## Su: saniyede çıkan damla, bir alevi söndüren damla, dolu deponun yettiği sıkma süresi (sn)
const WATER_RATE := 36.0
const FLAME_DROPS := 16
const TANK_TIME := 7.0

## Köprü: ipin ucu hayvana bu kadar yaklaşınca tutunur (piksel); ipin ucu ipi tutan elin bu kadar yanına (yatay) gider
const ROPE_REACH := 70.0
const ROPE_SWING := 150.0
## Bodrum: eşya ipin bu kadar yakınına bırakılınca asılır (piksel; cömert)
const HANG_REACH := 110.0

## Hiç dokunulmazsa sırası gelen şey parlar / kıpırdar (sn)
const HINT_DELAY := 6.0
## Direkten kayma, araca binme, yol, kurtarma sonrası kutlama (sn)
const SLIDE_TIME := 0.9
const DRIVE_TIME := 1.6
const CELEBRATION_TIME := 2.2
## Ekranlar arası kararma (sn, yarısı kararır yarısı açılır)
const FADE_TIME := 0.7
## Gün sonu kutlaması ve final kutlaması (sn)
const DAY_END_TIME := 2.8
const FINALE_TIME := 5.0


static func animal(id: String) -> FireAnimalData:
	return load("res://oyunlar/hayvan_itfaiyesi/hayvanlar/%s.tres" % id) as FireAnimalData


## Günün bilgisi (index: 0'dan; sonsuzda bütün olaylar, ENDLESS_LEVEL)
static func day_info(index: int, endless: bool = false) -> Dictionary:
	if endless:
		return {"incidents": INCIDENT_ORDER, "new": "", "level": ENDLESS_LEVEL}
	return DAYS[clampi(index, 0, DAYS.size() - 1)]


static func texture(id: String) -> Texture2D:
	return load("res://oyunlar/hayvan_itfaiyesi/gorseller/%s.svg" % id) as Texture2D


## Yerleşim (oyun ve testler aynı hesabı kullanır). screen: görünen alan, area: tasarım alanı (ortadaki 1280x720),
## right_pad: sağ kenar payı (güvenli alan), back: geri düğmesinin yeri. Zemin ekranın altında boydan boya.
## İstasyon: solda direk, yanında takım askısı, ortada siren düğmesi, sağda araç (kapıya bakar); çağrı balonu üstte.
## Olay yerleri: solda araç (scene_trucks: sahneye göre yeri; merdiven tabanı arkasında), sağda olay. pet: kurtarılan
## hayvanın boyu, rider: sepetteki itfaiyecinin boyu.
## Ağaç: sağda ağaç ve sola uzanan dalı; çağıran ağacın önünde.
## Çöp kutusu: aracın yanından sarkan hortumun ucu, kaldırımda musluklar (hydrant_spots), ortada lanslı itfaiyeci
## (nozzle_crew), sağda alevli çöp kutusu (bin: dibinin ortası) ve onun sağında çağıran; fan kutunun önüne gelir.
## Ev: sağda dört katlı ev (house_left: sol duvarı, zemin kat ground_floor, katlar storey yüksekliğinde), pencereleri
## solda; çağıran araçla evin arasında. Çatı: sağda iki katlı, çatısı sola sarkan ev (roof_left).
## Bodrum: sağda evin kesiti, alt katı suyla dolu bodrum (cellar_left); araçla ev arasında çamaşır ipi (line_left,
## line_right, line_y); itfaiyeci bodrumun önünde (cellar_crew). Köprü: sağda gölet ve üstünde köprü (bridge_left:
## merdivenli başı, deck_y: köprünün üstü); itfaiyeci köprüde ipi tutar (bridge_crew), hayvan suda simidin üstünde.
## Yol: araç kavşağa gelir (road_truck); tabela (sign) iki yolu gösterir: yokuş yukarı ve düz.
static func layout(screen: Vector2, area: Rect2, right_pad: float, back: Rect2) -> Dictionary:
	var floor_y := area.end.y - clampf(area.size.y * 0.11, 64.0, 84.0)
	var animal_size := clampf(area.size.y * 0.36, 230.0, 270.0)
	var truck := clampf(area.size.x * 0.4, 480.0, 540.0)
	var siren_r := clampf(area.size.y * 0.085, 56.0, 64.0)
	var x0 := area.position.x
	var right := minf(area.end.x, screen.x - right_pad)
	var station_truck := Vector2(minf(x0 + 830.0, right - truck * 0.5 - 30.0), floor_y)
	var cellar_left := minf(x0 + 900.0, right - 300.0)
	var bridge_left := minf(x0 + 660.0, right - 520.0)
	var scene_truck := Vector2(x0 + 330.0, floor_y)
	var bin_x := minf(x0 + 1050.0, right - 200.0)
	var tree_x := minf(x0 + 1030.0, right - 120.0)
	var sign_x := minf(x0 + 930.0, right - 150.0)
	var album_r := back.size.x * 0.56
	var album_at := Vector2(screen.x - right_pad - album_r - 6.0, back.get_center().y)   # ekranın sağ üst köşesi (geri düğmesi gibi)
	var branch_y := floor_y - 430.0
	return {
		"floor_y": floor_y,
		"animal": animal_size,
		"truck": truck,
		# İstasyon
		"pole_x": x0 + 170.0,
		"gear": Vector2(x0 + 310.0, floor_y - animal_size * 1.05),
		"gear_size": animal_size * 0.62,
		"firefighter": Vector2(x0 + 170.0, floor_y),
		"siren": Vector2(station_truck.x - truck * 0.5 - siren_r - 30.0, floor_y - siren_r - 30.0),
		"siren_radius": siren_r,
		"station_truck": station_truck,
		"bubble": Vector2(x0 + 650.0, maxf(area.position.y + 200.0, back.end.y + 120.0)),
		"bubble_size": clampf(area.size.y * 0.3, 190.0, 230.0),
		# Gün yıldızları (üstte ortada; geri düğmesinin hizasında), sağ üstte albüm düğmesi
		"stars_center": Vector2(area.get_center().x, back.get_center().y),
		"stars_width": minf(560.0, 2.0 * minf(area.get_center().x - back.end.x, album_at.x - album_r - area.get_center().x) - 70.0),
		"album_at": album_at,
		"album_radius": album_r,
		# Teşekkür panosu: direğin sağında (çentikte geri düğmesinin sağında), takım askısının üstünde
		"board": Rect2(maxf(x0 + 200.0, back.end.x + 14.0), back.end.y - 6.0, 214.0, floor_y - animal_size * 1.41 - 16.0 - (back.end.y - 6.0)),
		# Olay yeri
		"scene_truck": scene_truck,
		"scene_trucks": {"agac": scene_truck, "cop": Vector2(x0 + 300.0, floor_y), "ev": Vector2(x0 + 430.0, floor_y),
			"cati": Vector2(x0 + 400.0, floor_y), "bodrum": Vector2(x0 + 290.0, floor_y),
			"kopru": Vector2(x0 + 290.0, floor_y)},
		"tree_x": tree_x,
		"branch": Vector2(tree_x - 170.0, branch_y),
		"caller": Vector2(tree_x - 280.0, floor_y),
		"pet": animal_size * 0.55,
		"rider": truck * 0.28,
		# Çöp kutusu
		"hydrant_spots": [Vector2(x0 + 640.0, floor_y), Vector2(x0 + 745.0, floor_y)],
		"hydrant_size": animal_size * 0.42,
		"nozzle_crew": Vector2(x0 + 862.0, floor_y),
		"crew_ground": animal_size * 0.78,
		"bin": Vector2(bin_x, floor_y),
		"bin_size": animal_size * 0.6,
		"flame_size": animal_size * 0.32,
		"bin_caller": Vector2(minf(x0 + 1195.0, right - 58.0), floor_y),
		"bin_caller_size": animal_size * 0.62,
		"fan": Vector2(bin_x - animal_size * 0.3, floor_y),
		"fan_size": animal_size * 0.38,
		# Ev ve çatı
		"house_left": minf(x0 + 880.0, right - 280.0),
		"ground_floor": 150.0,
		"storey": 100.0,
		"house_caller": Vector2(x0 + 790.0, floor_y),
		"house_caller_size": animal_size * 0.7,
		"roof_left": minf(x0 + 870.0, right - 300.0),
		# Bodrum
		"cellar_left": cellar_left,
		"cellar_crew": Vector2(cellar_left - 90.0, floor_y),
		"line_left": x0 + 565.0,
		"line_right": cellar_left - 40.0,
		"line_y": floor_y - 330.0,
		"item_size": animal_size * 0.3,
		"cellar_caller": Vector2(x0 + 630.0, floor_y),
		# Köprü
		"bridge_left": bridge_left,
		"deck_y": floor_y - 250.0,
		"bridge_crew": Vector2(bridge_left + 250.0, floor_y - 250.0),
		"bridge_caller": Vector2(bridge_left - 70.0, floor_y),
		# Yol
		"road_truck": Vector2(x0 + 360.0, floor_y),
		"road_bubble": Vector2(x0 + 400.0, maxf(area.position.y + 150.0, back.end.y + 110.0)),
		"sign": Vector2(sign_x, floor_y),
	}


## Merdivenin tabanı (araç düğümüne göre; araç sağa bakar, taban arka üstte)
static func ladder_base(truck: float) -> Vector2:
	return Vector2(-truck * 0.3, -truck * 0.45)


## Tablodaki hatalar (açılışta denetlenir)
static func problems() -> Array[String]:
	var out: Array[String] = []
	for id in INCIDENT_ORDER:
		if not INCIDENTS.has(id):
			out.append("olay tanımsız: %s" % id)
	for pet in PETS:
		if not pet in ANIMALS:
			out.append("kurtarılan hayvan listede yok: %s" % pet)
	if LADDER_MIN >= LADDER_MAX or LADDER_SECTIONS < 2:
		out.append("merdiven boyları geçersiz")
	if LADDER_ANGLE.x >= LADDER_ANGLE.y:
		out.append("merdiven açıları geçersiz")
	out.append_array(level_problems(ENDLESS_LEVEL, "ENDLESS_LEVEL"))
	var seen: Array = []
	for i in DAYS.size():
		var info: Dictionary = DAYS[i]
		var name := "%d. gün" % (i + 1)
		out.append_array(level_problems(info["level"], name))
		for id: String in info["incidents"]:
			if not INCIDENTS.has(id):
				out.append("%s: olay tanımsız: %s" % [name, id])
		var new: String = info["new"]
		if new != "" and (not new in info["incidents"] or new in seen):
			out.append("%s: yeni olay geçersiz: %s" % [name, new])
		for id: String in info["incidents"]:
			if not id in seen and id != new and i > 0:
				out.append("%s: %s ilk kez geliyor ama yeni olay değil" % [name, id])
			if not id in seen:
				seen.append(id)
		if float(info["level"]["double"]) > 0.0 and day_pairs(info).is_empty():
			out.append("%s: iki olaylı çağrı için uygun çift yok" % name)
	for id in INCIDENT_ORDER:
		if not id in seen:
			out.append("olay hiçbir günde gelmiyor: %s" % id)
	for id in INCIDENTS:
		if not INCIDENTS[id]["crew"] in ["basket", "ground"]:
			out.append("itfaiyecinin yeri geçersiz: %s" % id)
		var need: Variant = INCIDENTS[id].get("tool", "")
		for tool: String in (need if need is Array else [need]):
			if tool != "" and not tool in TOOLS:
				out.append("alet tanımsız: %s" % tool)
		if not ResourceLoader.exists("res://oyunlar/hayvan_itfaiyesi/gorseller/olay_%s.svg" % id):
			out.append("olay simgesi yok: %s" % id)
	for tool in TOOLS:
		if not ResourceLoader.exists("res://oyunlar/hayvan_itfaiyesi/gorseller/alet_%s.svg" % tool):
			out.append("alet simgesi yok: %s" % tool)
	if HYDRANT_COLORS.size() < MAX_HYDRANTS:
		out.append("musluk renkleri az")
	if ROUTE_COLORS.size() < 2:
		out.append("kavşak renkleri az")
	for item in ITEMS:
		if not ResourceLoader.exists("res://oyunlar/hayvan_itfaiyesi/gorseller/esya_%s.svg" % item):
			out.append("eşya görseli yok: %s" % item)
	for pair: Array in DOUBLE_PAIRS:
		if pair.size() != 2 or pair[0] == pair[1] or not INCIDENTS.has(pair[0]) or not INCIDENTS.has(pair[1]):
			out.append("iki olaylı çağrı geçersiz: %s" % [pair])
		elif INCIDENTS[pair[0]].has("tool") and INCIDENTS[pair[1]].has("tool"):
			out.append("iki olaylı çağrıda iki alet: %s" % [pair])
	return out


## Bir zorluk kaydının hataları (LEVEL ve 5. adımda günler)
static func level_problems(level: Dictionary, name: String) -> Array[String]:
	var out: Array[String] = []
	var flames: Vector2i = level.get("flames", Vector2i.ZERO)
	var floors: Vector2i = level.get("floors", Vector2i.ZERO)
	if flames.x < 1 or flames.y > MAX_FLAMES or flames.x > flames.y:
		out.append("%s: alev sayısı geçersiz" % name)
	if floors.x < 1 or floors.y > MAX_FLOORS or floors.x > floors.y:
		out.append("%s: kat geçersiz" % name)
	if int(level.get("hydrants", 0)) < 1 or int(level.get("hydrants", 0)) > MAX_HYDRANTS:
		out.append("%s: musluk sayısı geçersiz" % name)
	if int(level.get("tools", 0)) < 1 or int(level.get("tools", 0)) > TOOLS.size():
		out.append("%s: alet sayısı geçersiz" % name)
	if not level.get("route", null) is bool:
		out.append("%s: kavşak ayarı yok" % name)
	var double: float = level.get("double", -1.0)
	if double < 0.0 or double > 1.0:
		out.append("%s: iki olay olasılığı geçersiz" % name)
	var tree: Vector2 = level.get("tree", Vector2(-1.0, -1.0))
	if tree.x < 0.0 or tree.y > 1.0 or tree.x > tree.y:
		out.append("%s: dal yüksekliği geçersiz" % name)
	return out


## Günün iki olaylı çiftleri: iki olay da o gün gelebilir, hiçbiri o günün yeni olayı değil
static func day_pairs(info: Dictionary) -> Array:
	return DOUBLE_PAIRS.filter(func(pair: Array) -> bool:
		return pair[0] in info["incidents"] and pair[1] in info["incidents"] and not info["new"] in pair)
