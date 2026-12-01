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
#   kat seçiminde), mum. Tart, halka tatlı, pankek: surahi (krema sürahisi), meyve_<cilek/muz/yaban/kivi> (tart
#   deseni), recel (reçel fırçası), kalip_halka, sir_kase_<renk> (halka tatlının batırıldığı sır kasesi), spatula
#   (pankek çevirme), bal (bal kaşığı).
# - Süsler (rafta ve ürünün üstünde aynı görsel): seker_yildiz, seker_kalp, cikolata, cilek.
# - kart_asci.svg: final ekranı karakteri ve menü kapağının ortası (aşçı şapkalı, cupcake tutan mutlu ayı);
#   kart_kedi, kart_tavsan, kart_kopek, kart_panda (mutlu müşteriler) ve urun_<ürün> (bitmiş ürünler): yalnızca menü
#   kapağı için (ana_menu/svg_uret.py hayvan_pastanesi).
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


# --- Tart, halka tatlı ve pankek aletleri ---

def ring_cutter() -> None:
    # Halka kalıbı (200x200): iç içe iki gümüş daire; uç ortada
    defs = linear("gumus", [(0, "#FFFFFF"), (0.5, "#D3E2F2"), (1, "#8EA8CC")])
    body = ""
    for r, fill in ((74, "#FFF0F6"), (26, "#FFFFFF")):
        body += f'  <circle cx="100" cy="100" r="{r}" fill="{fill}" fill-opacity="0.75" stroke="{OUT}" stroke-width="26"/>\n'
        body += f'  <circle cx="100" cy="100" r="{r}" fill="none" stroke="url(#gumus)" stroke-width="13"/>\n'
    TIPS["kalip_halka"] = (0.5, 0.5)
    write("kalip_halka.svg", 200, 200, body, defs)


def glaze_bowl(name: str, colors: tuple) -> None:
    # Sır kasesi (200x170): beyaz kase, içi renkli sır dolu, kenarından damla; halka tatlı batırılır
    light, base, darker = colors
    defs = radial("sir", [(0, light), (0.6, base), (1, darker)])
    body = f'  <ellipse cx="100" cy="66" rx="86" ry="26" fill="{OUT}"/>\n'
    body += f'  <ellipse cx="100" cy="66" rx="80" ry="21" fill="url(#sir)"/>\n'
    body += f'  <path d="M14 66 Q16 150 100 154 Q184 150 186 66 Q184 92 100 94 Q16 92 14 66 Z" fill="#FFFFFF" {st()}/>\n'
    body += f'  <path d="M40 90 Q44 110 52 112 Q60 110 58 92" fill="url(#sir)" {st(4)}/>\n'
    body += f'  <path d="M30 112 Q100 132 170 112" fill="none" stroke="{base}" stroke-width="8" stroke-linecap="round" opacity="0.6"/>\n'
    body += '  <ellipse cx="74" cy="60" rx="18" ry="5" fill="#FFFFFF" opacity="0.6"/>\n'
    TIPS[f"sir_kase_{name}"] = (0.5, 0.45)
    write(f"sir_kase_{name}.svg", 200, 170, body, defs)


def custard_jug() -> None:
    # Krema sürahisi (200x190): pembe sürahi, ağzından sarı krema taşar; ucu (ağız) sol üstte
    defs = linear("surahi", [(0, "#FFD3E6"), (1, "#FF8FC0")]) + radial("krema_s", [(0, "#FFF8D8"), (1, "#FFE08A")])
    body = f'  <path d="M150 70 Q194 72 192 108 Q190 142 150 140" fill="none" stroke="{OUT}" stroke-width="22" stroke-linecap="round"/>\n'
    body += '  <path d="M150 70 Q194 72 192 108 Q190 142 150 140" fill="none" stroke="#FF8FC0" stroke-width="10" stroke-linecap="round"/>\n'
    body += f'  <path d="M24 52 L56 60 L160 56 L150 170 Q100 184 54 170 L44 74 Z" fill="url(#surahi)" {st()}/>\n'
    body += f'  <path d="M26 54 Q60 40 158 54 Q150 66 60 66 Q34 64 26 54 Z" fill="url(#krema_s)" {st(5)}/>\n'
    body += '  <path d="M60 100 H140 M64 130 H136" stroke="#FFFFFF" stroke-width="6" stroke-linecap="round" opacity="0.6"/>\n'
    TIPS["surahi"] = (28 / 200, 54 / 190)
    write("surahi.svg", 200, 190, body, defs)


