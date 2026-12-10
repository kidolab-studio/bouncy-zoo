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
# - alet_makas.svg, alet_kiskac.svg, alet_fener.svg, alet_balon.svg: iskeledeki raftaki aletler (128x128).
# - canli_balina.svg, canli_fok.svg, canli_yengec.svg: balina yavrusu, fok yavrusu (sağa bakar), yengeç (önden).
# - gorev_sandik.svg: görev simgesi (kumdaki sandık ve kaldırma balonu). Yavru görevinin simgesi yok: balon canlının
#   küçük resmini ve kalbi gösterir.
# - canli_denizati.svg: denizatı (yandan, sağa bakar, kıvrık kuyruk, gülümser; 256x192).
# - canli_denizanasi.svg, canli_denizyildizi.svg, canli_kirpi.svg, canli_vatoz.svg, canli_fener.svg: albüm canlıları
#   (denizanası, denizyıldızı, kirpi balığı, vatoz, ışıltılı fener balığı; hepsi gülümser, korkutucu değil; 256x192).
# - kart_kaptan.svg: final ekranının karakteri: cam dalış başlıklı, el sallayan mutlu kaptan ayı (256x256).
# - gorev_mercan.svg: görev simgesi (kumdaki mercan, renkli yuvaya inen yavru mercan; 216x200).
# Logo, yazı, amblem yok; tanınan bir çizgi film ekibini ya da deniz karakterini çağrıştıran çizim yapılmaz.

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


WHALE = ("#CFE0F7", "#7FA6DD", "#5577B8")     # açık, ana, koyu
SEAL = ("#F4F1EC", "#D9D2C8", "#B3A897")
CRAB = ("#FFB4A2", "#FF7B6B", "#D9534F")


def _whale(ox: float = 0, oy: float = 0, k: float = 1.0) -> str:
    # Balina yavrusu (sağa bakar): iri yuvarlak kafa, kısa gövde, kuyruk yüzgeci, açık renk karın çizgileri, gülümser
    def p(x, y):
        return f"{ox + x * k:.1f} {oy + y * k:.1f}"

    def c(x, y):
        return ox + x * k, oy + y * k
    g = ""
    g += f'  <path d="M{p(52, 104)} Q{p(30, 70)} {p(12, 66)} Q{p(26, 92)} {p(22, 104)} Q{p(18, 124)} {p(8, 140)} Q{p(34, 128)} {p(56, 112)} Z" fill="url(#balina)" {st(6 * k)}/>\n'
    g += (f'  <path d="M{p(48, 108)} Q{p(70, 52)} {p(150, 46)} Q{p(236, 44)} {p(244, 104)} Q{p(246, 150)} {p(176, 156)} '
          f'Q{p(96, 160)} {p(48, 108)} Z" fill="url(#balina)" {st(7 * k)}/>\n')
    g += f'  <path d="M{p(120, 132)} Q{p(180, 150)} {p(238, 124)} Q{p(230, 150)} {p(176, 154)} Q{p(130, 156)} {p(120, 132)} Z" fill="{WHALE[0]}"/>\n'
    for x in (150, 172, 194, 214):
        g += f'  <path d="M{p(x, 140)} L{p(x - 4, 152)}" stroke="{WHALE[2]}" stroke-width="{3 * k:.1f}" stroke-linecap="round" opacity="0.6"/>\n'
    g += f'  <path d="M{p(150, 132)} Q{p(150, 168)} {p(124, 176)} Q{p(162, 174)} {p(174, 136)} Z" fill="url(#balina)" {st(6 * k)}/>\n'
    sx, sy = c(150, 64)
    g += shine(sx, sy, 34 * k, 8 * k, -6, 0.65)
    ex, ey = c(206, 98)
    g += f'  <ellipse cx="{ex:.1f}" cy="{ey:.1f}" rx="{10 * k:.1f}" ry="{12 * k:.1f}" fill="url(#goz)"/>\n'
    g += f'  <circle cx="{ex + 3 * k:.1f}" cy="{ey - 4 * k:.1f}" r="{3.6 * k:.1f}" fill="#FFFFFF"/>\n'
    bx, by = c(214, 118)
    g += f'  <ellipse cx="{bx:.1f}" cy="{by:.1f}" rx="{10 * k:.1f}" ry="{5.5 * k:.1f}" fill="url(#yanak)"/>\n'
    g += f'  <path d="M{p(222, 124)} Q{p(234, 130)} {p(242, 120)}" fill="none" stroke="{OUT}" stroke-width="{4 * k:.1f}" stroke-linecap="round"/>\n'
    return g


