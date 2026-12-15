extends Node2D
# Evin içi (Room): ön duvarı açık oda; arka duvar evin cinsine ve rengine göre (tuğla evde çatı boyasının açık tonunda
# çizgili duvar kağıdı, kütük evde kütük duvar, ahırda tahta), altta tahta zemin, duvarda pencere. Çocuğun koyduğu
# mobilyalar (ayarlar.gd FURNITURE; görseller mobilya_<eşya>.svg) odada durur: konumları odanın içinde 0..1 (her ekranda
# aynı yerde); halı her şeyin altında, öteki eşyalar aşağıdaki öne gelecek sırayla çizilir. Sağ üstte yazısız büyük tamam
# düğmesi (yeşil, onay işareti). Dokunmayı ve sürüklemeyi oyun yönetir; burası çizer ve sorulara cevap verir.

const Settings := preload("res://oyunlar/hayvan_insaatcilari/ayarlar.gd")

const OUT := Color("3b2f6b")
const FLOOR := Color("e8b679")
const FLOOR_DARK := Color("c98b4e")
const SKY := Color("bfe6ff")
const LOG := Color("c98b4e")
const LOG_LIGHT := Color("e8b273")
const BOARD := Color("e8b679")
const BOARD_DARK := Color("b98245")
const OK_COLOR := Color("5cc24a")
const OUTSIDE := Color("ffe9c7")
const OUTSIDE_DOT := Color("ffd9a0")

var screen := Vector2(1280, 720)
var rect := Rect2(0, 0, 800, 560)
var floor_y: float = 400.0
var button_center := Vector2(1200, 70)
var button_radius: float = 56.0
## Bu odanın evi (arsa) ve yapi.gd to_dict'i (duvarın görünüşü)
var lot: String = ""
var house: Dictionary = {}
## Eşyalar: {"id": "mobilya_<eşya>", "x", "y"} (oturduğu nokta, odanın içinde 0..1)
var items: Array[Dictionary] = []

var _textures := {}
var _time: float = 0.0
var _pulse: float = 0.0


func layout(plan: Dictionary) -> void:
	screen = plan["screen"]
	rect = plan["room"]
	floor_y = plan["floor"]
	button_center = plan["button"]
	button_radius = plan["button_radius"]
	queue_redraw()


func setup(house_lot: String, house_item: Dictionary, saved: Array) -> void:
	lot = house_lot
	house = house_item
	items.clear()
	for item: Dictionary in saved:
		if Settings.FURNITURE.has(str(item.get("id", "")).trim_prefix("mobilya_")):
			items.append({"id": item["id"], "x": clampf(float(item.get("x", 0.5)), 0.0, 1.0), "y": clampf(float(item.get("y", 0.5)), 0.0, 1.0)})
	queue_redraw()


## Kayıt için eşyaların listesi
func to_list() -> Array:
	return items.duplicate(true)


func contains(point: Vector2) -> bool:
	return rect.has_point(point)


## Eşya odaya kondu (nokta odanın içine çekilir); sırası döner
func add(id: String, point: Vector2) -> int:
	var p := Vector2(clampf(point.x, rect.position.x, rect.end.x), clampf(point.y, rect.position.y, rect.end.y))
	items.append({"id": id, "x": (p.x - rect.position.x) / rect.size.x, "y": (p.y - rect.position.y) / rect.size.y})
	queue_redraw()
	return items.size() - 1


func remove(index: int) -> Dictionary:
	var item: Dictionary = items[index]
	items.remove_at(index)
	queue_redraw()
	return item


## Eşyanın oturduğu nokta (ekranda)
func item_point(index: int) -> Vector2:
	var item: Dictionary = items[index]
	return rect.position + Vector2(float(item["x"]), float(item["y"])) * rect.size


## Eşyanın ekranda kapladığı dikdörtgen
func item_rect(index: int) -> Rect2:
	var id: String = items[index]["id"]
	var info := Settings.tool_info(id)
	var texture := _texture(id)
	var w := float(info["width"]) * rect.size.y
	var item_size := Vector2(w, w * texture.get_height() / texture.get_width())
	return Rect2(item_point(index) - item_size * Vector2(info["tip"]), item_size)


## Noktadaki en öndeki eşya (yoksa -1)
func item_at(point: Vector2) -> int:
	var order := _draw_order()
	for k in range(order.size() - 1, -1, -1):
		if item_rect(order[k]).grow(6.0).has_point(point):
			return order[k]
	return -1


func button_contains(point: Vector2) -> bool:
	return point.distance_to(button_center) <= button_radius * 1.15


## Tamam düğmesi dikkat çeksin (boşta)
func pulse_button() -> void:
	_pulse = 1.0


# Halılar önce, ötekiler aşağıda olan önde olacak sırayla
func _draw_order() -> Array[int]:
	var order: Array[int] = []
	for i in items.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		var ra: bool = Settings.FURNITURE[str(items[a]["id"]).trim_prefix("mobilya_")].get("rug", false)
		var rb: bool = Settings.FURNITURE[str(items[b]["id"]).trim_prefix("mobilya_")].get("rug", false)
		if ra != rb:
			return ra
		return float(items[a]["y"]) < float(items[b]["y"]))
	return order


func _process(delta: float) -> void:
	_time += delta
	_pulse = move_toward(_pulse, 0.0, delta * 1.5)
	queue_redraw()


