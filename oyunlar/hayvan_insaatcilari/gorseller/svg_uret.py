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
# - hayvanlar/kunduz_govde.svg, kunduz_kafa.svg: kasaba işlerinde şantiyede bekleyen kunduz usta (kart_usta ile aynı
#   çizim, yüzsüz; yüzü hayvan_yuzu.gd çizer, iki ön dişiyle).
# - kart_<hayvan>.svg (kedi, tavsan, kopek, panda): yalnızca menü kapağı (baretli, mutlu inşaatçılar).
# - Kasaba işlerinin aletleri ve parçaları (is_yeri.gd ölçüleriyle): silindir (yol silindiri), direk (çit direği),
#   kopru_parca (köprü tahtası), kova (sulama kovası), fidan_<ağaç> (yuvarlak, cam, elma), lamba_direk (sokak lambası
#   direği), ampul_<renk> (sari, mavi, pembe), oyun_<eşya> (kaydirak, salincak, kum, bank), cesme_<havuz> (kase, kare,
#   kat), cicek_<renk> (kirmizi, sari, mor, pembe).
# - İç döşeme: mobilya_<eşya> (yatak, kanepe, masa, sandalye, abajur, hali, resim, bitki, kitaplik, akvaryum, top,
#   saat; altı tuvalin 0.97'sinde, resim ve saat ortadan asılır), sayfa (raftaki sayfa çevirme oku).
# - Yeni yapılar (yapi.gd ölçüleriyle; u = 200 px): platform (ağaç evin tahta platformu), agac_duvar (ağaç evin duvar
#   kutusu, yuvarlak pencereli), basamak (merdiven basamağı), kus_direk, kus_kutu (kuş evinin kutusu ve çatısı,
#   boyanmamış), delik_<şekil> (daire, kalp, yildiz), tas_kat (saat kulesinin taş katı), saat_kadran, zil (okulun zili).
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


def beaver_parts() -> tuple:
    # Kunduz: Besle'nin ayısı kahverengiye boyanır, kulakları küçülür; arkada yassı pullu kuyruk (gövde defs, gövde,
    # kafa defs, kafa)
    bd, b, hd, h = besle.bear()
    swap = {"#B07A4A": "#A0663A", "#E3B98A": "#D9A877", "#E8B88A": "#7E4E2A", "#F2D2A6": "#E8C49A"}
    for old, new in swap.items():
        bd, b, hd, h = (t.replace(old, new) for t in (bd, b, hd, h))
    h = h.replace('r="26"', 'r="17"').replace('r="13"', 'r="8"').replace('cy="84"', 'cy="94"').replace('cy="86"', 'cy="95"')
    tail = f'  <ellipse cx="196" cy="214" rx="46" ry="24" transform="rotate(-25 196 214)" fill="#6E4426" {st()}/>\n'
    for k in range(3):
        tail += f'  <path d="M{172 + k * 16} {200 + k * 4} L{186 + k * 16} {226 + k * 2}" stroke="#4E2E18" stroke-width="3" stroke-linecap="round"/>\n'
    return bd, tail + b, hd, h


def beaver() -> None:
    bd, b, hd, h = beaver_parts()
    write("hayvanlar/kunduz_govde.svg", 256, 256, b, bd)
    write("hayvanlar/kunduz_kafa.svg", 256, 256, h, hd)


def card_builder() -> None:
    # Kunduz usta (256 tuval): mutlu yüz, ağızda iki ön diş, başında baret
    bd, b, hd, h = beaver_parts()
    head_defs = "".join(line + "\n" for line in hd.splitlines() if line and line not in bd)
    defs = bd + head_defs + besle.EYE_DEFS
    tail = ""
    my = besle.FACES["ayi"]["mouth"][0]
    teeth = f'  <rect x="118" y="{my - 1}" width="9" height="13" rx="2" fill="#FFFFFF" {st(3)}/>\n'
    teeth += f'  <rect x="129" y="{my - 1}" width="9" height="13" rx="2" fill="#FFFFFF" {st(3)}/>\n'
    write("kart_usta.svg", 256, 256, tail + b + h + happy_face("ayi") + teeth + helmet(128, 86), defs)


