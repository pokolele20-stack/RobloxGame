"""Короткие команды, которые пишут детали Partdown. Размеры в studs (1 stud = 10 мм), Z вверх, перёд в сторону -Y."""
import math

PALETTE_WARN = None


def f(v):
    return f"{round(v * 10, 3):g}"


def pts(p):
    return "[" + ", ".join(f"[{f(a)}, {f(b)}]" for a, b in p) + "]"


def ngon(n, d, c=(0, 0), turn=0.0, jit=None):
    """Точки многоугольника; jit — список множителей радиуса для кривизны."""
    out = []
    for i in range(n):
        a = math.radians(turn) + 2 * math.pi * i / n
        r = d / 2 / math.cos(math.pi / n) * (jit[i % len(jit)] if jit else 1)
        out.append((c[0] + r * math.cos(a), c[1] + r * math.sin(a)))
    return out


def rot(v, r):
    x, y, z = v
    ax, ay, az = (math.radians(a) for a in r)
    y, z = y * math.cos(ax) - z * math.sin(ax), y * math.sin(ax) + z * math.cos(ax)
    x, z = x * math.cos(ay) + z * math.sin(ay), -x * math.sin(ay) + z * math.cos(ay)
    x, y = x * math.cos(az) - y * math.sin(az), x * math.sin(az) + y * math.cos(az)
    return x, y, z


