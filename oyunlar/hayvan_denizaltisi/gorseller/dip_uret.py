# Hayvan Denizaltısı: deniz dibinin süsleri (gorseller/dip/*.svg).
#   python oyunlar/hayvan_denizaltisi/gorseller/dip_uret.py
# Bitkiler (yosunlar, eğrelti, çimen, deniz üzümü, anemon, tüy kurdu, sünger), mercanlar (her biçim birkaç renkte),
# kayalar, kumdaki küçük şeyler (kabuklar, deniz yıldızı, çakıl, kestane), büyük simgeler (sütun, kemer, batık gemi,
# çapa, kristal, kaya kemeri...), küçük balıklar, sürprizler ve limanın uzak manzarası (ada, fener, yelkenli, bulut).
# Dikilen şeylerin tabanı tuvalin alt ortasıdır (dip.gd oraya göre yerleştirir). Yeni svg'ler 2x + mipmap içe aktarılır.
import math
import random

import svg_uret as ana

OUT = ana.OUT
st, shine, radial, linear = ana.st, ana.shine, ana.radial, ana.linear


def write(name: str, w: float, h: float, body: str, defs: str = "") -> None:
    ana.write(f"dip/{name}.svg", w, h, body, defs)


# --- Çizim yardımcıları ---

def mix(a: str, b: str, t: float) -> str:
    ca = [int(a[k:k + 2], 16) for k in (1, 3, 5)]
    cb = [int(b[k:k + 2], 16) for k in (1, 3, 5)]
    return "#" + "".join(f"{round(x + (y - x) * t):02X}" for x, y in zip(ca, cb))


def light(c: str, t: float = 0.4) -> str:
    return mix(c, "#FFFFFF", t)


def dark(c: str, t: float = 0.3) -> str:
    return mix(c, OUT, t)


def smooth(pts: list, closed: bool = True) -> str:
    # Noktalardan geçen yumuşak eğri (Catmull-Rom → bezier)
    n = len(pts)
    d = f"M{pts[0][0]:.1f} {pts[0][1]:.1f}"
    for i in range(n if closed else n - 1):
        p = [pts[(i + k) % n] if closed else pts[min(n - 1, max(0, i + k))] for k in (-1, 0, 1, 2)]
        c1 = (p[1][0] + (p[2][0] - p[0][0]) / 6, p[1][1] + (p[2][1] - p[0][1]) / 6)
        c2 = (p[2][0] - (p[3][0] - p[1][0]) / 6, p[2][1] - (p[3][1] - p[1][1]) / 6)
        d += f" C{c1[0]:.1f} {c1[1]:.1f} {c2[0]:.1f} {c2[1]:.1f} {p[2][0]:.1f} {p[2][1]:.1f}"
    return d + (" Z" if closed else "")


def curve(x0: float, y0: float, x1: float, y1: float, wave: float, turns: float = 1.0, phase: float = 0.0, n: int = 10) -> list:
    # Tabandan uca kıvrılan orta çizgi
    out = []
    for k in range(n + 1):
        t = k / n
        out.append((x0 + (x1 - x0) * t + math.sin(t * math.pi * 2 * turns + phase) * wave * t, y0 + (y1 - y0) * t))
    return out


