extends "res://ortak/ses_havuzu.gd"
# Hayvan Spor Şenliği sesleri (ortak ses havuzu; Hayvan Postacısı sesler.gd uyarlaması). Sesler sesler/ses_uret.py ile
# üretildi; hayvan sesleri Hayvanları Besle'den kopya. Alkış ortak: gerçek kalabalık kayıtlarından (ortak/sesler/SESLER.md).

const S := "res://oyunlar/spor_senligi/sesler/"
const STREAMS := {
	"duduk": preload(S + "duduk.wav"),
	"kosu": preload(S + "kosu.wav"),
	"zipla": preload(S + "zipla.wav"),
	"kum": preload(S + "kum.wav"),
	"alkis": preload("res://ortak/sesler/alkis_kalabalik.ogg"),
	"madalya": preload(S + "madalya.wav"),
	"rekor": preload(S + "rekor.wav"),
	"hop": preload(S + "hop.wav"),
	"super": preload(S + "super.wav"),
	"su": preload(S + "su.wav"),
	"kulac": preload(S + "kulac.wav"),
	"atis": preload(S + "atis.wav"),
	"sekme": preload(S + "sekme.wav"),
	"cember": preload(S + "cember.wav"),
	"file": preload(S + "file.wav"),
	"pedal": preload(S + "pedal.wav"),
	"zil": preload(S + "zil.wav"),
	"kar": preload(S + "kar.wav"),
	"temiz": preload(S + "temiz.wav"),
	"adim": preload(S + "adim.wav"),
	"pop": preload(S + "pop.wav"),
	"hayir": preload(S + "hayir.wav"),
	"kikir": preload(S + "kikir.wav"),
	"gun_sonu": preload(S + "gun_sonu.wav"),
	"final": preload(S + "final.wav"),
}
const VOLUMES := {"duduk": -10.0, "kosu": -12.0, "zipla": -8.0, "kum": -7.0, "alkis": -9.0, "madalya": -7.0,
	"rekor": -7.0, "hop": -9.0, "super": -9.0, "su": -9.0, "kulac": -9.0, "atis": -10.0, "sekme": -9.0,
	"cember": -9.0, "file": -7.0, "pedal": -12.0, "zil": -8.0, "kar": -11.0, "temiz": -9.0, "adim": -7.0, "pop": -9.0, "hayir": -9.0, "kikir": -9.0, "gun_sonu": -6.0, "final": -5.0}
const VOICE_VOLUME := -6.0


func _init() -> void:
	streams = STREAMS.duplicate()
	volumes = VOLUMES.duplicate()
	player_count = 10


# Hayvanın sesi ("ses")
func set_voice(animal: SportAnimalData) -> void:
	streams["ses"] = animal.voice
	volumes["ses"] = VOICE_VOLUME
