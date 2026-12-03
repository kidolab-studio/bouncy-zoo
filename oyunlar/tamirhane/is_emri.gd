extends RefCounted
# İş emri üretici (sahneden bağımsız; oyun ve testler preload eder). İş emri: {"animal", "vehicle", "color" (gövde
# rengi), "faults" (arızalar, sırayla tamir edilir), "wheel" (inik / patlak lastiğin sırası: 0 arka, 1 ön), "mud"
# (çamur lekesi sayısı)}. Arızanın kullanmadığı alanlar da doldurulur; çizim ve testler hep aynı sözlüğü okur.

const Settings := preload("res://oyunlar/tamirhane/ayarlar.gd")


## faults: arızalar (boşsa rastgele bir arıza)
static func make(vehicle: String, animal: String, faults: Array = []) -> Dictionary:
	var list: Array[String] = []
	list.assign(faults if not faults.is_empty() else [Settings.FAULT_ORDER.pick_random()])
	return {
		"animal": animal, "vehicle": vehicle,
		"color": Settings.COLOR_ORDER.pick_random(),
		"faults": list,
		"wheel": randi() % Settings.VEHICLES[vehicle]["wheels"].size(),
		"mud": randi_range(Settings.MUD.x, Settings.MUD.y),
	}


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
	var faults: Array = order.get("faults", [])
	if faults.is_empty() or faults.size() > 2:
		out.append("arıza sayısı geçersiz: %d" % faults.size())
	for fault: String in faults:
		if not Settings.FAULTS.has(fault):
			out.append("bilinmeyen arıza: %s" % fault)
		elif faults.count(fault) > 1:
			out.append("aynı arıza iki kez: %s" % fault)
	var wheel: int = order.get("wheel", -1)
	if wheel < 0 or wheel >= Settings.VEHICLES[order["vehicle"]]["wheels"].size():
		out.append("teker sırası geçersiz: %d" % wheel)
	var mud: int = order.get("mud", 0)
	if mud < Settings.MUD.x or mud > Settings.MUD.y:
		out.append("çamur lekesi sayısı geçersiz: %d" % mud)
	return out
