extends RefCounted
# Vaka üreticisi (sahneden bağımsız; testler de kullanır). Bir vaka: eşyasını kaybeden sahibi, eşya, eşyayı ödünç
# alan hayvan, şüpheli sırası (ödünç alan dahil, karışık), her şüphelinin aksesuarı, sıralı ipuçları, olay yeri ve
# ipuçlarının yerleri.
# Eleme: ipuçları sırayla uygulanır; her ipucu sırada kalanlardan en az birini eler, sonunda yalnızca ödünç alan kalır.
# Üretim: her ipucunun eleyeceği en az bir "yanlış iz" hayvanı seçilir; i. ipucunda elenen hayvan önceki ipuçlarında
# ödünç alanla aynıdır (yoksa daha önce elenirdi), i.'de farklıdır. Aksesuar vakaya göre verilir (gerektiğinde ödünç
# alanınkiyle aynı ya da farklı). Uymayan dağılımda baştan denenir.
# İpuçlarının bulunma yolu (find): scan (açıkta, büyüteçle), lift (örtünün altında), dust (5. günden sonra ayak izi
# bazen yüzeyde, fırçayla), pieces (oyuncak odasında aksesuar ipucu yırtık fotoğrafta: parçalar çerçeveye dizilir).

const Settings := preload("res://oyunlar/hayvan_dedektifi/ayarlar.gd")

const ATTEMPTS := 400


## Yeni vaka. day: günün tanımı (ayarlar.gd DAYS / day_info), index: günün kaçıncı vakası, avoid_owner: son vakanın
## sahibi (art arda aynı hayvan gelmesin)
static func make_case(rng: RandomNumberGenerator, day: Dictionary, index: int, avoid_owner: String = "") -> Dictionary:
	var kinds: Array = day["cases"][index % day["cases"].size()]
	var suspects: int = day["suspects"]
	for attempt in ATTEMPTS:
		var made := _try(rng, kinds, suspects, bool(day.get("color", false)), avoid_owner)
		if not made.is_empty():
			made["place"] = _pick_place(rng, day["place"])
			_place_clues(rng, made, int(day.get("index", 0)))
			return made
	push_error("Hayvan Dedektifi: vaka üretilemedi %s" % [kinds])
	return make_case(rng, Settings.DAYS[0], 0, avoid_owner)


static func _pick_place(rng: RandomNumberGenerator, place: Variant) -> String:
	var options: Array = place if place is Array else [place]
	options = options.filter(func(p: String) -> bool: return Settings.PLACES.has(p))
	if options.is_empty():
		return "park"
	return options[rng.randi() % options.size()]


static func _try(rng: RandomNumberGenerator, kinds: Array, count: int, by_color: bool, avoid_owner: String) -> Dictionary:
	var pool := Settings.ANIMALS.duplicate()
	pool.erase(avoid_owner)
	var owner: String = pool[rng.randi() % pool.size()]
	var free := Settings.ANIMALS.duplicate()
	free.erase(owner)
	var borrower: String = free[rng.randi() % free.size()]
	free.erase(borrower)
	var accessories := {borrower: _random_accessory(rng)}
	# Hangi ipucunda kim elenecek: önce her ipucuna bir hayvan, kalanlar uygun adayı olan ipuçlarına rastgele
	var decoys: Array[String] = []
	for n in count - 1:
		var slot := n
		if n >= kinds.size():
			var open: Array[int] = []
			for i in kinds.size():
				if free.any(func(a: String) -> bool: return _fits(a, borrower, kinds, i)):
					open.append(i)
			if open.is_empty():
				return {}
			slot = open[rng.randi() % open.size()]
		var options := free.filter(func(a: String) -> bool: return _fits(a, borrower, kinds, slot))
		if options.is_empty():
			return {}
		var pick: String = options[rng.randi() % options.size()]
		free.erase(pick)
		decoys.append(pick)
		accessories[pick] = _decoy_accessory(rng, accessories[borrower], kinds, slot, by_color)
	var suspects: Array[String] = [borrower]
	suspects.append_array(decoys)
	_shuffle(suspects, rng)
	var clues: Array[Dictionary] = []
	for kind: String in kinds:
		var value := Settings.accessory_key(accessories[borrower]) if kind == "accessory" else Settings.trait_of(borrower, kind)
		clues.append({"kind": kind, "value": value, "find": "scan", "cover": -1, "at": Vector2.ZERO})
	return {
		"owner": owner, "borrower": borrower, "item": Settings.ITEMS[rng.randi() % Settings.ITEMS.size()],
		"suspects": suspects, "accessories": accessories, "clues": clues, "surprises": {},
	}


# i. ipucunda elenecek hayvan: önceki (aksesuar olmayan) ipuçlarında ödünç alanla aynı, i.'de farklı (aksesuar
# ipucunda farkı aksesuar verir); ayak izinde benzer izler (pati-minik, el-uzun) çeldirici olmaz
static func _fits(animal: String, borrower: String, kinds: Array, i: int) -> bool:
	for j in i:
		if kinds[j] != "accessory" and Settings.trait_of(animal, kinds[j]) != Settings.trait_of(borrower, kinds[j]):
			return false
	var kind: String = kinds[i]
	if kind == "accessory":
		return true
	var mine := Settings.trait_of(animal, kind)
	var theirs := Settings.trait_of(borrower, kind)
	if mine == theirs:
		return false
	return not (kind == "foot" and Settings.feet_similar(mine, theirs))


