"""Горки миров: наборы kit_hill_<мир>.py. Палитра и приёмы берутся из набора мира, как у препятствий (ob_kit). Размеры и правила: docs/hills.md.
Ось: сани едут в сторону -Y, дорога шириной 56 лежит на x от -28 до 28. h = hill('snow') отдаёт размеры первой горки мира и высоту дороги."""
import types
from ob_kit import *
from ob_kit import world as _world

# up: от подножия до обрыва, high: высота обрыва, fly: длина полёта, low и down: высота и длина ската после посадки (Hills.size)
SIZE = {'snow': (120, 53.1, 100, 8.85, 20), 'pine': (120, 63.4, 120, 9.05, 20), 'crystal': (140, 72.4, 140, 16.09, 40), 'desert': (160, 79.9, 140, 17.76, 40),
        'candy': (160, 87.2, 160, 17.44, 40), 'lava': (180, 90.0, 180, 16.36, 40), 'shroom': (200, 90.0, 180, 16.36, 40), 'space': (200, 90.0, 200, 20.77, 60)}

def hill(name):
    up, high, fly, low, down = SIZE[name]; crest = up - 20
    def road(s):
        """Высота дороги на расстоянии s от подножия (s = -y модели _up)."""
        if s <= 0: return 0.0
        if s >= crest: return high
        u = s / crest; y = u * u / .6 if u < .3 else u - .15 if u < .7 else .55 + (u - .7) - (u - .7) ** 2 / .6
        return high * y / .7
    def ramp(s): u = 1 - min(1, max(0, s / down)); return low * u * u      # высота ската на расстоянии s от места посадки (s = -y модели _land)
    return types.SimpleNamespace(up=up, high=high, fly=fly, low=low, down=down, crest=crest, road=road, ramp=ramp)

def world(name):
    W = _world(name); W.K = Kit('hill_' + name, W.K.colors); W.K.look = 'kit_' + name; return W
