extends "res://ortak/ses_havuzu.gd"
# Hayvan Dedektifi sesleri (ortak ses havuzu; Hayvan Spor Şenliği sesler.gd uyarlaması). Sesler sesler/ses_uret.py ile
# üretildi; hayvan sesleri Hayvanları Besle'den kopya.

const S := "res://oyunlar/hayvan_dedektifi/sesler/"
const STREAMS := {
	"kapi": preload(S + "kapi.wav"),
	"bulundu": preload(S + "bulundu.wav"),
	"hisirti": preload(S + "hisirti.wav"),
	"flas": preload(S + "flas.wav"),
	"temiz": preload(S + "temiz.wav"),
	"adim": preload(S + "adim.wav"),
	"pop": preload(S + "pop.wav"),
	"hayir": preload(S + "hayir.wav"),
	"kikir": preload(S + "kikir.wav"),
	"gun_sonu": preload(S + "gun_sonu.wav"),
	"final": preload(S + "final.wav"),
}
const VOLUMES := {"kapi": -6.0, "bulundu": -8.0, "hisirti": -8.0, "flas": -8.0, "temiz": -9.0, "adim": -7.0,
	"pop": -9.0, "hayir": -9.0, "kikir": -9.0, "gun_sonu": -6.0, "final": -5.0}
const VOICE_VOLUME := -6.0


func _init() -> void:
	streams = STREAMS.duplicate()
	volumes = VOLUMES.duplicate()
	player_count = 10


# Hayvanın sesi ("ses")
func set_voice(animal: DetectiveAnimalData) -> void:
	streams["ses"] = animal.voice
	volumes["ses"] = VOICE_VOLUME