def _seal(ox: float = 0, oy: float = 0, k: float = 1.0) -> str:
    # Fok yavrusu (sağa bakar): tombul açık gri gövde, arka yüzgeçler, ön yüzgeç, yuvarlak kafa, bıyık noktaları
    def p(x, y):
        return f"{ox + x * k:.1f} {oy + y * k:.1f}"

    def c(x, y):
        return ox + x * k, oy + y * k
    g = ""
    g += f'  <path d="M{p(44, 124)} Q{p(18, 108)} {p(8, 116)} Q{p(16, 134)} {p(46, 138)} Z" fill="{SEAL[2]}" {st(6 * k)}/>\n'
    g += f'  <path d="M{p(44, 132)} Q{p(16, 140)} {p(12, 156)} Q{p(34, 158)} {p(56, 140)} Z" fill="url(#fok)" {st(6 * k)}/>\n'
    g += (f'  <path d="M{p(40, 130)} Q{p(60, 86)} {p(130, 84)} Q{p(170, 82)} {p(190, 98)} L{p(196, 150)} '
          f'Q{p(130, 166)} {p(70, 154)} Q{p(42, 148)} {p(40, 130)} Z" fill="url(#fok)" {st(7 * k)}/>\n')
    hx, hy = c(196, 98)
    g += f'  <circle cx="{hx:.1f}" cy="{hy:.1f}" r="{50 * k:.1f}" fill="url(#fok)" {st(7 * k)}/>\n'
    g += f'  <path d="M{p(132, 146)} Q{p(140, 176)} {p(112, 184)} Q{p(150, 184)} {p(160, 148)} Z" fill="url(#fok)" {st(6 * k)}/>\n'
    for x in (100, 124, 76):
        sx, sy = c(x, 112)
        g += f'  <circle cx="{sx:.1f}" cy="{sy:.1f}" r="{4 * k:.1f}" fill="{SEAL[2]}" opacity="0.55"/>\n'
    sx, sy = c(184, 66)
    g += shine(sx, sy, 18 * k, 7 * k, -20, 0.7)
    for x in (184, 218):
        ex, ey = c(x, 94)
        g += f'  <ellipse cx="{ex:.1f}" cy="{ey:.1f}" rx="{11 * k:.1f}" ry="{13 * k:.1f}" fill="url(#goz)"/>\n'
        g += f'  <circle cx="{ex + 3 * k:.1f}" cy="{ey - 4 * k:.1f}" r="{4 * k:.1f}" fill="#FFFFFF"/>\n'
    nx, ny = c(206, 114)
    g += f'  <ellipse cx="{nx:.1f}" cy="{ny:.1f}" rx="{8 * k:.1f}" ry="{6 * k:.1f}" fill="{OUT}"/>\n'
    g += f'  <path d="M{p(196, 122)} Q{p(206, 132)} {p(216, 122)}" fill="none" stroke="{OUT}" stroke-width="{4 * k:.1f}" stroke-linecap="round"/>\n'
    for (x, y) in ((190, 120), (186, 126), (224, 120), (228, 126)):
        sx, sy = c(x, y)
        g += f'  <circle cx="{sx:.1f}" cy="{sy:.1f}" r="{2 * k:.1f}" fill="{OUT}" opacity="0.7"/>\n'
    for x in (170, 236):
        bx, by = c(x, 116)
        g += f'  <ellipse cx="{bx:.1f}" cy="{by:.1f}" rx="{8 * k:.1f}" ry="{5 * k:.1f}" fill="url(#yanak)"/>\n'
    return g


def _crab(ox: float = 0, oy: float = 0, k: float = 1.0) -> str:
    # Yengeç (önden): yassı yuvarlak kabuk, iki kıskaç kol, yanlarda bacaklar, sap üstünde gözler, gülümser
    def p(x, y):
        return f"{ox + x * k:.1f} {oy + y * k:.1f}"

    def c(x, y):
        return ox + x * k, oy + y * k
    g = ""
    for side in (-1, 1):
        for j in range(3):
            x0, y0 = 128 + side * 60, 130 + j * 12
            x1, y1 = 128 + side * (104 + j * 6), 150 + j * 16
            g += f'  <path d="M{p(x0, y0)} Q{p((x0 + x1) / 2, y0 - 10)} {p(x1, y1)}" fill="none" stroke="{OUT}" stroke-width="{14 * k:.1f}" stroke-linecap="round"/>\n'
            g += f'  <path d="M{p(x0, y0)} Q{p((x0 + x1) / 2, y0 - 10)} {p(x1, y1)}" fill="none" stroke="{CRAB[2]}" stroke-width="{7 * k:.1f}" stroke-linecap="round"/>\n'
        # Kıskaçlı kol
        ax, ay = 128 + side * 70, 112
        bx, by = 128 + side * 102, 74
        g += f'  <path d="M{p(ax, ay)} L{p(bx, by)}" stroke="{OUT}" stroke-width="{18 * k:.1f}" stroke-linecap="round"/>\n'
        g += f'  <path d="M{p(ax, ay)} L{p(bx, by)}" stroke="{CRAB[1]}" stroke-width="{10 * k:.1f}" stroke-linecap="round"/>\n'
        cx, cy = c(bx, by - 14)
        g += f'  <ellipse cx="{cx:.1f}" cy="{cy:.1f}" rx="{22 * k:.1f}" ry="{18 * k:.1f}" fill="url(#yengec)" {st(6 * k)}/>\n'
        g += f'  <path d="M{p(bx - side * 2, by - 36)} L{p(bx + side * 4, by - 16)}" stroke="{OUT}" stroke-width="{5 * k:.1f}" stroke-linecap="round"/>\n'
    hx, hy = c(128, 132)
    g += f'  <ellipse cx="{hx:.1f}" cy="{hy:.1f}" rx="{72 * k:.1f}" ry="{48 * k:.1f}" fill="url(#yengec)" {st(7 * k)}/>\n'
    sx, sy = c(104, 104)
    g += shine(sx, sy, 22 * k, 7 * k, -12, 0.7)
    for x in (106, 150):
        g += f'  <path d="M{p(x, 96)} L{p(x, 70)}" stroke="{OUT}" stroke-width="{9 * k:.1f}" stroke-linecap="round"/>\n'
        ex, ey = c(x, 62)
        g += f'  <circle cx="{ex:.1f}" cy="{ey:.1f}" r="{15 * k:.1f}" fill="#FFFFFF" {st(5 * k)}/>\n'
        g += f'  <circle cx="{ex + 3 * k:.1f}" cy="{ey + 2 * k:.1f}" r="{7 * k:.1f}" fill="{OUT}"/>\n'
        g += f'  <circle cx="{ex + 5 * k:.1f}" cy="{ey - 1 * k:.1f}" r="{2.5 * k:.1f}" fill="#FFFFFF"/>\n'
    for x in (92, 164):
        bx, by = c(x, 140)
        g += f'  <ellipse cx="{bx:.1f}" cy="{by:.1f}" rx="{10 * k:.1f}" ry="{6 * k:.1f}" fill="url(#yanak)"/>\n'
    g += f'  <path d="M{p(114, 142)} Q{p(128, 156)} {p(142, 142)}" fill="none" stroke="{OUT}" stroke-width="{5 * k:.1f}" stroke-linecap="round"/>\n'
    return g


