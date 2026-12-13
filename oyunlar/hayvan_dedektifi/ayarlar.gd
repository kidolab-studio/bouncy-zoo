extends RefCounted
# Hayvan Dedektifi ayarları (tek yer). Oyun, testler ve çizim script'leri buradan okur.
# Konumlar tasarım biriminde: büro, olay yeri, şüpheli sırası ve buluş ekranın ortasındaki 1280x720'lik tasarım
# alanına göre (sol üst 0, 0); düğümler tasarım alanının sol üstüne konur, arka planlar ekranın tamamını kaplar.

## Etkileşim türleri (plan: ROADMAP.md 17. bölüm)
enum Kind { SCAN, LIFT, DUST, LAMP, PIECES, PICK, RETURN }

const ANIMALS: Array[String] = ["kedi", "kopek", "tavsan", "inek", "maymun", "fare", "ayi", "sincap", "panda", "kus"]

# --- İpuçları ---
## Hayvanların özellikleri (ipucu türleri): foot ayak izi, fur tüy rengi (FURS), food en sevdiği yiyecek (Hayvanları
## Besle'deki; gorseller/yiyecek_<ad>.svg). Aksesuar hayvanın değil vakanındır (her şüpheliye rastgele verilir).
const TRAITS := {
	"kedi": {"foot": "pati", "fur": "turuncu", "food": "balik"},
	"kopek": {"foot": "pati", "fur": "turuncu", "food": "kemik"},
	"ayi": {"foot": "pati", "fur": "kahve", "food": "bal"},
	"panda": {"foot": "pati", "fur": "beyaz", "food": "bambu"},
	"inek": {"foot": "toynak", "fur": "beyaz", "food": "ot"},
	"kus": {"foot": "kus", "fur": "mavi", "food": "tohum"},
	"tavsan": {"foot": "uzun", "fur": "beyaz", "food": "havuc"},
	"maymun": {"foot": "el", "fur": "kahve", "food": "muz"},
	"sincap": {"foot": "el", "fur": "turuncu", "food": "palamut"},
	"fare": {"foot": "minik", "fur": "gri", "food": "peynir"},
}
## Tüy renkleri (tutam çizimi: ana renk ve koyu ton); hayvanların çizimlerindeki renklerin kümeleri
const FURS := {
	"turuncu": [Color("ffa84d"), Color("c8742a")],
	"kahve": [Color("a8784e"), Color("6e4a2c")],
	"beyaz": [Color("f6f2fa"), Color("b9b0c8")],
	"gri": [Color("c3bbd9"), Color("8a80a8")],
	"mavi": [Color("5bb8f5"), Color("2f86c4")],
}
const FOODS: Array[String] = ["balik", "kemik", "bal", "bambu", "ot", "tohum", "havuc", "muz", "palamut", "peynir"]
## Aksesuarlar (aksesuar.gd çizer) ve renkleri (açık, ana, koyu)
const ACCESSORIES: Array[String] = ["sapka", "atki", "gozluk", "fiyonk"]
const ACCESSORY_COLORS := {
	"kirmizi": [Color("ffb0b0"), Color("f05a5a"), Color("c23a3a")],
	"mavi": [Color("c8e4ff"), Color("4f9df0"), Color("2f6fc0")],
	"sari": [Color("fff1b0"), Color("ffcc4d"), Color("d9a21e")],
	"yesil": [Color("d2f4c2"), Color("5cc24a"), Color("3a9030")],
}
## Ayak izi türleri (ipucu.gd çizer)
const FOOTPRINTS: Array[String] = ["pati", "toynak", "kus", "uzun", "el", "minik"]
## Birbirine benzeyen ayak izleri: kolay vakada aynı sırada gelmez
const SIMILAR_FEET: Array = [["pati", "minik"], ["el", "uzun"]]
## İpucu türleri: ayak izi, tüy, yiyecek kırıntısı, aksesuar parçası
const CLUE_KINDS: Array[String] = ["foot", "fur", "food", "accessory"]
## İpucunun olay yerinde nasıl bulunduğu: scan (açıkta, büyüteçle), lift (örtünün altında)

## Kaybolan eşyalar (gorseller/esya_<ad>.svg)
const ITEMS: Array[String] = ["top", "ayi", "ucurtma"]

