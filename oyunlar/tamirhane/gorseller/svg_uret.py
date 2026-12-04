# Tamirhane SVG üreticisi (sadece Python standart kütüphanesi).
# Çalıştırma: python svg_uret.py   (bu klasöre ve alt klasörlerine yazar)
# Stil ve yardımcılar Hayvanları Besle'nin svg_uret.py'sinden (oradan içe aktarılır, o dosyaya dokunulmaz):
# koyu mor kalın hat, radyal gradyanlı parlak dolgular, beyaz parıltılar.
#
# - hayvanlar/<ad>_govde.svg, <ad>_kafa.svg: Hayvanları Besle'deki çizimler (256 tuval; göz ve ağız yok, onları
#   musteri_yuzu.gd çizer). Yüz yerleri FACES (Besle) ile aynı.
# - surucu_<ad>.svg: aracın camından görünen sürücü (kafa + mutlu yüz; 256 tuval, arac.gd camın içine kırpar).
# - Aletler (raf simgesi ve parmaktaki alet aynı görsel): sunger (köpüklü sünger), hortum (su tabancası), bez
#   (kurulama bezi), pompa (el pompası; hortumunun ucu sol altta). Her aletin etki ettiği uç noktası (görselin
#   genişlik / yüksekliğine oranı) ayarlar.gd TOOLS "tip" ile aynı: çalıştırınca yazdırılır.
# - Çıkartmalar (rafta ve aracın üstünde aynı görsel; beyaz kesim kenarlı): cikartma_<yildiz/kalp/simsek/cicek/
#   gokkusagi>.
# - Arıza simgeleri (müşterinin balonunda): ariza_<camur/inik/far/gocuk/cizik/patlak/depo/motor/egzoz>.
# - Seçimli arızaların aletleri: zimpara, cila, vantuz, cekic, far_<şekil> (SHAPES), sprey_<renk> (COLORS); patlak
#   lastik: kriko (kol), anahtar (bijon anahtarı), lastik_<kucuk/orta/buyuk>; 3. adım: tabanca (yakıt tabancası),
#   yag (yağdanlık), egzoz (yeni egzoz borusu), firca (egzoz fırçası).
# - kart_usta.svg: final ekranı karakteri (mavi tulumlu, anahtarlı mutlu usta maymun).
# - kart_araba_<kirmizi/mavi>.svg: menü kapağının arabaları (arac.gd _car() ile aynı; camlar yarı saydam).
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


def star_points(cx: float, cy: float, r1: float, r2: float, n: int = 5) -> list:
    return [(cx + (r1 if k % 2 == 0 else r2) * math.cos(-math.pi / 2 + math.pi * k / n),
             cy + (r1 if k % 2 == 0 else r2) * math.sin(-math.pi / 2 + math.pi * k / n)) for k in range(2 * n)]


def heart_points(cx: float, cy: float, s: float) -> list:
    pts = []
    for k in range(72):
        t = math.tau * k / 72
        x = 16 * math.sin(t) ** 3
        y = -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
        pts.append((cx + s * x / 16, cy + s * (y - 2.5) / 16))
    return pts


# --- Hayvanlar (Besle'deki çizimler) ---

def animals() -> None:
    for name, draw in besle.ANIMALS.items():
        bd, b, hd, h = draw()
        write(f"hayvanlar/{name}_govde.svg", 256, 256, b, bd)
        write(f"hayvanlar/{name}_kafa.svg", 256, 256, h, hd)


def happy_face(name: str) -> str:
    # Mutlu yüz (256 tuval): kapalı yay gözler, pembe yanaklar, açık gülen ağız (kuşta gaga); FACES'ten
    f = besle.FACES[name]
    y, dx, rx, ry = f["eye"]
    eye_color = "#FFFFFF" if f.get("eye_white") else OUT
    face = ""
    for x in (128 - dx, 128 + dx):
        face += f'  <path d="M{x - rx} {y + 4} Q{x} {y - ry - 2} {x + rx} {y + 4}" fill="none" stroke="{eye_color}" stroke-width="6" stroke-linecap="round"/>\n'
    cy, cdx = f["cheek"]
    face += "".join(f'  <ellipse cx="{x:g}" cy="{cy:g}" rx="17" ry="10" fill="url(#yanak)"/>\n' for x in (128 - cdx, 128 + cdx))
    my, mw = f["mouth"]
    if f.get("beak"):
        face += f'  <path d="M{128 - mw} {my + 2} L128 {my - 9} L{128 + mw} {my + 2} L128 {my + 10} Z" fill="#FF9A3D" {st(4.5)}/>\n'
        face += f'  <path d="M{128 - mw * 0.8} {my + 6} L{128 + mw * 0.8} {my + 6} L128 {my + 20} Z" fill="#E0782A" {st(4.5)}/>\n'
        return face
    k = mw / 13.0
    face += (f'  <path d="M{128 - 16 * k:.1f} {my} Q128 {my - 3} {128 + 16 * k:.1f} {my} Q{128 + 14 * k:.1f} {my + 22 * k:.1f} 128 {my + 22 * k:.1f} '
             f'Q{128 - 14 * k:.1f} {my + 22 * k:.1f} {128 - 16 * k:.1f} {my} Z" fill="#8A2A4A" {st(5)}/>\n')
    face += (f'  <path d="M{128 - 10 * k:.1f} {my + 14 * k:.1f} Q128 {my + 8 * k:.1f} {128 + 10 * k:.1f} {my + 14 * k:.1f} '
             f'Q128 {my + 21 * k:.1f} {128 - 10 * k:.1f} {my + 14 * k:.1f} Z" fill="#FF8FB0"/>\n')
    return face


def drivers() -> None:
    # Camdan görünen sürücü: yalnızca kafa + mutlu yüz (gövde camın altında kalır)
    for name, draw in besle.ANIMALS.items():
        bd, b, hd, h = draw()
        write(f"surucu_{name}.svg", 256, 256, h + happy_face(name), hd + besle.EYE_DEFS)


# --- Aletler ---

def sponge() -> None:
    # Sünger (200x150): sarı, yumuşak köşeli, delikli; üstünde köpük baloncukları; uç ortada
    defs = radial("sunger", [(0, "#FFF6B0"), (0.6, "#FFD84D"), (1, "#E8B526")])
    defs += radial("kopuk", [(0, "#FFFFFF"), (0.7, "#F4FAFF"), (1, "#D4E8FA")])
    body = f'  <rect x="24" y="44" width="152" height="92" rx="30" fill="url(#sunger)" {st()}/>\n'
    for x, y, r in ((56, 84, 7), (86, 104, 5), (112, 80, 6), (140, 104, 8), (70, 120, 4), (150, 74, 4), (100, 124, 5)):
        body += f'  <ellipse cx="{x}" cy="{y}" rx="{r}" ry="{r * 0.8:g}" fill="#E8B526" opacity="0.7"/>\n'
    for x, y, r in ((46, 44, 20), (76, 32, 24), (110, 38, 22), (142, 36, 20), (164, 50, 14), (92, 52, 14)):
        body += f'  <circle cx="{x}" cy="{y}" r="{r}" fill="url(#kopuk)" {st(5)}/>\n'
    for x, y in ((70, 24), (104, 30), (138, 28)):
        body += f'  <ellipse cx="{x}" cy="{y}" rx="6" ry="3.5" fill="#FFFFFF" opacity="0.9"/>\n'
    TIPS["sunger"] = (0.5, 0.5)
    write("sunger.svg", 200, 150, body, defs)