def card_animal(name: str) -> None:
    # Menü kapağındaki baretli inşaatçı (256 tuval): Besle çizimi + mutlu yüz + baret (oyundaki yerinde)
    bd, b, hd, h = besle.ANIMALS[name]()
    head_defs = "".join(line + "\n" for line in hd.splitlines() if line and line not in bd)
    write(f"kart_{name}.svg", 256, 256, b + h + happy_face(name) + helmet(128, 84), bd + head_defs + besle.EYE_DEFS)


# --- Kasaba işleri (ölçüler is_yeri.gd ile aynı; u = 200 px) ---

def road_roller() -> None:
    # Yol silindiri (260x170): solda büyük gri silindir (uç: silindirin yere değdiği yer), sarı gövde, kabin, arka teker
    defs = linear("sari", [(0, "#FFE27A"), (1, "#F2B21E")]) + linear("silindir", [(0, "#E3E8F2"), (0.5, "#B8C0D2"), (1, "#8E98B0")])
    body = rrect(70, 70, 150, 56, 12, "url(#sari)")
    body += f'  <path d="M150 70 L150 22 L214 22 Q226 22 226 34 L226 70 Z" fill="url(#sari)" {st()}/>\n'
    body += f'  <path d="M162 34 L214 34 L214 62 L162 62 Z" fill="#E8F6FF" {st(5)}/>\n'
    body += f'  <path d="M64 92 L100 70" stroke="{OUT}" stroke-width="12" stroke-linecap="round"/>\n'
    body += f'  <circle cx="58" cy="118" r="48" fill="url(#silindir)" {st()}/>\n'
    body += f'  <circle cx="58" cy="118" r="14" fill="#8E98B0" {st(5)}/>\n'
    body += f'  <circle cx="206" cy="138" r="26" fill="#4A4566" {st()}/>\n'
    body += f'  <circle cx="206" cy="138" r="10" fill="#D3DAE8"/>\n'
    body += shine(40, 92, 12, 6, -30, 0.7)
    TIPS["silindir"] = (58 / 260, 166 / 170)
    write("silindir.svg", 260, 170, body, defs)


def fence_post() -> None:
    # Çit direği (36x180 = 0.18u x 0.9u): sivri uçlu tahta; uç altta ortada
    body = f'  <path d="M5 172 L5 26 L18 6 L31 26 L31 172 Z" fill="#F2CF98" {st(5)}/>\n'
    body += '  <path d="M12 40 V160" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round" opacity="0.6"/>\n'
    body += '  <path d="M24 60 V150" stroke="#C98B4E" stroke-width="3" stroke-linecap="round" opacity="0.6"/>\n'
    TIPS["direk"] = (0.5, 0.97)
    write("direk.svg", 36, 180, body)


def bridge_piece() -> None:
    # Köprü tahtası (160x44 = 0.8u x 0.22u): yan yana tahtalar, altında koyu kiriş; uç ortada
    body = rrect(3, 26, 154, 15, 5, "#8F5A2C", 4)
    for k in range(5):
        body += rrect(4 + k * 30.4, 4, 28, 24, 5, "#E8B679", 4)
        body += f'  <path d="M{10 + k * 30.4:.1f} 11 H{26 + k * 30.4:.1f}" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" opacity="0.6"/>\n'
    TIPS["kopru_parca"] = (0.5, 0.5)
    write("kopru_parca.svg", 160, 44, body)


def watering_can() -> None:
    # Sulama kovası (200x160): yeşil kova, solda uzun ağız (uç: ağzın ucu), üstte kulp
    defs = linear("kova", [(0, "#9EE88A"), (1, "#4EB83E")])
    body = f'  <path d="M120 54 Q150 14 176 54" fill="none" stroke="{OUT}" stroke-width="16" stroke-linecap="round"/>\n'
    body += '  <path d="M120 54 Q150 14 176 54" fill="none" stroke="#4EB83E" stroke-width="7" stroke-linecap="round"/>\n'
    body += f'  <path d="M104 92 L30 52 L22 62 L98 112 Z" fill="url(#kova)" {st(6)}/>\n'
    body += f'  <path d="M14 46 L34 40 L36 70 L16 72 Z" fill="#7FD06A" {st(5)}/>\n'
    body += rrect(92, 54, 96, 96, 20, "url(#kova)")
    body += '  <path d="M108 78 Q140 70 172 78" stroke="#FFFFFF" stroke-width="6" stroke-linecap="round" opacity="0.6" fill="none"/>\n'
    TIPS["kova"] = (20 / 200, 52 / 160)
    write("kova.svg", 200, 160, body, defs)


