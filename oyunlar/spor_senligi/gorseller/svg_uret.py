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
# - Menü kapağının parçaları (yalnızca ana_menu/svg_uret.py kullanır): kart_<hayvan>.svg (kedi, tavsan, kopek, panda:
#   Besle çizimi + mutlu yüz + renkli atlet + göğsünde altın madalya), kart_madalya.svg, kart_top.svg (basket topu),
#   kart_bayrak.svg (direkte dama desenli bitiş bayrağı).
# - yildiz.svg, isilti.svg, kalp.svg Hayvanları Besle'den kopya.
# Pist, kum havuzu, tribün, kürsü ve madalya kodla çizilir (dallar/uzun_atlama.gd, kursu.gd, madalya.gd).

import importlib.util
import math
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


KART_FORMALARI = {"kedi": "#F05A5A", "tavsan": "#A274F0", "kopek": "#4F9DF0", "panda": "#5CC24A"}


def medal_svg(cx: float, cy: float, r: float) -> str:
    st = besle.st
    out = f'  <circle cx="{cx}" cy="{cy}" r="{r}" fill="url(#altin)" {st(4)}/>\n'
    out += f'  <circle cx="{cx}" cy="{cy}" r="{r * 0.7}" fill="none" stroke="#D99A1E" stroke-width="3"/>\n'
    pts = []
    for k in range(10):
        rr = r * (0.48 if k % 2 == 0 else 0.2)
        a = -math.pi / 2 + math.pi * k / 5
        pts.append(f'{cx + math.cos(a) * rr:.1f},{cy + math.sin(a) * rr:.1f}')
    out += f'  <polygon points="{" ".join(pts)}" fill="#D99A1E"/>\n'
    out += besle.shine(cx - r * 0.35, cy - r * 0.4, r * 0.18, r * 0.09)
    return out


def card_athlete(name: str) -> None:
    # Menü kapağındaki sporcu (256 tuval): Besle çizimi, renkli atlet (gövde elipsine kırpılır), boynunda kurdeleli
    # altın madalya, mutlu yüz
    st = besle.st
    bd, b, hd, h = besle.ANIMALS[name]()
    head_defs = "".join(line + "\n" for line in hd.splitlines() if line and line not in bd)
    color = KART_FORMALARI[name]
    defs = bd + head_defs + besle.EYE_DEFS + besle.ten("altin", "#FFCC33")
    defs += '    <clipPath id="atlet"><rect x="0" y="0" width="256" height="228"/></clipPath>\n'
    shirt = f'  <ellipse cx="128" cy="210" rx="{32 if name == "kus" else 52}" ry="32" fill="{color}" clip-path="url(#atlet)" {st(5)}/>\n'
    shirt += f'  <path d="M78 222 L178 222" stroke="#FFFFFF" stroke-width="6" opacity="0.8"/>\n'
    ribbon = '  <path d="M118 216 L104 186 L114 182 L126 210 Z" fill="#FF5A7A"/>\n'
    ribbon += '  <path d="M138 216 L152 186 L142 182 L130 210 Z" fill="#D93A5E"/>\n'
    write(f"kart_{name}.svg", 256, 256, b + shirt + ribbon + medal_svg(128, 218, 16) + h + posta.happy_face(name), defs)


def card_medal() -> None:
    defs = besle.ten("altin", "#FFCC33")
    b = '  <path d="M92 30 L120 120 L136 112 L118 30 Z" fill="#FF5A7A" stroke="#3B2F6B" stroke-width="5" stroke-linejoin="round"/>\n'
    b += '  <path d="M164 30 L136 120 L120 112 L138 30 Z" fill="#D93A5E" stroke="#3B2F6B" stroke-width="5" stroke-linejoin="round"/>\n'
    b += medal_svg(128, 160, 70)
    write("kart_madalya.svg", 256, 256, b, defs)


def card_ball() -> None:
    st = besle.st
    defs = besle.ten("top", "#FF8A3D")
    b = f'  <circle cx="128" cy="128" r="100" fill="url(#top)" {st(8)}/>\n'
    for d in ('M28 128 L228 128', 'M128 28 L128 228', 'M62 54 Q100 128 62 202', 'M194 54 Q156 128 194 202'):
        b += f'  <path d="{d}" fill="none" stroke="#C45A1E" stroke-width="7" stroke-linecap="round"/>\n'
    b += besle.shine(88, 80, 22, 11)
    write("kart_top.svg", 256, 256, b, defs)


def card_flag() -> None:
    # Direkte dama desenli bitiş bayrağı; direğin dibi (60, 246)
    st = besle.st
    b = f'  <rect x="54" y="30" width="12" height="216" rx="5" fill="#FFB347" {st(5)}/>\n'
    cell = 24
    for row in range(4):
        for col in range(6):
            fill = '#FFFFFF' if (row + col) % 2 == 0 else '#3B2F6B'
            b += f'  <rect x="{66 + col * cell}" y="{36 + row * cell}" width="{cell}" height="{cell}" fill="{fill}"/>\n'
    b += f'  <rect x="66" y="36" width="{6 * cell}" height="{4 * cell}" fill="none" {st(5)}/>\n'
    b += f'  <circle cx="60" cy="28" r="12" fill="#FFCC33" {st(4)}/>\n'
    write("kart_bayrak.svg", 256, 256, b)


if __name__ == "__main__":
    animals()
    faces()
    coach()
    for name in KART_FORMALARI:
        card_athlete(name)
    card_medal()
    card_ball()
    card_flag()
    for name in ("yildiz.svg", "isilti.svg", "kalp.svg"):
        copy(os.path.join("hayvan_besle", "gorseller", name), name)
