# Hayvan Pastanesi SVG üreticisi (sadece Python standart kütüphanesi).
# Çalıştırma: python svg_uret.py   (bu klasöre ve alt klasörlerine yazar)
# Stil ve yardımcılar Hayvanları Besle'nin svg_uret.py'sinden (oradan içe aktarılır, o dosyaya dokunulmaz):
# koyu mor kalın hat, radyal gradyanlı parlak dolgular, beyaz parıltılar.
#
# - hayvanlar/<ad>_govde.svg, <ad>_kafa.svg: Hayvanları Besle'deki çizimler (256 tuval; göz ve ağız yok, onları
#   musteri_yuzu.gd çizer). Yüz yerleri FACES (Besle) ile aynı.
# - Aletler (raf simgesi ve parmaktaki alet aynı görsel): un (un dolu ölçü kabı), kasik (tahta kaşık), oklava,
#   kalip_<şekil> (kurabiye kalıpları; şekiller SHAPES, urun.gd shape_points ile aynı formüller), sir_<renk>
#   (ucunda renkli sır olan spatula; renkler COLORS, ayarlar.gd COLORS ile aynı), serpme (renkli şeker serpme kabı).
#   Çapraz duran aletler yatay çizilip -45° döndürülür (ucu sol altta). Her aletin etki ettiği uç noktası
#   (görselin genişlik / yüksekliğine oranı) ayarlar.gd TOOLS "tip" ile aynı: çalıştırınca TIPS yazdırılır.
#   Cupcake ve pasta: kepce (kek hamuru dolu kepçe), krema_<renk> (krema torbası), kat_<adet> (1-3 kat pasta;
#   kat seçiminde), mum.
# - Süsler (rafta ve ürünün üstünde aynı görsel): seker_yildiz, seker_kalp, cikolata, cilek.
# - kart_asci.svg: final ekranı karakteri ve ileride menü kapağının ortası (aşçı şapkalı, cupcake tutan mutlu ayı).
# yildiz.svg, isilti.svg, kalp.svg Hayvanları Besle'den, album.svg (albüm düğmesi) Hayvan Doktoru'ndan kopya.

import importlib.util
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
GAMES = os.path.join(HERE, "..", "..")

_spec = importlib.util.spec_from_file_location("besle_svg", os.path.join(GAMES, "hayvan_besle", "gorseller", "svg_uret.py"))
besle = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(besle)

OUT = besle.OUT
st, shine, radial, linear = besle.st, besle.shine, besle.radial, besle.linear

# Sır renkleri: ayarlar.gd COLORS ile aynı (açık, ana, koyu)
COLORS = {
    "pembe": ("#FFD3E6", "#FF8FC0", "#E2659F"),
    "sari": ("#FFF3B8", "#FFD84D", "#E8B526"),
    "mavi": ("#D6EEFF", "#7CC8FF", "#4C9FE0"),
    "yesil": ("#DDF7D2", "#8EE07A", "#5CB84C"),
    "mor": ("#E9DCFF", "#B98CFF", "#8A60E0"),
    "cikolata": ("#C99A78", "#8B5A3C", "#653D26"),
}
SHAPES = ["daire", "kalp", "yildiz", "kare", "cicek", "ayi"]

# Aletlerin uç noktası (genişliğe / yüksekliğe oran); ayarlar.gd TOOLS "tip" ile aynı
TIPS = {}


def write(name: str, w: float, h: float, body: str, defs: str = "") -> None:
    besle.HERE = HERE
    besle.write(name, w, h, body, defs)


