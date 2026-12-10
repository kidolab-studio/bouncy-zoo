extends RefCounted
# Hayvan Dedektifi ayarları (tek yer). Oyun, testler ve çizim script'leri buradan okur.
# Konumlar tasarım biriminde: büro, olay yeri, şüpheli sırası ve buluş ekranın ortasındaki 1280x720'lik tasarım
# alanına göre (sol üst 0, 0); düğümler tasarım alanının sol üstüne konur, arka planlar ekranın tamamını kaplar.

## Etkileşim türleri (plan: ROADMAP.md 17. bölüm). 1. adımda SCAN, LIFT, PICK, RETURN var.
enum Kind { SCAN, LIFT, DUST, LAMP, PIECES, PICK, RETURN }

const ANIMALS: Array[String] = ["kedi", "kopek", "tavsan", "inek", "maymun", "fare", "ayi", "sincap", "panda", "kus"]

# --- İpuçları ---
## Hayvanların özellikleri (ipucu türleri): foot = ayak izi
const TRAITS := {
	"kedi": {"foot": "pati"},
	"kopek": {"foot": "pati"},
	"ayi": {"foot": "pati"},
	"panda": {"foot": "pati"},
	"inek": {"foot": "toynak"},
	"kus": {"foot": "kus"},
	"tavsan": {"foot": "uzun"},
	"maymun": {"foot": "el"},
	"sincap": {"foot": "el"},
	"fare": {"foot": "minik"},
}
## Ayak izi türleri (ipucu.gd çizer)
const FOOTPRINTS: Array[String] = ["pati", "toynak", "kus", "uzun", "el", "minik"]
## Birbirine benzeyen ayak izleri: kolay vakada aynı sırada gelmez
const SIMILAR_FEET: Array = [["pati", "minik"], ["el", "uzun"]]
## İpucu türleri (1. adımda yalnızca ayak izi)
const CLUE_KINDS: Array[String] = ["foot"]

## Kaybolan eşyalar (gorseller/esya_<ad>.svg)
const ITEMS: Array[String] = ["top", "ayi", "ucurtma"]

# --- Vaka (1. adım: tek tür vaka; günler 4. adımda) ---
const CASE_SUSPECTS := 3
const CASE_CLUES := 1

# --- Olay yerleri (tasarım alanında) ---
## spots: açıkta saklanan ipuçlarının yerleri (büyüteçle bulunur); covers: örtüler (dokununca kalkar; altında ipucu
## ya da sürpriz olur), kind: cali (çalı) / yaprak (yaprak yığını)
const PLACES := {
	"park": {
		"spots": [Vector2(540, 440), Vector2(760, 540), Vector2(250, 640), Vector2(930, 630)],
		"covers": [
			{"at": Vector2(300, 480), "kind": "cali"},
			{"at": Vector2(1010, 455), "kind": "cali"},
			{"at": Vector2(620, 625), "kind": "yaprak"},
		],
	},
}
const HORIZON_Y := 330.0               # gökyüzü ile çimenin sınırı
const COVER_RADIUS := 84.0             # örtünün dokunma yarıçapı
const SURPRISES: Array[String] = ["kelebek", "kurbaga"]
const FOOTPRINT_SIZE := 54.0           # olay yerindeki bir ayak izinin boyu
const TRAIL_STEP := Vector2(62, -18)   # izin bir adımı (üç iz)

# --- Büyüteç ---
const LENS_RADIUS := 92.0
const LENS_LIFT := 120.0               # cam parmağın bu kadar üstünde durur (parmak camı örtmesin)
const LENS_REST := Vector2(1130, 600)  # büyütecin ilk yeri
const LENS_FOLLOW := 16.0              # cam parmağa böyle yumuşakça gelir
const FIND_RADIUS := 52.0              # ipucunun ortası camın ortasına bu kadar yakınsa bulunmaya başlar
const FIND_TIME := 0.35                # bu kadar camın içinde kalınca bulunur
const IDLE_HINT_TIME := 5.0            # bu kadar dokunulmazsa en yakın ipucu ışıldar

# --- İpucu şeridi ve vaka rozeti (üstte) ---
const STRIP_CENTER := Vector2(640, 82)
const CARD_SIZE := 112.0
const CARD_GAP := 16.0
const BADGE_RADIUS := 56.0             # sağ üstte sahibin yüzü ve kaybolan eşya

# --- Büro ---
const DOOR_RECT := Rect2(70, 210, 170, 350)
const FLOOR_Y := 560.0
const OWNER_AT := Vector2(450, 620)
const OWNER_SIZE := 250.0
const OWL_AT := Vector2(1000, 478)     # baykuşun ayakları (masanın üstünde)
const OWL_SIZE := 210.0
const DESK_RECT := Rect2(830, 470, 330, 150)
const GO_BUTTON := Vector2(700, 610)   # "yola çık" düğmesi (büyüteç)
const GO_RADIUS := 74.0
const ENTER_TIME := 1.1                # sahibi kapıdan girip yerine yürür

