extends RefCounted
# Vaka üreticisi (sahneden bağımsız; testler de kullanır). Bir vaka: eşyasını kaybeden sahibi, eşya, eşyayı ödünç
# alan hayvan, şüpheli sırası (ödünç alan dahil, karışık), sıralı ipuçları, olay yeri ve ipuçlarının yerleri.
# 1. adım: tek ipucu (ayak izi), 3 şüpheli, park; ödünç alanın ayak izi sırada tektir, benzer izler aynı sırada gelmez.
# İpuçlarının dört türü, aksesuarlar ve 3-6 şüpheli 2. adımda gelir.

const Settings := preload("res://oyunlar/hayvan_dedektifi/ayarlar.gd")


## Yeni vaka. avoid_owner: son vakanın sahibi (art arda aynı hayvan gelmesin)
static func make_case(rng: RandomNumberGenerator, avoid_owner: String = "") -> Dictionary:
	var pool := Settings.ANIMALS.duplicate()
	pool.erase(avoid_owner)
	var owner: String = pool[rng.randi() % pool.size()]
	var candidates := Settings.ANIMALS.duplicate()
	candidates.erase(owner)
	var borrower: String = candidates[rng.randi() % candidates.size()]
	var foot := Settings.trait_of(borrower, "foot")
	# Öteki şüpheliler: ayak izi ödünç alanınkinden (ve birbirinden çok benzemeyecek kadar) farklı
	var others: Array[String] = []
	var rest := candidates.duplicate()
	rest.erase(borrower)
	_shuffle(rest, rng)
	for id: String in rest:
		if others.size() >= Settings.CASE_SUSPECTS - 1:
			break
		var other_foot := Settings.trait_of(id, "foot")
		if other_foot == foot or Settings.feet_similar(other_foot, foot):
			continue
		others.append(id)
	var suspects: Array[String] = [borrower]
	suspects.append_array(others)
	_shuffle(suspects, rng)
	var place := "park"
	var info: Dictionary = Settings.PLACES[place]
	# İpucunun yeri: açıkta (büyüteçle) ya da bir örtünün altında
	var clues: Array[Dictionary] = []
	var free_spots: Array = info["spots"].duplicate()
	var free_covers: Array = range(info["covers"].size())
	_shuffle(free_spots, rng)
	_shuffle(free_covers, rng)
	for k in Settings.CASE_CLUES:
		var clue := {"kind": "foot", "value": foot, "cover": -1, "at": Vector2.ZERO}
		if rng.randf() < 0.4 and not free_covers.is_empty():
			clue["cover"] = free_covers.pop_back()
			clue["at"] = info["covers"][clue["cover"]]["at"]
		else:
			clue["at"] = free_spots.pop_back()
		clues.append(clue)
	# İpucu olmayan örtülerin altında sürpriz
	var surprises := {}
	for cover: int in free_covers:
		surprises[cover] = Settings.SURPRISES[rng.randi() % Settings.SURPRISES.size()]
	return {
		"owner": owner, "borrower": borrower, "item": Settings.ITEMS[rng.randi() % Settings.ITEMS.size()],
		"suspects": suspects, "clues": clues, "place": place, "surprises": surprises,
	}


## Hayvan ipucuna uyuyor mu
static func matches(animal_id: String, clue: Dictionary) -> bool:
	return Settings.trait_of(animal_id, clue["kind"]) == clue["value"]


static func filter(ids: Array, clue: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id: String in ids:
		if matches(id, clue):
			out.append(id)
	return out


## Vakanın kuralları: tek çözüm, her ipucu en az bir hayvanı eler, son küme yalnızca ödünç alan, sahibi şüpheli değil
static func problems(case: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var suspects: Array = case["suspects"]
	if suspects.has(case["owner"]):
		out.append("sahibi şüpheli")
	if not suspects.has(case["borrower"]):
		out.append("ödünç alan sırada yok")
	if suspects.size() != Settings.CASE_SUSPECTS:
		out.append("şüpheli sayısı %d" % suspects.size())
	var left: Array = suspects.duplicate()
	for clue: Dictionary in case["clues"]:
		var kept := filter(left, clue)
		if kept.size() == left.size():
			out.append("ipucu kimseyi elemiyor: %s" % clue["value"])
		left = kept
	if left != [case["borrower"]]:
		out.append("çözüm tek değil: %s" % [left])
	return out


static func _shuffle(array: Array, rng: RandomNumberGenerator) -> void:
	for i in range(array.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp: Variant = array[i]
		array[i] = array[j]
		array[j] = tmp
