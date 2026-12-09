extends RefCounted
# Hayvan İtfaiyesi ayarları (tek yer): hayvanlar, olaylar ve adımları, merdiven sınırları, eşikler, süreler ve iki
# ekranın (istasyon, olay yeri) yerleşimi. Sahneden bağımsızdır; testler de bunu kullanır.

## Etki türleri: DRESS (takımı itfaiyeciye sürükle), SIREN (siren düğmesine dokun), EXTEND (merdivenin ucunu tutup
## hedefe uzat / döndür), TAP (hedefe dokun), CONNECT (hortumun ucunu musluğa sürükle), PUMP (pompa kolunu aşağı yukarı
## çek: depo dolar), SPRAY (basılı tut: hortum parmağa doğru su sıkar, alevler söner). Sonra ROUTE, DRAG, HANG gelir.
enum Kind { DRESS, SIREN, EXTEND, TAP, CONNECT, PUMP, SPRAY }

## Hayvanlar (Hayvanları Besle'deki 10 hayvan; çizimler gorseller/hayvanlar/, veri hayvanlar/<ad>.tres)
const ANIMALS: Array[String] = ["kedi", "kopek", "tavsan", "inek", "maymun", "fare", "ayi", "sincap", "panda", "kus"]
## Ağaçta mahsur kalan küçük hayvanlar (dalda oturur, sepete atlar)
const PETS: Array[String] = ["kedi", "sincap", "kus"]

## Bir çağrının adımları: önce istasyonda giyinme ve siren, sonra olayın adımları. target: "rescue" (merdivenin ucu
## kurtarılacak hayvanın yanına), "pet" (hayvana dokun: sepete atlar), "home" (merdiveni araca indir), "hydrant"
## (hortumu musluğa tak), "pump" (depoyu doldur), "flames" (alevleri söndür), "fan" (fana dokun: duman dağılır)
const STATION_STEPS: Array[Dictionary] = [
	{"kind": Kind.DRESS, "target": "gear"},
	{"kind": Kind.SIREN, "target": "siren"},
]
## Olaylar: sahne, adımlar ve olay yerinde itfaiyecinin yeri ("basket": merdivenin sepetinde, "ground": yerde, lansla)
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
}
const INCIDENT_ORDER: Array[String] = ["agac", "cop"]

## Yangın musluklarının renkleri (hortumun ucundaki bilezik de bu renkte)
const HYDRANT_COLORS := {"kirmizi": Color("f0483c"), "mavi": Color("4fa8ff"), "sari": Color("ffd23f"), "yesil": Color("5cc95c")}
## Çöp kutusundaki alev sayısı (en az, en çok; 5. adımda günlere bağlanır)
const FLAMES := Vector2i(1, 3)
const MAX_FLAMES := 5

## Merdiven (araç boyunun katı): en kısa (dinlenirken, araç üstünde) ve en uzun boy, bölüm sayısı; açı sınırları
## (derece; 0 sağa yatay, -90 tam yukarı): çocuk merdiveni bu aralıkta döndürür
const LADDER_MIN := 0.56
const LADDER_MAX := 1.32
const LADDER_SECTIONS := 4
const LADDER_ANGLE := Vector2(-75.0, -2.0)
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

## Hiç dokunulmazsa sırası gelen şey parlar / kıpırdar (sn)
const HINT_DELAY := 6.0
## Direkten kayma, araca binme, yol, kurtarma sonrası kutlama (sn)
const SLIDE_TIME := 0.9
const DRIVE_TIME := 1.6
const CELEBRATION_TIME := 2.2
## Ekranlar arası kararma (sn, yarısı kararır yarısı açılır)
const FADE_TIME := 0.7


static func animal(id: String) -> FireAnimalData:
	return load("res://oyunlar/hayvan_itfaiyesi/hayvanlar/%s.tres" % id) as FireAnimalData


static func texture(id: String) -> Texture2D:
	return load("res://oyunlar/hayvan_itfaiyesi/gorseller/%s.svg" % id) as Texture2D


