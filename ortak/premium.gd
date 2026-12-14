extends Node
# Autoload "Premium": premium paketin (tek seferlik, kalıcı ürün) durumu ve satın alma. Kalan yayın işleri: ROADMAP.md.
#   Premium.acik_mi()          paket açık mı (satın alınmış ya da debug derlemede deneme_acik)
#   Premium.satin_al()         Google Play satın alma penceresini açar; sonuç "sonuc" sinyaliyle gelir
#   Premium.geri_yukle()       Play'deki satın almaları yeniden sorar (cihaz değişince, yeniden kurulunca)
#   Premium.fiyat()            Play'in verdiği yerel fiyat ("₺99,99" gibi); bilinmiyorsa ""
#   degisti(acik)              paket açıldı ya da kapandı (iade)
#   sonuc(tur)                 satin_al / geri_yukle sonucu: "satin_alindi", "bekliyor", "iptal", "hata",
#                              "baglanti_yok", "geri_yuklendi", "bulunamadi"
# Android'de resmi faturalama eklentisi (addons/GodotGooglePlayBilling) kullanılır. Açılışta ve uygulama öne
# gelince satın almalar sorgulanır; onaylanmamış (acknowledge) satın alma onaylanır (3 gün içinde onaylanmazsa
# Google parayı iade eder). Sonuç user://premium.cfg'ye yazılır; çevrimdışıyken buradan okunur. Play "satın alma
# yok" derse (iade) paket kapanır. Lisanslar ekranındaki "İlerlemeyi sıfırla" bu kaydı silmez.
# Bilgisayarda ve testlerde eklenti yoktur: debug derlemede satin_al() sahte satın alma yapar (sahte_sifirla() ile
# geri alınır); sürüm derlemesinde "hata" verir. Debug derlemede deneme_acik varsayılan olarak açıktır (aşağıda).

signal degisti(acik: bool)
signal sonuc(tur: String)

const URUN := "premium_unlock"
const AD := "Bouncy Zoo Plus"
const KAYIT := "user://premium.cfg"
const EKLENTI := "GodotGooglePlayBilling"
# Eklentinin BillingClient.gd'sindeki değerler (eklenti olmayan ortamda da derlensin diye burada)
const YANIT_TAMAM := 0
const YANIT_IPTAL := 1
const YANIT_ZATEN_VAR := 7
const DURUM_ALINDI := 1
const DURUM_BEKLIYOR := 2
const SAHTE_SURE := 0.4

# Debug derlemede premium oyunlar satın almadan açıktır (geliştirme ve testler). Kilitli hali görmek için:
# godot --path . -- premium_kilitli  (ya da çalışırken Premium.deneme_acik = false). Bu argümanla daha önceki
# sahte satın alma kaydı da (user://premium.cfg) yok sayılır; dosya silinmez.
var deneme_acik := OS.is_debug_build() and not "premium_kilitli" in OS.get_cmdline_user_args()

var _acik := false
var _istemci = null                # BillingClient (yalnızca eklenti varsa)
var _fiyat := ""
var _urun_hazir := false           # ürün ayrıntıları alındı mı (satın alma için gerekli)
var _geri_yukleniyor := false      # geri_yukle() sonucu bekleniyor


func _ready() -> void:
	_acik = _kayittan_oku() and not (OS.is_debug_build() and "premium_kilitli" in OS.get_cmdline_user_args())
	if Engine.has_singleton(EKLENTI):
		_istemci = load("res://addons/GodotGooglePlayBilling/BillingClient.gd").new()
		add_child(_istemci)
		_istemci.connected.connect(_baglandi)
		_istemci.connect_error.connect(_baglanamadi)
		_istemci.query_purchases_response.connect(_satin_almalar_geldi)
		_istemci.query_product_details_response.connect(_urun_geldi)
		_istemci.on_purchase_updated.connect(_satin_alma_guncellendi)
		_istemci.acknowledge_purchase_response.connect(_onaylandi)
		_istemci.start_connection()


func _notification(what: int) -> void:
	# Bekleyen (ör. nakit ödemeli) satın alma uygulama dışındayken tamamlanmış olabilir
	if what == NOTIFICATION_APPLICATION_RESUMED and _bagli_mi():
		_istemci.query_purchases(0)


func acik_mi() -> bool:
	return _acik or (OS.is_debug_build() and deneme_acik)


func fiyat() -> String:
	return _fiyat


# Sonuç her zaman sonraki karede yayılır: çağıran, çağırdıktan sonra da sinyale bağlanabilir
func satin_al() -> void:
	if _istemci == null:
		if OS.is_debug_build():
			_sahte_satin_al()
		else:
			sonuc.emit.call_deferred("hata")
		return
	if not _bagli_mi() or not _urun_hazir:
		_istemci.start_connection()
		sonuc.emit.call_deferred("baglanti_yok")
		return
	var yanit: Dictionary = _istemci.purchase(URUN)
	if int(yanit.get("response_code", -1)) != YANIT_TAMAM:
		push_warning("Premium: satın alma açılamadı: %s" % yanit)
		sonuc.emit.call_deferred("hata")