# --- Günler (bir gün = 2 vaka) ---
## place: olay yeri (PLACES; dizi ise vaka başına rastgele), suspects: şüpheli sayısı, cases: iki vakanın sıralı ipucu
## türleri, color: aksesuar ipucunda aynı türün farklı renkleri de sırada olur (yalnızca renk ayırır).
## Yeni ipucu türü ilk geldiği gün tek başına gelir.
const DAYS: Array[Dictionary] = [
	{"place": "park", "suspects": 3, "cases": [["foot"], ["foot"]]},
	{"place": "park", "suspects": 3, "cases": [["foot"], ["foot"]]},
	{"place": "mutfak", "suspects": 4, "cases": [["food"], ["food"]]},
	{"place": "mutfak", "suspects": 4, "cases": [["foot", "food"], ["foot", "food"]]},
	{"place": "bahce", "suspects": 4, "cases": [["fur"], ["fur"]]},
	{"place": "bahce", "suspects": 4, "cases": [["fur", "foot"], ["foot", "fur"]]},
	{"place": "plaj", "suspects": 5, "cases": [["accessory"], ["accessory"]]},
	{"place": "plaj", "suspects": 5, "cases": [["foot", "accessory"], ["fur", "accessory"]]},
	{"place": "oyuncak", "suspects": 5, "cases": [["foot", "accessory"], ["fur", "accessory"]]},
	{"place": "kamp", "suspects": 5, "cases": [["fur", "foot"], ["foot", "food"]]},
	{"place": ["park", "mutfak", "bahce"], "suspects": 6, "color": true,
		"cases": [["foot", "fur", "accessory"], ["fur", "foot", "accessory"]]},
	{"place": ["plaj", "oyuncak", "kamp"], "suspects": 6, "color": true,
		"cases": [["foot", "fur", "accessory"], ["fur", "foot", "food"]]},
]
## Sonsuz dedektiflik: vakanın ipucu türleri bunlardan biri, şüpheli sayısı ENDLESS_SUSPECTS aralığında, yer rastgele
const ENDLESS_CASES: Array = [["foot", "food"], ["fur", "foot"], ["foot", "fur"], ["foot", "accessory"],
	["fur", "accessory"], ["foot", "fur", "accessory"], ["fur", "foot", "accessory"], ["fur", "foot", "food"]]
const ENDLESS_SUSPECTS := Vector2i(4, 6)
const CASES_PER_DAY := 2

