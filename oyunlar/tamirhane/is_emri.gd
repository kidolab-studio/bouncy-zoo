extends RefCounted
# İş emri üretici (sahneden bağımsız; oyun ve testler preload eder). İş emri: {"animal", "vehicle", "color" (gövde
# rengi; boya seçiminde doğrusu), "shape" (far şekli; far seçiminde doğrusu), "faults" (arızalar, sırayla tamir
# edilir), "wheel" (inik / patlak lastiğin sırası: 0 arka, 1 ön), "size" (o tekerin boyu; lastik seçiminde doğrusu),
# "nuts" (patlak tekerdeki bijon sayısı), "bolts" (dumanlı motordaki gevşek cıvata sayısı), "mud" (çamur lekesi
# sayısı), "choices" (seçim adımında raftaki seçenek sayısı)}. Arızanın kullanmadığı alanlar da doldurulur; çizim ve
# testler hep aynı sözlüğü okur. Sayılar günün bilgisinden (ayarlar.gd DAYS / day_info), sonsuzda rastgele.

const Settings := preload("res://oyunlar/tamirhane/ayarlar.gd")


## faults: arızalar (boşsa rastgele bir arıza); day: günün bilgisi (choices, nuts, bolts; boşsa rastgele)
static func make(vehicle: String, animal: String, faults: Array = [], day: Dictionary = {}) -> Dictionary:
	var list: Array[String] = []
	list.assign(faults if not faults.is_empty() else [Settings.FAULT_ORDER.pick_random()])
	var wheel: int = randi() % Settings.VEHICLES[vehicle]["wheels"].size()
	return {
		"animal": animal, "vehicle": vehicle,
		"color": Settings.COLOR_ORDER.pick_random(),
		"shape": Settings.SHAPES.pick_random(),
		"faults": list,
		"wheel": wheel,
		"size": Settings.VEHICLES[vehicle]["wheels"][wheel]["size"],
		"nuts": int(day.get("nuts", randi_range(Settings.NUTS.x, Settings.NUTS.y))),
		"bolts": int(day.get("bolts", randi_range(Settings.BOLTS.x, Settings.BOLTS.y))),
		"choices": int(day.get("choices", randi_range(Settings.ENDLESS_CHOICES.x, Settings.ENDLESS_CHOICES.y))),
		"mud": randi_range(Settings.MUD.x, Settings.MUD.y),
	}


## Günün index. müşterisinin [araç, arızalar]; sonsuzda rastgele araç (bir öncekinden farklı) ve 1-2 arıza
static func visit(day: Dictionary, index: int, last_vehicle: String = "") -> Array:
	var visits: Array = day.get("visits", [])
	if index < visits.size():
		return visits[index]
	var types := Settings.VEHICLE_ORDER.filter(func(v: String) -> bool: return v != last_vehicle)
	return [types.pick_random(), random_faults(randi_range(Settings.ENDLESS_FAULTS.x, Settings.ENDLESS_FAULTS.y))]


## count farklı arıza, rastgele; birlikte gelmeyenler (CLASHES) aynı ziyarete düşmez
static func random_faults(count: int) -> Array[String]:
	var out: Array[String] = []
	var pool := Settings.FAULT_ORDER.duplicate()
	pool.shuffle()
	for fault: String in pool:
		if out.size() >= count:
			break
		if out.all(func(f: String) -> bool: return not clashes(f, fault)):
			out.append(fault)
	return out


## İki arıza birlikte gelemez mi
static func clashes(a: String, b: String) -> bool:
	for pair: Array in Settings.CLASHES:
		if (pair[0] == a and pair[1] == b) or (pair[0] == b and pair[1] == a):
			return true
	return false


## İş emrinin adımları: arızaların adımları sırayla (her adımda "fault": arızanın adı), en sonda süsleme
static func steps(order: Dictionary) -> Array:
	var out: Array = []
	for fault: String in order["faults"]:
		for s: Dictionary in Settings.FAULTS[fault]["steps"]:
			var step := s.duplicate()
			step["fault"] = fault
			out.append(step)
	out.append({"kind": Settings.Kind.STICK, "fault": ""})
	return out


## Seçim adımının doğru aleti (prefix + iş emrindeki değer)
static func choice_tool(step: Dictionary, order: Dictionary) -> String:
	return String(step["prefix"]) + String(order[step["choice"]])


## Seçim adımında raftaki seçenekler: doğrusu ve farklı çeldiriciler, karışık sırada
static func choice_tools(step: Dictionary, order: Dictionary, count: int) -> Array[String]:
	var correct: String = order[step["choice"]]
	var others := Settings.choice_values(step["choice"]).filter(func(v: String) -> bool: return v != correct)
	others.shuffle()
	var values: Array = [correct]
	values.append_array(others.slice(0, count - 1))
	values.shuffle()
	var out: Array[String] = []
	for v in values:
		out.append(String(step["prefix"]) + String(v))
	return out


## İş emrindeki hatalar (testler)
static func problems(order: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if not Settings.VEHICLES.has(order.get("vehicle", "")):
		out.append("bilinmeyen araç: %s" % order.get("vehicle", ""))
		return out
	if not order.get("animal", "") in Settings.ANIMALS:
		out.append("bilinmeyen hayvan: %s" % order.get("animal", ""))
	if not order.get("color", "") in Settings.COLOR_ORDER:
		out.append("renk geçersiz: %s" % order.get("color", ""))
	if not order.get("shape", "") in Settings.SHAPES:
		out.append("far şekli geçersiz: %s" % order.get("shape", ""))
	var faults: Array = order.get("faults", [])
	if faults.is_empty() or faults.size() > 2:
		out.append("arıza sayısı geçersiz: %d" % faults.size())
	for fault: String in faults:
		if not Settings.FAULTS.has(fault):
			out.append("bilinmeyen arıza: %s" % fault)
		elif faults.count(fault) > 1:
			out.append("aynı arıza iki kez: %s" % fault)
	for pair: Array in Settings.CLASHES:
		if pair[0] in faults and pair[1] in faults:
			out.append("birlikte gelmeyen arızalar: %s" % ", ".join(pair))
	var wheel: int = order.get("wheel", -1)
	if wheel < 0 or wheel >= Settings.VEHICLES[order["vehicle"]]["wheels"].size():
		out.append("teker sırası geçersiz: %d" % wheel)
	elif order.get("size", "") != Settings.VEHICLES[order["vehicle"]]["wheels"][wheel]["size"]:
		out.append("lastik boyu tekerle uyuşmuyor: %s" % order.get("size", ""))
	var nuts: int = order.get("nuts", 0)
	if nuts < Settings.NUTS.x or nuts > Settings.NUTS.y:
		out.append("bijon sayısı geçersiz: %d" % nuts)
	var bolts: int = order.get("bolts", 0)
	if bolts < Settings.BOLTS.x or bolts > Settings.BOLTS.y:
		out.append("cıvata sayısı geçersiz: %d" % bolts)
	var choices: int = order.get("choices", 0)
	if choices < 2 or choices > Settings.SHAPES.size():
		out.append("seçenek sayısı geçersiz: %d" % choices)
	var mud: int = order.get("mud", 0)
	if mud < Settings.MUD.x or mud > Settings.MUD.y:
		out.append("çamur lekesi sayısı geçersiz: %d" % mud)
	return out
