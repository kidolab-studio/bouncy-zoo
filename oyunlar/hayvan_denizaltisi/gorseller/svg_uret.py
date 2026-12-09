# Hayvan Denizaltısı görselleri: sadece Python standart kütüphanesiyle SVG üretir.
# Çalıştırma: python svg_uret.py   (bu klasöre yazar; Godot'ta 2x + mipmap içe aktarılır)
# Hayvan çizimleri Hayvanları Besle'nin gorseller/svg_uret.py'sinden (içe aktarılır, o dosyaya dokunulmaz); kalp, yıldız,
# ışıltı Hayvan İtfaiyesi'nden kopya.
#
# - hayvanlar/<ad>_govde.svg, <ad>_kafa.svg: Besle'deki hayvanlar (256'lık tuval; yüzü hayvan_yuzu.gd kodla çizer).
# - baslik.svg: kafayı saran cam dalış fanusu (256'lık kafa tuvalinde; altında yaka halkası).
# - canli_kaplumbaga.svg: deniz kaplumbağası (yandan, sağa bakar, gülümser; 256x192).
# - gorev_ag.svg: görev balonundaki simge (ağa dolanmış kaplumbağa ve yuvarlak uçlu makas; 200x200).
# - canli_yunus.svg: yunus yavrusu (yandan, sağa bakar, gülümser; 256x192).
# - cop_sise.svg, cop_kutu.svg, cop_terlik.svg: dipteki çöpler (128x128; temiz, eski görünür ama iğrenç değil).
# - gorev_cop.svg: görev simgesi (çöpler ve onları alan kıskaç, altında sepet; 216x200).
# - canli_ahtapot.svg: küçük ahtapot (önden, gülümser, kıvrık kollar; 256x192).
# - gorev_magara.svg: görev simgesi (karanlık mağara ağzı, fener ışığı, içinde ışıltılar; 216x200).
# - alet_makas.svg, alet_kiskac.svg, alet_fener.svg: iskeledeki raftaki aletler (128x128).
# Logo, yazı, amblem yok; tanınan bir çizgi film ekibini ya da deniz karakterini çağrıştıran çizim yapılmaz.

import importlib.util
import os

HERE = os.path.dirname(os.path.abspath(__file__))
GAMES = os.path.join(HERE, "..", "..")

_spec = importlib.util.spec_from_file_location("besle_svg", os.path.join(GAMES, "hayvan_besle", "gorseller", "svg_uret.py"))
besle = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(besle)

OUT = besle.OUT
st, shine, radial, linear = besle.st, besle.shine, besle.radial, besle.linear

SHELL = ("#9BE0A0", "#4FB878", "#2F8A5A")     # açık, ana, koyu
SKIN = ("#C8F0B0", "#8FD07A", "#5FA857")
ROPE = "#E8C98A"


def write(name: str, w: float, h: float, body: str, defs: str = "") -> None:
    besle.HERE = HERE
    besle.write(name, w, h, body, defs)


def animals() -> None:
    for name, draw in besle.ANIMALS.items():
        bd, b, hd, h = draw()
        write(f"hayvanlar/{name}_govde.svg", 256, 256, b, bd)
        write(f"hayvanlar/{name}_kafa.svg", 256, 256, h, hd)


def dome() -> None:
    # Dalış başlığı: kafayı saran saydam cam fanus, kenarı açık mavi, üstte parlama; altta turuncu yaka halkası
    d = radial("cam", [(0, "#FFFFFF"), (0.7, "#CFF1FF"), (1, "#8FD6F5")], 0.35, 0.3, 0.8)
    g = f'  <circle cx="128" cy="122" r="112" fill="url(#cam)" opacity="0.28"/>\n'
    g += f'  <circle cx="128" cy="122" r="112" fill="none" stroke="{OUT}" stroke-width="9"/>\n'
    g += '  <circle cx="128" cy="122" r="106" fill="none" stroke="#BFEFFF" stroke-width="5" opacity="0.9"/>\n'
    g += '  <path d="M62 70 Q82 36 124 28" fill="none" stroke="#FFFFFF" stroke-width="12" stroke-linecap="round" opacity="0.85"/>\n'
    g += '  <circle cx="186" cy="66" r="7" fill="#FFFFFF" opacity="0.8"/>\n'
    g += f'  <path d="M52 214 Q128 246 204 214 L204 232 Q128 262 52 232 Z" fill="#FF9F40" {st(7)}/>\n'
    for x in (82, 128, 174):
        g += f'  <circle cx="{x}" cy="{236 if x == 128 else 230}" r="6" fill="#FFE3B8" {st(3)}/>\n'
    write("baslik.svg", 256, 256, g, d)