def sapling(kind: str) -> None:
    # Fidan (80x120 = 0.4u x 0.6u): ince gövde, ağacın türüne göre yapraklar; uç altta ortada
    body = f'  <path d="M40 116 Q38 80 40 52" fill="none" stroke="{OUT}" stroke-width="11" stroke-linecap="round"/>\n'
    body += '  <path d="M40 116 Q38 80 40 52" fill="none" stroke="#B98245" stroke-width="5" stroke-linecap="round"/>\n'
    if kind == "cam":
        for y, w in ((62, 30), (44, 24), (28, 16)):
            body += f'  <path d="M{40 - w} {y + 16} L40 {y - 14} L{40 + w} {y + 16} Z" fill="#3FAE5A" {st(5)}/>\n'
    else:
        body += f'  <ellipse cx="26" cy="50" rx="17" ry="12" fill="#6FCF5A" {st(5)}/>\n'
        body += f'  <ellipse cx="54" cy="42" rx="17" ry="12" fill="#6FCF5A" {st(5)}/>\n'
        body += f'  <ellipse cx="40" cy="26" rx="16" ry="14" fill="#7FD06A" {st(5)}/>\n'
        if kind == "elma":
            for x, y in ((28, 52), (54, 44), (40, 24)):
                body += f'  <circle cx="{x}" cy="{y}" r="6" fill="#F05A5A" {st(3)}/>\n'
    TIPS[f"fidan_{kind}"] = (0.5, 0.95)
    write(f"fidan_{kind}.svg", 80, 120, body)


def lamp_post() -> None:
    # Sokak lambası direği (72x180 = 0.6u x 1.5u, u = 120): solda dikey direk, tepede sağa kıvrılan kol ve lamba başlığı
    # (ampul ayrı); uç direğin dibi
    x0 = 72 * 0.3
    body = rrect(x0 - 12, 168, 24, 10, 4, "#5A5478", 4)
    body += f'  <path d="M{x0} 170 L{x0} 30 Q{x0} 12 {x0 + 18} 12 L{72 * 0.75} 12" fill="none" stroke="{OUT}" stroke-width="13" stroke-linecap="round"/>\n'
    body += f'  <path d="M{x0} 170 L{x0} 30 Q{x0} 12 {x0 + 18} 12 L{72 * 0.75} 12" fill="none" stroke="#7A84A0" stroke-width="6" stroke-linecap="round"/>\n'
    cx = 72 * 0.75
    body += f'  <path d="M{cx - 16} 30 Q{cx} 6 {cx + 16} 30 Z" fill="#4A4566" {st(4)}/>\n'
    TIPS["lamba_direk"] = (0.3, 0.98)
    write("lamba_direk.svg", 72, 180, body)


def bulb(name: str, color: str) -> None:
    # Ampul (60x60 = 0.3u, u = 200): renkli cam küre, üstte gri vida; uç ortada
    body = rrect(22, 4, 16, 14, 3, "#B8C0D2", 4)
    body += f'  <circle cx="30" cy="34" r="20" fill="{color}" {st(5)}/>\n'
    body += shine(23, 27, 6, 4, -40, 0.85)
    TIPS[f"ampul_{name}"] = (0.5, 0.5)
    write(f"ampul_{name}.svg", 60, 60, body)


