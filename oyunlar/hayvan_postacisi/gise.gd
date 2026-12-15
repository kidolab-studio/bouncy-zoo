extends Node2D
# Gişe (Counter): paketleme ekranı; ekran koordinatında çizer (yerleşim ayarlar.gd counter_layout). Solda tezgahın
# arkasında gönderen hayvan; başının yanındaki balonda eşya ve alıcının evi (balon iş boyunca açık kalır). Eşya tezgahın
# üstünde durur (boyu kutusunun boyuna göre: ipucu). Adımlar (ayarlar.gd COUNTER_STEPS):
#   BOX   raftaki 2-3 kutudan eşyaya uyanı tezgahın ortasına sürükle: orada doğru kutunun boyunda kesik çizgili bir
#         çerçeve ve içinde eşyanın soluk silueti durur (çocuk çerçeveye uyan kutuyu seçer); yanlışında hayvan başını
#         sallar, çerçeve ve balon parlar
#   PACK  eşyayı açık kutuya sürükle
#   FOLD  kutunun kapaklarına dokun (iki kapak)
#   TAPE  raftaki bandı kutunun üstünde sağa sola gezdir
#   WEIGH kutuyu teraziye sürükle; göstergede eşyanın ağırlığı kadar boş nokta çıkar
#   STICK raftaki pulları kutuya sürükle; her pul göstergede bir noktayı doldurur, noktalar dolunca biter
#   STAMP raftaki mührü kutuya sürükle
# Sonunda kutuya alıcının adres etiketi yapışır, hayvan sevinir, kutu sağa kayar; finished sinyali.
# Sırası gelen alet rafta parlar; dokunmayı oyun sahnesi (hayvan_postacisi.gd) bu script'e iletir.

signal finished

const Settings := preload("res://oyunlar/hayvan_postacisi/ayarlar.gd")
const Paket := preload("res://oyunlar/hayvan_postacisi/paket.gd")
const Ev := preload("res://oyunlar/hayvan_postacisi/ev.gd")
const Animal := preload("res://oyunlar/hayvan_postacisi/hayvan.gd")

const OUT := Color("3b2f6b")
const WALL := [Color("e8f4ff"), Color("d6eaff")]
const DESK := [Color("e8b679"), Color("c98b4e"), Color("8a5a2e")]
const SHELF := [Color("f2d2a6"), Color("c98b4e")]
const ITEM_HEIGHT := {"kucuk": 66.0, "orta": 92.0, "buyuk": 122.0}

var plan: Dictionary = {}
var screen: Vector2 = Vector2(1280, 720)
var parcel: Dictionary = {}
var step: int = 0
## Kutunun durumu (paket.gd draw_box) ve yeri: "" (yok), "counter", "scale"
var box: Dictionary = {}
var box_at: String = ""
var item_on_counter: bool = true
var customer: Animal
var sounds: Node
var effects: Node
var busy: bool = false

var _held: Dictionary = {}            # parmaktaki şey: {"what": box / item / parcel / tape / stamp / rubber, "size"}
var _hold_pos: Vector2
var _tape_path: float = 0.0
var _tape_moved: float = 0.0
var _time: float = 0.0
var _bubble_pulse: float = 0.0
var _ghost_pulse: float = 0.0
var _box_slide: float = 0.0
var _front: Node2D


func _ready() -> void:
	_front = Node2D.new()
	_front.z_index = 2
	_front.draw.connect(_draw_front)
	add_child(_front)


func layout(screen_size: Vector2, counter_plan: Dictionary) -> void:
	screen = screen_size
	plan = counter_plan
	if customer:
		customer.position = plan["customer"]
		customer.scale = Vector2.ONE * plan["customer_size"] / customer.size
	queue_redraw()


## Yeni paket: gönderen hayvan tezgaha gelir, eşya tezgahta
func setup(order: Dictionary) -> void:
	parcel = order
	step = 0
	box = {}
	box_at = ""
	item_on_counter = true
	_held = {}
	_box_slide = 0.0
	busy = false
	if customer:
		customer.queue_free()
	customer = Animal.new()
	add_child(customer)
	customer.z_index = 1
	customer.setup(Settings.animal(parcel["from"]), 256.0)
	customer.position = plan["customer"]
	customer.scale = Vector2.ONE * plan["customer_size"] / customer.size
	customer.come_out(0.4)


func kind() -> Settings.Kind:
	return Settings.COUNTER_STEPS[step] if step < Settings.COUNTER_STEPS.size() else Settings.Kind.STAMP


