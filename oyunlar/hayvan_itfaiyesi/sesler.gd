extends "res://ortak/ses_havuzu.gd"
# Hayvan İtfaiyesi sesleri (ortak ses havuzu; Hayvan Kuaförü sesler.gd uyarlaması). Sesler sesler/ses_uret.py ile
# üretildi; hayvan sesleri Hayvanları Besle'den kopya. Hayvanın sesi "ses" adıyla çalar (set_voice).

const S := "res://oyunlar/hayvan_itfaiyesi/sesler/"
const STREAMS := {
	"alarm": preload(S + "alarm.wav"),
	"siren": preload(S + "siren.wav"),
	"kayma": preload(S + "kayma.wav"),
	"giyin": preload(S + "giyin.wav"),
	"klak": preload(S + "klak.wav"),
	"motor": preload(S + "motor.wav"),
	"kapi": preload(S + "kapi.wav"),
	"kurtar": preload(S + "kurtar.wav"),
	"tamam": preload(S + "tamam.wav"),
	"yapis": preload(S + "yapis.wav"),
	"pop": preload(S + "pop.wav"),
	"hayir": preload(S + "hayir.wav"),
	"kikir": preload(S + "kikir.wav"),
}
const VOLUMES := {"alarm": -8.0, "siren": -10.0, "kayma": -9.0, "giyin": -8.0, "klak": -10.0, "motor": -9.0, "kapi": -10.0,
	"kurtar": -7.0, "tamam": -6.0, "yapis": -8.0, "pop": -9.0, "hayir": -8.0, "kikir": -9.0}
const VOICE_VOLUME := -6.0


func _init() -> void:
	streams = STREAMS.duplicate()
	volumes = VOLUMES.duplicate()
	player_count = 10


## Hayvanın sesi ("ses")
func voice(animal: FireAnimalData, pitch: float = 1.0) -> void:
	streams["ses"] = animal.voice
	volumes["ses"] = VOICE_VOLUME
	play("ses", pitch)
