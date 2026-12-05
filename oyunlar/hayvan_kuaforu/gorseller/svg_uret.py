# Hayvan Kuaförü SVG üreticisi (sadece Python standart kütüphanesi).
# Çalıştırma: python svg_uret.py   (bu klasöre ve alt klasörlerine yazar)
# Stil ve yardımcılar Hayvanları Besle'nin svg_uret.py'sinden (oradan içe aktarılır, o dosyaya dokunulmaz):
# koyu mor kalın hat, radyal gradyanlı parlak dolgular, beyaz parıltılar.
#
# - hayvanlar/<ad>_govde.svg, <ad>_kafa.svg: Hayvanları Besle'deki çizimler (256 tuval; göz ve ağız yok, onları
#   musteri_yuzu.gd çizer; saçı sac.gd kodla çizer).
# - Aletler (raf simgesi ve parmaktaki alet aynı görsel): sampuan (şişe; ağzı sol altta), dus (el duşu; başlığı sol
#   altta), havlu, tarak, makas (uçları sol altta). Her aletin etki ettiği uç noktası (görselin genişlik / yüksekliğine
#   oranı) ayarlar.gd TOOLS "tip" ile aynı: çalıştırınca yazdırılır.
# - Aksesuarlar (serbest süsleme; rafta ve müşterinin başında aynı görsel): aksesuar_<fiyonk/sapka/gozluk/tac/cicek>.
# - Hizmet simgeleri (müşterinin balonunda): hizmet_<yikama/dugum/kesim/boya/toka/tirnak>.
# - Seçimli hizmetlerin aletleri: boya_<renk> (boya fırçası; HAIR), toka_<yildiz/kalp/cicek/kelebek>, oje_<renk> (NAIL).
# - Fön ve bukle (3. adım): fon (saç kurutma makinesi; ağzı sol altta), masa (bukle maşası; ucu sol altta), hizmet
#   simgeleri hizmet_<fon/bukle>.
# - kart_kuafor.svg: final ekranı karakteri (pembe önlüklü, elinde tarak tutan mutlu kuaför tavşan).
# yildiz.svg, isilti.svg, kalp.svg Hayvanları Besle'den, album.svg Hayvan Doktoru'ndan (Tamirhane'den kopya).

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


# --- Aletler ---

def shampoo() -> None:
    # Şampuan şişesi: yatay çizilir (ağzı solda), çapraz yazılır; pembe tombul şişe, beyaz kapak ve ağız, üstünde
    # baloncuklu etiket; ağızdan çıkan köpük
    defs = linear("sise", [(0, "#FFD0E4"), (0.5, "#FF8FC0"), (1, "#E85A9A")]) + radial("kopuk", [(0, "#FFFFFF"), (0.7, "#F4FAFF"), (1, "#D4E8FA")])
    g = f'    <rect x="70" y="74" width="120" height="72" rx="26" fill="url(#sise)" {st()}/>\n'
    g += f'    <rect x="44" y="90" width="32" height="40" rx="8" fill="#FFFFFF" {st(6)}/>\n'
    g += f'    <rect x="28" y="100" width="20" height="20" rx="5" fill="#FFFFFF" {st(5)}/>\n'
    g += f'    <rect x="104" y="88" width="62" height="44" rx="12" fill="#FFFFFF" {st(5)}/>\n'
    for x, y, r in ((122, 110, 9), (142, 104, 7), (146, 120, 5)):
        g += f'    <circle cx="{x}" cy="{y}" r="{r}" fill="#9AD3FF" {st(3)}/>\n'
    g += '    <path d="M84 84 H176" stroke="#FFFFFF" stroke-width="7" stroke-linecap="round" opacity="0.6"/>\n'
    for x, y, r in ((18, 96, 9), (12, 114, 7), (20, 128, 6)):
        g += f'    <circle cx="{x}" cy="{y}" r="{r}" fill="url(#kopuk)" {st(3.5)}/>\n'
    diagonal("sampuan", g, 28, defs)


def shower() -> None:
    # El duşu: yatay çizilir (başlık solda, delikli yüzü sola bakar), sapı sağa uzanır, ucunda mavi tutamak
    defs = linear("krom", [(0, "#FFFFFF"), (0.5, "#C8DAF0"), (1, "#8EA8CC")]) + linear("bas", [(0, "#BFE4FF"), (1, "#5BA6E8")])
    g = f'    <rect x="82" y="96" width="118" height="28" rx="13" fill="url(#krom)" {st()}/>\n'
    g += f'    <rect x="176" y="92" width="28" height="36" rx="10" fill="#5BA6E8" {st(6)}/>\n'
    g += f'    <path d="M40 60 Q92 60 96 110 Q92 160 40 160 Z" fill="url(#bas)" {st()}/>\n'
    g += f'    <path d="M40 60 L40 160" stroke="{OUT}" stroke-width="8" stroke-linecap="round"/>\n'
    for k in range(5):
        y = 72 + k * 19
        g += f'    <circle cx="52" cy="{y}" r="3.5" fill="{OUT}"/>\n'
    for x, y, r in ((22, 80, 5), (16, 104, 5), (24, 126, 4.5), (14, 146, 4)):
        g += f'    <circle cx="{x}" cy="{y}" r="{r}" fill="#7CC8FF" {st(2.5)}/>\n'
    g += '    <path d="M96 104 H188" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round" opacity="0.7"/>\n'
    diagonal("dus", g, 36, defs)