def sea_defs() -> str:
    return (radial("balina", [(0, WHALE[0]), (0.6, WHALE[1]), (1, WHALE[2])], 0.45, 0.3, 0.8)
            + radial("fok", [(0, "#FFFFFF"), (0.6, SEAL[1]), (1, SEAL[2])], 0.45, 0.3, 0.8)
            + radial("yengec", [(0, CRAB[0]), (0.6, CRAB[1]), (1, CRAB[2])], 0.4, 0.3, 0.8)
            + radial("yunus", [(0, DOLPHIN[0]), (0.6, DOLPHIN[1]), (1, DOLPHIN[2])], 0.45, 0.3, 0.8) + besle.EYE_DEFS)


def more_creatures() -> None:
    write("canli_balina.svg", 256, 192, _whale(0, 6), sea_defs())
    write("canli_fok.svg", 256, 192, _seal(0, -2), sea_defs())
    write("canli_yengec.svg", 256, 192, _crab(0, 0), sea_defs())


def _balloon(ox: float, oy: float, k: float) -> str:
    # Kaldırma balonu: sarı, parlak, altında ip ve küçük ağırlık
    g = f'  <g transform="translate({ox:.1f} {oy:.1f}) scale({k})">\n'
    g += f'    <path d="M0 30 Q-8 50 4 66" fill="none" stroke="{OUT}" stroke-width="4" stroke-linecap="round"/>\n'
    g += f'    <rect x="-8" y="62" width="22" height="16" rx="4" fill="#C9C3D6" {st(5)}/>\n'
    g += f'    <ellipse cx="0" cy="-8" rx="38" ry="42" fill="#FFD23F" {st(6)}/>\n'
    g += f'    <path d="M-6 32 L6 32 L0 24 Z" fill="#FFB020" {st(4)}/>\n'
    g += '    <ellipse cx="-14" cy="-26" rx="10" ry="15" fill="#FFFFFF" opacity="0.7" transform="rotate(-20 -14 -26)"/>\n'
    g += '  </g>\n'
    return g


def balloon_tool() -> None:
    write("alet_balon.svg", 128, 128, _balloon(64, 58, 0.9))


def _chest(ox: float, oy: float, k: float, open_: bool = False) -> str:
    # Sandık: kahverengi tahta, turuncu metal kuşaklar, kilit
    g = f'  <g transform="translate({ox:.1f} {oy:.1f}) scale({k})">\n'
    g += f'    <rect x="-50" y="-10" width="100" height="56" rx="6" fill="#B87A45" {st(6)}/>\n'
    if open_:
        g += f'    <path d="M-50 -10 L-44 -58 L56 -48 L50 -10 Z" fill="#8F5A2E" {st(6)}/>\n'
        for (x, y, col) in ((-20, -18, "#FF8FA3"), (8, -24, "#FFE066"), (30, -16, "#8FE3FF")):
            g += f'    <circle cx="{x}" cy="{y}" r="12" fill="{col}" {st(4)}/>\n'
    else:
        g += f'    <path d="M-52 -10 Q0 -54 52 -10 Z" fill="#9A6234" {st(6)}/>\n'
    for x in (-30, 30):
        g += f'    <rect x="{x - 6}" y="-10" width="12" height="56" fill="#FF9F40" {st(4)}/>\n'
    g += f'    <rect x="-9" y="2" width="18" height="18" rx="3" fill="#FFD23F" {st(4)}/>\n'
    g += '  </g>\n'
    return g


