# Hayvan İnşaatçıları SVG üreticisi (sadece Python standart kütüphanesi).
# Çalıştırma: python svg_uret.py   (bu klasöre ve alt klasörlerine yazar)
# Stil ve yardımcılar Hayvanları Besle'nin svg_uret.py'sinden (oradan içe aktarılır, o dosyaya dokunulmaz):
# koyu mor kalın hat, radyal gradyanlı parlak dolgular, beyaz parıltılar.
#
# - hayvanlar/<ad>_govde.svg, <ad>_kafa.svg: Hayvanları Besle'deki çizimler (256 tuval; göz ve ağız yok, onları
#   hayvan_yuzu.gd çizer). Yüz yerleri FACES (Besle) ile aynı.
# - Aletler (raf simgesi ve parmaktaki alet aynı görsel): kepce (sarı kepçe kolu ve dişli kova), mikser (beton mikseri
#   kamyonu; oluğu solda), tugla_<renk> (üç tuğlalık sıra; renkler BRICKS, ayarlar.gd BRICKS ile aynı), pencere_<şekil>
#   (kare, daire, kemer), kapi_<boy> (küçük, orta, büyük; hepsi en büyük kapının tuvalinde, böylece rafta boyları
#   karşılaştırılır), cati_<şekil> (üçgen, kubbe, düz; boyanmamış), rulo_<renk> (boya rulosu; renkler PAINTS,
#   ayarlar.gd PAINTS ile aynı), cekic (çekiç), panel (ahırın dikey tahtalı paneli), kutuk_<adet> (3-5 katlı kütük
#   yığını; vinçle iner).
#   Tuğla sırası, kapı tuvali, çatı, panel ve kütükler yapi.gd'deki ölçülerle aynı oranda çizilir (WALL_HALF, ROW_H,
#   DOOR_CANVAS, DOOR_SIZES, ROOF_HALF, roof_points, PANEL_W, BARN_H, LOG_HALF, LOG_H). Çapraz duran aletler yatay çizilip -45° döndürülür (ucu sol altta). Her aletin
#   etki ettiği uç noktası (görselin genişlik / yüksekliğine oranı) ayarlar.gd TOOLS "tip" ile aynı: çalıştırınca TIPS
#   yazdırılır.
# - kart_usta.svg: final ekranı karakteri ve menü kapağının ortası (baretli, mutlu kunduz usta; Besle'nin ayı çizimi
#   kahverengiye boyanır, kulakları küçülür, arkasına yassı kuyruk, ağzına iki ön diş eklenir).
# yildiz.svg, isilti.svg, kalp.svg Hayvanları Besle'den kopya.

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

# Tuğla renkleri ve çatı boyaları: ayarlar.gd BRICKS / PAINTS ile aynı (açık, ana, koyu)
BRICKS = {
    "kirmizi": ("#FFB4A2", "#E8674F", "#B84432"),
    "sari": ("#FFF1B0", "#FFCC4D", "#D9A21E"),
    "mavi": ("#CFEAFF", "#6FB8F0", "#3F86C4"),
    "yesil": ("#D8F5C8", "#7FD06A", "#4E9E3E"),
}
PAINTS = {
    "kirmizi": ("#FFB0B0", "#F05A5A", "#C23A3A"),
    "mavi": ("#C8E4FF", "#4F9DF0", "#2F6FC0"),
    "yesil": ("#D2F4C2", "#5CC24A", "#3A9030"),
    "mor": ("#E6D8FF", "#A274F0", "#7650C4"),
    "turuncu": ("#FFDCB4", "#FF9A3D", "#D9741E"),
}
# yapi.gd ile aynı ölçüler (u biriminde)
WALL_HALF = 0.75
ROW_H = 0.22
LOG_HALF = 0.82
LOG_H = 0.24
LOG_TIP = 0.97
PANEL_W = 0.5
BARN_H = 1.1
LOG = ("#E8B273", "#C98B4E", "#F2CF98")
BOARD = ("#E8B679", "#B98245")
DOOR_CANVAS = (0.6, 0.94)
DOOR_BOTTOM = 0.97
DOOR_SIZES = {"kucuk": (0.3, 0.46), "orta": (0.42, 0.68), "buyuk": (0.56, 0.88)}
ROOF_HALF = 0.98
ROOF_CANVAS_H = 0.8
ROOF_BASE = 0.94
MORTAR = "#F1EADF"
ROOF_BARE = ("#E6D6BB", "#C4AE8C")
DOOR_WOOD = ("#F2B07A", "#D9874A", "#A85E2C")
GLASS = ("#E8F6FF", "#9ED6FF")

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


