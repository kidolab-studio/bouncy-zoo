extends Node
# Autoload "Reklam": ücretsiz sürümdeki ara reklam (interstitial). Kararlar ve kalan işler: ROADMAP.md "Reklamlar".
#   await Reklam.ara_reklam_goster()   gösterilebilirse reklamı gösterir, kapanınca true döner; gösterilemezse
#                                      hemen false döner (çağıran beklemeden devam eder)
#   Reklam.gosterilebilir_mi()         şimdi reklam çıkar mı
#   Reklam.hazirla()                   sıradaki reklamı önceden yükler (açılışta ve her reklamdan sonra kendiliğinden)
# Yalnızca SahneGecis çağırır: bir oyundan ana menüye dönerken, perde kapalıyken. Açılışta, ana sayfada, menüde,
# ebeveyn ekranlarında ve oyun sırasında reklam yoktur.
# Kurallar:
#   - Bouncy Zoo Plus açıksa hiç reklam yok: reklam istenmez, açılışta Plus biliniyorsa AdMob SDK'sı hiç başlatılmaz.
#   - Uygulama açıldıktan sonraki ILK_BEKLEME saniye ve bir reklamdan sonraki ARALIK saniye boyunca reklam yok.
#   - Reklam yalnızca önceden yüklenmişse gösterilir; yükleme beklenmez (internet yoksa oyun hiç takılmaz).
#   - Reklam açıkken müzik durur; SahneGecis geçişte olduğu için geri tuşu ve dokunmalar alttaki sahneye gitmez.
# Android'de AdMob eklentisi (addons/AdmobPlugin, godot-admob v7.0) varsa etkindir. Her istekte: çocuklara yönelik
# işlem açık, en yüksek içerik derecesi G, kişiselleştirilmemiş reklam; reklam kimliği izni derlemeden kaldırılır
# (addons/android_izinleri). GERCEK_REKLAM false iken (ve debug derlemede her zaman) Google'ın test birimi kullanılır
# ve cihaz test cihazı sayılır; üretime çıkmadan önce true yapılır (ROADMAP.md "Reklamlar" adım 7).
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
const ACILMA_BEKLEME := 5.0         # show çağrıldıktan sonra reklam bu kadar sürede açılmazsa geçiş sürer (sn)
const EKLENTI := "AdmobPlugin"
# AdmobConfig değerleri (eklentinin model/AdmobConfig.gd'si): içerik derecesi G = 0, çocuklara yönelik TRUE = 1,
# yaş sınırı belirtilmedi = -1 (çocuklara yönelik ayarla birlikte açılmaz), kişiselleştirme DISABLED = 2
const DERECE_G := 0
const COCUKLARA_YONELIK := 1
const YAS_SINIRI_BELIRTILMEDI := -1
const KISISELLESTIRME_YOK := 2

# false: test reklamları (dahili test). Üretim sürümünden önce true yapılır; debug derleme her zaman test kullanır.
const GERCEK_REKLAM := false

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
var _admob: Node = null              # eklenti varsa Admob düğümü (addons/AdmobPlugin/Admob.gd)
var _admob_hazir := false            # SDK başlatıldı
var _eklenti_var := Engine.has_singleton(EKLENTI)
var _acildi := false                 # gösterilen reklam ekranı açıldı mı (showed_full_screen_content)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Premium.degisti.connect(_premium_degisti)
	if _eklenti_var:
		etkin = true
		if not Premium.acik_mi():
			_admob_kur()
	else:
		hazirla.call_deferred()


func gercek_mi() -> bool:
	return GERCEK_REKLAM and not OS.is_debug_build()


func birim() -> String:
	return ARA_REKLAM_BIRIMI if gercek_mi() else TEST_ARA_REKLAM_BIRIMI


func gosterilebilir_mi() -> bool:
	if not etkin or Premium.acik_mi() or _gosteriliyor or not _yuklu:
		return false
	if _eklenti_var and not (_admob and _admob.is_interstitial_ad_loaded()):
		return false
	var simdi := Time.get_ticks_msec()
	if simdi - _acilis_ms < ILK_BEKLEME * 1000.0:
		return false
	return _son_reklam_ms < 0 or simdi - _son_reklam_ms >= ARALIK * 1000.0


func hazirla() -> void:
	if not etkin or Premium.acik_mi() or _yuklu or _yukleniyor:
		return
	if _eklenti_var:
		if _admob and _admob_hazir:
			_yukleniyor = true
			_admob.load_interstitial_ad()     # sonuç sinyalle gelir (_yuklendi / _yuklenemedi)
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
	if _eklenti_var:
		_acildi = false
		_admob.show_interstitial_ad()
		_acilmazsa_kapat()
	else:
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


# show çağrıldı ama reklam ekranı açılmadıysa (ör. önbellekte reklam kalmamış) geçiş beklemeden sürer
func _acilmazsa_kapat() -> void:
	var no := _gosterim_no
	await get_tree().create_timer(ACILMA_BEKLEME, true, false, true).timeout
	if no == _gosterim_no and not _acildi:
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
	elif _eklenti_var and _admob == null:
		_admob_kur()                      # Plus kalktı (iade): SDK şimdi başlatılır, hazır olunca reklam yüklenir
	else:
		hazirla()


# --- AdMob eklentisi (Android) ---

func _admob_kur() -> void:
	_admob = load("res://addons/AdmobPlugin/Admob.gd").new()
	_admob.is_real = gercek_mi()
	_admob.android_real_application_id = UYGULAMA_KIMLIGI
	_admob.android_real_interstitial_id = ARA_REKLAM_BIRIMI
	_admob.android_debug_interstitial_id = TEST_ARA_REKLAM_BIRIMI
	_admob.max_ad_content_rating = DERECE_G
	_admob.child_directed = COCUKLARA_YONELIK
	_admob.under_age_of_consent = YAS_SINIRI_BELIRTILMEDI
	_admob.personalization_state = KISISELLESTIRME_YOK
	_admob.first_party_id_enabled = false
	_admob.max_interstitial_ad_cache = 1
	_admob.remove_interstitial_ads_after_displayed = true
	_admob.auto_configure_on_initialize = true
	_admob.initialization_completed.connect(func(_durum) -> void:
		_admob_hazir = true
		hazirla())
	_admob.interstitial_ad_loaded.connect(func(_reklam, _yanit) -> void: _yuklendi())
	_admob.interstitial_ad_refreshed.connect(func(_reklam, _yanit) -> void: _yuklendi())
	_admob.interstitial_ad_failed_to_load.connect(func(_reklam, _hata) -> void: _yuklenemedi())
	_admob.interstitial_ad_showed_full_screen_content.connect(func(_reklam) -> void: _acildi = true)
	_admob.interstitial_ad_failed_to_show_full_screen_content.connect(func(_reklam, _hata) -> void: _kapat())
	_admob.interstitial_ad_dismissed_full_screen_content.connect(func(_reklam) -> void: _kapat())
	add_child(_admob)
	# Çocuklara yönelik işlem ve G derecesi ilk istekten önce verilir (başlatma bittiğinde de yeniden uygulanır)
	_admob.set_request_configuration()
	_admob.initialize()


func _yuklendi() -> void:
	_yukleniyor = false
	_yuklu = not Premium.acik_mi()


# Yüklenemezse (internet yok, reklam bulunamadı) yeniden denenmez; bir sonraki oyundan dönüşte yine denenir
func _yuklenemedi() -> void:
	_yukleniyor = false
	_yuklu = false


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
