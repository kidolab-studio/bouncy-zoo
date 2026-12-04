extends RefCounted
# Randevu (sahneden bağımsız; Tamirhane is_emri.gd'nin karşılığı): müşterinin istediği hizmetler, saçının geldiği hali
# ve balonda gösterilen hedef hali. Oyun ve testler kullanır.

const Settings := preload("res://oyunlar/hayvan_kuaforu/ayarlar.gd")


## Yeni randevu: hayvan ve hizmetler (SERVICE_ORDER'dan). Sayılar ayarların aralığından rastgele.
##   color: saçın rengi; length: hedef boy (LENGTHS); count: tutam sayısı;
##   knots: düğümlü tutamların sırası (dugum), dirt: tozlu tutamların sırası (yikama).
static func make(animal: String, services: Array, _info: Dictionary = {}) -> Dictionary:
	var count := int(Settings.hair_info(animal)["count"])
	var order := {
		"animal": animal,
		"services": services.duplicate(),
		"color": Settings.NATURAL_COLORS.pick_random(),
		"length": Settings.LENGTH_ORDER.pick_random() if "kesim" in services else "orta",
		"count": count,
		"knots": [],
		"dirt": [],
	}
	if "dugum" in services:
		order["knots"] = _pick(count, randi_range(Settings.KNOTS.x, mini(Settings.KNOTS.y, count)))
	if "yikama" in services:
		order["dirt"] = _pick(count, randi_range(Settings.DIRT.x, mini(Settings.DIRT.y, count)))
	return order


# count tutamın arasından amount tanesinin sırası (küçükten büyüğe)
static func _pick(count: int, amount: int) -> Array:
	var all := range(count)
	all.shuffle()
	var out := all.slice(0, amount)
	out.sort()
	return out


## Rastgele hizmetler (1. adım: günler gelene kadar): VISIT_SERVICES kadar, SERVICE_ORDER sırasıyla
static func random_services() -> Array:
	var all := Settings.SERVICE_ORDER.duplicate()
	all.shuffle()
	var out := all.slice(0, randi_range(Settings.VISIT_SERVICES.x, Settings.VISIT_SERVICES.y))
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


## Saçın hedef hali (balondaki resim): temiz, düğümsüz, hedef boyda
static func goal_hair(order: Dictionary) -> Dictionary:
	return {"color": order["color"], "reach": float(Settings.LENGTHS[order["length"]]), "knots": [], "dirt": []}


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
	return out
