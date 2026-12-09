# Hayvan İtfaiyesi görselleri: sadece Python standart kütüphanesiyle SVG üretir.
# Çalıştırma: python svg_uret.py   (bu klasöre yazar; Godot'ta 2x + mipmap içe aktarılır)
# Hayvan çizimleri Hayvanları Besle'nin gorseller/svg_uret.py'sinden (içe aktarılır, o dosyaya dokunulmaz); kalp, yıldız,
# ışıltı Hayvan Kuaförü'nden kopya.
#
# - hayvanlar/<ad>_govde.svg, <ad>_kafa.svg: Besle'deki hayvanlar (256'lık tuval; yüzü hayvan_yuzu.gd kodla çizer).
# - kask.svg: kafanın üstüne oturan kırmızı itfaiye kaskı (256'lık kafa tuvalinde; siperliği gözlerin üstünde).
# - ceket.svg: gövdenin üstüne giyilen ceket ve çizmeler (256'lık gövde tuvalinde; parlak şeritli).
# - takim.svg: askıdaki takımın simgesi (kask, ceket, çizme bir arada; çocuk bunu itfaiyeciye sürükler).
# - olay_agac.svg: çağrı balonundaki olay simgesi (ağaçta kedi).
# Logo, yazı, rozet yok; tanınan bir itfaiye ekibini çağrıştıran desen kullanılmaz.

import importlib.util
import os

HERE = os.path.dirname(os.path.abspath(__file__))
GAMES = os.path.join(HERE, "..", "..")

_spec = importlib.util.spec_from_file_location("besle_svg", os.path.join(GAMES, "hayvan_besle", "gorseller", "svg_uret.py"))
besle = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(besle)

OUT = besle.OUT
st, shine, radial, linear = besle.st, besle.shine, besle.radial, besle.linear

RED = ("#FF8A7A", "#F0483C", "#B8262A")       # açık, ana, koyu
TAN = ("#FFE08A", "#F2B84B", "#C98A22")
STRIPE = "#FFF6B0"


def write(name: str, w: float, h: float, body: str, defs: str = "") -> None:
    besle.HERE = HERE
    besle.write(name, w, h, body, defs)


def animals() -> None:
    for name, draw in besle.ANIMALS.items():
        bd, b, hd, h = draw()
        write(f"hayvanlar/{name}_govde.svg", 256, 256, b, bd)
        write(f"hayvanlar/{name}_kafa.svg", 256, 256, h, hd)


def _helmet(dx: float = 0, dy: float = 0, k: float = 1.0) -> str:
    # Kask: yuvarlak tepe, ortadan geçen sırt, arkaya uzanan geniş siperlik; ön tarafta sarı yuvarlak plaka (simge yok)
    def p(x, y):
        return f"{128 + (x - 128) * k + dx:.1f} {y * k + dy + (1 - k) * 100:.1f}"
    g = f'  <path d="M{p(40, 104)} Q{p(36, 92)} {p(56, 90)} L{p(200, 90)} Q{p(222, 92)} {p(216, 104)} Q{p(128, 118)} {p(40, 104)} Z" fill="url(#kirmizi)" {st()}/>\n'
    g += f'  <path d="M{p(62, 94)} Q{p(60, 40)} {p(128, 36)} Q{p(196, 40)} {p(194, 94)} Z" fill="url(#kirmizi)" {st()}/>\n'
    g += f'  <path d="M{p(128, 38)} Q{p(134, 66)} {p(128, 92)}" fill="none" stroke="{RED[2]}" stroke-width="{10 * k:.1f}" stroke-linecap="round"/>\n'
    g += f'  <path d="M{p(66, 84)} Q{p(128, 74)} {p(190, 84)}" fill="none" stroke="{STRIPE}" stroke-width="{7 * k:.1f}" stroke-linecap="round"/>\n'
    cx, cy = 128 + dx, 66 * k + dy + (1 - k) * 100
    g += f'  <circle cx="{cx - 30 * k:.1f}" cy="{cy:.1f}" r="{13 * k:.1f}" fill="#FFD23F" {st(5 * k)}/>\n'
    g += f'  <path d="M{p(88, 52)} Q{p(96, 44)} {p(108, 44)}" fill="none" stroke="#FFFFFF" stroke-width="{7 * k:.1f}" stroke-linecap="round" opacity="0.75"/>\n'
    return g


