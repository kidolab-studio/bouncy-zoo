# Hayvan Denizaltısı (premium)

Sahibi: **mem1nce**. Plan: `ROADMAP.md` 16. bölüm.

Kaptan hayvan limanda iskeleden denizaltıya biner (sürükle-bırak); iskelede alet rafı açılır, görevin aleti (makas,
kıskaç, fener; balondaki simgede görünür) denizaltıya sürüklenir (yanlış alet rafa döner). Dalış simidine dokununca
denizaltı dalar. Parmağın
tutulduğu yere denizaltı süzülür (parmakla sürüş; kayalara, dibe, yüzeye değince seker); görev yerine varınca park
eder. Görevler: ağa takılmış kaplumbağa (düğümlere dokun, kıskaç keser; ağ dibe düşünce yığına dokun, kıskaç sepete
alır) ve deniz temizliği (yunus yavrusu; dipteki çöplere dokun, kıskaç tek tek sepete koyar; sonunda solgun mercanlar
renklenir, balık sürüsü gelir) ve karanlık mağara (ahtapot; su loşlaşır, burundaki fener parmakla gezdirilir,
karanlıktaki parlak yavru balıklar ışıkta kalınca bulunur; hepsi bulununca mağara aydınlanır, ahtapot çıkar), kaybolan
yavru (limanda anne yardım ister; yosun öbekleri kıskaçla aralanır, yavru bulununca denizaltıyı izler; yarı derinlikteki
2-3 anneden kendi türüne götürülür) ve batık sandık (yengeç; kum yığınları kazılır, kaldırma balonu bağlanır, balona
basılı tutunca şişer, sandık yükselip açılır) ve mercan bahçesi (denizatı; kil saksılardaki yavru mercanlar aynı
renkteki yuvalara sürüklenir, her rengin kendi biçimi var; yanlış yuvadan geri döner; bahçe dolunca renklenir, balıklar
gelir; bu görevde görev yerinin kayası yok: `deniz.garden`). Bazı dalışlar iki görevlidir (`DOUBLE_PAIRS`: ağ + çöp, sandık + çöp;
iki alet de takılır, kol sıradaki işe göre makas / kıskaç olur, görevler aynı yerde sırayla yapılır). Yüzeydeki
şamandıradan aşağı renkli ipler iner (`BUOY_COLORS`): balondaki renkteki ip görev yerine gider; ikinci ip (`ropes` 2)
öbür yana, oraya gidilince bir sürpriz çıkar (`SURPRISES`: inci, amfora, şişe, yıldız; ceza yok, görev sürer). Görev yeri sağda ya da solda
olabilir (`side`; görev yerindeki her şey aynalanır). Canlı teşekkür eder,
denizaltı yüzeye çıkar, sıradaki görev limanda başlar. Günler (`DAYS`, 12): her gün 3 dalış, kaptan bütün gün
aynı, o günün yeni görevi ilk dalış; 1. gün alet seçimi yok, 2. günden raf, 4. günden iki ip, 7. günden akıntı (ok
biçimli kabarcıklar; yalnızca sürerken denizaltıyı yana iter), 9. günden iki görevli dalışlar. Gün sonunda kaptan
iskelede dans eder, üstteki yıldız dolar; 12. günden sonra `OyunBitti` (karakter `kart_kaptan.svg`), sonsuz dalış
(`ENDLESS_LEVEL`). Geliştiricide F9 o günü bitirir. Her dalışta yarı derinlikte bir canlı yanından geçer (önce albümde
olmayanlar); ona dokununca flaş patlar, fotoğrafı keşif albümüne girer (`ALBUM`, 12 canlı; limanda sağ alttaki
fotoğraf makinesi düğmesi açar, çekilmemişler gölge, fotoğrafa dokununca canlı zıplar ve ses çıkarır). Biten her
görevin hatırası (`KEEPSAKES`: salyangoz kabuğu, deniz camı, inci, kum doları, oyuncak top, mercan dalı) limanın
gökyüzündeki kabuk ipine asılır (son 8). Görev balonu (resimle) ne yapılacağını gösterir; dalınca
köşeye küçülür.

Deniz dibi her dalışta farklıdır: 5 tema (`REALMS`: resif, yosun ormanı, kalıntılar, batık gemi, ışıltılı derinlik;
su / kum rengi, bitkiler, mercanlar, kayalar, büyük simge), bir günün üç dalışı ayrı temada; dizilim `seed`'den üretilir.
Bitkiler sallanır ve denizaltı geçerken eğilir.

## Dosyalar