def mission_chest() -> None:
    # Görev simgesi: kumdaki sandık, ona bağlı kaldırma balonu, yukarı ok (216x200)
    g = f'  <path d="M6 176 Q108 156 210 178 L210 200 L6 200 Z" fill="#F2D59A" {st(5)}/>\n'
    g += f'  <path d="M108 96 Q102 124 110 146" fill="none" stroke="{OUT}" stroke-width="5"/>\n'
    g += _chest(108, 156, 0.9)
    g += _balloon(108, 58, 1.0)
    g += f'  <path d="M176 130 L176 40" stroke="{OUT}" stroke-width="14" stroke-linecap="round"/>\n'
    g += '  <path d="M176 130 L176 40" stroke="#8FE3FF" stroke-width="7" stroke-linecap="round"/>\n'
    g += f'  <path d="M160 58 L176 34 L192 58 Z" fill="#8FE3FF" {st(5)}/>\n'
    write("gorev_sandik.svg", 216, 200, g)


HORSE = ("#FFEFB0", "#FFC94A", "#E39A1E")     # açık, ana, koyu


def _seahorse(ox: float = 0, oy: float = 0, k: float = 1.0) -> str:
    # Denizatı (sağa bakar): dik gövde, karın çizgileri, sırtta yelpaze yüzgeç, başta tepecik, boru burun, kıvrık kuyruk
    def p(x, y):
        return f"{ox + x * k:.1f} {oy + y * k:.1f}"

    def c(x, y):
        return ox + x * k, oy + y * k
    g = ""
    tail = f"M{p(118, 146)} Q{p(124, 180)} {p(98, 182)} Q{p(78, 180)} {p(82, 162)} Q{p(88, 148)} {p(102, 156)} Q{p(108, 162)} {p(100, 168)}"
    g += f'  <path d="{tail}" fill="none" stroke="{OUT}" stroke-width="{24 * k:.1f}" stroke-linecap="round" stroke-linejoin="round"/>\n'
    g += f'  <path d="{tail}" fill="none" stroke="{HORSE[1]}" stroke-width="{13 * k:.1f}" stroke-linecap="round" stroke-linejoin="round"/>\n'
    # Sırt yüzgeci
    g += f'  <path d="M{p(100, 96)} Q{p(62, 104)} {p(70, 132)} Q{p(86, 126)} {p(100, 128)} Z" fill="{HORSE[0]}" {st(5 * k)}/>\n'
    for (x, y) in ((76, 112), (78, 124)):
        g += f'  <path d="M{p(98, 112)} L{p(x, y)}" stroke="{HORSE[2]}" stroke-width="{3 * k:.1f}" stroke-linecap="round" opacity="0.7"/>\n'
    # Gövde
    g += (f'  <path d="M{p(118, 66)} Q{p(164, 74)} {p(164, 110)} Q{p(164, 148)} {p(124, 152)} Q{p(96, 150)} {p(96, 120)} '
          f'Q{p(96, 86)} {p(118, 66)} Z" fill="url(#denizati)" {st(7 * k)}/>\n')
    for j in range(4):
        y = 94 + j * 14
        g += f'  <path d="M{p(128, y)} Q{p(146, y + 2)} {p(158, y - 4)}" fill="none" stroke="{HORSE[2]}" stroke-width="{3.5 * k:.1f}" stroke-linecap="round" opacity="0.6"/>\n'
    # Başta tepecik
    for (x, y) in ((104, 30), (114, 20), (128, 16)):
        cx, cy = c(x, y)
        g += f'  <circle cx="{cx:.1f}" cy="{cy:.1f}" r="{9 * k:.1f}" fill="{HORSE[2]}" {st(5 * k)}/>\n'
    # Boru burun
    g += f'  <path d="M{p(148, 38)} L{p(184, 46)} Q{p(196, 54)} {p(184, 64)} L{p(148, 70)} Z" fill="url(#denizati)" {st(6 * k)}/>\n'
    hx, hy = c(128, 50)
    g += f'  <circle cx="{hx:.1f}" cy="{hy:.1f}" r="{32 * k:.1f}" fill="url(#denizati)" {st(7 * k)}/>\n'
    sx, sy = c(116, 32)
    g += shine(sx, sy, 14 * k, 6 * k, -20, 0.7)
    ex, ey = c(136, 46)
    g += f'  <ellipse cx="{ex:.1f}" cy="{ey:.1f}" rx="{10 * k:.1f}" ry="{12 * k:.1f}" fill="url(#goz)"/>\n'
    g += f'  <circle cx="{ex + 3 * k:.1f}" cy="{ey - 4 * k:.1f}" r="{3.6 * k:.1f}" fill="#FFFFFF"/>\n'
    bx, by = c(120, 64)
    g += f'  <ellipse cx="{bx:.1f}" cy="{by:.1f}" rx="{9 * k:.1f}" ry="{5 * k:.1f}" fill="url(#yanak)"/>\n'
    g += f'  <path d="M{p(136, 66)} Q{p(146, 74)} {p(156, 64)}" fill="none" stroke="{OUT}" stroke-width="{4 * k:.1f}" stroke-linecap="round"/>\n'
    return g


