"""Тело Double в саних: углы позы -> коробки частей. Для подбора посадки (swapfit/seatplace.py)."""
import numpy as np
B = dict(Root=(0,-1,0,0,.2,0,1.991,.401,1.004), Waist=(0,.2,0,0,.849,0,1.943,1.698,1.004), Neck=(0,.849,0,0,.576,0,1.159,1.182,1.161),
 Shoulder=(.972,.598,0,.5,-.419,0,1.001,1.242,1.002), Elbow=(0,-.355,0,0,-.275,0,1.001,1.117,1.002), Wrist=(0,-.532,0,0,-.132,0,.984,.316,1.028),
 Hip=(.498,-.2,0,0,-.471,0,.993,1.363,.973), Knee=(0,-.449,0,0,-.413,0,.993,1.301,.973), Ankle=(0,-.597,0,0,-.106,0,1.009,.312,1.001))
NAME = dict(Shoulder='UpperArm', Elbow='LowerArm', Wrist='Hand', Hip='UpperLeg', Knee='LowerLeg', Ankle='Foot')
def E(x, y=0., z=0.):
    a, b = np.cos([x, y, z]), np.sin([x, y, z])
    return np.array([[1,0,0],[0,a[0],-b[0]],[0,b[0],a[0]]])@np.array([[a[1],0,b[1]],[0,1,0],[-b[1],0,a[1]]])@np.array([[a[2],-b[2],0],[b[2],a[2],0],[0,0,1]])
def body(f, root, R):
    """f: 16 чисел Film.flat, root и R: корень в осях саней."""
    out = {}
    def add(name, key, p, r, turn, side=1):
        b = np.array(B[key]); m = np.array([side, 1, 1]); q = r@turn; c = p+r@(b[:3]*m)+q@(b[3:6]*m); out[name] = (c, q, b[6:]); return c, q
    low = add('LowerTorso', 'Root', root, R, np.eye(3))
    up = add('UpperTorso', 'Waist', *low, E(-f[10], f[13]))
    add('Head', 'Neck', *up, E(f[11], f[12]-f[13]))
    for i, side in enumerate(('Left', 'Right')):
        d = i*2-1; hip, knee = f[i], f[2+i]
        a = add(side+'UpperArm', 'Shoulder', *up, E(f[4+i], 0, d*f[8+i]), d); a = add(side+'LowerArm', 'Elbow', *a, E(f[6+i]), d); add(side+'Hand', 'Wrist', *a, np.eye(3), d)
        a = add(side+'UpperLeg', 'Hip', *low, E(hip), d); a = add(side+'LowerLeg', 'Knee', *a, E(-knee), d); add(side+'Foot', 'Ankle', *a, E(np.clip(knee-hip, -.8, .8)), d)
    return out
def deep(P, b):
    c, r, z = b; return max(0., float((-(np.abs((P-c)@r)-z/2).max(1)).max()))