# --- Olay yerleri (tasarım alanında; yerler.gd çizer) ---
## floor: zeminin başladığı yükseklik (ipuçları ve örtüler bunun altında); spots: açıkta saklanan ipuçlarının yerleri
## (büyüteçle bulunur); covers: örtüler (dokununca kalkar; altında ipucu ya da sürpriz olur; kind: cali, yaprak, kum,
## kutu, havlu, tencere, yastik, kova, saksi); dust: fırçayla toz sürülen yüzeylerin ortası (buzdolabı kapağı, pencere,
## kaya; ayak izi orada belirir); surprises: örtülerin altından çıkanlar; dark: gece (ekran loş, büyüteç yerine fener);
## frame: yırtık fotoğrafın parçalarının yerleştiği çerçeve (yalnızca oyuncak odası); lamp: gecede yanan fener
const PLACES := {
	"park": {
		"floor": 330.0,
		"spots": [Vector2(540, 440), Vector2(760, 540), Vector2(250, 640), Vector2(930, 630)],
		"covers": [
			{"at": Vector2(300, 480), "kind": "cali"},
			{"at": Vector2(1010, 455), "kind": "cali"},
			{"at": Vector2(620, 625), "kind": "yaprak"},
		],
		"dust": [],
		"surprises": ["kelebek", "kurbaga"],
	},
	"mutfak": {
		"floor": 400.0,
		"spots": [Vector2(540, 480), Vector2(780, 560), Vector2(240, 660), Vector2(900, 650)],
		"covers": [
			{"at": Vector2(250, 505), "kind": "havlu"},
			{"at": Vector2(620, 655), "kind": "kutu"},
			{"at": Vector2(960, 480), "kind": "tencere"},
		],
		"dust": [Vector2(1110, 290)],
		"surprises": ["ugur", "kelebek"],
	},
	"bahce": {
		"floor": 330.0,
		"spots": [Vector2(540, 440), Vector2(770, 540), Vector2(240, 650), Vector2(920, 640)],
		"covers": [
			{"at": Vector2(300, 470), "kind": "cali"},
			{"at": Vector2(980, 470), "kind": "saksi"},
			{"at": Vector2(640, 640), "kind": "yaprak"},
		],
		"dust": [Vector2(1120, 240)],
		"surprises": ["kelebek", "ugur", "kurbaga"],
	},
	"plaj": {
		"floor": 360.0,
		"spots": [Vector2(560, 470), Vector2(790, 560), Vector2(260, 650), Vector2(900, 650)],
		"covers": [
			{"at": Vector2(430, 560), "kind": "kum"},
			{"at": Vector2(640, 655), "kind": "havlu"},
			{"at": Vector2(990, 480), "kind": "kova"},
		],
		"dust": [Vector2(240, 410)],
		"surprises": ["yengec", "kelebek"],
	},
	"oyuncak": {
		"floor": 400.0,
		"spots": [Vector2(420, 520), Vector2(240, 660), Vector2(620, 650), Vector2(800, 500)],
		"covers": [
			{"at": Vector2(250, 500), "kind": "yastik"},
			{"at": Vector2(990, 470), "kind": "kutu"},
			{"at": Vector2(860, 650), "kind": "havlu"},
		],
		"dust": [Vector2(1120, 250)],
		"surprises": ["balon", "ugur"],
		"frame": Vector2(640, 440),
	},
	"kamp": {
		"floor": 360.0,
		"spots": [Vector2(540, 470), Vector2(780, 560), Vector2(250, 650), Vector2(910, 650)],
		"covers": [
			{"at": Vector2(300, 490), "kind": "cali"},
			{"at": Vector2(640, 650), "kind": "yaprak"},
			{"at": Vector2(990, 480), "kind": "kutu"},
		],
		"dust": [],
		"surprises": ["atesbocegi", "kurbaga"],
		"dark": true,
		"lamp": Vector2(960, 270),       # çadırdaki fener (loşlukta onun çevresi de aydınlık)
	},
}
## İpucunun bulunma yolu: scan (açıkta, büyüteçle), lift (örtünün altında), dust (yüzeyde fırçayla; yalnızca ayak
## izi), pieces (yırtık fotoğrafın parçalarını çerçeveye diz; yalnızca oyuncak odasında aksesuar ipucu)
const DUST_FROM_DAY := 4               # 5. günden sonra ayak izi bazen yüzeyde (fırça)
const DUST_CHANCE := 0.5
const DUST_SIZE := Vector2(150, 140)   # toz sürülen yüzeyin dokunma alanı
const DUST_RUB := 900.0                # iz bu kadar fırçalama yoluyla (px) tam belirir
const PIECES_PLACE := "oyuncak"
const PIECES_EASY := 2                 # 9. günde fotoğraf iki parça, sonra dört
const PIECES_HARD := 4
const PHOTO_SIZE := 150.0              # çerçevedeki fotoğrafın kenarı
const PIECE_SNAP := 80.0               # parça yerine bu kadar yakın bırakılınca oturur
const PIECE_STARTS: Array[Vector2] = [Vector2(-260, 150), Vector2(240, 160), Vector2(-300, -10), Vector2(300, 0)]
const DARK_ALPHA := 0.72               # gece sahnesinin loşluğu (fener halkası dışında)
const COVER_RADIUS := 84.0             # örtünün dokunma yarıçapı
const FOOTPRINT_SIZE := 54.0           # olay yerindeki bir ayak izinin boyu
const SCENE_CLUE_SIZE := 78.0          # olay yerindeki tüy, kırıntı ve aksesuar parçasının boyu
const TRAIL_STEP := Vector2(62, -18)   # izin bir adımı (üç iz)