def towel() -> None:
    # Havlu (190x160): katlanmış pembe havlu, iki beyaz şerit, kıvrık köşe, püsküller
    defs = radial("havlu", [(0, "#FFE4EE"), (0.6, "#FF9FC4"), (1, "#E86A9A")])
    body = ""
    for k in range(8):
        x = 40 + k * 16
        body += f'  <path d="M{x} 128 L{x - 3} 148" stroke="{OUT}" stroke-width="9" stroke-linecap="round"/>\n'
        body += f'  <path d="M{x} 128 L{x - 3} 148" stroke="#FF9FC4" stroke-width="4" stroke-linecap="round"/>\n'
    body += f'  <path d="M28 40 Q90 26 166 36 Q178 80 168 128 Q100 138 28 130 Q18 84 28 40 Z" fill="url(#havlu)" {st()}/>\n'
    body += '  <path d="M30 108 Q100 118 168 108" fill="none" stroke="#FFFFFF" stroke-width="9" stroke-linecap="round" opacity="0.9"/>\n'
    body += '  <path d="M30 94 Q100 104 168 94" fill="none" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round" opacity="0.9"/>\n'
    body += f'  <path d="M166 36 Q138 44 130 76 Q156 66 172 70 Z" fill="#FFD6E6" {st(6)}/>\n'
    body += shine(66, 56, 18, 6, -8, 0.7)
    TIPS["havlu"] = (0.5, 0.5)
    write("havlu.svg", 190, 160, body, defs)


def comb() -> None:
    # Tarak (230x120): mavi sırt, aşağı inen yuvarlak uçlu dişler; uç ortada (dişlerin ortası)
    defs = linear("tarak", [(0, "#BFE4FF"), (0.5, "#6FB6F0"), (1, "#3C8EE0")])
    teeth = ""
    for k in range(13):
        x = 32 + k * 14
        teeth += f'<rect x="{x - 4.5}" y="40" width="9" height="{60 if k % 2 == 0 else 56}" rx="4.5"/>'
    body = f'  <g fill="{OUT}" {st(10)}>{teeth}</g>\n  <g fill="#6FB6F0">{teeth}</g>\n'
    body += f'  <rect x="16" y="20" width="198" height="34" rx="16" fill="url(#tarak)" {st()}/>\n'
    body += '  <path d="M32 30 H196" stroke="#FFFFFF" stroke-width="6" stroke-linecap="round" opacity="0.6"/>\n'
    TIPS["tarak"] = (0.5, 0.6)
    write("tarak.svg", 230, 120, body, defs)


def scissors() -> None:
    # Makas: yatay çizilir (yuvarlak uçlu kısa ağızlar solda, açık), sağda iki renkli tutma halkası; çocuk makası gibi
    defs = linear("agiz", [(0, "#FFFFFF"), (0.5, "#D3E2F2"), (1, "#8EA8CC")]) + linear("sap", [(0, "#FFE27A"), (1, "#FF9F40")])
    g = ""
    for sign in (-1, 1):
        # Ağız: uçtan pime kalınlaşan yuvarlak uçlu bıçak (hafif açık)
        def y(d: float) -> float:
            return 110 + sign * d
        g += (f'    <path d="M120 {y(2)} L120 {y(26)} Q74 {y(32)} 40 {y(24)} Q28 {y(18)} 36 {y(8)} Q74 {y(4)} 120 {y(2)} Z" '
              f'fill="url(#agiz)" {st(6)}/>\n')
        g += f'    <path d="M50 {y(13)} L108 {y(14)}" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round" opacity="0.8"/>\n'
    for sign, color in ((-1, "url(#sap)"), (1, "#FF7AA8")):
        cy = 110 + sign * 30
        g += f'    <path d="M114 110 L150 {cy}" stroke="{OUT}" stroke-width="22" stroke-linecap="round"/>\n'
        g += f'    <path d="M114 110 L150 {cy}" stroke="{"#FFB347" if sign < 0 else "#FF7AA8"}" stroke-width="12" stroke-linecap="round"/>\n'
        g += f'    <ellipse cx="174" cy="{cy}" rx="30" ry="22" fill="{color}" {st()}/>\n'
        g += f'    <ellipse cx="176" cy="{cy}" rx="15" ry="9" fill="#FFFFFF" {st(5)}/>\n'
    g += f'    <circle cx="116" cy="110" r="9" fill="#FFD23F" {st(5)}/>\n'
    diagonal("makas", g, 34, defs)


# --- Aksesuarlar (serbest süsleme) ---

