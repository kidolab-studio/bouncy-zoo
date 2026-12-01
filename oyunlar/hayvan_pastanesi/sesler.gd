extends "res://ortak/ses_havuzu.gd"
# Hayvan Pastanesi sesleri (ortak ses havuzu; Hayvan Doktoru sesler.gd uyarlaması). Sesler sesler/ses_uret.py ile
# üretildi; hayvan sesleri Hayvanları Besle'den kopya. Hareketle çalan aletlerin sesi döngüdür: set_loop(ad, seviye,
# delta) her karede çağrılır; parmak durunca seviye düşer, ses yumuşakça kısılıp durur.

const S := "res://oyunlar/hayvan_pastanesi/sesler/"
const STREAMS := {
	"kapi": preload(S + "kapi.wav"),
	"kalip": preload(S + "kalip.wav"),
	"firin": preload(S + "firin.wav"),
	"ding": preload(S + "ding.wav"),
	"sus": preload(S + "sus.wav"),
	"zil": preload(S + "zil.wav"),
	"hayir": preload(S + "hayir.wav"),
	"nom": preload(S + "nom.wav"),
	"afiyet": preload(S + "afiyet.wav"),
	"gun_sonu": preload(S + "gun_sonu.wav"),
	"final": preload(S + "final.wav"),
	"sayfa": preload(S + "sayfa.wav"),
	"cikartma": preload(S + "cikartma.wav"),
	"temiz": preload(S + "temiz.wav"),
	"adim": preload(S + "adim.wav"),
	"pop": preload(S + "pop.wav"),
	"kikir": preload(S + "kikir.wav"),
}
const VOLUMES := {"kapi": -8.0, "kalip": -7.0, "firin": -8.0, "ding": -7.0, "sus": -8.0, "zil": -6.0, "hayir": -8.0,
	"nom": -7.0, "afiyet": -6.0, "gun_sonu": -6.0, "final": -5.0, "sayfa": -9.0, "cikartma": -7.0, "temiz": -9.0, "adim": -7.0, "pop": -9.0, "kikir": -9.0}
const LOOPS := {"dok": preload(S + "dok.wav"), "karistir": preload(S + "karistir.wav"), "oklava": preload(S + "oklava.wav"),
	"sir": preload(S + "sir.wav"), "serp": preload(S + "serp.wav")}
const LOOP_VOLUME := {"dok": -16.0, "karistir": -14.0, "oklava": -14.0, "sir": -15.0, "serp": -16.0}
const VOICE_VOLUME := -6.0

var _loop: AudioStreamPlayer
var _loop_name: String = ""
var _loop_gain: float = 0.0


func _init() -> void:
	streams = STREAMS.duplicate()
	volumes = VOLUMES.duplicate()
	player_count = 10


func _ready() -> void:
	super._ready()
	for stream: AudioStreamWAV in LOOPS.values():
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = stream.data.size() / 2
	_loop = AudioStreamPlayer.new()
	add_child(_loop)


# Müşterinin sesi ("ses")
func set_voice(animal: BakeryAnimalData) -> void:
	streams["ses"] = animal.voice
	volumes["ses"] = VOICE_VOLUME


## name: LOOPS'taki bir ad ya da "" (yok); level 0..1 (parmağın hızı)
func set_loop(name: String, level: float, delta: float) -> void:
	var target := level if name != "" else 0.0
	_loop_gain = move_toward(_loop_gain, target, delta * (8.0 if target > _loop_gain else 4.0))
	if name != "" and name != _loop_name and level > 0.0:
		_loop_name = name
		_loop.stream = LOOPS[name]
		_loop.play(randf() * 0.8)
	if _loop_gain <= 0.001:
		if _loop.playing:
			_loop.stop()
		_loop_name = ""
		return
	if not _loop.playing and _loop_name != "":
		_loop.play(randf() * 0.8)
	_loop.volume_db = LOOP_VOLUME.get(_loop_name, -16.0) + linear_to_db(maxf(_loop_gain, 0.001))