## Yerleşim (oyun ve testler aynı hesabı kullanır). screen: görünen alan, area: tasarım alanı (ortadaki 1280x720),
## right_pad: sağ kenar payı (güvenli alan), back: geri düğmesinin yeri. Zemin ekranın altında boydan boya.
## İstasyon: solda direk, yanında takım askısı, ortada siren düğmesi, sağda araç (kapıya bakar); çağrı balonu üstte.
## Olay yeri: solda araç (merdiven tabanı arkasında), sağda ağaç ve dalı; çağıran hayvan ağacın önünde. pet: dalda
## mahsur kalan hayvanın boyu, rider: sepetteki itfaiyecinin boyu.
## Çöp kutusu: aracın önünde yerde hortumun ucu, kaldırımda musluk, ortada lanslı itfaiyeci (nozzle_crew), sağda
## alevli çöp kutusu (bin: dibinin ortası) ve onun sağında çağıran; fan itfaiyeciyle kutunun arasına gelir.
static func layout(screen: Vector2, area: Rect2, right_pad: float, back: Rect2) -> Dictionary:
	var floor_y := area.end.y - clampf(area.size.y * 0.11, 64.0, 84.0)
	var animal_size := clampf(area.size.y * 0.36, 230.0, 270.0)
	var truck := clampf(area.size.x * 0.4, 480.0, 540.0)
	var siren_r := clampf(area.size.y * 0.085, 56.0, 64.0)
	var x0 := area.position.x
	var right := minf(area.end.x, screen.x - right_pad)
	var station_truck := Vector2(minf(x0 + 830.0, right - truck * 0.5 - 30.0), floor_y)
	var scene_truck := Vector2(x0 + 330.0, floor_y)
	var tree_x := minf(x0 + 1030.0, right - 120.0)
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
		"bubble": Vector2(x0 + 600.0, maxf(area.position.y + 200.0, back.end.y + 120.0)),
		"bubble_size": clampf(area.size.y * 0.3, 190.0, 230.0),
		# Olay yeri
		"scene_truck": scene_truck,
		"tree_x": tree_x,
		"branch": Vector2(tree_x - 170.0, branch_y),
		"caller": Vector2(tree_x - 280.0, floor_y),
		"pet": animal_size * 0.55,
		"rider": truck * 0.28,
		# Çöp kutusu
		"hose_end": Vector2(x0 + 600.0, floor_y - 14.0),
		"hydrant": Vector2(x0 + 725.0, floor_y),
		"hydrant_size": animal_size * 0.42,
		"nozzle_crew": Vector2(x0 + 835.0, floor_y),
		"crew_ground": animal_size * 0.85,
		"bin": Vector2(minf(x0 + 1040.0, right - 230.0), floor_y),
		"bin_size": animal_size * 0.68,
		"flame_size": animal_size * 0.34,
		"bin_caller": Vector2(minf(x0 + 1185.0, right - 75.0), floor_y),
		"bin_caller_size": animal_size * 0.72,
		"fan": Vector2(minf(x0 + 990.0, right - 280.0), floor_y),
		"fan_size": animal_size * 0.42,
	}


## Merdivenin tabanı (araç düğümüne göre; araç sağa bakar, taban arka üstte) ve sepetin hedefi (dalın ucuna göre)
static func ladder_base(truck: float) -> Vector2:
	return Vector2(-truck * 0.3, -truck * 0.45)


static func rescue_point(branch_tip: Vector2) -> Vector2:
	return branch_tip + Vector2(-64.0, 34.0)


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
	if FLAMES.x < 1 or FLAMES.y > MAX_FLAMES or FLAMES.x > FLAMES.y:
		out.append("alev sayısı geçersiz")
	for id in INCIDENTS:
		if not INCIDENTS[id]["crew"] in ["basket", "ground"]:
			out.append("itfaiyecinin yeri geçersiz: %s" % id)
		if not ResourceLoader.exists("res://oyunlar/hayvan_itfaiyesi/gorseller/olay_%s.svg" % id):
			out.append("olay simgesi yok: %s" % id)
	return out