def rrect(x: float, y: float, w: float, h: float, r: float, fill: str, width: float = 6, opacity: float = 1.0) -> str:
    return f'  <rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{r:.1f}" fill="{fill}" fill-opacity="{opacity:g}" {st(width)}/>\n'


# --- Çatı şekilleri (yapi.gd roof_points ile aynı; u biriminde, tabanın ortasına göre, y yukarı eksi) ---

def roof_points(shape: str) -> list:
    if shape == "ucgen":
        return [(-ROOF_HALF, 0.0), (0.0, -0.72), (ROOF_HALF, 0.0)]
    if shape == "kubbe":
        return [(math.cos(math.pi + math.pi * k / 32) * ROOF_HALF, math.sin(math.pi + math.pi * k / 32) * 0.66) for k in range(33)]
    return [(-ROOF_HALF, 0.0), (-ROOF_HALF, -0.24), (ROOF_HALF, -0.24), (ROOF_HALF, 0.0)]


def roof_half_width(shape: str, y: float) -> float:
    # Çatının y yüksekliğindeki yarım genişliği (kiremit çizgileri için)
    if shape == "ucgen":
        return ROOF_HALF * (1 - (-y) / 0.72)
    if shape == "kubbe":
        k = (-y) / 0.66
        return ROOF_HALF * math.sqrt(max(0.0, 1 - k * k))
    return ROOF_HALF if -y < 0.24 else 0.0


# --- Hayvanlar (Besle'deki çizimler) ---

def animals() -> None:
    for name, draw in besle.ANIMALS.items():
        bd, b, hd, h = draw()
        write(f"hayvanlar/{name}_govde.svg", 256, 256, b, bd)
        write(f"hayvanlar/{name}_kafa.svg", 256, 256, h, hd)


# --- Aletler ---

def bucket() -> None:
    # Kepçe (çapraz): sarı kalın kol, ucunda dişli gri kova, içinde toprak
    defs = linear("sari", [(0, "#FFE27A"), (1, "#F2B21E")]) + linear("kova", [(0, "#E3E8F2"), (1, "#9AA4BC")])
    g = f'    <path d="M84 98 L204 92 Q214 92 214 106 Q214 120 204 120 L84 122 Z" fill="url(#sari)" {st()}/>\n'
    g += f'    <circle cx="200" cy="106" r="7" fill="#FFFFFF" {st(4)}/>\n'
    g += f'    <circle cx="92" cy="110" r="9" fill="#9AA4BC" {st(5)}/>\n'
    g += f'    <path d="M96 78 Q100 140 72 150 L22 150 Q14 112 30 80 Z" fill="url(#kova)" {st()}/>\n'
    g += f'    <path d="M30 82 Q56 70 94 80 Q86 96 60 96 Q38 96 30 82 Z" fill="#B9835A" {st(5)}/>\n'
    for y in (100, 118, 136):
        g += f'    <path d="M22 {y - 7} L8 {y} L22 {y + 7} Z" fill="#E3E8F2" {st(4)}/>\n'
    g += '    <path d="M40 106 Q42 128 56 138" fill="none" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round" opacity="0.6"/>\n'
    diagonal("kepce", g, 14, defs)