def copy(src: str, name: str) -> None:
    with open(os.path.join(GAMES, src), encoding="utf-8") as f:
        text = f.read()
    with open(os.path.join(HERE, name), "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print(name)


def diagonal(name: str, g: str, tip_x: float, defs: str = "", size: float = 220) -> None:
    # Yatay çizilmiş aleti (ucu solda, tip_x'te, y = size / 2) -45° döndürüp yazar; ucu sol alta gelir
    c = size / 2
    dx = tip_x - c
    tx, ty = c + dx * math.cos(math.radians(45)), c - dx * math.sin(math.radians(45))
    TIPS[name] = (tx / size, ty / size)
    write(f"{name}.svg", size, size, f'  <g transform="rotate(-45 {c:g} {c:g})">\n{g}  </g>\n', defs)


def path(points: list) -> str:
    return "M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in points) + " Z"


# --- Şekiller (urun.gd shape_points ile aynı; birim yarıçap, y aşağı) ---

def shape_points(name: str) -> list:
    pts = []
    if name == "daire":
        for k in range(64):
            a = math.tau * k / 64
            pts.append((math.cos(a), math.sin(a)))
    elif name == "kalp":
        for k in range(72):
            t = math.tau * k / 72
            x = 16 * math.sin(t) ** 3
            y = -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
            pts.append((x / 16, (y - 2.5) / 16))
    elif name == "yildiz":
        for k in range(10):
            a = -math.pi / 2 + math.pi * k / 5
            r = 1.0 if k % 2 == 0 else 0.5
            pts.append((r * math.cos(a), r * math.sin(a)))
    elif name == "kare":
        for k in range(64):
            a = math.tau * k / 64
            c, s = math.cos(a), math.sin(a)
            pts.append((0.88 * math.copysign(abs(c) ** 0.5, c), 0.88 * math.copysign(abs(s) ** 0.5, s)))
    elif name == "cicek":
        circles = [((0.0, 0.0), 0.5)] + [((0.56 * math.cos(-math.pi / 2 + math.tau * k / 6), 0.56 * math.sin(-math.pi / 2 + math.tau * k / 6)), 0.4) for k in range(6)]
        pts = union_points(circles)
    elif name == "ayi":
        pts = union_points([((0.0, 0.1), 0.78), ((-0.6, -0.6), 0.32), ((0.6, -0.6), 0.32)])
    return pts


def union_points(circles: list) -> list:
    # Merkezden çıkan her ışında dairelerin en uzak kesişimi (merkez her dairenin birleşiminin içinde)
    pts = []
    for k in range(120):
        a = math.tau * k / 120
        d = (math.cos(a), math.sin(a))
        best = 0.0
        for (cx, cy), r in circles:
            b = d[0] * cx + d[1] * cy
            disc = b * b - (cx * cx + cy * cy) + r * r
            if disc >= 0:
                best = max(best, b + math.sqrt(disc))
        pts.append((d[0] * best, d[1] * best))
    return pts


# --- Hayvanlar (Besle'deki çizimler) ---

def animals() -> None:
    for name, draw in besle.ANIMALS.items():
        bd, b, hd, h = draw()
        write(f"hayvanlar/{name}_govde.svg", 256, 256, b, bd)
        write(f"hayvanlar/{name}_kafa.svg", 256, 256, h, hd)


# --- Aletler ---

def flour() -> None:
    # Un kabı (200x180): mavi ölçü kabı, içinde tepeleme beyaz un, sağda sap; ucu (unun döküldüğü ağız) sol üstte
    defs = linear("kap", [(0, "#BFE4FF"), (1, "#6FB6F0")]) + radial("un", [(0, "#FFFFFF"), (0.7, "#FFFDF6"), (1, "#E8E0CC")])
    body = f'  <path d="M146 78 Q190 78 190 110 Q190 142 146 142" fill="none" stroke="{OUT}" stroke-width="22" stroke-linecap="round"/>\n'
    body += '  <path d="M146 78 Q190 78 190 110 Q190 142 146 142" fill="none" stroke="#6FB6F0" stroke-width="10" stroke-linecap="round"/>\n'
    body += f'  <path d="M28 66 Q90 30 158 62 Q160 70 156 74 Q90 52 32 80 Q24 74 28 66 Z" fill="url(#un)" {st(6)}/>\n'
    body += f'  <path d="M30 70 H158 L146 160 Q90 172 42 160 Z" fill="url(#kap)" {st()}/>\n'
    body += f'  <path d="M40 70 Q60 50 86 54 Q104 40 124 52 Q146 48 156 70 Z" fill="url(#un)" {st(6)}/>\n'
    for k in range(3):
        y = 96 + k * 20
        body += f'  <path d="M{120 - k * 2} {y} H{138 - k * 2}" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round" opacity="0.85"/>\n'
    body += shine(52, 104, 7, 22, 6, 0.6)
    TIPS["un"] = (32 / 200, 68 / 180)
    write("un.svg", 200, 180, body, defs)


def spoon() -> None:
    # Tahta kaşık (çapraz): uzun sap, ucunda yuvarlak kaşık
    defs = linear("tahta", [(0, "#F7CF94"), (1, "#C98B4E")])
    g = f'    <path d="M88 104 L200 100 Q210 100 210 110 Q210 120 200 120 L88 116 Z" fill="url(#tahta)" {st(6)}/>\n'
    g += f'    <ellipse cx="56" cy="110" rx="40" ry="28" fill="url(#tahta)" {st()}/>\n'
    g += '    <ellipse cx="54" cy="110" rx="27" ry="17" fill="#E0A866" opacity="0.8"/>\n'
    g += '    <ellipse cx="44" cy="103" rx="10" ry="4" fill="#FFFFFF" opacity="0.6"/>\n'
    g += '    <path d="M130 106 H180" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round" opacity="0.45"/>\n'
    diagonal("kasik", g, 56, defs)


def rolling_pin() -> None:
    # Oklava (280x90): ortada uzun tahta silindir, iki yanda kırmızı tutamaklar; uç ortada
    defs = linear("oklava", [(0, "#FBE0B4"), (0.5, "#E8B26E"), (1, "#C98B4E")]) + linear("tutamak", [(0, "#FF9AA8"), (1, "#E0456A")])
    body = ""
    for x in (12, 228):
        body += f'  <rect x="{x}" y="33" width="40" height="24" rx="12" fill="url(#tutamak)" {st(6)}/>\n'
    body += f'  <rect x="48" y="14" width="184" height="62" rx="28" fill="url(#oklava)" {st()}/>\n'
    body += '  <path d="M66 28 H214" stroke="#FFFFFF" stroke-width="6" stroke-linecap="round" opacity="0.6"/>\n'
    body += '  <path d="M80 62 H200" stroke="#B87A40" stroke-width="3" stroke-linecap="round" opacity="0.5"/>\n'
    TIPS["oklava"] = (0.5, 0.5)
    write("oklava.svg", 280, 90, body, defs)


def cutter(name: str) -> None:
    # Kurabiye kalıbı (200x200): şeklin gümüş kenarı (kalın), içi açık pembe; uç ortada
    pts = [(100 + 74 * x, 100 + 74 * y) for x, y in shape_points(name)]
    d = path(pts)
    defs = linear("gumus", [(0, "#FFFFFF"), (0.5, "#D3E2F2"), (1, "#8EA8CC")])
    body = f'  <path d="{d}" fill="#FFF0F6" fill-opacity="0.75" stroke="{OUT}" stroke-width="26" stroke-linejoin="round"/>\n'
    body += f'  <path d="{d}" fill="none" stroke="url(#gumus)" stroke-width="13" stroke-linejoin="round"/>\n'
    body += f'  <path d="{d}" fill="none" stroke="#FFFFFF" stroke-width="3" stroke-linejoin="round" opacity="0.8" transform="translate(-2 -2)"/>\n'
    TIPS[f"kalip_{name}"] = (0.5, 0.5)
    write(f"kalip_{name}.svg", 200, 200, body, defs)


def spatula(name: str, colors: tuple) -> None:
    # Sır spatulası (çapraz): kısa pastel sap, geniş gümüş ağız; ağzın büyük kısmı renkli sırla kaplı (renk uzaktan
    # da seçilsin)
    light, base, darker = colors
    defs = linear("gumus", [(0, "#FFFFFF"), (0.5, "#D3E2F2"), (1, "#8EA8CC")]) + radial("sir", [(0, light), (0.55, base), (1, darker)])
    g = f'    <path d="M150 98 L202 96 Q212 96 212 110 Q212 124 202 124 L150 122 Z" fill="#FFFFFF" {st(6)}/>\n'
    g += f'    <path d="M150 98 L202 96 Q212 96 212 110 Q212 124 202 124 L150 122 Z" fill="{base}" opacity="0.5"/>\n'
    g += f'    <path d="M30 82 Q14 110 30 138 L150 126 L150 94 Z" fill="url(#gumus)" {st(6)}/>\n'
    g += f'    <path d="M14 108 Q12 70 52 72 Q84 64 108 82 Q130 96 122 118 Q114 146 76 146 Q46 152 26 136 Q12 126 14 108 Z" fill="url(#sir)" {st(6)}/>\n'
    g += f'    <path d="M104 92 Q116 104 108 116" fill="none" stroke="{darker}" stroke-width="4" stroke-linecap="round" opacity="0.6"/>\n'
    g += '    <ellipse cx="44" cy="92" rx="16" ry="7" fill="#FFFFFF" opacity="0.75"/>\n'
    diagonal(f"sir_{name}", g, 40, defs)


def shaker() -> None:
    # Şeker serpme kabı (160x200): ters duran cam kavanoz, içinde renkli şekerler, altta delikli pembe kapak (uç)
    defs = linear("cam", [(0, "#FFFFFF"), (1, "#E2F1FC")], 1, 0)
    body = f'  <rect x="34" y="16" width="92" height="132" rx="26" fill="url(#cam)" {st()}/>\n'
    colors = ["#FF5A6E", "#FFD23F", "#5CC95C", "#4FA8FF", "#A66BFF", "#FF9F40"]
    k = 0
    for row in range(5):
        for col in range(4):
            x = 50 + col * 19 + (row % 2) * 8
            y = 60 + row * 17
            a = (k * 47) % 180
            body += f'  <rect x="{x - 7}" y="{y - 3}" width="14" height="6" rx="3" fill="{colors[k % 6]}" transform="rotate({a} {x} {y})"/>\n'
            k += 1
    body += f'  <rect x="28" y="140" width="104" height="44" rx="14" fill="#FF8FC0" {st()}/>\n'
    for x in (58, 80, 102):
        body += f'  <circle cx="{x}" cy="176" r="4" fill="{OUT}"/>\n'
    body += shine(50, 40, 6, 16, 0, 0.8)
    TIPS["serpme"] = (0.5, 184 / 200)
    write("serpme.svg", 160, 200, body, defs)


# --- Süsler ---

def candy_star() -> None:
    # Yıldız şeker (120x120): sarı, parlak
    defs = radial("seker", [(0, "#FFF6B0"), (0.6, "#FFD23F"), (1, "#E8A21E")])
    pts = []
    for k in range(10):
        a = -math.pi / 2 + math.pi * k / 5
        r = 48 if k % 2 == 0 else 22
        pts.append((60 + r * math.cos(a), 62 + r * math.sin(a)))
    body = f'  <path d="{path(pts)}" fill="url(#seker)" {st(6)}/>\n'
    body += shine(50, 50, 8, 4, -30, 0.9)
    write("seker_yildiz.svg", 120, 120, body, defs)


def candy_heart() -> None:
    # Kalp şeker (120x120): kırmızı-pembe
    defs = radial("kalp_s", [(0, "#FFB3C9"), (0.6, "#FF4D7A"), (1, "#D92E5C")])
    pts = [(60 + 46 * x, 62 + 46 * y) for x, y in shape_points("kalp")]
    body = f'  <path d="{path(pts)}" fill="url(#kalp_s)" {st(6)}/>\n'
    body += shine(42, 44, 9, 5, -35, 0.9)
    write("seker_kalp.svg", 120, 120, body, defs)


def chocolate() -> None:
    # Çikolata damlası (120x120): koyu kahve, sivri tepeli
    defs = radial("cik", [(0, "#B98462"), (0.6, "#7A4A2E"), (1, "#552F1A")])
    body = f'  <path d="M60 14 Q66 40 92 64 Q108 84 92 100 Q78 110 60 110 Q42 110 28 100 Q12 84 28 64 Q54 40 60 14 Z" fill="url(#cik)" {st(6)}/>\n'
    body += shine(46, 70, 7, 12, 20, 0.6)
    write("cikolata.svg", 120, 120, body, defs)


def strawberry() -> None:
    # Çilek (120x120): kırmızı, sarı çekirdekler, yeşil yapraklar
    defs = radial("cilek", [(0, "#FF9AA8"), (0.6, "#FF3F5E"), (1, "#C92442")])
    body = f'  <path d="M60 110 Q26 90 22 58 Q22 34 44 32 Q60 30 60 38 Q60 30 76 32 Q98 34 98 58 Q94 90 60 110 Z" fill="url(#cilek)" {st(6)}/>\n'
    for x, y in ((44, 54), (60, 50), (76, 54), (50, 72), (70, 72), (60, 90), (36, 66), (84, 66)):
        body += f'  <ellipse cx="{x}" cy="{y}" rx="2.5" ry="4" fill="#FFE27A"/>\n'
    body += f'  <path d="M36 32 Q46 16 60 30 Q74 16 84 32 Q72 44 60 36 Q48 44 36 32 Z" fill="#5CC95C" {st(5)}/>\n'
    body += f'  <path d="M60 30 Q60 18 66 10" fill="none" {st(5)}/>\n'
    body += shine(40, 52, 6, 10, 20, 0.6)
    write("cilek.svg", 120, 120, body, defs)


# --- Cupcake ve pasta aletleri ---

def ladle() -> None:
    # Kepçe (çapraz): tahta sap, ucunda içi kek hamuru dolu yuvarlak kepçe
    defs = linear("tahta", [(0, "#F7CF94"), (1, "#C98B4E")]) + linear("gumus", [(0, "#FFFFFF"), (0.5, "#D3E2F2"), (1, "#8EA8CC")])
    defs += radial("hamur", [(0, "#FFF4D6"), (0.7, "#F8DFA6"), (1, "#E8C27A")])
    g = f'    <path d="M96 104 L200 100 Q210 100 210 110 Q210 120 200 120 L96 116 Z" fill="url(#tahta)" {st(6)}/>\n'
    g += f'    <path d="M14 104 Q14 146 56 146 Q98 146 98 104 Z" fill="url(#gumus)" {st()}/>\n'
    g += f'    <ellipse cx="56" cy="104" rx="42" ry="14" fill="url(#hamur)" {st(5)}/>\n'
    g += '    <ellipse cx="44" cy="100" rx="12" ry="4" fill="#FFFFFF" opacity="0.8"/>\n'
    diagonal("kepce", g, 30, defs)


def piping_bag(name: str, colors: tuple) -> None:
    # Krema torbası (çapraz): beyaz bez torba, içi renkli krema görünür, ucunda gümüş yıldız uç ve çıkan krema
    light, base, darker = colors
    defs = radial("krema", [(0, light), (0.6, base), (1, darker)]) + linear("gumus", [(0, "#FFFFFF"), (0.5, "#D3E2F2"), (1, "#8EA8CC")])
    g = f'    <path d="M58 104 L176 70 Q206 74 206 110 Q206 146 176 150 L58 116 Z" fill="#FFFFFF" {st()}/>\n'
    g += f'    <path d="M70 106 L172 80 Q194 86 194 110 Q194 134 172 140 L70 114 Z" fill="url(#krema)" opacity="0.92"/>\n'
    g += f'    <path d="M196 92 Q214 110 196 128" fill="none" {st(6)}/>\n'
    g += f'    <path d="M30 104 L60 98 L60 122 L30 116 Z" fill="url(#gumus)" {st(5)}/>\n'
    g += f'    <path d="M36 102 V118 M44 101 V119 M52 99 V121" stroke="{OUT}" stroke-width="2.5" opacity="0.4"/>\n'
    g += f'    <path d="M12 110 Q14 98 24 100 Q32 104 30 110 Q32 118 24 120 Q14 122 12 110 Z" fill="url(#krema)" {st(4)}/>\n'
    g += '    <path d="M120 90 Q150 84 176 86" fill="none" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round" opacity="0.6"/>\n'
    diagonal(f"krema_{name}", g, 16, defs)


def layers(count: int) -> None:
    # Pasta katı simgesi (200x200): üst üste count kat pandispanya (kremalı ara katlar); seçimde adet
    defs = linear("kek", [(0, "#FBE3B4"), (1, "#E6B56E")], 1, 0)
    body = ""
    h = 40
    w = 160
    bottom = 112 + count * h / 2
    for k in range(count):
        y = bottom - (k + 1) * h
        body += f'  <rect x="{100 - w / 2:g}" y="{y:g}" width="{w:g}" height="{h:g}" rx="10" fill="url(#kek)" {st(6)}/>\n'
        body += f'  <path d="M{100 - w / 2 + 8:g} {y + h / 2:g} H{100 + w / 2 - 8:g}" stroke="#FFFFFF" stroke-width="6" stroke-linecap="round" opacity="0.9"/>\n'
    top = bottom - count * h
    body += f'  <ellipse cx="100" cy="{top:g}" rx="{w / 2:g}" ry="14" fill="#FFF0D0" {st(6)}/>\n'
    body += f'  <ellipse cx="100" cy="{bottom + 6:g}" rx="{w / 2 + 14:g}" ry="12" fill="#FFFFFF" {st(6)}/>\n'
    TIPS[f"kat_{count}"] = (0.5, 0.5)
    write(f"kat_{count}.svg", 200, 200, body, defs)


def candle() -> None:
    # Mum (100x220): pembe-beyaz çizgili ince mum, üstünde turuncu alev; uç (pastaya giren dip) altta
    defs = radial("alev", [(0, "#FFF6B0"), (0.5, "#FFC93D"), (1, "#FF7A3D")], 0.5, 0.6, 0.6)
    body = f'  <rect x="38" y="70" width="24" height="140" rx="8" fill="#FFFFFF" {st(6)}/>\n'
    for k in range(5):
        y = 82 + k * 26
        body += f'  <path d="M40 {y + 12} L60 {y}" stroke="#FF8FC0" stroke-width="8" stroke-linecap="round"/>\n'
    body += f'  <path d="M50 70 V58" {st(4)}/>\n'
    body += f'  <path d="M50 10 Q70 34 66 48 Q62 62 50 62 Q38 62 34 48 Q30 34 50 10 Z" fill="url(#alev)" {st(5)}/>\n'
    TIPS["mum"] = (0.5, 205 / 220)
    write("mum.svg", 100, 220, body, defs)


# --- Final ekranı karakteri ---

def happy_face(name: str) -> str:
    # Mutlu yüz (256 tuval): kapalı yay gözler, pembe yanaklar, açık gülen ağız; FACES'ten (Hayvan Doktoru'ndaki gibi)
    f = besle.FACES[name]
    y, dx, rx, ry = f["eye"]
    face = ""
    for x in (128 - dx, 128 + dx):
        face += f'  <path d="M{x - rx} {y + 4} Q{x} {y - ry - 2} {x + rx} {y + 4}" fill="none" {st(6)}/>\n'
    cy, cdx = f["cheek"]
    face += "".join(f'  <ellipse cx="{x:g}" cy="{cy:g}" rx="17" ry="10" fill="url(#yanak)"/>\n' for x in (128 - cdx, 128 + cdx))
    my, mw = f["mouth"]
    k = mw / 13.0
    face += (f'  <path d="M{128 - 16 * k:.1f} {my} Q128 {my - 3} {128 + 16 * k:.1f} {my} Q{128 + 14 * k:.1f} {my + 22 * k:.1f} 128 {my + 22 * k:.1f} '
             f'Q{128 - 14 * k:.1f} {my + 22 * k:.1f} {128 - 16 * k:.1f} {my} Z" fill="#8A2A4A" {st(5)}/>\n')
    face += (f'  <path d="M{128 - 10 * k:.1f} {my + 14 * k:.1f} Q128 {my + 8 * k:.1f} {128 + 10 * k:.1f} {my + 14 * k:.1f} '
             f'Q128 {my + 21 * k:.1f} {128 - 10 * k:.1f} {my + 14 * k:.1f} Z" fill="#FF8FB0"/>\n')
    return face


def card_chef() -> None:
    # Final ekranı (ve ileride menü kartı) karakteri: aşçı şapkalı, mutlu ayı; elinde pembe kremalı cupcake
    bd, b, hd, h = besle.bear()
    head_defs = "".join(line + "\n" for line in hd.splitlines() if line and line not in bd)
    defs = bd + head_defs + besle.EYE_DEFS
    hat = f'  <rect x="92" y="56" width="72" height="26" rx="6" fill="#FFFFFF" {st(6)}/>\n'
    hat += f'  <path d="M94 60 Q70 50 78 26 Q86 6 108 16 Q118 -2 140 8 Q160 -2 170 20 Q190 30 166 60 Z" fill="#FFFFFF" {st(6)}/>\n'
    hat += '  <path d="M112 30 Q118 44 114 56 M142 28 Q138 44 142 56" fill="none" stroke="#E3ECF8" stroke-width="5" stroke-linecap="round"/>\n'
    cake = f'  <path d="M104 214 L152 214 L146 246 L110 246 Z" fill="#FF9FC0" {st(5)}/>\n'
    cake += '  <path d="M116 216 L118 244 M128 216 V244 M140 216 L138 244" stroke="#E27AA3" stroke-width="3"/>\n'
    cake += f'  <path d="M100 214 Q98 196 114 194 Q114 178 128 178 Q142 178 142 194 Q158 196 156 214 Z" fill="#FF8FC0" {st(5)}/>\n'
    cake += f'  <circle cx="128" cy="176" r="8" fill="#FF3F5E" {st(4)}/>\n'
    write("kart_asci.svg", 256, 256, b + h + happy_face("ayi") + hat + cake, defs)


if __name__ == "__main__":
    animals()
    card_chef()
    flour()
    spoon()
    ladle()
    for color, value in COLORS.items():
        piping_bag(color, value)
    for n in (1, 2, 3):
        layers(n)
    candle()
    rolling_pin()
    for shape in SHAPES:
        cutter(shape)
    for color, value in COLORS.items():
        spatula(color, value)
    shaker()
    candy_star()
    candy_heart()
    chocolate()
    strawberry()
    for name, (x, y) in TIPS.items():
        print(f"  tip {name}: Vector2({x:.4f}, {y:.4f})")
    copy("hayvan_besle/gorseller/yildiz.svg", "yildiz.svg")
    copy("hayvan_besle/gorseller/isilti.svg", "isilti.svg")
    copy("hayvan_besle/gorseller/kalp.svg", "kalp.svg")
    copy("hayvan_doktoru/gorseller/album.svg", "album.svg")