def accessories() -> None:
    # Fiyonk (160x110): kırmızı iki kanat, ortada düğüm, puantiyeli
    defs = radial("fiyonk", [(0, "#FFB3C9"), (0.6, "#FF4D7A"), (1, "#D92E5C")])
    body = f'  <path d="M80 55 Q40 8 18 26 Q4 55 18 84 Q40 102 80 55 Z" fill="url(#fiyonk)" {st()}/>\n'
    body += f'  <path d="M80 55 Q120 8 142 26 Q156 55 142 84 Q120 102 80 55 Z" fill="url(#fiyonk)" {st()}/>\n'
    for x, y in ((34, 44), (30, 70), (126, 44), (130, 70), (50, 58), (110, 58)):
        body += f'  <circle cx="{x}" cy="{y}" r="5" fill="#FFFFFF" opacity="0.85"/>\n'
    body += f'  <rect x="64" y="36" width="32" height="38" rx="12" fill="#FF6B8F" {st()}/>\n'
    body += shine(72, 46, 6, 3, -20, 0.8)
    write("aksesuar_fiyonk.svg", 160, 110, body, defs)
    # Şapka (170x140): mor parti şapkası değil, küçük mor silindir şapka; sarı kurdele ve yıldız
    defs = linear("sapka", [(0, "#C7A6FF"), (0.5, "#9A6BF0"), (1, "#7448C8")], 1, 0)
    body = f'  <ellipse cx="85" cy="112" rx="76" ry="20" fill="url(#sapka)" {st()}/>\n'
    body += f'  <path d="M38 108 L44 24 Q85 10 126 24 L132 108 Q85 122 38 108 Z" fill="url(#sapka)" {st()}/>\n'
    body += f'  <path d="M41 84 Q85 96 129 84 L131 102 Q85 114 39 102 Z" fill="#FFD23F" {st(5)}/>\n'
    body += f'  <path d="{path(star_points(85, 58, 18, 8))}" fill="#FFE27A" {st(5)}/>\n'
    body += shine(58, 40, 6, 16, 4, 0.55)
    write("aksesuar_sapka.svg", 170, 140, body, defs)
    # Gözlük (200x90): kalp biçimli pembe camlı yıldız gözlük
    defs = linear("cam", [(0, "#FFD0E4"), (1, "#FF8FC0")])
    body = f'  <path d="M88 38 Q100 30 112 38" fill="none" {st(8)}/>\n'
    body += f'  <path d="M8 34 L22 40 M192 34 L178 40" {st(8)}/>\n'
    for cx in (52, 148):
        body += f'  <path d="{path(heart_points(cx, 48, 38))}" fill="url(#cam)" stroke="#FF4D7A" stroke-width="16" stroke-linejoin="round"/>\n'
        body += f'  <path d="{path(heart_points(cx, 48, 38))}" fill="none" {st(5)}/>\n'
        body += shine(cx - 12, 38, 8, 4, -30, 0.85)
    write("aksesuar_gozluk.svg", 200, 90, body, defs)
    # Taç (170x120): altın, üç sivri uçlu, uçlarında inci, ortada kırmızı taş
    defs = linear("tac", [(0, "#FFF6B0"), (0.5, "#FFD23F"), (1, "#E8A21E")])
    crown = [(20, 104), (16, 34), (52, 66), (85, 18), (118, 66), (154, 34), (150, 104)]
    body = f'  <path d="{path(crown)}" fill="url(#tac)" {st()}/>\n'
    body += f'  <rect x="18" y="86" width="134" height="20" rx="6" fill="#FFC21A" {st(5)}/>\n'
    for x, y in ((16, 30), (85, 14), (154, 30)):
        body += f'  <circle cx="{x}" cy="{y}" r="9" fill="#FFFFFF" {st(4)}/>\n'
    body += f'  <circle cx="85" cy="70" r="12" fill="#FF4D6A" {st(5)}/>\n'
    for x in (45, 125):
        body += f'  <circle cx="{x}" cy="96" r="6" fill="#4FA8FF" {st(3.5)}/>\n'
    body += shine(80, 64, 4, 2.5, -20, 0.9)
    write("aksesuar_tac.svg", 170, 120, body, defs)
    # Çiçek (140x140): sarı göbekli pembe papatya, iki yeşil yaprak
    defs = radial("cicek", [(0, "#FFE0EC"), (0.55, "#FF8FB8"), (1, "#E85A8F")])
    body = ""
    for a in (-0.5, 3.6):
        x, y = 70 + 52 * math.cos(a), 70 + 52 * math.sin(a)
        body += f'  <ellipse cx="{x:.1f}" cy="{y:.1f}" rx="24" ry="12" transform="rotate({math.degrees(a):.0f} {x:.1f} {y:.1f})" fill="#5CC95C" {st(5)}/>\n'
    petals = "".join(f'<ellipse cx="{70 + 30 * math.cos(math.tau * k / 8):.1f}" cy="{70 + 30 * math.sin(math.tau * k / 8):.1f}" rx="20" ry="14" '
                     f'transform="rotate({360 * k / 8:.0f} {70 + 30 * math.cos(math.tau * k / 8):.1f} {70 + 30 * math.sin(math.tau * k / 8):.1f})"/>' for k in range(8))
    body += besle.outlined(petals, "url(#cicek)", 11)
    body += f'  <circle cx="70" cy="70" r="18" fill="#FFD23F" {st(5)}/>\n'
    body += '  <circle cx="64" cy="64" r="6" fill="#FFF6B0"/>\n'
    write("aksesuar_cicek.svg", 140, 140, body, defs)