- `hayvan_denizaltisi.tscn` / `.gd` — ana sahne ve akış (ekranlar `dock` / `sea`; durumlar TRANSITION / PLAYING /
  CELEBRATING; `run_id` ile iptal edilen beklemeler; `camera` = dünyanın aşağı kayması).
- `ayarlar.gd` — bütün sayılar: hayvanlar, canlılar, görevler (`MISSIONS`, `MISSION_ORDER`), adım türleri (`Kind`),
  hız / yakınlık sabitleri, `layout()` (ekran düzeni; tasarım alanına göre) ve `problems()` (tablo denetimi).
- `gorev.gd` — bir görevin rastgele örneği (`make`; `realm`, `seed`, `surprise` dahil), günün dalışları (`make_day`), adımları (`steps`), denetimi (`problems`).
- `yildizlar.gd` — üstteki gün yıldızları ve günün dalış noktaları.
- `album.gd` — keşif albümü (düğme ve sayfa), `kabuk_rafi.gd` — limandaki kabuk ipi.
- `dip.gd` (`Seabed`; + `dip.gdshader`: sallanma, eğilme, solgunluk, uzaklık sisi) — katmanlı deniz dibi: uzak tepeler,
  arka sıra (büyük simge, aksesuarlar), kum, ön kümeler, kenarlarda koyu ön yapraklar. `build()`; `clear` = görev
  nesnelerinin önünde boş kalan aralıklar (ana sahnede `_clear_ranges`); `Bag` aynı süsün art arda gelmesini önler.
- `deniz.gd` (gökyüzü, güneş, bulutlar, adalar, su, iskele, uzak balık sürüleri; dip `seabed`'dedir; `follow()`:
  paralaks ve bitkilerin denizaltına tepkisi; `front`: dalga şeridi; `obstacles()`: çarpılan kayalar;
  `bloom` / `fish`: görev yerindeki mercanların rengi ve balık sürüsü; `ropes`: şamandıra ipleri, `surprise` / `shell`: sürpriz), `denizalti.gd` (gövde, lomboz
  içinde kaptan, kıskaçlı kol: `reach`, `fetch` (alıp sepete koyar); `tool`: takılı alet, `lantern_on` / `beam_dir` /
  `in_beam`: fener; parmakla sürüş: `steering` / `target` / `bounds`), `ag.gd` (düğümlü ağ),
  `canli.gd` (kurtarılan canlı), `copler.gd` (dipteki çöpler; kıskaçta taşınır), `aletler.gd` (iskeledeki alet rafı), `karanlik.gd` (loş derinlik
  örtüsü; gölgelendirici, fener ışığı ve denizaltının halesi örtüyü deler), `isiltilar.gd` (mağaradaki parlak yavru
  balıklar), `yosunlar.gd` (yavrunun saklandığı yosun öbekleri), `sandik.gd` (kumdaki sandık, kaldırma balonu), `mercanlar.gd` (mercan bahçesi: yuvalar ve saksılı yavrular), `hayvan.gd` (kaptan; cam başlık), `gorev_balonu.gd`, `dalis_dugmesi.gd` (simit),
  `efektler.gd` (yıldız, kalp, kabarcık), `sesler.gd` (+ `sesler/ses_uret.py`).
- Görseller: `gorseller/svg_uret.py` (hayvanlar Hayvan İtfaiyesi'nden kopya; canlılar ve görev resimleri burada);
  `gorseller/dip_uret.py` deniz dibinin, limanın ufkunun ve sürprizlerin görselleri (`gorseller/dip/`, 2x + mipmap içe
  aktar). Yeni süs: betiğe çizim, `REALMS`'te ilgili listeye adı.
- Test: `testler/tablo_testi.gd` (headless; tablo, 12 günün ve sonsuz dalışın üretimi, 7 ekran oranında çentikli /
  çentiksiz yerleşim, görev yeri iki yanda) ve `testler/oynanis_testi.gd` (pencereli; altı görev türü ve iki görevli dalışlar baştan sona, şamandıra ipleri ve sürpriz, alet rafı, kayaya çarpma, yanlış hareketler, geri düğmesi).

## Kayıt

`user://hayvan_denizaltisi.cfg`: `[ilerleme] gun` (0'dan; sonsuz dalışta yazılmaz), `[album] <canlı> = true`,
`[raf] kabuklar` (hatıraların görev adları; albüm ve ip sonsuz dalışta da yazılır).
Test (`oynanis_testi.gd`) 5. günden başlar (kaydı yedekler, sonunda geri yazar).