static func _random_accessory(rng: RandomNumberGenerator) -> Dictionary:
	var colors := Settings.ACCESSORY_COLORS.keys()
	return {"kind": Settings.ACCESSORIES[rng.randi() % Settings.ACCESSORIES.size()], "color": colors[rng.randi() % colors.size()]}


# i. ipucunda elenen hayvanın aksesuarı: önceki ipuçlarından biri aksesuarsa ödünç alanınkiyle aynı; i. ipucu
# aksesuarsa farklı (renkli günde aynı tür başka renk de olabilir, değilse türü farklı); yoksa rastgele
static func _decoy_accessory(rng: RandomNumberGenerator, theirs: Dictionary, kinds: Array, i: int, by_color: bool) -> Dictionary:
	if kinds.slice(0, i).has("accessory"):
		return theirs.duplicate()
	if kinds[i] != "accessory":
		return _random_accessory(rng)
	for k in 50:
		var acc := _random_accessory(rng)
		if by_color and rng.randf() < 0.6:
			acc["kind"] = theirs["kind"]
		if acc["kind"] == theirs["kind"] and (not by_color or acc["color"] == theirs["color"]):
			continue
		return acc
	return {"kind": Settings.ACCESSORIES[(Settings.ACCESSORIES.find(theirs["kind"]) + 1) % Settings.ACCESSORIES.size()], "color": theirs["color"]}


# İpuçlarının yerleri ve bulunma yolları; ipucu olmayan örtülerin altında yerin sürprizleri
static func _place_clues(rng: RandomNumberGenerator, made: Dictionary, day_index: int) -> void:
	var info: Dictionary = Settings.PLACES[made["place"]]
	var free_spots: Array = info["spots"].duplicate()
	var free_covers: Array = range(info["covers"].size())
	var free_dust: Array = info["dust"].duplicate()
	_shuffle(free_spots, rng)
	_shuffle(free_covers, rng)
	for clue: Dictionary in made["clues"]:
		if clue["kind"] == "accessory" and made["place"] == Settings.PIECES_PLACE and info.has("frame"):
			clue["find"] = "pieces"
			clue["at"] = info["frame"]
			clue["pieces"] = Settings.PIECES_EASY if day_index <= 8 else Settings.PIECES_HARD
		elif clue["kind"] == "foot" and day_index >= Settings.DUST_FROM_DAY and not free_dust.is_empty() and rng.randf() < Settings.DUST_CHANCE:
			clue["find"] = "dust"
			clue["at"] = free_dust.pop_back()
		elif (rng.randf() < 0.4 or free_spots.is_empty()) and not free_covers.is_empty():
			clue["find"] = "lift"
			clue["cover"] = free_covers.pop_back()
			clue["at"] = info["covers"][clue["cover"]]["at"]
		else:
			clue["at"] = free_spots.pop_back()
	var surprises := {}
	var kinds: Array = info["surprises"]
	for cover: int in free_covers:
		surprises[cover] = kinds[rng.randi() % kinds.size()]
	made["surprises"] = surprises


## Hayvanın bu vakada bir ipucu türündeki değeri (aksesuar vakaya bağlı)
static func trait_value(case: Dictionary, animal: String, kind: String) -> String:
	if kind == "accessory":
		return Settings.accessory_key(case["accessories"][animal])
	return Settings.trait_of(animal, kind)


## Hayvan ipucuna uyuyor mu
static func matches(case: Dictionary, animal: String, clue: Dictionary) -> bool:
	return trait_value(case, animal, clue["kind"]) == clue["value"]


static func filter(case: Dictionary, ids: Array, clue: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id: String in ids:
		if matches(case, id, clue):
			out.append(id)
	return out


## Vakanın kuralları: tek çözüm, her ipucu en az bir hayvanı eler, son küme yalnızca ödünç alan, sahibi şüpheli
## değil, her şüphelinin aksesuarı var, ipuçlarının yerleri farklı
static func problems(case: Dictionary, expected_suspects: int = -1) -> Array[String]:
	var out: Array[String] = []
	var suspects: Array = case["suspects"]
	if suspects.has(case["owner"]):
		out.append("sahibi şüpheli")
	if not suspects.has(case["borrower"]):
		out.append("ödünç alan sırada yok")
	if expected_suspects > 0 and suspects.size() != expected_suspects:
		out.append("şüpheli sayısı %d" % suspects.size())
	for id: String in suspects:
		if suspects.count(id) > 1:
			out.append("aynı hayvan iki kez: " + id)
		if not case["accessories"].has(id):
			out.append("aksesuarsız: " + id)
	var left: Array = suspects.duplicate()
	for clue: Dictionary in case["clues"]:
		var kept := filter(case, left, clue)
		if kept.size() == left.size():
			out.append("ipucu kimseyi elemiyor: %s" % clue["value"])
		left = kept
	if left != [case["borrower"]]:
		out.append("çözüm tek değil: %s" % [left])
	var spots := {}
	for clue: Dictionary in case["clues"]:
		if spots.has(clue["at"]):
			out.append("iki ipucu aynı yerde")
		spots[clue["at"]] = true
	return out


static func _shuffle(array: Array, rng: RandomNumberGenerator) -> void:
	for i in range(array.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp: Variant = array[i]
		array[i] = array[j]
		array[j] = tmp
