extends Node2D
# Bir dalın temel sınıfı (Event): her dal (uzun_atlama.gd, ileride çuval, yüzme, basket, bisiklet, kayak, bayrak koşusu)
# bunu extends eder. Düğüm tasarım alanının sol üstündedir; arka planı ekranın tamamını kaplar.
# Akış: oyun start(sporcu, forma) çağırır; dokunmayı oyun okuyup touch_down / touch_move / touch_up ile iletir (tek parmak);
# dal bitince finished(sonuç) yayar: {"value": rekor değeri (0..1 ya da sayı), "great": kutlama büyük mü}.
# hint(): başlangıç ipucu eli için (oyunun _ipucu'su çağırır; IpucuEli sözlüğü ya da {}).

const Settings := preload("res://oyunlar/spor_senligi/ayarlar.gd")
const Hesap := preload("res://oyunlar/spor_senligi/hesap.gd")
const Animal := preload("res://oyunlar/spor_senligi/hayvan.gd")
const Stands := preload("res://oyunlar/spor_senligi/tribun.gd")

signal finished(result: Dictionary)

var sounds: Node                       # sesler.gd (oyun verir)
var effects: Node2D                    # efektler.gd (oyun verir; ekran biriminde çizer)
var athlete_id: String = "kedi"
var kit: Dictionary = {}               # sporcunun forması (forma.gd)
var screen := Rect2(0, 0, 1280, 720)   # ekranın tamamı (yerel birimde)


func start(animal_id: String, athlete_kit: Dictionary) -> void:
	athlete_id = animal_id
	kit = athlete_kit


## Ekran değişti: screen_local ekranın tamamı yerel birimde
func layout(screen_local: Rect2) -> void:
	screen = screen_local
	queue_redraw()


## Parmak dokundu; dal kullandıysa true
func touch_down(_point: Vector2) -> bool:
	return false


func touch_move(_point: Vector2) -> void:
	pass


func touch_up(_point: Vector2) -> void:
	pass


## Parmak sistemce bırakıldı (uygulama arka planda, odak kayboldu)
func cancel() -> void:
	pass


## Dal ortada kesildi (geri): bekleyen işler dursun
func stop() -> void:
	pass


func hint() -> Dictionary:
	return {}


## Yerel noktayı efektlerin (ve ipucu elinin) birimine çevirir: oyunun kökü ekranı kaplar, ikisi aynıdır
func to_screen(point: Vector2) -> Vector2:
	return effects.to_local(to_global(point))