func done() -> bool:
	return step >= Settings.COUNTER_STEPS.size()


# --- Yerler ---

func box_width() -> float:
	return Settings.BOX_WIDTH[box.get("size", parcel.get("size", "orta"))]


func scale_width() -> float:
	return 230.0


## Kutunun ön yüzünün alt ortası
func box_base() -> Vector2:
	var base: Vector2 = plan["scale"] + Vector2(0.0, -scale_width() * 0.05) if box_at == "scale" else plan["box"]
	return base + Vector2(_box_slide, 0.0)


func box_rect() -> Rect2:
	var w := box_width()
	var h := w * Settings.BOX_RATIO
	var b := box_base()
	return Rect2(b.x - w / 2.0, b.y - h - w * 0.36, w, h + w * 0.36)


func item_height() -> float:
	return ITEM_HEIGHT[parcel["size"]]


func item_rect() -> Rect2:
	var h := item_height()
	return Rect2(plan["item"] - Vector2(h * 0.6, h), Vector2(h * 1.2, h))


## Raftaki şeyler (adıma göre)
func shelf_items() -> Array:
	if done():
		return []
	match kind():
		Settings.Kind.BOX:
			return parcel["boxes"].map(func(s: String) -> Dictionary: return {"what": "box", "size": s})
		Settings.Kind.TAPE:
			return [{"what": "tape"}]
		Settings.Kind.STICK:
			return [{"what": "stamp"}]
		Settings.Kind.STAMP:
			return [{"what": "rubber"}]
	return []


func slot_position(i: int) -> Vector2:
	return plan["slots"][i]


func slot_at(point: Vector2) -> int:
	for i in shelf_items().size():
		if point.distance_to(slot_position(i)) <= plan["slot_size"] * 0.6:
			return i
	return -1


## Sırası gelen şeyin yeri (ipucu ve testler): rafta alet / eşya / kutu
func hint_from() -> Vector2:
	match kind():
		Settings.Kind.BOX:
			return slot_position(parcel["boxes"].find(parcel["size"]))
		Settings.Kind.PACK:
			return item_rect().get_center()
		Settings.Kind.FOLD, Settings.Kind.WEIGH:
			return box_rect().get_center()
	return slot_position(0)


## Sırası gelen şeyin gideceği yer
func hint_to() -> Vector2:
	match kind():
		Settings.Kind.BOX:
			return plan["box"] + Vector2(0.0, -40.0)
		Settings.Kind.WEIGH:
			return plan["scale"] + Vector2(0.0, -60.0)
	return box_rect().get_center()


# --- Dokunma ---

func touch_down(point: Vector2) -> bool:
	if busy or done():
		return false
	var slot := slot_at(point)
	match kind():
		Settings.Kind.BOX, Settings.Kind.TAPE, Settings.Kind.STICK, Settings.Kind.STAMP:
			if slot == -1:
				return false
			var thing: Dictionary = shelf_items()[slot].duplicate()
			thing["slot"] = slot
			_hold(thing, point)
		Settings.Kind.PACK:
			if not item_rect().grow(20.0).has_point(point):
				return false
			_hold({"what": "item"}, point)
		Settings.Kind.FOLD:
			if box_rect().grow(20.0).has_point(point):
				box["flaps"] = int(box.get("flaps", 0)) + 1
				sounds.play("kapak", randf_range(0.95, 1.08))
				if box["flaps"] >= 2:
					_next_step()
			return false
		Settings.Kind.WEIGH:
			if not box_rect().grow(20.0).has_point(point):
				return false
			_hold({"what": "parcel"}, point)
	return true


func _hold(what: Dictionary, point: Vector2) -> void:
	_held = what
	_hold_pos = point
	sounds.play("pop", randf_range(0.95, 1.1))


func touch_move(point: Vector2) -> void:
	if _held.is_empty():
		return
	var before := _hold_pos
	_hold_pos = point
	if _held["what"] == "tape" and box_rect().grow(30.0).has_point(_drop_point()):
		var moved := absf(point.x - before.x)
		_tape_moved += moved
		_tape_path += moved / (box_width() * Settings.TAPE_PATH)
		box["tape"] = clampf(_tape_path, 0.0, 1.0)
		if _tape_path >= 1.0:
			_held = {}
			_next_step()


