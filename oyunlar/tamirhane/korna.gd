extends Node2D
# Korna düğmesi (aracın sağ altında; Hayvan Pastanesi zil.gd'nin uyarlaması): süsleme adımında görünür. En az bir
# çıkartma yapışınca parlar ve nabız gibi atar (active); çocuk dokununca korna çalar (honk), araç test sürüşüne çıkar.
# Yazısız: yuvarlak düğmenin içinde sarı borazan korna ve ses dalgaları, kodla çizilir. Düğümün konumu düğmenin ortası.

const OUT := Color("3b2f6b")
const GOLD := Color("ffd23f")
const GOLD_DARK := Color("e8a21e")
const BULB := Color("ff5a6e")

var radius: float = 62.0
var active: bool = false
var shown: bool = false
var _time: float = 0.0
var _honk: float = 0.0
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


func honk() -> void:
	_honk = 1.0


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_honk = move_toward(_honk, 0.0, delta * 1.6)
	queue_redraw()


func _draw() -> void:
	var r := radius
	var beat := 1.0 + (0.06 * sin(_time * 5.0) if active else 0.0)
	if active:
		Cizim.daire(self, Vector2.ZERO, r * 1.25 + 4.0 * sin(_time * 5.0), Color(GOLD, 0.35))
	Cizim.daire(self, Vector2(0, 5), r + 4.0, Color(OUT, 0.18))
	Cizim.daire(self, Vector2.ZERO, r + 5.0, GOLD_DARK if active else OUT)
	Cizim.daire(self, Vector2.ZERO, r, Color.WHITE if active else Color(1, 1, 1, 0.75))
	var s := r * 0.6 * beat * (1.0 - 0.12 * sin(_honk * PI))
	var alpha := 1.0 if active else 0.5
	# Borazan korna: solda kırmızı lastik top, ortada boru, sağda açılan altın ağız
	var bell := PackedVector2Array([Vector2(-s * 0.25, -s * 0.16), Vector2(s * 0.55, -s * 0.62), Vector2(s * 0.62, -s * 0.5),
		Vector2(s * 0.62, s * 0.5), Vector2(s * 0.55, s * 0.62), Vector2(-s * 0.25, s * 0.16)])
	draw_colored_polygon(bell, Color(GOLD, alpha))
	var outline := bell.duplicate()
	outline.append(bell[0])
	draw_polyline(outline, Color(OUT, alpha), 4.0, true)
	draw_line(Vector2(-s * 0.15, -s * 0.05), Vector2(s * 0.45, -s * 0.35), Color(1, 1, 1, 0.7 * alpha), 4.0, true)
	Cizim.daire(self, Vector2(-s * 0.62, 0.0), s * 0.36 + 4.0, Color(OUT, alpha))
	Cizim.daire(self, Vector2(-s * 0.62, 0.0), s * 0.36, Color(BULB, alpha))
	Cizim.daire(self, Vector2(-s * 0.72, -s * 0.12), s * 0.1, Color(1, 1, 1, 0.8 * alpha))
	# Ses dalgaları (çalınca büyür)
	var waves := 0.35 + 0.65 * _honk
	for k in 2:
		var wr := s * (0.9 + 0.35 * k) * (1.0 + 0.3 * _honk)
		draw_arc(Vector2(s * 0.3, 0.0), wr, -0.55, 0.55, 10, Color(OUT, alpha * waves * (1.0 - 0.3 * k)), 4.0, true)
