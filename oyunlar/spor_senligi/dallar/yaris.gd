extends "res://oyunlar/spor_senligi/dallar/dal.gd"
# Yarış tabanı (Race): çuval, yüzme, bisiklet ve kayak bunu extends eder. Sporcu ve üç rakip hayvan yan yana
# şeritlerde yarışır; şeritler arkadan öne doğru genişler ve rakipler öne doğru büyür (derinlik, ayarlar.gd LANE_Y /
# LANE_SCALE). Pist ekrandan uzundur: kamera (cam_x) sporcuyu ekranda sabit tutar, bitişe yaklaşınca durur. Yarış üç
# ışıkla başlar (kırmızı, kırmızı, kırmızı, yeşil). Rakiplerin hızı bir zaman eğrisidir (hesap.gd rival_progress):
# bitiş süreleri referans sürenin düzeye göre aralığındadır, bu yüzden çocuk her zaman birinci olmaz. Sporcu
# bitirince sıra, kendinden önce bitiren rakip sayısıdır; sıralama panosu (Board) basamaklı kürsüde dört hayvanı gösterir,
# sonra finished(sonuç) ve tören (sıraya göre altın, gümüş, bronz, katılım rozeti).
#
# Alt dalın yapacakları: _begin_race (kurulum; course_start / course_length ver), _tick_event(delta) (sporcunun hareketi;
# bitişte player_finished()), player_x() (sporcunun dünya x'i), isteğe _pose_rival, _draw_event_hud, _ref_time().
# Alt dal sporcunun konumunu kendi ayarlar (athlete.position = Vector2(screen_x(wx), şerit y'si), ölçek, z_index =
# lane_z(y)). Yarış sürerken racing true olur; dokunuşlar yalnızca o zaman geçerlidir.

enum RaceState { LIGHTS, GO, ENDING, BOARD, OVER }

var race_state: RaceState = RaceState.OVER
var racing: bool = false               # yeşil ışıktan sporcu bitirene kadar
var race_time: float = 0.0             # yeşil ışıktan beri geçen süre
var cam_x: float = 0.0                 # kamera: dünya x'i - ekran x'i
var course_start: float = 170.0        # başlangıç çizgisinin dünya x'i
var course_length: float = 2400.0      # başlangıçtan bitiş çizgisine
var player_lane: int = Settings.PLAYER_LANE
var player_time: float = -1.0
var rank: int = 0                      # sporcunun sırası (bitirince; 1..4)
var rivals: Array[Dictionary] = []     # {"id", "kit", "lane", "time", "phase", "node", "progress", "done"}

var _picks: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _lights_t: float = 0.0
var _ending_t: float = 0.0
var _lane_fronts: Array[Node2D] = []
var _lane_backs: Array[Node2D] = []
var _board: Board
var _faces := {}


