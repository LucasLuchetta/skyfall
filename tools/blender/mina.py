"""Mina do Junco. blender -b -P tools/blender/mina.py"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
reset(); random.seed(3); W = (1, 1, 1)
o = Obj('mina'); o.lathe([(0, -1.35), (.75, -1.15), (1.2, -.6), (1.35, 0), (1.2, .6), (.75, 1.15), (0, 1.35)], 'ferro', W, 16)
o.lathe([(1.36, -.16), (1.44, 0), (1.36, .16)], 'brilho_brasa', W, 16)
for k in range(14):
    y = 1 - 2 * (k + .5) / 14; r = math.sqrt(1 - y * y); a = k * 2.39996; q = V((math.cos(a) * r, y, math.sin(a) * r))
    o.tube([q * 1.25, q * 1.75, q * 2.05], [.24, .17, .02], 'ouro' if k % 3 == 0 else 'ferro', W, 6)
o.finish(.7, 1.0)
export('mina.glb')
