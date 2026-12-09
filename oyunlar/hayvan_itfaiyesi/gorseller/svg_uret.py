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


if __name__ == "__main__":
    animals()
    helmet()
    jacket()
    gear_icon()
    incident_tree()
    incident_bin()