def spray_gun() -> None:
    # Su tabancası (230x190): ağzı sola bakan tombul mavi gövde, aşağı inen tutamak, sarı tetik; arkasından kıvrılan
    # yeşil hortum; ağızdan çıkan su damlaları; uç ağızda
    defs = linear("govde", [(0, "#BFE4FF"), (0.5, "#6FB6F0"), (1, "#3C8EE0")]) + linear("agiz", [(0, "#FFE27A"), (1, "#FF9F40")])
    body = f'  <path d="M200 120 Q226 146 208 164 Q194 176 172 170" fill="none" stroke="{OUT}" stroke-width="22" stroke-linecap="round"/>\n'
    body += '  <path d="M200 120 Q226 146 208 164 Q194 176 172 170" fill="none" stroke="#5CC95C" stroke-width="11" stroke-linecap="round"/>\n'
    body += f'  <path d="M150 92 L196 92 Q206 132 200 170 Q194 182 180 180 L166 178 Q158 140 150 104 Z" fill="url(#govde)" {st()}/>\n'
    body += f'  <path d="M136 104 Q122 122 132 148 L148 146 Q142 128 152 112 Z" fill="#FFD23F" {st(6)}/>\n'
    body += f'  <path d="M52 66 Q60 50 90 50 L186 50 Q210 50 210 74 L210 86 Q210 108 186 108 L90 108 Q60 108 52 92 Z" fill="url(#govde)" {st()}/>\n'
    body += f'  <path d="M22 64 L56 58 L56 100 L22 94 Z" fill="url(#agiz)" {st(6)}/>\n'
    body += f'  <path d="M34 62 V96 M44 60 V98" stroke="{OUT}" stroke-width="3" opacity="0.35"/>\n'
    body += '  <path d="M78 64 H192" stroke="#FFFFFF" stroke-width="8" stroke-linecap="round" opacity="0.6"/>\n'
    for x, y, r in ((12, 70, 5), (6, 84, 4), (14, 96, 4.5)):
        body += f'  <circle cx="{x}" cy="{y}" r="{r}" fill="#7CC8FF" {st(2.5)}/>\n'
    TIPS["hortum"] = (22 / 230, 79 / 190)
    write("hortum.svg", 230, 190, body, defs)


def cloth() -> None:
    # Kurulama bezi (190x160): katlanmış yumuşak bez (açık mavi, köşesi kıvrık), kenarında püsküller ve beyaz şerit
    defs = radial("bez", [(0, "#E4F3FF"), (0.6, "#9DD3FF"), (1, "#5BA6E8")])
    body = ""
    for k in range(8):
        x = 40 + k * 16
        body += f'  <path d="M{x} 128 L{x - 3} 148" stroke="{OUT}" stroke-width="9" stroke-linecap="round"/>\n'
        body += f'  <path d="M{x} 128 L{x - 3} 148" stroke="#9DD3FF" stroke-width="4" stroke-linecap="round"/>\n'
    body += f'  <path d="M28 40 Q90 26 166 36 Q178 80 168 128 Q100 138 28 130 Q18 84 28 40 Z" fill="url(#bez)" {st()}/>\n'
    body += f'  <path d="M30 110 Q100 120 168 110" fill="none" stroke="#FFFFFF" stroke-width="9" stroke-linecap="round" opacity="0.9"/>\n'
    body += f'  <path d="M30 96 Q100 106 168 96" fill="none" stroke="#FF8FC0" stroke-width="6" stroke-linecap="round" opacity="0.9"/>\n'
    body += f'  <path d="M166 36 Q138 44 130 76 Q156 66 172 70 Z" fill="#D6EEFF" {st(6)}/>\n'
    body += shine(66, 56, 18, 6, -8, 0.7)
    TIPS["bez"] = (0.5, 0.5)
    write("bez.svg", 190, 160, body, defs)


def pump() -> None:
    # El pompası (170x240): kırmızı silindir, üstte T sap, altta ayak; sol alttan kıvrılan siyah hortumun ucunda
    # gümüş ağız (uç)
    defs = linear("silindir", [(0, "#FF9AA8"), (0.5, "#FF4D6A"), (1, "#C92442")], 1, 0)
    defs += linear("gumus", [(0, "#FFFFFF"), (0.5, "#D3E2F2"), (1, "#8EA8CC")])
    body = f'  <path d="M100 196 Q60 214 40 196 Q22 180 26 208" fill="none" stroke="{OUT}" stroke-width="18" stroke-linecap="round"/>\n'
    body += '  <path d="M100 196 Q60 214 40 196 Q22 180 26 208" fill="none" stroke="#4A4A5E" stroke-width="8" stroke-linecap="round"/>\n'
    body += f'  <rect x="14" y="204" width="24" height="26" rx="6" fill="url(#gumus)" {st(5)}/>\n'
    body += f'  <rect x="114" y="20" width="12" height="40" fill="url(#gumus)" {st(5)}/>\n'
    body += f'  <rect x="74" y="10" width="92" height="20" rx="10" fill="#4A4A5E" {st(6)}/>\n'
    body += f'  <rect x="96" y="56" width="48" height="150" rx="14" fill="url(#silindir)" {st()}/>\n'
    body += f'  <rect x="78" y="200" width="84" height="22" rx="8" fill="#4A4A5E" {st(6)}/>\n'
    body += '  <path d="M108 70 V190" stroke="#FFFFFF" stroke-width="6" stroke-linecap="round" opacity="0.55"/>\n'
    body += f'  <circle cx="120" cy="130" r="13" fill="#FFFFFF" {st(4)}/>\n'
    body += f'  <path d="M120 130 L127 122" stroke="#FF4D6A" stroke-width="4" stroke-linecap="round"/>\n'
    TIPS["pompa"] = (26 / 170, 228 / 240)
    write("pompa.svg", 170, 240, body, defs)


# --- Çıkartmalar (beyaz kesim kenarı + gölge) ---

def sticker(name: str, shape: str, defs: str, extra: str = "") -> None:
    # shape: renkli çıkartmanın SVG gövdesi; beyaz kenar aynı şeklin kalın beyaz hattıyla çizilir. extra: en üste
    # çizilen ayrıntı (çiçeğin göbeği gibi)
    body = f'  <g transform="translate(3 5)" opacity="0.18">{shape.replace("FILL", OUT)}</g>\n'
    body += f'  <g stroke="#FFFFFF" stroke-width="22" stroke-linejoin="round">{shape.replace("FILL", "#FFFFFF")}</g>\n'
    body += f'  <g stroke="{OUT}" stroke-width="5" stroke-linejoin="round">{shape.replace("FILL", "none")}</g>\n'
    write(f"cikartma_{name}.svg", 140, 140, body + shape.replace("FILL", f"url(#{name})") + extra, defs)