def _jacket() -> str:
    # Ceket: gövdeyi örten açık sarımsı kahve ceket, iki parlak şerit, ortada fermuar; çizmeler ayakların üstünde
    g = f'  <ellipse cx="128" cy="208" rx="57" ry="37" fill="url(#ceket)" {st()}/>\n'
    for y in (198, 222):
        w = 52 if y == 198 else 48
        g += f'  <path d="M{128 - w} {y} Q128 {y + 8} {128 + w} {y}" fill="none" stroke="{OUT}" stroke-width="12" stroke-linecap="round"/>\n'
        g += f'  <path d="M{128 - w} {y} Q128 {y + 8} {128 + w} {y}" fill="none" stroke="{STRIPE}" stroke-width="6" stroke-linecap="round"/>\n'
    g += f'  <path d="M128 174 V244" stroke="{TAN[2]}" stroke-width="5"/>\n'
    g += f'  <path d="M104 176 Q128 188 152 176" fill="none" stroke="{TAN[2]}" stroke-width="6" stroke-linecap="round"/>\n'
    for x in (102, 154):
        g += f'  <path d="M{x - 22} 240 Q{x - 22} 224 {x - 10} 222 L{x + 10} 222 Q{x + 22} 224 {x + 22} 240 Z" fill="url(#cizme)" {st(6)}/>\n'
        g += f'  <path d="M{x - 18} 230 H{x + 18}" stroke="{STRIPE}" stroke-width="5" stroke-linecap="round"/>\n'
    g += shine(98, 196, 12, 6, -20, 0.6)
    return g


def gear_defs() -> str:
    return (radial("kirmizi", [(0, RED[0]), (0.6, RED[1]), (1, RED[2])])
            + radial("ceket", [(0, TAN[0]), (0.6, TAN[1]), (1, TAN[2])])
            + linear("cizme", [(0, "#4A4466"), (1, "#2A2440")]))


def helmet() -> None:
    write("kask.svg", 256, 256, _helmet(), gear_defs())


def jacket() -> None:
    write("ceket.svg", 256, 256, _jacket(), gear_defs())


def gear_icon() -> None:
    # Askıdaki takım: ceket ve çizmeler altta, kask üstte (200x200)
    g = '  <g transform="translate(-28 -80) scale(1.0)">\n' + _jacket() + '  </g>\n'
    g += '  <g transform="translate(-28 -14) scale(1.0)">\n' + _helmet() + '  </g>\n'
    write("takim.svg", 200, 200, g, gear_defs())