class Board extends Node2D:
	# Sıralama panosu: perde, dört basamaklı kürsü (2. solda, 1. ortada, 3. sağda, 4. en sağda alçakta); her basamakta
	# madalya, üstünde hayvanın yüzü; sporcunun yüzü büyük, altın halkalı ve zıplar
	const Settings := preload("res://oyunlar/spor_senligi/ayarlar.gd")
	const Medal := preload("res://oyunlar/spor_senligi/madalya.gd")
	const OUT := Color("3b2f6b")
	const STEP_X: Array[float] = [545.0, 335.0, 755.0, 965.0]      # sıraya göre basamağın sol kenarı
	const STEP_HEIGHT: Array[float] = [150.0, 110.0, 80.0, 50.0]
	const STEP_WIDTH := 190.0
	const BASE_Y := 610.0
	const APPEAR: Array[float] = [1.5, 1.0, 0.5, 0.0]               # sıraya göre basamağın belireceği an

	var entries: Array[Dictionary] = []    # {"rank", "face", "color", "player"}
	var screen := Rect2(0, 0, 1280, 720)
	var active: bool = false
	var _t: float = 0.0

	func open(list: Array[Dictionary], screen_rect: Rect2) -> void:
		entries = list
		screen = screen_rect
		active = true
		_t = 0.0
		visible = true

	func close() -> void:
		active = false
		visible = false

	func _process(delta: float) -> void:
		if active:
			_t += delta
			queue_redraw()

	func _draw() -> void:
		if not active:
			return
		draw_rect(screen.grow(20.0), Color(0.16, 0.12, 0.35, 0.6 * clampf(_t / 0.3, 0.0, 1.0)))
		var order := entries.duplicate()
		order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["rank"] > b["rank"])
		for e: Dictionary in order:
			_draw_step(e)

	func _draw_step(e: Dictionary) -> void:
		var i: int = int(e["rank"]) - 1
		var grow := clampf((_t - APPEAR[i] - 0.3) / 0.35, 0.0, 1.0)
		if grow <= 0.0:
			return
		var ease_grow := 1.0 - pow(1.0 - grow, 3.0)
		var h := STEP_HEIGHT[i] * ease_grow
		var colors := Settings.tier_colors(int(e["rank"]))
		var box := Rect2(STEP_X[i], BASE_Y - h, STEP_WIDTH, h)
		draw_rect(box, colors[1])
		draw_rect(Rect2(box.position, Vector2(STEP_WIDTH, minf(14.0, h))), colors[0])
		draw_rect(Rect2(box.position + Vector2(0.0, h * 0.8), Vector2(STEP_WIDTH, h * 0.2)), colors[2])
		draw_rect(box, OUT, false, 4.0)
		if grow < 1.0:
			return
		# Madalya basamağın önünde
		var mid := box.position + Vector2(STEP_WIDTH / 2.0, minf(h * 0.55, 62.0))
		Medal.draw_medal(self, mid, minf(h * 0.3, 28.0), int(e["rank"]))
		# Yüz basamağın üstüne düşer
		var drop := clampf((_t - APPEAR[i] - 0.65) / 0.3, 0.0, 1.0)
		if drop <= 0.0:
			return
		var size := 190.0 if e["player"] else 140.0
		var bob := -absf(sin(_t * 5.0)) * 16.0 if e["player"] else 0.0
		var center := Vector2(box.position.x + STEP_WIDTH / 2.0, box.position.y - size * 0.5 - (1.0 - drop) * 160.0 + bob + 6.0)
		Cizim.daire(self, center, size * 0.5, Color(e["color"], 0.9))
		draw_arc(center, size * 0.5, 0.0, TAU, 40, OUT, 5.0)
		if e["player"]:
			draw_arc(center, size * 0.5 + 8.0, 0.0, TAU, 40, Color("ffcc33"), 7.0)
		draw_texture_rect(e["face"], Rect2(center - Vector2.ONE * size * 0.46, Vector2.ONE * size * 0.92), false)
		if e["player"]:
			var tip := center + Vector2(0.0, -size * 0.5 - 24.0 + bob * 0.3)
			var pts := PackedVector2Array([tip + Vector2(-16, -18), tip + Vector2(16, -18), tip])
			draw_colored_polygon(pts, Color("ffcc33"))
			pts.append(pts[0])
			draw_polyline(pts, OUT, 3.0)


func _ready() -> void:
	super._ready()
	_front.z_index = 100
	_hud.z_index = 200
	# Şerit katmanları: arka (yarışçının altı: bisiklet), yarışçı, ön (yarışçının hemen önü: su); arkadaki şerit önce çizilir
	for i in Settings.LANES:
		if _has_lane_backs():
			_add_lane_layer(lane_z(i) - 1, _lane_backs, _draw_lane_back, i)
		if _has_lane_fronts():
			_add_lane_layer(lane_z(i) + 1, _lane_fronts, _draw_lane_front, i)
	_board = Board.new()
	_board.z_index = 300
	_board.visible = false
	add_child(_board)


func _add_lane_layer(z: int, list: Array[Node2D], drawer: Callable, lane: int) -> void:
	var layer := Node2D.new()
	layer.z_index = z
	layer.draw.connect(drawer.bind(layer, lane))
	add_child(layer)
	list.append(layer)


