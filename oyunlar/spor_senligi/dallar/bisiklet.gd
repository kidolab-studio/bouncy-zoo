extends "res://oyunlar/spor_senligi/dallar/yaris.gd"
# Bisiklet (CIRCLE, yarış): tepeli, dört şeritli yol; sporcu ve üç rakip kendi bisikletlerinde pedal çevirir; kamera sporcuyu
# izler. Hayvan eğere oturur (gövde öne eğik, şort ayaklarını örter), iki bacağı pedala, iki kolu gidona uzanır (Rider:
# hayvanın gövde tuvaline eklenen bacak / kol katmanı, iki kemikli bacaklar pedalın çevresini izler). Her şeridin bisikleti
# şeridinin arka katmanında çizilir (yaris.gd _draw_lane_back), arkadaki şerit önce.
# Sağ alttaki büyük pedal düğmesinin çevresinde parmakla daire çizmek pedalı çevirir: çevirdikçe bisiklet ilerler (yönü
# önemsiz). Yokuşta pedal daha az ilerletir, inişte bisiklet kendiliğinden kayar; geri kayma yok. Bitiş çizgisine varınca
# zil çalar; sıra, kendinden önce bitiren rakip sayısıdır. Yol ve pedal hesabı hesap.gd'de.

enum Phase { RIDE, DONE }

const ROAD := Color("6f6a86")
const ROAD_LIGHT := Color("7b7692")
const ROAD_LINE := Color(1, 1, 1, 0.9)
const TIRE := Color("2d2447")
const SHOE := Color("4f4a66")
const EDGE_SCALE: Array[float] = [0.53, 0.59, 0.655, 0.73, 0.80]   # şerit kenarlarının perspektif boyu

var phase: Phase = Phase.DONE
var crank_angle: float = 0.0           # pedalın toplam dönüşü (radyan)
var crank := Settings.CRANK            # pedal düğmesinin yeri (sağ kenar payına göre, layout)
var pedaled: float = 0.0               # parmakla çevrilen toplam

var _wx: float = 0.0                   # bisikletin dünya x'i (iki tekerin ortası)
var _finger_at := Vector2.ZERO
var _holding: bool = false
var _activity: float = 0.0             # pedal çevrilirken 1'e çıkar, yavaşça söner
var _click: float = 0.0                # bir sonraki pedal tıkı (çeyrek tur)
var _riders: Dictionary = {}           # şerit → Rider
var _bikes: Dictionary = {}            # şerit → {"x": dünya x'i, "crank": pedal açısı, "color": çerçeve rengi}


class Rider extends Node2D:
	# Sürücünün bacakları, şortu ve kolları: hayvanın gövde tuvaline (256) eklenir, gövdenin üstünde kafanın altında çizilir.
	# Şort hayvanın kendi ayaklarını örter; bacaklar kalçadan pedala iki kemikle uzanır (diz öne bakar), kollar omuzdan gidona.
	const OUT := Color("3b2f6b")
	const HIP := Vector2(130.0, 234.0)
	const SHOULDER := Vector2(160.0, 198.0)
	const LEG := 47.0                      # uyluk ve baldır uzunluğu (tuval birimi)
	const ARM := 40.0
	const SHOE := Color("4f4a66")

	var skin := Color.WHITE
	var shorts := Color("c23a3a")
	var pedals: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]   # iki pedalın global yeri (0: yakın, 1: uzak)
	var grip := Vector2.ZERO                                    # gidonun tutulan yeri (global)

	func _draw() -> void:
		_leg(to_local(pedals[1]), skin.darkened(0.28))
		_leg(to_local(pedals[0]), skin)
		var pants := PackedVector2Array([Vector2(84, 224), Vector2(174, 224), Vector2(180, 246), Vector2(152, 254), Vector2(106, 254), Vector2(78, 246)])
		draw_colored_polygon(pants, shorts)
		var line := pants.duplicate()
		line.append(pants[0])
		draw_polyline(line, OUT, 5.0, true)
		draw_line(Vector2(96, 232), Vector2(164, 232), shorts.darkened(0.25), 4.0)
		_arm(to_local(grip))

	# İki kemikli uzuv: ucu hedefe uzanır; bend_forward diz / dirsek yönü
	func _bones(from: Vector2, target: Vector2, length: float, forward: bool) -> PackedVector2Array:
		var d := from.distance_to(target)
		var reach := clampf(d, 16.0, length * 2.0 - 1.0)
		var dir := (target - from).normalized()
		var a := reach / 2.0
		var h := sqrt(maxf(length * length - a * a, 0.0))
		var perp := dir.orthogonal()
		if forward and perp.x < 0.0:
			perp = -perp
		if not forward and perp.y < 0.0:
			perp = -perp
		return PackedVector2Array([from, from + dir * a + perp * h, from + dir * reach])

	func _leg(target: Vector2, color: Color) -> void:
		var pts := _bones(HIP, target, LEG, true)
		draw_polyline(pts, OUT, 21.0, true)
		draw_polyline(pts, color, 14.0, true)
		Cizim.daire(self, pts[2] + Vector2(5.0, 0.0), 12.0, OUT)
		Cizim.daire(self, pts[2] + Vector2(5.0, 0.0), 9.0, SHOE)

	func _arm(target: Vector2) -> void:
		var pts := _bones(SHOULDER, target, ARM, false)
		draw_polyline(pts, OUT, 18.0, true)
		draw_polyline(pts, skin, 12.0, true)
		Cizim.daire(self, pts[2], 10.0, OUT)
		Cizim.daire(self, pts[2], 7.0, skin)