def stickers() -> None:
    sticker("yildiz", f'<path d="{path(star_points(70, 74, 52, 24))}" fill="FILL"/>',
            radial("yildiz", [(0, "#FFF6B0"), (0.6, "#FFD23F"), (1, "#E8A21E")]))
    sticker("kalp", f'<path d="{path(heart_points(70, 72, 50))}" fill="FILL"/>',
            radial("kalp", [(0, "#FFB3C9"), (0.6, "#FF4D7A"), (1, "#D92E5C")]))
    bolt = [(82, 14), (34, 78), (64, 78), (52, 126), (106, 58), (74, 58), (92, 14)]
    sticker("simsek", f'<path d="{path(bolt)}" fill="FILL"/>',
            linear("simsek", [(0, "#FFE27A"), (1, "#FF9F40")]))
    petals = "".join(f'<circle cx="{70 + 30 * math.cos(math.tau * k / 6):.1f}" cy="{70 + 30 * math.sin(math.tau * k / 6):.1f}" r="22" fill="FILL"/>' for k in range(6))
    # Çiçek: pembe yapraklar, ayrı çizgili sarı göbek (tek renk olunca üzüm salkımına benziyordu)
    center = (f'<circle cx="70" cy="70" r="19" fill="#FFD23F" {st(5)}/>'
              '<circle cx="64" cy="64" r="6" fill="#FFF6B0"/>')
    sticker("cicek", petals, radial("cicek", [(0, "#FFE0EC"), (0.55, "#FF8FB8"), (1, "#E85A8F")]), center)
    arcs = ""
    for k, color in enumerate(("#FF5A6E", "#FFD23F", "#5CC95C", "#4FA8FF")):
        r = 54.5 - k * 7
        arcs += f'<path d="M{70 - r} 98 A{r} {r} 0 0 1 {70 + r} 98" fill="none" stroke="{color}" stroke-width="7.5"/>'
    rainbow_shape = '<path d="M12 98 A58 58 0 0 1 128 98 L100 98 A30 30 0 0 0 40 98 Z" fill="FILL"/>'
    # Gökkuşağı: beyaz kenar ve hat tek parça yaydan, renkler ayrı yaylardan; iki ucunda bulut
    body = f'  <g transform="translate(3 5)" opacity="0.18">{rainbow_shape.replace("FILL", OUT)}</g>\n'
    body += f'  <g stroke="#FFFFFF" stroke-width="22" stroke-linejoin="round">{rainbow_shape.replace("FILL", "#FFFFFF")}</g>\n'
    body += f'  {arcs}\n'
    body += f'  <path d="M12 98 A58 58 0 0 1 128 98 L100 98 A30 30 0 0 0 40 98 Z" fill="none" {st(5)}/>\n'
    for cx in (26, 114):
        body += f'  <circle cx="{cx - 8}" cy="102" r="11" fill="#FFFFFF" {st(5)}/><circle cx="{cx + 7}" cy="100" r="13" fill="#FFFFFF" {st(5)}/>\n'
        body += f'  <ellipse cx="{cx}" cy="106" rx="16" ry="8" fill="#FFFFFF"/>\n'
    write("cikartma_gokkusagi.svg", 140, 140, body)


# --- Arıza simgeleri (balonda; 200x200) ---

def fault_mud() -> None:
    # Çamurlu: kahverengi çamur lekesi ve sıçrayan damlalar
    defs = radial("camur", [(0, "#C99A78"), (0.6, "#8B5A3C"), (1, "#653D26")])
    blob = [(100 + (62 + 14 * math.sin(k * 2.7) + 10 * math.cos(k * 1.3)) * math.cos(math.tau * k / 18),
             110 + (52 + 12 * math.sin(k * 2.1)) * math.sin(math.tau * k / 18)) for k in range(18)]
    body = f'  <path d="{path(blob)}" fill="url(#camur)" {st()}/>\n'
    for x, y, r in ((40, 46, 12), (160, 40, 10), (170, 160, 9), (30, 158, 8), (100, 30, 7)):
        body += f'  <circle cx="{x}" cy="{y}" r="{r}" fill="url(#camur)" {st(5)}/>\n'
    body += shine(80, 92, 14, 6, -25, 0.5)
    write("ariza_camur.svg", 200, 200, body, defs)


def tire(cx: float, cy: float, r: float, flat: float = 0.0) -> str:
    # Yandan lastik: siyah dış, gümüş jant, bijonlar; flat: alt kısmı basık
    ry = r * (1 - 0.28 * flat)
    oy = cy + r - ry
    out = f'  <ellipse cx="{cx}" cy="{oy}" rx="{r * (1 + 0.12 * flat):g}" ry="{ry:g}" fill="#3A3A4E" {st()}/>\n'
    out += f'  <ellipse cx="{cx}" cy="{oy - ry * 0.06:g}" rx="{r * 0.55:g}" ry="{ry * 0.55:g}" fill="url(#jant)" {st(5)}/>\n'
    for k in range(4):
        a = math.tau * k / 4 + 0.4
        out += f'  <circle cx="{cx + r * 0.3 * math.cos(a):.1f}" cy="{oy - ry * 0.06 + ry * 0.3 * math.sin(a):.1f}" r="{r * 0.07:g}" fill="{OUT}"/>\n'
    return out


def fault_flat() -> None:
    # İnik lastik: basık lastik, yanında aşağı inen hava çizgileri
    defs = linear("jant", [(0, "#FFFFFF"), (0.5, "#D3E2F2"), (1, "#8EA8CC")])
    body = tire(100, 104, 70, 1.0)
    for k, x in enumerate((28, 172)):
        s = -1 if k == 0 else 1
        body += f'  <path d="M{x} 50 Q{x + s * 12} 62 {x} 74 Q{x - s * 12} 86 {x} 98" fill="none" stroke="#7CC8FF" stroke-width="8" stroke-linecap="round"/>\n'
    body += f'  <path d="M100 18 V52 M86 40 L100 54 L114 40" fill="none" stroke="#FF5A6E" stroke-width="10" stroke-linecap="round" stroke-linejoin="round"/>\n'
    write("ariza_inik.svg", 200, 200, body, defs)


# --- Seçimli arızaların aletleri (2b) ---

# Araç renkleri: açık, ana, koyu (ayarlar.gd COLORS ile aynı)
COLORS = {
    "kirmizi": ("#FF9AA8", "#FF4D6A", "#C92442"), "mavi": ("#9AD3FF", "#3C9CF0", "#2A6FC0"),
    "sari": ("#FFF0A0", "#FFCC33", "#E0A010"), "yesil": ("#B6F0A0", "#4CC24C", "#2F9A3A"),
    "turuncu": ("#FFD0A0", "#FF8A3D", "#E0662A"), "mor": ("#DCC8FF", "#A070F0", "#7448C8"),
}
SHAPES = ["daire", "kare", "kalp", "yildiz", "damla", "altigen"]


