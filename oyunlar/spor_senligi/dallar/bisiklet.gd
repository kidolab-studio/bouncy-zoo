extends "res://oyunlar/spor_senligi/dallar/dal.gd"
# Bisiklet (CIRCLE): tepeli yol; sporcu kodla çizilen bisiklette (iskelet forma renginde, tekerler döner).
# Sağ alttaki büyük pedal düğmesinin çevresinde parmakla daire çizmek pedalı çevirir: çevirdikçe bisiklet ilerler
# (yönü önemsiz). Yokuşta pedal daha az ilerletir, inişte bisiklet kendiliğinden kayar; geri kayma yok. Bitiş çizgisine
# varınca zil çalar, dal biter. Rekor yok. Yol ve pedal hesabı hesap.gd'de (road_y, pedal_distance, coast_speed,
# crank_turn).

enum Phase { RIDE, DONE }

const ROAD := Color("6f6a86")
const ROAD_LINE := Color(1, 1, 1, 0.9)
const TIRE := Color("2d2447")

var phase: Phase = Phase.DONE
var bike_x: float = 0.0                # iki tekerin ortası
var crank_angle: float = 0.0           # pedalın toplam dönüşü (radyan)
var crank := Settings.CRANK            # pedal düğmesinin yeri (sağ kenar payına göre, layout)
var pedaled: float = 0.0               # parmakla çevrilen toplam

var _finger_at := Vector2.ZERO
var _holding: bool = false
var _activity: float = 0.0             # pedal çevrilirken 1'e çıkar, yavaşça söner
var _click: float = 0.0                # bir sonraki pedal tıkı (çeyrek tur)


func layout(screen_local: Rect2) -> void:
	super.layout(screen_local)
	crank = Hesap.crank_center(screen_local.end.x, side_pad.y)


func _begin() -> void:
	bike_x = Settings.ROAD_START
	crank_angle = 0.0
	pedaled = 0.0
	_holding = false
	_activity = 0.0
	_click = PI / 2.0
	athlete.scale = Vector2.ONE * Settings.RIDER_SCALE
	athlete.eager = true
	_place_rider()
	phase = Phase.RIDE


func touch_down(point: Vector2) -> bool:
	if phase != Phase.RIDE:
		return false
	_finger_at = to_local(point)
	_holding = true
	return true


func touch_move(point: Vector2) -> void:
	if not _holding or phase != Phase.RIDE:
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
	if phase == Phase.RIDE and pedaled < TAU * 2.0:
		return IpucuEli.daire(to_screen(crank), Settings.CRANK_RADIUS * 0.9)
	return {}


## Pedal angle radyan çevrilir (testler de kullanır)
func pedal(angle: float) -> void:
	bike_x = minf(bike_x + Hesap.pedal_distance(angle, bike_x), Settings.ROAD_END)
	crank_angle += angle
	pedaled += angle
	_activity = 1.0
	if crank_angle >= _click:
		_click = crank_angle + PI / 2.0
		sounds.play("pedal", randf_range(0.92, 1.1))


func _tick(delta: float) -> void:
	_activity = maxf(_activity - delta * 2.5, 0.0)
	if phase != Phase.RIDE:
		return
	var coast := Hesap.coast_speed(bike_x)
	if coast > 0.0:
		bike_x = minf(bike_x + coast * delta, Settings.ROAD_END)
		crank_angle += coast * delta / Settings.WHEEL_RADIUS * 0.3
	athlete.run_amount = 0.25 * _activity
	_place_rider()
	if bike_x >= Settings.ROAD_END - 0.5:
		phase = Phase.DONE
		athlete.run_amount = 0.0
		athlete.eager = false
		sounds.play("zil")
		_finish(1.0, true)


# Tekerlerin göbekleri yolun üstünde; sporcu selede, bisikletin eğimiyle
func _hubs() -> Array[Vector2]:
	var half := Settings.WHEEL_BASE / 2.0
	var r := Settings.WHEEL_RADIUS
	var rear := Vector2(bike_x - half, Hesap.road_y(bike_x - half) - r)
	var front := Vector2(bike_x + half, Hesap.road_y(bike_x + half) - r)
	return [rear, front]


func _frame_points() -> Dictionary:
	var hubs := _hubs()
	var rear: Vector2 = hubs[0]
	var front: Vector2 = hubs[1]
	var dir := (front - rear).normalized()
	var up := dir.orthogonal()
	var r := Settings.WHEEL_RADIUS
	var wb := Settings.WHEEL_BASE
	return {"rear": rear, "front": front, "dir": dir, "up": up,
		"seat": rear + dir * wb * 0.3 + up * r * 1.45,
		"crank": rear + dir * wb * 0.48 + up * r * 0.15,
		"bar": front - dir * wb * 0.06 + up * r * 1.75}


func _place_rider() -> void:
	var f := _frame_points()
	athlete.position = (f["seat"] as Vector2) - (f["up"] as Vector2) * 12.0
	athlete.rotation = (f["dir"] as Vector2).angle() * 0.7


# --- Çizim ---