func touch_up() -> void:
	if _held.is_empty():
		return
	var what: String = _held["what"]
	var p := _drop_point()
	var on_box := box_rect().grow(30.0).has_point(p)
	match what:
		"box":
			if p.distance_to(plan["box"] + Vector2(0.0, -40.0)) < 170.0:
				if _held["size"] == parcel["size"]:
					box = {"size": _held["size"], "open": true, "flaps": 0}
					box_at = "counter"
					sounds.play("karton")
					_next_step()
				else:
					_wrong()
		"item":
			if on_box:
				item_on_counter = false
				box["item"] = parcel["item"]
				sounds.play("karton", 1.2)
				_next_step()
		"parcel":
			if p.distance_to(plan["scale"] + Vector2(0.0, -60.0)) < 170.0:
				box_at = "scale"
				sounds.play("terazi")
				_next_step()
		"stamp":
			if on_box:
				box["stamps"] = int(box.get("stamps", 0)) + 1
				sounds.play("pul", 1.0 + 0.1 * box["stamps"])
				effects.sparkle(p, 80.0)
				if box["stamps"] >= int(parcel["weight"]):
					_next_step()
		"rubber":
			if on_box:
				box["mark"] = true
				sounds.play("muhur")
				_next_step()
	_held = {}


func cancel() -> void:
	_held = {}


# Bırakma noktası: parmaktaki şeyin altı (parmağın biraz üstü)
func _drop_point() -> Vector2:
	return _hold_pos + Vector2(0.0, -Settings.HOLD_LIFT)


func _wrong() -> void:
	customer.shake_head()
	sounds.play("hayir")
	_bubble_pulse = 1.0
	_ghost_pulse = 1.0


func _next_step() -> void:
	step += 1
	effects.sparkle(box_rect().get_center(), 140.0)
	sounds.play("temiz", randf_range(0.95, 1.08))
	customer.cheer()
	if done():
		_finish()
		return
	busy = true
	await get_tree().create_timer(0.25).timeout
	busy = false


