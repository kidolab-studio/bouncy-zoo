extends Node2D
# Uzayan merdiven (Ladder): aracın döner tabanından çıkan, iç içe geçmiş bölümlü merdiven. Düğümün yeri taban (aracın
# alt düğümü, dönmez); açı ve boy çizimde kullanılır. Çocuk ucu tutup sürükler: aim() parmağa doğru döndürür ve uzatır
# (açı ve boy ayarlar.gd sınırlarında), merdiven parmağı yumuşakça izler. Her bölüm sınırında "klak" (clicked). Ucunda
# hep dik duran sepet: içinde itfaiyeci (rider) ve kurtarılan hayvan (cargo) taşınır (Inside düğümü). Tutulacak zaman
# ucunda parlayan halka (handle_on).

signal clicked

const Settings := preload("res://oyunlar/hayvan_itfaiyesi/ayarlar.gd")

const OUT := Color("3b2f6b")
const RAIL := [Color("e8e4f2"), Color("d4cfe4"), Color("c2bcd8"), Color("b0a9cc")]
const RUNG := Color("9f98bc")
const BASKET := Color("f0483c")
const BASKET_DARK := Color("b8262a")
const GLOW := Color("fff6b0")
const REST_ANGLE := -4.0

var unit: float = 500.0                 # aracın boyu (her şey buna göre)
var angle: float = REST_ANGLE           # derece
var extent: float = 280.0               # boy (piksel)
var handle_on: bool = false
var wall_x: float = INF                 # ucun geçemeyeceği duvar (ekranda x; ev ve çatı)
var inside: Node2D                      # sepetin içi: itfaiyeci ve kurtarılan hayvan buraya eklenir

var _target_angle: float = REST_ANGLE
var _target_extent: float = 280.0
var _notch: int = 0
var _time: float = 0.0
var _basket: Node2D
var _front: Node2D


func setup(truck_length: float) -> void:
	unit = truck_length
	if _basket == null:
		_basket = Node2D.new()
		add_child(_basket)
		inside = Node2D.new()
		_basket.add_child(inside)
		_front = Node2D.new()
		_front.draw.connect(_draw_front)
		_basket.add_child(_front)
	rest(true)


func min_extent() -> float:
	return unit * Settings.LADDER_MIN


func max_extent() -> float:
	return unit * Settings.LADDER_MAX


## Dinlenme: kısa, araç üstünde yatık (instant: hemen)
func rest(instant: bool = false) -> void:
	_target_angle = REST_ANGLE
	_target_extent = min_extent()
	if instant:
		angle = _target_angle
		extent = _target_extent
		_notch = _notch_of(extent)
		_update_basket()


## Dinlenme yerindeyken ucun ekrandaki yeri (merdiveni indirme hedefi)
func rest_tip_global() -> Vector2:
	return to_global(Vector2.from_angle(deg_to_rad(REST_ANGLE)) * min_extent())


func tip_global() -> Vector2:
	return to_global(_tip())


## Ucun hedefi: ekrandaki bir nokta (merdiven oraya döner ve uzar, sınırlarda durur)
func aim(point: Vector2) -> void:
	var local := to_local(point)
	_target_angle = clampf(rad_to_deg(local.angle()), Settings.LADDER_ANGLE.x, Settings.LADDER_ANGLE.y)
	_target_extent = clampf(local.length(), min_extent(), max_extent())
	# Duvara çarpmaz: uç duvarın önünde durur (boy kısalır)
	var dir := Vector2.from_angle(deg_to_rad(_target_angle))
	var room := (wall_x - global_position.x) / global_scale.x
	if dir.x > 0.01 and _target_extent * dir.x > room:
		_target_extent = clampf(room / dir.x, min_extent(), max_extent())


func is_resting() -> bool:
	return absf(angle - REST_ANGLE) < 1.5 and extent - min_extent() < 4.0


func _tip() -> Vector2:
	return Vector2.from_angle(deg_to_rad(angle)) * extent


func _notch_of(value: float) -> int:
	var t := (value - min_extent()) / (max_extent() - min_extent())
	return int(floor(t * (Settings.LADDER_SECTIONS - 1) * 2.0 + 0.5))


func _process(delta: float) -> void:
	_time += delta
	var k := 1.0 - exp(-14.0 * delta)
	angle = lerpf(angle, _target_angle, k)
	extent = lerpf(extent, _target_extent, k)
	var notch := _notch_of(extent)
	if notch != _notch:
		_notch = notch
		clicked.emit()
	_update_basket()
	queue_redraw()
	_front.queue_redraw()


func _update_basket() -> void:
	if _basket:
		_basket.position = _tip()


func _draw() -> void:
	var dir := Vector2.from_angle(deg_to_rad(angle))
	var normal := Vector2(-dir.y, dir.x)
	var n := Settings.LADDER_SECTIONS
	var piece := min_extent() * 0.96
	var w := maxf(2.5, unit * 0.007)
	for k in n:
		var start := (extent - piece) * k / float(n - 1)
		var half := unit * (0.035 - 0.004 * k)
		var a := dir * start
		var b := dir * (start + piece)
		# Raylar arası basamaklar
		var rungs := int(piece / (unit * 0.05))
		for r in range(1, rungs):
			var p := a.lerp(b, r / float(rungs))
			draw_line(p + normal * half, p - normal * half, RUNG, w * 1.2, true)
		for side in [1.0, -1.0]:
			var off: Vector2 = normal * half * side
			draw_line(a + off, b + off, OUT, w * 3.2, true)
			draw_line(a + off, b + off, RAIL[k], w * 1.8, true)
	# Döner tabanın göbeği
	Cizim.daire(self, Vector2.ZERO, unit * 0.04, OUT)
	Cizim.daire(self, Vector2.ZERO, unit * 0.032, RAIL[0])
	Cizim.daire(self, Vector2.ZERO, unit * 0.012, RUNG)


# Sepetin önü (içindekilerin önünde çizilir) ve tutma halkası
func _draw_front() -> void:
	var u := unit
	var w := maxf(2.5, u * 0.007)
	var rect := Rect2(-u * 0.085, -u * 0.005, u * 0.17, u * 0.075)
	var style := StyleBoxFlat.new()
	style.bg_color = BASKET
	style.set_corner_radius_all(int(u * 0.016))
	style.border_color = OUT
	style.set_border_width_all(int(w))
	style.anti_aliasing = true
	_front.draw_style_box(style, rect)
	_front.draw_line(Vector2(rect.position.x + w, rect.position.y + u * 0.03), Vector2(rect.end.x - w, rect.position.y + u * 0.03), BASKET_DARK, w * 1.2)
	Cizim.daire(_front, Vector2.ZERO, u * 0.018, OUT)
	Cizim.daire(_front, Vector2.ZERO, u * 0.012, RAIL[3])
	if handle_on:
		var pulse := 0.5 + 0.5 * sin(_time * 5.0)
		_front.draw_arc(Vector2(0.0, u * 0.03), u * (0.13 + 0.015 * pulse), 0.0, TAU, 48, Color(GLOW, 0.55 + 0.35 * pulse), w * 2.2, true)