def incident_tree() -> None:
    # Olay simgesi: yeşil ağaç, dalında kedi başı (200x200)
    d = radial("yaprak", [(0, "#9BE88A"), (0.6, "#5CC95C"), (1, "#3A9A4A")]) + linear("govde", [(0, "#B07A4A"), (1, "#7A4E2A")])
    g = f'  <path d="M86 196 L94 110 L106 110 L114 196 Z" fill="url(#govde)" {st(6)}/>\n'
    for cx, cy, r in ((70, 92, 40), (130, 84, 44), (100, 52, 42)):
        g += f'  <circle cx="{cx}" cy="{cy}" r="{r + 4}" fill="{OUT}"/>\n'
    for cx, cy, r in ((70, 92, 40), (130, 84, 44), (100, 52, 42)):
        g += f'  <circle cx="{cx}" cy="{cy}" r="{r}" fill="url(#yaprak)"/>\n'
    g += f'  <path d="M104 118 L168 104" stroke="{OUT}" stroke-width="16" stroke-linecap="round"/>\n'
    g += '  <path d="M104 118 L168 104" stroke="#9A6A3A" stroke-width="8" stroke-linecap="round"/>\n'
    # Kedi başı dalın üstünde
    g += f'  <path d="M140 84 L138 58 L154 74 Z M176 84 L178 58 L162 74 Z" fill="#FFA84D" {st(5)}/>\n'
    g += f'  <circle cx="158" cy="86" r="22" fill="#FFA84D" {st(5)}/>\n'
    for x in (150, 166):
        g += f'  <ellipse cx="{x}" cy="84" rx="3.5" ry="5" fill="{OUT}"/>\n'
    g += f'  <path d="M152 94 Q158 99 164 94" fill="none" stroke="{OUT}" stroke-width="3.5" stroke-linecap="round"/>\n'
    write("olay_agac.svg", 200, 200, g, d)


def _flame(cx: float, cy: float, k: float, face: bool = True) -> str:
    # Yüzlü küçük alev (şaşkın, sevimli): turuncu dış, sarı iç; (cx, cy) alevin dibi
    def path(s: float) -> str:
        return (f"M{cx} {cy - 64 * s} C{cx + 26 * s} {cy - 34 * s} {cx + 36 * s} {cy - 8 * s} {cx} {cy} "
                f"C{cx - 36 * s} {cy - 8 * s} {cx - 26 * s} {cy - 34 * s} {cx} {cy - 64 * s} Z")
    g = f'  <path d="{path(k)}" fill="url(#alev)" {st(5)}/>\n'
    g += f'  <path d="{path(k * 0.55)}" fill="#FFF3A0"/>\n'
    if face:
        for dx in (-7, 7):
            g += f'  <ellipse cx="{cx + dx * k}" cy="{cy - 20 * k}" rx="{3 * k}" ry="{4.2 * k}" fill="{OUT}"/>\n'
        g += f'  <ellipse cx="{cx}" cy="{cy - 10 * k}" rx="{3 * k}" ry="{3.6 * k}" fill="{OUT}"/>\n'
    return g


def incident_bin() -> None:
    # Olay simgesi: yeşil çöp kutusu, üstünde iki yüzlü küçük alev (200x200)
    d = linear("kutu", [(0, "#7BD88A"), (1, "#3FA35A")]) + linear("alev", [(0, "#FF7A30"), (1, "#FFD23F")])
    g = f'  <path d="M48 96 L152 96 L140 190 L60 190 Z" fill="url(#kutu)" {st(6)}/>\n'
    for x in (78, 100, 122):
        g += f'  <path d="M{x} 114 L{x - 2 * (x - 100) / 22} 176" stroke="#2F8048" stroke-width="6" stroke-linecap="round"/>\n'
    g += f'  <rect x="40" y="84" width="120" height="18" rx="9" fill="#5CC95C" {st(6)}/>\n'
    g += _flame(76, 84, 0.95) + _flame(124, 84, 1.15)
    write("olay_cop.svg", 200, 200, g, d)


def tool_lamp() -> None:
    # Alet: sarı el feneri, önünden ışık huzmesi (200x200)
    d = linear("fener", [(0, "#FFE680"), (1, "#F2B82A")]) + linear("isik", [(0, "#FFF6C0"), (1, "#FFF6C0")], 1, 0)
    g = '  <path d="M112 84 L190 52 L190 148 L112 116 Z" fill="#FFF3A0" opacity="0.75"/>\n'
    g += f'  <rect x="26" y="78" width="72" height="44" rx="14" fill="url(#fener)" {st(6)}/>\n'
    g += f'  <path d="M96 70 L120 62 L120 138 L96 130 Z" fill="#F2B82A" {st(6)}/>\n'
    g += f'  <ellipse cx="120" cy="100" rx="9" ry="38" fill="#FFFBE0" {st(5)}/>\n'
    g += f'  <rect x="50" y="88" width="22" height="24" rx="6" fill="#F0483C" {st(4)}/>\n'
    g += '  <path d="M34 86 Q60 80 90 86" stroke="#FFFFFF" stroke-width="5" fill="none" stroke-linecap="round" opacity="0.7"/>\n'
    write("alet_fener.svg", 200, 200, g, d)