func _ref_time() -> float:
	return Settings.REF_TIME["bisiklet"]


func _has_lane_backs() -> bool:
	return true


func layout(screen_local: Rect2) -> void:
	super.layout(screen_local)
	crank = Hesap.crank_center(screen_local.end.x, side_pad.y)


func _begin_race() -> void:
	course_length = Settings.BIKE_LENGTH
	_wx = course_start
	crank_angle = 0.0
	pedaled = 0.0
	_holding = false
	_activity = 0.0
	_click = PI / 2.0
	_riders.clear()
	_bikes.clear()
	_riders[player_lane] = _dress(athlete, kit)
	athlete.eager = true
	phase = Phase.RIDE
	_place_biker(player_lane, athlete, _wx, crank_angle, kit)
	_stands.watch(to_global(athlete.position))


func _dress_rival(node: Animal, pick: Dictionary) -> void:
	_riders[pick["lane"]] = _dress(node, pick["kit"])


func _dress(node: Animal, the_kit: Dictionary) -> Rider:
	var rider := Rider.new()
	rider.skin = node.data.skin_color
	rider.shorts = Settings.KIT_COLORS.get(the_kit.get("color", ""), Settings.KIT_COLORS["kirmizi"])[2]
	node.add_body_overlay(rider)
	return rider


func player_x() -> float:
	return _wx


func touch_down(point: Vector2) -> bool:
	if phase != Phase.RIDE or not racing:
		return false
	_finger_at = to_local(point)
	_holding = true
	return true


func touch_move(point: Vector2) -> void:
	if not _holding or phase != Phase.RIDE or not racing:
		return
	var p := to_local(point)
	var turn := Hesap.crank_turn(_finger_at, p, crank)
	_finger_at = p
	if turn > 0.0:
		pedal(turn)


func touch_up(_point: Vector2) -> void:
	_holding = false


func cancel() -> void:
	_holding = false


func stop() -> void:
	super.stop()
	phase = Phase.DONE
	_holding = false


func hint() -> Dictionary:
	if phase == Phase.RIDE and pedaled < TAU * 2.0 and race_state != RaceState.OVER:
		return IpucuEli.daire(to_screen(crank), Settings.CRANK_RADIUS * 0.9)
	return {}


## Pedal angle radyan çevrilir (testler de kullanır)
func pedal(angle: float) -> void:
	_wx = minf(_wx + Hesap.pedal_distance(angle, _wx), finish_x())
	crank_angle += angle
	pedaled += angle
	_activity = 1.0
	if crank_angle >= _click:
		_click = crank_angle + PI / 2.0
		sounds.play("pedal", randf_range(0.92, 1.1))


