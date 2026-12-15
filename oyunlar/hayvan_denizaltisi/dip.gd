extends Node2D
# Deniz dibi (Seabed): dalışın temasına (ayarlar.gd REALMS) ve tohumuna göre kurulan katmanlı dip manzarası. Arkadan
# öne: uzak tepeler ve silüetler (far; kamerayla ve denizaltıyla hafifçe kayar), su rengine karışan büyük simge ve
# uzun bitkiler (back), kum, kayalar / mercanlar / bitki kümeleri (front), öndeki kum sırtı ve ekranın en altında koyu
# yapraklar (near; denizaltının önünde). Bitkiler gölgelendiriciyle (dip.gdshader) salınır, denizaltı geçerken eğilir.
# Görevin oynandığı yerler (clear: [sol, sağ] aralıkları) boş bırakılır: orada yalnızca kum ve arkadaki silüetler var.
# Aynı süs art arda gelmesin diye her tür torbadan çekilir (Bag). Yerleşim yalnızca build'de yapılır; kum da bir kez çizilir.

const Settings := preload("res://oyunlar/hayvan_denizaltisi/ayarlar.gd")
const SHADER := preload("res://oyunlar/hayvan_denizaltisi/dip.gdshader")
const OUT := Color("3b2f6b")
## Öndeki kum sırtı kumun bu kadar altında başlar (px); kayaların dibi onun arkasında kalır
const RIDGE := 46.0

## Karışık çekiliş: torba boşalınca yeniden dolar, aynı ad art arda gelmez
class Bag:
	var _all: Array
	var _left: Array = []
	var _last := ""
	var _rng: RandomNumberGenerator

	func _init(names: Array, rng: RandomNumberGenerator) -> void:
		_all = names
		_rng = rng

	func draw() -> String:
		if _left.is_empty():
			_left = _all.duplicate()
		var i := _rng.randi() % _left.size()
		if _left[i] == _last and _all.size() > 1:
			if _left.size() == 1:
				_left = _all.duplicate()
				_left.erase(_last)
			i = (i + 1) % _left.size()
		_last = _left[i]
		_left.remove_at(i)
		return _last


var rocks: Array = []                   # küçük kayalar: [merkez, yarıçap] (denizaltı çarpar)
var bloom: float = 1.0:                 # mercanların ve bitkilerin rengi: 0 solgun .. 1 canlı
	set(value):
		bloom = value
		_coral_mat.set_shader_parameter("pale", 1.0 - value)
		_plant_mat.set_shader_parameter("pale", (1.0 - value) * 0.65)

var _far := Node2D.new()
var _back := Node2D.new()
var _sand := Node2D.new()
var _front := Node2D.new()
var _ridge := Node2D.new()
var _near := Node2D.new()
var _plant_mat := ShaderMaterial.new()
var _coral_mat := ShaderMaterial.new()
var _back_mat := ShaderMaterial.new()
var _mark_mat := ShaderMaterial.new()
var _far_mat := ShaderMaterial.new()
var _near_mat := ShaderMaterial.new()

var _rng := RandomNumberGenerator.new()
var _realm: Dictionary = {}
var _width: float = 1280.0
var _floor: float = 1580.0
var _bottom: float = 1680.0             # ekranın altı (kamera en aşağıdayken, dünyada)
var _hills: Array = []                  # [noktalar, renk]
var _shadows: Array = []                # kuma düşen gölgeler: [yer, yarı genişlik]
var _marks: Array = []                  # kumdaki dalga izleri ve benekler: [yer, boy]


func _init() -> void:
	for layer in [_far, _back, _sand, _front, _ridge, _near]:
		add_child(layer)
	_near.z_index = 5
	_far.draw.connect(_draw_hills)
	_sand.draw.connect(_draw_sand)
	_ridge.draw.connect(_draw_ridge)
	# [gölgelendirici, salınım, denizaltıdan eğilme]
	for set_ in [[_plant_mat, 0.07, 0.3], [_coral_mat, 0.012, 0.04], [_back_mat, 0.06, 0.12], [_mark_mat, 0.0, 0.0],
			[_far_mat, 0.05, 0.0], [_near_mat, 0.08, 0.2]]:
		set_[0].shader = SHADER
		set_[0].set_shader_parameter("sway", set_[1])
		set_[0].set_shader_parameter("push", set_[2])


## Dipteki kumun yüksekliği (dünyada; x'e göre hafif dalgalı)
func sand_y(x: float) -> float:
	return _floor + sin(x * 0.006) * 14.0 + sin(x * 0.017 + 1.3) * 6.0