def tool_rope() -> None:
    # Alet: kahverengi halat kangalı, ucu sarkık (200x200)
    g = ''
    for r in (62, 46, 30):
        g += f'  <circle cx="96" cy="96" r="{r}" fill="none" stroke="{OUT}" stroke-width="22"/>\n'
        g += f'  <circle cx="96" cy="96" r="{r}" fill="none" stroke="#D9A066" stroke-width="13"/>\n'
        g += f'  <circle cx="96" cy="96" r="{r}" fill="none" stroke="#B7793E" stroke-width="3" stroke-dasharray="7 9"/>\n'
    g += f'  <path d="M150 128 Q172 150 160 182" fill="none" stroke="{OUT}" stroke-width="22" stroke-linecap="round"/>\n'
    g += '  <path d="M150 128 Q172 150 160 182" fill="none" stroke="#D9A066" stroke-width="13" stroke-linecap="round"/>\n'
    write("alet_halat.svg", 200, 200, g)


def tool_net() -> None:
    # Alet: kurtarma ağı: mavi çember, içinde çapraz ağ örgüsü (çembere kırpılmış çizgiler) ve sap (200x200)
    import math
    cx, cy, r = 118, 86, 54
    g = f'  <path d="M40 160 L74 128" stroke="{OUT}" stroke-width="22" stroke-linecap="round"/>\n'
    g += '  <path d="M40 160 L74 128" stroke="#F2B84B" stroke-width="13" stroke-linecap="round"/>\n'
    g += f'  <circle cx="{cx}" cy="{cy}" r="{r}" fill="#E8F4FF"/>\n'
    for a in (math.pi / 4, -math.pi / 4):
        dx, dy = math.cos(a), math.sin(a)
        nx, ny = -dy, dx
        for k in range(-4, 5):
            off = k * 13
            half = math.sqrt(max(0.0, r * r - off * off))
            x1, y1 = cx + nx * off - dx * half, cy + ny * off - dy * half
            x2, y2 = cx + nx * off + dx * half, cy + ny * off + dy * half
            g += f'  <path d="M{x1:.1f} {y1:.1f} L{x2:.1f} {y2:.1f}" stroke="#7A9CC6" stroke-width="4" stroke-linecap="round"/>\n'
    g += f'  <circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{OUT}" stroke-width="18"/>\n'
    g += f'  <circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="#4FA8FF" stroke-width="10"/>\n'
    write("alet_ag.svg", 200, 200, g)


def incident_window() -> None:
    # Olay simgesi: evin penceresinden gri duman ve küçük alev çıkar (200x200)
    d = linear("duvar", [(0, "#FFD6A5"), (1, "#F2B47F")]) + linear("alev", [(0, "#FF7A30"), (1, "#FFD23F")])
    g = f'  <path d="M36 196 L36 70 L100 22 L164 70 L164 196 Z" fill="url(#duvar)" {st(6)}/>\n'
    g += f'  <path d="M26 76 L100 16 L174 76" fill="none" stroke="{OUT}" stroke-width="16" stroke-linecap="round" stroke-linejoin="round"/>\n'
    g += '  <path d="M26 76 L100 16 L174 76" fill="none" stroke="#E76F51" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/>\n'
    g += f'  <rect x="64" y="96" width="72" height="60" rx="8" fill="#5B4D8A" {st(6)}/>\n'
    g += _flame(88, 154, 0.62) + _flame(114, 154, 0.75)
    for cx, cy, r in ((120, 82, 20), (142, 62, 24), (166, 40, 18)):
        g += f'  <circle cx="{cx}" cy="{cy}" r="{r + 4}" fill="{OUT}" opacity="0.35"/>\n'
        g += f'  <circle cx="{cx}" cy="{cy}" r="{r}" fill="#C9C4D8"/>\n'
    write("olay_pencere.svg", 200, 200, g, d)