def _turtle(ox: float = 0, oy: float = 0, k: float = 1.0) -> str:
    # Deniz kaplumbağası (sağa bakar): arka ve ön yüzgeçler, yeşil kubbe kabuk ve plakaları, kafa ve mutlu yüz
    def p(x, y):
        return f"{ox + x * k:.1f} {oy + y * k:.1f}"

    def c(x, y):
        return ox + x * k, oy + y * k
    g = ""
    # Uzak yüzgeçler (koyu)
    g += f'  <path d="M{p(70, 124)} Q{p(34, 150)} {p(28, 170)} Q{p(52, 172)} {p(92, 136)} Z" fill="{SKIN[2]}" {st(6 * k)}/>\n'
    g += f'  <path d="M{p(150, 128)} Q{p(150, 176)} {p(124, 184)} Q{p(160, 186)} {p(178, 132)} Z" fill="{SKIN[2]}" {st(6 * k)}/>\n'
    # Kuyruk
    g += f'  <path d="M{p(40, 108)} L{p(16, 116)} L{p(42, 122)} Z" fill="url(#deri)" {st(6 * k)}/>\n'
    # Karın şeridi ve kabuk
    g += f'  <path d="M{p(36, 112)} Q{p(118, 146)} {p(196, 112)} Q{p(118, 132)} {p(36, 112)} Z" fill="#F6E7A8" {st(6 * k)}/>\n'
    g += f'  <path d="M{p(34, 112)} Q{p(40, 40)} {p(118, 36)} Q{p(196, 40)} {p(200, 112)} Q{p(118, 128)} {p(34, 112)} Z" fill="url(#kabuk)" {st(7 * k)}/>\n'
    for (x, y, rx, ry) in ((118, 74, 26, 20), (74, 88, 20, 16), (162, 88, 20, 16), (96, 54, 14, 10), (140, 54, 14, 10)):
        cx, cy = c(x, y)
        g += f'  <ellipse cx="{cx:.1f}" cy="{cy:.1f}" rx="{rx * k:.1f}" ry="{ry * k:.1f}" fill="{SHELL[0]}" stroke="{SHELL[2]}" stroke-width="{4 * k:.1f}"/>\n'
    sx, sy = c(78, 52)
    g += shine(sx, sy, 16 * k, 7 * k, -25, 0.7)
    # Yakın yüzgeçler
    g += f'  <path d="M{p(66, 116)} Q{p(36, 128)} {p(22, 150)} Q{p(52, 150)} {p(88, 124)} Z" fill="url(#deri)" {st(6 * k)}/>\n'
    g += f'  <path d="M{p(160, 116)} Q{p(176, 160)} {p(150, 176)} Q{p(196, 170)} {p(188, 118)} Z" fill="url(#deri)" {st(6 * k)}/>\n'
    # Boyun ve kafa
    g += f'  <path d="M{p(184, 92)} Q{p(200, 86)} {p(210, 96)} L{p(206, 116)} Q{p(192, 116)} {p(184, 108)} Z" fill="url(#deri)" {st(6 * k)}/>\n'
    hx, hy = c(220, 90)
    g += f'  <ellipse cx="{hx:.1f}" cy="{hy:.1f}" rx="{30 * k:.1f}" ry="{27 * k:.1f}" fill="url(#deri)" {st(6 * k)}/>\n'
    for (x, y, r) in ((210, 80, 3.5), (226, 98, 3), (204, 98, 2.5)):
        cx, cy = c(x, y)
        g += f'  <circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r * k:.1f}" fill="{SKIN[2]}" opacity="0.6"/>\n'
    ex, ey = c(228, 84)
    g += f'  <ellipse cx="{ex:.1f}" cy="{ey:.1f}" rx="{7 * k:.1f}" ry="{9 * k:.1f}" fill="url(#goz)"/>\n'
    g += f'  <circle cx="{ex + 2 * k:.1f}" cy="{ey - 3 * k:.1f}" r="{2.8 * k:.1f}" fill="#FFFFFF"/>\n'
    bx, by = c(232, 102)
    g += f'  <ellipse cx="{bx:.1f}" cy="{by:.1f}" rx="{9 * k:.1f}" ry="{5 * k:.1f}" fill="url(#yanak)"/>\n'
    g += f'  <path d="M{p(232, 100)} Q{p(242, 108)} {p(250, 98)}" fill="none" stroke="{OUT}" stroke-width="{4 * k:.1f}" stroke-linecap="round"/>\n'
    return g