func _tick_event(delta: float) -> void:
	_activity = maxf(_activity - delta * 2.5, 0.0)
	if phase == Phase.RIDE and racing:
		var coast := Hesap.coast_speed(_wx)
		if coast > 0.0:
			_wx = minf(_wx + coast * delta, finish_x())
			crank_angle += coast * delta / Settings.WHEEL_RADIUS * 0.3
	if phase == Phase.RIDE:
		_place_biker(player_lane, athlete, _wx, crank_angle, kit)
		if _wx >= finish_x() - 0.5 and racing:
			phase = Phase.DONE
			athlete.eager = false
			sounds.play("zil")
			effects.stars(to_screen(athlete.position + Vector2(0.0, -80.0)), 160.0)
			player_finished()


# Rakip: bisikletiyle zaman eğrisinde ilerler, pedalı hızına göre döner
func _pose_rival(r: Dictionary, wx: float, _delta: float) -> void:
	var lane: int = r["lane"]
	var bx := wx - lane_offset(lane)
	_place_biker(lane, r["node"], bx, (bx - course_start) / (Settings.PEDAL_GAIN * 1.6), r["kit"])


# --- Bisiklet ve sürücü ---

## Yolun şeritteki yüzeyi (ekran y'si): şeridin ayak noktası + tepe (şeritle ölçeklenir)
func _surface_y(lane: int, wx: float) -> float:
	return lane_y(lane) + (Hesap.road_y(wx) - Settings.ROAD_Y) * lane_scale(lane)


## Bisikletin iskelet noktaları (ekran birimi, şeridin boyuyla): iki göbek, yön, sele, pedal, gidon
func _frame(lane: int, bx: float) -> Dictionary:
	var s := lane_scale(lane)
	var half := Settings.WHEEL_BASE * s / 2.0
	var r := Settings.WHEEL_RADIUS * s
	var off := lane_offset(lane)
	var rear := Vector2(screen_x(bx - half + off), _surface_y(lane, bx - half) - r)
	var front := Vector2(screen_x(bx + half + off), _surface_y(lane, bx + half) - r)
	var dir := (front - rear).normalized()
	var up := dir.orthogonal()
	var wb := Settings.WHEEL_BASE * s
	return {"rear": rear, "front": front, "dir": dir, "up": up, "r": r, "s": s,
		"seat": rear + dir * wb * 0.3 + up * r * 1.45,
		"crank": rear + dir * wb * 0.48 + up * r * 0.15,
		"bar": front - dir * wb * 0.06 + up * r * 1.75}


# Sürücüyü eğere oturtur (gövde öne eğik), bacak / kol hedeflerini verir, bisikletin çizim bilgisini saklar
func _place_biker(lane: int, node: Node2D, bx: float, crank_a: float, the_kit: Dictionary) -> void:
	var f := _frame(lane, bx)
	var s: float = f["s"]
	var up: Vector2 = f["up"]
	var dir: Vector2 = f["dir"]
	node.position = (f["seat"] as Vector2) - up * 2.0 * s
	node.scale = Vector2.ONE * s
	node.rotation = dir.angle() * 0.8 + 0.26
	node.z_index = lane_z(lane)
	(node as Animal).run_amount = 0.0
	var crank_p: Vector2 = f["crank"]
	var arm := 17.0 * s
	var rider: Rider = _riders.get(lane)
	if rider:
		rider.pedals = [to_global(crank_p + Vector2.from_angle(crank_a) * arm), to_global(crank_p - Vector2.from_angle(crank_a) * arm)]
		rider.grip = to_global((f["bar"] as Vector2) + up * 8.0 * s + dir * 8.0 * s)
		rider.queue_redraw()
	var color: Color = Settings.KIT_COLORS.get(the_kit.get("color", ""), Settings.KIT_COLORS["kirmizi"])[1]
	_bikes[lane] = {"x": bx, "crank": crank_a, "color": color}