def incident_roof() -> None:
    # Olay simgesi: evin çatısında oturan kedi başı (200x200)
    d = linear("duvar", [(0, "#CDB4FF"), (1, "#A88BE8")])
    g = f'  <path d="M48 196 L48 118 L152 118 L152 196 Z" fill="url(#duvar)" {st(6)}/>\n'
    g += f'  <path d="M28 124 L100 64 L172 124 Z" fill="#8A6FD1" {st(6)}/>\n'
    g += f'  <rect x="84" y="146" width="32" height="50" rx="6" fill="#FFD23F" {st(5)}/>\n'
    g += f'  <path d="M42 86 L40 60 L56 76 Z M78 86 L80 60 L64 76 Z" fill="#FFA84D" {st(5)}/>\n'
    g += f'  <circle cx="60" cy="88" r="22" fill="#FFA84D" {st(5)}/>\n'
    for x in (52, 68):
        g += f'  <ellipse cx="{x}" cy="86" rx="3.5" ry="5" fill="{OUT}"/>\n'
    g += f'  <path d="M54 96 Q60 101 66 96" fill="none" stroke="{OUT}" stroke-width="3.5" stroke-linecap="round"/>\n'
    write("olay_cati.svg", 200, 200, g, d)


def _cat_head(cx: float, cy: float) -> str:
    # Turuncu kedi başı (olay simgelerinde kurtarılan hayvan)
    g = (f'  <path d="M{cx - 18} {cy - 2} L{cx - 20} {cy - 28} L{cx - 4} {cy - 12} Z M{cx + 18} {cy - 2} '
         f'L{cx + 20} {cy - 28} L{cx + 4} {cy - 12} Z" fill="#FFA84D" {st(5)}/>\n')
    g += f'  <circle cx="{cx}" cy="{cy}" r="22" fill="#FFA84D" {st(5)}/>\n'
    for x in (cx - 8, cx + 8):
        g += f'  <ellipse cx="{x}" cy="{cy - 2}" rx="3.5" ry="5" fill="{OUT}"/>\n'
    g += f'  <path d="M{cx - 6} {cy + 8} Q{cx} {cy + 13} {cx + 6} {cy + 8}" fill="none" stroke="{OUT}" stroke-width="3.5" stroke-linecap="round"/>\n'
    return g


def incident_basement() -> None:
    # Olay simgesi: evin alt katı suyla dolu, suda top yüzer (200x200)
    d = linear("duvar", [(0, "#FFD6A5"), (1, "#F2B47F")]) + linear("su", [(0, "#8FD0FF"), (1, "#3F8FE0")])
    g = f'  <path d="M36 196 L36 70 L100 22 L164 70 L164 196 Z" fill="url(#duvar)" {st(6)}/>\n'
    g += f'  <path d="M26 76 L100 16 L174 76" fill="none" stroke="{OUT}" stroke-width="16" stroke-linecap="round" stroke-linejoin="round"/>\n'
    g += '  <path d="M26 76 L100 16 L174 76" fill="none" stroke="#3FA7A3" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/>\n'
    g += f'  <rect x="52" y="104" width="96" height="84" rx="8" fill="#5B4D8A" {st(6)}/>\n'
    g += (f'  <path d="M55 140 Q67 132 79 140 T103 140 T127 140 T145 140 L145 185 L55 185 Z" fill="url(#su)" '
          f'stroke="{OUT}" stroke-width="4" stroke-linejoin="round"/>\n')
    g += f'  <circle cx="84" cy="134" r="15" fill="#FF6F8A" {st(4)}/>\n'
    g += '  <path d="M72 128 Q84 124 96 130" stroke="#FFFFFF" stroke-width="4" fill="none" stroke-linecap="round"/>\n'
    write("olay_bodrum.svg", 200, 200, g, d)