# --- Hizmet simgeleri (balonda; 200x200) ---

def service_icons() -> None:
    # Yıkama: şampuan köpüğü baloncukları ve su damlası
    defs = radial("kopuk", [(0, "#FFFFFF"), (0.7, "#F4FAFF"), (1, "#C4DDF5")])
    body = ""
    for x, y, r in ((70, 120, 46), (128, 112, 40), (104, 70, 34), (150, 156, 26), (50, 162, 22)):
        body += f'  <circle cx="{x}" cy="{y}" r="{r}" fill="url(#kopuk)" {st()}/>\n'
        body += shine(x - r * 0.35, y - r * 0.4, r * 0.25, r * 0.12, -30, 0.9)
    body += f'  <path d="M160 22 Q178 50 178 62 A18 18 0 0 1 142 62 Q142 50 160 22 Z" fill="#7CC8FF" {st(6)}/>\n'
    write("hizmet_yikama.svg", 200, 200, body, defs)
    # Düğüm: karmakarışık saç yumağı (kıvrımlı çizgiler) ve tarak
    body = ""
    loops = "M40 110 C40 50 120 40 130 90 C140 140 70 150 70 110 C70 70 150 60 160 110 C168 150 110 170 96 140 C84 116 120 96 140 120"
    body += f'  <path d="{loops}" fill="none" stroke="{OUT}" stroke-width="26" stroke-linecap="round"/>\n'
    body += f'  <path d="{loops}" fill="none" stroke="#C98A4A" stroke-width="15" stroke-linecap="round"/>\n'
    body += f'  <path d="M40 110 L22 170 M160 110 L180 168" stroke="{OUT}" stroke-width="22" stroke-linecap="round"/>\n'
    body += '  <path d="M40 110 L22 170 M160 110 L180 168" stroke="#C98A4A" stroke-width="11" stroke-linecap="round"/>\n'
    write("hizmet_dugum.svg", 200, 200, body)
    # Kesim: uzun saç tutamı, üstünde kesik çizgi ve makas
    # Kesik çizginin altı (kesilecek uçlar) soluk; sağda büyük makas çizgiye bakar
    body = ""
    for d, opacity in (("M40 96 Q34 140 48 184 M84 96 Q82 140 88 186 M128 96 Q132 140 120 184", 0.35),
                       ("M44 16 Q38 60 40 100 M86 14 Q82 60 84 100 M126 16 Q132 60 128 100", 1.0)):
        body += f'  <g opacity="{opacity}"><path d="{d}" fill="none" stroke="{OUT}" stroke-width="24" stroke-linecap="round"/>'
        body += f'<path d="{d}" fill="none" stroke="#E8A040" stroke-width="13" stroke-linecap="round"/></g>\n'
    body += f'  <path d="M14 100 H160" stroke="{OUT}" stroke-width="7" stroke-dasharray="14 10" stroke-linecap="round"/>\n'
    for sign, color in ((-1, "#FFB347"), (1, "#FF7AA8")):
        body += f'  <path d="M180 {100 + sign * 2} L180 {100 + sign * 18} Q154 {100 + sign * 20} 136 {100 + sign * 11} Q131 {100 + sign * 4} 138 {100 + sign * 2} Z" fill="#D3E2F2" {st(5)}/>\n'
        body += f'  <ellipse cx="184" cy="{100 + sign * 30}" rx="13" ry="12" fill="{color}" {st(5)}/>\n'
    body += f'  <circle cx="180" cy="100" r="6" fill="#FFD23F" {st(4)}/>\n'
    write("hizmet_kesim.svg", 200, 200, body)


# --- Seçimli hizmetler (2. adım) ---

# Saç renkleri (ayarlar.gd HAIR_COLORS: açık, ana, koyu) ve oje renkleri (ayarlar.gd NAIL_COLORS) ile aynı
HAIR = {"sari": ("#FFF0A0", "#FFCC33", "#D99A16"), "kahve": ("#E0B48A", "#A8703F", "#774A24"),
        "kizil": ("#FFC89A", "#F07A32", "#C0521C"), "pembe": ("#FFD0E4", "#FF7AB0", "#D94C86"),
        "mavi": ("#BFE4FF", "#4FA8FF", "#2A6FC0"), "mor": ("#DCC8FF", "#A070F0", "#7448C8")}
NAIL = {"kirmizi": ("#FFB3BF", "#FF4D6A", "#C92442"), "pembe": ("#FFD0E4", "#FF7AB0", "#D94C86"),
        "mor": ("#DCC8FF", "#A070F0", "#7448C8"), "mavi": ("#BFE4FF", "#4FA8FF", "#2A6FC0"),
        "yesil": ("#C6F2B0", "#4CC24C", "#2F9A3A"), "turuncu": ("#FFD0A0", "#FF8A3D", "#E0662A")}


