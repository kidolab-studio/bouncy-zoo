# Hayvan Spor Şenliği SVG üreticisi (sadece Python standart kütüphanesi).
# Çalıştırma: py svg_uret.py   (bu klasöre ve alt klasörlerine yazar)
# Stil ve yardımcılar Hayvanları Besle'nin svg_uret.py'sinden (oradan içe aktarılır, o dosyaya dokunulmaz):
# koyu mor kalın hat, radyal gradyanlı parlak dolgular, beyaz parıltılar.
#
# - hayvanlar/<ad>_govde.svg, <ad>_kafa.svg: Hayvanları Besle'deki çizimler (256 tuval; göz ve ağız yok, onları
#   hayvan_yuzu.gd çizer). Yüz yerleri FACES (Besle) ile aynı.
# - yuz_<ad>.svg: soyunma odasındaki hayvan düğmelerinde gülen yüz (256 tuval; Besle'nin kafa çizimi + Hayvan
#   Postacısı'nın happy_face'i: kapalı yay gözler, pembe yanaklar, gülen ağız).
# - yildiz.svg, isilti.svg, kalp.svg Hayvanları Besle'den kopya.
# Pist, kum havuzu, tribün, kürsü ve madalya kodla çizilir (dallar/uzun_atlama.gd, kursu.gd, madalya.gd).

import importlib.util
import os

HERE = os.path.dirname(os.path.abspath(__file__))
GAMES = os.path.join(HERE, "..", "..")

_spec = importlib.util.spec_from_file_location("besle_svg", os.path.join(GAMES, "hayvan_besle", "gorseller", "svg_uret.py"))
besle = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(besle)
_spec = importlib.util.spec_from_file_location("posta_svg", os.path.join(GAMES, "hayvan_postacisi", "gorseller", "svg_uret.py"))
posta = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(posta)


def write(name: str, w: float, h: float, body: str, defs: str = "") -> None:
    besle.HERE = HERE
    besle.write(name, w, h, body, defs)


def copy(src: str, name: str) -> None:
    with open(os.path.join(GAMES, src), encoding="utf-8") as f:
        text = f.read()
    with open(os.path.join(HERE, name), "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print(name)


def animals() -> None:
    os.makedirs(os.path.join(HERE, "hayvanlar"), exist_ok=True)
    for name, draw in besle.ANIMALS.items():
        bd, b, hd, h = draw()
        write(f"hayvanlar/{name}_govde.svg", 256, 256, b, bd)
        write(f"hayvanlar/{name}_kafa.svg", 256, 256, h, hd)


def faces() -> None:
    for name, draw in besle.ANIMALS.items():
        bd, b, hd, h = draw()
        write(f"yuz_{name}.svg", 256, 256, h + posta.happy_face(name), hd + besle.EYE_DEFS)


if __name__ == "__main__":
    animals()
    faces()
    for name in ("yildiz.svg", "isilti.svg", "kalp.svg"):
        copy(os.path.join("hayvan_besle", "gorseller", name), name)