def turtle_defs() -> str:
    return (radial("kabuk", [(0, SHELL[0]), (0.6, SHELL[1]), (1, SHELL[2])])
            + radial("deri", [(0, SKIN[0]), (0.6, SKIN[1]), (1, SKIN[2])]) + besle.EYE_DEFS)


def turtle() -> None:
    write("canli_kaplumbaga.svg", 256, 192, _turtle(), turtle_defs())


def mission_net() -> None:
    # Görev simgesi: ağa dolanmış kaplumbağa (ağın düğümleri) ve yanında yuvarlak uçlu makas (200x200)
    g = _turtle(0, 30, 0.72)
    for x in range(36, 190, 38):
        g += f'  <path d="M{x} 40 Q{x + 8} 100 {x - 4} 150" fill="none" stroke="{OUT}" stroke-width="7"/>\n'
        g += f'  <path d="M{x} 40 Q{x + 8} 100 {x - 4} 150" fill="none" stroke="{ROPE}" stroke-width="3.5"/>\n'
    for y in (66, 118):
        g += f'  <path d="M14 {y} Q100 {y + 10} 188 {y - 4}" fill="none" stroke="{OUT}" stroke-width="7"/>\n'
        g += f'  <path d="M14 {y} Q100 {y + 10} 188 {y - 4}" fill="none" stroke="{ROPE}" stroke-width="3.5"/>\n'
    g += f'  <circle cx="78" cy="98" r="10" fill="#FF6F8A" {st(4)}/>\n'
    # Makas (sağ altta; yuvarlak uçlu)
    g += f'  <path d="M150 150 L190 186" stroke="{OUT}" stroke-width="14" stroke-linecap="round"/>\n'
    g += f'  <path d="M150 150 L190 186" stroke="#E8E4F2" stroke-width="7" stroke-linecap="round"/>\n'
    g += f'  <path d="M190 150 L150 186" stroke="{OUT}" stroke-width="14" stroke-linecap="round"/>\n'
    g += f'  <path d="M190 150 L150 186" stroke="#E8E4F2" stroke-width="7" stroke-linecap="round"/>\n'
    for x in (142, 198):
        g += f'  <circle cx="{x}" cy="{144}" r="13" fill="none" stroke="{OUT}" stroke-width="12"/>\n'
        g += f'  <circle cx="{x}" cy="{144}" r="13" fill="none" stroke="#FF9F40" stroke-width="6"/>\n'
    write("gorev_ag.svg", 216, 200, g, turtle_defs())


DOLPHIN = ("#D8ECFA", "#8EC3EA", "#5E97C8")   # açık, ana, koyu
BELLY = "#F4FAFF"