def shape_points(shape: str, cx: float, cy: float, r: float) -> list:
    # Far şekilleri: yarıçapı 1 olan birim çokgen (arac.gd shape_points ile aynı formül), r ile büyütülür
    pts = []
    if shape == "daire":
        pts = [(math.cos(math.tau * k / 40), math.sin(math.tau * k / 40)) for k in range(40)]
    elif shape == "kare":
        h, c = 0.8, 0.22
        for i, (sx, sy) in enumerate(((1, -1), (1, 1), (-1, 1), (-1, -1))):
            ox, oy = sx * (h - c), sy * (h - c)
            start = -math.pi / 2 + i * math.pi / 2
            for k in range(7):
                a = start + math.pi / 2 * k / 6
                pts.append((ox + c * math.cos(a), oy + c * math.sin(a)))
    elif shape == "kalp":
        for k in range(48):
            t = math.tau * k / 48
            x = 16 * math.sin(t) ** 3
            y = -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
            pts.append((x / 17, y / 17 + 0.12))
    elif shape == "yildiz":
        for k in range(10):
            a = -math.pi / 2 + math.pi * k / 5
            rr = 1.0 if k % 2 == 0 else 0.5
            pts.append((rr * math.cos(a), rr * math.sin(a)))
    elif shape == "damla":
        # Yukarı sivri damla: alt yarısı daire (yarıçap 0.68), üstte sivri uç
        for k in range(29):
            a = -0.25 + (math.pi + 0.5) * k / 28
            pts.append((0.68 * math.cos(a), 0.28 + 0.68 * math.sin(a)))
        pts.append((0.0, -1.0))
    elif shape == "altigen":
        pts = [(math.cos(-math.pi / 2 + math.tau * k / 6) * 0.95, math.sin(-math.pi / 2 + math.tau * k / 6) * 0.95) for k in range(6)]
    return [(cx + x * r, cy + y * r) for x, y in pts]


def sandpaper() -> None:
    # Zımpara (200x150): ahşap takoz, altında kumlu bej zımpara kağıdı; uç ortada
    defs = linear("takoz", [(0, "#F2C48A"), (1, "#C98A4B")]) + linear("kum", [(0, "#F4E2B8"), (1, "#D9BE86")])
    body = f'  <rect x="30" y="86" width="140" height="40" rx="10" fill="url(#kum)" {st()}/>\n'
    for x, y in ((48, 104), (66, 114), (84, 100), (104, 112), (122, 102), (142, 114), (156, 100), (58, 98), (132, 118)):
        body += f'  <circle cx="{x}" cy="{y}" r="2.6" fill="#A8885A"/>\n'
    body += f'  <rect x="40" y="36" width="120" height="56" rx="18" fill="url(#takoz)" {st()}/>\n'
    body += f'  <path d="M58 54 Q100 46 142 54 M60 72 Q100 64 140 72" fill="none" stroke="#A86B36" stroke-width="4" stroke-linecap="round" opacity="0.6"/>\n'
    body += shine(70, 50, 16, 5, -6, 0.6)
    TIPS["zimpara"] = (0.5, 0.5)
    write("zimpara.svg", 200, 150, body, defs)


def polisher() -> None:
    # Cila (190x170): yuvarlak beyaz yünlü cila pedi, üstünde mavi tutamak ve parıltılar; uç ortada
    defs = radial("yun", [(0, "#FFFFFF"), (0.7, "#F2F6FF"), (1, "#C9D6EE")]) + linear("sap", [(0, "#9AD3FF"), (1, "#3C8EE0")])
    body = f'  <rect x="62" y="22" width="66" height="44" rx="18" fill="url(#sap)" {st()}/>\n'
    body += f'  <rect x="40" y="58" width="110" height="26" rx="10" fill="#3C8EE0" {st(6)}/>\n'
    body += f'  <ellipse cx="95" cy="112" rx="78" ry="40" fill="url(#yun)" {st()}/>\n'
    for k in range(9):
        a = math.tau * k / 9
        body += f'  <circle cx="{95 + 52 * math.cos(a):.1f}" cy="{112 + 24 * math.sin(a):.1f}" r="9" fill="#FFFFFF" stroke="#C9D6EE" stroke-width="2.5"/>\n'
    for x, y, r in ((30, 40, 9), (164, 36, 7), (170, 80, 5)):
        body += f'  <path d="{path(star_points(x, y, r, r * 0.4, 4))}" fill="#FFD23F" {st(3)}/>\n'
    TIPS["cila"] = (0.5, 112 / 170)
    write("cila.svg", 190, 170, body, defs)


def suction() -> None:
    # Vantuz (170x220): altta ağzı aşağı bakan kırmızı lastik kubbe, üstte ahşap sap ve top; uç kubbenin ağzında
    defs = radial("lastik", [(0, "#FF9AA8"), (0.6, "#FF4D6A"), (1, "#C92442")]) + linear("ahsap", [(0, "#F2C48A"), (1, "#C98A4B")], 1, 0)
    body = f'  <rect x="74" y="34" width="22" height="130" rx="10" fill="url(#ahsap)" {st()}/>\n'
    body += f'  <circle cx="85" cy="30" r="20" fill="url(#ahsap)" {st()}/>\n'
    body += f'  <path d="M24 196 Q24 140 85 132 Q146 140 146 196 Q85 210 24 196 Z" fill="url(#lastik)" {st()}/>\n'
    body += f'  <path d="M30 196 Q85 182 140 196" fill="none" stroke="#C92442" stroke-width="5" stroke-linecap="round"/>\n'
    body += shine(56, 158, 14, 6, -30, 0.7)
    TIPS["vantuz"] = (85 / 170, 198 / 220)
    write("vantuz.svg", 170, 220, body, defs)


def mallet() -> None:
    # Lastik çekiç (210x210): solda dik duran siyah lastik baş, sağ aşağı uzanan ahşap sap; uç başın alt yüzünde
    defs = linear("bas", [(0, "#6A6A82"), (0.5, "#4A4A5E"), (1, "#2E2E3E")], 1, 0) + linear("ahsap2", [(0, "#F2C48A"), (1, "#C98A4B")])
    body = f'  <path d="M76 92 L190 184" stroke="{OUT}" stroke-width="30" stroke-linecap="round"/>\n'
    body += f'  <path d="M76 92 L190 184" stroke="url(#ahsap2)" stroke-width="16" stroke-linecap="round"/>\n'
    body += f'  <path d="M76 92 L190 184" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round" opacity="0.35"/>\n'
    body += f'  <rect x="22" y="24" width="72" height="120" rx="22" fill="url(#bas)" {st()}/>\n'
    body += f'  <rect x="22" y="40" width="72" height="14" fill="#7A7A94" opacity="0.6"/>\n'
    body += f'  <rect x="22" y="114" width="72" height="14" fill="#7A7A94" opacity="0.6"/>\n'
    body += shine(44, 70, 6, 18, 0, 0.45)
    TIPS["cekic"] = (58 / 210, 144 / 210)
    write("cekic.svg", 210, 210, body, defs)