func _draw() -> void:
	# Odanın çevresi: ekranı kaplayan krem zemin, puantiyeli (ekranın ortasından hizalı)
	draw_rect(Rect2(Vector2.ZERO, screen), OUTSIDE)
	var step := 60.0
	var y0 := fmod(screen.y / 2.0, step) - step
	while y0 < screen.y + step:
		var x0 := fmod(screen.x / 2.0, step) - step + (step / 2.0 if int((y0 + step * 10.0) / step) % 2 == 0 else 0.0)
		while x0 < screen.x + step:
			Cizim.daire(self, Vector2(x0, y0), 6.0, OUTSIDE_DOT)
			x0 += step
		y0 += step
	_draw_wall()
	_draw_floor()
	for i in _draw_order():
		var r := item_rect(i)
		draw_texture_rect(_texture(items[i]["id"]), r, false)
	# Odanın çerçevesi
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0, 0, 0, 0)
	frame.border_color = OUT
	frame.set_border_width_all(8)
	frame.set_corner_radius_all(18)
	frame.anti_aliasing = true
	draw_style_box(frame, rect.grow(4.0))
	_draw_button()


func _draw_wall() -> void:
	var wall := Rect2(rect.position, Vector2(rect.size.x, floor_y - rect.position.y))
	var building: String = house.get("building", "tugla")
	if building in ["kutuk", "agac_ev"]:
		draw_rect(wall, LOG)
		var h := wall.size.y / 6.0
		for k in 6:
			var y := wall.position.y + k * h
			draw_rect(Rect2(wall.position.x, y + 3.0, wall.size.x, h - 6.0), LOG_LIGHT)
			draw_line(Vector2(wall.position.x, y), Vector2(wall.end.x, y), Color(OUT, 0.4), 3.0)
	elif building == "ahir":
		var colors: Array = Settings.PAINTS.get(house.get("color", "kirmizi"), Settings.PAINTS["kirmizi"])
		var base: Color = colors[0] if float(house.get("wall_paint", 0.0)) > 0.0 else BOARD
		draw_rect(wall, base)
		var x := wall.position.x + 46.0
		while x < wall.end.x:
			draw_line(Vector2(x, wall.position.y), Vector2(x, wall.end.y), BOARD_DARK, 3.0)
			x += 46.0
	else:
		var colors: Array = Settings.PAINTS.get(house.get("color", "mavi"), Settings.PAINTS["mavi"])
		draw_rect(wall, colors[0])
		var x := wall.position.x + 20.0
		while x < wall.end.x:
			draw_rect(Rect2(x, wall.position.y, minf(22.0, wall.end.x - x), wall.size.y), Color(colors[1], 0.18))
			x += 64.0
	# Pencere: gökyüzü, bulut, çerçeve
	var win := Rect2(wall.position + Vector2(wall.size.x * 0.58, wall.size.y * 0.16), Vector2(wall.size.x * 0.2, wall.size.y * 0.36))
	draw_rect(win, SKY)
	Cizim.daire(self, win.position + win.size * Vector2(0.35, 0.4), win.size.y * 0.12, Color.WHITE)
	Cizim.daire(self, win.position + win.size * Vector2(0.52, 0.36), win.size.y * 0.15, Color.WHITE)
	draw_line(win.position + Vector2(win.size.x / 2.0, 0), win.position + Vector2(win.size.x / 2.0, win.size.y), Color.WHITE, 8.0)
	draw_line(win.position + Vector2(0, win.size.y / 2.0), win.position + Vector2(win.size.x, win.size.y / 2.0), Color.WHITE, 8.0)
	draw_rect(win, OUT, false, 6.0, true)
	draw_line(Vector2(wall.position.x, wall.end.y), Vector2(wall.end.x, wall.end.y), OUT, 5.0, true)


func _draw_floor() -> void:
	var floor_rect := Rect2(Vector2(rect.position.x, floor_y), Vector2(rect.size.x, rect.end.y - floor_y))
	draw_rect(floor_rect, FLOOR)
	var y := floor_y + 26.0
	var k := 0
	while y < rect.end.y:
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), FLOOR_DARK, 3.0)
		var x := rect.position.x + (60.0 if k % 2 == 0 else 120.0)
		while x < rect.end.x:
			draw_line(Vector2(x, y - 26.0), Vector2(x, y), FLOOR_DARK, 3.0)
			x += 120.0
		y += 26.0
		k += 1


# Tamam düğmesi: yeşil daire, beyaz onay işareti (yazısız); boşta nabız gibi atar
func _draw_button() -> void:
	var r := button_radius * (1.0 + 0.12 * sin(_pulse * PI * 3.0) * _pulse)
	Cizim.daire(self, button_center + Vector2(0, 5), r + 4.0, Color(OUT, 0.2))
	Cizim.daire(self, button_center, r + 5.0, OUT)
	Cizim.daire(self, button_center, r, OK_COLOR)
	var tick := PackedVector2Array([button_center + Vector2(-0.42, 0.02) * r, button_center + Vector2(-0.12, 0.32) * r,
		button_center + Vector2(0.45, -0.3) * r])
	draw_polyline(tick, Color.WHITE, r * 0.2, true)
	Cizim.daire(self, button_center + Vector2(-0.35, -0.45) * r, r * 0.12, Color(1, 1, 1, 0.5))


func _texture(id: String) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = Settings.texture(id)
	return _textures[id]