def mixer() -> None:
    # Beton mikseri (260x170): sağda mavi kabin, ortada turuncu-beyaz çizgili tambur, solda aşağı bakan oluk (uç)
    defs = linear("kabin", [(0, "#9CD3FF"), (1, "#4F9DF0")]) + linear("tambur", [(0, "#FFC27A"), (1, "#FF8A2A")])
    body = f'  <path d="M6 130 L44 104 L58 112 L22 146 Z" fill="#C3C7D3" {st(5)}/>\n'
    body += f'  <path d="M12 136 L46 110" stroke="#9298AB" stroke-width="4" stroke-linecap="round"/>\n'
    body += rrect(40, 104, 196, 30, 8, "#7A84A0")
    body += f'  <path d="M172 54 L222 54 Q246 56 248 84 L250 120 L172 120 Z" fill="url(#kabin)" {st()}/>\n'
    body += f'  <path d="M186 66 L220 66 Q234 68 236 88 L186 88 Z" fill="#E8F6FF" {st(5)}/>\n'
    body += f'  <g transform="rotate(-14 104 84)"><ellipse cx="104" cy="84" rx="70" ry="46" fill="url(#tambur)" {st()}/>\n'
    for x in (66, 92, 118, 144):
        body += f'    <path d="M{x} 44 Q{x + 16} 84 {x} 124" fill="none" stroke="#FFFFFF" stroke-width="9" opacity="0.85"/>\n'
    body += f'    <ellipse cx="104" cy="84" rx="70" ry="46" fill="none" {st()}/></g>\n'
    for x in (72, 136, 212):
        body += f'  <circle cx="{x}" cy="140" r="20" fill="#4A4566" {st()}/>\n'
        body += f'  <circle cx="{x}" cy="140" r="8" fill="#D3DAE8"/>\n'
    body += shine(80, 58, 14, 6, -20, 0.7)
    TIPS["mikser"] = (0.06, 0.86)
    write("mikser.svg", 260, 170, body, defs)


def brick_row(name: str, colors: tuple) -> None:
    # Tuğla sırası (300x44 = duvarın genişliği x bir sıranın yüksekliği, u = 200): harç zemin, üç yuvarlak köşeli tuğla
    light, base, darker = colors
    u = 200.0
    w, h = WALL_HALF * 2 * u, ROW_H * u
    body = f'  <rect x="0" y="0" width="{w:g}" height="{h:g}" fill="{MORTAR}"/>\n'
    bw = w / 3
    inset = 0.018 * u
    for k in range(3):
        x = k * bw + inset
        body += rrect(x, inset, bw - inset * 2, h - inset * 2, 0.03 * u, base, 4.5)
        body += f'  <path d="M{x + 0.05 * u:.1f} {inset + 0.04 * u:.1f} H{x + bw - inset * 2 - 0.12 * u:.1f}" stroke="{light}" stroke-width="5" stroke-linecap="round"/>\n'
        body += f'  <path d="M{x + 0.06 * u:.1f} {h - inset - 0.04 * u:.1f} H{x + bw - inset * 2 - 0.06 * u:.1f}" stroke="{darker}" stroke-width="3" stroke-linecap="round" opacity="0.5"/>\n'
    body += f'  <rect x="1.5" y="1.5" width="{w - 3:g}" height="{h - 3:g}" fill="none" {st(3)}/>\n'
    TIPS[f"tugla_{name}"] = (0.5, 0.5)
    write(f"tugla_{name}.svg", w, h, body)


def window(shape: str) -> None:
    # Pencere (120x120): beyaz çerçeve, açık mavi cam, ortada artı biçiminde kayıt, cam parıltısı
    defs = linear("cam", [(0, GLASS[0]), (1, GLASS[1])])
    if shape == "kare":
        outer = '<rect x="8" y="8" width="104" height="104" rx="14"/>'
        inner = '<rect x="22" y="22" width="76" height="76" rx="6"/>'
    elif shape == "daire":
        outer = '<circle cx="60" cy="60" r="53"/>'
        inner = '<circle cx="60" cy="60" r="39"/>'
    else:
        outer = '<path d="M8 112 V60 A52 52 0 0 1 112 60 V112 Z"/>'
        inner = '<path d="M22 98 V60 A38 38 0 0 1 98 60 V98 Z"/>'
    body = f'  <g fill="#FFFFFF" {st()}>{outer}</g>\n'
    body += f'  <g fill="url(#cam)" {st(5)}>{inner}</g>\n'
    top = 22 if shape != "daire" else 21
    body += f'  <path d="M60 {top} V{120 - top} M22 60 H98" stroke="#FFFFFF" stroke-width="8"/>\n'
    body += f'  <path d="M60 {top} V{120 - top} M22 60 H98" fill="none" {st(3)}/>\n'
    body += shine(40, 42, 9, 5, -40, 0.85)
    TIPS[f"pencere_{shape}"] = (0.5, 0.5)
    write(f"pencere_{shape}.svg", 120, 120, body, defs)