def headlights() -> None:
    # Yedek farlar (160x160): şeklin içi açık sarı cam, gümüş çerçeve, parıltı; uç ortada
    defs = radial("farcam", [(0, "#FFFFFF"), (0.5, "#FFF6B0"), (1, "#FFD84D")])
    defs += linear("krom", [(0, "#FFFFFF"), (0.5, "#D3E2F2"), (1, "#8EA8CC")])
    for shape in SHAPES:
        outer = path(shape_points(shape, 80, 80, 66))
        inner = path(shape_points(shape, 80, 80, 50))
        body = f'  <path d="{outer}" fill="url(#krom)" {st()}/>\n'
        body += f'  <path d="{inner}" fill="url(#farcam)" {st(4)}/>\n'
        body += shine(64, 62, 12, 6, -30, 0.9)
        TIPS["far_" + shape] = (0.5, 0.5)
        write(f"far_{shape}.svg", 160, 160, body, defs)


def spray_cans() -> None:
    # Boya spreyi (170x230): araç rengindeki kutu, beyaz kapak, sola bakan düğme ve sis; uç düğmenin ağzında
    for name, (light, main, dark) in COLORS.items():
        defs = linear("kutu", [(0, light), (0.45, main), (1, dark)], 1, 0)
        body = f'  <circle cx="22" cy="48" r="7" fill="{main}" opacity="0.55"/><circle cx="12" cy="60" r="5" fill="{main}" opacity="0.4"/>\n'
        body += f'  <circle cx="14" cy="38" r="4" fill="{main}" opacity="0.4"/>\n'
        body += f'  <rect x="72" y="42" width="44" height="26" rx="8" fill="#FFFFFF" {st(6)}/>\n'
        body += f'  <rect x="38" y="44" width="40" height="16" rx="6" fill="#E8EEF8" {st(5)}/>\n'
        body += f'  <rect x="52" y="64" width="84" height="150" rx="22" fill="url(#kutu)" {st()}/>\n'
        body += f'  <rect x="52" y="100" width="84" height="54" fill="#FFFFFF" opacity="0.9"/>\n'
        body += f'  <rect x="52" y="100" width="84" height="54" fill="none" {st(4)}/>\n'
        body += f'  <circle cx="94" cy="127" r="17" fill="{main}" {st(4)}/>\n'
        body += '  <path d="M66 76 V198" stroke="#FFFFFF" stroke-width="7" stroke-linecap="round" opacity="0.5"/>\n'
        TIPS["sprey_" + name] = (38 / 170, 52 / 230)
        write(f"sprey_{name}.svg", 170, 230, body, defs)


def fault_light() -> None:
    # Kırık far: çatlak camlı yuvarlak far ve düşen cam parçaları
    defs = radial("kirik", [(0, "#F4FAFF"), (0.6, "#CFE3F2"), (1, "#9FBBD4")])
    defs += linear("krom", [(0, "#FFFFFF"), (0.5, "#D3E2F2"), (1, "#8EA8CC")])
    body = f'  <circle cx="100" cy="92" r="70" fill="url(#krom)" {st()}/>\n'
    body += f'  <circle cx="100" cy="92" r="52" fill="url(#kirik)" {st(5)}/>\n'
    body += f'  <path d="M100 92 L70 52 M100 92 L148 80 M100 92 L84 140 M100 92 L132 128 M80 66 L60 84 M126 84 L132 60" fill="none" {st(5)}/>\n'
    for x, y, a in ((40, 172, 10), (154, 168, -20), (100, 182, 30)):
        body += f'  <path d="M{x} {y - 10} L{x + 12} {y + 6} L{x - 10} {y + 8} Z" fill="#CFE3F2" transform="rotate({a} {x} {y})" {st(4)}/>\n'
    write("ariza_far.svg", 200, 200, body, defs)


def fault_dent() -> None:
    # Göçük: kırmızı kapı panelinde içe çökmüş gölgeli çukur ve kıvrım çizgileri
    defs = linear("panel", [(0, "#FF9AA8"), (0.5, "#FF4D6A"), (1, "#C92442")])
    body = f'  <rect x="24" y="36" width="152" height="128" rx="24" fill="url(#panel)" {st()}/>\n'
    body += '  <ellipse cx="104" cy="104" rx="46" ry="34" fill="#A01A34" opacity="0.75"/>\n'
    body += '  <path d="M62 94 Q104 60 148 96" fill="none" stroke="#FFB3BF" stroke-width="9" stroke-linecap="round"/>\n'
    body += f'  <path d="M78 104 L96 96 L110 112 L130 100" fill="none" {st(5)}/>\n'
    body += '  <path d="M40 56 H160" stroke="#FFFFFF" stroke-width="7" stroke-linecap="round" opacity="0.6"/>\n'
    write("ariza_gocuk.svg", 200, 200, body, defs)


def fault_scratch() -> None:
    # Çizik: mavi panelde beyaz zikzak çizikler
    defs = linear("panel2", [(0, "#9AD3FF"), (0.5, "#3C9CF0"), (1, "#2A6FC0")])
    body = f'  <rect x="24" y="36" width="152" height="128" rx="24" fill="url(#panel2)" {st()}/>\n'
    for k, y in enumerate((78, 104, 130)):
        z = f"M{48 + k * 6} {y} L{78 + k * 4} {y - 12} L{104} {y + 4} L{128 - k * 4} {y - 10} L{154 - k * 6} {y}"
        body += f'  <path d="{z}" fill="none" stroke="{OUT}" stroke-width="10" stroke-linecap="round" stroke-linejoin="round"/>\n'
        body += f'  <path d="{z}" fill="none" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>\n'
    write("ariza_cizik.svg", 200, 200, body, defs)


# --- Patlak lastik (2c) ---

def jack_lever() -> None:
    # Kriko kolu (çapraz çizilir): uzun kırmızı çubuk, sapında siyah tutamak, ucunda gümüş başlık; uç solda
    defs = linear("kol", [(0, "#FF9AA8"), (0.5, "#FF4D6A"), (1, "#C92442")]) + linear("gumus", [(0, "#FFFFFF"), (0.5, "#D3E2F2"), (1, "#8EA8CC")])
    g = f'    <rect x="18" y="98" width="34" height="24" rx="6" fill="url(#gumus)" {st(6)}/>\n'
    g += f'    <rect x="48" y="102" width="120" height="16" rx="8" fill="url(#kol)" {st(6)}/>\n'
    g += f'    <rect x="160" y="94" width="48" height="32" rx="14" fill="#4A4A5E" {st(6)}/>\n'
    g += '    <path d="M60 106 H156" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round" opacity="0.5"/>\n'
    diagonal("kriko", g, 20, defs)


