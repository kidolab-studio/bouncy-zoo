extends RefCounted
# Randevu (sahneden bağımsız; Tamirhane is_emri.gd'nin karşılığı): müşterinin istediği hizmetler, saçının geldiği hali
# ve balonda gösterilen hedef hali. Oyun ve testler kullanır.

const Settings := preload("res://oyunlar/hayvan_kuaforu/ayarlar.gd")


## Yeni randevu: hayvan ve hizmetler (SERVICE_ORDER sırasına dizilir). info: günün bilgisi (ayarlar.gd day_info:
## choices, knots / nails üst sınırı, patterns); boşsa ayarların en geniş aralıkları.
##   color: saçın rengi; length: hedef boy (LENGTHS); count: tutam sayısı;
##   knots: düğümlü tutamların sırası (dugum), dirt: tozlu tutamların sırası (yikama);
##   dye: boyanacak renk (boya; saçın renginden farklı), clip: tokanın şekli (toka), nail: oje rengi ve nails: tırnak
##   sayısı (tirnak); pattern: bukle deseni ve curls: kıvrılacak tutamların sırası (bukle; desende "B" olanlar);
##   choices: seçim adımında raftaki seçenek sayısı (doğrusu dahil).
static func make(animal: String, services: Array, info: Dictionary = {}) -> Dictionary:
	var count := int(Settings.hair_info(animal)["count"])
	var sorted := services.duplicate()
	sorted.sort_custom(func(a: String, b: String) -> bool: return Settings.SERVICE_ORDER.find(a) < Settings.SERVICE_ORDER.find(b))
	var order := {
		"animal": animal,
		"services": sorted,
		"color": Settings.NATURAL_COLORS.pick_random(),
		"length": Settings.LENGTH_ORDER.pick_random() if "kesim" in services else "orta",
		"count": count,
		"knots": [],
		"dirt": [],
		"dye": "",
		"clip": "",
		"nail": "",
		"nails": 0,
		"pattern": "",
		"curls": [],
		"choices": int(info.get("choices", randi_range(Settings.CHOICES.x, Settings.CHOICES.y))),
	}
	if "dugum" in services:
		order["knots"] = _pick(count, randi_range(Settings.KNOTS.x, mini(int(info.get("knots", Settings.KNOTS.y)), count)))
	if "yikama" in services:
		order["dirt"] = _pick(count, randi_range(Settings.DIRT.x, mini(Settings.DIRT.y, count)))
	if "boya" in services:
		var colors := Settings.DYE_FAVORITES if randf() < 0.75 else Settings.COLOR_ORDER
		order["dye"] = colors.filter(func(c: String) -> bool: return c != order["color"]).pick_random()
	if "toka" in services:
		order["clip"] = Settings.CLIP_SHAPES.pick_random()
	if "tirnak" in services:
		order["nail"] = Settings.NAIL_ORDER.pick_random()
		order["nails"] = randi_range(Settings.NAILS.x, int(info.get("nails", Settings.NAILS.y)))
	if "bukle" in services:
		order["pattern"] = info.get("patterns", Settings.PATTERNS).pick_random()
		order["curls"] = curls_of(order["pattern"], count)
	return order


## Desene göre kıvrılacak tutamlar: tutam i'nin harfi pattern[i % boy], "B" olanlar
static func curls_of(pattern: String, count: int) -> Array:
	var out := []
	for i in count:
		if pattern[i % pattern.length()] == "B":
			out.append(i)
	return out


# count tutamın arasından amount tanesinin sırası (küçükten büyüğe)
static func _pick(count: int, amount: int) -> Array:
	var all := range(count)
	all.shuffle()
	var out := all.slice(0, amount)
	out.sort()
	return out


## Günün index. müşterisinin hizmetleri (DAYS visits); sonsuzda (ya da liste bitince) rastgele
static func visit(day: Dictionary, index: int) -> Array:
	var visits: Array = day.get("visits", [])
	if index < visits.size():
		return visits[index].duplicate()
	return random_services()


## Rastgele hizmetler (sonsuz kuaför): ENDLESS_SERVICES kadar, SERVICE_ORDER sırasıyla
static func random_services() -> Array:
	var all := Settings.SERVICE_ORDER.duplicate()
	all.shuffle()
	var out := all.slice(0, randi_range(Settings.ENDLESS_SERVICES.x, Settings.ENDLESS_SERVICES.y))
	out.sort_custom(func(a: String, b: String) -> bool: return Settings.SERVICE_ORDER.find(a) < Settings.SERVICE_ORDER.find(b))
	return out