def _dolphin(ox: float = 0, oy: float = 0, k: float = 1.0) -> str:
    # Yunus yavrusu (sağa bakar): kuyruk yüzgeci solda, sırt yüzgeci, yan yüzgeç, kısa burun, büyük göz, gülümseme
    def p(x, y):
        return f"{ox + x * k:.1f} {oy + y * k:.1f}"

    def c(x, y):
        return ox + x * k, oy + y * k
    g = ""
    # Uzak yan yüzgeç
    g += f'  <path d="M{p(150, 120)} Q{p(150, 156)} {p(128, 166)} Q{p(160, 160)} {p(172, 122)} Z" fill="{DOLPHIN[2]}" {st(6 * k)}/>\n'
    # Kuyruk yüzgeci
    g += f'  <path d="M{p(44, 104)} Q{p(26, 70)} {p(10, 64)} Q{p(30, 96)} {p(24, 104)} Q{p(16, 132)} {p(8, 146)} Q{p(36, 130)} {p(50, 112)} Z" fill="url(#yunus)" {st(6 * k)}/>\n'
    # Sırt yüzgeci
    g += f'  <path d="M{p(106, 60)} Q{p(116, 38)} {p(136, 34)} Q{p(132, 48)} {p(140, 58)} Z" fill="url(#yunus)" {st(6 * k)}/>\n'
    # Gövde (kalın, yuvarlak; burun sağda)
    g += (f'  <path d="M{p(40, 110)} Q{p(58, 54)} {p(138, 50)} Q{p(212, 46)} {p(228, 92)} Q{p(246, 96)} {p(250, 106)} '
          f'Q{p(248, 120)} {p(226, 120)} Q{p(204, 158)} {p(132, 154)} Q{p(64, 150)} {p(40, 110)} Z" fill="url(#yunus)" {st(7 * k)}/>\n')
    # Karın
    g += f'  <path d="M{p(66, 128)} Q{p(130, 156)} {p(204, 132)} Q{p(216, 126)} {p(226, 120)} Q{p(180, 138)} {p(66, 128)} Z" fill="{BELLY}"/>\n'
    g += f'  <path d="M{p(222, 120)} Q{p(236, 120)} {p(246, 112)}" fill="none" stroke="{OUT}" stroke-width="{4 * k:.1f}" stroke-linecap="round"/>\n'
    sx, sy = c(130, 78)
    g += shine(sx, sy, 30 * k, 7 * k, -8, 0.7)
    # Soluk deliği
    hx, hy = c(172, 62)
    g += f'  <ellipse cx="{hx:.1f}" cy="{hy:.1f}" rx="{5 * k:.1f}" ry="{2.5 * k:.1f}" fill="{DOLPHIN[2]}"/>\n'
    # Yakın yan yüzgeç
    g += f'  <path d="M{p(150, 122)} Q{p(140, 160)} {p(112, 170)} Q{p(150, 168)} {p(176, 128)} Z" fill="url(#yunus)" {st(6 * k)}/>\n'
    # Göz, yanak
    ex, ey = c(202, 90)
    g += f'  <ellipse cx="{ex:.1f}" cy="{ey:.1f}" rx="{10 * k:.1f}" ry="{12 * k:.1f}" fill="url(#goz)"/>\n'
    g += f'  <circle cx="{ex + 2.5 * k:.1f}" cy="{ey - 3.5 * k:.1f}" r="{3.2 * k:.1f}" fill="#FFFFFF"/>\n'
    bx, by = c(206, 110)
    g += f'  <ellipse cx="{bx:.1f}" cy="{by:.1f}" rx="{9 * k:.1f}" ry="{5 * k:.1f}" fill="url(#yanak)"/>\n'
    return g


def dolphin_defs() -> str:
    return radial("yunus", [(0, DOLPHIN[0]), (0.6, DOLPHIN[1]), (1, DOLPHIN[2])], 0.45, 0.3, 0.8) + besle.EYE_DEFS


def dolphin() -> None:
    write("canli_yunus.svg", 256, 192, _dolphin(0, 10), dolphin_defs())


def _bottle(ox: float, oy: float, k: float, angle: float = 0) -> str:
    # Yatık plastik şişe (yeşilimsi saydam), mavi kapak
    g = f'  <g transform="translate({ox:.1f} {oy:.1f}) rotate({angle}) scale({k})">\n'
    g += f'    <path d="M-44 -18 Q-50 0 -44 18 L22 18 Q30 18 34 10 L44 8 L44 -8 L34 -10 Q30 -18 22 -18 Z" fill="#BDF0D8" fill-opacity="0.9" {st(6)}/>\n'
    g += '    <path d="M-30 -10 L14 -10" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round" opacity="0.8"/>\n'
    g += f'    <rect x="-24" y="-18" width="26" height="36" fill="#7FD3F0" {st(4)}/>\n'
    g += f'    <rect x="44" y="-11" width="12" height="22" rx="3" fill="#4D8FE8" {st(5)}/>\n'
    g += '  </g>\n'
    return g


def _can(ox: float, oy: float, k: float, angle: float = 0) -> str:
    # Ezik içecek kutusu (kırmızı, gümüş kapak), dümdüz yazısız
    g = f'  <g transform="translate({ox:.1f} {oy:.1f}) rotate({angle}) scale({k})">\n'
    g += f'    <path d="M-26 -36 L26 -36 L24 -6 L30 4 L26 36 L-26 36 L-30 4 L-24 -6 Z" fill="#FF6B6B" {st(6)}/>\n'
    g += f'    <rect x="-28" y="-44" width="56" height="12" rx="5" fill="#D9D4E8" {st(5)}/>\n'
    g += f'    <rect x="-28" y="32" width="56" height="10" rx="5" fill="#D9D4E8" {st(5)}/>\n'
    g += '    <path d="M-26 -2 L26 -2" stroke="#FFD23F" stroke-width="8"/>\n'
    g += '    <path d="M-14 -26 L-14 24" stroke="#FFFFFF" stroke-width="6" stroke-linecap="round" opacity="0.6"/>\n'
    g += '  </g>\n'
    return g