def lug_wrench() -> None:
    # Bijon anahtarı (200x200): artı biçiminde gümüş çubuklar, uçlarında lokma, ortası parlak göbek; uç ortada
    # (oyun anahtarı ucunun çevresinde döndürür)
    defs = linear("celik", [(0, "#FFFFFF"), (0.5, "#C9D6E8"), (1, "#7F98BE")])
    body = ""
    for a in (0, 90):
        body += f'  <rect x="20" y="88" width="160" height="24" rx="12" fill="url(#celik)" transform="rotate({a + 20} 100 100)" {st()}/>\n'
    for k in range(4):
        ang = math.radians(20 + k * 90)
        x, y = 100 + 78 * math.cos(ang), 100 + 78 * math.sin(ang)
        body += f'  <circle cx="{x:.1f}" cy="{y:.1f}" r="15" fill="#8EA8CC" {st(6)}/>\n'
        body += f'  <circle cx="{x:.1f}" cy="{y:.1f}" r="6" fill="{OUT}"/>\n'
    body += f'  <circle cx="100" cy="100" r="18" fill="#FFD23F" {st(6)}/>\n'
    body += shine(92, 92, 6, 3, -30, 0.9)
    TIPS["anahtar"] = (0.5, 0.5)
    write("anahtar.svg", 200, 200, body, defs)


def spare_tires() -> None:
    # Yedek lastikler (200x200): aynı çizim; boyları raftaki simge büyütmesiyle (ayarlar.gd) ayrılır
    defs = linear("jant", [(0, "#FFFFFF"), (0.5, "#D3E2F2"), (1, "#8EA8CC")])
    for size in ("kucuk", "orta", "buyuk"):
        body = f'  <circle cx="100" cy="100" r="90" fill="#3A3A4E" {st()}/>\n'
        for k in range(12):
            a = math.tau * k / 12
            body += f'  <circle cx="{100 + 76 * math.cos(a):.1f}" cy="{100 + 76 * math.sin(a):.1f}" r="6" fill="#5A5A72"/>\n'
        body += f'  <circle cx="100" cy="100" r="54" fill="url(#jant)" {st(6)}/>\n'
        for k in range(5):
            a = math.tau * k / 5 - math.pi / 2
            body += f'  <circle cx="{100 + 30 * math.cos(a):.1f}" cy="{100 + 30 * math.sin(a):.1f}" r="7" fill="{OUT}"/>\n'
        body += f'  <circle cx="100" cy="100" r="14" fill="#C9D3E2" {st(5)}/>\n'
        body += shine(70, 62, 14, 6, -40, 0.8)
        TIPS["lastik_" + size] = (0.5, 0.5)
        write(f"lastik_{size}.svg", 200, 200, body, defs)


def fault_puncture() -> None:
    # Patlak lastik: basık lastik, içine batmış çivi ve kaçan hava ("pısss" çizgileri)
    defs = linear("jant", [(0, "#FFFFFF"), (0.5, "#D3E2F2"), (1, "#8EA8CC")])
    body = tire(100, 110, 70, 1.0)
    body += f'  <path d="M40 150 L62 132" stroke="{OUT}" stroke-width="12" stroke-linecap="round"/>\n'
    body += '  <path d="M40 150 L62 132" stroke="#C9D3E2" stroke-width="6" stroke-linecap="round"/>\n'
    body += f'  <circle cx="38" cy="152" r="10" fill="#C9D3E2" {st(5)}/>\n'
    for k, (x, y) in enumerate(((150, 40), (170, 62), (176, 90))):
        body += f'  <path d="M{x} {y} q12 -6 24 0" fill="none" stroke="#7CC8FF" stroke-width="7" stroke-linecap="round"/>\n'
    write("ariza_patlak.svg", 200, 200, body, defs)


# --- Boş depo, dumanlı motor, kopuk egzoz (3. adım) ---

def fuel_nozzle() -> None:
    # Yakıt tabancası (230x200): yeşil tombul gövde, aşağı inen tutamak ve sarı tetik, sola uzanıp aşağı kıvrılan
    # gümüş ağız, arkadan kıvrılan siyah hortum; uç ağzın ucunda
    defs = linear("yesil", [(0, "#B6F0A0"), (0.5, "#5CC95C"), (1, "#2F9E44")]) + linear("gumus", [(0, "#FFFFFF"), (0.5, "#D3E2F2"), (1, "#8EA8CC")])
    body = f'  <path d="M196 96 Q228 124 214 160 Q204 184 176 186" fill="none" stroke="{OUT}" stroke-width="22" stroke-linecap="round"/>\n'
    body += '  <path d="M196 96 Q228 124 214 160 Q204 184 176 186" fill="none" stroke="#4A4A5E" stroke-width="11" stroke-linecap="round"/>\n'
    body += f'  <path d="M62 78 L24 78 Q14 80 16 92 L22 128" fill="none" stroke="{OUT}" stroke-width="24" stroke-linecap="round" stroke-linejoin="round"/>\n'
    body += '  <path d="M62 78 L24 78 Q14 80 16 92 L22 128" fill="none" stroke="url(#gumus)" stroke-width="12" stroke-linecap="round" stroke-linejoin="round"/>\n'
    body += f'  <path d="M140 104 Q132 130 142 158 L160 156 Q152 132 158 112 Z" fill="#FFD23F" {st(6)}/>\n'
    body += f'  <path d="M150 100 L194 100 Q206 140 198 178 Q192 190 178 188 L166 186 Q158 146 150 112 Z" fill="url(#yesil)" {st()}/>\n'
    body += f'  <path d="M56 56 Q60 44 84 44 L184 44 Q206 44 206 66 L206 84 Q206 106 184 106 L84 106 Q60 106 56 94 Z" fill="url(#yesil)" {st()}/>\n'
    body += '  <path d="M80 60 H190" stroke="#FFFFFF" stroke-width="8" stroke-linecap="round" opacity="0.6"/>\n'
    body += f'  <circle cx="122" cy="76" r="15" fill="#FFFFFF" {st(4)}/>\n'
    body += f'  <path d="M122 84 Q114 76 122 64 Q130 76 122 84 Z" fill="#5CC95C" {st(2.5)}/>\n'
    TIPS["tabanca"] = (22 / 230, 132 / 200)
    write("tabanca.svg", 230, 200, body, defs)


def oil_can() -> None:
    # Yağdanlık (220x200): turuncu yuvarlak gövde, sağda kulp, sola yukarı uzanan ince ağız ve ucunda altın damla;
    # uç ağzın ucunda
    defs = radial("kap", [(0, "#FFE7A8"), (0.6, "#FFB23F"), (1, "#E07A1F")]) + linear("gumus", [(0, "#FFFFFF"), (0.5, "#D3E2F2"), (1, "#8EA8CC")])
    body = f'  <path d="M150 96 Q204 92 200 132 Q196 168 152 160" fill="none" stroke="{OUT}" stroke-width="22" stroke-linecap="round"/>\n'
    body += '  <path d="M150 96 Q204 92 200 132 Q196 168 152 160" fill="none" stroke="#E07A1F" stroke-width="10" stroke-linecap="round"/>\n'
    body += f'  <path d="M78 116 L22 46" stroke="{OUT}" stroke-width="22" stroke-linecap="round"/>\n'
    body += '  <path d="M78 116 L22 46" stroke="url(#gumus)" stroke-width="10" stroke-linecap="round"/>\n'
    body += f'  <ellipse cx="112" cy="140" rx="62" ry="48" fill="url(#kap)" {st()}/>\n'
    body += f'  <rect x="96" y="80" width="32" height="20" rx="6" fill="url(#gumus)" {st(6)}/>\n'
    body += f'  <path d="M18 54 Q10 66 18 72 Q26 66 18 54 Z" fill="#FFD23F" {st(3)}/>\n'
    body += shine(88, 118, 16, 7, -30, 0.75)
    TIPS["yag"] = (22 / 220, 46 / 200)
    write("yag.svg", 220, 200, body, defs)


