@tool
extends EditorPlugin
# Bouncy Zoo'nun kendi küçük dışa aktarma eklentisi. Hedef kitle yalnızca çocuk olduğu için reklam kimliği (AAID)
# kullanılmaz: AdMob eklentisi (android.permission.AD_ID) ve Google Mobile Ads SDK'sı
# (com.google.android.gms.permission.AD_ID) bu izni ekler; SDK ayrıca Android'in Privacy Sandbox reklam izinlerini
# (ACCESS_ADSERVICES_AD_ID / _TOPICS / _ATTRIBUTION: reklam kimliği, ilgi alanı ve ölçüm) ekler. Manifest
# birleştirilirken tools:node="remove" ile hepsi çıkarılır (reklamlar bunlarsız da gelir). android/ klasörü git'e girmediği için kural burada durur. Kontrol: derlenmiş AAB'nin
# manifest'inde AD_ID olmamalı (ROADMAP.md "Reklamlar" adım 4).

const KALDIRILACAK_IZINLER := [
	"com.google.android.gms.permission.AD_ID",
	"android.permission.AD_ID",
	"android.permission.ACCESS_ADSERVICES_AD_ID",
	"android.permission.ACCESS_ADSERVICES_TOPICS",
	"android.permission.ACCESS_ADSERVICES_ATTRIBUTION",
]

var _disa_aktarma: DisaAktarma


func _enter_tree() -> void:
	_disa_aktarma = DisaAktarma.new()
	add_export_plugin(_disa_aktarma)


func _exit_tree() -> void:
	remove_export_plugin(_disa_aktarma)
	_disa_aktarma = null


class DisaAktarma extends EditorExportPlugin:
	func _get_name() -> String:
		return "AndroidIzinleri"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_manifest_element_contents(platform: EditorExportPlatform, debug: bool) -> String:
		var satirlar := ""
		for izin: String in KALDIRILACAK_IZINLER:
			satirlar += '<uses-permission android:name="%s" tools:node="remove" />\n' % izin
		return satirlar