def dye_brushes() -> None:
    # Boya fırçası (boya_<renk>): yatay çizilir (kılları solda, boyaya batırılmış), ahşap sap sağda; çapraz yazılır
    for name, (light, main, dark) in HAIR.items():
        defs = linear("sap", [(0, "#F7D9A8"), (1, "#C98B4E")]) + radial("boya", [(0, light), (0.55, main), (1, dark)])
        g = f'    <rect x="104" y="98" width="104" height="24" rx="12" fill="url(#sap)" {st()}/>\n'
        g += f'    <rect x="86" y="92" width="26" height="36" rx="6" fill="#D3E2F2" {st(6)}/>\n'
        g += f'    <path d="M88 88 L40 82 Q20 110 40 138 L88 132 Z" fill="#FFF6E0" {st()}/>\n'
        g += f'    <path d="M78 86 L40 82 Q20 110 40 138 L78 134 Q68 110 78 86 Z" fill="url(#boya)" {st(5)}/>\n'
        g += f'    <circle cx="26" cy="126" r="8" fill="{main}" {st(4)}/>\n'
        g += '    <path d="M120 104 H196" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round" opacity="0.6"/>\n'
        diagonal(f"boya_{name}", g, 30, defs)


def clips() -> None:
    # Tokalar (toka_<şekil>, 150x150): beyaz kesim kenarlı parlak süs, altında gümüş çıtçıt
    shapes = {
        "yildiz": (f'<path d="{path(star_points(75, 72, 56, 26))}"/>', ("#FFF6B0", "#FFD23F", "#E8A21E")),
        "kalp": (f'<path d="{path(heart_points(75, 76, 54))}"/>', ("#FFB3C9", "#FF4D7A", "#D92E5C")),
        "cicek": ("".join(f'<circle cx="{75 + 30 * math.cos(math.tau * k / 5 - math.pi / 2):.1f}" cy="{74 + 30 * math.sin(math.tau * k / 5 - math.pi / 2):.1f}" r="24"/>' for k in range(5)),
                  ("#E8D8FF", "#B08CFF", "#7E5AD8")),
        "kelebek": ('<path d="M75 74 Q40 10 16 34 Q4 70 70 80 Z"/><path d="M75 74 Q110 10 134 34 Q146 70 80 80 Z"/>'
                    '<path d="M72 80 Q28 90 30 118 Q48 136 74 90 Z"/><path d="M78 80 Q122 90 120 118 Q102 136 76 90 Z"/>',
                    ("#BFF0FF", "#4FC8E8", "#2A8FC0")),
    }
    for name, (shape, (light, main, dark)) in shapes.items():
        defs = radial("toka", [(0, light), (0.6, main), (1, dark)])
        body = f'  <rect x="35" y="116" width="80" height="20" rx="10" fill="#D3E2F2" {st(6)}/>\n'
        body += f'  <g fill="#FFFFFF" stroke="#FFFFFF" stroke-width="16" stroke-linejoin="round">{shape}</g>\n'
        body += f'  <g fill="none" {st(5)}>{shape}</g>\n'
        body += f'  <g fill="url(#toka)">{shape}</g>\n'
        if name == "cicek":
            body += f'  <circle cx="75" cy="74" r="16" fill="#FFD23F" {st(5)}/>\n'
        if name == "kelebek":
            body += f'  <rect x="69" y="52" width="12" height="52" rx="6" fill="{OUT}"/>\n'
        body += shine(58, 52, 10, 5, -30, 0.85)
        write(f"toka_{name}.svg", 150, 150, body, defs)


def nail_polish() -> None:
    # Oje (oje_<renk>): yatay çizilir; sağda renkli şişe (ters tutulmuş), solda kapaktan çıkan fırça ve ucundaki damla
    for name, (light, main, dark) in NAIL.items():
        defs = linear("sise", [(0, light), (0.5, main), (1, dark)])
        g = f'    <rect x="130" y="72" width="70" height="76" rx="22" fill="url(#sise)" {st()}/>\n'
        g += '    <path d="M146 84 Q142 110 146 136" stroke="#FFFFFF" stroke-width="7" stroke-linecap="round" opacity="0.6" fill="none"/>\n'
        g += f'    <rect x="86" y="90" width="50" height="40" rx="8" fill="#4A4A5E" {st(6)}/>\n'
        g += f'    <rect x="40" y="104" width="50" height="12" rx="6" fill="#D3E2F2" {st(5)}/>\n'
        g += f'    <path d="M44 96 Q22 110 44 124 Z" fill="{main}" {st(5)}/>\n'
        diagonal(f"oje_{name}", g, 30, defs)