def seahorse() -> None:
    d = radial("denizati", [(0, HORSE[0]), (0.6, HORSE[1]), (1, HORSE[2])], 0.4, 0.3, 0.8) + besle.EYE_DEFS
    write("canli_denizati.svg", 256, 192, _seahorse(20, 0), d)


def mission_coral() -> None:
    # Görev simgesi: kumda dikili pembe dallı mercan; yanında mor kesik çizgili yuva, üstünde ona inen mor yavru mercan
    g = f'  <path d="M6 172 Q108 154 210 174 L210 200 L6 200 Z" fill="#F2D59A" {st(5)}/>\n'
    for (dx, h) in ((-22, 70), (0, 92), (22, 66)):
        g += f'  <path d="M58 172 L{58 + dx} {172 - h}" stroke="{OUT}" stroke-width="22" stroke-linecap="round"/>\n'
        g += f'  <path d="M58 172 L{58 + dx} {172 - h}" stroke="#FF8FA3" stroke-width="13" stroke-linecap="round"/>\n'
        g += f'  <circle cx="{58 + dx}" cy="{172 - h}" r="9" fill="#FFC2CE" {st(4)}/>\n'
    g += f'  <ellipse cx="156" cy="174" rx="38" ry="13" fill="none" stroke="#9B6BE0" stroke-width="7" stroke-dasharray="12 9"/>\n'
    for (dx, h) in ((-16, 44), (0, 58), (16, 42)):
        g += f'  <path d="M156 122 L{156 + dx} {122 - h}" stroke="{OUT}" stroke-width="18" stroke-linecap="round"/>\n'
        g += f'  <path d="M156 122 L{156 + dx} {122 - h}" stroke="#C68BFF" stroke-width="10" stroke-linecap="round"/>\n'
        g += f'  <circle cx="{156 + dx}" cy="{122 - h}" r="7" fill="#E2C6FF" {st(4)}/>\n'
    g += f'  <path d="M156 128 L156 150" stroke="{OUT}" stroke-width="12" stroke-linecap="round"/>\n'
    g += '  <path d="M156 128 L156 150" stroke="#8FE3FF" stroke-width="6" stroke-linecap="round"/>\n'
    g += f'  <path d="M144 146 L156 162 L168 146 Z" fill="#8FE3FF" {st(4)}/>\n'
    write("gorev_mercan.svg", 216, 200, g)


def _happy_face(name: str) -> str:
    # Mutlu yüz (256 tuval; Hayvan İtfaiyesi svg_uret.py'den kopya): kapalı yay gözler, pembe yanaklar, gülen ağız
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


def card_captain() -> None:
    # Final ekranı karakteri: cam dalış başlıklı mutlu ayı, sağ eliyle el sallar (yanında hareket çizgileri, kabarcıklar)
    bd, b, hd, h = besle.ANIMALS["ayi"]()
    head_defs = "".join(line + "\n" for line in hd.splitlines() if line and line not in bd)
    defs = bd + head_defs + besle.EYE_DEFS + radial("cam", [(0, "#FFFFFF"), (0.7, "#CFF1FF"), (1, "#8FD6F5")], 0.35, 0.3, 0.8)
    wave = f'  <path d="M196 196 Q214 160 220 128" fill="none" stroke="{OUT}" stroke-width="26" stroke-linecap="round"/>\n'
    wave += '  <path d="M196 196 Q214 160 220 128" fill="none" stroke="#B07A4A" stroke-width="16" stroke-linecap="round"/>\n'
    wave += f'  <circle cx="221" cy="120" r="17" fill="#C98F5A" {st(6)}/>\n'
    for r in (34, 48):
        wave += f'  <path d="M{221 + r * 0.7:.1f} {120 - r * 0.7:.1f} Q{221 + r:.1f} {120:.1f} {221 + r * 0.7:.1f} {120 + r * 0.7:.1f}" fill="none" stroke="{OUT}" stroke-width="5" stroke-linecap="round" opacity="0.7"/>\n'
    dome = '  <circle cx="128" cy="122" r="112" fill="url(#cam)" opacity="0.28"/>\n'
    dome += f'  <circle cx="128" cy="122" r="112" fill="none" stroke="{OUT}" stroke-width="9"/>\n'
    dome += '  <circle cx="128" cy="122" r="106" fill="none" stroke="#BFEFFF" stroke-width="5" opacity="0.9"/>\n'
    dome += '  <path d="M62 70 Q82 36 124 28" fill="none" stroke="#FFFFFF" stroke-width="12" stroke-linecap="round" opacity="0.85"/>\n'
    for (x, y, r) in ((30, 60, 9), (18, 30, 6), (38, 12, 4)):
        dome += f'  <circle cx="{x}" cy="{y}" r="{r}" fill="#CFF1FF" stroke="{OUT}" stroke-width="3"/>\n'
    write("kart_kaptan.svg", 256, 256, b + wave + h + _happy_face("ayi") + dome, defs)

def _capsule(x: float, y: float, w: float, h: float, fill: str, extra: str = "") -> str:
    return f'  <rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{h / 2:.1f}" fill="{fill}" {extra}/>\n'


