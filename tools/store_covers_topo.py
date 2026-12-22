"""THE COVER is the "cover-4b-orange" output below (store/cover-500.png, chosen 18 Dec 2026).
Run: SAIRA_FONT_DIR=<folder with the Saira TTFs> python3 tools/store_covers_topo.py (writes to store/covers/; copy
cover-4b-orange.png to store/cover-500.png).
Five 500x500 cover proposals in the topo-map style. Faces come from the preview renderer (patched for 1.9.26)."""
import sys, math
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
COVERS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'store', 'covers')
os.makedirs(COVERS, exist_ok=True)
import numpy as np, cv2, cairocffi as cairo
from PIL import Image
import assets, preview as pv
from preview2 import panel_mask, RING_C

F = assets.all_fonts()
MASK = panel_mask()
ORANGE = (0.89, 0.38, 0.16)

# ---------------------------------------------------------------- faces
def face(layout="rim", slots=None, warn=False, rail=None, **kw):
    v = dict(dict(pv.SAMPLE, colon=1, hh="14", mm="32"), **kw)
    v["slots"] = dict(dict(icon="moon", text=("WED", "14"), value=("battery", "76"), ramp=(None, 7),
                           row3=("text", "DRY 12H+")), **(slots or {}))
    a = np.asarray(pv.render(v, F, layout).convert("L")) > 0
    a = a.copy()
    r3 = v["slots"]["row3"]
    if warn and r3:                                  # 1.9.25 warning box: invert around the text
        lw = pv.Dc().text_w(F["small"], r3[1]); x = max(8, min(60 - lw // 2, 106 - lw))
        a[54:69, x - 2:x + lw + 2] ^= True
    if rail is not None:                             # 1.9.26 rail: 3 px bar + dots (seconds after a wrist raise)
        a[46:49, 14:104] = False
        e = 14 + int(rail * 89 / 100)
        a[46:49, 14:e + 1] = True
        for d in range(e + 3 - e % 3, 104, 3):
            a[47, d] = True
    return a & (MASK > 0)

CHART = face(rail=68)
CHART_WARN = face(slots=dict(row3=("text", "GUST ~72 KMH")), warn=True, rail=68, icon="W_RAIN", temp="9", rain=80)
ROWS = face("rows", slots=dict(icon="S_ALARM", text=("SAT", "06"), value=("I_HEART", "92"), ramp=("I_BOLT", 6),
                               row3=("text", "LIGHT 1H20")), rail=None, hh="18", mm="07",
            rowsSpec=[("I_STEPS", "12.5K", 125, False), ("I_BOLT", "64", 64, False), ("F_ZIG", "28", 28, False)],
            icon="W_SUN", temp="17", rain=10)

# ---------------------------------------------------------------- topo background
def topo(size, seed, base, line, spacing=0.085, width=1.3):
    rng = np.random.default_rng(seed)
    f = np.zeros((size, size), np.float32)
    for sc, amp in ((6, 1.0), (12, 0.45), (24, 0.18)):
        n = rng.standard_normal((sc, sc)).astype(np.float32)
        f += amp * cv2.resize(n, (size, size), interpolation=cv2.INTER_CUBIC)
    f = cv2.GaussianBlur(f, (0, 0), size / 60)
    f = (f - f.min()) / (f.max() - f.min())
    gy, gx = np.gradient(f / spacing)
    g = np.hypot(gx, gy) + 1e-6
    fr = f / spacing; d = np.abs(fr - np.round(fr)) / g       # distance in px to the nearest isoline
    idx = np.round(fr).astype(int)
    w = np.where(idx % 5 == 0, width * 1.9, width)            # every fifth line heavier, like a real map
    t = np.clip(w / 2 + 0.5 - d, 0, 1)[..., None]
    img = np.array(base, np.float32) * (1 - t) + np.array(line, np.float32) * t
    return img.astype(np.uint8)

# ---------------------------------------------------------------- drawing helpers
def surf_from(img):
    h, w = img.shape[:2]
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    buf = np.ndarray((h, w, 4), np.uint8, s.get_data())
    buf[..., 0] = img[..., 2]; buf[..., 1] = img[..., 1]; buf[..., 2] = img[..., 0]; buf[..., 3] = 255
    s.mark_dirty(); return s

def to_img(s):
    s.flush(); h, w = s.get_height(), s.get_width()
    b = np.ndarray((h, w, 4), np.uint8, s.get_data())
    return b[..., [2, 1, 0]].copy()

def octagon(c, x0, y0, x1, y1, ch):
    c.move_to(x0 + ch, y0); c.line_to(x1 - ch, y0); c.line_to(x1, y0 + ch); c.line_to(x1, y1 - ch)
    c.line_to(x1 - ch, y1); c.line_to(x0 + ch, y1); c.line_to(x0, y1 - ch); c.line_to(x0, y0 + ch); c.close_path()

def rrect(c, x, y, w, h, r):
    c.new_sub_path(); c.arc(x + w - r, y + r, r, -math.pi / 2, 0); c.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    c.arc(x + r, y + h - r, r, math.pi / 2, math.pi); c.arc(x + r, y + r, r, math.pi, 1.5 * math.pi); c.close_path()

def shadow(img, drawfn, blur, alpha, off):
    h, w = img.shape[:2]
    s = cairo.ImageSurface(cairo.FORMAT_A8, w, h); c = cairo.Context(s); c.translate(*off); drawfn(c); c.fill()
    s.flush(); m = np.ndarray((h, s.get_stride()), np.uint8, s.get_data())[:, :w].astype(np.float32) / 255
    m = cv2.GaussianBlur(m, (0, 0), blur)[..., None] * alpha
    return (img * (1 - m)).astype(np.uint8)

def pixels(c, a, ox, oy, k, on=(0.93, 0.92, 0.88), gap=0.09):
    """The 1-bit face: each lit pixel a square with a thin grid gap, so it reads as a MIP screen."""
    c.set_source_rgb(*on)
    ys, xs = np.nonzero(a)
    g = k * gap if k >= 2.2 else 0
    for y, x in zip(ys, xs):
        c.rectangle(ox + x * k + g / 2, oy + y * k + g / 2, k - g, k - g)
    c.fill()

def panel_path(c, ox, oy, k, grow=0):
    """The main display's chamfered outline (x+y>=41, y-x<=135, x+y<=311), in screen px."""
    g = grow
    P = [(41 + g * 0, -g), (176 + g, -g), (176 + g, 135 + g), (135 + g, 176 + g), (0 - g, 176 + g), (-g, 41)]
    P = [(-g, 41 - g * 0.4), (41 - g * 0.4, -g), (176 + g, -g), (176 + g, 135 + g * 0.4),
         (135 + g * 0.4, 176 + g), (-g, 176 + g)]
    # main display is chamfered top-left, bottom-right and bottom-left: x+y>=41, y-x<=135, x+y<=311
    P = [(-g, 41 + g * 0.41 - g), (41 + g * 0.41 - g, -g), (176 + g, -g), (176 + g, 135 - g * 0.41 + g),
         (135 - g * 0.41 + g, 176 + g), (41 + g * 0.41 - g, 176 + g), (-g, 135 - g * 0.41 + g)]
    c.move_to(ox + P[0][0] * k, oy + P[0][1] * k)
    for x, y in P[1:]:
        c.line_to(ox + x * k, oy + y * k)
    c.close_path()

def watch(img, a, cx, cy, k, theme="dark"):
    """An Instinct-style octagonal case around the face; k = screen px per face pixel."""
    ox, oy = cx - 88 * k, cy - 88 * k
    B = 30 * k   # case margin around the display
    case = lambda c: octagon(c, ox - B, oy - B, ox + 176 * k + B, oy + 176 * k + B, 62 * k)
    img = shadow(img, case, 9 * k, 0.55, (3 * k, 7 * k))
    s = surf_from(img); c = cairo.Context(s)
    # buttons top and bottom (orange), drawn first so the case overlaps them
    bw, bh = 58 * k, 11 * k
    for by in (oy - B - bh * 0.55, oy + 176 * k + B - bh * 0.45):
        rrect(c, cx - bw / 2, by, bw, bh, 3.5 * k); c.set_source_rgb(0.95, 0.42, 0.13); c.fill_preserve()
        c.set_source_rgba(0, 0, 0, 0.35); c.set_line_width(0.8 * k); c.stroke()
    # case: dark outer, thin orange trim, inner bevel
    case(c); c.set_source_rgb(0.15, 0.155, 0.165); c.fill()
    octagon(c, ox - B + 4 * k, oy - B + 4 * k, ox + 176 * k + B - 4 * k, oy + 176 * k + B - 4 * k, 60 * k)
    c.set_source_rgb(*ORANGE); c.set_line_width(1.6 * k); c.stroke()
    octagon(c, ox - B + 8 * k, oy - B + 8 * k, ox + 176 * k + B - 8 * k, oy + 176 * k + B - 8 * k, 57 * k)
    gr = cairo.LinearGradient(0, oy - B, 0, oy + 176 * k + B)
    gr.add_color_stop_rgb(0, 0.27, 0.275, 0.29); gr.add_color_stop_rgb(1, 0.17, 0.175, 0.185)
    c.set_source(gr); c.fill()
    # screws on the four chamfers
    for sx, sy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        px, py = cx + sx * (88 * k + B - 38 * k), cy + sy * (88 * k + B - 38 * k)
        c.arc(px, py, 4.2 * k, 0, 2 * math.pi); c.set_source_rgb(0.11, 0.11, 0.12); c.fill()
        c.arc(px - 0.6 * k, py - 0.6 * k, 2.4 * k, 0, 2 * math.pi); c.set_source_rgb(0.36, 0.36, 0.38); c.fill()
    # glass
    octagon(c, ox - 9 * k, oy - 9 * k, ox + 185 * k, oy + 185 * k, 40 * k)
    c.set_source_rgb(0.05, 0.05, 0.055); c.fill()
    # subscreen lens and orange ring
    rx, ry = ox + RING_C[0] * k, oy + RING_C[1] * k
    c.arc(rx, ry, 44 * k, 0, 2 * math.pi); c.set_source_rgb(0.09, 0.09, 0.095); c.fill()
    c.arc(rx, ry, 38.5 * k, 0, 2 * math.pi); c.set_source_rgb(*ORANGE); c.set_line_width(3 * k); c.stroke()
    c.arc(rx, ry, 36.5 * k, 0, 2 * math.pi); c.set_source_rgb(0.03, 0.03, 0.035); c.fill()
    pixels(c, a, ox, oy, k)
    # a faint glare across the glass
    octagon(c, ox - 9 * k, oy - 9 * k, ox + 185 * k, oy + 185 * k, 40 * k)
    gl = cairo.LinearGradient(ox, oy, ox + 176 * k, oy + 176 * k)
    gl.add_color_stop_rgba(0, 1, 1, 1, 0.07); gl.add_color_stop_rgba(0.45, 1, 1, 1, 0.0); gl.add_color_stop_rgba(1, 1, 1, 1, 0)
    c.set_source(gl); c.fill()
    return to_img(s)

def save(img, name):
    Image.fromarray(img).save(os.path.join(COVERS, f"{name}.png"))

ORB, ORL = (226, 96, 40), (196, 74, 26)
CH, CHL = (28, 29, 31), (226, 96, 40)

# 1 Classic: centred, like the reference, current face (rail + bold date)
img = topo(500, 3, ORB, ORL); save(watch(img, CHART, 250, 250, 1.62), "cover-1-classic")

# 2 Close-up: the case runs off the edges, the face nearly fills the cover
img = topo(500, 8, ORB, ORL); save(watch(img, CHART, 262, 262, 2.42), "cover-2-closeup")

# 3 Duo: Rows behind, Chart in front
img = topo(500, 5, ORB, ORL)
img = watch(img, ROWS, 152, 150, 1.0)
save(watch(img, CHART, 322, 324, 1.14), "cover-3-duo")

# 4 Night map: charcoal topo with orange lines, a Context warning in its box
img = topo(500, 11, CH, (150, 62, 24), width=1.2); save(watch(img, CHART_WARN, 250, 250, 1.62), "cover-4-night")

# 5 Screen only: no case, the 1-bit face as big as it gets on a dark tile
img = topo(500, 21, ORB, ORL)
k = 2.5; ox = oy = 250 - 88 * k
tile = lambda c: octagon(c, ox - 14, oy - 14, ox + 176 * k + 14, oy + 176 * k + 14, 70)
img = shadow(img, tile, 10, 0.5, (4, 8))
s = surf_from(img); c = cairo.Context(s)
tile(c); c.set_source_rgb(0.05, 0.05, 0.055); c.fill()
rx, ry = ox + RING_C[0] * k, oy + RING_C[1] * k
c.arc(rx, ry, 38.5 * k, 0, 2 * math.pi); c.set_source_rgb(*ORANGE); c.set_line_width(3 * k); c.stroke()
pixels(c, CHART, ox, oy, k)
save(to_img(s), "cover-5-screen")
print("ok")

# 4b Night map inverted: orange ground, charcoal contour lines
img = topo(500, 11, ORB, (40, 36, 34), width=1.2); save(watch(img, CHART_WARN, 250, 250, 1.96), "cover-4b-orange")
img = topo(500, 11, ORB, (112, 44, 16), width=1.3); save(watch(img, CHART_WARN, 250, 250, 1.62), "cover-4c-orange-soft")