def service_icons_2() -> None:
    # Boya: renkli üç saç tutamı ve fırça; toka: saç topuzu ve yıldız toka; tırnak: pati ve üç beyaz tırnak (balon
    # tırnakları istenen ojenin rengine boyar: NAIL_SPOTS)
    body = ""
    for x, color in ((50, "#FF7AB0"), (100, "#4FA8FF"), (150, "#A070F0")):
        d = f"M{x} 30 Q{x - 14} 100 {x + 4} 170"
        body += f'  <path d="{d}" fill="none" stroke="{OUT}" stroke-width="30" stroke-linecap="round"/>\n'
        body += f'  <path d="{d}" fill="none" stroke="{color}" stroke-width="19" stroke-linecap="round"/>\n'
    write("hizmet_boya.svg", 200, 200, body)
    body = f'  <circle cx="100" cy="70" r="46" fill="#E8A040" {st()}/>\n'
    body += f'  <path d="M40 180 Q44 110 100 104 Q156 110 160 180 Z" fill="#E8A040" {st()}/>\n'
    body += f'  <path d="{path(star_points(100, 112, 34, 15))}" fill="#FFD23F" {st(6)}/>\n'
    body += shine(84, 52, 12, 6, -30, 0.7)
    write("hizmet_toka.svg", 200, 200, body)
    body = f'  <ellipse cx="100" cy="124" rx="70" ry="58" fill="#F5C08A" {st()}/>\n'
    for x, y in NAIL_SPOTS:
        body += f'  <ellipse cx="{x}" cy="{y}" rx="17" ry="20" fill="#F5C08A" {st()}/>\n'
        body += f'  <ellipse cx="{x}" cy="{y - 6}" rx="10" ry="11" fill="#FFFFFF" {st(4)}/>\n'
    body += f'  <ellipse cx="100" cy="136" rx="30" ry="24" fill="#FFB3C9" {st(5)}/>\n'
    write("hizmet_tirnak.svg", 200, 200, body)


# --- Fön ve bukle (3. adım) ---

def dryer() -> None:
    # Fön makinesi: yatay çizilir (ağzı solda), tombul gövde, arkada ızgaralı kapak, aşağı inen sap; ağızdan sıcak
    # olmayan hava çizgileri (mavi)
    defs = linear("govde", [(0, "#C9F0FF"), (0.5, "#7FD0F5"), (1, "#3FA0D8")]) + linear("sap", [(0, "#FFB3D1"), (1, "#E8609A")])
    g = f'    <path d="M150 120 L166 188 Q168 200 156 202 L144 202 Q132 202 130 190 L120 128 Z" fill="url(#sap)" {st()}/>\n'
    g += f'    <rect x="148" y="160" width="16" height="10" rx="4" fill="#FFFFFF" {st(4)}/>\n'
    g += f'    <path d="M44 86 L84 76 L84 144 L44 134 Z" fill="#5BA6E8" {st()}/>\n'
    g += f'    <rect x="76" y="62" width="104" height="96" rx="46" fill="url(#govde)" {st()}/>\n'
    g += f'    <circle cx="170" cy="110" r="34" fill="#FFFFFF" {st()}/>\n'
    for k in range(3):
        y = 96 + k * 14
        g += f'    <path d="M156 {y} H184" stroke="{OUT}" stroke-width="5" stroke-linecap="round"/>\n'
    g += '    <path d="M92 80 Q120 70 148 76" stroke="#FFFFFF" stroke-width="7" stroke-linecap="round" fill="none" opacity="0.8"/>\n'
    for y, w in ((90, 22), (110, 28), (130, 22)):
        g += f'    <path d="M{36 - w} {y} H30" stroke="#9AD3FF" stroke-width="7" stroke-linecap="round"/>\n'
    diagonal("fon", g, 30, defs)


def curler() -> None:
    # Bukle maşası: yatay çizilir (yuvarlak uçlu uzun silindir solda, üstünde kıskaç), pembe sap sağda; ucunda
    # küçük yıldız parıltı (sıcaklık çağrışımı yok)
    defs = linear("namlu", [(0, "#FFFFFF"), (0.5, "#D9DEF0"), (1, "#9AA6C8")]) + linear("sap", [(0, "#FFC6DE"), (1, "#E8609A")])
    g = f'    <rect x="30" y="94" width="112" height="32" rx="16" fill="url(#namlu)" {st()}/>\n'
    g += f'    <path d="M48 90 Q60 74 140 80 L184 70 Q194 68 194 78 L194 84 Q194 90 186 90 L140 94 Q70 90 48 98 Z" fill="#C4CCE6" {st(6)}/>\n'
    g += f'    <rect x="132" y="92" width="78" height="38" rx="18" fill="url(#sap)" {st()}/>\n'
    g += f'    <circle cx="150" cy="111" r="7" fill="#FFD23F" {st(4)}/>\n'
    g += '    <path d="M162 102 H200" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round" opacity="0.7"/>\n'
    g += '    <path d="M46 104 H126" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round" opacity="0.8"/>\n'
    diagonal("masa", g, 36, defs)


