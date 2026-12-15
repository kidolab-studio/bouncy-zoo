extends Node2D
# Hortumlar ve su (Hose). İki hortum çizer, ikisi de aracın yanındaki ağızlardan çıkar ve ortası yere değecek kadar
# sarkar:
#   besleme hortumu: ucu (pirinç rakor, musluğun renginde bilezik) yerde durur; çocuk onu musluğa sürükler
#   (supply_end, connected); saldırı hortumu: itfaiyecinin elindeki lansa gider (nozzle, aim).
# Su: spraying iken lansın ucundan parmağa doğru yay çizen damlalar çıkar (basit balistik). Her damla her kare
# hit(nokta) ile sorulur: true dönerse (bir aleve değdi) damla kaybolur. Yere düşen damla sıçrar (splashed).

signal splashed(point: Vector2)

const OUT := Color("3b2f6b")
const HOSE := Color("efe2bd")
const HOSE_DARK := Color("cdb98a")
const BRASS := Color("f3c94e")
const NOZZLE := Color("4a4560")
const WATER := Color("6cc0ff")
const WATER_LIGHT := Color("d4eeff")
const GRAVITY := 1400.0
const FLIGHT := 0.55                    # damlanın hedefe uçuş süresi (sn; uzaklıkla biraz değişir)

var unit: float = 500.0                 # aracın boyu (kalınlıklar buna göre)
var floor_y: float = 640.0
var supply_from: Vector2                # ağızlar (ekranda)
var attack_from: Vector2
var supply_end: Vector2
var supply_on: bool = false             # besleme hortumu görünür
var connected: bool = false
var ring: Color = Color("f0483c")       # musluğun rengi
var end_active: bool = false            # sırası gelen rakor parlar
var attack_on: bool = false
var attack_line: bool = true            # false: lans sepetteki su topu, hortum çizilmez
var nozzle: Vector2
var aim: Vector2
var spraying: bool = false
var rate: float = 36.0                  # damla / sn
var hit: Callable = Callable()          # func(nokta: Vector2) -> bool

var _drops: Array = []                  # [konum, hız]
var _emit: float = 0.0
var _time: float = 0.0


func clear() -> void:
	supply_on = false
	connected = false
	attack_on = false
	attack_line = true
	spraying = false
	end_active = false
	_drops.clear()
	queue_redraw()


func end_contains(point: Vector2, reach: float) -> bool:
	return supply_on and not connected and point.distance_to(supply_end) <= reach


## Lansın ağzı (suyun çıktığı nokta)
func nozzle_tip() -> Vector2:
	return nozzle + (aim - nozzle).normalized() * unit * 0.1


func _process(delta: float) -> void:
	_time += delta
	if spraying:
		_emit += delta * rate
		while _emit >= 1.0:
			_emit -= 1.0
			_launch()
	else:
		_emit = 0.0
	var alive: Array = []
	for drop: Array in _drops:
		drop[1] += Vector2(0.0, GRAVITY * delta)
		drop[0] += drop[1] * delta
		var p: Vector2 = drop[0]
		if hit.is_valid() and hit.call(p):
			continue
		if p.y >= floor_y:
			if randf() < 0.25:
				splashed.emit(Vector2(p.x, floor_y))
			continue
		alive.append(drop)
	_drops = alive
	queue_redraw()


# Bir damla: lansın ucundan aim'e FLIGHT saniyede varacak hızla (biraz dağınık)
func _launch() -> void:
	var from := nozzle_tip()
	var target := aim + Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * unit * 0.025
	var t := clampf(from.distance_to(target) / (unit * 1.2), 0.3, 1.0) * FLIGHT
	var velocity := (target - from) / t - Vector2(0.0, 0.5 * GRAVITY * t)
	_drops.append([from, velocity])


func _draw() -> void:
	var w := unit * 0.022
	if supply_on:
		_hose(supply_from, supply_end, w)
		_coupling(supply_end, w, connected)
	if attack_on:
		if attack_line:
			_hose(attack_from, nozzle, w)
		_nozzle(w)
	for drop: Array in _drops:
		var p: Vector2 = drop[0]
		Cizim.daire(self, p, w * 0.95, Color(WATER, 0.85))
		Cizim.daire(self, p + Vector2(-w * 0.25, -w * 0.25), w * 0.35, WATER_LIGHT)


# Sarkan hortum: ortası yere değen ikinci derece eğri
func _hose(a: Vector2, b: Vector2, w: float) -> void:
	var low := maxf(floor_y - w * 0.6, maxf(a.y, b.y))
	var control := Vector2((a.x + b.x) * 0.5, 2.0 * low - 0.5 * (a.y + b.y))
	var points := PackedVector2Array()
	for k in 25:
		var t := k / 24.0
		points.append(a.lerp(control, t).lerp(control.lerp(b, t), t))
	draw_polyline(points, OUT, w * 1.5, true)
	draw_polyline(points, HOSE, w * 0.9, true)
	draw_polyline(points, HOSE_DARK, w * 0.25, true)
	Cizim.daire(self, a, w * 0.9, OUT)
	Cizim.daire(self, a, w * 0.6, BRASS)


func _coupling(at: Vector2, w: float, joined: bool) -> void:
	if end_active and not joined:
		var pulse := 0.5 + 0.5 * sin(_time * 5.0)
		Cizim.daire(self, at, w * (3.2 + 0.4 * pulse), Color(1.0, 0.96, 0.6, 0.45 + 0.3 * pulse))
	Cizim.daire(self, at, w * 1.5, OUT)
	Cizim.daire(self, at, w * 1.5 - 3.0, BRASS)
	draw_arc(at, w * 1.0, 0.0, TAU, 24, ring, w * 0.5, true)


func _nozzle(w: float) -> void:
	var dir := (aim - nozzle).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	var n := Vector2(-dir.y, dir.x)
	var tip := nozzle + dir * unit * 0.1
	var body := PackedVector2Array([nozzle + n * w * 0.9, tip + n * w * 0.5, tip - n * w * 0.5, nozzle - n * w * 0.9])
	draw_colored_polygon(body, NOZZLE)
	var closed := body.duplicate()
	closed.append(body[0])
	draw_polyline(closed, OUT, 3.0, true)
	draw_line(nozzle + dir * unit * 0.03 + n * w * 0.8, nozzle + dir * unit * 0.03 - n * w * 0.8, BRASS, w * 0.5, true)