def incident_bridge() -> None:
    # Olay simgesi: kemerli köprü, altında suda simidin üstünde kedi (200x200)
    d = linear("su", [(0, "#8FD0FF"), (1, "#3F8FE0")]) + linear("tas", [(0, "#E9DCC8"), (1, "#C8B79C")])
    g = f'  <rect x="6" y="140" width="188" height="56" rx="12" fill="url(#su)" {st(5)}/>\n'
    g += f'  <path d="M8 40 L192 40 L192 74 L176 74 Q100 4 24 74 L8 74 Z" fill="url(#tas)" {st(6)} stroke-linejoin="round"/>\n'
    g += f'  <path d="M8 30 L192 30" stroke="{OUT}" stroke-width="12" stroke-linecap="round"/>\n'
    g += '  <path d="M8 30 L192 30" stroke="#C98D5A" stroke-width="5" stroke-linecap="round"/>\n'
    import math
    g += f'  <ellipse cx="100" cy="160" rx="42" ry="16" fill="none" stroke="{OUT}" stroke-width="20"/>\n'
    g += '  <ellipse cx="100" cy="160" rx="42" ry="16" fill="none" stroke="#FFFFFF" stroke-width="12"/>\n'
    for k in range(4):
        pts = []
        for j in range(9):
            a = math.radians(k * 90 + 20 + j * 50 / 8)
            pts.append(f"{100 + 42 * math.cos(a):.1f} {160 + 16 * math.sin(a):.1f}")
        g += f'  <path d="M{" L".join(pts)}" fill="none" stroke="#FF5A4E" stroke-width="12"/>\n'
    g += _cat_head(100, 134)
    write("olay_kopru.svg", 200, 200, g, d)


def item_ball() -> None:
    # Bodrumdan çıkan eşya: pembe top, beyaz şeritli (200x200)
    d = radial("top", [(0, "#FFB0C0"), (0.7, "#FF6F8A"), (1, "#D9476A")])
    g = f'  <circle cx="100" cy="100" r="72" fill="url(#top)" {st(7)}/>\n'
    g += f'  <path d="M34 80 Q100 120 166 80" fill="none" stroke="{OUT}" stroke-width="20"/>\n'
    g += '  <path d="M34 80 Q100 120 166 80" fill="none" stroke="#FFFFFF" stroke-width="12"/>\n'
    g += '  <path d="M58 58 Q74 42 96 40" stroke="#FFFFFF" stroke-width="9" fill="none" stroke-linecap="round" opacity="0.8"/>\n'
    write("esya_top.svg", 200, 200, g, d)


def item_book() -> None:
    # Bodrumdan çıkan eşya: açık mavi kapaklı resimli kitap (yıldız) (200x200)
    d = linear("kapak", [(0, "#8FD0FF"), (1, "#4FA8FF")])
    g = f'  <rect x="36" y="30" width="128" height="148" rx="12" fill="#FFF6E0" {st(7)}/>\n'
    g += f'  <rect x="44" y="24" width="124" height="148" rx="12" fill="url(#kapak)" {st(7)}/>\n'
    g += f'  <rect x="44" y="24" width="24" height="148" rx="10" fill="#3A86D0" {st(5)}/>\n'
    g += (f'  <path d="M118 62 L127 84 L150 85 L132 99 L139 122 L118 108 L97 122 L104 99 L86 85 L109 84 Z" '
          f'fill="#FFD23F" {st(5)} stroke-linejoin="round"/>\n')
    write("esya_kitap.svg", 200, 200, g, d)


