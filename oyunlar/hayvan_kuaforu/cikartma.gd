extends Node2D
# Bir albüm çıkartması (SalonSticker; Tamirhane cikartma.gd uyarlaması): yuvarlak rozetin içinde hayvanın mutlu portresi
# (portre.gd), saçı sayfanın renginde. Kazanılmamış çıkartma soluk gölge olarak görünür (CanvasGroup: üst üste binen
# tutamlar koyulaşmaz, tek parça gölge). Albümde ve aynadan sonra
# albüme uçan çıkartmada kullanılır. Düğümün merkezi rozetin ortası. Dokununca sallanır, portre zıplar.

const Portrait := preload("res://oyunlar/hayvan_kuaforu/portre.gd")
const Settings := preload("res://oyunlar/hayvan_kuaforu/ayarlar.gd")
const OUT := Color("3b2f6b")
const SHADOW := Color(0.32, 0.27, 0.5, 0.28)

var animal: String = ""
var hair_color: String = ""
var diameter: float = 150.0
var filled: bool = false

var _portrait: Portrait
var _group: CanvasGroup
var _wiggle: float = 0.0


func setup(animal_id: String, color: String, size: float, is_filled: bool) -> void:
	animal = animal_id
	hair_color = color
	diameter = size
	filled = is_filled
	_group = CanvasGroup.new()
	add_child(_group)
	_portrait = Portrait.new()
	_group.add_child(_portrait)
	_portrait.setup({"animal": animal, "color": hair_color})
	_portrait.set_radius(diameter * 0.4)
	_portrait.position = Vector2(0.0, diameter * 0.06)
	if not filled:
		_group.self_modulate = SHADOW
	queue_redraw()


func contains(point: Vector2) -> bool:
	return to_local(point).length() <= diameter * 0.55


## Dokununca kısa sallanır, portre zıplar
func wiggle() -> void:
	_wiggle = 1.0


func _process(delta: float) -> void:
	_wiggle = move_toward(_wiggle, 0.0, delta * 2.0)
	rotation = sin(_wiggle * 18.0) * 0.12 * _wiggle
	if filled and is_instance_valid(_portrait):
		_portrait.position.y = diameter * (0.06 - 0.08 * absf(sin(_wiggle * PI * 2.0)) * _wiggle)


func _draw() -> void:
	var r := diameter / 2.0
	if not filled:
		Cizim.daire(self, Vector2.ZERO, r, Color(1, 1, 1, 0.45))
		draw_arc(Vector2.ZERO, r - 3.0, 0.0, TAU, 48, Color(OUT, 0.25), 4.0, true)
		return
	# Rozetin içi saçın renginin açık tonu
	var colors: Array = Settings.HAIR_COLORS.get(hair_color, Settings.HAIR_COLORS["kahve"])
	Cizim.daire(self, Vector2(0, 5), r + 2.0, Color(OUT, 0.18))
	Cizim.daire(self, Vector2.ZERO, r + 3.0, OUT)
	Cizim.daire(self, Vector2.ZERO, r, Color.WHITE)
	Cizim.daire(self, Vector2.ZERO, r * 0.86, Color(colors[0]).lerp(Color.WHITE, 0.55))
	draw_arc(Vector2.ZERO, r * 0.7, PI * 1.1, PI * 1.45, 12, Color(1, 1, 1, 0.7), r * 0.07, true)