def _slipper(ox: float, oy: float, k: float, angle: float = 0) -> str:
    # Eski terlik (yandan üstten görünüş): turuncu taban, mavi bant
    g = f'  <g transform="translate({ox:.1f} {oy:.1f}) rotate({angle}) scale({k})">\n'
    g += f'    <path d="M-50 4 Q-52 -18 -30 -20 L30 -14 Q54 -10 52 6 Q50 20 30 20 L-30 20 Q-50 22 -50 4 Z" fill="#FFB347" {st(6)}/>\n'
    g += '    <path d="M-40 6 Q0 12 40 6" fill="none" stroke="#E08A20" stroke-width="4" stroke-linecap="round"/>\n'
    g += f'    <path d="M0 -16 Q14 -40 30 -14" fill="none" stroke="{OUT}" stroke-width="14" stroke-linecap="round"/>\n'
    g += '    <path d="M0 -16 Q14 -40 30 -14" fill="none" stroke="#5DADE2" stroke-width="7" stroke-linecap="round"/>\n'
    g += '  </g>\n'
    return g


def litter() -> None:
    write("cop_sise.svg", 128, 128, _bottle(60, 66, 1.0, -18))
    write("cop_kutu.svg", 128, 128, _can(64, 64, 1.15, 14))
    write("cop_terlik.svg", 128, 128, _slipper(64, 70, 1.05, -8))


def mission_litter() -> None:
    # Görev simgesi: dipteki şişe, kutu, terlik; üstte onları alan kıskaç; sağda sepet (216x200)
    g = f'  <path d="M6 170 Q108 150 210 172 L210 200 L6 200 Z" fill="#F2D59A" {st(5)}/>\n'
    g += _slipper(52, 160, 0.62, -8)
    g += _bottle(104, 150, 0.62, 12)
    g += _can(70, 104, 0.62, -20)
    # Kıskaç (üstten iner, kutuyu tutar)
    g += f'  <path d="M70 6 L70 64" stroke="{OUT}" stroke-width="16" stroke-linecap="round"/>\n'
    g += '  <path d="M70 6 L70 64" stroke="#C9C3D6" stroke-width="9" stroke-linecap="round"/>\n'
    for side in (-1, 1):
        g += f'  <path d="M70 64 L{70 + side * 24} 82 L{70 + side * 18} 94" fill="none" stroke="{OUT}" stroke-width="14" stroke-linecap="round" stroke-linejoin="round"/>\n'
        g += f'  <path d="M70 64 L{70 + side * 24} 82 L{70 + side * 18} 94" fill="none" stroke="#2EC4B6" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/>\n'
    g += f'  <circle cx="70" cy="64" r="9" fill="#1F978C" {st(5)}/>\n'
    # Sepet ve içine giden ok
    g += f'  <path d="M150 96 L204 96 L196 140 L158 140 Z" fill="#E8C98A" {st(6)}/>\n'
    for x in (166, 177, 188):
        g += f'  <path d="M{x} 100 L{x - 1} 136" stroke="#B8955A" stroke-width="4"/>\n'
    g += f'  <path d="M104 40 Q150 20 172 74" fill="none" stroke="{OUT}" stroke-width="12" stroke-linecap="round"/>\n'
    g += '  <path d="M104 40 Q150 20 172 74" fill="none" stroke="#FF8FA3" stroke-width="6" stroke-linecap="round"/>\n'
    g += f'  <path d="M160 68 L174 84 L184 64 Z" fill="#FF8FA3" {st(4)}/>\n'
    write("gorev_cop.svg", 216, 200, g)


OCTO = ("#FFC6E0", "#F78FB3", "#D0648E")      # açık, ana, koyu


