# Sled with a rider and an egg, built with the pack's box rig (same studs, same palette rules as the critters).
NAME = 'Sled'
STUDS = 5.0
PALETTE = dict(WD='b9783c', WL='dca060', WK='7c4c24', RD='e8413c', RL='ff7566', GD='ffc93c', GL='ffe27a', MT='9aa5ba',
               SK='ffd84a', TS='2f8cff', TD='1f6fd8', LG='3fbf5a', HT='e8413c', PM='ffffff', SC='ffc93c',
               EG='fff3d2', E2='ffe2a6', ES='5ad1c8', HY='f2d16b', EY='1d2030', WH='ffffff', NS='2a2c3a')
GLOW = set()
BONES = [('root', (0, 0, 0), (0, 0, 0.3), None), ('egg', (0, -0.15, 0.5), (0, -0.15, 0.9), 'root'),
         ('rider', (0, 1.12, 0.14), (0, 1.12, 0.8), 'root'), ('rhead', (0, 1.12, 1.26), (0, 1.12, 1.6), 'rider')]
NOSTUD = ('EY', 'WH', 'NS')


def build(K):
    span, sym = K.span, K.sym
    # runners with a stepped front curl
    sym(-1.05, 1.32, 0.40, 0.52, 0.0, 0.08, 'MT', 'root')
    sym(-1.22, -1.05, 0.40, 0.52, 0.04, 0.18, 'MT', 'root')
    sym(-1.36, -1.20, 0.40, 0.52, 0.14, 0.34, 'MT', 'root')
    sym(-1.42, -1.30, 0.40, 0.52, 0.30, 0.56, 'GD', 'root')
    sym(-1.36, -1.22, 0.40, 0.52, 0.52, 0.66, 'GL', 'root')
    for y in (-0.8, -0.05, 0.7):                                   # posts
        sym(y, y + 0.12, 0.41, 0.51, 0.08, 0.34, 'WK', 'root')
    for i in range(5):                                             # deck planks
        x0 = -0.5 + i * 0.2
        span(-0.98, 0.86, x0, x0 + 0.2, 0.34, 0.42, 'WD' if i % 2 else 'WL', 'root')
    sym(-0.98, 0.86, 0.50, 0.57, 0.34, 0.56, 'RD', 'root')          # side rails
    sym(-0.90, 0.78, 0.50, 0.58, 0.56, 0.60, 'RL', 'root')
    span(-1.06, -0.98, -0.57, 0.57, 0.34, 0.70, 'RD', 'root')      # front board
    span(-1.07, -0.98, -0.45, 0.45, 0.70, 0.76, 'RL', 'root')
    span(-1.075, -1.06, -0.12, 0.12, 0.44, 0.62, 'GD', 'root')     # badge
    sym(0.86, 0.96, 0.40, 0.50, 0.42, 1.02, 'WK', 'root')           # handle posts
    span(0.84, 0.98, -0.56, 0.56, 1.02, 1.12, 'RD', 'root')        # handle bar
    span(0.86, 1.36, -0.40, 0.40, 0.08, 0.14, 'WD', 'root')        # foot board
    # hay + egg (stepped, narrowing in x and y)
    span(-0.62, 0.32, -0.42, 0.42, 0.42, 0.50, 'HY', 'root')
    z = 0.50
    for i, (r, h) in enumerate(((0.24, 0.08), (0.32, 0.12), (0.36, 0.22), (0.32, 0.14), (0.25, 0.12), (0.17, 0.08), (0.09, 0.05))):
        span(-0.15 - r, -0.15 + r, -r, r, z, z + h, 'E2' if i < 2 else 'EG', 'egg'); z += h
    for (y, x, zz, s) in ((-0.515, 0.12, 0.80, 0.10), (-0.515, -0.16, 0.72, 0.07), (-0.475, -0.02, 1.02, 0.08),
                          (0.215, 0.10, 0.84, 0.10), (-0.15, 0.365, 0.80, 0.10), (-0.05, -0.365, 0.86, 0.09)):
        span(y - 0.01, y + 0.01, x - s, x + s, zz - s, zz + s, 'ES', 'egg') if abs(x) < 0.3 else \
            span(y - s, y + s, x - 0.01, x + 0.01, zz - s, zz + s, 'ES', 'egg')
    # rider: blocky avatar, 1.3x, standing on the foot board, hands on the bar
    k = 1.3; oy, oz = 1.12, 0.14
    def R(y0, y1, x0, x1, z0, z1, key, bone='rider'):
        span(oy + y0 * k, oy + y1 * k, x0 * k, x1 * k, oz + z0 * k, oz + z1 * k, key, bone)
    for sx in (1, -1):
        R(-0.1, 0.1, 0.0 * sx, 0.2 * sx, 0.0, 0.4, 'LG')                       # legs
        R(-0.42, 0.06, 0.2 * sx, 0.38 * sx, 0.60, 0.78, 'SK')                   # arms reaching the bar
        R(-0.1, 0.1, 0.2 * sx, 0.38 * sx, 0.62, 0.8, 'TD')                      # shoulders
    R(-0.1, 0.1, -0.2, 0.2, 0.4, 0.8, 'TS')                                     # torso
    R(-0.13, 0.13, -0.22, 0.22, 0.74, 0.82, 'SC')                               # scarf
    R(-0.14, 0.14, -0.14, 0.14, 0.82, 1.10, 'SK', 'rhead')                      # head
    R(-0.16, 0.16, -0.16, 0.16, 1.04, 1.14, 'HT', 'rhead')                      # hat
    R(-0.12, 0.12, -0.12, 0.12, 1.14, 1.22, 'HT', 'rhead')
    R(-0.05, 0.05, -0.05, 0.05, 1.22, 1.30, 'PM', 'rhead')                      # pom
    for sx in (1, -1):
        R(-0.146, -0.14, 0.035 * sx, 0.085 * sx, 0.92, 1.0, 'EY', 'rhead')
    R(-0.146, -0.14, -0.06, 0.06, 0.865, 0.885, 'EY', 'rhead')                  # smile


CLIPS = {'Idle': (20, lambda f: {})}
PREVIEW = dict(target=(0, 0, 0.7), ortho=4.2, loop=None)