def item_teddy() -> None:
    # Bodrumdan çıkan eşya: kahverengi oyuncak ayıcık (200x200)
    d = radial("ayi", [(0, "#E2B07A"), (1, "#B07A4A")])
    g = ''
    for cx, cy, r in ((60, 52, 22), (140, 52, 22)):
        g += f'  <circle cx="{cx}" cy="{cy}" r="{r}" fill="url(#ayi)" {st(6)}/>\n'
        g += f'  <circle cx="{cx}" cy="{cy}" r="{r * 0.5}" fill="#F5D2A8"/>\n'
    g += f'  <ellipse cx="100" cy="148" rx="52" ry="44" fill="url(#ayi)" {st(6)}/>\n'
    g += f'  <ellipse cx="100" cy="152" rx="28" ry="26" fill="#F5D2A8"/>\n'
    for cx in (52, 148):
        g += f'  <circle cx="{cx}" cy="136" r="18" fill="url(#ayi)" {st(5)}/>\n'
    g += f'  <circle cx="100" cy="86" r="46" fill="url(#ayi)" {st(6)}/>\n'
    g += f'  <ellipse cx="100" cy="102" rx="20" ry="15" fill="#F5D2A8"/>\n'
    for x in (84, 116):
        g += f'  <circle cx="{x}" cy="80" r="6" fill="{OUT}"/>\n'
    g += f'  <ellipse cx="100" cy="96" rx="7" ry="5" fill="{OUT}"/>\n'
    g += f'  <path d="M92 106 Q100 112 108 106" fill="none" stroke="{OUT}" stroke-width="3.5" stroke-linecap="round"/>\n'
    g += f'  <path d="M82 128 L100 136 L118 128 L118 144 L100 136 L82 144 Z" fill="#FF6F8A" {st(4)} stroke-linejoin="round"/>\n'
    write("esya_ayicik.svg", 200, 200, g, d)


def _happy_face(name: str) -> str:
    # Mutlu yüz (256 tuval; Hayvan Kuaförü svg_uret.py'deki gibi): kapalı yay gözler, pembe yanaklar, gülen ağız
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


def card_firefighter() -> None:
    # Final ekranı karakteri: kasklı, ceketli, sağ elinde hortumun lansını yukarı tutan, su fışkırtan mutlu itfaiyeci ayı
    bd, b, hd, h = besle.ANIMALS["ayi"]()
    head_defs = "".join(line + "\n" for line in hd.splitlines() if line and line not in bd)
    defs = bd + head_defs + besle.EYE_DEFS + gear_defs()
    # Hortum: soldan alttan gelip sağ ele uzanır; lans yukarı sağa bakar, ucundan su yayı
    hose = f'  <path d="M-4 236 Q50 226 96 206 Q170 176 196 190" fill="none" stroke="{OUT}" stroke-width="20" stroke-linecap="round"/>\n'
    hose += '  <path d="M-4 236 Q50 226 96 206 Q170 176 196 190" fill="none" stroke="#EFE2BD" stroke-width="12" stroke-linecap="round"/>\n'
    nozzle = f'  <path d="M186 186 L220 140 L232 148 L200 196 Z" fill="#4A4560" {st(5)} stroke-linejoin="round"/>\n'
    nozzle += f'  <path d="M192 178 L206 188" stroke="#F3C94E" stroke-width="7" stroke-linecap="round"/>\n'
    nozzle += f'  <circle cx="196" cy="198" r="16" fill="url(#ceket)" {st(6)}/>\n'
    for k, (x, y, r) in enumerate(((228, 122, 8), (234, 100, 7), (238, 78, 6), (220, 100, 5), (240, 56, 5))):
        nozzle += f'  <circle cx="{x}" cy="{y}" r="{r + 3}" fill="{OUT}"/>\n  <circle cx="{x}" cy="{y}" r="{r}" fill="#7CC8FF"/>\n'
    write("kart_itfaiyeci.svg", 256, 256, hose + b + _jacket() + h + _happy_face("ayi") + _helmet() + nozzle, defs)


