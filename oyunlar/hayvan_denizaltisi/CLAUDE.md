# Hayvan Denizaltısı (premium)

Sahibi: **mem1nce**. Plan: `ROADMAP.md` 16. bölüm.

Kaptan hayvan limanda iskeleden denizaltıya biner (sürükle-bırak), dalış simidine dokununca denizaltı dalar. Parmağın
tutulduğu yere denizaltı süzülür (parmakla sürüş; kayalara, dibe, yüzeye değince seker); görev yerine varınca park
eder. Görevler: ağa takılmış kaplumbağa (düğümlere dokun, kıskaç keser; ağ dibe düşünce yığına dokun, kıskaç sepete
alır) ve deniz temizliği (yunus yavrusu; dipteki çöplere dokun, kıskaç tek tek sepete koyar; sonunda solgun mercanlar
renklenir, balık sürüsü gelir). Canlı teşekkür eder,
denizaltı yüzeye çıkar, sıradaki görev limanda başlar. Görev balonu (resimle) ne yapılacağını gösterir; dalınca
köşeye küçülür.

## Dosyalar

- `hayvan_denizaltisi.tscn` / `.gd` — ana sahne ve akış (ekranlar `dock` / `sea`; durumlar TRANSITION / PLAYING /
  CELEBRATING; `run_id` ile iptal edilen beklemeler; `camera` = dünyanın aşağı kayması).
- `ayarlar.gd` — bütün sayılar: hayvanlar, canlılar, görevler (`MISSIONS`, `MISSION_ORDER`), adım türleri (`Kind`),
  hız / yakınlık sabitleri, `layout()` (ekran düzeni; tasarım alanına göre) ve `problems()` (tablo denetimi).
- `gorev.gd` — bir görevin rastgele örneği (`make`), adımları (`steps`), denetimi (`problems`).
- `deniz.gd` (gökyüzü, su, iskele, dip, kayalar, yosunlar; `front`: dalga şeridi; `obstacles()`: çarpılan kayalar;
  `bloom` / `fish`: görev yerindeki mercanların rengi ve balık sürüsü), `denizalti.gd` (gövde, lomboz
  içinde kaptan, kıskaçlı kol: `reach`, `fetch` (alıp sepete koyar); parmakla sürüş: `steering` / `target` / `bounds`), `ag.gd` (düğümlü ağ),
  `canli.gd` (kurtarılan canlı), `copler.gd` (dipteki çöpler; kıskaçta taşınır), `hayvan.gd` (kaptan; cam başlık), `gorev_balonu.gd`, `dalis_dugmesi.gd` (simit),
  `efektler.gd` (yıldız, kalp, kabarcık), `sesler.gd` (+ `sesler/ses_uret.py`).
- Görseller: `gorseller/svg_uret.py` (hayvanlar Hayvan İtfaiyesi'nden kopya; canlılar ve görev resimleri burada).
- Test: `testler/oynanis_testi.gd` (pencereli; iki görev türü de baştan sona, kayaya çarpma, yanlış hareketler, geri düğmesi).

## Kayıt

`user://hayvan_denizaltisi.cfg` (gün, albüm; 5. adımda gelir).
