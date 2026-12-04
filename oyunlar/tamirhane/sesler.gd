extends "res://ortak/ses_havuzu.gd"
# Tamirhane sesleri (ortak ses havuzu; Hayvan Pastanesi sesler.gd uyarlaması). Sesler sesler/ses_uret.py ile üretildi;
# hayvan sesleri Hayvanları Besle'den kopya. Hareketle çalan aletlerin sesi döngüdür: set_loop(ad, seviye, delta) her
# karede çağrılır; parmak durunca seviye düşer, ses yumuşakça kısılıp durur.

const S := "res://oyunlar/tamirhane/sesler/"
const STREAMS := {
	"garaj": preload(S + "garaj.wav"),
	"motor": preload(S + "motor.wav"),
	"pompa": preload(S + "pompa.wav"),
	"sisti": preload(S + "sisti.wav"),
	"korna": preload(S + "korna.wav"),
	"yapis": preload(S + "yapis.wav"),
	"tamam": preload(S + "tamam.wav"),
	"hayir": preload(S + "hayir.wav"),
	"temiz": preload(S + "temiz.wav"),
	"adim": preload(S + "adim.wav"),
	"pop": preload(S + "pop.wav"),
	"kikir": preload(S + "kikir.wav"),
	"plop": preload(S + "plop.wav"),
	"tik": preload(S + "tik.wav"),
	"otur": preload(S + "otur.wav"),
	"cam": preload(S + "cam.wav"),
	"bijon": preload(S + "bijon.wav"),
	"circir": preload(S + "circir.wav"),
	"kriko": preload(S + "kriko.wav"),
	"boing": preload(S + "boing.wav"),
	"kapak": preload(S + "kapak.wav"),
	"kaput": preload(S + "kaput.wav"),
	"klonk": preload(S + "klonk.wav"),
	"gun_sonu": preload(S + "gun_sonu.wav"),
	"final": preload(S + "final.wav"),
	"sayfa": preload(S + "sayfa.wav"),
	"cikartma": preload(S + "cikartma.wav"),
	"foto": preload(S + "foto.wav"),
}
const VOLUMES := {"garaj": -8.0, "motor": -8.0, "pompa": -10.0, "sisti": -8.0, "korna": -6.0, "yapis": -8.0,
	"tamam": -6.0, "hayir": -8.0, "temiz": -9.0, "adim": -7.0, "pop": -9.0, "kikir": -9.0, "plop": -8.0, "tik": -7.0,
	"otur": -7.0, "cam": -10.0, "bijon": -9.0, "circir": -11.0, "kriko": -8.0, "boing": -8.0, "kapak": -8.0,
	"kaput": -8.0, "klonk": -9.0, "gun_sonu": -6.0, "final": -5.0, "sayfa": -9.0, "cikartma": -7.0, "foto": -8.0}
const LOOPS := {"sunger": preload(S + "sunger.wav"), "su": preload(S + "su.wav"), "bez": preload(S + "bez.wav"),
	"sprey": preload(S + "sprey.wav"), "zimpara": preload(S + "zimpara.wav"), "dolum": preload(S + "dolum.wav")}
const LOOP_VOLUME := {"sunger": -14.0, "su": -15.0, "bez": -14.0, "sprey": -17.0, "zimpara": -16.0, "dolum": -15.0}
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
func set_voice(animal: GarageAnimalData) -> void:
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