def fruits() -> None:
    # Tart meyveleri (120x120): çilek yarısı, muz dilimi, yaban mersini, kivi dilimi
    defs = radial("cilek_y", [(0, "#FFB3BE"), (0.6, "#FF3F5E"), (1, "#C92442")])
    body = f'  <path d="M60 108 Q20 92 18 56 Q18 26 60 24 Q102 26 102 56 Q100 92 60 108 Z" fill="url(#cilek_y)" {st(6)}/>\n'
    body += '  <path d="M60 40 Q42 60 60 92 Q78 60 60 40 Z" fill="#FFD6DC" opacity="0.9"/>\n'
    for x, y in ((40, 50), (80, 50), (36, 72), (84, 72), (60, 100)):
        body += f'  <ellipse cx="{x}" cy="{y}" rx="2.5" ry="4" fill="#FFE27A"/>\n'
    body += f'  <path d="M42 24 Q52 8 60 22 Q68 8 78 24 Q68 32 60 26 Q52 32 42 24 Z" fill="#5CC95C" {st(4)}/>\n'
    write("meyve_cilek.svg", 120, 120, body, defs)
    defs = radial("muz", [(0, "#FFFBE0"), (0.7, "#FFF0A8"), (1, "#F3D46A")])
    body = f'  <circle cx="60" cy="60" r="46" fill="url(#muz)" {st(6)}/>\n'
    body += '  <circle cx="60" cy="60" r="36" fill="none" stroke="#F3D46A" stroke-width="3"/>\n'
    for k in range(6):
        import math
        a = math.tau * k / 6
        body += f'  <ellipse cx="{60 + 12 * math.cos(a):.1f}" cy="{60 + 12 * math.sin(a):.1f}" rx="3" ry="5" transform="rotate({k * 60 + 90} {60 + 12 * math.cos(a):.1f} {60 + 12 * math.sin(a):.1f})" fill="#B88A3A" opacity="0.7"/>\n'
    write("meyve_muz.svg", 120, 120, body, defs)
    defs = radial("mersin", [(0, "#9BB4FF"), (0.6, "#4D5FD6"), (1, "#2E3A9C")])
    body = ""
    for x, y, r in ((42, 70, 24), (78, 70, 24), (60, 40, 24)):
        body += f'  <circle cx="{x}" cy="{y}" r="{r}" fill="url(#mersin)" {st(5)}/>\n'
        body += f'  <path d="M{x - 6} {y - r + 6} L{x} {y - r + 12} L{x + 6} {y - r + 6}" fill="none" stroke="{OUT}" stroke-width="3"/>\n'
        body += f'  <circle cx="{x - 8}" cy="{y + 4}" r="5" fill="#FFFFFF" opacity="0.5"/>\n'
    write("meyve_yaban.svg", 120, 120, body, defs)
    defs = radial("kivi", [(0, "#F4FFD8"), (0.35, "#C9F07A"), (1, "#7CC23C")])
    body = f'  <circle cx="60" cy="60" r="48" fill="#8A5A34" {st(6)}/>\n'
    body += '  <circle cx="60" cy="60" r="41" fill="url(#kivi)"/>\n'
    body += '  <circle cx="60" cy="60" r="12" fill="#FBFFE8"/>\n'
    import math
    for k in range(12):
        a = math.tau * k / 12
        body += f'  <ellipse cx="{60 + 22 * math.cos(a):.1f}" cy="{60 + 22 * math.sin(a):.1f}" rx="2.2" ry="4" transform="rotate({k * 30 + 90} {60 + 22 * math.cos(a):.1f} {60 + 22 * math.sin(a):.1f})" fill="#2D2447"/>\n'
    write("meyve_kivi.svg", 120, 120, body, defs)


def jam_brush() -> None:
    # Reçel fırçası (çapraz): tahta sap, ucunda kırmızı reçelli fırça
    defs = linear("tahta", [(0, "#F7CF94"), (1, "#C98B4E")]) + radial("recel", [(0, "#FF9AA8"), (0.6, "#E8304E"), (1, "#B01E3A")])
    g = f'    <path d="M96 104 L200 100 Q210 100 210 110 Q210 120 200 120 L96 116 Z" fill="url(#tahta)" {st(6)}/>\n'
    g += f'    <rect x="80" y="96" width="22" height="28" rx="4" fill="#D3E2F2" {st(5)}/>\n'
    g += f'    <path d="M82 94 Q30 88 20 110 Q30 132 82 126 Z" fill="url(#recel)" {st(6)}/>\n'
    g += '    <path d="M70 102 Q46 102 36 110" fill="none" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round" opacity="0.6"/>\n'
    diagonal("recel", g, 26, defs)