## Dibi kurar. realm: tema adı, seed_value: yerleşimin tohumu, site: görev yeri, side: görev yerinin yanı, clear: boş
## kalacak x aralıkları, garden: mercan bahçesi (yuvalardaki mercanlarla karışmasın diye süs mercanı ve büyük kaya yok)
func build(realm: String, seed_value: int, screen: Vector2, area: Rect2, plan: Dictionary, clear: Array, garden: bool, big_rock: Vector2) -> void:
	_realm = Settings.REALMS[realm]
	_rng.seed = seed_value
	_width = screen.x
	_floor = plan["floor_y"]
	_bottom = float(plan["camera_max"]) + screen.y
	for layer in [_far, _back, _front, _near]:
		for child in layer.get_children():
			layer.remove_child(child)
			child.queue_free()
	rocks.clear()
	_shadows.clear()
	_marks.clear()
	var deep: Color = _realm["water"][1]
	_back_mat.set_shader_parameter("fog", Color(deep.lerp(_realm["water"][0], 0.35), 0.5))
	_mark_mat.set_shader_parameter("fog", Color(deep.lerp(_realm["water"][0], 0.35), 0.34))
	_far_mat.set_shader_parameter("fog", Color((_realm["hill"] as Color).darkened(0.06), 0.88))
	_near_mat.set_shader_parameter("fog", Color(deep.darkened(0.45), 0.72))
	var middle := area.get_center().x
	var side: float = plan["side"]
	_build_far()
	_build_back(middle, side, garden)
	if not garden:
		_place(_front, "kaya_buyuk", big_rock + Vector2(0.0, 101.0), 1.0, null)
		_shadows.append([Vector2(big_rock.x, sand_y(big_rock.x) + 34.0), 150.0])
	_build_front(clear, garden, middle, side)
	_build_floor(clear)
	_build_near()
	for layer in [_far, _sand, _ridge]:
		layer.queue_redraw()


## Her karede: denizaltının yeri (ekranda) ve kameranın dibe uzaklığı (0: en aşağıda). Uzak katman daha yavaş kayar.
func follow(sub_screen: Vector2, above: float) -> void:
	for mat: ShaderMaterial in [_plant_mat, _coral_mat, _back_mat, _near_mat]:
		mat.set_shader_parameter("sub", sub_screen)
	var lean := (sub_screen.x / maxf(1.0, _width) - 0.5) * 2.0
	_far.position = Vector2(-lean * 22.0, -above * 0.22)
	_back.position = Vector2(-lean * 8.0, -above * 0.06)
	_near.position = Vector2(lean * 14.0, 0.0)


# --- Yerleşim ---

# Tabanı at noktasında duran süs (size: görselin tasarım boyunun katı; mat null: kıpırdamaz)
func _place(layer: Node2D, id: String, at: Vector2, size: float, mat: ShaderMaterial, flip: bool = false) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = Settings.decor(id)
	sprite.centered = false
	sprite.offset = Vector2(-sprite.texture.get_width() * 0.5, -sprite.texture.get_height())
	sprite.scale = Vector2(-0.5 if flip else 0.5, 0.5) * size        # görseller 2x içe aktarılır
	sprite.position = at
	sprite.material = mat
	layer.add_child(sprite)
	return sprite


func _flip() -> bool:
	return _rng.randf() < 0.5


# Uzakta iki sıra tepe ve aralarında uzun bitkilerin silüetleri
func _build_far() -> void:
	_hills.clear()
	var hill: Color = _realm["hill"]
	for k in 2:
		var pts := PackedVector2Array()
		var base := _floor - 150.0 + k * 75.0
		var phase := _rng.randf() * TAU
		var x := -80.0
		while x <= _width + 100.0:
			pts.append(Vector2(x, base - absf(sin(x * (0.0042 + k * 0.0013) + phase)) * (130.0 - k * 40.0) - sin(x * 0.021 + phase) * 9.0))
			x += 20.0
		pts.append(Vector2(_width + 100.0, _bottom + 400.0))
		pts.append(Vector2(-80.0, _bottom + 400.0))
		_hills.append([pts, hill.lerp(_realm["water"][1], 0.45 - k * 0.35)])
	var tall := Bag.new(_realm["tall"], _rng)
	var x := -20.0
	while x < _width + 40.0:
		for k in 1 + _rng.randi() % 3:
			_place(_far, tall.draw(), Vector2(x + k * 46.0, _floor - 30.0), _rng.randf_range(0.55, 0.95), _far_mat, _flip())
		x += _rng.randf_range(170.0, 330.0)