# Paket bitti: adres etiketi yapışır, hayvan sevinir, kutu sağa kayar, hayvan gider
func _finish() -> void:
	busy = true
	await get_tree().create_timer(0.3).timeout
	box["to"] = parcel["to"]
	effects.stars(box_rect().get_center(), 160.0)
	sounds.set_voice(Settings.animal(parcel["from"]))
	sounds.play("ses", randf_range(0.98, 1.06))
	customer.set_happy()
	customer.dance(0.0, 2)
	effects.hearts(customer.global_position + Vector2(0.0, -plan["customer_size"] * 0.6), 200.0)
	await get_tree().create_timer(1.3).timeout
	var tween := create_tween()
	tween.tween_property(self, "_box_slide", screen.x, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(customer, "modulate:a", 0.0, 0.5)
	await tween.finished
	finished.emit()


func _process(delta: float) -> void:
	_time += delta
	_bubble_pulse = maxf(_bubble_pulse - delta * 1.2, 0.0)
	_ghost_pulse = maxf(_ghost_pulse - delta * 0.8, 0.0)
	if customer and not busy:
		customer.watch(_drop_point() if not _held.is_empty() else box_rect().get_center())
	if sounds and visible:
		var taping: bool = not _held.is_empty() and _held["what"] == "tape" and _tape_moved > 0.0
		sounds.set_loop("cirt" if taping else "", 1.0, delta)
	_tape_moved = 0.0
	if visible:
		queue_redraw()
		_front.queue_redraw()


# --- Çizim ---

func _draw() -> void:
	if plan.is_empty():
		return
	var top: float = plan["top"]
	draw_rect(Rect2(Vector2.ZERO, screen), WALL[0])
	var y := fmod(top, 48.0) - 48.0
	while y < top:
		draw_rect(Rect2(0.0, y, screen.x, 24.0), WALL[1])
		y += 48.0
	# Arka duvarda gişe camı (müşterinin arkasında) ve askıda iki zarf süsü
	var win := Rect2(plan["customer"].x - 170.0, top - 330.0, 340.0, 330.0)
	draw_rect(win, Color(1, 1, 1, 0.5))
	draw_rect(win, OUT, false, 6.0)
	var shelf_left: float = plan["shelf"].position.x
	for k in 2:
		var c := Vector2(lerpf(win.end.x, shelf_left, 0.64 + 0.26 * k), top - 250.0 + k * 40.0)
		var env := Rect2(c - Vector2(46.0, 30.0), Vector2(92.0, 60.0))
		draw_line(Vector2(c.x, top - 330.0), env.position + Vector2(46.0, 0.0), Color(OUT, 0.5), 3.0)
		draw_rect(env, Color("ffd6e8") if k == 0 else Color("fff1b0"))
		draw_rect(env, OUT, false, 4.0)
		draw_polyline(PackedVector2Array([env.position, c + Vector2(0.0, 6.0), Vector2(env.end.x, env.position.y)]), OUT, 3.0, true)


func _draw_front() -> void:
	if plan.is_empty():
		return
	var top: float = plan["top"]
	# Tezgah
	_front.draw_rect(Rect2(0.0, top, screen.x, screen.y - top), DESK[0])
	_front.draw_rect(Rect2(0.0, top, screen.x, 22.0), DESK[1])
	_front.draw_line(Vector2(0.0, top), Vector2(screen.x, top), OUT, 6.0)
	_front.draw_line(Vector2(0.0, top + 22.0), Vector2(screen.x, top + 22.0), Color(OUT, 0.5), 3.0)
	var x := fmod(-screen.x, 160.0)
	while x < screen.x:
		_front.draw_line(Vector2(x, top + 40.0), Vector2(x, screen.y), Color(DESK[1], 0.6), 3.0)
		x += 160.0
	# Kutunun yeri: doğru kutunun boyunda kesik çizgili çerçeve, içinde eşyanın silueti
	if box_at == "" and kind() == Settings.Kind.BOX and not parcel.is_empty():
		var glow := _ghost_pulse * absf(sin(_time * 10.0))
		Paket.draw_box_ghost(_front, plan["box"], Settings.BOX_WIDTH[parcel["size"]], parcel["item"], 0.75 + 0.25 * sin(_time * 3.0), glow)
	# Terazi
	var lit := int(box.get("stamps", 0))
	Paket.draw_scale(_front, plan["scale"], scale_width(), int(parcel.get("weight", 0)) if box_at == "scale" else 0, lit)
	if kind() == Settings.Kind.WEIGH and not busy:
		_front.draw_arc(plan["scale"] + Vector2(0.0, 30.0), 140.0, PI, TAU, 24, Color(1.0, 0.85, 0.2, 0.5 + 0.4 * sin(_time * 5.0)), 6.0, true)
	# Eşya
	if item_on_counter and not parcel.is_empty() and not (_held.get("what", "") == "item"):
		if kind() == Settings.Kind.PACK and not busy:
			Cizim.daire(_front, item_rect().get_center(), item_height() * 0.75, Color(1.0, 0.9, 0.3, 0.3 + 0.2 * sin(_time * 5.0)))
		Paket.draw_item(_front, parcel["item"], plan["item"], item_height(), item_height() * 1.3)
	# Kutu
	if box_at != "" and _held.get("what", "") != "parcel":
		var state := box.duplicate()
		if kind() == Settings.Kind.FOLD and not busy:
			state["glow"] = 0.5 + 0.5 * sin(_time * 5.0)
		Paket.draw_box(_front, box_base(), box_width(), state)
	_draw_shelf()
	_draw_bubble()
	_draw_held()


func _draw_shelf() -> void:
	var items := shelf_items()
	if items.is_empty():
		return
	var rect: Rect2 = plan["shelf"]
	var panel := StyleBoxFlat.new()
	panel.bg_color = SHELF[0]
	panel.border_color = OUT
	panel.set_border_width_all(6)
	panel.set_corner_radius_all(20)
	panel.anti_aliasing = true
	var h := 40.0 + items.size() * 160.0
	_front.draw_style_box(panel, Rect2(rect.position, Vector2(rect.size.x, h)))
	for i in items.size():
		var p := slot_position(i)
		# Yuva: açık renkli yuvarlak köşeli yer, altında raf tahtası
		var cell := StyleBoxFlat.new()
		cell.bg_color = Color(1, 1, 1, 0.55)
		cell.set_corner_radius_all(18)
		var s: float = plan["slot_size"]
		_front.draw_style_box(cell, Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s)))
		_front.draw_rect(Rect2(p.x - s * 0.55, p.y + s * 0.5 - 4.0, s * 1.1, 12.0), SHELF[1])
		if items.size() == 1 and not busy:
			Cizim.daire(_front, p, plan["slot_size"] * 0.55, Color(1.0, 0.9, 0.3, 0.35 + 0.25 * sin(_time * 5.0)))
		# Parmaktaki şey rafta görünmez (pul yaprağı tükenmez, görünür kalır)
		if _held.get("slot", -1) != i or items[i]["what"] == "stamp":
			_draw_thing(items[i], p + Vector2(0.0, 44.0), 0.7 if items[i]["what"] == "box" else 0.6)