func geri_yukle() -> void:
	if _istemci == null:
		sonuc.emit.call_deferred("geri_yuklendi" if acik_mi() else "bulunamadi")
		return
	if not _bagli_mi():
		_istemci.start_connection()
		sonuc.emit.call_deferred("baglanti_yok")
		return
	_geri_yukleniyor = true
	_istemci.query_purchases(0)


# Yalnızca debug: sahte satın almayı geri alır (geliştirme ve testler için)
func sahte_sifirla() -> void:
	if OS.is_debug_build() and _istemci == null:
		_ayarla(false)


func _sahte_satin_al() -> void:
	await get_tree().create_timer(SAHTE_SURE).timeout
	_ayarla(true)
	sonuc.emit("satin_alindi")


func _bagli_mi() -> bool:
	return _istemci != null and _istemci.is_ready()


func _baglandi() -> void:
	_istemci.query_purchases(0)
	_istemci.query_product_details(PackedStringArray([URUN]), 0)


func _baglanamadi(kod: int, mesaj: String) -> void:
	push_warning("Premium: Play'e bağlanılamadı (%d) %s" % [kod, mesaj])
	if _geri_yukleniyor:
		_geri_yukleniyor = false
		sonuc.emit("baglanti_yok")


func _urun_geldi(yanit: Dictionary) -> void:
	if int(yanit.get("response_code", -1)) != YANIT_TAMAM:
		return
	for urun in yanit.get("product_details", []):
		if urun.get("product_id", "") != URUN:
			continue
		var teklifler = urun.get("one_time_purchase_offer_details_list")
		if teklifler is Array and not teklifler.is_empty():
			_fiyat = str(teklifler[0].get("formatted_price", ""))
		_urun_hazir = true


func _satin_almalar_geldi(yanit: Dictionary) -> void:
	var geri_yukleme := _geri_yukleniyor
	_geri_yukleniyor = false
	if int(yanit.get("response_code", -1)) != YANIT_TAMAM:
		# Çevrimdışı ya da Play'e ulaşılamıyor: kayıttaki durum geçerli kalır
		if geri_yukleme:
			sonuc.emit("baglanti_yok")
		return
	_satin_almalari_isle(yanit.get("purchases", []), true)
	if geri_yukleme:
		sonuc.emit("geri_yuklendi" if _acik else "bulunamadi")


func _satin_alma_guncellendi(yanit: Dictionary) -> void:
	match int(yanit.get("response_code", -1)):
		YANIT_TAMAM:
			var durum := _satin_almalari_isle(yanit.get("purchases", []), false)
			if durum == DURUM_ALINDI:
				sonuc.emit("satin_alindi")
			elif durum == DURUM_BEKLIYOR:
				sonuc.emit("bekliyor")
		YANIT_IPTAL:
			sonuc.emit("iptal")
		YANIT_ZATEN_VAR:
			geri_yukle()
		_:
			push_warning("Premium: satın alma tamamlanmadı: %s" % yanit)
			sonuc.emit("hata")


# Play'den gelen satın alma listesini işler; ürünün durumunu döndürür (0: yok, DURUM_ALINDI, DURUM_BEKLIYOR).
# tam_liste: liste bütün satın almaları içeriyor (sorgu sonucu); içinde ürün yoksa paket kapanır (iade).
func _satin_almalari_isle(satin_almalar: Array, tam_liste: bool) -> int:
	var durum := 0
	for satin_alma in satin_almalar:
		if not URUN in satin_alma.get("product_ids", []):
			continue
		var bu := int(satin_alma.get("purchase_state", 0))
		if bu == DURUM_ALINDI:
			durum = DURUM_ALINDI
			if not satin_alma.get("is_acknowledged", false) and _istemci != null:
				_istemci.acknowledge_purchase(str(satin_alma.get("purchase_token", "")))
		elif bu == DURUM_BEKLIYOR and durum == 0:
			durum = DURUM_BEKLIYOR
	if durum == DURUM_ALINDI:
		_ayarla(true)
	elif tam_liste:
		_ayarla(false)
	return durum


func _onaylandi(yanit: Dictionary) -> void:
	# Onay başarısızsa bir sonraki sorguda (açılış, öne gelme) yeniden denenir
	if int(yanit.get("response_code", -1)) != YANIT_TAMAM:
		push_warning("Premium: satın alma onaylanamadı: %s" % yanit)


func _ayarla(acik: bool) -> void:
	if acik == _acik:
		return
	_acik = acik
	var kayit := ConfigFile.new()
	kayit.set_value("premium", "acik", acik)
	GuvenliKayit.save_config(kayit, KAYIT)
	degisti.emit(acik)


func _kayittan_oku() -> bool:
	var kayit := ConfigFile.new()
	if kayit.load(KAYIT) != OK:
		return false
	return bool(kayit.get_value("premium", "acik", false))