def _octopus(ox: float = 0, oy: float = 0, k: float = 1.0) -> str:
    # Küçük ahtapot (önden): yuvarlak kafa, altta kıvrılan 6 kol (iki yanlara), benekler, büyük gözler, gülümseme
    def p(x, y):
        return f"{ox + x * k:.1f} {oy + y * k:.1f}"

    def c(x, y):
        return ox + x * k, oy + y * k
    g = ""
    # Kollar: kalın, ucu kıvrık (arkadakiler koyu); (başlangıç x, uç x, uç y, kıvrım yönü)
    arms = [(84, 26, 150, -1), (172, 230, 150, 1), (100, 62, 182, -1), (156, 194, 182, 1), (118, 108, 188, 1), (138, 150, 188, -1)]
    for i, (x0, x1, y1, side) in enumerate(arms):
        color = OCTO[1] if i >= 2 else OCTO[2]
        mx, my = (x0 + x1) / 2 - side * 10, (128 + y1) / 2 + 18
        curl = f"{p(x1 + side * 14, y1 - 6)} {p(x1 + side * 10, y1 - 18)}"
        d = f"M{p(x0, 128)} Q{p(mx, my)} {p(x1, y1)} Q{curl}"
        g += f'  <path d="{d}" fill="none" stroke="{OUT}" stroke-width="{26 * k:.1f}" stroke-linecap="round" stroke-linejoin="round"/>\n'
        g += f'  <path d="{d}" fill="none" stroke="{color}" stroke-width="{15 * k:.1f}" stroke-linecap="round" stroke-linejoin="round"/>\n'
    # Kafa
    hx, hy = c(128, 92)
    g += f'  <ellipse cx="{hx:.1f}" cy="{hy:.1f}" rx="{78 * k:.1f}" ry="{72 * k:.1f}" fill="url(#ahtapot)" {st(7 * k)}/>\n'
    for (x, y, r) in ((92, 56, 8), (160, 50, 6), (176, 80, 5), (80, 86, 5)):
        sx, sy = c(x, y)
        g += f'  <circle cx="{sx:.1f}" cy="{sy:.1f}" r="{r * k:.1f}" fill="{OCTO[0]}"/>\n'
    sx, sy = c(112, 40)
    g += shine(sx, sy, 22 * k, 9 * k, -20, 0.7)
    # Gözler, yanaklar, ağız
    for x in (104, 152):
        ex, ey = c(x, 100)
        g += f'  <ellipse cx="{ex:.1f}" cy="{ey:.1f}" rx="{12 * k:.1f}" ry="{15 * k:.1f}" fill="url(#goz)"/>\n'
        g += f'  <circle cx="{ex + 3 * k:.1f}" cy="{ey - 5 * k:.1f}" r="{4.5 * k:.1f}" fill="#FFFFFF"/>\n'
    for x in (84, 172):
        bx, by = c(x, 122)
        g += f'  <ellipse cx="{bx:.1f}" cy="{by:.1f}" rx="{11 * k:.1f}" ry="{6 * k:.1f}" fill="url(#yanak)"/>\n'
    g += f'  <path d="M{p(116, 124)} Q{p(128, 136)} {p(140, 124)}" fill="none" stroke="{OUT}" stroke-width="{5 * k:.1f}" stroke-linecap="round"/>\n'
    return g


def octopus_defs() -> str:
    return radial("ahtapot", [(0, OCTO[0]), (0.6, OCTO[1]), (1, OCTO[2])], 0.4, 0.3, 0.8) + besle.EYE_DEFS


def octopus() -> None:
    write("canli_ahtapot.svg", 256, 192, _octopus(0, -4, 0.98), octopus_defs())


def _lantern(ox: float, oy: float, k: float, angle: float = 0) -> str:
    # El feneri: turkuaz gövde, turuncu kafa, sarı cam (sağa bakar)
    g = f'  <g transform="translate({ox:.1f} {oy:.1f}) rotate({angle}) scale({k})">\n'
    g += f'    <rect x="-46" y="-14" width="56" height="28" rx="10" fill="#2EC4B6" {st(6)}/>\n'
    g += '    <rect x="-34" y="-8" width="10" height="16" rx="3" fill="#1F978C"/>\n'
    g += f'    <path d="M10 -16 L34 -28 L34 28 L10 16 Z" fill="#FF9F40" {st(6)}/>\n'
    g += f'    <ellipse cx="36" cy="0" rx="8" ry="28" fill="#FFF3A0" {st(5)}/>\n'
    g += '  </g>\n'
    return g


