"""Купол трицератопса (src/client/Dome.luau): дуга dome_rib и просвет dome_pane. Обе полукругом от левого борта к правому, радиус 10, вершина над z = 0, стоят поперёк дороги.
Код красит их сам, раскладывает веером вокруг поперечной оси и вытягивает под сани. Перед в -Y, пол z = 0."""
import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from ob_kit import *

W = world('snow'); K = Kit('dome', W.K.colors); K.look = 'kit_snow'
R, N = 10, 14

def at(i, r, w):
    """Точка дуги: i-й шаг от борта к борту, радиус r, отклонение вперёд на угол w."""
    a = math.pi * i / N; h = r * math.sin(a); return A(-r * math.cos(a), -h * math.sin(w), h * math.cos(w))
def tri(m, *P): m.t.append(['Snow', np.array(P), [{'Body': 1.0}] * 3, 'dome'])
def quad(m, a, b, c, d): tri(m, a, b, c); tri(m, a, c, d)

@K.prop
def dome_rib(m):
    """Луч веера: широкий на вершине, острый у бортов, снаружи гребень."""
    prof = [(R * .955, -1), (R * .985, -1), (R * 1.02, 0), (R * .985, 1), (R * .955, 1)]
    ring = lambda i: [at(i, r, s * (.022 + .062 * math.sin(math.pi * i / N) ** .7)) for r, s in prof]
    for i in range(N):
        a, b = ring(i), ring(i + 1)
        for j in range(5): quad(m, a[j], b[j], b[(j + 1) % 5], a[(j + 1) % 5])

@K.prop
def dome_pane(m):
    """Просвет между лучами, виден с обеих сторон."""
    w = math.pi / 7 / 2
    for r, back in ((R * .972, False), (R * .966, True)):
        for i in range(N):
            for u, v in ((-w, 0), (0, w)):
                q = [at(i, r, u), at(i + 1, r, u), at(i + 1, r, v), at(i, r, v)]; quad(m, *(q[::-1] if back else q))
K.done()