## Saçın başlangıç hali (sac.gd setup): kesim varsa uzun, yoksa hedef boyda; düğümler, tozlar
static func start_hair(order: Dictionary) -> Dictionary:
	return {
		"color": order["color"],
		"reach": Settings.LONG if "kesim" in order["services"] else float(Settings.LENGTHS[order["length"]]),
		"knots": order["knots"],
		"dirt": order["dirt"],
	}


## Saçın hedef hali (balondaki resim): temiz, düğümsüz, hedef boyda, boyanmış renkte, fönlüyse kabarık, bukleli, tokalı
static func goal_hair(order: Dictionary) -> Dictionary:
	var color: String = order["dye"] if order["dye"] != "" else order["color"]
	return {"color": color, "reach": float(Settings.LENGTHS[order["length"]]), "knots": [], "dirt": [], "clip": order["clip"],
		"curls": order["curls"], "fluff": "fon" in order["services"]}


## Seçim adımının doğru aleti
static func choice_tool(step: Dictionary, order: Dictionary) -> String:
	return String(step["prefix"]) + String(order[step["choice"]])


## Seçim adımında raftaki seçenekler: doğrusu ve farklı çeldiriciler, karışık sırada (boyada saçın şimdiki rengi
## çeldirici olmaz: o renge boyamak bir şey değiştirmez)
static func choice_tools(step: Dictionary, order: Dictionary, count: int) -> Array[String]:
	var correct: String = order[step["choice"]]
	var others := Settings.choice_values(step["choice"]).filter(func(v: String) -> bool:
		return v != correct and not (step["choice"] == "dye" and v == order["color"]))
	others.shuffle()
	var values: Array = [correct]
	values.append_array(others.slice(0, count - 1))
	values.shuffle()
	var out: Array[String] = []
	for v in values:
		out.append(String(step["prefix"]) + String(v))
	return out


## Randevunun adımları: önce koltuk pedalı, sonra hizmetlerin adımları ("service" anahtarıyla), sonda süsleme
static func steps(order: Dictionary) -> Array:
	var out: Array = [Settings.CHAIR_STEP.duplicate()]
	for service: String in order["services"]:
		for s: Dictionary in Settings.SERVICES[service]["steps"]:
			var item := s.duplicate()
			item["service"] = service
			out.append(item)
	out.append({"kind": Settings.Kind.STICK, "tool": "", "target": "style"})
	return out


## Randevudaki hatalar (testler)
static func problems(order: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if not order["animal"] in Settings.ANIMALS:
		out.append("bilinmeyen hayvan: %s" % order["animal"])
	if not Settings.HAIR_COLORS.has(order["color"]):
		out.append("bilinmeyen renk: %s" % order["color"])
	if not Settings.LENGTHS.has(order["length"]):
		out.append("bilinmeyen boy: %s" % order["length"])
	for key in ["knots", "dirt"]:
		for i: int in order[key]:
			if i < 0 or i >= int(order["count"]):
				out.append("%s: tutam sırası geçersiz: %d" % [key, i])
	if ("dugum" in order["services"]) != (not order["knots"].is_empty()):
		out.append("düğüm sayısı hizmetle uyuşmuyor")
	if ("yikama" in order["services"]) != (not order["dirt"].is_empty()):
		out.append("toz sayısı hizmetle uyuşmuyor")
	if ("boya" in order["services"]) != (order["dye"] in Settings.COLOR_ORDER) or order["dye"] == order["color"]:
		out.append("boya rengi geçersiz: %s" % order["dye"])
	if ("toka" in order["services"]) != (order["clip"] in Settings.CLIP_SHAPES):
		out.append("toka geçersiz: %s" % order["clip"])
	if ("tirnak" in order["services"]) != (order["nail"] in Settings.NAIL_ORDER):
		out.append("oje geçersiz: %s" % order["nail"])
	if "tirnak" in order["services"] and (int(order["nails"]) < Settings.NAILS.x or int(order["nails"]) > Settings.NAILS.y):
		out.append("tırnak sayısı geçersiz: %d" % order["nails"])
	if ("bukle" in order["services"]) != (order["pattern"] in Settings.PATTERNS):
		out.append("bukle deseni geçersiz: %s" % order["pattern"])
	elif "bukle" in order["services"] and order["curls"] != curls_of(order["pattern"], int(order["count"])):
		out.append("bukleler desene uymuyor")
	elif "bukle" in order["services"] and (order["curls"].size() < 2 or order["curls"].size() >= int(order["count"])):
		out.append("bukle sayısı geçersiz: %d" % order["curls"].size())
	if int(order["choices"]) < 2 or int(order["choices"]) > Settings.CLIP_SHAPES.size():
		out.append("seçenek sayısı geçersiz")
	return out