def turner() -> None:
    # Pankek spatulası (çapraz): kırmızı sap, geniş yassı gümüş ağız (yarıklı)
    defs = linear("gumus", [(0, "#FFFFFF"), (0.5, "#D3E2F2"), (1, "#8EA8CC")])
    g = f'    <path d="M110 104 L200 100 Q210 100 210 110 Q210 120 200 120 L110 116 Z" fill="#FF7A7A" {st(6)}/>\n'
    g += f'    <rect x="84" y="104" width="30" height="12" rx="4" fill="url(#gumus)" {st(5)}/>\n'
    g += f'    <path d="M18 76 L84 84 L84 136 L18 144 Q10 110 18 76 Z" fill="url(#gumus)" {st(6)}/>\n'
    for y in (98, 110, 122):
        g += f'    <path d="M34 {y} H70" stroke="{OUT}" stroke-width="4" stroke-linecap="round" opacity="0.5"/>\n'
    diagonal("spatula", g, 30, defs)


def honey() -> None:
    # Bal kaşığı (çapraz): tahta sap, ucunda oluklu bal kaşığı ve damlayan bal
    defs = linear("tahta", [(0, "#F7CF94"), (1, "#C98B4E")]) + radial("bal", [(0, "#FFE7A0"), (0.6, "#FFB830"), (1, "#E08A10")])
    g = f'    <path d="M96 104 L200 100 Q210 100 210 110 Q210 120 200 120 L96 116 Z" fill="url(#tahta)" {st(6)}/>\n'
    g += f'    <ellipse cx="62" cy="110" rx="38" ry="30" fill="url(#bal)" {st()}/>\n'
    for x in (44, 62, 80):
        g += f'    <path d="M{x} 84 V136" stroke="#C97A10" stroke-width="5" opacity="0.6"/>\n'
    g += f'    <path d="M30 128 Q26 150 34 156 Q42 150 38 128 Z" fill="url(#bal)" {st(4)}/>\n'
    g += '    <ellipse cx="50" cy="96" rx="10" ry="5" fill="#FFFFFF" opacity="0.6"/>\n'
    diagonal("bal", g, 34, defs)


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


def card_customer(name: str) -> None:
    # Menü kapağındaki mutlu müşteri (256 tuval): Besle çizimi + mutlu yüz
    bd, b, hd, h = besle.ANIMALS[name]()
    head_defs = "".join(line + "\n" for line in hd.splitlines() if line and line not in bd)
    write(f"kart_{name}.svg", 256, 256, b + h + happy_face(name), bd + head_defs + besle.EYE_DEFS)


def _sprinkles(cx: float, cy: float, rx: float, ry: float, count: int, seed: int) -> str:
    import random
    rnd = random.Random(seed)
    colors = ["#FF5A6E", "#FFD23F", "#5CC95C", "#4FA8FF", "#A66BFF", "#FF9F40"]
    out = ""
    for k in range(count):
        a = rnd.uniform(0, math.tau)
        d = math.sqrt(rnd.random())
        x, y = cx + math.cos(a) * rx * d, cy + math.sin(a) * ry * d
        out += f'  <rect x="{x - 7:.1f}" y="{y - 2.5:.1f}" width="14" height="5" rx="2.5" fill="{colors[k % 6]}" transform="rotate({rnd.uniform(0, 180):.0f} {x:.1f} {y:.1f})"/>\n'
    return out