# Su rengine karışan sıra: görev yerinin öbür yanında büyük simge ve eşyaları, çevrede kümelenen uzun bitkiler
func _build_back(middle: float, side: float, garden: bool) -> void:
	var marks: Array = _realm["marks"]
	var mark_x := middle - side * _rng.randf_range(150.0, 330.0)
	var tall := Bag.new(_realm["tall"], _rng)
	var corals := Bag.new(_realm["corals"], _rng)
	var x := _rng.randf_range(-30.0, 40.0)
	while x < _width + 40.0:
		if absf(x - mark_x) > 170.0:
			_place(_back, tall.draw(), Vector2(x, sand_y(x) + 6.0), _rng.randf_range(0.75, 1.05), _back_mat, _flip())
			if _rng.randf() < 0.6:
				_place(_back, tall.draw(), Vector2(x + 56.0, sand_y(x + 56.0) + 8.0), _rng.randf_range(0.5, 0.75), _back_mat, _flip())
			elif not garden:
				_place(_back, corals.draw(), Vector2(x + 70.0, sand_y(x + 70.0) + 8.0), _rng.randf_range(0.7, 0.95), _back_mat, _flip())
		x += _rng.randf_range(130.0, 260.0)
	var mark: String = marks[_rng.randi() % marks.size()]
	_place(_back, mark, Vector2(mark_x, sand_y(mark_x) + 14.0), float(Settings.MARK_SIZE.get(mark, 1.0)) * _rng.randf_range(0.95, 1.1), _mark_mat, _flip())
	# Eşyalar simgenin iki yanında ve görev yerinin arkasında
	if not (_realm["props"] as Array).is_empty():
		var props := Bag.new(_realm["props"], _rng)
		for px in [mark_x - 250.0, mark_x + 235.0, middle + side * 520.0]:
			_place(_back, props.draw(), Vector2(px, sand_y(px) + 12.0), _rng.randf_range(0.8, 0.95), _mark_mat, _flip())


func _is_clear(clear: Array, x: float, margin: float) -> bool:
	for c in clear:
		if x > c[0] - margin and x < c[1] + margin:
			return true
	return false


# Öndeki kümeler: arkada uzun bitki, önünde mercan / kaya, yanında kısa bitki; aralar düzensiz, kimi yer boş kum
func _build_front(clear: Array, garden: bool, middle: float, side: float) -> void:
	var tall := Bag.new(_realm["tall"], _rng)
	var low := Bag.new(_realm["low"], _rng)
	var corals := Bag.new(_realm["corals"], _rng)
	var stones := Bag.new(_realm["rocks"], _rng)
	var items: Array = []               # [derinlik, ad, x, boy, gölgelendirici]
	var x := _rng.randf_range(-20.0, 30.0)
	var count := 0
	while x < _width + 30.0:
		if not _is_clear(clear, x, 40.0):
			var dir := 1.0 if _flip() else -1.0
			items.append([2.0, tall.draw(), x - dir * 26.0, _rng.randf_range(0.55, 0.85), _plant_mat])
			if count % 3 == 1:
				var r := _rng.randf_range(44.0, 60.0)
				var center := Vector2(x, sand_y(x) + 12.0)
				rocks.append([center, r])
				items.append([r * 0.8 + 12.0, stones.draw(), x, r / 60.0, null])
			elif garden:
				items.append([16.0, low.draw(), x + dir * 20.0, _rng.randf_range(0.7, 0.9), _plant_mat])
			else:
				items.append([14.0, corals.draw(), x + dir * 14.0, _rng.randf_range(0.62, 0.95), _coral_mat])
			var near_x := x + dir * _rng.randf_range(70.0, 92.0)
			if not _is_clear(clear, near_x, 30.0):
				items.append([_rng.randf_range(20.0, 34.0), low.draw(), near_x, _rng.randf_range(0.5, 0.72), _plant_mat])
			count += 1
		x += _rng.randf_range(170.0, 290.0)
	# Görev yerinin dış yanındaki büyük mercanlar (temizlenince renklenir)
	if not garden:
		for dx in [270.0, 352.0]:
			var cx: float = middle + side * 260.0 + side * dx
			items.append([22.0 if dx < 300.0 else 12.0, corals.draw(), cx, 0.85 if dx < 300.0 else 1.0, _coral_mat])
	items.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for item in items:
		var at := Vector2(item[2], sand_y(item[2]) + float(item[0]))
		_place(_front, item[1], at, item[3], item[4], _flip())
		_shadows.append([at, 46.0 * float(item[3])])