func _draw_ground() -> void:
	var left := screen.position.x - 10.0
	var right := screen.end.x + 10.0
	var stand_bottom := Settings.STAND_TOP + Settings.STAND_ROWS * Settings.STAND_ROW_HEIGHT
	_ground.draw_rect(Rect2(left, stand_bottom, right - left, screen.end.y - stand_bottom + 10.0), GRASS)
	# Tepeler: yolun altı çimen, yol tümseği izler
	var surface := PackedVector2Array()
	var x := left
	while x <= right:
		surface.append(Vector2(x, Hesap.road_y(x)))
		x += 8.0
	var hill := surface.duplicate()
	hill.append(Vector2(right, screen.end.y + 10.0))
	hill.append(Vector2(left, screen.end.y + 10.0))
	_ground.draw_colored_polygon(hill, GRASS_DARK)
	var road := PackedVector2Array()
	for p in surface:
		road.append(p + Vector2(0, 14.0))
	_ground.draw_polyline(road, OUT, 34.0, true)
	_ground.draw_polyline(road, ROAD, 28.0, true)
	# Kesik orta çizgi
	for i in range(0, road.size() - 1, 4):
		_ground.draw_line(road[i], road[mini(i + 2, road.size() - 1)], ROAD_LINE, 4.0)
	# Başlangıç çizgisi ve dama desenli bitiş, bitişte bayrak
	var start_y := Hesap.road_y(Settings.ROAD_START - 60.0)
	_ground.draw_line(Vector2(Settings.ROAD_START - 60.0, start_y + 2.0), Vector2(Settings.ROAD_START - 60.0, start_y + 26.0), Color.WHITE, 6.0)
	var fx := Settings.ROAD_END + Settings.WHEEL_BASE / 2.0
	var fy := Hesap.road_y(fx)
	for k in 4:
		for j in 2:
			var c := Color.WHITE if (k + j) % 2 == 0 else OUT
			_ground.draw_rect(Rect2(fx - 7.0 + j * 7.0, fy + 1.0 + k * 7.0, 7.0, 7.0), c)
	draw_flag(_ground, Vector2(fx + 30.0, fy + 4.0), GOLD, true)
	_draw_bike()


func _draw_bike() -> void:
	var f := _frame_points()
	var r := Settings.WHEEL_RADIUS
	var color: Color = Settings.KIT_COLORS.get(kit.get("color", ""), Settings.KIT_COLORS["kirmizi"])[1]
	var spin := bike_x / r
	for hub: Vector2 in [f["rear"], f["front"]]:
		_ground.draw_circle(hub, r, TIRE)
		_ground.draw_circle(hub, r - 7.0, Color("e8e4f4"))
		for k in 4:
			var a := spin + PI * k / 4.0
			_ground.draw_line(hub - Vector2.from_angle(a) * (r - 8.0), hub + Vector2.from_angle(a) * (r - 8.0), Color(OUT, 0.5), 2.5)
		_ground.draw_circle(hub, 6.0, OUT)
	# İskelet: arka göbek - sele - pedal - ön göbek - gidon
	var rear: Vector2 = f["rear"]
	var front: Vector2 = f["front"]
	var seat: Vector2 = f["seat"]
	var crank: Vector2 = f["crank"]
	var bar: Vector2 = f["bar"]
	for seg in [[rear, seat], [seat, crank], [rear, crank], [crank, bar], [seat, bar.lerp(seat, 0.2)], [bar, front]]:
		_ground.draw_line(seg[0], seg[1], OUT, 11.0)
	for seg in [[rear, seat], [seat, crank], [rear, crank], [crank, bar], [seat, bar.lerp(seat, 0.2)], [bar, front]]:
		_ground.draw_line(seg[0], seg[1], color, 6.0)
	var up: Vector2 = f["up"]
	var dir: Vector2 = f["dir"]
	_ground.draw_line(bar, bar + up * 10.0 + dir * 16.0, OUT, 9.0)
	_ground.draw_line(bar, bar + up * 10.0 + dir * 16.0, Color("4f4a66"), 5.0)
	# Pedal kolu ve pedallar
	for side in [0.0, PI]:
		var pedal_at := crank + Vector2.from_angle(crank_angle + side) * 18.0
		_ground.draw_line(crank, pedal_at, OUT, 5.0)
		_ground.draw_rect(Rect2(pedal_at - Vector2(9, 3), Vector2(18, 6)), Color("4f4a66"))
	_ground.draw_circle(crank, 9.0, OUT)
	_ground.draw_circle(crank, 6.0, GOLD)


func _draw_hud() -> void:
	# Büyük pedal düğmesi: dişli halka, dönen kol, çevresinde yön oku; çevrilirken parlar
	var c := crank
	var r := Settings.CRANK_RADIUS
	if _activity > 0.0 or phase == Phase.RIDE:
		_hud.draw_circle(c, r + 14.0, Color(GOLD, 0.25 + 0.4 * _activity))
	_hud.draw_circle(c + Vector2(0, 6), r, Color(OUT, 0.25))
	_hud.draw_circle(c, r, Color.WHITE)
	for k in 16:
		var a := crank_angle * 0.5 + TAU * k / 16.0
		_hud.draw_circle(c + Vector2.from_angle(a) * r * 0.8, 6.0, Color("c6bfe0"))
	_hud.draw_arc(c, r, 0.0, TAU, 48, OUT, 4.0)
	var arm := c + Vector2.from_angle(crank_angle) * r * 0.62
	_hud.draw_line(c, arm, OUT, 14.0)
	_hud.draw_line(c, arm, Color("ff8a3d"), 9.0)
	_hud.draw_circle(arm, 15.0, OUT)
	_hud.draw_circle(arm, 11.0, GOLD)
	_hud.draw_circle(c, 11.0, OUT)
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