func _draw_held() -> void:
	if _held.is_empty():
		return
	var p := _drop_point()
	match _held["what"]:
		"item":
			Paket.draw_item(_front, parcel["item"], p + Vector2(0.0, item_height() / 2.0), item_height(), item_height() * 1.3)
		"parcel":
			var w := box_width()
			Paket.draw_box(_front, p + Vector2(0.0, w * Settings.BOX_RATIO / 2.0), w, box)
		_:
			_draw_thing(_held, p + Vector2(0.0, 50.0), 1.0)


# Raftaki şey: base alt orta, s ölçek (rafta küçük, parmakta tam boy)
func _draw_thing(thing: Dictionary, base: Vector2, s: float) -> void:
	match thing["what"]:
		"box":
			var w: float = Settings.BOX_WIDTH[thing["size"]] * s
			Paket.draw_flat_box(_front, base, w)
		"tape":
			var c := base + Vector2(0.0, -46.0 * s)
			Cizim.daire(_front, c, 44.0 * s, OUT)
			Cizim.daire(_front, c, 39.0 * s, Color(0.62, 0.78, 0.95))
			Cizim.daire(_front, c, 18.0 * s, OUT)
			Cizim.daire(_front, c, 14.0 * s, Color("f2cf98"))
			_front.draw_rect(Rect2(c.x + 30.0 * s, c.y + 26.0 * s, 46.0 * s, 14.0 * s), Color(0.62, 0.78, 0.95, 0.9))
		"stamp":
			var r := Rect2(base + Vector2(-40.0, -100.0) * s, Vector2(80.0, 96.0) * s)
			_front.draw_rect(r, Color.WHITE)
			_front.draw_rect(r.grow(-8.0 * s), Paket.STAMP[0])
			_front.draw_rect(r, OUT, false, 4.0)
			Cizim.daire(_front, r.get_center(), 16.0 * s, Color.WHITE)
		"rubber":
			var pad := Rect2(base + Vector2(-46.0, -30.0) * s, Vector2(92.0, 30.0) * s)
			_front.draw_rect(Rect2(base + Vector2(-12.0, -80.0) * s, Vector2(24.0, 52.0) * s), Color("c98b4e"))
			Cizim.daire(_front, base + Vector2(0.0, -90.0) * s, 22.0 * s, OUT)
			Cizim.daire(_front, base + Vector2(0.0, -90.0) * s, 18.0 * s, Color("ff8fc0"))
			_front.draw_rect(pad, Color("7650c4"))
			_front.draw_rect(pad, OUT, false, 4.0)


# Balon: eşya → alıcının evi
func _draw_bubble() -> void:
	if parcel.is_empty() or done() and _box_slide > 0.0:
		return
	var c: Vector2 = plan["bubble"]
	var s := 1.0 + 0.12 * _bubble_pulse * absf(sin(_time * 12.0))
	var size := Vector2(270.0, 136.0) * s
	var rect := Rect2(c - size / 2.0, size)
	var box_style := StyleBoxFlat.new()
	box_style.bg_color = Color.WHITE
	box_style.border_color = OUT
	box_style.set_border_width_all(6)
	box_style.set_corner_radius_all(40)
	box_style.anti_aliasing = true
	var tail := PackedVector2Array([rect.position + Vector2(30.0, size.y - 34.0), rect.position + Vector2(40.0, size.y - 6.0),
		rect.position + Vector2(-50.0, size.y + 30.0)])
	_front.draw_colored_polygon(tail, Color.WHITE)
	_front.draw_polyline(PackedVector2Array([tail[0], tail[2], tail[1]]), OUT, 6.0, true)
	_front.draw_style_box(box_style, rect)
	Paket.draw_item(_front, parcel["item"], rect.position + Vector2(size.x * 0.24, size.y * 0.86), size.y * 0.66, size.x * 0.36)
	var arrow := rect.position + Vector2(size.x * 0.5, size.y * 0.5)
	_front.draw_line(arrow + Vector2(-18.0, 0.0), arrow + Vector2(18.0, 0.0), OUT, 7.0)
	_front.draw_colored_polygon(PackedVector2Array([arrow + Vector2(30.0, 0.0), arrow + Vector2(14.0, -14.0), arrow + Vector2(14.0, 14.0)]), OUT)
	Ev.draw_house(_front, rect.position + Vector2(size.x * 0.77, size.y * 0.86), size.y * 0.5, parcel["to"], {"face": true})
