extends "res://ortak/ses_havuzu.gd"
# Hayvan İnşaatçıları sesleri (ortak ses havuzu; Hayvan Pastanesi sesler.gd uyarlaması). Sesler sesler/ses_uret.py ile
# üretildi; hayvan sesleri Hayvanları Besle'den kopya. Hareketle çalan aletlerin sesi döngüdür: set_loop(ad, seviye,
# delta) her karede çağrılır; parmak durunca seviye düşer, ses yumuşakça kısılıp durur.

const S := "res://oyunlar/hayvan_insaatcilari/sesler/"
const STREAMS := {
	"tugla": preload(S + "tugla.wav"),
	"pencere": preload(S + "pencere.wav"),
	"kapi": preload(S + "kapi.wav"),
	"cati": preload(S + "cati.wav"),
	"cekic": preload(S + "cekic.wav"),
	"tahta": preload(S + "tahta.wav"),
	"sus": preload(S + "sus.wav"),
	"ev": preload(S + "ev.wav"),
	"hayir": preload(S + "hayir.wav"),
	"temiz": preload(S + "temiz.wav"),
	"adim": preload(S + "adim.wav"),
	"pop": preload(S + "pop.wav"),
	"kikir": preload(S + "kikir.wav"),
	"gun_sonu": preload(S + "gun_sonu.wav"),
	"final": preload(S + "final.wav"),
}
const VOLUMES := {"tugla": -7.0, "pencere": -8.0, "kapi": -7.0, "cati": -6.0, "cekic": -7.0, "tahta": -7.0, "sus": -8.0, "ev": -6.0, "hayir": -8.0,
	"temiz": -9.0, "adim": -7.0, "pop": -9.0, "kikir": -9.0, "gun_sonu": -6.0, "final": -5.0}
const LOOPS := {"kazi": preload(S + "kazi.wav"), "beton": preload(S + "beton.wav"), "rulo": preload(S + "rulo.wav"),
	"vinc": preload(S + "vinc.wav"), "su": preload(S + "su.wav"), "silindir": preload(S + "silindir.wav")}
const LOOP_VOLUME := {"kazi": -14.0, "beton": -14.0, "rulo": -15.0, "vinc": -18.0, "su": -15.0, "silindir": -15.0}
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


# Hayvanın sesi ("ses")
func set_voice(animal: BuilderAnimalData) -> void:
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