func _draw_lane_back(layer: Node2D, lane: int) -> void:
	if not _bikes.has(lane):
		return
	var b: Dictionary = _bikes[lane]
	var f := _frame(lane, b["x"])
	var s: float = f["s"]
	var r: float = f["r"]
	var spin: float = float(b["x"]) / (Settings.WHEEL_RADIUS * s)
	var color: Color = b["color"]
	var rear: Vector2 = f["rear"]
	var front: Vector2 = f["front"]
	var seat: Vector2 = f["seat"]
	var cr: Vector2 = f["crank"]
	var bar: Vector2 = f["bar"]
	var up: Vector2 = f["up"]
	var dir: Vector2 = f["dir"]
	# Gölge
	layer.draw_set_transform((rear + front) / 2.0 + Vector2(0.0, r), 0.0, Vector2(1.0, 0.22))
	Cizim.daire(layer, Vector2.ZERO, r * 1.8, Color(OUT, 0.22))
	layer.draw_set_transform(Vector2.ZERO)
	# Tekerler
	for hub: Vector2 in [rear, front]:
		Cizim.daire(layer, hub, r, TIRE)
		Cizim.daire(layer, hub, r - 6.0 * s, Color("e8e4f4"))
		for k in 4:
			var a := spin + PI * k / 4.0
			layer.draw_line(hub - Vector2.from_angle(a) * (r - 7.0 * s), hub + Vector2.from_angle(a) * (r - 7.0 * s), Color(OUT, 0.5), 2.2 * s)
		Cizim.daire(layer, hub, 5.0 * s, OUT)
	# İskelet: arka göbek - sele - pedal - ön göbek - gidon
	var segs := [[rear, seat], [seat, cr], [rear, cr], [cr, bar], [seat, bar.lerp(seat, 0.2)], [bar, front]]
	for seg in segs:
		layer.draw_line(seg[0], seg[1], OUT, 10.0 * s)
	for seg in segs:
		layer.draw_line(seg[0], seg[1], color, 5.5 * s)
	# Sele ve gidon
	layer.draw_line(seat - dir * 8.0 * s + up * 3.0 * s, seat + dir * 9.0 * s + up * 3.0 * s, OUT, 7.0 * s)
	layer.draw_line(bar, bar + up * 9.0 * s + dir * 12.0 * s, OUT, 8.0 * s)
	layer.draw_line(bar, bar + up * 9.0 * s + dir * 12.0 * s, SHOE, 4.0 * s)
	# Pedal kolları ve pedallar
	for side in [0.0, PI]:
		var pedal_at := cr + Vector2.from_angle(float(b["crank"]) + side) * 17.0 * s
		layer.draw_line(cr, pedal_at, OUT, 5.0 * s)
		layer.draw_rect(Rect2(pedal_at - Vector2(8, 3) * s, Vector2(16, 6) * s), SHOE)
	Cizim.daire(layer, cr, 8.0 * s, OUT)
	Cizim.daire(layer, cr, 5.0 * s, GOLD)


# --- Yol çizimi ---

func _edge_scale(j: int) -> float:
	return EDGE_SCALE[clampi(j, 0, Settings.LANES)]