def playground(item: str) -> None:
    # Oyun parkı eşyası (160x160 = 0.8u x 0.8u): altı tuvalin 0.97'sinde
    b = 155
    body = ""
    if item == "kaydirak":
        body += f'  <path d="M30 {b} L30 40" stroke="{OUT}" stroke-width="10" stroke-linecap="round"/>\n'
        body += f'  <path d="M58 {b} L58 40" stroke="{OUT}" stroke-width="10" stroke-linecap="round"/>\n'
        for y in (70, 100, 130):
            body += f'  <path d="M30 {y} H58" stroke="{OUT}" stroke-width="6" stroke-linecap="round"/>\n'
        body += rrect(22, 30, 44, 14, 6, "#FFCF3D", 5)
        body += f'  <path d="M62 34 Q100 40 120 120 Q126 {b - 6} 150 {b - 6} L150 {b - 22} Q138 {b - 22} 134 112 Q114 30 66 24 Z" fill="#FF7A7A" {st(5)}/>\n'
    elif item == "salincak":
        body += f'  <path d="M20 {b} L46 18 L114 18 L140 {b}" fill="none" stroke="{OUT}" stroke-width="12" stroke-linejoin="round" stroke-linecap="round"/>\n'
        body += f'  <path d="M20 {b} L46 18 L114 18 L140 {b}" fill="none" stroke="#4F9DF0" stroke-width="6" stroke-linejoin="round" stroke-linecap="round"/>\n'
        for x in (62, 98):
            body += f'  <path d="M{x} 22 V112" stroke="#5A5478" stroke-width="4"/>\n'
        body += rrect(54, 110, 52, 12, 5, "#FFCF3D", 5)
    elif item == "kum":
        body += f'  <path d="M14 {b} L22 112 L138 112 L146 {b} Z" fill="#E8B679" {st(6)}/>\n'
        body += f'  <path d="M26 114 Q80 90 134 114 Z" fill="#FFE7A8" {st(5)}/>\n'
        body += f'  <path d="M100 100 L112 70" stroke="{OUT}" stroke-width="6" stroke-linecap="round"/>\n'
        body += f'  <path d="M104 66 L120 70 L114 84 Z" fill="#FF7A7A" {st(4)}/>\n'
        body += f'  <path d="M44 100 L52 88 L64 88 L68 100 Z" fill="#4F9DF0" {st(4)}/>\n'
    else:
        for x in (34, 126):
            body += f'  <path d="M{x} {b} V112" stroke="{OUT}" stroke-width="10" stroke-linecap="round"/>\n'
        body += rrect(16, 100, 128, 16, 6, "#E8B679", 5)
        body += rrect(16, 66, 128, 14, 6, "#E8B679", 5)
        body += rrect(16, 82, 128, 14, 6, "#E8B679", 5)
    TIPS[f"oyun_{item}"] = (0.5, 0.97)
    write(f"oyun_{item}.svg", 160, 160, body)


def fountain(kind: str) -> None:
    # Çeşme havuzu (210x135 = 1.4u x 0.9u, u = 150): taş havuz; altı tuvalin 0.97'sinde. Su kodla çizilir
    # (is_yeri.gd BASIN_TOP: suyun yüksekliği)
    b = 131
    stone = "#C9D3EA"
    body = ""
    if kind == "kase":
        body += f'  <path d="M14 {b - 66} Q20 {b} 105 {b} Q190 {b} 196 {b - 66} Z" fill="{stone}" {st()}/>\n'
        body += rrect(8, b - 74, 194, 16, 8, "#E3E8F2", 5)
    elif kind == "kare":
        body += rrect(18, b - 60, 174, 60, 8, stone, 6)
        body += rrect(10, b - 68, 190, 16, 6, "#E3E8F2", 5)
        for x in (60, 105, 150):
            body += f'  <path d="M{x} {b - 50} V{b - 6}" stroke="#9AA4BC" stroke-width="3"/>\n'
    else:
        body += f'  <path d="M20 {b - 44} Q26 {b} 105 {b} Q184 {b} 190 {b - 44} Z" fill="{stone}" {st()}/>\n'
        body += rrect(14, b - 52, 182, 14, 7, "#E3E8F2", 5)
        body += rrect(96, b - 110, 18, 60, 6, "#B8C0D2", 5)
        body += f'  <path d="M58 {b - 112} Q62 {b - 84} 105 {b - 84} Q148 {b - 84} 152 {b - 112} Z" fill="{stone}" {st(5)}/>\n'
        body += rrect(54, b - 118, 102, 12, 6, "#E3E8F2", 4)
    TIPS[f"cesme_{kind}"] = (0.5, 0.97)
    write(f"cesme_{kind}.svg", 210, 135, body)