# Kumdaki kabuklar, yıldızlar, çakıllar (görevin oynandığı yerlerde değil) ve kumun dalga izleri
func _build_floor(clear: Array) -> void:
	var things := Bag.new(Settings.FLOOR_THINGS, _rng)
	var x := _rng.randf_range(20.0, 90.0)
	while x < _width - 10.0:
		if not _is_clear(clear, x, 20.0):
			var sprite := _place(_front, things.draw(), Vector2(x, sand_y(x) + _rng.randf_range(34.0, 44.0)), _rng.randf_range(0.36, 0.5), null, _flip())
			sprite.rotation = _rng.randf_range(-0.2, 0.2)
		x += _rng.randf_range(110.0, 240.0)
	for k in int(_width / 26.0):
		_marks.append([Vector2(_rng.randf() * _width, _rng.randf()), _rng.randf_range(16.0, 46.0)])


# En önde, ekranın altından çıkan koyu yapraklar (yalnızca kenarlarda)
func _build_near() -> void:
	var low := Bag.new(["cimen_yesil", "cimen_mavi", "kivrik_turkuaz"], _rng)
	for edge in [0.0, 1.0]:
		for k in 3:
			var x: float = edge * _width + (1.0 - edge * 2.0) * (10.0 + k * 74.0)
			var size := 1.0 - k * 0.2
			var id := low.draw()
			_place(_near, id, Vector2(x, _bottom + 26.0), size * (0.55 if id.begins_with("kivrik") else 0.95), _near_mat, _flip())


# --- Çizim ---

func _draw_hills() -> void:
	for h in _hills:
		_far.draw_colored_polygon(h[0], h[1])


func _strip(canvas: Node2D, drop: float, top: Color, bottom: Color, depth: float) -> PackedVector2Array:
	# Kum şeridi: tepesi dalgalı, aşağı doğru koyulaşır
	var edge := PackedVector2Array()
	var pts := PackedVector2Array()
	var colors := PackedColorArray()
	var x := -20.0
	while x <= _width + 40.0:
		edge.append(Vector2(x, sand_y(x * (1.0 if drop == 0.0 else 1.3) + drop * 9.0) + drop))
		x += 20.0
	for p in edge:
		pts.append(p)
		colors.append(top)
	for k in range(edge.size() - 1, -1, -1):
		pts.append(Vector2(edge[k].x, edge[k].y + depth))
		colors.append(bottom)
	canvas.draw_polygon(pts, colors)
	canvas.draw_rect(Rect2(-20.0, _floor + drop + depth - 24.0, _width + 60.0, _bottom + 400.0 - _floor), bottom)
	return edge


func _draw_sand() -> void:
	if _realm.is_empty():
		return
	var sand: Color = _realm["sand"][0]
	var shade: Color = _realm["sand"][1]
	var edge := _strip(_sand, 0.0, sand, sand.lerp(shade, 0.55), 70.0)
	_sand.draw_polyline(edge, shade.darkened(0.12), 5.0, true)
	for s in _shadows:
		_oval(_sand, (s[0] as Vector2) + Vector2(0.0, 2.0), Vector2(s[1], float(s[1]) * 0.2), Color(shade.darkened(0.25), 0.45))


# Öndeki kum sırtı: daha açık, üstünde dalga izleri ve benekler
func _draw_ridge() -> void:
	if _realm.is_empty():
		return
	var sand: Color = (_realm["sand"][0] as Color).lightened(0.18)
	var shade: Color = _realm["sand"][1]
	var edge := _strip(_ridge, RIDGE, sand, sand.lerp(shade, 0.75), 90.0)
	_ridge.draw_polyline(edge, Color(1, 1, 1, 0.55), 4.0, true)
	var deep := maxf(40.0, _bottom - _floor - RIDGE - 24.0)
	for m in _marks:
		var t: float = m[0].y
		var at := Vector2(m[0].x, sand_y(m[0].x * 1.3 + RIDGE * 9.0) + RIDGE + 16.0 + t * deep)
		var r: float = m[1]
		if r < 24.0:
			Cizim.daire(_ridge, at, 2.0 + r * 0.05, Color(shade.darkened(0.1), 0.7))
		else:
			var wave := PackedVector2Array()
			for k in 9:
				wave.append(at + Vector2((k - 4) * r * 0.28, sin(k * 0.8) * 3.0))
			_ridge.draw_polyline(wave, Color(shade.darkened(0.06), 0.55), 3.5, true)


func _oval(canvas: Node2D, center: Vector2, radius: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		pts.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	canvas.draw_colored_polygon(pts, color)