def exhaust_pipe() -> None:
    # Yeni egzoz (240x130): parlak gümüş boru, ortada tombul susturucu, uçta ağız; uç ortada
    defs = linear("krom", [(0, "#FFFFFF"), (0.5, "#C9D6E8"), (1, "#7F98BE")])
    body = f'  <rect x="14" y="54" width="212" height="24" rx="12" fill="url(#krom)" {st()}/>\n'
    body += f'  <rect x="70" y="30" width="104" height="72" rx="30" fill="url(#krom)" {st()}/>\n'
    body += f'  <ellipse cx="22" cy="66" rx="10" ry="14" fill="#4A4A5E" {st(5)}/>\n'
    body += f'  <path d="M96 30 V102 M148 30 V102" stroke="{OUT}" stroke-width="4" opacity="0.4"/>\n'
    body += shine(110, 46, 28, 6, 0, 0.8)
    for x, y, r in ((40, 30, 8), (204, 30, 7)):
        body += f'  <path d="{path(star_points(x, y, r, r * 0.4, 4))}" fill="#FFD23F" {st(3)}/>\n'
    TIPS["egzoz"] = (0.5, 0.5)
    write("egzoz.svg", 240, 130, body, defs)


def brush() -> None:
    # Egzoz fırçası (200x170): mavi tutamak, altında geniş ahşap sırt ve sarı kıllar; uç kılların ortasında
    defs = linear("sap", [(0, "#9AD3FF"), (1, "#3C8EE0")]) + linear("ahsap3", [(0, "#F2C48A"), (1, "#C98A4B")])
    body = f'  <rect x="80" y="14" width="40" height="64" rx="18" fill="url(#sap)" {st()}/>\n'
    for k in range(11):
        x = 40 + k * 12
        body += f'  <path d="M{x} 104 L{x - 2 + (k % 3) * 2} 150" stroke="{OUT}" stroke-width="10" stroke-linecap="round"/>\n'
        body += f'  <path d="M{x} 104 L{x - 2 + (k % 3) * 2} 150" stroke="#FFD23F" stroke-width="5" stroke-linecap="round"/>\n'
    body += f'  <rect x="26" y="72" width="148" height="38" rx="14" fill="url(#ahsap3)" {st()}/>\n'
    body += shine(60, 84, 16, 5, 0, 0.6)
    TIPS["firca"] = (0.5, 132 / 170)
    write("firca.svg", 200, 170, body, defs)


def fault_fuel() -> None:
    # Boş depo: yuvarlak gösterge, ibre kırmızıda (boş), sağ altında yeşil yakıt damlası
    defs = linear("krom", [(0, "#FFFFFF"), (0.5, "#D3E2F2"), (1, "#8EA8CC")])
    body = f'  <circle cx="84" cy="96" r="64" fill="url(#krom)" {st()}/>\n'
    body += f'  <circle cx="84" cy="96" r="50" fill="#FFFFFF" {st(5)}/>\n'
    body += '  <path d="M46 110 A40 40 0 0 1 62 62" fill="none" stroke="#FF4D6A" stroke-width="11" stroke-linecap="round"/>\n'
    body += '  <path d="M70 57 A40 40 0 0 1 122 110" fill="none" stroke="#5CC95C" stroke-width="11" stroke-linecap="round"/>\n'
    body += f'  <path d="M84 96 L48 104" stroke="{OUT}" stroke-width="8" stroke-linecap="round"/>\n'
    body += f'  <circle cx="84" cy="96" r="9" fill="{OUT}"/>\n'
    body += f'  <path d="M164 182 Q146 162 164 132 Q182 162 164 182 Z" fill="#5CC95C" {st(5)}/>\n'
    body += shine(158, 158, 3.5, 7, 20, 0.8)
    write("ariza_depo.svg", 200, 200, body, defs)


def fault_engine() -> None:
    # Dumanlı motor: gri motor bloğu, üstünde iki cıvata, yukarı yükselen yumuşak gri duman bulutları
    defs = linear("blok", [(0, "#D3DCEA"), (0.5, "#A8B6CC"), (1, "#7F8FAA")])
    defs += radial("duman", [(0, "#FFFFFF"), (0.7, "#E4E8F0"), (1, "#B8C0D0")])
    body = f'  <rect x="36" y="104" width="128" height="70" rx="16" fill="url(#blok)" {st()}/>\n'
    body += f'  <rect x="56" y="88" width="88" height="24" rx="8" fill="url(#blok)" {st(6)}/>\n'
    for x in (76, 124):
        body += f'  <circle cx="{x}" cy="100" r="8" fill="#FFD23F" {st(4)}/>\n'
    body += f'  <path d="M52 132 H148 M52 152 H148" stroke="{OUT}" stroke-width="5" stroke-linecap="round" opacity="0.4"/>\n'
    for x, y, r in ((84, 62, 22), (116, 44, 26), (150, 24, 18), (66, 36, 14)):
        body += f'  <circle cx="{x}" cy="{y}" r="{r}" fill="url(#duman)" {st(5)}/>\n'
    write("ariza_motor.svg", 200, 200, body, defs)


def fault_exhaust() -> None:
    # Kopuk egzoz: aşağı sarkmış egzoz borusu, yanında sallanma çizgileri
    defs = linear("krom", [(0, "#FFFFFF"), (0.5, "#C9D6E8"), (1, "#7F98BE")]) + linear("panel3", [(0, "#FF9AA8"), (1, "#C92442")])
    body = f'  <rect x="110" y="40" width="70" height="80" rx="18" fill="url(#panel3)" {st()}/>\n'
    body += f'  <g transform="rotate(32 118 110)"><rect x="24" y="98" width="100" height="24" rx="12" fill="url(#krom)" {st()}/>\n'
    body += f'  <ellipse cx="30" cy="110" rx="9" ry="12" fill="#4A4A5E" {st(5)}/></g>\n'
    for k, (x, y) in enumerate(((36, 120), (52, 170))):
        body += f'  <path d="M{x} {y} q-10 8 0 16 q10 8 0 16" fill="none" stroke="#7CC8FF" stroke-width="6" stroke-linecap="round"/>\n'
    write("ariza_egzoz.svg", 200, 200, body, defs)


# --- Final ekranı karakteri ---

