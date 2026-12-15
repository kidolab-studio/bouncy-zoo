extends Node2D
# Bir albüm çıkartması (GarageSticker; Hayvan Pastanesi cikartma.gd uyarlaması): yuvarlak rozetin içinde hayvan
# aracında, camdan bakıyor (arac.gd, sürücüsüyle). Kazanılmamış çıkartma soluk araç gölgesi olarak görünür (sürücü
# yok). Albümde ve tamir edilen araçtan albüme uçan çıkartmada kullanılır. Düğümün merkezi rozetin ortası.

const Vehicle := preload("res://oyunlar/tamirhane/arac.gd")
const Settings := preload("res://oyunlar/tamirhane/ayarlar.gd")
const OUT := Color("3b2f6b")
const SHADOW := Color(0.32, 0.27, 0.5, 0.28)
## Rozetin iç rengi araca göre (VEHICLE_ORDER sırasıyla, pastel)
const COLORS: Array[Color] = [Color("d5e7ff"), Color("ffe1c7"), Color("fff0bd"), Color("d2f2de"), Color("ffd9e6")]

var animal: String = ""
var vehicle_type: String = ""
var diameter: float = 150.0
var filled: bool = false

var _vehicle: Vehicle
var _wiggle: float = 0.0


func setup(animal_id: String, type: String, size: float, is_filled: bool) -> void:
	animal = animal_id
	vehicle_type = type
	diameter = size
	filled = is_filled
	_vehicle = Vehicle.new()
	add_child(_vehicle)
	# Araç rozetin içine sığar (boyuna göre: tamponlarıyla boyu + ~0.25 birim, rozetin %76'sı); rengi hayvana göre sabit
	var color: String = Settings.COLOR_ORDER[maxi(Settings.ANIMALS.find(animal), 0) % Settings.COLOR_ORDER.size()]
	var unit := minf(diameter * 0.76 / (float(Settings.VEHICLES[type]["length"]) + 0.25), diameter * 0.42)
	_vehicle.setup(type, unit, {"color": color, "animal": animal if filled else ""})
	_vehicle.position = Vector2(0.0, diameter * 0.24)
	if not filled:
		_vehicle.modulate = SHADOW
	queue_redraw()


func contains(point: Vector2) -> bool:
	return to_local(point).length() <= diameter * 0.55


## Dokununca kısa sallanır, araç zıplar
func wiggle() -> void:
	_wiggle = 1.0


func _process(delta: float) -> void:
	_wiggle = move_toward(_wiggle, 0.0, delta * 2.0)
	rotation = sin(_wiggle * 18.0) * 0.12 * _wiggle
	if filled and is_instance_valid(_vehicle):
		_vehicle.bounce = -0.08 * absf(sin(_wiggle * PI * 2.0)) * _wiggle


func _draw() -> void:
	var r := diameter / 2.0
	var color: Color = COLORS[maxi(Settings.VEHICLE_ORDER.find(vehicle_type), 0) % COLORS.size()]
	if not filled:
		Cizim.daire(self, Vector2.ZERO, r, Color(1, 1, 1, 0.45))
		_ring(r - 3.0, 4.0, Color(OUT, 0.25))
		return
	Cizim.daire(self, Vector2(0, 5), r + 2.0, Color(OUT, 0.18))
	Cizim.daire(self, Vector2.ZERO, r + 3.0, OUT)
	Cizim.daire(self, Vector2.ZERO, r, Color.WHITE)
	Cizim.daire(self, Vector2.ZERO, r * 0.86, color)
	draw_arc(Vector2.ZERO, r * 0.7, PI * 1.1, PI * 1.45, 12, Color(1, 1, 1, 0.7), r * 0.07, true)


func _ring(radius: float, width: float, color: Color) -> void:
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, color, width, true)
