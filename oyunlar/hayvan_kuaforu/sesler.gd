extends "res://ortak/ses_havuzu.gd"
# Hayvan Kuaförü sesleri (ortak ses havuzu; Tamirhane sesler.gd uyarlaması). Sesler sesler/ses_uret.py ile üretildi;
# hayvan sesleri Hayvanları Besle'den kopya. Hareketle çalan aletlerin sesi döngüdür: set_loop(ad, seviye, delta) her
# karede çağrılır; parmak durunca seviye düşer, ses yumuşakça kısılıp durur.

const S := "res://oyunlar/hayvan_kuaforu/sesler/"
const STREAMS := {
	"zil": preload(S + "zil.wav"),
	"pedal": preload(S + "pedal.wav"),
	"makas": preload(S + "makas.wav"),
	"cozuldu": preload(S + "cozuldu.wav"),
	"ayna": preload(S + "ayna.wav"),
	"yapis": preload(S + "yapis.wav"),
	"tamam": preload(S + "tamam.wav"),
	"hayir": preload(S + "hayir.wav"),
	"temiz": preload(S + "temiz.wav"),
	"adim": preload(S + "adim.wav"),
	"pop": preload(S + "pop.wav"),
	"kikir": preload(S + "kikir.wav"),
	"fis": preload(S + "fis.wav"),
	"gun_sonu": preload(S + "gun_sonu.wav"),
	"final": preload(S + "final.wav"),
	"sayfa": preload(S + "sayfa.wav"),
	"cikartma": preload(S + "cikartma.wav"),
	"foto": preload(S + "foto.wav"),
}
const VOLUMES := {"zil": -9.0, "pedal": -8.0, "makas": -8.0, "cozuldu": -9.0, "ayna": -6.0, "yapis": -8.0, "tamam": -6.0,
	"hayir": -8.0, "temiz": -9.0, "adim": -7.0, "pop": -9.0, "kikir": -9.0, "fis": -9.0, "gun_sonu": -6.0, "final": -5.0,
	"sayfa": -8.0, "cikartma": -7.0, "foto": -7.0}
const LOOPS := {"sunger": preload(S + "sunger.wav"), "su": preload(S + "su.wav"), "bez": preload(S + "bez.wav"),
	"tarak": preload(S + "tarak.wav"), "fon": preload(S + "fon.wav")}
const LOOP_VOLUME := {"sunger": -14.0, "su": -15.0, "bez": -14.0, "tarak": -16.0, "fon": -17.0}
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
func set_voice(animal: SalonAnimalData) -> void:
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