def card_animal(name: str) -> None:
    # Menü kartındaki kurtarılmış mutlu hayvan (256 tuval; ayakları 246'da)
    bd, b, hd, h = besle.ANIMALS[name]()
    head_defs = "".join(line + "\n" for line in hd.splitlines() if line and line not in bd)
    write(f"kart_{name}.svg", 256, 256, b + h + _happy_face(name), bd + head_defs + besle.EYE_DEFS)


def card_truck() -> None:
    # Menü kartındaki itfaiye aracı (sağa bakar; 300x180, tekerlerin altı 170): düz kırmızı gövde, kabin, üstte
    # yatık merdiven, siren lambası, tekerler. Yazı, logo yok; yalnızca su damlası simgesi.
    body = f'  <rect x="14" y="78" width="196" height="72" rx="10" fill="url(#govde)" {st(6)}/>\n'
    body += f'  <path d="M206 150 L206 70 Q206 56 220 56 L254 56 Q266 56 272 68 L290 104 Q294 112 294 122 L294 150 Z" fill="url(#govde)" {st(6)} stroke-linejoin="round"/>\n'
    body += f'  <path d="M222 70 L252 70 Q258 70 261 76 L276 106 L222 106 Z" fill="#BFE8FF" {st(5)} stroke-linejoin="round"/>\n'
    body += f'  <rect x="14" y="128" width="280" height="14" fill="{STRIPE}" {st(4)}/>\n'
    body += f'  <rect x="282" y="112" width="12" height="12" rx="4" fill="#FFF6B0" {st(3)}/>\n'
    body += f'  <rect x="228" y="40" width="26" height="18" rx="7" fill="#4FA8FF" {st(5)}/>\n'
    for x in (34, 90, 146):
        body += f'  <rect x="{x}" y="92" width="44" height="26" rx="5" fill="{RED[2]}" {st(4)}/>\n'
    body += f'  <path d="M112 96 Q104 106 104 110 A8 8 0 0 0 120 110 Q120 106 112 96 Z" fill="#7CC8FF" {st(3)}/>\n'
    # Merdiven: arkadan öne, hafif yukarı
    body += f'  <path d="M30 70 L200 52" stroke="{OUT}" stroke-width="16" stroke-linecap="round"/>\n'
    body += f'  <path d="M30 70 L200 52" stroke="#E8E4F2" stroke-width="9" stroke-linecap="round"/>\n'
    for k in range(1, 9):
        x = 30 + k * 19
        y = 70 - k * 2.0
        body += f'  <path d="M{x} {y - 4} L{x} {y + 4}" stroke="#9F98BC" stroke-width="4" stroke-linecap="round"/>\n'
    body += f'  <rect x="40" y="66" width="22" height="14" rx="4" fill="#C9C3D6" {st(4)}/>\n'
    for x in (64, 246):
        body += f'  <circle cx="{x}" cy="150" r="22" fill="#4A4560" {st(6)}/>\n  <circle cx="{x}" cy="150" r="9" fill="#E8E4F2" {st(3)}/>\n'
    defs = linear("govde", [(0, RED[0]), (1, RED[1])])
    write("kart_arac.svg", 300, 180, body, defs)


if __name__ == "__main__":
    animals()
    card_firefighter()
    card_truck()
    for name in ("kedi", "sincap", "tavsan", "panda"):
        card_animal(name)
    incident_basement()
    incident_bridge()
    item_ball()
    item_book()
    item_teddy()
    helmet()
    jacket()
    gear_icon()
    incident_tree()
    incident_bin()
    incident_window()
    incident_roof()
    tool_lamp()
    tool_rope()
    tool_net()