def card_products() -> None:
    # Menü kapağındaki ürünler (160x160): oyunda kodla çizilen ürünlerin bitmiş halleri
    heart = [(80 + 62 * x, 84 + 62 * y) for x, y in shape_points("kalp")]
    body = f'  <path d="{path([(x, y + 10) for x, y in heart])}" fill="#B8742F" {st()}/>\n'
    body += f'  <path d="{path(heart)}" fill="#E6A656" {st()}/>\n'
    glaze = [(80 + 52 * x, 84 + 52 * y) for x, y in shape_points("kalp")]
    body += f'  <path d="{path(glaze)}" fill="#FF8FC0" stroke="#E2659F" stroke-width="4"/>\n'
    body += _sprinkles(80, 80, 36, 26, 10, 3) + shine(62, 64, 12, 6, -30, 0.7)
    write("urun_kurabiye.svg", 160, 160, body)

    body = f'  <path d="M38 88 L122 88 L110 150 L50 150 Z" fill="#FF9FC0" {st()}/>\n'
    for x in (58, 72, 88, 102):
        body += f'  <path d="M{x} 92 L{x - 2 + (x - 80) * 0.15:.0f} 146" stroke="#E27AA3" stroke-width="4"/>\n'
    for k, (y, rx) in enumerate(((84, 48), (64, 38), (46, 28))):
        body += f'  <ellipse cx="80" cy="{y}" rx="{rx}" ry="16" fill="#B98CFF" {st(5)}/>\n'
        body += f'  <ellipse cx="{80 - rx * 0.3:.0f}" cy="{y - 5}" rx="{rx * 0.45:.0f}" ry="6" fill="#E9DCFF" opacity="0.8"/>\n'
    body += f'  <circle cx="80" cy="24" r="12" fill="#FF3F5E" {st(5)}/>\n'
    write("urun_cupcake.svg", 160, 160, body)

    body = f'  <ellipse cx="80" cy="140" rx="74" ry="12" fill="#FFFFFF" {st(5)}/>\n'
    body += f'  <path d="M22 72 L22 132 Q80 150 138 132 L138 72 Z" fill="#7CC8FF" {st()}/>\n'
    body += f'  <ellipse cx="80" cy="72" rx="58" ry="14" fill="#7CC8FF" stroke="#4C9FE0" stroke-width="5"/>\n'
    for x in range(30, 136, 13):
        body += f'  <circle cx="{x}" cy="104" r="6" fill="#D6EEFF" stroke="#4C9FE0" stroke-width="2.5"/>\n'
    for x in (56, 80, 104):
        body += f'  <rect x="{x - 5}" y="34" width="10" height="38" rx="3" fill="#FFFFFF" {st(3.5)}/>\n'
        body += f'  <path d="M{x} 14 Q{x + 9} 26 {x} 32 Q{x - 9} 26 {x} 14 Z" fill="#FFC93D" stroke="#FF7A3D" stroke-width="3"/>\n'
    write("urun_pasta.svg", 160, 160, body)

    body = f'  <circle cx="80" cy="86" r="56" fill="none" stroke="{OUT}" stroke-width="48"/>\n'
    body += '  <circle cx="80" cy="86" r="56" fill="none" stroke="#E6A656" stroke-width="38"/>\n'
    body += '  <circle cx="80" cy="82" r="56" fill="none" stroke="#FF8FC0" stroke-width="30"/>\n'
    body += _sprinkles(80, 82, 60, 60, 14, 5).replace("<rect", "<rect opacity=\"0.95\"")
    body += f'  <circle cx="80" cy="82" r="32" fill="none" {st(5)}/>\n'
    write("urun_halka.svg", 160, 160, body)

    body = f'  <ellipse cx="80" cy="140" rx="74" ry="14" fill="#FFFFFF" {st(5)}/>\n'
    for k in range(3):
        y = 124 - k * 22
        body += f'  <ellipse cx="80" cy="{y}" rx="62" ry="16" fill="#D9913A" {st(5)}/>\n'
        body += f'  <ellipse cx="80" cy="{y - 8}" rx="62" ry="16" fill="#F7C26B" {st(5)}/>\n'
    body += '  <ellipse cx="80" cy="72" rx="44" ry="11" fill="#FFB830" opacity="0.95"/>\n'
    for x, length in ((44, 26), (66, 40), (96, 32), (116, 22)):
        body += f'  <path d="M{x} 76 V{76 + length}" stroke="#FFB830" stroke-width="8" stroke-linecap="round"/>\n'
    body += f'  <path d="M80 70 Q60 60 60 44 Q60 32 72 32 Q80 32 80 38 Q80 32 88 32 Q100 32 100 44 Q100 60 80 70 Z" fill="#FF3F5E" {st(4)}/>\n'
    write("urun_pankek.svg", 160, 160, body)

    body = f'  <ellipse cx="80" cy="100" rx="74" ry="44" fill="#D99A4E" {st()}/>\n'
    for k in range(20):
        a = math.tau * k / 20
        body += f'  <circle cx="{80 + 72 * math.cos(a):.1f}" cy="{92 + 40 * math.sin(a):.1f}" r="9" fill="#F2C37E" {st(4)}/>\n'
    body += '  <ellipse cx="80" cy="92" rx="72" ry="40" fill="#F2C37E"/>\n'
    body += f'  <ellipse cx="80" cy="92" rx="58" ry="30" fill="#FFF1B0" stroke="#D99A4E" stroke-width="4"/>\n'
    for k, color in enumerate(("#FF3F5E", "#7CC23C", "#FF3F5E", "#7CC23C", "#FF3F5E")):
        x = 36 + k * 22
        body += f'  <circle cx="{x}" cy="92" r="10" fill="{color}" {st(3.5)}/>\n'
    write("urun_tart.svg", 160, 160, body)


if __name__ == "__main__":
    animals()
    card_chef()
    for animal in ("kedi", "tavsan", "kopek", "panda"):
        card_customer(animal)
    card_products()
    flour()
    spoon()
    ladle()
    for color, value in COLORS.items():
        piping_bag(color, value)
    for n in (1, 2, 3):
        layers(n)
    candle()
    ring_cutter()
    for color, value in COLORS.items():
        glaze_bowl(color, value)
    custard_jug()
    fruits()
    jam_brush()
    turner()
    honey()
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