# --- Şüpheli sırası ---
const LINEUP_Y := 610.0                # ayakların yüksekliği
const LINEUP_SIZE := 230.0
const LINEUP_SPACING := 300.0
const LINEUP_STEP := 36.0              # ipucuna uyan hayvan bu kadar öne adım atar
const BENCH_Y := 372.0                 # elenenlerin oturduğu bankın oturağı (ayaklarının yüksekliği)
const BENCH_SCALE := 0.62
const TRAIT_BUBBLE_TIME := 1.8         # hayvanın ayak izi balonu bu kadar açık kalır

# --- Buluş ---
const REVEAL_OWNER := Vector2(360, 620)
const REVEAL_BORROWER := Vector2(900, 620)
const REVEAL_SIZE := 260.0
const ITEM_SIZE := 120.0
const GRAB_RADIUS := 100.0
const RETURN_REACH := 170.0            # eşya sahibine bu kadar yakın bırakılınca verilir
const DRAG_LIFT := 40.0

# --- Süreler ---
const FADE_TIME := 0.5
const FOUND_PAUSE := 1.0               # son ipucu bulununca şüpheli sırasına geçmeden önce
const SOLVED_PAUSE := 1.0
const RETURN_PARTY_TIME := 2.6         # eşya geri verilince kutlama, sonra büroya dönülür


static func animal(id: String) -> DetectiveAnimalData:
	return load("res://oyunlar/hayvan_dedektifi/hayvanlar/%s.tres" % id)


static func item_texture(id: String) -> Texture2D:
	return load("res://oyunlar/hayvan_dedektifi/gorseller/esya_%s.svg" % id)


static func face_texture(id: String) -> Texture2D:
	return load("res://oyunlar/hayvan_dedektifi/gorseller/yuz_%s.svg" % id)


## Hayvanın bir ipucu türündeki değeri (ör. ayak izi: "pati")
static func trait_of(animal_id: String, kind: String) -> String:
	return TRAITS[animal_id][kind]


static func feet_similar(a: String, b: String) -> bool:
	for pair: Array in SIMILAR_FEET:
		if pair.has(a) and pair.has(b) and a != b:
			return true
	return false


## Şüphelilerin sıradaki yerleri (ayakları), ortada eşit aralıkla
static func lineup_positions(count: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var spacing := minf(LINEUP_SPACING, 1080.0 / maxf(count - 1, 1))
	for k in count:
		out.append(Vector2(640.0 + (k - (count - 1) / 2.0) * spacing, LINEUP_Y))
	return out


## Bankta oturma yerleri (elenenler soldan sağa)
static func bench_positions(count: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for k in count:
		out.append(Vector2(640.0 + (k - (count - 1) / 2.0) * 170.0, BENCH_Y))
	return out


## Şeritteki kartın dikdörtgeni (count kart ortalanır)
static func card_rect(index: int, count: int) -> Rect2:
	var width := count * CARD_SIZE + (count - 1) * CARD_GAP
	var x := STRIP_CENTER.x - width / 2.0 + index * (CARD_SIZE + CARD_GAP)
	return Rect2(x, STRIP_CENTER.y - CARD_SIZE / 2.0, CARD_SIZE, CARD_SIZE)


## Ayarlardaki tutarsızlıklar (açılışta ve testlerde denetlenir)
static func problems() -> Array[String]:
	var out: Array[String] = []
	for id in ANIMALS:
		if not TRAITS.has(id):
			out.append("TRAITS'te yok: " + id)
		elif not FOOTPRINTS.has(TRAITS[id]["foot"]):
			out.append("bilinmeyen ayak izi: %s" % id)
		if not ResourceLoader.exists("res://oyunlar/hayvan_dedektifi/hayvanlar/%s.tres" % id):
			out.append("hayvan verisi yok: " + id)
	for id in ITEMS:
		if not ResourceLoader.exists("res://oyunlar/hayvan_dedektifi/gorseller/esya_%s.svg" % id):
			out.append("eşya görseli yok: " + id)
	for place: String in PLACES:
		var info: Dictionary = PLACES[place]
		if info["spots"].size() + info["covers"].size() < CASE_CLUES + 1:
			out.append("%s: ipucu yeri az" % place)
		for at: Vector2 in info["spots"]:
			if at.y < HORIZON_Y + 60.0 or at.distance_to(LENS_REST) < LENS_RADIUS * 2.0:
				out.append("%s: ipucu yeri çimende değil ya da büyütecin üstünde: %s" % [place, at])
	return out
