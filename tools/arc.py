"""The circle's 30 arc dots for ARC in source/SolarFrontierView.mc: python3 tools/arc.py [centre x] [centre y]"""
import math, sys

cx, cy = (int(v) for v in sys.argv[1:3]) if len(sys.argv) > 2 else (144, 31)
xs, ys = [], []
for i in range(30):
    a = (i * 12 - 90) * math.pi / 180
    x, y = int(cx + 28 * math.cos(a) + 0.5), int(cy + 28 * math.sin(a) + 0.5)
    xs.append(x - 1 if x > cx else x)
    ys.append(y - 1 if y > cy else y)
print(", ".join(map(str, xs + ys)))