func _process(delta: float) -> void:
	super._process(delta)
	for layer in _lane_fronts:
		layer.queue_redraw()
	for layer in _lane_backs:
		layer.queue_redraw()


func layout(screen_local: Rect2) -> void:
	super.layout(screen_local)
	_board.screen = screen_local


# --- Alt dalların dolduracağı yerler ---

func _begin_race() -> void:
	pass


func _tick_event(_delta: float) -> void:
	pass


## Sporcunun dünyadaki x'i (kamera ve yarış çubuğu için)
func player_x() -> float:
	return course_start


## Dalın referans süresi (ayarlar.gd REF_TIME)
func _ref_time() -> float:
	return 24.0


## Şerit önü katmanları var mı (yüzmede suyun her şeritte sporcunun önünde kalan kısmı)
func _has_lane_fronts() -> bool:
	return false


## Şerit arkası katmanları var mı (bisiklette her yarışçının bisikleti)
func _has_lane_backs() -> bool:
	return false


## Şeridin arkasında çizilenler (yarışçının hemen arkası: z_index = lane_z - 1)
func _draw_lane_back(_layer: Node2D, _lane: int) -> void:
	pass


## Şeridin önünde çizilenler (yarışçının hemen önü: z_index = lane_z + 1)
func _draw_lane_front(_layer: Node2D, _lane: int) -> void:
	pass


## Rakip yerine konur: wx dünya x'i. Varsayılan: şeridinde, şerit boyutunda koşar
func _pose_rival(r: Dictionary, wx: float, _delta: float) -> void:
	var node: Node2D = r["node"]
	var lane: int = r["lane"]
	node.position = Vector2(screen_x(wx), lane_y(lane))
	node.scale = Vector2.ONE * lane_scale(lane)
	node.run_amount = 0.0 if r["done"] else 0.7


## Rakibe dalın donanımı giydirilir (çuval, kayak)
func _dress_rival(_node: Animal, _pick: Dictionary) -> void:
	pass


func _draw_event_hud() -> void:
	pass


# --- Şeritler ve perspektif ---

func lane_y(i: int) -> float:
	return Settings.LANE_Y[clampi(i, 0, Settings.LANES - 1)]


func lane_scale(i: int) -> float:
	return Settings.LANE_SCALE[clampi(i, 0, Settings.LANES - 1)]


## Başlangıç ve bitiş çizgisi eğik olduğundan şeridin çizgiyle hizası (dünya x'ine eklenir): arka şerit biraz ileride
func lane_offset(i: int) -> float:
	return (Hesap.lane_edge(Settings.LANES / 2) - lane_y(i)) * Settings.FINISH_SLANT


## Verilen ayak yüksekliğine en yakın şerit
func lane_at(y: float) -> int:
	var best := 0
	for i in Settings.LANES:
		if absf(Settings.LANE_Y[i] - y) < absf(Settings.LANE_Y[best] - y):
			best = i
	return best


## Yarışçının çizim sırası (z_index): arkadaki şerit önce
func lane_z(i: int) -> int:
	return 10 + i * 4


func screen_x(wx: float) -> float:
	return wx - cam_x


func finish_x() -> float:
	return course_start + course_length


## Şerit ayırıcı çizgileri: öne doğru kalınlaşır
func _draw_lane_lines(ci: Node2D, color: Color, base_width: float = 3.0) -> void:
	var left := screen.position.x - 10.0
	var right := screen.end.x + 10.0
	for j in Settings.LANES + 1:
		var y := Hesap.lane_edge(j)
		ci.draw_line(Vector2(left, y), Vector2(right, y), color, base_width * lerpf(0.8, 1.8, float(j) / Settings.LANES))


## Şeritlerin ortasında kesik çizgiler: dünyaya sabit, aralıkları şerit boyutuyla büyür (derinlik)
func _draw_lane_dashes(ci: Node2D, color: Color, period: float = 110.0, length: float = 46.0) -> void:
	var left := screen.position.x - 10.0
	var right := screen.end.x + 10.0
	for i in Settings.LANES:
		var s := lane_scale(i)
		var step := period * s
		var y := lane_y(i) + 10.0 * s
		var k := floori((cam_x + left) / step)
		var x := k * step - cam_x
		while x < right:
			ci.draw_line(Vector2(x, y), Vector2(x + length * s, y), color, 4.0 * s)
			x += step