def ribbon(mid: list, width) -> str:
    # Orta çizginin iki yanına width(t) kadar açılan yaprak / şerit
    left, right = [], []
    n = len(mid)
    for i, (x, y) in enumerate(mid):
        a, b = mid[max(0, i - 1)], mid[min(n - 1, i + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        size = math.hypot(dx, dy) or 1.0
        w = width(i / (n - 1))
        left.append((x - dy / size * w, y + dx / size * w))
        right.append((x + dy / size * w, y - dx / size * w))
    return smooth(left + right[::-1])


def path(d: str, fill: str, extra: str = "") -> str:
    return f'  <path d="{d}" fill="{fill}" {extra}/>\n'


def line(d: str, color: str, width: float, opacity: float = 1.0) -> str:
    return (f'  <path d="{d}" fill="none" stroke="{color}" stroke-width="{width:g}" stroke-linecap="round" '
            f'stroke-linejoin="round" opacity="{opacity:g}"/>\n')


def dot(x: float, y: float, r: float, fill: str, extra: str = "") -> str:
    return f'  <circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="{fill}" {extra}/>\n'


def oval(x: float, y: float, rx: float, ry: float, fill: str, extra: str = "", angle: float = 0.0) -> str:
    turn = f' transform="rotate({angle:.1f} {x:.1f} {y:.1f})"' if angle else ""
    return f'  <ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{rx:.1f}" ry="{ry:.1f}" fill="{fill}"{turn} {extra}/>\n'


def tubes(paths: list, color: str, width: float, rim: float = 8.0, gloss: float = 0.45) -> str:
    # Kalın çizgilerle tek parça görünen dallar: dış hat, dolgu, sol üstten ışık
    g = "".join(line(d, OUT, w * width + rim) for d, w in paths)
    g += "".join(line(d, color, w * width) for d, w in paths)
    g += "".join(f'  <g transform="translate({-w * width * 0.2:.1f} {-w * width * 0.06:.1f})">\n'
                 + line(d, light(color, 0.55), w * width * 0.22, gloss) + "  </g>\n" for d, w in paths)
    return g


# --- Bitkiler ---

def weed_ribbon(name: str, color: str) -> None:
    # Uzun şerit yosunlar: dalgalı, ortası damarlı
    defs = linear("y", [(0, light(color, 0.35)), (0.5, color), (1, dark(color, 0.4))])
    defs += linear("ya", [(0, color), (1, dark(color, 0.55))])
    g = ""
    for (x, tx, top, w, wave, ph, back) in ((72, 48, 70, 13, 16, 0.4, 1), (126, 150, 96, 13, 15, 2.2, 1), (100, 106, 14, 15, 18, 1.2, 0),
                                            (84, 72, 130, 12, 12, 3.0, 0), (116, 132, 160, 12, 12, 0.2, 0)):
        mid = curve(x, 316, tx, top, wave, 1.1, ph, 12)
        g += path(ribbon(mid, lambda t, w=w: w * (0.55 + 0.6 * math.sin(math.pi * min(1.0, t * 0.9 + 0.12))) * (1.0 - t ** 5)), "url(#ya)" if back else "url(#y)", st(5))
        g += line(smooth(mid[1:-2], False), light(color, 0.6), 3, 0.2 if back else 0.5)
    write(name, 200, 320, g, defs)


def weed_kelp(name: str, color: str, bulb: str) -> None:
    # Yapraklı yosun: kıvrımlı sap, iki yanda sivri yapraklar, yaprak diplerinde sarı hava kesecikleri
    defs = linear("y", [(0, light(color, 0.4)), (1, dark(color, 0.08))], 1, 1)
    defs += radial("k", [(0, light(bulb, 0.6)), (1, bulb)])
    g, front = "", ""
    for (x, tx, top, n, size, ph) in ((72, 56, 100, 5, 0.85, 2.4), (124, 130, 30, 7, 1.05, 0.6)):
        mid = curve(x, 336, tx, top, 14, 0.9, ph, n * 2)
        g += line(smooth(mid, False), OUT, 14 * size) + line(smooth(mid, False), dark(color, 0.2), 7 * size)
        for i in range(2, len(mid) - 1):
            side = 1 if i % 2 else -1
            bx, by = mid[i]
            t = i / len(mid)
            long = (74 - 30 * t) * size
            a = -0.55 - 0.35 * t
            leaf = [(bx + side * math.cos(a) * long * f + side * 0, by + math.sin(a) * long * f + math.sin(f * 5) * 4) for f in (0, 0.25, 0.5, 0.75, 1.0)]
            g += path(ribbon(leaf, lambda f, s=size: 14 * s * math.sin(math.pi * min(1, f * 0.85 + 0.1)) ** 0.8 * (1 - f ** 6)), "url(#y)", st(4))
            g += line(smooth(leaf[:4], False), light(color, 0.6), 2.2, 0.5)
            if i % 3 == 0:
                front += dot(bx + side * 6, by, 7 * size, "url(#k)", st(3.5))
        tip = [(mid[-1][0], mid[-1][1] + 14), (mid[-1][0] - 3, mid[-1][1] - 4), (mid[-1][0] + 4, mid[-1][1] - 20)]
        g += path(ribbon(tip, lambda f: 10 * (1 - f) + 1), "url(#y)", st(4))
    write(name, 200, 340, g + front, defs)


def fern(name: str, color: str) -> None:
    # Tüylü eğrelti: yay gibi açılan dallar, iki yanında küçülen yapraklar
    defs = linear("y", [(0, light(color, 0.35)), (1, dark(color, 0.2))])
    g = ""
    for (tx, top, bend, back) in ((26, 92, -30, 1), (196, 100, 30, 1), (64, 34, -22, 0), (160, 42, 22, 0), (110, 12, 4, 0)):
        mid = [(110 + (tx - 110) * t + math.sin(t * math.pi) * bend * 0.5, 236 - (236 - top) * t ** 0.9) for t in [k / 13 for k in range(14)]]
        leaves = ""
        for i in range(2, 14):
            t = i / 13
            dx, dy = mid[i][0] - mid[i - 1][0], mid[i][1] - mid[i - 1][1]
            a = math.degrees(math.atan2(dy, dx))
            long = 21 * (1 - t) + 6
            for side in (-1, 1):
                r = math.radians(a + side * 52)
                leaves += (f'<ellipse cx="{mid[i][0] + math.cos(r) * long * 0.8:.1f}" cy="{mid[i][1] + math.sin(r) * long * 0.8:.1f}" rx="{long:.1f}" ry="{4.6 + 2 * (1 - t):.1f}" '
                           f'transform="rotate({a + side * 52:.1f} {mid[i][0] + math.cos(r) * long * 0.8:.1f} {mid[i][1] + math.sin(r) * long * 0.8:.1f})"/>')
        g += ana.besle.outlined(leaves, dark(color, 0.28) if back else color, 7)
        g += line(smooth(mid, False), OUT, 9) + line(smooth(mid, False), light(color, 0.45), 4, 0.6 if back else 1)
    write(name, 220, 240, g, defs)


def grass(name: str, color: str) -> None:
    # Kısa deniz çimeni öbeği
    defs = linear("y", [(0, light(color, 0.45)), (1, dark(color, 0.15))])
    g = ""
    blades = [(-60, 66), (58, 60), (-42, 40), (44, 36), (-22, 52), (24, 48), (-8, 14), (8, 26), (-32, 78), (34, 80)]
    for i, (dx, top) in enumerate(blades):
        x = 80 + dx * 0.4
        mid = [(x + dx * 0.62 * t * t + math.sin(t * 4 + i) * 2, 118 - (118 - top) * t) for t in [k / 6 for k in range(7)]]
        g += path(ribbon(mid, lambda t: 9 * (1 - t ** 1.8) + 0.6), "url(#y)" if i % 3 else dark(color, 0.1), st(3.5))
    write(name, 160, 120, g, defs)


def curly(name: str, color: str) -> None:
    # Ucu salyangoz gibi kıvrılan filizler
    items = []
    for (x, cx, cy, r, side) in ((70, 46, 96, 24, -1), (112, 142, 112, 22, 1), (92, 98, 40, 28, 1)):
        pts = [(x, 206), (x + (cx - x) * 0.2, 170)]
        steps = 22
        for k in range(steps + 1):
            a = -side * 0.1 + (math.pi if side > 0 else 0) + side * k / steps * math.pi * 2.7
            rr = r * (1 - 0.8 * k / steps)
            pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
        items.append((smooth(pts, False), 1.0))
    g = tubes(items, color, 13)
    write(name, 180, 210, g)


def grapes(name: str, color: str) -> None:
    # Deniz üzümü: saplara dizili parlak boncuklar
    defs = radial("b", [(0, light(color, 0.7)), (0.45, color), (1, dark(color, 0.3))], 0.35, 0.3)
    g = ""
    for (x, tx, top, n, ph) in ((66, 42, 84, 7, 0), (116, 140, 72, 8, 2), (90, 92, 18, 11, 1)):
        mid = curve(x, 206, tx, top, 8, 0.8, ph, n)
        g += line(smooth(mid, False), OUT, 10) + line(smooth(mid, False), dark(color, 0.25), 5)
        for i in range(1, n + 1):
            r = 12.5 - 4.5 * i / n
            sides = ((-1, 0), (1, 0)) if i < n else ((0, 0),)
            for (s, _) in sides:
                g += dot(mid[i][0] + s * r * 0.95, mid[i][1] + s * 2, r, "url(#b)", st(3.5))
                g += dot(mid[i][0] + s * r * 0.95 - r * 0.3, mid[i][1] + s * 2 - r * 0.35, r * 0.22, "#FFFFFF", 'opacity="0.85"')
    write(name, 180, 210, g, defs)


def anemone(name: str, color: str, tip: str) -> None:
    # Deniz şakayığı: tombul gövde, ucu yuvarlak kollar
    defs = linear("g", [(0, light(color, 0.15)), (1, dark(color, 0.35))])
    g = ""
    arms = []
    for (n, spread, long, y) in ((8, 1.25, 84, 92), (7, 0.95, 70, 98)):
        for i in range(n):
            a = -math.pi / 2 + (i / (n - 1) - 0.5) * 2 * spread
            x0 = 90 + math.cos(a) * 26
            x1, y1 = 90 + math.cos(a) * long, y + math.sin(a) * long * 0.92
            arms.append((x0, y, x1, y1, y == 92))
    for (x0, y, x1, y1, back) in arms:
        c = dark(color, 0.14) if back else color
        mid = f"M{x0:.1f} {y:.1f} Q{x0 + (x1 - x0) * 0.35:.1f} {y1 + (y - y1) * 0.35 - 8:.1f} {x1:.1f} {y1:.1f}"
        g += line(mid, OUT, 18) + line(mid, c, 11) + line(mid, light(c, 0.5), 3, 0.5)
        g += dot(x1, y1, 9, tip, st(4)) + dot(x1 - 2.5, y1 - 3, 2.6, "#FFFFFF", 'opacity="0.9"')
    g += path("M46 92 Q90 112 134 92 Q138 118 128 138 Q90 150 52 138 Q42 118 46 92 Z", "url(#g)", st(5))
    for x in (66, 90, 114):
        g += line(f"M{x} 108 Q{x + (x - 90) * 0.05:.1f} 122 {x - (x - 90) * 0.06:.1f} 136", light(color, 0.45), 4, 0.5)
    write(name, 180, 144, g, defs)


def feather_worm(name: str, crown: str, stripe: str) -> None:
    # Tüy kurdu: kum rengi borular, ucunda çizgili yelpaze taçlar
    g = ""
    for (x, tx, top, r, a) in ((64, 50, 96, 40, -14), (124, 140, 112, 36, 16), (92, 94, 52, 46, 0)):
        d = f"M{x} 206 Q{x + (tx - x) * 0.2:.0f} {(206 + top) / 2:.0f} {tx} {top}"
        g += line(d, OUT, 20) + line(d, "#D9B98C", 13) + line(d, "#F1DCB8", 4, 0.8)
        fan = [(tx, top)]
        n = 9
        for k in range(n * 2 + 1):
            b = math.pi + math.pi * k / (n * 2)
            rr = r * (1.0 if k % 2 else 0.88)
            fan.append((tx + math.cos(b) * rr, top + math.sin(b) * rr + 4))
        g += f'  <g transform="rotate({a} {tx} {top})">\n'
        g += path("M" + " L".join(f"{x_:.1f} {y_:.1f}" for x_, y_ in fan) + " Z", crown, st(5))
        for k in range(n):
            b = math.pi + math.pi * (k * 2 + 1) / (n * 2)
            g += line(f"M{tx} {top} L{tx + math.cos(b) * r * 0.86:.1f} {top + 4 + math.sin(b) * r * 0.86:.1f}", stripe, 4)
        g += dot(tx, top, 9, light(stripe, 0.2), st(4)) + "  </g>\n"
    write(name, 190, 210, g)


def sponge(name: str, color: str) -> None:
    # Vazo biçimli süngerler: ağızları açık, gözenekli
    defs = linear("s", [(0, light(color, 0.35)), (1, dark(color, 0.25))])
    g = ""
    rng = random.Random(9)
    for (x, top, w, h) in ((52, 78, 25, 92), (136, 92, 23, 78), (94, 28, 32, 142)):
        g += path(f"M{x - w} {top} Q{x - w * 1.25:.0f} {top + h * 0.5:.0f} {x - w * 0.6:.0f} {top + h} L{x + w * 0.6:.0f} {top + h} "
                  f"Q{x + w * 1.25:.0f} {top + h * 0.5:.0f} {x + w} {top} Z", "url(#s)", st(5))
        for k in range(int(h / 9)):
            px, py = x + rng.uniform(-0.75, 0.75) * w, top + rng.uniform(0.18, 0.92) * h
            g += oval(px, py, 4.2, 3.2, dark(color, 0.4), 'opacity="0.65"')
        g += line(f"M{x - w * 0.82:.0f} {top + 14} Q{x - w * 0.95:.0f} {top + h * 0.45:.0f} {x - w * 0.6:.0f} {top + h * 0.72:.0f}", "#FFFFFF", 4.5, 0.45)
        g += oval(x, top, w, w * 0.36, light(color, 0.45), st(5)) + oval(x, top + 1, w * 0.68, w * 0.2, dark(color, 0.55))
    write(name, 180, 172, g, defs)


# --- Mercanlar ---

def coral_branch(name: str, color: str) -> None:
    items, tips = [], []
    rng = random.Random(3)

    def grow(x, y, a, size, depth):
        x1, y1 = x + math.cos(a) * size, y + math.sin(a) * size
        items.append((f"M{x:.1f} {y:.1f} Q{(x + x1) / 2 + 4:.1f} {(y + y1) / 2:.1f} {x1:.1f} {y1:.1f}", 0.5 + depth * 0.18))
        if depth == 0:
            tips.append((x1, y1))
            return
        for s in (-1, 1):
            grow(x1, y1, a + s * rng.uniform(0.34, 0.56), size * rng.uniform(0.68, 0.84), depth - 1)
    grow(100, 170, -2.15, 48, 2)
    grow(100, 170, -1.57, 62, 2)
    grow(104, 170, -0.95, 46, 2)
    g = tubes(items, color, 17)
    for (x, y) in tips:
        g += dot(x, y, 5.5, light(color, 0.6))
    g = '  <g transform="translate(8 0)">\n' + oval(102, 168, 30, 9, dark(color, 0.3), st(5)) + g + "  </g>\n"
    write(name, 224, 176, g)


def coral_fan(name: str, color: str) -> None:
    # Yelpaze mercan: ağ gibi damarlı
    defs = radial("f", [(0, light(color, 0.45)), (0.7, color), (1, dark(color, 0.15))], 0.5, 0.75, 0.9)
    edge = [(104, 168)]
    for k in range(23):
        a = math.pi * 1.04 + math.pi * 0.92 * k / 22
        r = 92 + (9 if k % 2 else -4) + 7 * math.sin(k * 1.9)
        edge.append((104 + math.cos(a) * r, 122 + math.sin(a) * r * 1.08))
    shape = smooth(edge)
    g = path(shape, "url(#f)", st(6))
    g += f'  <clipPath id="c"><path d="{shape}"/></clipPath>\n  <g clip-path="url(#c)">\n'
    for k in range(9):
        a = math.pi * 1.1 + math.pi * 0.8 * k / 8
        x1, y1 = 104 + math.cos(a) * 88, 122 + math.sin(a) * 94
        g += line(f"M104 166 Q{104 + math.cos(a) * 30:.1f} {128 + math.sin(a) * 34:.1f} {x1:.1f} {y1:.1f}", dark(color, 0.32), 4.5, 0.75)
    for r in (34, 54, 73):
        g += line(f"M{104 - r} 118 A{r} {r * 1.05:.0f} 0 0 1 {104 + r} 118", dark(color, 0.32), 3, 0.5)
    g += "  </g>\n" + line("M34 92 Q46 48 86 32", "#FFFFFF", 6, 0.45)
    g += path("M92 178 Q96 160 104 150 Q112 160 116 178 Z", dark(color, 0.25), st(5))
    write(name, 208, 180, g, defs)


def coral_tube(name: str, color: str) -> None:
    defs = linear("t", [(0, light(color, 0.3)), (0.55, color), (1, dark(color, 0.35))], 1, 0.3)
    g = ""
    for (x, top, w, a) in ((46, 84, 16, -13), (146, 92, 15, 13), (70, 44, 18, -6), (122, 56, 17, 6), (96, 14, 20, 0), (96, 112, 14, 0)):
        g += f'  <g transform="rotate({a} {x} 170)">\n'
        g += path(f"M{x - w} {top} L{x - w * 0.82:.1f} 172 L{x + w * 0.82:.1f} 172 L{x + w} {top} Z", "url(#t)", st(5))
        g += line(f"M{x - w * 0.5:.1f} {top + 16} L{x - w * 0.45:.1f} {top + 50}", "#FFFFFF", 5, 0.45)
        for k in range(3):
            g += dot(x + w * (0.3 if k % 2 else 0.5), top + 26 + k * 17, 2.6, dark(color, 0.35), 'opacity="0.6"')
        g += oval(x, top, w, w * 0.45, light(color, 0.5), st(5)) + oval(x, top + 1, w * 0.62, w * 0.24, dark(color, 0.6)) + "  </g>\n"
    write(name, 192, 176, g, defs)


def coral_brain(name: str, color: str) -> None:
    defs = radial("b", [(0, light(color, 0.4)), (0.6, color), (1, dark(color, 0.3))], 0.38, 0.25, 0.8)
    shape = "M12 118 Q6 34 70 16 Q96 4 126 16 Q190 36 182 118 Q98 138 12 118 Z"
    g = path(shape, "url(#b)", st(6)) + f'  <clipPath id="c"><path d="{shape}"/></clipPath>\n  <g clip-path="url(#c)">\n'
    for k in range(5):
        y = 34 + k * 21
        half = 88 * math.sqrt(max(0.1, 1 - ((y - 122) / 118) ** 2))
        pts = []
        n = 13
        for i in range(n + 1):
            x = 97 - half + 2 * half * i / n
            pts.append((x, y + (8 if i % 2 else -6) + 10 * ((x - 97) / 90) ** 2))
        g += line(smooth(pts, False), dark(color, 0.34), 6, 0.75)
        g += line(smooth([(x, y_ + 5) for x, y_ in pts], False), light(color, 0.5), 2.5, 0.6)
    g += "  </g>\n" + shine(62, 36, 17, 8, -28, 0.6)
    write(name, 194, 130, g, defs)


def coral_table(name: str, color: str) -> None:
    # Masa mercanı: gövde üstünde kat kat tabaklar
    defs = linear("m", [(0, light(color, 0.35)), (1, dark(color, 0.15))])
    g = path("M90 160 Q100 110 92 60 L120 60 Q114 112 130 160 Z", dark(color, 0.3), st(5))
    for (x, y, w, h) in ((136, 106, 62, 15), (72, 82, 62, 16), (112, 40, 88, 19)):
        under = [(x - w, y)] + [(x - w + 2 * w * k / 10, y + h * (1.5 if k % 2 else 1.05) * math.sin(math.pi * min(1, (k + 0.6) / 11))) for k in range(1, 10)] + [(x + w, y)]
        g += path(smooth(under, False) + " Z", dark(color, 0.35), st(5))
        g += oval(x, y, w, h * 0.72, "url(#m)", st(5))
        for k in range(9):
            a = k * 2.4
            g += dot(x + math.cos(a) * w * 0.72 * math.sqrt((k + 1) / 9), y + math.sin(a) * h * 0.44 * math.sqrt((k + 1) / 9), 3.6, light(color, 0.6))
    write(name, 214, 164, g, defs)


# --- Kayalar ---

ROCK_TONES = {"mor": ("#B7AEDB", "#8F86B8", "#655C90"), "gri": ("#BCC8D8", "#8C9BB4", "#5F6C8C"), "kahve": ("#D9BE9C", "#AE8E6E", "#7A5F52")}


def rock(name: str, w: float, h: float, tone: str, seed: int, moss: str = "") -> None:
    rng = random.Random(seed)
    l, m, d = ROCK_TONES[tone]
    defs = linear("k", [(0, l), (0.45, m), (1, d)], 0.35, 1)
    cx, cy = w / 2, h / 2
    pts = []
    n = 13
    for k in range(n):
        a = math.pi * 2 * k / n - math.pi / 2
        r = rng.uniform(0.93, 1.0)
        pts.append((cx + math.cos(a) * (cx - 6) * r, cy + math.sin(a) * (cy - 6) * r))
    shape = smooth(pts)
    g = path(shape, "url(#k)", st(7)) + f'  <clipPath id="c"><path d="{shape}"/></clipPath>\n  <g clip-path="url(#c)">\n'
    # Yüzeyler: sağ alt gölge, sol üst ışıklı düzlükler, çatlaklar, benekler
    g += path(smooth([(w * 0.98, h * 0.3), (w * 0.72, h * 0.5), (w * 0.66, h * 0.78), (w * 0.4, h * 1.0), (w, h * 1.05)]), d, 'opacity="0.55"')
    g += path(smooth([(w * 0.2, h * 0.3), (w * 0.42, h * 0.14), (w * 0.56, h * 0.2), (w * 0.44, h * 0.38), (w * 0.26, h * 0.48)]), l, 'opacity="0.75"')
    g += path(smooth([(w * 0.62, h * 0.22), (w * 0.76, h * 0.26), (w * 0.72, h * 0.4), (w * 0.6, h * 0.36)]), l, 'opacity="0.45"')
    g += line(f"M{w * 0.5:.0f} {h * 0.44:.0f} L{w * 0.45:.0f} {h * 0.57:.0f} L{w * 0.52:.0f} {h * 0.66:.0f} L{w * 0.47:.0f} {h * 0.8:.0f}", d, 4, 0.85)
    g += line(f"M{w * 0.52:.0f} {h * 0.66:.0f} L{w * 0.6:.0f} {h * 0.7:.0f}", d, 3.5, 0.85)
    for k in range(int(w / 16)):
        g += dot(rng.uniform(0.12, 0.9) * w, rng.uniform(0.2, 0.9) * h, rng.uniform(1.6, 3.4), d, 'opacity="0.5"')
    if moss:
        edge = [(-10, -10), (w + 10, -10), (w + 6, h * 0.3)]
        for k in range(11):
            t = 1 - k / 10
            edge.append((w * t, h * (0.17 + (0.13 if k % 2 else 0.0) + 0.22 * (2 * t - 1) ** 2)))
        g += path(smooth(edge), moss, f'stroke="{dark(moss, 0.4)}" stroke-width="4"')
        for k in range(int(w / 20)):
            g += dot(rng.uniform(0.2, 0.8) * w, rng.uniform(0.05, 0.16) * h, 3, light(moss, 0.5), 'opacity="0.8"')
    g += "  </g>\n"
    # Kaya midyeleri
    for (x, y, r) in ((0.24, 0.7, 7), (0.31, 0.78, 5.5), (0.2, 0.8, 5)):
        g += dot(w * x, h * y, r, "#F3EBDD", st(3)) + dot(w * x, h * y, r * 0.4, dark("#F3EBDD", 0.6))
    write(name, w, h, g, defs)


def rock_arch() -> None:
    # Doğal kaya kemeri (arkada durur), üstünde yosun
    l, m, d = ROCK_TONES["mor"]
    defs = linear("k", [(0, l), (0.5, m), (1, d)], 0.3, 1)
    shape = ("M14 330 Q2 230 34 150 Q60 60 150 34 Q250 4 330 60 Q404 112 404 216 Q410 280 400 330 L300 330 Q312 250 286 196 "
             "Q258 138 200 142 Q140 146 124 214 Q112 270 124 330 Z")
    g = path(shape, "url(#k)", st(8)) + f'  <clipPath id="c"><path d="{shape}"/></clipPath>\n  <g clip-path="url(#c)">\n'
    g += path("M300 330 Q312 250 286 196 Q258 138 200 142 Q330 110 350 210 Q360 270 340 330 Z", d, 'opacity="0.5"')
    g += path("M60 170 Q80 90 150 64 Q170 80 130 110 Q92 140 84 200 Q62 210 60 170 Z", l, 'opacity="0.7"')
    g += path("M210 40 Q262 36 300 70 Q280 92 240 74 Q214 62 210 40 Z", l, 'opacity="0.5"')
    for p in ("M40 240 L70 254 L62 290", "M344 120 L330 150 L352 176", "M170 60 L182 88 L170 108"):
        g += line(p, d, 5, 0.8)
    g += path("M-10 -10 L420 -10 L420 120 Q390 150 372 108 Q350 130 334 84 Q300 104 286 56 Q250 80 226 44 Q196 70 176 48 Q150 84 128 66 Q110 110 86 96 Q70 140 48 132 Q30 170 10 150 Z",
              "#6FBF73", f'stroke="{dark("#6FBF73", 0.4)}" stroke-width="5"')
    g += "  </g>\n"
    write("kaya_kemer", 416, 334, g, defs)


def sunken_tree() -> None:
    # Batmış yaşlı ağaç: oyuk gövde, kumun içine dalan kökler, kırık dallar, yosun perdesi
    l, m, d = "#C79A72", "#946A4E", "#5E4340"
    defs = linear("k", [(0, l), (0.5, m), (1, d)], 1, 0.3)
    g = tubes([("M150 130 Q90 110 56 60", 1.0), ("M92 92 Q70 90 40 98", 0.6), ("M236 120 Q292 92 318 42", 1.0), ("M286 88 Q316 88 344 100", 0.6)], m, 30)
    shape = ("M8 336 Q70 316 104 262 Q132 196 124 108 L118 36 L146 58 L168 14 L192 50 L222 22 L236 62 L262 48 "
             "Q250 130 264 200 Q280 280 372 336 L284 336 Q262 312 240 306 Q232 324 236 336 L146 336 Q148 318 136 306 Q104 320 88 336 Z")
    g += path(shape, "url(#k)", st(8)) + f'  <clipPath id="c"><path d="{shape}"/></clipPath>\n  <g clip-path="url(#c)">\n'
    for p in ("M140 60 Q152 160 128 250 Q110 296 60 330", "M212 50 Q206 120 220 130", "M240 80 Q232 170 250 230 Q268 290 320 326", "M176 250 Q178 290 168 336", "M160 70 Q168 110 162 136"):
        g += line(p, d, 6, 0.75) + line(p, l, 2.5, 0.6)
    g += "  </g>\n" + oval(190, 188, 33, 46, dark(d, 0.2), st(7)) + line("M164 160 Q176 136 198 138", l, 7, 0.9)
    for (x, y, n) in ((56, 62, 4), (112, 112, 5), (262, 116, 5), (316, 46, 4), (150, 56, 4)):
        pts = [(x - 24, y - 8), (x, y - 14), (x + 26, y - 8)]
        for k in range(n * 2 + 1):
            t = k / (n * 2)
            pts.append((x + 26 - 50 * t, y + (30 + 9 * math.sin(k * 2.1 + x) if k % 2 else 8)))
        g += _moss(pts, "#7CC46A")
    write("agac", 384, 340, g, defs)


# --- Kalıntılar ve batık ---

STONE = ("#F4E9D6", "#D8C7AE", "#A08E84")


def _moss(pts: list, c: str = "#6FBF73") -> str:
    return path(smooth(pts), c, f'stroke="{dark(c, 0.4)}" stroke-width="4"')


def _column(x: float, top: float, bottom: float, w: float, broken: bool) -> str:
    g = ""
    if broken:
        shape = f"M{x - w} {bottom} L{x - w} {top + 26} L{x - w * 0.4:.0f} {top + 4} L{x - w * 0.05:.0f} {top + 24} L{x + w * 0.5:.0f} {top - 6} L{x + w} {top + 16} L{x + w} {bottom} Z"
    else:
        shape = f"M{x - w} {bottom} L{x - w} {top} L{x + w} {top} L{x + w} {bottom} Z"
    g += path(shape, "url(#tas)", st(6))
    for k in (-0.5, 0.0, 0.5):
        g += line(f"M{x + w * k:.0f} {top + 36} L{x + w * k:.0f} {bottom - 12}", STONE[2], 5, 0.7)
        g += line(f"M{x + w * k + 5:.0f} {top + 36} L{x + w * k + 5:.0f} {bottom - 12}", "#FFFFFF", 2.5, 0.5)
    g += f'  <rect x="{x - w * 1.3:.0f}" y="{bottom - 18}" width="{w * 2.6:.0f}" height="20" rx="5" fill="url(#tas)" {st(6)}/>\n'
    if not broken:
        g += f'  <rect x="{x - w * 1.3:.0f}" y="{top - 4}" width="{w * 2.6:.0f}" height="20" rx="5" fill="url(#tas)" {st(6)}/>\n'
    return g


def ruins() -> None:
    defs = linear("tas", [(0, STONE[0]), (0.5, STONE[1]), (1, STONE[2])], 1, 0.35)
    # Kırık sütun
    g = _column(80, 40, 318, 40, True)
    g += _moss([(38, 92), (54, 62), (74, 72), (70, 100), (56, 128), (44, 120)]) + _moss([(100, 318), (134, 318), (130, 288), (114, 296)])
    write("sutun", 160, 324, g, defs)
    # Yatık sütun parçası
    g = f'  <g transform="rotate(-5 170 80)">\n  <rect x="26" y="34" width="270" height="78" rx="6" fill="url(#tas)" {st(6)}/>\n'
    for y in (52, 72, 92):
        g += line(f"M44 {y} L280 {y}", STONE[2], 5, 0.7) + line(f"M44 {y + 5} L280 {y + 5}", "#FFFFFF", 2.5, 0.5)
    g += oval(296, 73, 17, 41, STONE[0], st(6)) + oval(296, 73, 8, 22, STONE[1], f'stroke="{STONE[2]}" stroke-width="3"') + "  </g>\n"
    g += _moss([(60, 44), (104, 34), (140, 40), (126, 62), (104, 56), (90, 78), (72, 60)])
    write("sutun_yatik", 340, 136, g, defs)
    # Kemerli kapı: iki sütun, üstünde kırık alınlık
    g = _column(64, 110, 336, 32, False) + _column(316, 110, 336, 32, False)
    g += path("M14 108 L14 66 L188 12 L262 34 L250 52 L286 46 L366 68 L366 108 Z", "url(#tas)", st(7))
    g += path("M70 84 L188 42 L238 56 L232 68 L300 84 Z", STONE[2], 'opacity="0.55"')
    g += dot(188, 70, 13, STONE[0], st(4)) + dot(188, 70, 5, "#FFD23F")
    g += _moss([(8, 66), (50, 48), (92, 38), (100, 54), (76, 60), (70, 84), (50, 66), (36, 92), (16, 88)])
    g += _moss([(330, 62), (372, 70), (370, 112), (352, 130), (346, 100), (332, 92)])
    write("kapi", 380, 342, g, defs)
    # Amfora
    d2 = linear("a", [(0, "#F0A878"), (0.5, "#D67F52"), (1, "#A0553F")], 1, 0.4)
    g = line("M40 42 Q4 50 30 84", OUT, 17) + line("M40 42 Q4 50 30 84", "#C87048", 9)
    g += line("M88 42 Q124 50 98 84", OUT, 17) + line("M88 42 Q124 50 98 84", "#A0553F", 9)
    g += path("M46 22 L82 22 Q78 52 92 66 Q122 104 84 158 L44 158 Q6 104 36 66 Q50 52 46 22 Z", "url(#a)", st(6))
    g += f'  <rect x="38" y="12" width="52" height="15" rx="7" fill="#F0A878" {st(5)}/>\n'
    g += line("M27 92 Q64 106 101 92", "#FFE3B8", 5) + line("M32 122 Q64 136 96 122", "#FFE3B8", 5)
    g += line("M32 106 L42 114 L52 109 L62 117 L72 110 L82 116 L94 106", "#FFE3B8", 4)
    g += line("M44 74 Q32 92 34 112", "#FFFFFF", 5, 0.5)
    write("amfora", 128, 164, g, d2)


def shipwreck() -> None:
    # Batık geminin burnu: kuma saplanmış eğik gövde, delik, lomboz, kırık direk ve yırtık yelken
    w, l, d = "#A8714A", "#C98F62", "#6E4636"
    defs = linear("g", [(0, l), (0.5, w), (1, d)]) + linear("y", [(0, "#FFF6E0"), (1, "#E3CFAE")])
    g = line("M214 236 L262 34", OUT, 26) + line("M214 236 L262 34", "#9A6A44", 16) + line("M211 226 L256 40", "#C98F62", 4, 0.8)
    g += line("M222 92 L338 110", OUT, 18) + line("M222 92 L338 110", "#9A6A44", 10)
    g += path("M246 98 Q290 108 330 112 Q342 152 322 190 L304 168 L292 198 L270 172 L252 188 Q236 140 246 98 Z", "url(#y)", st(5))
    g += f'  <rect x="272" y="126" width="34" height="30" rx="4" fill="#FF9F40" transform="rotate(8 288 140)" {st(4)}/>\n'
    hull = "M22 136 Q60 176 120 190 L458 214 Q492 262 476 352 L112 352 Q44 262 22 136 Z"
    g += path(hull, "url(#g)", st(8)) + f'  <clipPath id="c"><path d="{hull}"/></clipPath>\n  <g clip-path="url(#c)">\n'
    for k in range(4):
        g += line(f"M{30 + k * 16} {180 + k * 40} Q{120 + k * 8} {222 + k * 34} 500 {246 + k * 34}", d, 5, 0.8)
        g += line(f"M{30 + k * 16} {186 + k * 40} Q{120 + k * 8} {228 + k * 34} 500 {252 + k * 34}", "#E0AC7E", 2.5, 0.5)
    for (x, y) in ((190, 214), (300, 258), (420, 240), (160, 272), (440, 300)):
        g += dot(x, y, 4, d)
    g += "  </g>\n"
    g += path("M18 128 Q58 168 122 178 L462 204 L460 226 L120 202 Q50 190 14 146 Z", "#E0913F", st(6))
    # Kırık delik ve lombozlar
    g += path("M236 270 L258 252 L282 262 L304 246 L330 268 L322 296 L336 318 L306 330 L284 322 L262 336 L246 314 L228 300 Z", "#3A2740", st(6))
    g += line("M262 256 L270 284", w, 9) + line("M318 326 L306 304", w, 9)
    for (x, y) in ((170, 238), (394, 258)):
        g += dot(x, y, 20, "#E8C05A", st(5)) + dot(x, y, 12, "#5C7FA8", st(4)) + line(f"M{x - 6} {y - 4} Q{x - 3} {y - 8} {x + 2} {y - 8}", "#FFFFFF", 3, 0.8)
    g += _moss([(96, 176), (150, 180), (200, 184), (196, 204), (176, 200), (166, 224), (148, 206), (126, 214), (108, 196)])
    g += _moss([(400, 330), (440, 310), (480, 320), (480, 356), (396, 356)])
    write("gemi", 500, 356, g, defs)
    # Çapa
    g = ""
    parts = [("M92 54 L92 196", 1.0), ("M50 84 L134 84", 0.9), ("M26 142 Q34 202 92 204 Q150 202 158 142", 1.0)]
    g += tubes(parts, "#8FA0B8", 19)
    for s in (-1, 1):
        x = 92 + s * 66
        g += path(f"M{x} 122 L{x + 18} 152 L{x - 18} 152 Z", "#8FA0B8", st(5))
    g += f'  <circle cx="92" cy="34" r="19" fill="none" stroke="{OUT}" stroke-width="18"/>\n  <circle cx="92" cy="34" r="19" fill="none" stroke="#B4C2D6" stroke-width="9"/>\n'
    g += _moss([(74, 104), (96, 98), (110, 110), (104, 132), (92, 126), (84, 142), (74, 124)])
    write("capa", 184, 222, g)
    # Varil
    defs = linear("v", [(0, l), (0.5, w), (1, d)])
    g = path("M28 20 Q80 4 132 20 Q156 66 132 114 Q80 130 28 114 Q4 66 28 20 Z", "url(#v)", st(6))
    for x in (46, 80, 114):
        g += line(f"M{x} {14 if x == 80 else 18} Q{x + (x - 80) * 0.28:.0f} 66 {x} {120 if x == 80 else 116}", d, 4, 0.7)
    for y in (36, 98):
        g += line(f"M20 {y} Q80 {y + (-12 if y < 60 else 12)} 140 {y}", OUT, 15) + line(f"M20 {y} Q80 {y + (-12 if y < 60 else 12)} 140 {y}", "#9FB0C6", 8)
    g += line("M28 50 Q24 66 28 84", "#FFFFFF", 5, 0.5)
    write("varil", 160, 126, g, defs)


# --- Parlak derinlik ---

def crystal(name: str, color: str) -> None:
    g = dot(110, 150, 104, "url(#h)")
    defs = radial("h", [(0, light(color, 0.3)), (1, color)], 0.5, 0.5, 0.5).replace(f'stop-color="{color}"', f'stop-color="{color}" stop-opacity="0"').replace(
        f'stop-color="{light(color, 0.3)}"', f'stop-color="{light(color, 0.3)}" stop-opacity="0.55"')
    for (x, top, w, a) in ((62, 96, 20, -24), (160, 104, 19, 24), (84, 52, 24, -9), (138, 66, 22, 10), (110, 22, 27, 0), (40, 168, 13, -34), (182, 170, 13, 36)):
        g += f'  <g transform="rotate({a} {x} 226)">\n'
        t = top + w * 1.15
        g += path(f"M{x - w} 232 L{x - w} {t:.0f} L{x} {top} L{x + w} {t:.0f} L{x + w} 232 Z", color, st(5))
        g += path(f"M{x - w + 3} 230 L{x - w + 3} {t:.0f} L{x} {top + 5} L{x - w * 0.15:.1f} {t + 8:.0f} L{x - w * 0.15:.1f} 230 Z", light(color, 0.6))
        g += path(f"M{x + w * 0.45:.1f} 230 L{x + w * 0.45:.1f} {t + 4:.0f} L{x + w - 3} {t:.0f} L{x + w - 3} 230 Z", dark(color, 0.25))
        g += line(f"M{x - w * 0.6:.1f} {t + 14:.0f} L{x - w * 0.6:.1f} {t + 40:.0f}", "#FFFFFF", 4, 0.9) + "  </g>\n"
    write(name, 220, 236, g, defs)


def glow_mushroom(name: str, cap: str) -> None:
    g = ""
    defs = (radial("m", [(0, light(cap, 0.75)), (0.55, cap), (1, dark(cap, 0.25))], 0.4, 0.2, 0.85)
            + f'    <radialGradient id="h" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="{light(cap, 0.4)}" stop-opacity="0.6"/><stop offset="1" stop-color="{cap}" stop-opacity="0"/></radialGradient>\n')
    for (x, tx, top, w) in ((58, 44, 98, 32), (132, 146, 110, 28), (94, 96, 58, 42)):
        g += dot(tx, top + 4, w * 1.6, "url(#h)")
        d = f"M{x} 176 Q{x} {(top + 176) / 2:.0f} {tx} {top}"
        g += line(d, OUT, 21) + line(d, "#EDE6FF", 13) + line(d, "#FFFFFF", 4, 0.8)
        g += path(f"M{tx - w} {top + 6} Q{tx - w * 0.9:.0f} {top - w * 0.95:.0f} {tx} {top - w * 0.95:.0f} Q{tx + w * 0.9:.0f} {top - w * 0.95:.0f} {tx + w} {top + 6} Q{tx} {top + w * 0.42:.0f} {tx - w} {top + 6} Z", "url(#m)", st(5))
        for (px, py, r) in ((-0.45, -0.28, 0.13), (0.05, -0.58, 0.14), (0.5, -0.24, 0.11), (0.08, -0.1, 0.08)):
            g += dot(tx + px * w, top + py * w, r * w, "#FFFFFF", 'opacity="0.9"')
    write(name, 190, 180, g, defs)


# --- Kumdaki küçük şeyler ---

def floor_things() -> None:
    # Deniz yıldızları
    for name, c in (("yildiz_turuncu", "#FF9F40"), ("yildiz_pembe", "#FF8FB4")):
        pts = []
        for k in range(10):
            a = -math.pi / 2 + k * math.pi / 5
            r = 46 if k % 2 == 0 else 23
            pts.append((54 + math.cos(a) * r, 52 + math.sin(a) * r * 0.82))
        shape = smooth(pts)
        g = path(shape, "url(#y)", st(6))
        for k in range(5):
            a = -math.pi / 2 + k * math.pi * 2 / 5
            for f in (12, 22, 32):
                g += dot(54 + math.cos(a) * f, 52 + math.sin(a) * f * 0.82, 4.2 - f * 0.06, light(c, 0.65))
        g += dot(54, 52, 4.5, light(c, 0.65))
        write(name, 108, 100, g, radial("y", [(0, light(c, 0.35)), (0.7, c), (1, dark(c, 0.2))], 0.45, 0.4, 0.6))
    # Tarak kabuğu
    g = path("M44 74 L32 66 Q2 40 18 20 Q30 4 50 6 Q70 4 82 20 Q98 40 68 66 L56 74 Z", "url(#t)", st(5))
    for x in (20, 34, 50, 66, 80):
        g += line(f"M50 68 Q{(50 + x) / 2 + (x - 50) * 0.25:.0f} 40 {x} {14 + abs(x - 50) * 0.25:.0f}", "#E0789A", 3.5, 0.8)
    g += path("M36 66 Q50 58 64 66 L60 78 L40 78 Z", "#FFC6D9", st(4))
    write("kabuk_tarak", 100, 84, g, linear("t", [(0, "#FFDCE8"), (1, "#FF9FBE")]))
    # Salyangoz kabuğu
    g = path("M8 62 Q4 26 38 12 Q76 2 88 36 Q94 60 78 68 Q100 66 108 72 Q92 82 60 80 Q20 82 8 62 Z", "url(#s)", st(5))
    g += line("M78 66 Q88 34 56 24 Q26 20 24 46 Q26 66 48 64 Q64 60 58 46 Q52 38 44 46", "#B4703F", 5)
    g += line("M22 34 Q28 22 42 18", "#FFFFFF", 5, 0.7)
    write("kabuk_salyangoz", 114, 86, g, linear("s", [(0, "#FFE9C4"), (1, "#EDB070")]))
    # Kule kabuğu
    g = ""
    for k, (x, w) in enumerate(((90, 24), (68, 20), (49, 16), (33, 12), (20, 8))):
        g += oval(x, 34 + k * 1.5, w * 0.62, w, ["#C9B6FF", "#E2D7FF"][k % 2], st(4.5), -14)
    g += oval(98, 36, 10, 17, "#7A66B8", st(4), -14)
    write("kabuk_kule", 120, 66, g)
    # Çakıllar
    g = ""
    for (x, y, rx, ry, c) in ((30, 34, 22, 14, "#A99FCB"), (74, 30, 26, 17, "#C6BBA6"), (114, 38, 19, 12, "#8FA3BE"), (52, 46, 15, 9, "#E2D3B4")):
        g += oval(x, y, rx, ry, c, st(5)) + oval(x - rx * 0.3, y - ry * 0.35, rx * 0.35, ry * 0.25, "#FFFFFF", 'opacity="0.55"')
    write("cakil", 140, 60, g)
    # Deniz kestanesi
    g = ""
    for k in range(17):
        a = math.pi + math.pi * k / 16
        g += line(f"M60 62 L{60 + math.cos(a) * 54:.1f} {62 + math.sin(a) * 52:.1f}", OUT, 8) + line(f"M60 62 L{60 + math.cos(a) * 52:.1f} {62 + math.sin(a) * 50:.1f}", "#A06BD8", 3.5)
    g += path("M26 70 Q24 32 60 30 Q96 32 94 70 Q60 80 26 70 Z", "url(#k)", st(5))
    for (x, y) in ((46, 46), (62, 42), (76, 50), (54, 60), (70, 62)):
        g += dot(x, y, 3.2, "#E6CCFF")
    write("kestane", 120, 80, g, radial("k", [(0, "#C79BF2"), (1, "#6A3FA8")]))


# --- Balıklar (sağa bakar), sürprizler, uzak manzara ---

def small_fish(name: str, color: str, stripe: str, tall: float, pattern: str) -> None:
    defs = linear("b", [(0, light(color, 0.35)), (0.6, color), (1, dark(color, 0.15))])
    cy = 40
    g = path(f"M28 {cy} Q10 {cy - 22} 4 {cy - 18} Q12 {cy} 4 {cy + 18} Q10 {cy + 22} 28 {cy} Z", stripe, st(4.5))
    g += path(f"M44 {cy - tall + 4} Q56 {cy - tall - 14} 76 {cy - tall + 6} Z", stripe, st(4.5))
    shape = f"M22 {cy} Q44 {cy - tall - 3} 68 {cy - tall + 3} Q96 {cy - tall + 12} 98 {cy + 1} Q94 {cy + tall - 8} 66 {cy + tall - 2} Q42 {cy + tall + 1} 22 {cy} Z"
    g += path(shape, "url(#b)", st(5)) + f'  <clipPath id="c"><path d="{shape}"/></clipPath>\n  <g clip-path="url(#c)">\n'
    if pattern == "serit":
        g += line(f"M52 {cy - 40} Q60 {cy} 52 {cy + 40}", stripe, 8)
    elif pattern == "benek":
        for (x, y) in ((42, -6), (54, 6), (58, -10), (40, 8)):
            g += dot(x, cy + y, 4, light(stripe, 0.2))
    else:
        g += line(f"M22 {cy + 2} Q60 {cy + 8} 98 {cy + 2}", stripe, 7)
    g += "  </g>\n" + shine(62, cy - tall + 13, 13, 4, -4, 0.6)
    g += path(f"M60 {cy + 4} Q48 {cy + 10} 50 {cy + 18} Q62 {cy + 16} 68 {cy + 8} Z", stripe, st(3.5))
    g += dot(82, cy - 5, 6.5, "#FFFFFF", st(3)) + dot(83.5, cy - 5, 3.4, OUT) + line(f"M90 {cy + 7} Q93 {cy + 9} 95 {cy + 5}", OUT, 3)
    write(name, 104, 80, g, defs)


def surprises() -> None:
    gold = radial("altin", [(0, "#FFF3A8"), (0.6, "#FFD23F"), (1, "#E8A020")], 0.4, 0.3)
    # İnci taşıyan açık tarak
    fan, n = [], 14
    for k in range(n * 2 + 1):
        a = math.pi * 1.0 + math.pi * k / (n * 2)
        r = 82 if k % 2 else 76
        fan.append((100 + math.cos(a) * r, 104 + math.sin(a) * r))
    g = path(smooth([(100, 120)] + fan), "url(#p)", st(6))
    for k in range(1, 8):
        a = math.pi + math.pi * k / 8
        g += line(f"M100 112 L{100 + math.cos(a) * 70:.1f} {104 + math.sin(a) * 70:.1f}", "#E0789A", 4, 0.8)
    g += path("M16 112 Q100 92 184 112 Q170 152 100 154 Q30 152 16 112 Z", "#FFB3C8", st(6)) + oval(100, 115, 72, 13, "#FFE6EE", st(4))
    g += dot(100, 96, 25, "url(#i)", st(5)) + dot(91, 87, 7, "#FFFFFF")
    write("surpriz_inci", 200, 160, g, linear("p", [(0, "#FFDCE8"), (1, "#FF9FBE")]) + radial("i", [(0, "#FFFFFF"), (0.6, "#F4ECFF"), (1, "#CFC0EC")]))
    # İçinden altınlar dökülen devrik amfora
    g = '  <g transform="rotate(62 92 92)">\n'
    g += line("M60 44 Q26 52 50 84", OUT, 17) + line("M60 44 Q26 52 50 84", "#C87048", 9) + line("M108 44 Q142 52 118 84", OUT, 17) + line("M108 44 Q142 52 118 84", "#A0553F", 9)
    g += path("M66 24 L102 24 Q98 54 110 68 Q136 104 102 154 L66 154 Q32 104 58 68 Q70 54 66 24 Z", "url(#a)", st(6))
    g += line("M48 96 Q84 110 120 96", "#FFE3B8", 5) + line("M54 124 Q84 136 114 124", "#FFE3B8", 5) + oval(84, 22, 25, 9, "#F0A878", st(5)) + oval(84, 22, 15, 5, "#5A2F33") + "  </g>\n"
    for (x, y) in ((150, 138), (170, 144), (188, 138), (160, 126), (180, 126), (170, 114)):
        g += oval(x, y, 15, 12, "url(#altin)", st(4)) + line(f"M{x - 5} {y - 4} Q{x} {y - 7} {x + 5} {y - 4}", "#FFFFFF", 3, 0.9)
    write("surpriz_amfora", 210, 160, g, linear("a", [(0, "#F0A878"), (0.5, "#D67F52"), (1, "#A0553F")], 1, 0.4) + gold)
    # Şişede mektup
    g = '  <g transform="rotate(-24 104 84)">\n'
    g += f'  <rect x="158" y="70" width="26" height="26" rx="6" fill="#C98F62" {st(5)}/>\n'
    shape = "M30 50 Q18 52 18 66 L18 100 Q18 114 30 116 L108 116 Q128 112 140 98 L164 98 L164 68 L140 68 Q128 54 108 50 Z"
    g += path(shape, "#BFF0E6", 'opacity="0.75"')
    g += f'  <rect x="36" y="66" width="74" height="34" rx="6" fill="#FFF3D0" {st(4)}/>\n' + line("M44 77 L92 77 M44 89 L80 89", "#C9A87A", 4)
    g += f'  <rect x="84" y="62" width="11" height="42" rx="3" fill="#FF6B6B" {st(3.5)}/>\n'
    g += path(shape, "none", st(6)) + line("M32 60 L100 60", "#FFFFFF", 6, 0.85) + "  </g>\n"
    write("surpriz_sise", 206, 160, g)
    # Taç takmış altın deniz yıldızı
    pts = []
    for k in range(10):
        a = -math.pi / 2 + k * math.pi / 5
        r = 64 if k % 2 == 0 else 35
        pts.append((90 + math.cos(a) * r, 92 + math.sin(a) * r))
    g = path(smooth(pts), "url(#altin)", st(6))
    g += oval(76, 88, 6, 8, "url(#goz)") + oval(104, 88, 6, 8, "url(#goz)") + dot(78, 85, 2.5, "#FFFFFF") + dot(106, 85, 2.5, "#FFFFFF")
    g += oval(64, 100, 8, 5, "url(#yanak)") + oval(116, 100, 8, 5, "url(#yanak)") + path("M80 100 Q90 103 100 100 Q98 114 90 114 Q82 114 80 100 Z", "#8A2A4A", st(4))
    g += path("M66 42 L62 12 L78 26 L90 6 L102 26 L118 12 L114 42 Q90 50 66 42 Z", "#FF8FB4", st(5)) + dot(90, 31, 5, "#8FE3FF", st(3))
    write("surpriz_yildiz", 180, 160, g, gold + ana.besle.EYE_DEFS)


def horizon() -> None:
    # Ağaçlı ada ve feneri (ufukta; dış hat ince)
    isl = linear("a", [(0, "#A8E0A0"), (1, "#6FBF8A")])
    g = f'  <rect x="112" y="46" width="30" height="104" fill="#FFFFFF" {st(4)}/>\n'
    for y in (62, 94, 126):
        g += f'  <rect x="114" y="{y}" width="26" height="15" fill="#FF7A6B"/>\n'
    g += f'  <rect x="105" y="38" width="44" height="10" rx="3" fill="#6D6496" {st(4)}/>\n  <rect x="115" y="18" width="24" height="20" fill="#FFF3A0" {st(4)}/>\n'
    g += path("M108 20 L127 2 L146 20 Z", "#FF7A6B", st(4))
    g += path("M4 168 Q40 118 100 124 Q150 104 196 130 Q250 128 276 168 Z", "url(#a)", st(4))
    for (x, y, r) in ((58, 124, 19), (82, 112, 22), (196, 122, 18), (218, 128, 21)):
        g += f'  <rect x="{x - 3}" y="{y}" width="6" height="26" fill="#9A6A3A"/>\n' + dot(x, y, r, "#5CBF7A", st(4)) + dot(x - r * 0.3, y - r * 0.35, r * 0.35, "#A8E8A8", 'opacity="0.8"')
    g += path("M0 168 Q140 150 280 168 L280 172 L0 172 Z", "#F6E2AE")
    write("ada_fener", 280, 172, g, isl)
    g = path("M4 88 Q36 34 92 44 Q150 10 190 54 Q226 60 236 88 Z", "url(#a)", st(4)) + path("M40 70 Q70 48 96 56 Q84 70 60 74 Z", "#D4F5C4", 'opacity="0.7"')
    for (x, lean) in ((104, -10), (134, 12)):
        g += line(f"M{x} 46 Q{x + lean * 0.3:.0f} 26 {x + lean} 12", OUT, 9) + line(f"M{x} 46 Q{x + lean * 0.3:.0f} 26 {x + lean} 12", "#B0794A", 5)
        for a in (-160, -120, -60, -20, 20, 160):
            r = math.radians(a)
            g += line(f"M{x + lean} 13 Q{x + lean + math.cos(r) * 14:.0f} {13 + math.sin(r) * 14:.0f} {x + lean + math.cos(r) * 22:.0f} {18 + math.sin(r) * 10:.0f}", "#3FA868", 5)
    write("ada", 240, 92, g, isl)
    # Yelkenli
    g = line("M62 92 L62 8", OUT, 6) + path("M56 14 L56 80 L12 80 Q32 44 56 14 Z", "#FFFFFF", st(4)) + path("M68 24 Q98 48 104 80 L68 80 Z", "#FFB84D", st(4))
    g += path("M6 90 L116 90 Q106 114 88 114 L30 114 Q12 110 6 90 Z", "#FF7A6B", st(4)) + line("M14 99 L106 99", "#FFFFFF", 4)
    write("yelkenli", 124, 118, g)
    # Bulutlar
    for name, w, blobs in (("bulut_1", 240, ((58, 88, 36), (104, 64, 46), (156, 72, 40), (194, 92, 30))), ("bulut_2", 180, ((46, 76, 30), (86, 60, 38), (132, 78, 30)))):
        base = max(y + r for _, y, r in blobs) - 14
        shapes = "".join(f'<circle cx="{x}" cy="{y}" r="{r}"/>' for x, y, r in blobs) + f'<rect x="{blobs[0][0]}" y="{base - 30}" width="{blobs[-1][0] - blobs[0][0]}" height="30"/>'
        g = f'  <clipPath id="c"><rect x="0" y="0" width="{w}" height="{base}"/></clipPath>\n  <g clip-path="url(#c)">\n  <g fill="#D6ECFB">{shapes}</g>\n'
        g += f'  <g fill="#FFFFFF" transform="translate(-4 -9)">{shapes}</g>\n  </g>\n'
        write(name, w, base + 4, g)
    # Martı
    g = path("M4 22 Q24 2 46 22 Q68 2 90 20 Q68 16 50 32 Q46 36 42 32 Q26 16 4 22 Z", "#FFFFFF", st(4)) + dot(46, 27, 7, "#FFFFFF", st(3.5)) + path("M42 32 L46 41 L50 32 Z", "#FF9F40", st(2.5))
    write("marti", 94, 46, g)


if __name__ == "__main__":
    weed_ribbon("serit_yesil", "#4FBF6A")
    weed_ribbon("serit_mor", "#9A6BD8")
    weed_kelp("yaprakli_yesil", "#7DBB3F", "#FFD95A")
    weed_kelp("yaprakli_kizil", "#C9774A", "#FFD95A")
    fern("egrelti_pembe", "#E8608F")
    fern("egrelti_turkuaz", "#2FB8A8")
    grass("cimen_yesil", "#63C95C")
    grass("cimen_mavi", "#4FA8C9")
    curly("kivrik_turkuaz", "#35C4A4")
    curly("kivrik_mor", "#A97BEA")
    grapes("uzum_yesil", "#A4D94A")
    grapes("uzum_mavi", "#5AC8F0")
    anemone("anemon_pembe", "#FF7FA8", "#FFE08A")
    anemone("anemon_mor", "#9D7BEA", "#8FF0E0")
    feather_worm("tuy_kirmizi", "#FFF1E6", "#F0605F")
    feather_worm("tuy_mavi", "#E8FBFF", "#4A90E0")
    sponge("sunger_sari", "#FFC93F")
    sponge("sunger_mor", "#B47BE0")
    for renk, c in (("pembe", "#FF7F9F"), ("turuncu", "#FF9338"), ("mor", "#B07BF0")):
        coral_branch("dalli_" + renk, c)
    for renk, c in (("mor", "#A970E8"), ("kirmizi", "#F2605F"), ("sari", "#FFC53F")):
        coral_fan("yelpaze_" + renk, c)
    for renk, c in (("mavi", "#46B4EE"), ("pembe", "#FF86B8")):
        coral_tube("boru_" + renk, c)
    for renk, c in (("turuncu", "#FFA24A"), ("yesil", "#7CCB6A")):
        coral_brain("beyin_" + renk, c)
    for renk, c in (("turkuaz", "#38C6B4"), ("pembe", "#F58FA8")):
        coral_table("masa_" + renk, c)
    # Görev yerinin büyük kayası (çarpma elipsi 240 x 192) ve küçük kayalar
    rock("kaya_buyuk", 250, 202, "mor", 5, "#6FBF73")
    rock("kaya_1", 130, 106, "mor", 12)
    rock("kaya_2", 130, 106, "gri", 21, "#58B89A")
    rock("kaya_3", 130, 106, "kahve", 33, "#8CC152")
    rock_arch()
    sunken_tree()
    ruins()
    shipwreck()
    crystal("kristal_mor", "#B06BF0")
    crystal("kristal_mavi", "#3FB8F0")
    glow_mushroom("mantar_turkuaz", "#3FD8D0")
    glow_mushroom("mantar_pembe", "#FF7FC0")
    floor_things()
    small_fish("balik_sari", "#FFD23F", "#5A8FE8", 24, "serit")
    small_fish("balik_mavi", "#4FB4F0", "#FFD95A", 20, "cizgi")
    small_fish("balik_pembe", "#FF8FB4", "#A05BD0", 22, "benek")
    small_fish("balik_yesil", "#7FD66B", "#2FA890", 18, "cizgi")
    surprises()
    horizon()