def door(size: str) -> None:
    # Kapı (120x188 = en büyük kapının tuvali, u = 200): ahşap kapı tuvalin altında ortada; üstü yuvarlak, iki panel,
    # sarı tokmak; büyük kapıda yuvarlak cam
    u = 200.0
    cw, ch = DOOR_CANVAS[0] * u, DOOR_CANVAS[1] * u
    dw, dh = DOOR_SIZES[size][0] * u, DOOR_SIZES[size][1] * u
    bottom = ch * DOOR_BOTTOM
    x0, y0 = (cw - dw) / 2, bottom - dh
    defs = linear("tahta", [(0, DOOR_WOOD[0]), (1, DOOR_WOOD[1])], 1, 0)
    r = dw * 0.45
    body = f'  <path d="M{x0:.1f} {bottom:.1f} V{y0 + r:.1f} A{r:.1f} {r:.1f} 0 0 1 {x0 + dw:.1f} {y0 + r:.1f} V{bottom:.1f} Z" fill="url(#tahta)" {st()}/>\n'
    px, pw = x0 + dw * 0.18, dw * 0.64
    body += rrect(px, y0 + dh * 0.58, pw, dh * 0.3, 6, DOOR_WOOD[2], 3, 0.35)
    if size == "buyuk":
        body += f'  <circle cx="{cw / 2:.1f}" cy="{y0 + dh * 0.3:.1f}" r="{dw * 0.18:.1f}" fill="{GLASS[0]}" {st(4)}/>\n'
    else:
        body += rrect(px, y0 + dh * 0.24, pw, dh * 0.26, 6, DOOR_WOOD[2], 3, 0.35)
    knob_x, knob_y = x0 + dw * 0.8, y0 + dh * 0.52
    body += f'  <circle cx="{knob_x:.1f}" cy="{knob_y:.1f}" r="{max(5.0, dw * 0.07):.1f}" fill="#FFD23F" {st(3.5)}/>\n'
    body += f'  <path d="M{x0 + dw * 0.14:.1f} {y0 + r * 0.6:.1f} Q{x0 + dw * 0.2:.1f} {y0 + r * 0.2:.1f} {x0 + dw * 0.4:.1f} {y0 + r * 0.12:.1f}" fill="none" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round" opacity="0.6"/>\n'
    TIPS[f"kapi_{size}"] = (0.5, DOOR_BOTTOM)
    write(f"kapi_{size}.svg", cw, ch, body, defs)


def roof(shape: str) -> None:
    # Çatı (294x120 = çatının genişliği x tuval yüksekliği, u = 150): boyanmamış bej çatı, kiremit çizgileri; taban
    # tuvalin ROOF_BASE oranında
    u = 150.0
    w, h = ROOF_HALF * 2 * u, ROOF_CANVAS_H * u
    bx, by = w / 2, h * ROOF_BASE
    pts = [(bx + x * u, by + y * u) for x, y in roof_points(shape)]
    body = f'  <path d="{path(pts)}" fill="{ROOF_BARE[0]}"/>\n'
    for k in range(1, 4):
        y = -k * 0.17
        half = roof_half_width(shape, y) * u - 6
        if half > 8:
            body += f'  <path d="M{bx - half:.1f} {by + y * u:.1f} H{bx + half:.1f}" stroke="{ROOF_BARE[1]}" stroke-width="4" stroke-linecap="round"/>\n'
    body += f'  <path d="{path(pts)}" fill="none" {st(5)}/>\n'
    TIPS[f"cati_{shape}"] = (0.5, ROOF_BASE)
    write(f"cati_{shape}.svg", w, h, body)


def roller(name: str, colors: tuple) -> None:
    # Boya rulosu (çapraz): tahta sap, gümüş tel, ucunda boyalı kalın rulo
    light, base, darker = colors
    defs = linear("tahta", [(0, "#F7CF94"), (1, "#C98B4E")]) + linear("boya", [(0, light), (0.5, base), (1, darker)])
    g = f'    <path d="M128 104 L204 100 Q214 100 214 110 Q214 120 204 120 L128 116 Z" fill="url(#tahta)" {st(6)}/>\n'
    g += f'    <path d="M128 110 H98 V74 H56" fill="none" stroke="{OUT}" stroke-width="13" stroke-linejoin="round" stroke-linecap="round"/>\n'
    g += '    <path d="M128 110 H98 V74 H56" fill="none" stroke="#D3DAE8" stroke-width="5" stroke-linejoin="round" stroke-linecap="round"/>\n'
    g += rrect(36, 46, 40, 128, 16, "url(#boya)")
    g += f'    <path d="M46 60 V160" stroke="{light}" stroke-width="6" stroke-linecap="round" opacity="0.8"/>\n'
    for y in (150, 168):
        g += f'    <circle cx="{56 + (y - 150) * 0.4:.0f}" cy="{y + 14}" r="5" fill="{base}" {st(3)}/>\n'
    diagonal(f"rulo_{name}", g, 56, defs)