## Dama desenli çizgi (başlangıç / bitiş): bütün şeritleri keser; yukarısı sağa eğik (oblik bakış), hücreler şeritle büyür
func _draw_cross_line(ci: Node2D, wx: float, columns: int = 2) -> void:
	var ref_y := Hesap.lane_edge(Settings.LANES / 2)
	var base_x := screen_x(wx)
	if base_x < screen.position.x - 120.0 or base_x > screen.end.x + 120.0:
		return
	for i in Settings.LANES:
		var top := Hesap.lane_edge(i)
		var bottom := Hesap.lane_edge(i + 1)
		var cell := 12.0 * lane_scale(i)
		var rows := maxi(1, roundi((bottom - top) / cell))
		var h := (bottom - top) / rows
		for row in rows:
			var y0 := top + row * h
			var y1 := y0 + h
			var x0 := base_x + (ref_y - y0) * Settings.FINISH_SLANT
			var x1 := base_x + (ref_y - y1) * Settings.FINISH_SLANT
			for col in columns:
				var c := Color.WHITE if (row + col) % 2 == 0 else OUT
				var a := col * cell
				var b := a + cell
				ci.draw_colored_polygon(PackedVector2Array([Vector2(x0 + a, y0), Vector2(x0 + b, y0), Vector2(x1 + b, y1), Vector2(x1 + a, y1)]), c)


# --- Akış ---

## Yarış başlamadan rakipler seçilir (tribün onları dışarıda bırakır)
func start(animal_id: String, athlete_kit: Dictionary, difficulty: int = 0) -> void:
	_picks = Settings.pick_rivals(animal_id, athlete_kit)
	super.start(animal_id, athlete_kit, difficulty)


func _reserved_ids() -> Array[String]:
	var out: Array[String] = []
	for p in _picks:
		out.append(p["id"])
	return out


func _whistle_at_start() -> bool:
	return false


func _begin() -> void:
	_clear_rivals()
	_rng.randomize()
	race_time = 0.0
	cam_x = 0.0
	player_time = -1.0
	rank = 0
	_lights_t = 0.0
	_ending_t = 0.0
	racing = false
	player_lane = Settings.PLAYER_LANE
	course_start = 170.0
	_board.close()
	_begin_race()
	for p in _picks:
		var node := Animal.new()
		add_child(node)
		node.setup(Settings.animal(p["id"]), Settings.ATHLETE_SIZE)
		node.set_kit(p["kit"])
		_dress_rival(node, p)
		node.eager = true
		node.z_index = lane_z(p["lane"])
		rivals.append({"id": p["id"], "kit": p["kit"], "lane": p["lane"], "node": node, "done": false, "progress": 0.0,
			"time": Hesap.rival_time(_ref_time(), level, _rng), "phase": _rng.randf() * TAU})
	for r in rivals:
		_pose_rival(r, course_start + lane_offset(r["lane"]), 0.0)
	race_state = RaceState.LIGHTS


func _clear_rivals() -> void:
	for r in rivals:
		if is_instance_valid(r["node"]):
			(r["node"] as Node2D).queue_free()
	rivals.clear()


func stop() -> void:
	super.stop()
	race_state = RaceState.OVER
	racing = false
	if _board:
		_board.close()


func _tick(delta: float) -> void:
	match race_state:
		RaceState.LIGHTS:
			var before := _lights_t
			_lights_t += delta
			for k in 3:
				var at := 0.3 + k * 0.6
				if before < at and _lights_t >= at:
					sounds.play("pop", 0.9 + k * 0.15)
			if _lights_t >= Settings.LIGHTS_TIME:
				race_state = RaceState.GO
				racing = true
				sounds.play("duduk")
		RaceState.GO:
			race_time += delta
		RaceState.ENDING:
			race_time += delta
			_ending_t += delta
			if _ending_t >= Settings.RANK_WAIT or rivals.all(func(r: Dictionary) -> bool: return r["done"]):
				_show_board()
	if race_state != RaceState.OVER:
		_update_camera(delta)
		_update_rivals(delta)
		_tick_event(delta)


