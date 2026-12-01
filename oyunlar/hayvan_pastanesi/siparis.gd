extends RefCounted
# Sipariş üretici (sahneden bağımsız; oyun ve testler preload eder). Sipariş: {"animal", "product", "shape"
# (kurabiye kalıbı), "color" (sır / krema rengi), "layers" (pasta katı, 1-3), "candles" (mum, 1-günün en çoğu),
# "stack" (pankek, 2-günün en çoğu), "pattern" (tart meyveleri, TART_SLOTS tane; desen tekrar eder), "prefill" (tartta
# hazır gelen meyve sayısı: desenin bir birimi), "easy" (ilk adımlar hazır; ayarlar.gd PRODUCTS "easy")}. Ürünün
# kullanmadığı alanlar da doldurulur; çizim ve testler hep aynı sözlüğü okur.
# Seçim adımında rafta doğru alet ve çeldiriciler durur: aletin adı adımın prefix'i + siparişteki değer
# (ör. "kalip_" + "kalp"); ayarlar.gd PRODUCTS / CHOICES. Tart deseninde rafta desenin meyveleri ve çeldiriciler.

const Settings := preload("res://oyunlar/hayvan_pastanesi/ayarlar.gd")


## day: günün tanımı (ayarlar.gd DAYS / day_info: candles, stack, pattern, easy); boşsa en zor
static func make(product: String, animal: String, day: Dictionary = {}) -> Dictionary:
	var keys: Array = ["AB"] if day.get("pattern", "mixed") == "AB" else Settings.PATTERNS.keys()
	var unit: Array = Settings.PATTERNS[keys.pick_random()]
	var fruits := Settings.FRUITS.duplicate()
	fruits.shuffle()
	var pattern: Array[String] = []
	for k in Settings.TART_SLOTS:
		pattern.append(fruits[unit[k % unit.size()]])
	return {
		"animal": animal, "product": product,
		"shape": Settings.SHAPES.pick_random(),
		"color": Settings.COLOR_ORDER.pick_random(),
		"layers": Settings.CHOICES["layers"].pick_random(),
		"candles": randi_range(Settings.CANDLES.x, clampi(int(day.get("candles", Settings.CANDLES.y)), Settings.CANDLES.x, Settings.CANDLES.y)),
		"stack": randi_range(Settings.STACK.x, clampi(int(day.get("stack", Settings.STACK.y)), Settings.STACK.x, Settings.STACK.y)),
		"pattern": pattern,
		"prefill": unit.size(),
		"easy": day.get("easy", false) and Settings.PRODUCTS[product].has("easy"),
	}


## Siparişin adımları (kolay siparişte ilk adımlar atlanır)
static func steps(order: Dictionary) -> Array:
	var all: Array = Settings.PRODUCTS[order["product"]]["steps"]
	if order.get("easy", false):
		return all.slice(int(Settings.PRODUCTS[order["product"]]["easy"]["skip"]))
	return all


## Seçim adımının doğru aleti (tart deseninde: placed meyve konmuşken sıradaki meyve)
static func choice_tool(step: Dictionary, order: Dictionary, placed: int = 0) -> String:
	if step.get("pattern", false):
		return String(step["prefix"]) + String(order["pattern"][mini(placed, order["pattern"].size() - 1)])
	return String(step["prefix"]) + str(order[step["choice"]])


## Seçim adımının raftaki aletleri: doğrusu + rastgele çeldiriciler (count tane, karışık). Tart deseninde desendeki
## bütün meyveler ve çeldiriciler (en az desendeki meyve sayısı kadar).
static func choice_tools(step: Dictionary, order: Dictionary, count: int) -> Array[String]:
	var picks: Array = []
	var values: Array = []
	if step.get("pattern", false):
		for fruit: String in order["pattern"]:
			if not fruit in picks:
				picks.append(fruit)
		values = Settings.FRUITS.filter(func(f: String) -> bool: return not f in picks)
	else:
		picks = [order[step["choice"]]]
		values = Settings.CHOICES[step["choice"]].duplicate()
		values.erase(order[step["choice"]])
	values.shuffle()
	picks.append_array(values.slice(0, maxi(count - picks.size(), 0)))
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
	var stack: int = order.get("stack", 0)
	if stack < Settings.STACK.x or stack > Settings.STACK.y:
		out.append("pankek sayısı geçersiz: %d" % stack)
	var pattern: Array = order.get("pattern", [])
	var prefill: int = order.get("prefill", 0)
	if pattern.size() != Settings.TART_SLOTS or pattern.any(func(f: String) -> bool: return not f in Settings.FRUITS):
		out.append("tart deseni geçersiz: %s" % [pattern])
	elif prefill < 2 or prefill >= pattern.size():
		out.append("tartta hazır meyve sayısı geçersiz: %d" % prefill)
	else:
		for k in pattern.size():
			if pattern[k] != pattern[k % prefill]:
				out.append("tart deseni tekrar etmiyor: %s" % [pattern])
				break
	return out
