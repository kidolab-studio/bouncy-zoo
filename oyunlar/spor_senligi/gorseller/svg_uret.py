# Hayvan Spor Şenliği SVG üreticisi (sadece Python standart kütüphanesi).
# Çalıştırma: py svg_uret.py   (bu klasöre ve alt klasörlerine yazar)
# Stil ve yardımcılar Hayvanları Besle'nin svg_uret.py'sinden (oradan içe aktarılır, o dosyaya dokunulmaz):
# koyu mor kalın hat, radyal gradyanlı parlak dolgular, beyaz parıltılar.
#
# - hayvanlar/<ad>_govde.svg, <ad>_kafa.svg: Hayvanları Besle'deki çizimler (256 tuval; göz ve ağız yok, onları
#   hayvan_yuzu.gd çizer). Yüz yerleri FACES (Besle) ile aynı.
# - yuz_<ad>.svg: soyunma odasındaki hayvan düğmelerinde gülen yüz (256 tuval; Besle'nin kafa çizimi + Hayvan
#   Postacısı'nın happy_face'i: kapalı yay gözler, pembe yanaklar, gülen ağız).
# - kart_antrenor.svg: final ekranı karakteri (ve ileride menü kapağının ortası): kanguru antrenör (açık kahve tüy,
#   krem göbek ve kese, uzun kulaklar, kırmızı kep, boynunda iple sarı düdük, büyük ayaklar ve kuyruk).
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


def coach() -> None:
    # Kanguru antrenör (256 tuval)
    st = besle.st
    defs = (besle.ten("tuy", "#D9A066") + besle.ten("gobek", "#F6DDB4") + besle.ten("kep", "#F05A5A")
            + besle.ten("duduk", "#FFD23F") + besle.EYE_DEFS + besle.SHADOW_DEF)
    b = '  <ellipse cx="128" cy="246" rx="86" ry="9" fill="url(#golge)"/>\n'
    # Kuyruk (arkada, sola kıvrılır)
    b += f'  <path d="M100 214 C60 222 34 236 18 246 C40 248 76 240 108 230 Z" fill="url(#tuy)" {st(6)}/>\n'
    # Ayaklar: uzun, öne bakan
    for x in (96, 160):
        b += f'  <ellipse cx="{x}" cy="238" rx="30" ry="11" fill="url(#tuy)" {st(6)}/>\n'
    # Gövde, göbek ve kese
    b += f'  <ellipse cx="128" cy="176" rx="52" ry="62" fill="url(#tuy)" {st()}/>\n'
    b += '  <ellipse cx="128" cy="190" rx="33" ry="42" fill="url(#gobek)"/>\n'
    b += f'  <path d="M104 200 Q128 216 152 200" fill="none" {st(4)}/>\n'
    b += besle.shine(98, 150, 12, 6)
    # Kollar: düdüğü tutar gibi göğsünde
    for x, a in ((96, 30), (160, -30)):
        b += f'  <ellipse cx="{x}" cy="164" rx="10" ry="22" transform="rotate({a} {x} 164)" fill="url(#tuy)" {st(5)}/>\n'
    # Düdük ipi ve düdük
    b += '  <path d="M108 122 Q128 158 148 122" fill="none" stroke="#F05A5A" stroke-width="4"/>\n'
    b += f'  <circle cx="128" cy="156" r="11" fill="url(#duduk)" {st(4)}/>\n'
    b += f'  <rect x="132" y="144" width="18" height="8" rx="2" fill="#FFD23F" {st(3)}/>\n'
    # Kulaklar (uzun, içleri pembe)
    for x, a in ((106, -14), (150, 14)):
        b += f'  <ellipse cx="{x}" cy="40" rx="13" ry="32" transform="rotate({a} {x} 40)" fill="url(#tuy)" {st(6)}/>\n'
        b += f'  <ellipse cx="{x}" cy="44" rx="6" ry="20" transform="rotate({a} {x} 44)" fill="#FFB3C6"/>\n'
    # Kafa, ağız bölgesi, burun
    b += f'  <ellipse cx="128" cy="88" rx="42" ry="38" fill="url(#tuy)" {st()}/>\n'
    b += '  <ellipse cx="128" cy="106" rx="24" ry="16" fill="url(#gobek)"/>\n'
    b += f'  <ellipse cx="128" cy="98" rx="8" ry="6" fill="#3B2F6B"/>\n'
    b += f'  <path d="M116 110 Q128 120 140 110" fill="none" {st(4)}/>\n'
    # Gözler ve yanaklar
    for x in (112, 144):
        b += f'  <ellipse cx="{x}" cy="82" rx="8" ry="10" fill="url(#goz)" {st(3)}/>\n'
        b += f'  <circle cx="{x - 2}" cy="78" r="3" fill="#FFFFFF"/>\n'
        b += f'  <ellipse cx="{x + (-10 if x < 128 else 10)}" cy="100" rx="9" ry="6" fill="url(#yanak)"/>\n'
    b += besle.shine(108, 64, 9, 4)
    # Kep: kubbe kulakların arasında, siper önde
    b += f'  <path d="M96 62 Q100 34 128 34 Q156 34 160 62 Z" fill="url(#kep)" {st(5)}/>\n'
    b += f'  <path d="M92 62 L164 62 Q170 70 160 72 L96 72 Q86 70 92 62 Z" fill="#C23A3A" {st(5)}/>\n'
    b += '  <circle cx="128" cy="34" r="4" fill="#C23A3A"/>\n'
    b += besle.shine(112, 44, 7, 3)
    write("kart_antrenor.svg", 256, 256, b, defs)


if __name__ == "__main__":
    animals()
    faces()
    coach()
    for name in ("yildiz.svg", "isilti.svg", "kalp.svg"):
        copy(os.path.join("hayvan_besle", "gorseller", name), name)