# Şerit kenarının (j) tepeli yüzeyi: sol uçtan sağ uca örnekler
func _edge_curve(j: int, step: float = 16.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var x := screen.position.x - 10.0
	var right := screen.end.x + 10.0
	var base := Hesap.lane_edge(j)
	while x <= right + step:
		pts.append(Vector2(x, base + (Hesap.road_y(x + cam_x) - Settings.ROAD_Y) * _edge_scale(j)))
		x += step
	return pts


func _draw_ground() -> void:
	var left := screen.position.x - 10.0
	var right := screen.end.x + 10.0
	var stand_bottom := Settings.STAND_TOP + Settings.STAND_ROWS * Settings.STAND_ROW_HEIGHT
	_ground.draw_rect(Rect2(left, stand_bottom, right - left, screen.end.y - stand_bottom + 10.0), GRASS)
	var curves: Array[PackedVector2Array] = []
	for j in Settings.LANES + 1:
		curves.append(_edge_curve(j))
	# Öndeki çimen: son şeridin altı, ekranın sonuna kadar
	var verge := curves[Settings.LANES].duplicate()
	verge.append(Vector2(verge[verge.size() - 1].x, screen.end.y + 10.0))
	verge.append(Vector2(verge[0].x, screen.end.y + 10.0))
	_ground.draw_colored_polygon(verge, GRASS_DARK)
	# Şeritler: sırayla iki ton asfalt, tepeleri izler
	for i in Settings.LANES:
		var band := curves[i].duplicate()
		var lower := curves[i + 1].duplicate()
		lower.reverse()
		band.append_array(lower)
		_ground.draw_colored_polygon(band, ROAD if i % 2 == 0 else ROAD_LIGHT)
	for j in Settings.LANES + 1:
		_ground.draw_polyline(curves[j], OUT if j == 0 or j == Settings.LANES else ROAD_LINE, 4.0 * _edge_scale(j) + 1.0, true)
	# Kesik orta çizgiler (dünyaya sabit; şerit boyuyla büyür)
	for i in Settings.LANES:
		var s := lane_scale(i)
		var step := 110.0 * s
		var k := floori((cam_x + left) / step)
		while k * step - cam_x < right:
			var wx := k * step
			var x0 := wx - cam_x
			var y0 := _surface_y(i, wx) + 12.0 * s
			var y1 := _surface_y(i, wx + 40.0 * s) + 12.0 * s
			_ground.draw_line(Vector2(x0, y0), Vector2(x0 + 40.0 * s, y1), Color(ROAD_LINE, 0.45), 3.0 * s)
			k += 1
	# Başlangıç çizgisi ve dama desenli bitiş, bitişte bayraklar
	_draw_slanted_line(_ground, course_start - 60.0, Color.WHITE, 6.0)
	_draw_cross_line(_ground, finish_x() - 12.0)
	var ref_y := Hesap.lane_edge(Settings.LANES / 2)
	var fx := screen_x(finish_x())
	for j in [0, Settings.LANES]:
		var y: float = Hesap.lane_edge(j)
		draw_flag(_ground, Vector2(fx + (ref_y - y) * Settings.FINISH_SLANT + 30.0, y), GOLD, true)


func _draw_event_hud() -> void:
	# Büyük pedal düğmesi: dişli halka, dönen kol, çevresinde yön oku; çevrilirken parlar
	var c := crank
	var r := Settings.CRANK_RADIUS
	if _activity > 0.0 or phase == Phase.RIDE:
		Cizim.daire(_hud, c, r + 14.0, Color(GOLD, 0.25 + 0.4 * _activity))
	Cizim.daire(_hud, c + Vector2(0, 6), r, Color(OUT, 0.25))
	Cizim.daire(_hud, c, r, Color(1, 1, 1, 0.92))
	for k in 16:
		var a := crank_angle * 0.5 + TAU * k / 16.0
		Cizim.daire(_hud, c + Vector2.from_angle(a) * r * 0.8, 6.0, Color("c6bfe0"))
	_hud.draw_arc(c, r, 0.0, TAU, 48, OUT, 4.0)
	var arm := c + Vector2.from_angle(crank_angle) * r * 0.62
	_hud.draw_line(c, arm, OUT, 14.0)
	_hud.draw_line(c, arm, Color("ff8a3d"), 9.0)
	Cizim.daire(_hud, arm, 15.0, OUT)
	Cizim.daire(_hud, arm, 11.0, GOLD)
	Cizim.daire(_hud, c, 11.0, OUT)
	# Yön oku: düğmenin çevresinde kesik yay ve ok ucu
	var ring := r + 26.0
	var start := -PI * 0.75 + fmod(_time * 0.6, TAU) * (0.0 if _activity > 0.0 else 1.0)
	for k in 6:
		var a0 := start + k * PI / 4.0
		_hud.draw_arc(c, ring, a0, a0 + PI / 7.0, 8, Color(OUT, 0.55), 6.0)
	var tip_a := start + 6.0 * PI / 4.0
	var tip := c + Vector2.from_angle(tip_a) * ring
	var t := Vector2.from_angle(tip_a + PI / 2.0)
	_hud.draw_colored_polygon(PackedVector2Array([tip + t * 16.0, tip + t.orthogonal() * 10.0, tip - t.orthogonal() * 10.0]), Color(OUT, 0.55))
