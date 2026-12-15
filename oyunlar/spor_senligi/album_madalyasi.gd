extends Node2D
# Albümdeki bir madalya (AlbumMedal; Hayvan Postacısı pul.gd uyarlaması): altın disk (madalya.gd draw_medal), ortasında
# hayvanın gülen yüzü (gorseller/yuz_<ad>.svg), üstte dalın mekânının renginde kurdele, sağ altta beyaz rozette dalın
# simgesi (dal_simgesi.gd). Kazanılmamış madalya: kesik çizgili halka ve hayvanın soluk kafası. Albümde ve mekândan albüm
# düğmesine uçan madalyada kullanılır. Düğümün merkezi diskin ortası.

const Settings := preload("res://oyunlar/spor_senligi/ayarlar.gd")
const Medal := preload("res://oyunlar/spor_senligi/madalya.gd")
const EventIcon := preload("res://oyunlar/spor_senligi/dal_simgesi.gd")
const OUT := Color("3b2f6b")
const SHADOW := Color(0.32, 0.27, 0.5, 0.28)

var animal: String = ""
var event: String = ""
var size: float = 130.0               # madalyanın genişliği (kurdeleyle yüksekliği ~1.3 katı)
var filled: bool = false
var rank: int = 1                      # madalyanın sırası (1 altın, 2 gümüş, 3 bronz)
var _wiggle: float = 0.0
var _hop: float = 0.0
var _face: Texture2D
var _head: Texture2D


func setup(animal_id: String, event_id: String, medal_size: float, is_filled: bool, medal_rank: int = 1) -> void:
	rank = medal_rank
	animal = animal_id
	event = event_id
	size = medal_size
	filled = is_filled
	_face = load("res://oyunlar/spor_senligi/gorseller/yuz_%s.svg" % animal_id)
	_head = load("res://oyunlar/spor_senligi/gorseller/hayvanlar/%s_kafa.svg" % animal_id)
	queue_redraw()


func contains(point: Vector2) -> bool:
	var local := to_local(point)
	return absf(local.x) <= size * 0.55 and local.y >= -size * 0.75 and local.y <= size * 0.55


## Dokununca kısa sallanır, yüz zıplar
func wiggle() -> void:
	_wiggle = 1.0
	if filled:
		_hop = 1.0


func _process(delta: float) -> void:
	_wiggle = move_toward(_wiggle, 0.0, delta * 2.0)
	_hop = move_toward(_hop, 0.0, delta * 2.5)
	rotation = sin(_wiggle * 18.0) * 0.1 * _wiggle
	if _hop > 0.0 or _wiggle > 0.0:
		queue_redraw()


func _draw() -> void:
	var r := size * 0.42
	var c := Vector2(0.0, size * 0.1)
	if not filled:
		var steps := 24
		for k in steps:
			if k % 2 == 0:
				draw_arc(c, r, TAU * k / steps, TAU * (k + 1) / steps, 4, Color(OUT, 0.3), 3.0)
		var s := r * 1.5
		draw_texture_rect(_head, Rect2(c - Vector2(s / 2.0, s * 0.55), Vector2(s, s)), false, SHADOW)
		return
	# Kurdele: iki şerit diskin üstünden yukarı
	var ribbon: Color = Settings.VENUES.get(event, {"color": Color("ff8fc0")})["color"]
	for side in [-1.0, 1.0]:
		var a := c + Vector2(side * r * 0.25, -r * 0.6)
		var b := c + Vector2(side * r * 0.55, -r * 1.75)
		var n := (b - a).orthogonal().normalized() * r * 0.2
		var poly := PackedVector2Array([a - n, b - n, b + n, a + n])
		draw_colored_polygon(poly, ribbon if side < 0.0 else ribbon.darkened(0.15))
		poly.append(poly[0])
		draw_polyline(poly, OUT, 2.5)
	Cizim.daire(self, c + Vector2(0, 5), r + 3.0, Color(OUT, 0.18))
	Medal.draw_medal(self, c, r, rank)
	# Ortada hayvanın gülen yüzü (dokununca zıplar)
	Cizim.daire(self, c, r * 0.7, Settings.tier_colors(rank)[0])
	var s := r * 1.55
	var lift := -absf(sin(_hop * PI * 2.0)) * size * 0.08
	draw_texture_rect(_face, Rect2(c - Vector2(s / 2.0, s * 0.55 - lift), Vector2(s, s)), false)
	# Dalın simgesi
	var badge := c + Vector2(r * 0.8, r * 0.75)
	Cizim.daire(self, badge, r * 0.36, OUT)
	Cizim.daire(self, badge, r * 0.36 - 2.5, Color.WHITE)
	EventIcon.draw(self, event, badge, r * 0.5)
