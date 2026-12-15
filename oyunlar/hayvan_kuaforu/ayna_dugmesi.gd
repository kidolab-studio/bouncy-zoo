extends Node2D
# El aynası düğmesi (koltuğun sağ altında; Tamirhane korna.gd'nin uyarlaması): süsleme adımında görünür. En az bir
# aksesuar konunca parlar ve nabız gibi atar (active); çocuk dokununca müşteri aynaya bakar (shine: ayna parlar).
# Yazısız: yuvarlak düğmenin içinde pembe saplı el aynası, kodla çizilir. Düğümün konumu düğmenin ortası.

const OUT := Color("3b2f6b")
const GOLD := Color("ffd23f")
const GOLD_DARK := Color("e8a21e")
const FRAME := Color("ff7ab0")
const GLASS := Color("bfe4ff")

var radius: float = 62.0
var active: bool = false
var shown: bool = false
var _time: float = 0.0
var _shine: float = 0.0
var _tween: Tween


func _ready() -> void:
	scale = Vector2.ZERO
	visible = false


func show_button() -> void:
	shown = true
	active = false
	visible = true
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func hide_button() -> void:
	if not shown:
		return
	shown = false
	active = false
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ZERO, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_tween.tween_callback(hide)


func contains(point: Vector2) -> bool:
	return shown and point.distance_to(global_position) <= radius * 1.3 * global_scale.x


## Dikkat çek / aynaya bakıldı: ayna parlar
func shine() -> void:
	_shine = 1.0


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_shine = move_toward(_shine, 0.0, delta * 1.2)
	queue_redraw()


func _draw() -> void:
	var r := radius
	var beat := 1.0 + (0.06 * sin(_time * 5.0) if active else 0.0)
	if active:
		Cizim.daire(self, Vector2.ZERO, r * 1.25 + 4.0 * sin(_time * 5.0), Color(GOLD, 0.35))
	Cizim.daire(self, Vector2(0, 5), r + 4.0, Color(OUT, 0.18))
	Cizim.daire(self, Vector2.ZERO, r + 5.0, GOLD_DARK if active else OUT)
	Cizim.daire(self, Vector2.ZERO, r, Color.WHITE if active else Color(1, 1, 1, 0.75))
	var s := r * 0.62 * beat * (1.0 + 0.1 * sin(_shine * PI))
	var alpha := 1.0 if active else 0.5
	draw_set_transform(Vector2.ZERO, -0.5, Vector2.ONE)
	# Sap
	var handle := Rect2(-s * 0.16, s * 0.35, s * 0.32, s * 0.85)
	draw_rect(handle.grow(4.0), Color(OUT, alpha))
	draw_rect(handle, Color(FRAME, alpha))
	Cizim.daire(self, Vector2(0, s * 1.2), s * 0.16 + 4.0, Color(OUT, alpha))
	Cizim.daire(self, Vector2(0, s * 1.2), s * 0.16, Color(FRAME, alpha))
	# Çerçeve ve cam
	draw_set_transform(Vector2(0, -s * 0.2), -0.5, Vector2(1.0, 1.1))
	Cizim.daire(self, Vector2.ZERO, s * 0.62 + 4.0, Color(OUT, alpha))
	Cizim.daire(self, Vector2.ZERO, s * 0.62, Color(FRAME, alpha))
	Cizim.daire(self, Vector2.ZERO, s * 0.46 + 3.0, Color(OUT, alpha))
	Cizim.daire(self, Vector2.ZERO, s * 0.46, Color(GLASS.lerp(Color.WHITE, 0.6 * _shine), alpha))
	draw_line(Vector2(-s * 0.22, -s * 0.05), Vector2(-s * 0.02, -s * 0.28), Color(1, 1, 1, 0.9 * alpha), 6.0, true)
	draw_line(Vector2(-s * 0.08, s * 0.12), Vector2(s * 0.14, -s * 0.12), Color(1, 1, 1, 0.6 * alpha), 4.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Işıltılar (aynaya bakınca büyür)
	var glint := (0.4 + 0.6 * _shine) * alpha
	for p in [Vector2(r * 0.55, -r * 0.5), Vector2(-r * 0.55, -r * 0.35)]:
		var k := r * 0.12 * (0.7 + 0.5 * _shine)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -k * 1.6), p + Vector2(k * 0.4, 0), p + Vector2(0, k * 1.6), p + Vector2(-k * 0.4, 0)]), Color(GOLD, glint))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-k * 1.6, 0), p + Vector2(0, k * 0.4), p + Vector2(k * 1.6, 0), p + Vector2(0, -k * 0.4)]), Color(GOLD, glint))
