extends RefCounted
# Tamirhane ayarları (tek yer). Oyunun kendisi ve testler bunu preload eder.

## Adımın etki türü: SCRUB aleti bölgenin üstünde gezdir (çamur köpürür, ıslak kurur), SPRAY püskürt (köpük durulanır),
## PUMP aleti lastiğin üstünde aşağı yukarı sür (lastik şişer), STICK çıkartmayı aracın üstüne bırak (serbest süsleme).
enum Kind { SCRUB, SPRAY, PUMP, STICK }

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
}
const STICKER_TOOL := {"kind": Kind.STICK, "tip": Vector2(0.5, 0.5), "width": 0.2}

## Arızalar: her biri sırayla adımlar. Her adım: kind (etki türü), tool (rafta o adımın tek aleti), target (aracın
## hangi yerine etki eder: arac.gd). Son adım (süsleme) arızalardan sonra kendiliğinden eklenir (is_emri.gd steps).
##   camur: çamur lekeleri süngerle köpürür ("mud"), hortumla durulanır ("foam"), bezle kurulanır ("wet").
##   inik: basık lastik pompayla şişer ("tire").
const FAULTS := {
	"camur": {"steps": [
		{"kind": Kind.SCRUB, "tool": "sunger", "target": "mud"},
		{"kind": Kind.SPRAY, "tool": "hortum", "target": "foam"},
		{"kind": Kind.SCRUB, "tool": "bez", "target": "wet"},
	]},
	"inik": {"steps": [
		{"kind": Kind.PUMP, "tool": "pompa", "target": "tire"},
	]},
}
const FAULT_ORDER: Array[String] = ["camur", "inik"]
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
## STICK: çıkartma aracın üstünde bu kadar durursa parmak kalkmadan da yapışır (sn)
const PLACE_HOLD := 0.45
## Serbest süslemede araca en fazla bu kadar çıkartma konur
const MAX_STICKERS := 10
## Bir harekette en fazla bu kadar yol sayılır (parmak sıçrarsa adım birden bitmesin)
const MAX_STEP := 90.0

## En uzun aracın yarı boyu (tamponlarıyla; birim): korna ve raf bunun dışında durur
const HALF_LENGTH := 1.1

## Hiç dokunulmazsa sırası gelen alet kıpırdar / balon parlar (sn)
const HINT_DELAY := 6.0
## Müşteri sevinir (sonra aracına biner)
const CELEBRATION_TIME := 1.6
## Araç gelir / test sürüşüyle gider (sn)
const DRIVE_IN_TIME := 1.4
const DRIVE_OUT_TIME := 1.6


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
	# Raf sağda: geri düğmesi solda olduğundan alanın tepesinden başlar, alanın ortasında durur
	var tray_top := area.position.y + 30.0
	var tray_x := screen.x - right_pad - r - 14.0
	# Araç ortadan biraz sağda; dar ekranda (geniş güvenli alanla) raf yaklaşırsa sola kayar
	var tray_left := tray_x - r - 26.0
	var horn_r := clampf(unit * 0.22, 58.0, 66.0)
	var center_x := minf(area.get_center().x + 40.0, tray_left - horn_r * 2.0 - 22.0 - unit * HALF_LENGTH)
	# Askı panosu aracın üstünde duvarda (en uzun aracın tavanından yukarıda)
	var roof := ground_y - unit * 1.12
	var board_h := clampf(roof - 20.0 - (top + 30.0), 70.0, 120.0)
	return {
		"board": Rect2(center_x - unit * 0.55, roof - 20.0 - board_h, unit * 1.1, board_h),
		"unit": unit,
		"floor_y": floor_y,
		"ground_y": ground_y,
		"vehicle_at": Vector2(center_x, ground_y),
		"platform": Rect2(center_x - unit * 1.12, ground_y, unit * 2.24, floor_y - ground_y),
		"customer": customer,
		"customer_at": Vector2(area.position.x + 50.0 + customer * 0.4, floor_y + customer * 0.02),
		"horn": Vector2(center_x + unit * HALF_LENGTH + horn_r + 8.0, floor_y - horn_r - 16.0),
		"horn_radius": horn_r,
		"tray_center": Vector2(tray_x, area.get_center().y), "tray_radius": r,
		"tray_height": area.size.y - 60.0,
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
	return TOOLS[id]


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
			if not TOOLS.has(s.get("tool", "")):
				out.append("%s: alet TOOLS'ta yok: %s" % [name, s.get("tool", "")])
			elif TOOLS[s["tool"]]["kind"] != s["kind"]:
				out.append("%s: %s aletinin türü adımla uyuşmuyor" % [name, s["tool"]])
			if not s.get("target", "") in ["mud", "foam", "wet", "tire"]:
				out.append("%s: bilinmeyen hedef: %s" % [name, s.get("target", "")])
	return out