def card_sub() -> None:
    # Menü kartı: turuncu-turkuaz denizaltı (oyundaki denizalti.gd çizimiyle aynı oranlar); büyük lombozda kaptan ayının
    # mutlu yüzü, kulede periskop, arkada pervane ve yüzgeçler. Tuval 400x264, birim u = 340, gövdenin ortası (206, 170)
    u, cx, cy = 340.0, 206.0, 170.0

    def p(x: float, y: float) -> str:
        return f"{cx + x * u:.1f} {cy + y * u:.1f}"

    body, light, dark, stripe, stripe_dark, metal, glass = ("#FF9F40", "#FFC27A", "#E07A24", "#2EC4B6", "#1F978C",
                                                             "#C9C3D6", "#BFEFFF")
    g = ""
    # Kuyruk yüzgeçleri ve pervane
    for pts in (((-0.36, -0.06), (-0.5, -0.24), (-0.46, -0.02)), ((-0.36, 0.08), (-0.5, 0.24), (-0.46, 0.06))):
        g += f'  <path d="M{p(*pts[0])} L{p(*pts[1])} L{p(*pts[2])} Z" fill="{stripe}" {st(6)} stroke-linejoin="round"/>\n'
    g += f'  <ellipse cx="{cx - 0.5 * u:.1f}" cy="{cy - 0.03 * u:.1f}" rx="7" ry="22" fill="{metal}" {st(5)}/>\n'
    g += f'  <ellipse cx="{cx - 0.5 * u:.1f}" cy="{cy + 0.07 * u:.1f}" rx="7" ry="22" fill="{metal}" {st(5)}/>\n'
    g += f'  <circle cx="{cx - 0.5 * u:.1f}" cy="{cy + 0.02 * u:.1f}" r="10" fill="{metal}" {st(5)}/>\n'
    # Periskop ve kule
    g += f'  <path d="M{p(0.04, -0.33)} L{p(0.04, -0.44)} L{p(0.1, -0.44)}" fill="none" stroke="{OUT}" stroke-width="17" stroke-linecap="round" stroke-linejoin="round"/>\n'
    g += f'  <path d="M{p(0.04, -0.33)} L{p(0.04, -0.44)} L{p(0.1, -0.44)}" fill="none" stroke="{metal}" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/>\n'
    tx, ty, tw, th = cx - 0.15 * u, cy - 0.33 * u, 0.24 * u, 0.22 * u
    g += f'  <rect x="{tx:.1f}" y="{ty:.1f}" width="{tw:.1f}" height="{th:.1f}" rx="18" fill="{body}" {st(6)}/>\n'
    g += f'  <rect x="{tx + 3:.1f}" y="{ty + th * 0.5:.1f}" width="{tw - 6:.1f}" height="{th * 0.18:.1f}" fill="{stripe}"/>\n'
    g += f'  <path d="M{tx + 10:.1f} {ty + 1:.1f} Q{tx + tw / 2:.1f} {ty - 22:.1f} {tx + tw - 10:.1f} {ty + 1:.1f} Z" fill="{stripe}" {st(5)}/>\n'
    # Gövde: yuvarlak uçlu kapsül, koyu karın, turkuaz şerit, parlama
    hx, hy, hw, hh = cx - 0.44 * u, cy - 0.17 * u, 0.84 * u, 0.36 * u
    g += _capsule(hx, hy, hw, hh, body, st(7))
    g += _capsule(cx - 0.4 * u, cy + 0.06 * u, 0.76 * u, 0.11 * u, dark)
    g += f'  <path d="M{p(-0.4, 0.07)} L{p(0.36, 0.07)}" stroke="{stripe}" stroke-width="{0.035 * u:.1f}" stroke-linecap="round"/>\n'
    g += f'  <path d="M{p(-0.3, -0.11)} L{p(0.0, -0.13)}" stroke="{light}" stroke-width="{0.035 * u:.1f}" stroke-linecap="round"/>\n'
    for x in (-0.08, -0.26):
        g += f'  <circle cx="{cx + x * u:.1f}" cy="{cy - 0.02 * u:.1f}" r="{0.05 * u:.1f}" fill="{metal}" {st(5)}/>\n'
        g += f'  <circle cx="{cx + x * u:.1f}" cy="{cy - 0.02 * u:.1f}" r="{0.033 * u:.1f}" fill="{glass}"/>\n'
    g += f'  <circle cx="{cx + 0.4 * u:.1f}" cy="{cy - 0.06 * u:.1f}" r="11" fill="#FFF3A0" {st(5)}/>\n'
    # Büyük lomboz: içinde kaptan ayının başı (Hayvan Besle çiziminden, mutlu yüz), önünde cam ve perçinli çerçeve
    px, py, r = cx + 0.17 * u, cy - 0.02 * u, 0.13 * u
    bd, b, hd, h = besle.ANIMALS["ayi"]()
    head_defs = "".join(line + "\n" for line in hd.splitlines() if line and line not in bd)
    defs = bd + head_defs + besle.EYE_DEFS + f'    <clipPath id="lomboz"><circle cx="{px:.1f}" cy="{py:.1f}" r="{r:.1f}"/></clipPath>\n'
    g += f'  <circle cx="{px:.1f}" cy="{py:.1f}" r="{r:.1f}" fill="#FFE8C8"/>\n'
    k = 0.52
    g += (f'  <g clip-path="url(#lomboz)"><g transform="translate({px - 128 * k:.1f} {py - 128 * k:.1f}) scale({k})">\n'
          + h + _happy_face("ayi") + '  </g></g>\n')
    g += f'  <circle cx="{px:.1f}" cy="{py:.1f}" r="{r:.1f}" fill="{glass}" opacity="0.18"/>\n'
    g += f'  <circle cx="{px:.1f}" cy="{py:.1f}" r="{r + 3:.1f}" fill="none" stroke="{OUT}" stroke-width="14"/>\n'
    g += f'  <circle cx="{px:.1f}" cy="{py:.1f}" r="{r:.1f}" fill="none" stroke="{metal}" stroke-width="7"/>\n'
    g += f'  <path d="M{px - r * 0.62:.1f} {py - r * 0.3:.1f} A{r * 0.7:.1f} {r * 0.7:.1f} 0 0 1 {px - r * 0.3:.1f} {py - r * 0.62:.1f}" fill="none" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round" opacity="0.8"/>\n'
    for j in range(6):
        a = 6.2832 * j / 6 + 0.3
        g += f'  <circle cx="{px + math.cos(a) * (r + 3):.1f}" cy="{py + math.sin(a) * (r + 3):.1f}" r="3" fill="{OUT}"/>\n'
    write("kart_denizalti.svg", 400, 264, g, defs)