def flower(name: str, color: str) -> None:
    # Çiçek (70x120 = 0.35u x 0.6u): sap, iki yaprak, beş taç yapraklı renkli çiçek; altı tuvalin 0.97'sinde
    body = f'  <path d="M35 116 Q33 80 35 46" fill="none" stroke="{OUT}" stroke-width="9" stroke-linecap="round"/>\n'
    body += '  <path d="M35 116 Q33 80 35 46" fill="none" stroke="#5CC24A" stroke-width="4" stroke-linecap="round"/>\n'
    body += f'  <path d="M34 90 Q14 84 10 70 Q28 70 34 84 Z" fill="#6FCF5A" {st(4)}/>\n'
    body += f'  <path d="M36 98 Q56 92 60 78 Q42 78 36 92 Z" fill="#6FCF5A" {st(4)}/>\n'
    for k in range(5):
        a = -math.pi / 2 + math.tau * k / 5
        body += f'  <circle cx="{35 + 14 * math.cos(a):.1f}" cy="{32 + 14 * math.sin(a):.1f}" r="11" fill="{color}" {st(4)}/>\n'
    body += f'  <circle cx="35" cy="32" r="8" fill="#FFE27A" {st(3)}/>\n'
    TIPS[f"cicek_{name}"] = (0.5, 0.97)
    write(f"cicek_{name}.svg", 70, 120, body)


# --- İç döşeme ---