def brick_icon(name: str, colors: tuple) -> None:
    # Raftaki tuğla simgesi (120x100): üç tuğlalık küçük yığın (ince uzun tuğla sırası rafta seçilemeyecek kadar küçük
    # kalıyordu); parmaktaki alet yine tugla_<renk>.svg
    light, base, darker = colors
    body = ""
    for x, y in ((6, 52), (62, 52), (34, 8)):
        body += rrect(x, y, 52, 40, 8, base, 5)
        body += f'  <path d="M{x + 9} {y + 10} H{x + 34}" stroke="{light}" stroke-width="5" stroke-linecap="round"/>\n'
    write(f"tugla_{name}_ikon.svg", 120, 100, body)


def hammer() -> None:
    # Çekiç (çapraz): tahta sap, ucunda gri dikey baş; uç (vuran yüz) başın sol kenarı
    defs = linear("tahta", [(0, "#F7CF94"), (1, "#C98B4E")]) + linear("demir", [(0, "#E3E8F2"), (1, "#8E98B0")], 1, 0)
    g = f'    <path d="M66 102 L202 98 Q212 98 212 110 Q212 122 202 122 L66 118 Z" fill="url(#tahta)" {st(6)}/>\n'
    g += f'    <rect x="176" y="98" width="14" height="24" rx="3" fill="#FF7A7A" {st(4)}/>\n'
    g += rrect(24, 70, 50, 80, 12, "url(#demir)")
    g += f'    <path d="M34 80 V140" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round" opacity="0.6"/>\n'
    diagonal("cekic", g, 24, defs)


def barn_panel() -> None:
    # Ahır paneli (100x220 = PANEL_W x BARN_H, u = 200): dikey tahtalar, üstte ve altta enine kuşak (yapi.gd _draw_panel)
    u = 200.0
    w, h = PANEL_W * u, BARN_H * u
    body = f'  <rect x="0" y="0" width="{w:g}" height="{h:g}" fill="{BOARD[0]}"/>\n'
    for k in range(1, 4):
        body += f'  <path d="M{w * k / 4:g} 0 V{h:g}" stroke="{BOARD[1]}" stroke-width="3.5"/>\n'
    for y in (0.1 * u, h - 0.1 * u):
        body += f'  <rect x="0" y="{y - 0.05 * u:g}" width="{w:g}" height="{0.1 * u:g}" fill="{BOARD[1]}"/>\n'
    body += f'  <rect x="2.5" y="2.5" width="{w - 5:g}" height="{h - 5:g}" fill="none" {st(5)}/>\n'
    TIPS["panel"] = (0.5, 0.5)
    write("panel.svg", w, h, body)


def log_stack(count: int) -> None:
    # Kütük yığını (LOG_HALF x count kat, u = 150): yuvarlak uçlu kütükler, uçlarında yıllık halkalar (yapi.gd _draw_log);
    # yığının altı tuvalin LOG_TIP oranında
    u = 150.0
    w = LOG_HALF * 2 * u
    h = count * LOG_H * u / LOG_TIP
    body = ""
    for i in range(count):
        y = h * LOG_TIP - (i + 1) * LOG_H * u
        rx, ry, rw, rh = 1.5, y + 1.5, w - 3, LOG_H * u - 3
        body += rrect(rx, ry, rw, rh, rh / 2, LOG[1], 4.5)
        body += f'  <path d="M{rx + rh * 0.8:.1f} {ry + rh * 0.3:.1f} H{rx + rw - rh * 1.2:.1f}" stroke="{LOG[0]}" stroke-width="5" stroke-linecap="round"/>\n'
        for side in (-1, 1):
            cx = w / 2 + side * (LOG_HALF - LOG_H * 0.5) * u
            cy = y + LOG_H * u * 0.5
            r = LOG_H * 0.42 * u
            body += f'  <circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r:.1f}" fill="{LOG[2]}" {st(4)}/>\n'
            body += f'  <circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r * 0.6:.1f}" fill="none" stroke="{LOG[1]}" stroke-width="2.5"/>\n'
            body += f'  <circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r * 0.22:.1f}" fill="{LOG[1]}"/>\n'
    TIPS[f"kutuk_{count}"] = (0.5, LOG_TIP)
    write(f"kutuk_{count}.svg", w, h, body)


