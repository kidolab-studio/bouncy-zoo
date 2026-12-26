extends Node
# Autoload "Reklam": ücretsiz sürümdeki ara reklam (interstitial). Kararlar ve kalan işler: ROADMAP.md "Reklamlar".
#   await Reklam.ara_reklam_goster()   gösterilebilirse reklamı gösterir, kapanınca true döner; gösterilemezse
#                                      hemen false döner (çağıran beklemeden devam eder)
#   Reklam.gosterilebilir_mi()         şimdi reklam çıkar mı
#   Reklam.hazirla()                   sıradaki reklamı önceden yükler (açılışta ve her reklamdan sonra kendiliğinden)
# Yalnızca SahneGecis çağırır: bir oyundan ana menüye dönerken, perde kapalıyken. Açılışta, ana sayfada, menüde,
# ebeveyn ekranlarında ve oyun sırasında reklam yoktur.
# Kurallar:
#   - Bouncy Zoo Plus açıksa hiç reklam yok (yüklenmez de).
#   - Uygulama açıldıktan sonraki ILK_BEKLEME saniye ve bir reklamdan sonraki ARALIK saniye boyunca reklam yok.
#   - Reklam yalnızca önceden yüklenmişse gösterilir; yükleme beklenmez (internet yoksa oyun hiç takılmaz).
#   - Reklam açıkken müzik durur; SahneGecis geçişte olduğu için geri tuşu ve dokunmalar alttaki sahneye gitmez.
# Etkin değilken (bilgisayar, testler, eklentisiz derleme) hiçbir şey yapmaz. Sahte mod (eklenti yokken etkin):
# yükleme kısa bir bekleyişle "başarılı" olur, gösterim tam ekran gri bir "TEST" perdesidir (dokununca ya da
# SAHTE_GOSTERIM saniye sonra kapanır). Bilgisayarda denemek için (debug):
#   godot --path . -- reklam_sahte premium_kilitli     (debug'da Plus açık olduğu için premium_kilitli de gerekir)

signal _kapandi

const ILK_BEKLEME := 180.0          # uygulama açıldıktan sonra ilk reklama kadar (sn)
const ARALIK := 180.0               # iki reklam arası en az (sn)
const GUVENLIK_SURESI := 90.0       # reklam kapandı haberi hiç gelmezse geçiş bu kadar sonra yine sürer (sn)
const SAHTE_YUKLEME := 0.3
const SAHTE_GOSTERIM := 2.0
const KATMAN := 129                 # SahneGecis perdesinin (128) üstü

# AdMob kimlikleri (gizli değildir). Debug derlemede yalnızca Google'ın test birimi kullanılır.
const UYGULAMA_KIMLIGI := "ca-app-pub-4548004848176961~7534270736"
const ARA_REKLAM_BIRIMI := "ca-app-pub-4548004848176961/2289150086"
const TEST_ARA_REKLAM_BIRIMI := "ca-app-pub-3940256099942544/1033173712"

var etkin := OS.is_debug_build() and "reklam_sahte" in OS.get_cmdline_user_args()
var sahte_yukleme_basarili := true  # testler: false = internet yok / reklam bulunamadı

var _acilis_ms := Time.get_ticks_msec()
var _son_reklam_ms := -1
var _yuklu := false
var _yukleniyor := false
var _gosteriliyor := false
var _gosterim_no := 0                # eski bir gösterimin zamanlayıcısı yenisini kapatmasın
var _sahte_perde: CanvasLayer = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Premium.degisti.connect(_premium_degisti)
	hazirla.call_deferred()


func birim() -> String:
	return TEST_ARA_REKLAM_BIRIMI if OS.is_debug_build() else ARA_REKLAM_BIRIMI


func gosterilebilir_mi() -> bool:
	if not etkin or Premium.acik_mi() or _gosteriliyor or not _yuklu:
		return false
	var simdi := Time.get_ticks_msec()
	if simdi - _acilis_ms < ILK_BEKLEME * 1000.0:
		return false
	return _son_reklam_ms < 0 or simdi - _son_reklam_ms >= ARALIK * 1000.0


func hazirla() -> void:
	if not etkin or Premium.acik_mi() or _yuklu or _yukleniyor:
		return
	_yukleniyor = true
	await get_tree().create_timer(SAHTE_YUKLEME, true, false, true).timeout
	_yukleniyor = false
	_yuklu = sahte_yukleme_basarili and etkin and not Premium.acik_mi()


func ara_reklam_goster() -> bool:
	if not gosterilebilir_mi():
		hazirla()
		return false
	_gosteriliyor = true
	_yuklu = false
	_son_reklam_ms = Time.get_ticks_msec()
	_gosterim_no += 1
	SesYoneticisi.duraklat(true)
	_sahte_goster()
	_sonra_kapat(GUVENLIK_SURESI)
	await _kapandi
	SesYoneticisi.duraklat(false)
	hazirla()
	return true


# Bu gösterim süre dolunca hâlâ açıksa kapanır
func _sonra_kapat(sure: float) -> void:
	var no := _gosterim_no
	await get_tree().create_timer(sure, true, false, true).timeout
	if no == _gosterim_no:
		_kapat()


func _kapat() -> void:
	if not _gosteriliyor:
		return
	_gosteriliyor = false
	if _sahte_perde:
		_sahte_perde.queue_free()
		_sahte_perde = null
	_kapandi.emit()


func _premium_degisti(acik: bool) -> void:
	if acik:
		_yuklu = false
	else:
		hazirla()


# --- Sahte mod (eklenti yokken) ---

# Sahte reklamın tam ekran perdesi. Ağacın en sonuna (root) eklenir: dokunmayı herkesten önce alır, kapatır ve
# alttaki sahneye (ör. root'taki OyunBitti ekranına) göndermez.
class SahtePerde extends CanvasLayer:
	var kapat := Callable()

	func _input(olay: InputEvent) -> void:
		if (olay is InputEventScreenTouch or olay is InputEventMouseButton) and olay.pressed:
			get_viewport().set_input_as_handled()
			kapat.call()


func _sahte_goster() -> void:
	var perde := SahtePerde.new()
	perde.kapat = _kapat
	perde.process_mode = Node.PROCESS_MODE_ALWAYS
	_sahte_perde = perde
	_sahte_perde.layer = KATMAN
	var zemin := ColorRect.new()
	zemin.color = Color("505050")
	zemin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	zemin.mouse_filter = Control.MOUSE_FILTER_STOP
	_sahte_perde.add_child(zemin)
	var yazi := Label.new()
	yazi.text = "TEST"
	yazi.add_theme_font_size_override("font_size", 96)
	yazi.add_theme_color_override("font_color", Color("d0d0d0"))
	yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	yazi.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	yazi.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	yazi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zemin.add_child(yazi)
	get_tree().root.add_child(_sahte_perde)
	_sonra_kapat(SAHTE_GOSTERIM)
