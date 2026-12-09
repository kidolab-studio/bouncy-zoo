extends "res://ortak/ses_havuzu.gd"
# Hayvan İtfaiyesi sesleri (ortak ses havuzu; Hayvan Kuaförü sesler.gd uyarlaması). Sesler sesler/ses_uret.py ile
# üretildi; hayvan sesleri Hayvanları Besle'den kopya. Hayvanın sesi "ses" adıyla çalar (voice). Hortumdan
# akan su döngüdür: set_loop(seviye, delta) her kare çağrılır (0: susar; yumuşakça açılıp kapanır).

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
	"baglan": preload(S + "baglan.wav"),
	"pompa": preload(S + "pompa.wav"),
	"dolu": preload(S + "dolu.wav"),
	"pif": preload(S + "pif.wav"),
	"fan": preload(S + "fan.wav"),
	"gun_sonu": preload(S + "gun_sonu.wav"),
	"final": preload(S + "final.wav"),
	"sayfa": preload(S + "sayfa.wav"),
	"cikartma": preload(S + "cikartma.wav"),
	"foto": preload(S + "foto.wav"),
}
const VOLUMES := {"alarm": -8.0, "siren": -10.0, "kayma": -9.0, "giyin": -8.0, "klak": -10.0, "motor": -9.0, "kapi": -10.0,
	"kurtar": -7.0, "tamam": -6.0, "yapis": -8.0, "pop": -9.0, "hayir": -8.0, "kikir": -9.0,
	"baglan": -8.0, "pompa": -9.0, "dolu": -7.0, "pif": -8.0, "fan": -9.0, "gun_sonu": -6.0, "final": -5.0,
	"sayfa": -9.0, "cikartma": -7.0, "foto": -8.0}
const VOICE_VOLUME := -6.0
const WATER: AudioStreamWAV = preload(S + "su.wav")
const WATER_VOLUME := -14.0

var _loop: AudioStreamPlayer
var _loop_gain: float = 0.0


func _init() -> void:
	streams = STREAMS.duplicate()
	volumes = VOLUMES.duplicate()
	player_count = 10


func _ready() -> void:
	super._ready()
	var water: AudioStreamWAV = WATER
	water.loop_mode = AudioStreamWAV.LOOP_FORWARD
	water.loop_begin = 0
	water.loop_end = water.data.size() / 2
	_loop = AudioStreamPlayer.new()
	_loop.stream = water
	add_child(_loop)


## Su döngüsü: level 0..1 (0: susar)
func set_loop(level: float, delta: float) -> void:
	_loop_gain = move_toward(_loop_gain, level, delta * (8.0 if level > _loop_gain else 4.0))
	if _loop_gain <= 0.001:
		if _loop.playing:
			_loop.stop()
		return
	if not _loop.playing:
		_loop.play(randf() * 0.8)
	_loop.volume_db = WATER_VOLUME + linear_to_db(maxf(_loop_gain, 0.001))


## Hayvanın sesi ("ses")
func voice(animal: FireAnimalData, pitch: float = 1.0) -> void:
	streams["ses"] = animal.voice
	volumes["ses"] = VOICE_VOLUME
	play("ses", pitch)