class P:
    """Одна деталь: один узел и один цвет."""

    def __init__(self, node, slot, tris=0):
        self.node, self.slot, self.tris, self.b, self.i, self.mesh = node, slot, tris, [], 0, False

    def _n(self, k):
        self.i += 1
        return f"{k}{self.i}"

    def note(self, t):
        self.b.append("// " + t)
        return self

    def _frame(self, o, r):
        n = self._n("fr")
        z, x = rot((0, 0, 1), r), rot((1, 0, 0), r)
        v = lambda q: "[" + ", ".join(f"{a:.5f}" for a in q) + "]"
        self.b.append(f"frame {n} = place(origin: [{f(o[0])}, {f(o[1])}, {f(o[2])}], z: {v(z)}, x: {v(x)})")
        return n

    def _ch(self, e, ch):
        if ch:
            self.b.append(f"{self._n('ch')} = chamfer(edges({e}, convex), {f(ch)})")

    def ext(self, p, o, h, r=(0, 0, 0), ch=0.0, top_only=False):
        """Многоугольник p в плоскости, повёрнутой на r, из точки o, высотой h."""
        fr, sk, e = self._frame(o, r), self._n("sk"), self._n("ex")
        self.b.append(f"sketch {sk} on {fr} {{ o = polygon({pts(p)}) }}")
        self.b.append(f"{e} = extrude({sk}, {f(h)})")
        self._ch(f"{e}.end, {e}.sides" if top_only else e, ch)
        return self

    def box(self, c, s, ch=0.25, r=(0, 0, 0)):
        """Коробка с фасками: центр, размеры, фаска, поворот."""
        o = rot((0, 0, -s[2] / 2), r)
        x, y = s[0] / 2, s[1] / 2
        return self.ext([(-x, -y), (x, -y), (x, y), (-x, y)], tuple(c[i] + o[i] for i in range(3)), s[2], r, ch)

    def cyl(self, n, d, o, h, r=(0, 0, 0), ch=0.0, turn=0.0):
        return self.ext(ngon(n, d, turn=turn), o, h, r, ch)

    def side(self, p, x0, x1, ch=0.0):
        """Профиль сбоку (y, z), вытянутый по x."""
        sk, e = self._n("sk"), self._n("ex")
        self.b.append(f"sketch {sk} on yz({f(x0)}) {{ o = polygon({pts(p)}) }}")
        self.b.append(f"{e} = extrude({sk}, {f(x1 - x0)})")
        self._ch(e, ch)
        return self

    def front(self, p, y0, y1, ch=0.0):
        """Профиль спереди (x, z), вытянутый по y."""
        sk, e = self._n("sk"), self._n("ex")
        self.b.append(f"sketch {sk} on xz({f(-y1)}) {{ o = polygon({pts(p)}) }}")
        self.b.append(f"{e} = extrude({sk}, {f(y1 - y0)})")
        self._ch(e, ch)
        return self

    def cone(self, n, d0, d1, o, h, r=(0, 0, 0), lean=(0, 0), turn=0.0, jit=None):
        """Усечённый конус с гранями; lean сдвигает верх."""
        a, b = self._frame(o, r), None
        q = rot((0, 0, h), r)
        b = self._frame(tuple(o[i] + q[i] for i in range(3)), r)
        s0, s1, l = self._n("sk"), self._n("sk"), self._n("co")
        self.b.append(f"sketch {s0} on {a} {{ o = polygon({pts(ngon(n, d0, turn=turn, jit=jit))}) }}")
        self.b.append(f"sketch {s1} on {b} {{ o = polygon({pts(ngon(n, max(d1, 0.06), lean, turn, jit))}) }}")
        self.b.append(f"{l} = loft([{s0}, {s1}])")
        return self

    def cutbox(self, c, s, r=(0, 0, 0)):
        o = rot((0, 0, s[2] / 2), r)
        fr, sk = self._frame(tuple(c[i] + o[i] for i in range(3)), r), self._n("sk")
        x, y = s[0] / 2, s[1] / 2
        self.b.append(f"sketch {sk} on {fr} {{ o = polygon({pts([(-x, -y), (x, -y), (x, y), (-x, y)])}) }}")
        self.b.append(f"{self._n('cu')} = cut({sk}, depth: {f(s[2])})")
        return self

    def cutpoly(self, p, o, h, r=(0, 0, 0)):
        """Вырез многоугольником: плоскость из точки o, глубина h против оси плоскости."""
        fr, sk = self._frame(o, r), self._n("sk")
        self.b.append(f"sketch {sk} on {fr} {{ o = polygon({pts(p)}) }}")
        self.b.append(f"{self._n('cu')} = cut({sk}, depth: {f(h)})")
        return self

    def raw(self, t):
        self.b.append(t)
        return self

    def sculpt(self, items, blend=0.5, detail=0.12):
        self.mesh = True
        self.b.append(f"{self._n('sc')} = sculpt([\n    " + ",\n    ".join(items) + f"\n  ], blend: {f(blend)}, detail: {f(detail)})")
        return self

    def text(self, title, color):
        body = "\n  ".join(self.b)
        return (f'partdown 2\npart "{title}" {{\n  color "{color}"\n  material "Painted resin" (density: 1100 kg/m3)\n  made by print\n'
                f"  {body}\n  frame base = place(origin: [0, 0, 0], z: [0, 0, 1], x: [1, 0, 0])\n}}\n")


# Формы для лепки
def V(p):
    return "[" + ", ".join(f(a) for a in p) + "]"


def ball(at, d, **k):
    return f"ball({V(at)}, d: {V(d) if isinstance(d, (tuple, list)) else f(d)}{opts(k)})"


def limb(p, d, **k):
    ds = "[" + ", ".join(V(q) if isinstance(q, (tuple, list)) else f(q) for q in d) + "]" if isinstance(d, (tuple, list)) else f(d)
    return f"limb([{', '.join(V(q) for q in p)}], d: {ds}{opts(k)})"


def opts(k):
    return "".join(f", {a}: {b if isinstance(b, str) else f(b)}" for a, b in k.items())


def rough(at, d, by, size):
    return f"raise({ball(at, d)}, by: {f(by)}, rough: {f(size)})"


def flat(z0=0.0):
    """Срез ниже пола."""
    return f"cut(slab(rect(1200, 1200), 200, on: xy, at: [0, 0, {f(z0) } - 100]))"
