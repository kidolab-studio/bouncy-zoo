extends Node2D
# Bir çıkartma (Sticker; Hayvan Doktoru cikartma.gd uyarlaması): yuvarlak rozetin içinde mutlu müşteri (musteri.gd)
# ve sağ altta ürünün küçük resmi (urun.gd, ayarlar.gd icon_order). Kazanılmamış çıkartma soluk gölge olarak görünür
# (ürün yok). Albümde ve servis edilen müşteriden albüme uçan çıkartmada kullanılır. Düğümün merkezi rozetin ortası.

const Customer := preload("res://oyunlar/hayvan_pastanesi/musteri.gd")
const Pastry := preload("res://oyunlar/hayvan_pastanesi/urun.gd")
const Settings := preload("res://oyunlar/hayvan_pastanesi/ayarlar.gd")
const OUT := Color("3b2f6b")
const SHADOW := Color(0.32, 0.27, 0.5, 0.28)
## Sağ alttaki ürün resminin boyu (rozet çapına oranla)
const ICON_SIZE := 0.42
## Rozetin iç rengi ürüne göre (PRODUCT_ORDER sırasıyla, pastel)
const COLORS: Array[Color] = [Color("ffe1c7"), Color("ffd9e6"), Color("e3dbff"), Color("d2f2de"), Color("d5e7ff"),
	Color("fff0bd")]

var animal: String = ""
var product: String = ""
var diameter: float = 150.0
var filled: bool = false

var _customer: Customer
var _icon: Pastry
var _wiggle: float = 0.0


func setup(animal_id: String, product_name: String, size: float, is_filled: bool) -> void:
	animal = animal_id
	product = product_name
	diameter = size
	filled = is_filled
	_customer = Customer.new()
	add_child(_customer)
	_customer.setup(Settings.animal(animal), diameter * 0.9)
	_customer.position = Vector2(0.0, diameter * 0.38)
	if filled:
		_customer.set_happy()
		_icon = Pastry.new()
		add_child(_icon)
		_icon.setup_small(diameter * ICON_SIZE, 3.0)
		_icon.show_finished(Settings.icon_order(product))
		_icon.position = Vector2(diameter * 0.29, diameter * 0.29)
	else:
		_customer.modulate = SHADOW
		_customer.set_process(false)        # gölge kıpırdamasın
	queue_redraw()


func contains(point: Vector2) -> bool:
	return to_local(point).length() <= diameter * 0.55


## Dokununca kısa sallanır ve hayvan zıplar
func wiggle() -> void:
	_wiggle = 1.0
	if filled:
		_customer.hop()


func _process(delta: float) -> void:
	_wiggle = move_toward(_wiggle, 0.0, delta * 2.0)
	rotation = sin(_wiggle * 18.0) * 0.12 * _wiggle


func _draw() -> void:
	var r := diameter / 2.0
	var color: Color = COLORS[maxi(Settings.PRODUCT_ORDER.find(product), 0) % COLORS.size()]
	if not filled:
		Cizim.daire(self, Vector2.ZERO, r, Color(1, 1, 1, 0.45))
		draw_arc(Vector2.ZERO, r - 3.0, 0.0, TAU, 48, Color(OUT, 0.25), 4.0, true)
		return
	Cizim.daire(self, Vector2(0, 5), r + 2.0, Color(OUT, 0.18))
	Cizim.daire(self, Vector2.ZERO, r + 3.0, OUT)
	Cizim.daire(self, Vector2.ZERO, r, Color.WHITE)
	Cizim.daire(self, Vector2.ZERO, r * 0.86, color)
	draw_arc(Vector2.ZERO, r * 0.7, PI * 1.1, PI * 1.45, 12, Color(1, 1, 1, 0.7), r * 0.07, true)