def furniture() -> None:
    # Mobilyalar: tuvallerin altı 0.97'de (resim ve saat ortadan); renkler pastel, kalın mor hat
    def save(name: str, w: float, h: float, body: str, defs: str = "") -> None:
        write(f"mobilya_{name}.svg", w, h, body, defs)

    b = 116  # 120 yüksekliğin 0.97'si
    body = rrect(8, 18, 26, 98, 10, "#C98B4E")
    body += rrect(30, 56, 162, 40, 12, "#FFFFFF")
    body += rrect(30, 70, 162, 30, 10, "#7CC8FF")
    body += f'  <path d="M60 70 Q110 60 192 72" stroke="#4C9FE0" stroke-width="4" fill="none"/>\n'
    body += rrect(38, 44, 50, 22, 10, "#FFE7F0", 5)
    for x in (34, 182):
        body += rrect(x, 96, 10, 20, 3, "#C98B4E", 4)
    save("yatak", 200, 120, body)

    body = rrect(14, 30, 172, 48, 18, "#FF9FC0")
    body += rrect(6, 54, 34, 50, 14, "#FF8FB0")
    body += rrect(160, 54, 34, 50, 14, "#FF8FB0")
    body += rrect(36, 64, 128, 34, 10, "#FFB3CF")
    body += f'  <path d="M100 66 V96" stroke="#E2659F" stroke-width="3"/>\n'
    for x in (24, 168):
        body += rrect(x, 100, 10, 12, 3, "#8F5A2C", 4)
    save("kanepe", 200, 116, body)

    body = rrect(6, 30, 148, 18, 8, "#E8B679")
    for x in (18, 130):
        body += rrect(x, 46, 12, 52, 4, "#C98B4E", 5)
    body += f'  <path d="M66 30 Q70 12 80 12 Q90 12 94 30 Z" fill="#FFFFFF" {st(4)}/>\n'
    body += f'  <circle cx="80" cy="8" r="6" fill="#FF7A7A" {st(3)}/>\n'
    save("masa", 160, 100, body)

    body = rrect(14, 6, 52, 60, 12, "#7FD06A")
    body += rrect(8, 62, 64, 16, 6, "#5CC24A")
    for x in (12, 60):
        body += rrect(x, 76, 8, 40, 3, "#8F5A2C", 4)
    save("sandalye", 80, 120, body)

    body = f'  <path d="M14 56 L24 10 L56 10 L66 56 Z" fill="#FFE27A" {st(5)}/>\n'
    body += f'  <path d="M40 56 V120" stroke="{OUT}" stroke-width="9" stroke-linecap="round"/>\n'
    body += '  <path d="M40 56 V120" stroke="#B8C0D2" stroke-width="4" stroke-linecap="round"/>\n'
    body += rrect(18, 118, 44, 16, 6, "#A274F0", 4)
    save("abajur", 80, 140, body)

    body = f'  <ellipse cx="100" cy="28" rx="94" ry="20" fill="#FF9A3D" {st(5)}/>\n'
    body += '  <ellipse cx="100" cy="28" rx="70" ry="13" fill="#FFDCB4"/>\n'
    body += '  <ellipse cx="100" cy="28" rx="40" ry="7" fill="#FF7A7A"/>\n'
    save("hali", 200, 56, body)

    body = rrect(5, 5, 110, 80, 6, "#E8B679")
    body += f'  <rect x="17" y="17" width="86" height="56" fill="#CFEAFF" {st(4)}/>\n'
    body += f'  <path d="M19 71 L48 40 L66 58 L80 46 L101 71 Z" fill="#7FD06A" {st(3)}/>\n'
    body += f'  <circle cx="84" cy="30" r="8" fill="#FFD23F" {st(3)}/>\n'
    save("resim", 120, 90, body)

    body = f'  <path d="M20 78 L60 78 L54 126 L26 126 Z" fill="#FF9A3D" {st(5)}/>\n'
    for d in ("M40 78 Q14 54 18 22 Q38 44 40 78", "M40 78 Q66 50 62 14 Q44 40 40 78", "M40 78 Q40 40 42 8 Q50 44 40 78"):
        body += f'  <path d="{d} Z" fill="#5CC24A" {st(4)}/>\n'
    save("bitki", 80, 130, body)

    body = rrect(6, 6, 108, 158, 8, "#C98B4E")
    colors = ["#F05A5A", "#4F9DF0", "#FFCC4D", "#7FD06A", "#A274F0", "#FF9A3D"]
    for row in range(3):
        y = 14 + row * 50
        body += f'  <rect x="14" y="{y + 40}" width="92" height="6" fill="#8F5A2C"/>\n'
        for k in range(5):
            h = 30 + (k * 7 + row * 5) % 10
            body += f'  <rect x="{16 + k * 17}" y="{y + 40 - h}" width="14" height="{h}" rx="2" fill="{colors[(k + row) % 6]}" {st(2.5)}/>\n'
    save("kitaplik", 120, 170, body)

    body = rrect(6, 10, 128, 76, 10, "#CFEAFF")
    body += f'  <rect x="10" y="30" width="120" height="52" fill="#7CC8FF" opacity="0.7"/>\n'
    for x, y, c in ((46, 52, "#FF9A3D"), (92, 64, "#FFCC4D")):
        body += f'  <path d="M{x - 14} {y} Q{x} {y - 10} {x + 12} {y} Q{x} {y + 10} {x - 14} {y} Z M{x + 12} {y} L{x + 20} {y - 7} L{x + 20} {y + 7} Z" fill="{c}" {st(3)}/>\n'
        body += f'  <circle cx="{x - 6}" cy="{y - 2}" r="2" fill="{OUT}"/>\n'
    body += f'  <path d="M30 82 Q34 66 30 56 M110 82 Q106 70 112 60" stroke="#5CC24A" stroke-width="4" fill="none"/>\n'
    body += rrect(2, 84, 136, 14, 5, "#4A4566", 4)
    save("akvaryum", 140, 100, body)

    body = f'  <circle cx="35" cy="35" r="30" fill="#FFFFFF" {st(5)}/>\n'
    body += f'  <path d="M35 5 Q15 35 35 65 Q22 35 35 5 Z" fill="#F05A5A"/>\n'
    body += f'  <path d="M35 5 Q55 35 35 65 Q48 35 35 5 Z" fill="#4F9DF0"/>\n'
    body += f'  <path d="M5 35 Q35 22 65 35 Q35 30 5 35 Z" fill="#FFCC4D"/>\n'
    body += f'  <circle cx="35" cy="35" r="30" fill="none" {st(5)}/>\n'
    write("mobilya_top.svg", 70, 72, body)

    body = f'  <circle cx="40" cy="40" r="34" fill="#FFFFFF" {st(6)}/>\n'
    for k in range(12):
        a = math.tau * k / 12
        body += f'  <circle cx="{40 + 26 * math.cos(a):.1f}" cy="{40 + 26 * math.sin(a):.1f}" r="2.5" fill="{OUT}"/>\n'
    body += f'  <path d="M40 40 L40 20 M40 40 L54 46" stroke="{OUT}" stroke-width="5" stroke-linecap="round"/>\n'
    write("mobilya_saat.svg", 80, 80, body)


