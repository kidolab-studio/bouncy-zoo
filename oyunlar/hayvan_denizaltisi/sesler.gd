extends "res://ortak/ses_havuzu.gd"
# Hayvan Denizaltısı sesleri (ortak ses havuzu; Hayvan İtfaiyesi sesler.gd uyarlaması). Sesler sesler/ses_uret.py ile
# üretildi; hayvan sesleri Hayvanları Besle'den kopya. Hayvanın sesi "ses" adıyla çalar (voice). Pervanenin uğultusu
# döngüdür: set_loop(seviye, delta) her kare çağrılır (0: susar; yumuşakça açılıp kapanır).

const S := "res://oyunlar/hayvan_denizaltisi/sesler/"
const STREAMS := {
	"binis": preload(S + "binis.wav"),
	"blup": preload(S + "blup.wav"),
	"kabarcik": preload(S + "kabarcik.wav"),
	"cit": preload(S + "cit.wav"),
	"kopus": preload(S + "kopus.wav"),
	"tut": preload(S + "tut.wav"),
	"yuzey": preload(S + "yuzey.wav"),
	"vik": preload(S + "vik.wav"),
	"cik": preload(S + "cik.wav"),
	"sepet": preload(S + "sepet.wav"),
	"isilti": preload(S + "isilti.wav"),
	"fener": preload(S + "fener.wav"),
	"bulu": preload(S + "bulu.wav"),
	"uuu": preload(S + "uuu.wav"),
	"ork": preload(S + "ork.wav"),
	"tikir": preload(S + "tikir.wav"),
	"sisir": preload(S + "sisir.wav"),
	"kum": preload(S + "kum.wav"),
	"piti": preload(S + "piti.wav"),
	"gun_sonu": preload(S + "gun_sonu.wav"),
	"final": preload(S + "final.wav"),
	"foto": preload(S + "foto.wav"),
	"cikartma": preload(S + "cikartma.wav"),
	"boing": preload(S + "boing.wav"),
	"tamam": preload(S + "tamam.wav"),
	"pop": preload(S + "pop.wav"),
	"hayir": preload(S + "hayir.wav"),
	"kikir": preload(S + "kikir.wav"),
}
const VOLUMES := {"binis": -8.0, "blup": -7.0, "kabarcik": -10.0, "cit": -8.0, "kopus": -7.0, "tut": -8.0,
	"yuzey": -7.0, "vik": -7.0, "cik": -8.0, "sepet": -9.0,
	"isilti": -9.0, "fener": -10.0, "bulu": -8.0, "uuu": -7.0, "ork": -8.0, "tikir": -9.0,
	"sisir": -11.0, "kum": -10.0, "piti": -8.0, "gun_sonu": -6.0, "final": -5.0, "foto": -8.0, "cikartma": -9.0, "boing": -10.0, "tamam": -6.0, "pop": -9.0, "hayir": -8.0, "kikir": -9.0}
const VOICE_VOLUME := -6.0
const PROPELLER: AudioStreamWAV = preload(S + "pervane.wav")
const PROPELLER_VOLUME := -16.0

var _loop: AudioStreamPlayer
var _loop_gain: float = 0.0


func _init() -> void:
	streams = STREAMS.duplicate()
	volumes = VOLUMES.duplicate()
	player_count = 10


func _ready() -> void:
	super._ready()
	var hum: AudioStreamWAV = PROPELLER
	hum.loop_mode = AudioStreamWAV.LOOP_FORWARD
	hum.loop_begin = 0
	hum.loop_end = hum.data.size() / 2
	_loop = AudioStreamPlayer.new()
	_loop.stream = hum
	add_child(_loop)


## Pervane döngüsü: level 0..1 (0: susar)
func set_loop(level: float, delta: float) -> void:
	_loop_gain = move_toward(_loop_gain, level, delta * (6.0 if level > _loop_gain else 3.0))
	if _loop_gain <= 0.001:
		if _loop.playing:
			_loop.stop()
		return
	if not _loop.playing:
		_loop.play(randf() * 0.8)
	_loop.volume_db = PROPELLER_VOLUME + linear_to_db(maxf(_loop_gain, 0.001))


## Hayvanın sesi ("ses")
func voice(animal: SubAnimalData, pitch: float = 1.0) -> void:
	streams["ses"] = animal.voice
	volumes["ses"] = VOICE_VOLUME
	play("ses", pitch)
