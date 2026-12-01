extends RefCounted
# Sipariş üretici (sahneden bağımsız; oyun ve testler preload eder). Sipariş: {"animal", "product", "shape"
# (kurabiye kalıbı), "color" (sır / krema rengi), "layers" (pasta katı, 1-3), "candles" (mum, 1-günün en çoğu),
# "easy" (ilk adımlar hazır; ayarlar.gd PRODUCTS "easy")}. Ürünün
# kullanmadığı alanlar da doldurulur; çizim ve testler hep aynı sözlüğü okur.
# Seçim adımında rafta doğru alet ve çeldiriciler durur: aletin adı adımın prefix'i + siparişteki değer
# (ör. "kalip_" + "kalp"); ayarlar.gd PRODUCTS / CHOICES.

const Settings := preload("res://oyunlar/hayvan_pastanesi/ayarlar.gd")


static func make(product: String, animal: String, max_candles: int = Settings.CANDLES.y, easy: bool = false) -> Dictionary:
	return {
		"animal": animal, "product": product,
		"shape": Settings.SHAPES.pick_random(),
		"color": Settings.COLOR_ORDER.pick_random(),
		"layers": Settings.CHOICES["layers"].pick_random(),
		"candles": randi_range(Settings.CANDLES.x, clampi(max_candles, Settings.CANDLES.x, Settings.CANDLES.y)),
		"easy": easy and Settings.PRODUCTS[product].has("easy"),
	}


## Siparişin adımları (kolay siparişte ilk adımlar atlanır)
static func steps(order: Dictionary) -> Array:
	var all: Array = Settings.PRODUCTS[order["product"]]["steps"]
	if order.get("easy", false):
		return all.slice(int(Settings.PRODUCTS[order["product"]]["easy"]["skip"]))
	return all


## Seçim adımının doğru aleti
static func choice_tool(step: Dictionary, order: Dictionary) -> String:
	return String(step["prefix"]) + str(order[step["choice"]])


## Seçim adımının raftaki aletleri: doğrusu + rastgele çeldiriciler (count tane, karışık)
static func choice_tools(step: Dictionary, order: Dictionary, count: int) -> Array[String]:
	var values: Array = Settings.CHOICES[step["choice"]].duplicate()
	var right: Variant = order[step["choice"]]
	values.erase(right)
	values.shuffle()
	var picks: Array = [right]
	picks.append_array(values.slice(0, count - 1))
	picks.shuffle()
	var out: Array[String] = []
	for value: Variant in picks:
		out.append(String(step["prefix"]) + str(value))
	return out


## Siparişteki hatalar (testler)
static func problems(order: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if not Settings.PRODUCTS.has(order.get("product", "")):
		out.append("bilinmeyen ürün: %s" % order.get("product", ""))
	if not order.get("animal", "") in Settings.ANIMALS:
		out.append("bilinmeyen hayvan: %s" % order.get("animal", ""))
	for choice: String in Settings.CHOICES:
		if not order.get(choice) in Settings.CHOICES[choice]:
			out.append("%s geçersiz: %s" % [choice, order.get(choice)])
	var candles: int = order.get("candles", 0)
	if candles < Settings.CANDLES.x or candles > Settings.CANDLES.y:
		out.append("mum sayısı geçersiz: %d" % candles)
	return out