def _scissors(ox: float, oy: float, k: float, angle: float = 0) -> str:
    # Yuvarlak uçlu makas: iki gri ağız, turuncu halkalar
    g = f'  <g transform="translate({ox:.1f} {oy:.1f}) rotate({angle}) scale({k})">\n'
    for a in (-14, 14):
        g += f'    <g transform="rotate({a})"><path d="M-6 0 L52 0" stroke="{OUT}" stroke-width="20" stroke-linecap="round"/>'
        g += '<path d="M-6 0 L52 0" stroke="#E8E4F2" stroke-width="11" stroke-linecap="round"/></g>\n'
    for y in (-20, 20):
        g += f'    <circle cx="-26" cy="{y}" r="15" fill="none" stroke="{OUT}" stroke-width="14"/>\n'
        g += f'    <circle cx="-26" cy="{y}" r="15" fill="none" stroke="#FF9F40" stroke-width="7"/>\n'
    g += f'    <circle cx="0" cy="0" r="6" fill="#C9C3D6" {st(4)}/>\n'
    g += '  </g>\n'
    return g


def _claw(ox: float, oy: float, k: float, angle: float = 0) -> str:
    # Kıskaç: gri kol, turkuaz iki parmak (aşağı bakar)
    g = f'  <g transform="translate({ox:.1f} {oy:.1f}) rotate({angle}) scale({k})">\n'
    g += f'    <path d="M0 -46 L0 2" stroke="{OUT}" stroke-width="18" stroke-linecap="round"/>\n'
    g += '    <path d="M0 -46 L0 2" stroke="#C9C3D6" stroke-width="10" stroke-linecap="round"/>\n'
    for side in (-1, 1):
        g += f'    <path d="M0 2 L{side * 26} 22 L{side * 16} 40" fill="none" stroke="{OUT}" stroke-width="16" stroke-linecap="round" stroke-linejoin="round"/>\n'
        g += f'    <path d="M0 2 L{side * 26} 22 L{side * 16} 40" fill="none" stroke="#2EC4B6" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/>\n'
    g += f'    <circle cx="0" cy="2" r="10" fill="#1F978C" {st(5)}/>\n'
    g += '  </g>\n'
    return g


def tools() -> None:
    write("alet_makas.svg", 128, 128, _scissors(66, 64, 0.95, -30))
    write("alet_kiskac.svg", 128, 128, _claw(64, 66, 1.15))
    write("alet_fener.svg", 128, 128, _lantern(58, 64, 1.05, -10))


def mission_cave() -> None:
    # Görev simgesi: koyu mağara ağzı, soldan giren fener ışığı, içinde ışıltılar ve iki göz (216x200)
    g = f'  <path d="M14 196 L14 120 Q20 20 108 14 Q196 20 202 120 L202 196 Z" fill="#8F86B8" {st(7)}/>\n'
    g += f'  <path d="M44 196 L44 132 Q50 56 108 52 Q166 56 172 132 L172 196 Z" fill="#1E2452" {st(6)}/>\n'
    g += '  <path d="M40 160 L180 96 L186 176 Z" fill="#FFF3A0" opacity="0.55"/>\n'
    for (x, y, r) in ((132, 112, 9), (156, 146, 7), (98, 92, 6), (150, 80, 5)):
        g += f'  <circle cx="{x}" cy="{y}" r="{r * 2.2}" fill="#FFF3A0" opacity="0.35"/>\n'
        g += f'  <path d="M{x} {y - r * 1.6} L{x + r * 0.45} {y - r * 0.45} L{x + r * 1.6} {y} L{x + r * 0.45} {y + r * 0.45} L{x} {y + r * 1.6} L{x - r * 0.45} {y + r * 0.45} L{x - r * 1.6} {y} L{x - r * 0.45} {y - r * 0.45} Z" fill="#FFE066"/>\n'
    for x in (90, 112):
        g += f'  <ellipse cx="{x}" cy="134" rx="7" ry="9" fill="#FFFFFF"/>\n'
        g += f'  <circle cx="{x + 2}" cy="136" r="4" fill="{OUT}"/>\n'
    g += _lantern(30, 172, 0.55, -24)
    write("gorev_magara.svg", 216, 200, g)


if __name__ == "__main__":
    animals()
    dome()
    turtle()
    mission_net()
    dolphin()
    litter()
    mission_litter()
    octopus()
    tools()
    mission_cave()
