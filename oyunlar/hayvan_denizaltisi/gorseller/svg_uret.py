# Hayvan Denizaltısı görselleri: sadece Python standart kütüphanesiyle SVG üretir.
# Çalıştırma: python svg_uret.py   (bu klasöre yazar; Godot'ta 2x + mipmap içe aktarılır)
# Hayvan çizimleri Hayvanları Besle'nin gorseller/svg_uret.py'sinden (içe aktarılır, o dosyaya dokunulmaz); kalp, yıldız,
# ışıltı Hayvan İtfaiyesi'nden kopya.
#
# - hayvanlar/<ad>_govde.svg, <ad>_kafa.svg: Besle'deki hayvanlar (256'lık tuval; yüzü hayvan_yuzu.gd kodla çizer).
# - baslik.svg: kafayı saran cam dalış fanusu (256'lık kafa tuvalinde; altında yaka halkası).
# - canli_kaplumbaga.svg: deniz kaplumbağası (yandan, sağa bakar, gülümser; 256x192).
# - gorev_ag.svg: görev balonundaki simge (ağa dolanmış kaplumbağa ve yuvarlak uçlu makas; 200x200).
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


if __name__ == "__main__":
    animals()
    dome()
    turtle()
    mission_net()