# --- Final ekranı karakteri ---

def happy_face(name: str) -> str:
    # Mutlu yüz (256 tuval): kapalı yay gözler, pembe yanaklar, açık gülen ağız; FACES'ten (Hayvan Pastanesi'ndeki gibi)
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


def helmet(cx: float, cy: float) -> str:
    # Sarı baret (hayvan.gd _draw_helmet ile aynı): kubbe, ortada sırt, önde siper; (cx, cy) siperin ortası
    dome = " L".join(f"{cx + math.cos(math.pi + math.pi * k / 24) * 58:.1f} {cy + math.sin(math.pi + math.pi * k / 24) * 44:.1f}" for k in range(25))
    out = f'  <path d="M{dome} Z" fill="#FFCF3D" {st(6)}/>\n'
    out += f'  <path d="M{cx - 10} {cy - 43} L{cx + 10} {cy - 43} L{cx + 12} {cy} L{cx - 12} {cy} Z" fill="#E8A51E"/>\n'
    out += f'  <rect x="{cx - 72}" y="{cy - 6}" width="144" height="18" rx="9" fill="#FFCF3D" {st(6)}/>\n'
    out += f'  <circle cx="{cx - 28}" cy="{cy - 26}" r="8" fill="#FFFFFF" opacity="0.7"/>\n'
    return out


def card_builder() -> None:
    # Kunduz usta (256 tuval): Besle'nin ayısı kahverengiye boyanır, kulakları küçülür; arkada yassı pullu kuyruk, ağızda
    # iki ön diş, başında baret
    bd, b, hd, h = besle.bear()
    swap = {"#B07A4A": "#A0663A", "#E3B98A": "#D9A877", "#E8B88A": "#7E4E2A", "#F2D2A6": "#E8C49A"}
    for old, new in swap.items():
        bd, b, hd, h = (t.replace(old, new) for t in (bd, b, hd, h))
    h = h.replace('r="26"', 'r="17"').replace('r="13"', 'r="8"').replace('cy="84"', 'cy="94"').replace('cy="86"', 'cy="95"')
    head_defs = "".join(line + "\n" for line in hd.splitlines() if line and line not in bd)
    defs = bd + head_defs + besle.EYE_DEFS
    tail = f'  <ellipse cx="196" cy="214" rx="46" ry="24" transform="rotate(-25 196 214)" fill="#6E4426" {st()}/>\n'
    for k in range(3):
        tail += f'  <path d="M{172 + k * 16} {200 + k * 4} L{186 + k * 16} {226 + k * 2}" stroke="#4E2E18" stroke-width="3" stroke-linecap="round"/>\n'
    my = besle.FACES["ayi"]["mouth"][0]
    teeth = f'  <rect x="118" y="{my - 1}" width="9" height="13" rx="2" fill="#FFFFFF" {st(3)}/>\n'
    teeth += f'  <rect x="129" y="{my - 1}" width="9" height="13" rx="2" fill="#FFFFFF" {st(3)}/>\n'
    write("kart_usta.svg", 256, 256, tail + b + h + happy_face("ayi") + teeth + helmet(128, 86), defs)


if __name__ == "__main__":
    animals()
    card_builder()
    bucket()
    mixer()
    for color, value in BRICKS.items():
        brick_row(color, value)
        brick_icon(color, value)
    for shape in ("kare", "daire", "kemer"):
        window(shape)
    for size in DOOR_SIZES:
        door(size)
    for shape in ("ucgen", "kubbe", "duz"):
        roof(shape)
    for color, value in PAINTS.items():
        roller(color, value)
    hammer()
    barn_panel()
    for n in (3, 4, 5):
        log_stack(n)
    for name, (x, y) in TIPS.items():
        print(f"  tip {name}: Vector2({x:.4f}, {y:.4f})")
    copy("hayvan_besle/gorseller/yildiz.svg", "yildiz.svg")
    copy("hayvan_besle/gorseller/isilti.svg", "isilti.svg")
    copy("hayvan_besle/gorseller/kalp.svg", "kalp.svg")
