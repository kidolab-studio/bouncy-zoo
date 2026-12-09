extends "res://ortak/suruklenebilir.gd"
# Askıdaki öğe (GearItem): itfaiyeci takımı (kask + ceket simgesi) ya da raftaki bir alet (alet_<ad>.svg). Çocuk onu
# itfaiyeciye sürükler (DraggableItem: parmağı izler, yanlış yere bırakılınca yerine kayar). Dokunmayı oyun okur.

const TEX: Texture2D = preload("res://oyunlar/hayvan_itfaiyesi/gorseller/takim.svg")

var id: String = "takim"
var _sprite: Sprite2D


func setup(item_size: float, start: Vector2, texture: Texture2D = TEX, item_id: String = "takim") -> void:
	id = item_id
	if _sprite == null:
		_sprite = Sprite2D.new()
		add_child(_sprite)
	_sprite.texture = texture
	_sprite.scale = Vector2.ONE * item_size / texture.get_width()
	if _tween:
		_tween.kill()
	setup_drag(item_size, start)
	rotation = 0.0
	scale = Vector2.ONE
	visible = true


## Giyilince küçülüp kaybolur (düğüm silinmez: sıradaki çağrıda yeniden askıya konur)
func vanish() -> void:
	dragging = false
	var tween := _new_tween()
	tween.tween_property(self, "scale", Vector2.ZERO, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: visible = false)