func _update_camera(delta: float) -> void:
	var target := clampf(player_x() - Settings.PLAYER_SCREEN_X, 0.0, maxf(finish_x() - Settings.CAMERA_FINISH_X, 0.0))
	cam_x = lerpf(cam_x, target, 1.0 - exp(-8.0 * delta))


func _update_rivals(delta: float) -> void:
	for r in rivals:
		var p := Hesap.rival_progress(race_time, r["time"], r["phase"])
		r["progress"] = p
		var wx := course_start + p * course_length + lane_offset(r["lane"])
		if race_time >= r["time"]:
			if not r["done"]:
				r["done"] = true
				(r["node"] as Animal).cheer()
			wx += 130.0 * (1.0 - exp(-3.0 * (race_time - r["time"])))
		_pose_rival(r, wx, delta)


## Sporcu bitiş çizgisini geçti (alt dal çağırır): sıra belli olur, rakipler biraz beklenir, sonra pano
func player_finished() -> void:
	if race_state != RaceState.GO:
		return
	player_time = race_time
	var times: Array = []
	for r in rivals:
		times.append(r["time"])
	rank = Hesap.rank_among(player_time, times)
	race_state = RaceState.ENDING
	racing = false
	_ending_t = 0.0


func _show_board() -> void:
	race_state = RaceState.BOARD
	var list: Array[Dictionary] = [{"rank": rank, "face": _face(athlete_id), "player": true,
		"color": Settings.KIT_COLORS.get(kit.get("color", ""), Settings.KIT_COLORS["kirmizi"])[0]}]
	var others: Array[Dictionary] = []
	for r in rivals:
		others.append({"time": r["time"], "id": r["id"], "kit": r["kit"]})
	others.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["time"] < b["time"])
	var next_rank := 1
	for o in others:
		if next_rank == rank:
			next_rank += 1
		list.append({"rank": next_rank, "face": _face(o["id"]), "player": false,
			"color": Settings.KIT_COLORS.get(o["kit"].get("color", ""), Settings.KIT_COLORS["kirmizi"])[0]})
		next_rank += 1
	_board.open(list, screen)
	sounds.play("alkis")
	_stands.cheer(rank <= 3)
	athlete.cheer()
	if not await _wait(Settings.RANK_BOARD_TIME):
		return
	race_state = RaceState.OVER
	finished.emit({"value": float(Settings.RANK_PARTICIPATION - rank) / 3.0, "great": rank == 1, "rank": rank})


func _face(id: String) -> Texture2D:
	if not _faces.has(id):
		_faces[id] = load("res://oyunlar/spor_senligi/gorseller/yuz_%s.svg" % id)
	return _faces[id]


# --- Yarış çubuğu ve ışıklar ---

func _draw_hud() -> void:
	_draw_race_bar()
	_draw_lights()
	_draw_event_hud()