ALBUM_COLORS = {
    "denizanasi": ("#FBE3FF", "#E7A8F5", "#B77AD6"),
    "denizyildizi": ("#FFD9B0", "#FF9F5A", "#E0703A"),
    "kirpi": ("#FFF6C8", "#FFE07A", "#E8B53C"),
    "vatoz": ("#D8E6F5", "#9DB8D9", "#6F8DB8"),
    "fener": ("#D6E4FF", "#8FA8F0", "#6478D0"),
}


def _eyes(points, rx=11, ry=13) -> str:
    g = ""
    for (x, y) in points:
        g += f'  <ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="url(#goz)"/>\n'
        g += f'  <circle cx="{x + 3}" cy="{y - 4}" r="{rx * 0.36:.1f}" fill="#FFFFFF"/>\n'
    return g


def _cheeks(points) -> str:
    return "".join(f'  <ellipse cx="{x}" cy="{y}" rx="10" ry="6" fill="url(#yanak)"/>\n' for (x, y) in points)


def _smile(x0, y0, x1, y1, depth=8) -> str:
    return f'  <path d="M{x0} {y0} Q{(x0 + x1) / 2} {y0 + depth} {x1} {y1}" fill="none" stroke="{OUT}" stroke-width="5" stroke-linecap="round"/>\n'


def _jellyfish() -> str:
    c = ALBUM_COLORS["denizanasi"]
    g = ""
    for x in (88, 112, 144, 168):
        d = f"M{x} 100 Q{x - 12} 124 {x} 146 Q{x + 12} 166 {x} 184"
        g += f'  <path d="{d}" fill="none" stroke="{OUT}" stroke-width="15" stroke-linecap="round"/>\n'
        g += f'  <path d="{d}" fill="none" stroke="{c[2]}" stroke-width="8" stroke-linecap="round"/>\n'
    g += (f'  <path d="M60 100 Q60 22 128 22 Q196 22 196 100 Q180 110 162 100 Q146 112 128 100 Q110 112 94 100 '
          f'Q76 110 60 100 Z" fill="url(#denizanasi)" {st(7)}/>\n')
    g += shine(100, 46, 22, 8, -20, 0.7)
    for (x, y, r) in ((158, 44, 6), (172, 62, 4), (84, 76, 4)):
        g += f'  <circle cx="{x}" cy="{y}" r="{r}" fill="#FFFFFF" opacity="0.6"/>\n'
    g += _eyes(((108, 66), (148, 66)), 10, 12) + _cheeks(((92, 84), (164, 84))) + _smile(116, 82, 140, 82, 10)
    return g


def _starfish() -> str:
    import math
    pts = []
    for k in range(10):
        a = -math.pi / 2 + k * math.pi / 5
        r = 84 if k % 2 == 0 else 38
        pts.append(f"{128 + math.cos(a) * r:.1f} {102 + math.sin(a) * r:.1f}")
    joined = " L".join(pts)
    g = f'  <path d="M{joined} Z" fill="url(#denizyildizi)" stroke="{OUT}" stroke-width="9" stroke-linejoin="round"/>\n'
    for k in range(5):
        a = -math.pi / 2 + k * 2 * math.pi / 5
        for d in (46, 62):
            g += f'  <circle cx="{128 + math.cos(a) * d:.1f}" cy="{102 + math.sin(a) * d:.1f}" r="4" fill="#FFF0E0" opacity="0.85"/>\n'
    g += shine(108, 70, 14, 6, -20, 0.6)
    g += _eyes(((114, 94), (142, 94)), 9, 11) + _cheeks(((102, 110), (154, 110))) + _smile(118, 110, 138, 110, 9)
    return g