def page_arrow() -> None:
    # Raftaki sayfa çevirme oku (100x100): mor daire, beyaz sağ ok
    body = f'  <circle cx="50" cy="50" r="44" fill="#A274F0" {st(6)}/>\n'
    body += '  <path d="M34 50 H66 M52 34 L68 50 L52 66" stroke="#FFFFFF" stroke-width="10" stroke-linecap="round" stroke-linejoin="round" fill="none"/>\n'
    write("sayfa.svg", 100, 100, body)


# --- Yeni yapılar ---

def new_buildings() -> None:
    wood, wood_dark = "#E8B679", "#B98245"
    # Platform (340x24 = 1.7u x 0.12u)
    body = rrect(2, 2, 336, 20, 5, wood, 4)
    for x in range(30, 340, 34):
        body += f'  <path d="M{x} 4 V20" stroke="{wood_dark}" stroke-width="3"/>\n'
    TIPS["platform"] = (0.5, 0.5)
    write("platform.svg", 340, 24, body)

    # Ağaç evin duvar kutusu (248x150 = 1.24u x 0.75u): dikey tahtalar, sağda yuvarlak pencere
    body = rrect(3, 3, 242, 144, 10, wood, 5)
    for x in range(34, 246, 31):
        body += f'  <path d="M{x} 6 V144" stroke="{wood_dark}" stroke-width="3"/>\n'
    body += f'  <circle cx="196" cy="62" r="26" fill="#E8F6FF" {st(5)}/>\n'
    body += '  <path d="M196 38 V86 M172 62 H220" stroke="#FFFFFF" stroke-width="5"/>\n'
    body += f'  <circle cx="50" cy="56" r="16" fill="#FFE27A" {st(4)}/>\n'
    TIPS["agac_duvar"] = (0.5, 0.5)
    write("agac_duvar.svg", 248, 150, body)

    # Merdiven basamağı (64x14 = 0.32u x 0.07u)
    body = rrect(2, 2, 60, 10, 5, wood, 3)
    TIPS["basamak"] = (0.5, 0.5)
    write("basamak.svg", 64, 14, body)

    # Kuş evinin direği (24x200 = 0.12u x 1.0u): altı tuvalin 0.98'inde
    body = rrect(3, 2, 18, 194, 6, wood, 4)
    body += '  <path d="M9 12 V186" stroke="#FFFFFF" stroke-width="3" opacity="0.5"/>\n'
    TIPS["kus_direk"] = (0.5, 0.98)
    write("kus_direk.svg", 24, 200, body)

    # Kuş evinin kutusu ve çatısı (200x172 = 1.0u x 0.86u): kutunun altı tuvalin 168'inde (yapi.gd BOX_HALF, BOX_H,
    # BOX_ROOF ile aynı)
    body = rrect(20, 68, 160, 100, 8, wood, 4)
    body += f'  <path d="M0 72 L100 4 L200 72 Z" fill="#C2603A" {st(4)}/>\n'
    body += f'  <rect x="88" y="144" width="24" height="20" fill="{wood_dark}"/>\n'
    TIPS["kus_kutu"] = (0.5, 168 / 172)
    write("kus_kutu.svg", 200, 172, body)

    # Delik (60x60): açık tahta yuvarlak plaka, ortada koyu delik
    for shape in ("daire", "kalp", "yildiz"):
        body = f'  <circle cx="30" cy="30" r="26" fill="#FFE7C2" {st(4)}/>\n'
        if shape == "daire":
            hole = '<circle cx="30" cy="30" r="14"/>'
        elif shape == "kalp":
            hole = '<path d="M30 44 Q14 32 16 22 Q18 14 26 16 Q30 18 30 22 Q30 18 34 16 Q42 14 44 22 Q46 32 30 44 Z"/>'
        else:
            pts = []
            for k in range(10):
                a = -math.pi / 2 + math.pi * k / 5
                r = 16 if k % 2 == 0 else 7
                pts.append((30 + r * math.cos(a), 31 + r * math.sin(a)))
            hole = f'<path d="{path(pts)}"/>'
        body += f'  <g fill="#3B2F6B">{hole}</g>\n'
        TIPS[f"delik_{shape}"] = (0.5, 0.5)
        write(f"delik_{shape}.svg", 60, 60, body)

    # Saat kulesinin taş katı (300x84 = 1.5u x 0.42u): iki sıra gri taş
    body = '  <rect x="0" y="0" width="300" height="84" fill="#9AA4BC"/>\n'
    for r, n in ((0, 3), (1, 4)):
        w = 300 / n
        for k in range(n):
            body += rrect(k * w + 3, r * 42 + 3, w - 6, 36, 6, "#CFD5E3", 3)
    body += f'  <rect x="2" y="2" width="296" height="80" fill="none" {st(4)}/>\n'
    TIPS["tas_kat"] = (0.5, 0.5)
    write("tas_kat.svg", 300, 84, body)

    # Saat (84x84)
    body = f'  <circle cx="42" cy="42" r="38" fill="#FFF6DC" {st(6)}/>\n'
    for k in range(12):
        a = math.tau * k / 12
        body += f'  <circle cx="{42 + 29 * math.cos(a):.1f}" cy="{42 + 29 * math.sin(a):.1f}" r="2.8" fill="{OUT}"/>\n'
    body += f'  <path d="M42 42 L42 20 M42 42 L58 50" stroke="{OUT}" stroke-width="6" stroke-linecap="round"/>\n'
    TIPS["saat_kadran"] = (0.5, 0.5)
    write("saat_kadran.svg", 84, 84, body)

    # Okulun zili (72x80): küçük çatılı askı, sarı çan; altı tuvalin 0.97'sinde
    body = f'  <path d="M10 77 V18 M62 77 V18" stroke="{OUT}" stroke-width="7" stroke-linecap="round"/>\n'
    body += f'  <path d="M4 22 L36 4 L68 22 Z" fill="#C2603A" {st(4)}/>\n'
    body += f'  <path d="M22 60 Q22 30 36 28 Q50 30 50 60 Z" fill="#FFCF3D" {st(4)}/>\n'
    body += f'  <circle cx="36" cy="64" r="5" fill="#E8A51E" {st(3)}/>\n'
    body += f'  <path d="M6 77 H66" stroke="{OUT}" stroke-width="6" stroke-linecap="round"/>\n'
    TIPS["zil"] = (0.5, 0.97)
    write("zil.svg", 72, 80, body)


if __name__ == "__main__":
    animals()
    beaver()
    card_builder()
    for card in ("kedi", "tavsan", "kopek", "panda"):
        card_animal(card)
    road_roller()
    fence_post()
    bridge_piece()
    watering_can()
    for kind in ("yuvarlak", "cam", "elma"):
        sapling(kind)
    lamp_post()
    for name, color in (("sari", "#FFE27A"), ("mavi", "#9ED6FF"), ("pembe", "#FFB0D0")):
        bulb(name, color)
    for item in ("kaydirak", "salincak", "kum", "bank"):
        playground(item)
    for kind in ("kase", "kare", "kat"):
        fountain(kind)
    for name, color in (("kirmizi", "#F05A5A"), ("sari", "#FFCC4D"), ("mor", "#A274F0"), ("pembe", "#FF8FC0")):
        flower(name, color)
    furniture()
    page_arrow()
    new_buildings()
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