# Üstte ilerleme çubuğu: dört hayvanın yüzü bitişe doğru kayar (sporcu altın halkalı); yazı yok
func _draw_race_bar() -> void:
	var x0 := 420.0
	var x1 := 860.0
	var y := 62.0
	_hud.draw_line(Vector2(x0, y), Vector2(x1, y), OUT, 14.0)
	_hud.draw_line(Vector2(x0, y), Vector2(x1, y), Color(1, 1, 1, 0.9), 8.0)
	for k in 4:
		_hud.draw_rect(Rect2(x1 + 6.0 + (k % 2) * 8.0, y - 16.0 + k * 8.0, 8.0, 8.0), Color.WHITE if (k + k / 2) % 2 == 0 else OUT)
	var marks: Array[Dictionary] = []
	for r in rivals:
		marks.append({"p": minf(r["progress"], 1.0), "id": r["id"], "kit": r["kit"], "player": false})
	var mine := clampf((player_x() - course_start) / maxf(course_length, 1.0), 0.0, 1.0)
	marks.append({"p": mine, "id": athlete_id, "kit": kit, "player": true})
	for m in marks:
		var c := Vector2(lerpf(x0, x1, m["p"]), y)
		var color: Color = Settings.KIT_COLORS.get(m["kit"].get("color", ""), Settings.KIT_COLORS["kirmizi"])[0]
		var r := 24.0 if m["player"] else 19.0
		Cizim.daire(_hud, c, r + 3.0, OUT)
		Cizim.daire(_hud, c, r, color)
		if m["player"]:
			_hud.draw_arc(c, r + 3.0, 0.0, TAU, 32, GOLD, 5.0)
		_hud.draw_texture_rect(_face(m["id"]), Rect2(c - Vector2.ONE * r * 0.95, Vector2.ONE * r * 1.9), false)


# Başlangıç ışıkları: üç kırmızı sırayla yanar, sonra yeşil
func _draw_lights() -> void:
	if race_state != RaceState.LIGHTS and not (race_state == RaceState.GO and race_time < 0.8):
		return
	var c := Vector2(640.0, 150.0)
	var box := Rect2(c - Vector2(110.0, 38.0), Vector2(220.0, 76.0))
	_hud.draw_rect(box, OUT)
	_hud.draw_rect(box.grow(-4.0), Color("4a3f7a"))
	var green := race_state == RaceState.GO
	for k in 3:
		var on := green or _lights_t >= 0.3 + k * 0.6
		var color := Color("5cdc5c") if green else Color("ff4a4a")
		var lamp := c + Vector2((k - 1) * 66.0, 0.0)
		Cizim.daire(_hud, lamp, 26.0, Color(0.12, 0.1, 0.25))
		if on:
			Cizim.daire(_hud, lamp, 32.0, Color(color, 0.3))
			Cizim.daire(_hud, lamp, 24.0, color)
			Cizim.daire(_hud, lamp + Vector2(-7, -8), 6.0, Color(1, 1, 1, 0.6))


# --- Ortak zemin çizimleri ---

## Dünyadaki x'te bütün şeritleri kesen eğik çizgi (yukarısı sağa; oblik bakış)
func _draw_slanted_line(ci: Node2D, wx: float, color: Color, width: float) -> void:
	var ref_y := Hesap.lane_edge(Settings.LANES / 2)
	var top := Hesap.lane_edge(0)
	var bottom := Hesap.lane_edge(Settings.LANES)
	var base_x := screen_x(wx)
	ci.draw_line(Vector2(base_x + (ref_y - top) * Settings.FINISH_SLANT, top), Vector2(base_x + (ref_y - bottom) * Settings.FINISH_SLANT, bottom), color, width)


## Pist boyunca her spacing'te soluk eğik çizgi: kayan zemin hissi
func _draw_ticks(ci: Node2D, color: Color, spacing: float = 200.0) -> void:
	var left := screen.position.x - 200.0
	var right := screen.end.x + 200.0
	var k := floori((cam_x + left) / spacing)
	var x := k * spacing
	while x - cam_x < right:
		_draw_slanted_line(ci, x, color, 3.0)
		x += spacing


## Verilen ayak yüksekliğinde yarışçının boyu: şeritlerin boyları arasında doğrusal (kayakta serbest yükseklik)
func scale_at(y: float) -> float:
	var ys := Settings.LANE_Y
	var ss := Settings.LANE_SCALE
	if y <= ys[0]:
		return ss[0]
	for i in range(1, Settings.LANES):
		if y <= ys[i]:
			return lerpf(ss[i - 1], ss[i], (y - ys[i - 1]) / (ys[i] - ys[i - 1]))
	return ss[Settings.LANES - 1]


## Serbest yükseklikteki yarışçının çizim sırası: şeritlerin sırasıyla uyumlu, süreklidir
func z_at(y: float) -> int:
	return 10 + roundi((y - Settings.LANE_Y[0]) / 16.0)