# --- Büyüteç ---
const LENS_RADIUS := 92.0
const LENS_LIFT := 120.0               # cam parmağın bu kadar üstünde durur (parmak camı örtmesin)
const LENS_EDGE_ZONE := 170.0          # parmak alt kenara bu kadar yaklaşınca kayma azalır (cam en alta inebilsin)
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
const STARS_CENTER := Vector2(640, 62)  # gün yıldızları (büroda)
const STARS_WIDTH := 560.0
const BOARD_RECT := Rect2(320, 110, 300, 200)   # duvardaki vaka panosu (dokununca büyük pano açılır)
const BOOK_BUTTON_RADIUS := 52.0       # büronun sağ üstündeki iz defteri düğmesi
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
const LINEUP_WIDTH := 920.0            # en soldaki ile en sağdaki şüphelinin arası (çentikten uzak)
const LINEUP_STEP := 36.0              # ipucuna uyan hayvan bu kadar öne adım atar
const BENCH_Y := 372.0                 # elenenlerin oturduğu bankın oturağı (ayaklarının yüksekliği)
const BENCH_SCALE := 0.62
const TRAIT_BUBBLE_TIME := 1.8         # hayvanın ipucundaki özelliği (ayak izi, tüy...) balonda bu kadar açık kalır
const BENCH_SPACING := 150.0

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
const FORGIVE_DELAY := 1.2             # eşya verildikten sonra ödünç alan bu kadar utanır, sonra sahibi affeder
const PHOTO_DELAY := 1.9               # eşya verildikten sonra fotoğraf flaşı (barıştıktan sonra)
const RETURN_PARTY_TIME := 2.6         # flaştan sonra kutlama, sonra büroya dönülür
const DAY_END_TIME := 2.8              # gün sonu kutlaması (büroda), sonra yeni gün
const FINALE_TIME := 3.4               # son gün bitince büyük kutlama, sonra final ekranı


static func animal(id: String) -> DetectiveAnimalData:
	return load("res://oyunlar/hayvan_dedektifi/hayvanlar/%s.tres" % id)


static func item_texture(id: String) -> Texture2D:
	return load("res://oyunlar/hayvan_dedektifi/gorseller/esya_%s.svg" % id)


static func face_texture(id: String) -> Texture2D:
	return load("res://oyunlar/hayvan_dedektifi/gorseller/yuz_%s.svg" % id)


static func food_texture(id: String) -> Texture2D:
	return load("res://oyunlar/hayvan_dedektifi/gorseller/yiyecek_%s.svg" % id)


## Hayvanın bir ipucu türündeki değeri (ör. ayak izi: "pati"); aksesuar vakaya bağlıdır (vaka.gd trait)
static func trait_of(animal_id: String, kind: String) -> String:
	return TRAITS[animal_id][kind]


## Aksesuarın değeri ("sapka:kirmizi") ve geri çözümü
static func accessory_key(acc: Dictionary) -> String:
	return "%s:%s" % [acc["kind"], acc["color"]]


static func accessory_from_key(key: String) -> Dictionary:
	return {"kind": key.get_slice(":", 0), "color": key.get_slice(":", 1)}


## Günün tanımı (sonsuzda rastgele); yeri dizi olan günde vaka başına yer vaka.gd seçer
static func day_info(day: int, endless: bool, rng: RandomNumberGenerator) -> Dictionary:
	if not endless:
		var info: Dictionary = DAYS[clampi(day, 0, DAYS.size() - 1)].duplicate()
		info["index"] = clampi(day, 0, DAYS.size() - 1)
		return info
	var cases: Array = []
	for k in CASES_PER_DAY:
		cases.append(ENDLESS_CASES[rng.randi() % ENDLESS_CASES.size()])
	return {"place": PLACES.keys(), "suspects": rng.randi_range(ENDLESS_SUSPECTS.x, ENDLESS_SUSPECTS.y),
		"color": true, "cases": cases, "index": DAYS.size()}


static func feet_similar(a: String, b: String) -> bool:
	for pair: Array in SIMILAR_FEET:
		if pair.has(a) and pair.has(b) and a != b:
			return true
	return false