def _puffer() -> str:
    import math
    c = ALBUM_COLORS["kirpi"]
    g = f'  <path d="M66 100 L24 70 Q34 100 24 130 Z" fill="{c[1]}" {st(6)}/>\n'
    for k in range(14):
        a = k * 2 * math.pi / 14
        x0, y0 = 132 + math.cos(a) * 60, 100 + math.sin(a) * 56
        x1, y1 = 132 + math.cos(a) * 80, 100 + math.sin(a) * 74
        g += f'  <path d="M{x0:.1f} {y0:.1f} L{x1:.1f} {y1:.1f}" stroke="{OUT}" stroke-width="10" stroke-linecap="round"/>\n'
        g += f'  <path d="M{x0:.1f} {y0:.1f} L{x1:.1f} {y1:.1f}" stroke="{c[2]}" stroke-width="5" stroke-linecap="round"/>\n'
    g += f'  <ellipse cx="132" cy="100" rx="66" ry="62" fill="url(#kirpi)" {st(7)}/>\n'
    g += f'  <path d="M90 124 Q132 156 176 124 Q160 150 132 152 Q104 150 90 124 Z" fill="#FFFFFF" opacity="0.7"/>\n'
    g += shine(110, 60, 20, 8, -20, 0.7)
    g += f'  <path d="M120 112 Q104 124 112 136" fill="{c[1]}" {st(5)}/>\n'
    g += _eyes(((150, 84), (176, 86)), 12, 14) + _cheeks(((140, 108), (188, 108)))
    g += f'  <ellipse cx="190" cy="116" rx="7" ry="8" fill="#8A2A4A" {st(4)}/>\n'
    return g


def _ray() -> str:
    c = ALBUM_COLORS["vatoz"]
    g = f'  <path d="M128 136 Q132 168 160 186" fill="none" stroke="{OUT}" stroke-width="12" stroke-linecap="round"/>\n'
    g += f'  <path d="M128 136 Q132 168 160 186" fill="none" stroke="{c[2]}" stroke-width="6" stroke-linecap="round"/>\n'
    g += (f'  <path d="M128 34 Q196 42 246 104 Q192 120 150 136 Q128 144 106 136 Q64 120 10 104 Q60 42 128 34 Z" '
          f'fill="url(#vatoz)" {st(7)}/>\n')
    for (x, y, r) in ((70, 92, 6), (190, 92, 6), (92, 112, 4), (168, 112, 4), (128, 124, 5)):
        g += f'  <circle cx="{x}" cy="{y}" r="{r}" fill="#FFFFFF" opacity="0.55"/>\n'
    g += shine(112, 54, 22, 7, -10, 0.6)
    g += _eyes(((110, 76), (146, 76)), 10, 12) + _cheeks(((98, 96), (158, 96))) + _smile(116, 96, 140, 96, 10)
    return g


def _lanternfish() -> str:
    c = ALBUM_COLORS["fener"]
    g = f'  <path d="M58 104 L16 72 Q28 104 16 136 Z" fill="{c[2]}" {st(6)}/>\n'
    g += f'  <path d="M146 54 Q164 18 200 26" fill="none" stroke="{OUT}" stroke-width="9" stroke-linecap="round"/>\n'
    g += f'  <path d="M146 54 Q164 18 200 26" fill="none" stroke="{c[2]}" stroke-width="4" stroke-linecap="round"/>\n'
    g += '  <circle cx="204" cy="28" r="26" fill="#FFF3A0" opacity="0.45"/>\n'
    g += f'  <circle cx="204" cy="28" r="13" fill="#FFE45C" {st(5)}/>\n'
    g += '  <circle cx="200" cy="24" r="4" fill="#FFFFFF"/>\n'
    g += f'  <ellipse cx="124" cy="104" rx="78" ry="58" fill="url(#fener)" {st(7)}/>\n'
    for (x, y) in ((84, 120), (104, 134), (128, 140), (152, 134)):
        g += f'  <circle cx="{x}" cy="{y}" r="5" fill="#FFE45C" opacity="0.9"/>\n'
    g += shine(100, 74, 22, 8, -20, 0.6)
    g += _eyes(((160, 92),), 15, 17) + _cheeks(((150, 118),))
    g += _smile(170, 116, 192, 112, 9)
    return g


def album_creatures() -> None:
    d = besle.EYE_DEFS
    for name, col in ALBUM_COLORS.items():
        d += radial(name, [(0, col[0]), (0.6, col[1]), (1, col[2])], 0.4, 0.3, 0.8)
    for name, draw in (("denizanasi", _jellyfish), ("denizyildizi", _starfish), ("kirpi", _puffer), ("vatoz", _ray),
                       ("fener", _lanternfish)):
        write(f"canli_{name}.svg", 256, 192, draw(), d)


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
    more_creatures()
    balloon_tool()
    mission_chest()
    seahorse()
    mission_coral()
    card_captain()
    card_sub()
    album_creatures()