def service_icons_3() -> None:
    # Fön: kabarık saç tutamları ve sağda fön makinesi, aralarında hava çizgileri
    body = ""
    for d in ("M40 170 Q20 120 46 80 Q56 60 50 36", "M76 172 Q64 120 86 76 Q96 56 92 30", "M112 172 Q108 130 122 96"):
        body += f'  <path d="{d}" fill="none" stroke="{OUT}" stroke-width="28" stroke-linecap="round"/>\n'
        body += f'  <path d="{d}" fill="none" stroke="#E8A040" stroke-width="16" stroke-linecap="round"/>\n'
    body += f'  <rect x="134" y="40" width="58" height="46" rx="20" fill="#7FD0F5" {st(6)}/>\n'
    body += f'  <path d="M122 50 L138 46 L138 80 L122 76 Z" fill="#5BA6E8" {st(5)}/>\n'
    body += f'  <path d="M170 82 L176 120 L162 120 L156 84 Z" fill="#FF8FC0" {st(5)}/>\n'
    for y in (52, 64, 76):
        body += f'  <path d="M114 {y} H100" stroke="#9AD3FF" stroke-width="6" stroke-linecap="round"/>\n'
    write("hizmet_fon.svg", 200, 200, body)
    # Bukle: kıvırcık iki tutam ve düz bir tutam (desen)
    body = ""
    for x, curly in ((46, True), (100, False), (154, True)):
        if curly:
            d = f"M{x} 24 " + " ".join(f"Q{x + (22 if k % 2 == 0 else -22)} {40 + k * 30} {x} {54 + k * 30}" for k in range(5))
        else:
            d = f"M{x} 24 Q{x - 8} 100 {x + 2} 176"
        body += f'  <path d="{d}" fill="none" stroke="{OUT}" stroke-width="26" stroke-linecap="round"/>\n'
        body += f'  <path d="{d}" fill="none" stroke="#FF7AB0" stroke-width="14" stroke-linecap="round"/>\n'
    write("hizmet_bukle.svg", 200, 200, body)


# --- Final ekranı karakteri (4. adım) ---

def happy_face(name: str) -> str:
    # Mutlu yüz (256 tuval; Tamirhane svg_uret.py'deki gibi): kapalı yay gözler, pembe yanaklar, gülen ağız
    f = besle.FACES[name]
    y, dx, rx, ry = f["eye"]
    face = ""
    for x in (128 - dx, 128 + dx):
        face += f'  <path d="M{x - rx} {y + 4} Q{x} {y - ry - 2} {x + rx} {y + 4}" fill="none" stroke="{OUT}" stroke-width="6" stroke-linecap="round"/>\n'
    cy, cdx = f["cheek"]
    face += "".join(f'  <ellipse cx="{x:g}" cy="{cy:g}" rx="17" ry="10" fill="url(#yanak)"/>\n' for x in (128 - cdx, 128 + cdx))
    my, mw = f["mouth"]
    k = mw / 13.0
    face += (f'  <path d="M{128 - 16 * k:.1f} {my} Q128 {my - 3} {128 + 16 * k:.1f} {my} Q{128 + 14 * k:.1f} {my + 22 * k:.1f} 128 {my + 22 * k:.1f} '
             f'Q{128 - 14 * k:.1f} {my + 22 * k:.1f} {128 - 16 * k:.1f} {my} Z" fill="#8A2A4A" {st(5)}/>\n')
    face += (f'  <path d="M{128 - 10 * k:.1f} {my + 14 * k:.1f} Q128 {my + 8 * k:.1f} {128 + 10 * k:.1f} {my + 14 * k:.1f} '
             f'Q128 {my + 21 * k:.1f} {128 - 10 * k:.1f} {my + 14 * k:.1f} Z" fill="#FF8FB0"/>\n')
    return face


def card_stylist() -> None:
    # Final ekranı karakteri: pembe kuaför önlüklü, cebinde makas, sağ elinde tarak tutan, kulağında fiyonk olan tavşan
    bd, b, hd, h = besle.ANIMALS["tavsan"]()
    head_defs = "".join(line + "\n" for line in hd.splitlines() if line and line not in bd)
    defs = bd + head_defs + besle.EYE_DEFS + radial("onluk", [(0, "#FFD0E4"), (0.6, "#FF8FC0"), (1, "#E85A9A")])
    defs += linear("tarak", [(0, "#C9F0FF"), (1, "#4FA8FF")])
    # Önlük: gövdenin önünde, boyundan inen askı, cep ve cepte makas
    apron = f'  <path d="M86 206 Q84 178 100 172 L156 172 Q172 178 170 206 Z" fill="url(#onluk)" {st(7)}/>\n'
    apron += f'  <path d="M104 174 Q128 158 152 174" fill="none" stroke="#E85A9A" stroke-width="7" stroke-linecap="round"/>\n'
    apron += f'  <rect x="112" y="186" width="32" height="16" rx="6" fill="#FFFFFF" {st(4)}/>\n'
    apron += f'  <path d="M118 186 L124 170 M138 186 L132 170" stroke="{OUT}" stroke-width="5" stroke-linecap="round"/>\n'
    apron += f'  <circle cx="122" cy="168" r="5" fill="#FFB347" {st(3)}/>\n  <circle cx="134" cy="168" r="5" fill="#FF7AA8" {st(3)}/>\n'
    for x, y in ((96, 196), (160, 194)):
        apron += f'  <circle cx="{x}" cy="{y}" r="3.5" fill="#FFFFFF" opacity="0.85"/>\n'
    feet = "".join(line + "\n" for line in b.splitlines() if 'cy="238"' in line)
    # Tarak: sağ elde, yukarı kalkık; dişleri sola bakar
    comb = f'  <g transform="rotate(-35 214 150)"><rect x="196" y="112" width="36" height="22" rx="8" fill="url(#tarak)" {st(5)}/>\n'
    for k in range(6):
        comb += f'  <path d="M{200 + k * 6} 134 V164" stroke="{OUT}" stroke-width="8" stroke-linecap="round"/>\n'
        comb += f'  <path d="M{200 + k * 6} 134 V162" stroke="#4FA8FF" stroke-width="3.5" stroke-linecap="round"/>\n'
    comb += '  </g>\n'
    comb += f'  <circle cx="190" cy="196" r="15" fill="url(#ten)" {st(6)}/>\n'
    comb += f'  <path d="M190 196 L204 168" stroke="{OUT}" stroke-width="16" stroke-linecap="round"/>\n'
    comb += '  <path d="M190 196 L204 168" stroke="#F8EEF8" stroke-width="7" stroke-linecap="round"/>\n'
    # Fiyonk: sol kulağın dibinde
    bow = f'  <path d="M88 70 L66 56 L66 86 Z M88 70 L110 56 L110 86 Z" fill="#FF7AB0" {st(5)}/>\n'
    bow += f'  <circle cx="88" cy="70" r="7" fill="#FFD23F" {st(4)}/>\n'
    write("kart_kuafor.svg", 256, 256, b + apron + feet + h + happy_face("tavsan") + bow + comb, defs)