## Şüphelilerin sıradaki yerleri (ayakları), ortada eşit aralıkla
static func lineup_positions(count: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var spacing := minf(LINEUP_SPACING, LINEUP_WIDTH / maxf(count - 1, 1))
	for k in count:
		out.append(Vector2(640.0 + (k - (count - 1) / 2.0) * spacing, LINEUP_Y))
	return out


## Bankta oturma yerleri (elenenler soldan sağa)
static func bench_positions(count: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for k in count:
		out.append(Vector2(640.0 + (k - (count - 1) / 2.0) * BENCH_SPACING, BENCH_Y))
	return out


## Şeritteki kartın dikdörtgeni (count kart ortalanır)
## Büyüteç parmağın LENS_LIFT üstünde durur; parmak alt kenara (bottom) LENS_EDGE_ZONE kadar yaklaşınca kayma
## yumuşakça azalır (kenarda sıfır), yoksa cam en alttaki ipuçlarına inemez (parmak ekranın dışına çıkmak zorunda kalırdı)
static func lens_for(finger: Vector2, bottom: float) -> Vector2:
	return finger - Vector2(0, LENS_LIFT * clampf((bottom - finger.y) / LENS_EDGE_ZONE, 0.0, 1.0))


## lens_for'un tersi: camı hedefe getiren parmak yeri (ipucu eli ve testler). Cam alt kenardan LENS_RADIUS'tan
## aşağı inemez; daha aşağıdaki hedef için cam inebildiği en alt noktaya getirilir (ipucu yine camın içinde kalır)
static func finger_for_lens(target: Vector2, bottom: float) -> Vector2:
	target.y = minf(target.y, bottom - LENS_RADIUS)
	if target.y + LENS_LIFT <= bottom - LENS_EDGE_ZONE:
		return target + Vector2(0, LENS_LIFT)
	return Vector2(target.x, (target.y + LENS_LIFT * bottom / LENS_EDGE_ZONE) / (1.0 + LENS_LIFT / LENS_EDGE_ZONE))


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
		else:
			if not FOOTPRINTS.has(TRAITS[id]["foot"]):
				out.append("bilinmeyen ayak izi: %s" % id)
			if not FURS.has(TRAITS[id]["fur"]):
				out.append("bilinmeyen tüy: %s" % id)
			if not FOODS.has(TRAITS[id]["food"]):
				out.append("bilinmeyen yiyecek: %s" % id)
		if not ResourceLoader.exists("res://oyunlar/hayvan_dedektifi/hayvanlar/%s.tres" % id):
			out.append("hayvan verisi yok: " + id)
	for id in ITEMS:
		if not ResourceLoader.exists("res://oyunlar/hayvan_dedektifi/gorseller/esya_%s.svg" % id):
			out.append("eşya görseli yok: " + id)
	for id in FOODS:
		if not ResourceLoader.exists("res://oyunlar/hayvan_dedektifi/gorseller/yiyecek_%s.svg" % id):
			out.append("yiyecek görseli yok: " + id)
	for k in DAYS.size():
		var info: Dictionary = DAYS[k]
		for case_kinds: Array in info["cases"]:
			if case_kinds.size() >= info["suspects"]:
				out.append("%d. gün: ipucu sayısı şüphelilerden az olmalı" % (k + 1))
			for kind: String in case_kinds:
				if not CLUE_KINDS.has(kind):
					out.append("%d. gün: bilinmeyen ipucu türü %s" % [k + 1, kind])
	for k in DAYS.size():
		var places: Array = DAYS[k]["place"] if DAYS[k]["place"] is Array else [DAYS[k]["place"]]
		for place: String in places:
			if not PLACES.has(place):
				out.append("%d. gün: bilinmeyen yer %s" % [k + 1, place])
	for place: String in PLACES:
		var info: Dictionary = PLACES[place]
		if info["spots"].size() < 3:
			out.append("%s: ipucu yeri az" % place)
		var floor_y: float = info["floor"]
		for at: Vector2 in info["spots"]:
			if at.y < floor_y + 40.0 or at.distance_to(LENS_REST) < LENS_RADIUS * 2.0:
				out.append("%s: ipucu yeri zeminde değil ya da büyütecin üstünde: %s" % [place, at])
		for cover: Dictionary in info["covers"]:
			if cover["at"].distance_to(LENS_REST) < COVER_RADIUS + LENS_RADIUS:
				out.append("%s: örtü büyütecin üstünde: %s" % [place, cover["at"]])
			for at: Vector2 in info["spots"]:
				if at.distance_to(cover["at"]) < COVER_RADIUS + 60.0:
					out.append("%s: ipucu yeri örtüye çok yakın: %s" % [place, at])
		for at: Vector2 in info["dust"]:
			var rect := Rect2(at - DUST_SIZE / 2.0, DUST_SIZE)
			if at.distance_to(LENS_REST) < LENS_RADIUS + DUST_SIZE.x:
				out.append("%s: toz yüzeyi büyütecin üstünde" % place)
			for cover: Dictionary in info["covers"]:
				if rect.grow(COVER_RADIUS).has_point(cover["at"]):
					out.append("%s: toz yüzeyi örtüye çok yakın" % place)
			if rect.position.x < 160.0 or rect.end.x > 1200.0 or rect.position.y < 160.0:
				out.append("%s: toz yüzeyi kenara / şeride çok yakın" % place)
		if info.get("surprises", []).is_empty():
			out.append("%s: sürpriz yok" % place)
	return out
