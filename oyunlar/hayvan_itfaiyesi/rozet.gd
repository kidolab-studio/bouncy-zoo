extends Node2D
# Kahraman rozeti (HeroBadge; Hayvan Kuaförü cikartma.gd uyarlaması): kalkan biçimli rozet, içinde çağıran hayvanın
# mutlu hali, sağ altta yuvarlağın içinde olayın simgesi; kalkanın rengi olayın rengi (ayarlar.gd INCIDENT_COLORS).
# Kazanılmamış rozet soluk gölge (CanvasGroup: parçalar tek gölge olur). Albümde ve kutlamada albüme uçan rozette
# kullanılır. Düğümün merkezi kalkanın ortası. Dokununca sallanır, hayvan zıplar. Madalya değil (Spor Şenliği'nin
# madalyalarıyla karışmasın).

const Animal := preload("res://oyunlar/hayvan_itfaiyesi/hayvan.gd")
const Settings := preload("res://oyunlar/hayvan_itfaiyesi/ayarlar.gd")
const OUT := Color("3b2f6b")
const SHADOW := Color(0.32, 0.27, 0.5, 0.28)

var animal: String = ""
var incident: String = ""
var diameter: float = 150.0
var filled: bool = false

var _group: CanvasGroup
var _animal: Animal
var _icon: Sprite2D
var _wiggle: float = 0.0


func setup(animal_id: String, incident_id: String, size: float, is_filled: bool) -> void:
	animal = animal_id
	incident = incident_id
	diameter = size
	filled = is_filled
	_group = CanvasGroup.new()
	add_child(_group)
	_animal = Animal.new()
	_animal.setup(Settings.animal(animal), diameter * 0.66)
	_animal.position = Vector2(0.0, diameter * 0.34)
	_animal.set_happy()
	_group.add_child(_animal)
	var disc := Node2D.new()
	disc.z_index = 1
	disc.draw.connect(func() -> void:
		var c := _icon_center()
		var r := diameter * 0.16
		Cizim.daire(disc, c, r, OUT if filled else Color(1, 1, 1, 0.0))
		Cizim.daire(disc, c, r - 4.0, Color.WHITE if filled else Color(1, 1, 1, 0.5)))
	add_child(disc)
	_icon = Sprite2D.new()
	_icon.texture = Settings.texture("olay_" + incident)
	_icon.scale = Vector2.ONE * diameter * 0.26 / _icon.texture.get_width()
	_icon.position = _icon_center()
	_icon.z_index = 2
	add_child(_icon)
	if not filled:
		_group.self_modulate = SHADOW
		_icon.modulate = SHADOW
	queue_redraw()


func contains(point: Vector2) -> bool:
	return to_local(point).length() <= diameter * 0.55


## Dokununca kısa sallanır, hayvan zıplar
func wiggle() -> void:
	_wiggle = 1.0
	if filled:
		_animal.hop()


func _icon_center() -> Vector2:
	return Vector2(diameter * 0.3, diameter * 0.3)


# Kalkan: üstü düz ve köşeleri yuvarlak, altı sivri
func _shield(r: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var top := -r * 1.0
	var side := r * 0.88
	for k in 7:
		var a := PI + k * (PI * 0.5) / 6.0
		points.append(Vector2(-side + r * 0.2, top + r * 0.2) + Vector2(cos(a), sin(a)) * r * 0.2)
	for k in 7:
		var a := PI * 1.5 + k * (PI * 0.5) / 6.0
		points.append(Vector2(side - r * 0.2, top + r * 0.2) + Vector2(cos(a), sin(a)) * r * 0.2)
	points.append(Vector2(side, r * 0.15))
	points.append(Vector2(0.0, r * 1.05))
	points.append(Vector2(-side, r * 0.15))
	return points


func _process(delta: float) -> void:
	_wiggle = move_toward(_wiggle, 0.0, delta * 2.0)
	rotation = sin(_wiggle * 18.0) * 0.12 * _wiggle


func _draw() -> void:
	var r := diameter / 2.0
	if not filled:
		_outline(_shield(r), Color(1, 1, 1, 0.45), Color(OUT, 0.25), 4.0)
		return
	var color: Color = Settings.INCIDENT_COLORS.get(incident, Color("ffd23f"))
	var shadow := _shield(r + 3.0)
	for i in shadow.size():
		shadow[i] += Vector2(0, 6)
	draw_colored_polygon(shadow, Color(OUT, 0.18))
	_outline(_shield(r), color, OUT, 6.0)
	_outline(_shield(r * 0.84), color.lerp(Color.WHITE, 0.6), color.darkened(0.15), 3.0)
	draw_arc(Vector2(-r * 0.35, -r * 0.55), r * 0.2, PI * 1.1, PI * 1.6, 10, Color(1, 1, 1, 0.7), r * 0.07, true)


func _outline(points: PackedVector2Array, fill: Color, line: Color, width: float) -> void:
	draw_colored_polygon(points, fill)
	var closed := points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, line, width, true)
