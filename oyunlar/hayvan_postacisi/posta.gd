extends RefCounted
# Günün postası (sahneden bağımsız üretici; tablo testi binlerce gün üretip denetler). Günün tanımından (ayarlar.gd
# DAYS / ENDLESS: anahtarlar, ev sayısı, mektup sayısı, en büyük numara) evleri ve mektupları seçer:
#   - evler, günün her anahtarında birbirinden ayırt edilir: aynı şekil, aynı numara aynı gün iki evde olmaz; renk
#     anahtarında birbirine benzeyen renkler (CLASHES), hayvan anahtarında siluetleri benzeyen hayvanlar
#     (SILHOUETTE_CLASHES) aynı gün gelmez; numara anahtarında evlerin numarası en çok "numbers";
#   - her eve en az bir mektup, kalanlar rastgele evlere; günün her anahtarı en az bir mektupta;
#   - mektuplar karışık sırayla gelir, art arda aynı eve giden iki mektup olabildiğince gelmez.
#   - gişe günlerinde bir paket: alıcı günün evlerinden biri, gönderen başka bir hayvan, eşyanın ağırlığı en çok
#     "stamps", raftaki kutular doğru boy + çeldiriciler (karışık).
# Sonuç: {"houses": [hayvan...] (gözlerin sırası), "letters": [{"to": hayvan, "key": anahtar}...],
#   "parcel": {"to", "from", "item", "size", "weight", "boxes": [boy...]} ya da {}}.

const Settings := preload("res://oyunlar/hayvan_postacisi/ayarlar.gd")


static func make_day(info: Dictionary, pool: Array = Settings.ANIMALS) -> Dictionary:
	var keys: Array = info["keys"]
	var houses := pick_houses(int(info["houses"]), keys, int(info.get("numbers", 5)), pool)
	var to: Array[String] = []
	for id: String in houses:
		to.append(id)
	while to.size() < int(info["letters"]):
		to.append(houses.pick_random())
	var letter_keys: Array = keys.duplicate()
	while letter_keys.size() < to.size():
		letter_keys.append(keys.pick_random())
	letter_keys.shuffle()
	to = _spread(to)
	var letters: Array[Dictionary] = []
	for i in to.size():
		letters.append({"to": to[i], "key": letter_keys[i]})
	return {"houses": houses, "letters": letters, "parcel": make_parcel(info.get("parcel", {}), houses)}


static func make_parcel(spec: Dictionary, houses: Array) -> Dictionary:
	if spec.is_empty() or houses.is_empty():
		return {}
	var to: String = houses.pick_random()
	var senders := Settings.ANIMALS.filter(func(a: String) -> bool: return a != to)
	var items := Settings.ITEMS.keys().filter(func(i: String) -> bool: return int(Settings.ITEMS[i]["weight"]) <= int(spec["stamps"]))
	var item: String = items.pick_random()
	var size: String = Settings.ITEMS[item]["size"]
	var boxes: Array[String] = [size]
	var others := Settings.BOX_ORDER.filter(func(s: String) -> bool: return s != size)
	others.shuffle()
	for s: String in others:
		if boxes.size() < int(spec["boxes"]):
			boxes.append(s)
	boxes.shuffle()
	return {"to": to, "from": senders.pick_random(), "item": item, "size": size,
		"weight": int(Settings.ITEMS[item]["weight"]), "boxes": boxes}


## Günün evleri: rastgele sırayla, günün anahtarlarında birbirinden ayırt edilenler
static func pick_houses(count: int, keys: Array, max_number: int, pool: Array) -> Array[String]:
	var best: Array[String] = []
	for attempt in 60:
		var order := pool.duplicate()
		order.shuffle()
		var chosen: Array[String] = []
		for id: String in order:
			if chosen.size() >= count:
				break
			if fits(id, chosen, keys, max_number):
				chosen.append(id)
		if chosen.size() >= count:
			return chosen
		if chosen.size() > best.size():
			best = chosen
	return best


## Ev, seçilmiş evlerle günün anahtarlarında karışmaz mı
static func fits(id: String, chosen: Array, keys: Array, max_number: int) -> bool:
	var house: Dictionary = Settings.HOUSES[id]
	if "number" in keys and int(house["number"]) > max_number:
		return false
	for other: String in chosen:
		var o: Dictionary = Settings.HOUSES[other]
		if "shape" in keys and o["shape"] == house["shape"]:
			return false
		if "number" in keys and o["number"] == house["number"]:
			return false
		if "color" in keys and clash(o["color"], house["color"]):
			return false
		if "animal" in keys and _in_pair(id, other, Settings.SILHOUETTE_CLASHES):
			return false
	return true


static func clash(a: String, b: String) -> bool:
	if a == b:
		return true
	return _in_pair(a, b, Settings.CLASHES)


static func _in_pair(a: String, b: String, pairs: Array) -> bool:
	for pair: Array in pairs:
		if a in pair and b in pair:
			return true
	return false


# Art arda aynı eve giden mektuplar ayrılır (olabildiğince)
static func _spread(to: Array[String]) -> Array[String]:
	var out := to.duplicate()
	for attempt in 30:
		out.shuffle()
		var ok := true
		for i in range(1, out.size()):
			if out[i] == out[i - 1]:
				ok = false
				break
		if ok:
			break
	return out


## Üretilen günün denetimi (tablo testi)
static func problems(day: Dictionary, info: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var houses: Array = day["houses"]
	var letters: Array = day["letters"]
	if houses.size() != int(info["houses"]):
		out.append("ev sayısı %d, olmalı %d" % [houses.size(), int(info["houses"])])
	if letters.size() != int(info["letters"]):
		out.append("mektup sayısı %d, olmalı %d" % [letters.size(), int(info["letters"])])
	for i in houses.size():
		if not fits(houses[i], houses.slice(0, i), info["keys"], int(info.get("numbers", 5))):
			out.append("%s öteki evlerle karışıyor" % houses[i])
	var used_keys := {}
	var got := {}
	for l: Dictionary in letters:
		if not l["to"] in houses:
			out.append("mektup günün evine gitmiyor: %s" % l["to"])
		if not l["key"] in info["keys"]:
			out.append("mektubun anahtarı günün anahtarı değil: %s" % l["key"])
		used_keys[l["key"]] = true
		got[l["to"]] = true
	for k: String in info["keys"]:
		if letters.size() >= info["keys"].size() and not used_keys.has(k):
			out.append("anahtar hiç kullanılmadı: %s" % k)
	for id: String in houses:
		if not got.has(id):
			out.append("eve mektup yok: %s" % id)
	var spec: Dictionary = info.get("parcel", {})
	var parcel: Dictionary = day.get("parcel", {})
	if spec.is_empty() != parcel.is_empty():
		out.append("paket günün tanımına uymuyor")
	elif not parcel.is_empty():
		if not parcel["to"] in houses or parcel["from"] == parcel["to"]:
			out.append("paketin alıcısı / göndereni yanlış")
		if int(parcel["weight"]) > int(spec["stamps"]) or parcel["size"] != Settings.ITEMS[parcel["item"]]["size"]:
			out.append("paketin eşyası günün tanımına uymuyor: %s" % parcel["item"])
		var boxes: Array = parcel["boxes"]
		var unique := {}
		for b: String in boxes:
			unique[b] = true
		if boxes.size() != int(spec["boxes"]) or not parcel["size"] in boxes or unique.size() != boxes.size():
			out.append("raftaki kutular yanlış: %s" % [boxes])
	return out