# Menü kapağının müşterileri: hayvan (Besle'nin çizimi), mutlu yüz, başında kıvırcık renkli saç (iki sıra yuvarlak
# bukle, ayarlar.gd HAIR yerinde); saç renkleri ayarlar.gd HAIR_COLORS ile aynı (açık, ana, koyu)
CARD_CUSTOMERS = {
    "kedi": ("#FFD0E4", "#FF7AB0", "#D94C86"),
    "kopek": ("#BFE4FF", "#4FA8FF", "#2A6FC0"),
    "ayi": ("#FFF0A0", "#FFCC33", "#D99A16"),
    "panda": ("#DCC8FF", "#A070F0", "#7448C8"),
}
# Saçın kafadaki yeri (ayarlar.gd HAIR_DEFAULT; bu dört hayvanda ayrı değer yok)
HAIR_CENTER = (128, 134)
HAIR_RADIUS = 64


def card_customers() -> None:
    cx, cy = HAIR_CENTER
    for name, (light, main, dark) in CARD_CUSTOMERS.items():
        bd, b, hd, h = besle.ANIMALS[name]()
        head_defs = "".join(line + "\n" for line in hd.splitlines() if line and line not in bd)
        defs = bd + head_defs + besle.EYE_DEFS
        balls = []
        # Dış sıra başın kenarında, iç sıra tepede (gözlere inmez)
        for k in range(9):
            a = math.radians(-160 + k * 140 / 8)
            balls.append((cx + math.cos(a) * HAIR_RADIUS, cy + math.sin(a) * HAIR_RADIUS - 6, HAIR_RADIUS * 0.28))
        for k in range(4):
            a = math.radians(-128 + k * 76 / 3)
            balls.append((cx + math.cos(a) * HAIR_RADIUS * 0.72, cy + math.sin(a) * HAIR_RADIUS * 0.72 - 14, HAIR_RADIUS * 0.27))
        hair = "".join(f'  <circle cx="{x:.1f}" cy="{y:.1f}" r="{r + 6:.1f}" fill="{OUT}"/>\n' for x, y, r in balls)
        hair += "".join(f'  <circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="{main}"/>\n' for x, y, r in balls)
        for x, y, r in balls:
            hair += (f'  <path d="M{x - r * 0.55:.1f} {y + r * 0.05:.1f} A{r * 0.6:.1f} {r * 0.6:.1f} 0 0 1 {x + r * 0.1:.1f} {y - r * 0.55:.1f}" '
                     f'fill="none" stroke="{light}" stroke-width="5" stroke-linecap="round"/>\n')
            hair += f'  <path d="M{x + r * 0.2:.1f} {y + r * 0.75:.1f} Q{x + r * 0.7:.1f} {y + r * 0.6:.1f} {x + r * 0.8:.1f} {y + r * 0.1:.1f}" fill="none" stroke="{dark}" stroke-width="4" stroke-linecap="round" opacity="0.7"/>\n'
        write(f"kart_musteri_{name}.svg", 256, 256, b + h + happy_face(name) + hair, defs)


# Tırnak simgesindeki parmakların yerleri (200x200; tırnak = (x, y - 6): istek_balonu.gd NAIL_SPOTS tırnakları yazar)
NAIL_SPOTS = ((52, 72), (100, 56), (148, 72))


if __name__ == "__main__":
    animals()
    shampoo()
    shower()
    towel()
    comb()
    scissors()
    accessories()
    service_icons()
    dye_brushes()
    clips()
    nail_polish()
    service_icons_2()
    dryer()
    curler()
    service_icons_3()
    card_stylist()
    card_customers()
    for name, (x, y) in sorted(TIPS.items()):
        print(f"{name}: Vector2({x:.4f}, {y:.4f})")