def card_mechanic() -> None:
    # Final ekranı ve menü kapağı karakteri: mavi tulumlu, elinde anahtar tutan mutlu usta maymun
    bd, b, hd, h = besle.ANIMALS["maymun"]()
    head_defs = "".join(line + "\n" for line in hd.splitlines() if line and line not in bd)
    defs = bd + head_defs + besle.EYE_DEFS + radial("tulum", [(0, "#8CC8FF"), (0.6, "#3D8BE8"), (1, "#2A62B8")])
    defs += linear("celik", [(0, "#FFFFFF"), (0.5, "#D3E2F2"), (1, "#8EA8CC")])
    # Tulum: gövdenin alt yarısı, göğüste önlük, iki askı, düğmeler ve cep
    suit = f'  <path d="M74.4 206 A54 34 0 0 0 181.6 206 Z" fill="url(#tulum)" {st(7)}/>\n'
    suit += f'  <path d="M102 208 L104 182 L152 182 L154 208 Z" fill="url(#tulum)" {st(6)}/>\n'
    suit += f'  <path d="M106 184 L94 170 M150 184 L162 170" stroke="#2A62B8" stroke-width="9" stroke-linecap="round"/>\n'
    suit += f'  <circle cx="110" cy="190" r="4.5" fill="#FFD84A" {st(3)}/>\n  <circle cx="146" cy="190" r="4.5" fill="#FFD84A" {st(3)}/>\n'
    suit += f'  <path d="M116 196 H140 V206 Q128 210 116 206 Z" fill="#5AA4F5" {st(4)}/>\n'
    feet = "".join(line + "\n" for line in b.splitlines() if 'cy="238"' in line)
    # Anahtar: sağ elde, başın önünde dışarı doğru kalkık
    wrench = f'  <path d="M184 208 L224 168" stroke="{OUT}" stroke-width="20" stroke-linecap="round"/>\n'
    wrench += '  <path d="M184 208 L224 168" stroke="url(#celik)" stroke-width="10" stroke-linecap="round"/>\n'
    wrench += f'  <path d="M216 162 Q212 140 232 134 L230 150 L242 154 L250 142 Q256 162 240 172 Q226 176 216 162 Z" fill="url(#celik)" {st(6)}/>\n'
    wrench += f'  <circle cx="188" cy="204" r="15" fill="url(#ten)" {st(6)}/>\n'
    write("kart_usta.svg", 256, 256, b + suit + feet + h + happy_face("maymun") + wrench, defs)


def card_cars() -> None:
    # Menü kapağının arabaları (oyunda araçlar arac.gd ile kodla çizilir; bu, _car() parçalarının aynısı, birim 100 px).
    # Camlar yarı saydam: kapakta sürücünün başı arabanın arkasına konur, camdan görünür.
    for color, (light, main, dark) in {"kirmizi": ("#FF9AA8", "#FF4D6A", "#C92442"),
                                       "mavi": ("#9AD3FF", "#3C9CF0", "#2A6FC0")}.items():
        defs = (f'    <linearGradient id="govde" x1="0" y1="-99" x2="0" y2="-18" gradientUnits="userSpaceOnUse">'
                f'<stop offset="0" stop-color="{light}"/><stop offset="0.45" stop-color="{main}"/>'
                f'<stop offset="0.8" stop-color="{main}"/><stop offset="0.8" stop-color="{dark}"/>'
                f'<stop offset="1" stop-color="{dark}"/></linearGradient>\n')
        lower = '<rect x="-80" y="-60" width="160" height="42" rx="16"/>'
        cabin = '<path d="M-56 -56 Q-52 -99 -18 -99 L10 -99 Q36 -99 52 -56 Z"/>'
        g = '  <g transform="translate(110 112)">\n'
        # Egzoz ve tamponlar gövdenin arkasında
        g += f'    <rect x="-98" y="-25" width="18" height="6" rx="2" fill="#AEB8C8" stroke="{OUT}" stroke-width="3"/>\n'
        for x in (70, -88):
            g += f'    <rect x="{x}" y="-31" width="18" height="10" rx="4" fill="#D3DCE8" stroke="{OUT}" stroke-width="3.5"/>\n'
        # Birleşik dış çizgi: önce kalın çizgili, sonra çizgisiz dolgu
        g += f'    <g fill="{OUT}" stroke="{OUT}" stroke-width="9" stroke-linejoin="round">{lower}{cabin}</g>\n'
        g += f'    <g fill="url(#govde)">{lower}{cabin}</g>\n'
        g += '    <path d="M-68 -55.5 L62 -55.5" stroke="#FFFFFF" stroke-opacity="0.55" stroke-width="4" stroke-linecap="round"/>\n'
        for pts in ([(-45, -62), (-41, -86), (-30, -92), (-12, -92), (-12, -62)],
                    [(-3, -62), (-3, -92), (14, -92), (28, -86), (41, -62)]):
            g += f'    <path d="{path(pts)}" fill="#D4F0FF" fill-opacity="0.45" stroke="{OUT}" stroke-width="3.5" stroke-linejoin="round"/>\n'
        g += '    <path d="M-36 -68 L-28 -86 M30 -70 L23 -84" stroke="#FFFFFF" stroke-opacity="0.8" stroke-width="3" stroke-linecap="round"/>\n'
        g += f'    <path d="M-8 -60 L-8 -24" stroke="{OUT}" stroke-opacity="0.5" stroke-width="3" stroke-linecap="round"/>\n'
        g += f'    <rect x="-26" y="-52" width="10" height="3.5" rx="1.7" fill="{OUT}" opacity="0.6"/>\n'
        g += f'    <rect x="-82" y="-52" width="7" height="10" rx="2" fill="#FF6B6B" stroke="{OUT}" stroke-width="2.5"/>\n'
        g += f'    <circle cx="70" cy="-40" r="10" fill="#FFE46B" stroke="{OUT}" stroke-width="3.5"/>\n'
        g += '    <circle cx="67" cy="-43" r="3.5" fill="#FFFFFF" opacity="0.8"/>\n'
        for x in (-48, 48):
            g += f'    <circle cx="{x}" cy="-19" r="19" fill="#3A3450" stroke="{OUT}" stroke-width="4"/>\n'
            g += f'    <circle cx="{x}" cy="-19" r="10" fill="#DCE5F0" stroke="{OUT}" stroke-width="2.5"/>\n'
            g += f'    <circle cx="{x}" cy="-19" r="3" fill="{OUT}"/>\n'
        g += '  </g>\n'
        write(f"kart_araba_{color}.svg", 220, 120, g, defs)


if __name__ == "__main__":
    animals()
    drivers()
    sponge()
    spray_gun()
    cloth()
    pump()
    stickers()
    fault_mud()
    fault_flat()
    sandpaper()
    polisher()
    suction()
    mallet()
    headlights()
    spray_cans()
    fault_light()
    fault_dent()
    fault_scratch()
    jack_lever()
    lug_wrench()
    spare_tires()
    fault_puncture()
    fuel_nozzle()
    oil_can()
    exhaust_pipe()
    brush()
    fault_fuel()
    fault_engine()
    fault_exhaust()
    card_mechanic()
    card_cars()
    for name, (x, y) in TIPS.items():
        print(f"  tip {name}: Vector2({x:.4f}, {y:.4f})")
    copy("hayvan_besle/gorseller/yildiz.svg", "yildiz.svg")
    copy("hayvan_besle/gorseller/isilti.svg", "isilti.svg")
    copy("hayvan_besle/gorseller/kalp.svg", "kalp.svg")
    copy("hayvan_doktoru/gorseller/album.svg", "album.svg")
