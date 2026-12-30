"""The Connect IQ Store images (1.10 look): hero, a day with Context, two themes, your way, the adventure
how to read it, prayer times, weather help ... and the 125 px app icon. The cover is made by store_covers_topo.py.
Faces come from preview.py (kept in step with the watch: bold date, line 3 at y 55, the warning box, the rail,
the side gauges 2 px in); legend counts are read from the real option lists (settings_text.json).
Run: SAIRA_FONT_DIR=<folder with the Saira TTFs> python3 tools/store_images.py  ->  store/*.png
"""
import json, math, os, sys
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import assets, preview as PV, preview_circle as PC
from preview2 import Dc, panel_mask
import store_versatility as SV

TOOLS = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(TOOLS), "store")
FD = os.environ.get("SAIRA_FONT_DIR", "/tmp/fonts")
F = assets.all_fonts()
# the Arabic and Hebrew words of the watch, as single characters (the same codes as in make_project.py)
WORDS = {"asr": 4, "rajab": 13, "shkia": 24, "tevet": 29}
for _w, _k in WORDS.items():
    _im = Image.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "arabic" if _k < 19 else "hebrew", _w + ".png"))
    F["small"]["glyphs"][chr(21888 + _k)] = PC.SM["glyphs"][chr(21888 + _k)] = (_im.convert("L").point(lambda p: 255 if p < 128 else 0), 0, 0, _im.size[0] + 1)
word = lambda w: chr(21888 + WORDS[w])
ORANGE, WHITE, MUTED, INK = (242, 96, 34), (245, 244, 240), (178, 182, 186), (24, 25, 27)
DEG, UP, DN, PDN, MT = "\u00b0", "\u00a3", "\u00a4", "\u00a6", "\u00a9"
T = json.load(open(os.path.join(TOOLS, "settings_text.json")))
MASK = panel_mask() > 0
yy, xx = np.mgrid[0:176, 0:176]
INSIDE = ((xx - 144.5) ** 2 + (yy - 30.5) ** 2) <= 31 ** 2


def font(size, weight="Bold"):
    return ImageFont.truetype(os.path.join(FD, f"SairaSemiCondensed-{weight}.ttf"), size)


def n(title):
    """Options of a setting, without Off."""
    return len([x for x in T["o"][T["t"].index(title)] if x != "Off"])


# ---------------------------------------------------------------- circle views
def c_weather(icon, temp):
    def f(dc):
        px = assets.ICONS[icon]
        PC.draw_px(dc, px, PC.CX - len(px[0]) // 2, PC.CY - 25 + (23 - len(px)) // 2)
        PC.centered(dc, PC.BIG, temp + DEG, PC.CY + 2, hang_last=1)
    return f


def c_sun(t, left):
    def f(dc):
        PC.draw_px(dc, assets.ICONS["I_SUNHZ"], PC.CX - 6, 10)
        PC.centered(dc, PC.MED, t, PC.CY - 7)
        PC.centered(dc, PC.SM, left, 44)
    return f


def c_moon(age, pct):
    def f(dc):
        PC.O.draw_moon(dc, PC.CX, PC.CY - 8, 12, age)
        PC.centered(dc, PC.SM, pct, 42)
    return f


CIRCLES = {"Pressure + trend": (PC.m_pressure, 63), "Next 3 hours": (PC.m_next3h, None)}


def circle_layer(c):
    fn, pct = c if isinstance(c, tuple) else CIRCLES[c]
    dc = Dc(); fn(dc)
    if pct is not None:                                # the dotted ring
        for i in range(min(30, int(pct * 30 / 100.0 + 0.5))):
            a = math.radians(i * 12 - 90)
            x, y = int(PC.CX + 28 * math.cos(a) + 0.5), int(PC.CY + 28 * math.sin(a) + 0.5)
            dc.fill(x - 1 if x > PC.CX else x, y - 1 if y > PC.CY else y, 2, 2)
    return np.asarray(dc.im.convert("L")) > 0


# ---------------------------------------------------------------- one face
def face(spec, light=False):
    """layout 'rim'/'rows', circle, time, l1 (word, day) or (text, None), icon, value, ramp, l3 or ('wind', deg, text),
    warn, rail (pct, thick), cols / rows, gauges ((kind, value), (kind, value)), chart / series+range, big, bigwarn,
    light, raise, gaugeStyle."""
    rim = spec["layout"] == "rim"
    v = dict(PV.SAMPLE)
    hh, mm = spec["time"].split(":")
    v.update(hh=hh, mm=mm, colon=2, gaugeStyle=spec.get("gaugeStyle", 1))
    g = spec.get("gauges")
    v["gaugeL"], v["stress"] = g[0] if g else (9, 0)
    v["gaugeR"], v["bb"] = g[1] if g else (9, 0)
    v["rangeL"], v["rangeR"] = spec.get("ranges") or (None, None)
    if "fill" in spec:
        v["fill"] = spec["fill"]
    l3 = spec.get("l3")
    v["slots"] = dict(icon=spec.get("icon", "moon"), text=spec.get("l1", ("", None)), value=spec.get("value"),
                      ramp=spec.get("ramp"), row3=(l3 if isinstance(l3, tuple) else ("text", l3)) if l3 else None)
    v["solidMinutes"] = light or spec.get("light")      # the default minutes: dithered on dark, solid on light
    v["rail"], v["warn"] = spec.get("rail"), spec.get("warn")
    if "moonAge" in spec:
        v["moon"] = spec["moonAge"]
    if rim:
        v["colsSpec"] = spec["cols"]
        if spec.get("series"):
            v["chartSeries"], v["chartRange"] = spec["series"], spec.get("range")
        elif spec.get("chart"):
            v["chartSeries"], v["chartRange"] = SV.CHARTS[spec["chart"]], SV.RANGE[spec["chart"]]
        else:
            v["chartOff"] = True
    else:
        v["rowsSpec"] = spec["rows"]
    a = np.asarray(PV.render(v, F, "rim" if rim else "rows", "raise" if spec.get("raise") else "normal").convert("L")) > 0
    a = a.copy()
    a[INSIDE] = circle_layer(spec["circle"])[INSIDE]
    if spec.get("big"):
        dc = Dc(); dc.im = Image.fromarray((a * 255).astype(np.uint8)).convert("1"); dc.d = ImageDraw.Draw(dc.im)
        t = spec["big"]
        bf = F["big"] if dc.text_w(F["big"], t) <= 120 else F["small"]
        y = 151 if bf is F["big"] else 154
        w = dc.text_w(bf, t)
        dc.text(88 - w // 2, y, bf, t)
        if spec.get("bigwarn"):
            dc.invert(88 - w // 2 - 2, y - 1, w + 4, 16 if bf is F["big"] else 15)
        a = np.asarray(dc.im.convert("L")) > 0
    return a & MASK                                    # the light theme is drawn by screen(light=True)


def screen(a, S, pad=None, light=False):
    """The Instinct 3's screen at S x: its chamfered shape, pixels on near-black (or dark on light), the orange
    ring of the round sub-screen, on a dark rounded tile. RGBA."""
    pad = 4 * S if pad is None else pad
    N = 176 * S
    big = np.kron(a, np.ones((S, S), bool))
    m = np.kron(MASK, np.ones((S, S), bool))
    off, on = ((222, 222, 214), (16, 17, 18)) if light else ((10, 11, 12), (236, 236, 228))
    rgb = np.zeros((N, N, 3), np.uint8); rgb[:] = off; rgb[big] = on
    out = Image.new("RGBA", (N + 2 * pad, N + 2 * pad), (0, 0, 0, 0))
    d = ImageDraw.Draw(out)
    d.rounded_rectangle((pad - S * 2, pad - S * 2, pad + N + S * 2, pad + N + S * 2), radius=S * 10, fill=(40, 42, 44, 255))
    body = Image.fromarray(rgb, "RGB").convert("RGBA")
    body.putalpha(Image.fromarray((m * 255).astype(np.uint8), "L"))
    out.alpha_composite(body, (pad, pad))
    cx, cy, r = pad + 145.5 * S, pad + 31 * S, 32.5 * S
    ImageDraw.Draw(out).ellipse((cx - r, cy - r, cx + r, cy + r), outline=ORANGE + (255,), width=max(2, int(1.6 * S)))
    return out


def wrap(d, text, f, width):
    lines, cur = [], ""
    for word in text.split():
        t = (cur + " " + word).strip()
        if d.textlength(t, font=f) <= width or not cur:
            cur = t
        else:
            lines.append(cur); cur = word
    return lines + ([cur] if cur else [])


def gradient(top, bottom, size=(1440, 1440)):
    w, h = size
    t = np.linspace(0, 1, h)[:, None, None]
    arr = (np.array(top)[None, None, :] * (1 - t) + np.array(bottom)[None, None, :] * t).repeat(w, axis=1)
    return Image.fromarray(arr.astype(np.uint8), "RGB")


def bands(top, bottom, size, seed, n_bands=9, strength=0.10):
    """A gradient with soft contour bands, like a relief map (the cover's theme, quieter)."""
    w, h = size
    rng = np.random.default_rng(seed)
    f = np.zeros((h, w), np.float32)
    for sc, amp in ((4, 1.0), (9, 0.35)):
        f += amp * cv2.resize(rng.standard_normal((sc, sc)).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC)
    f = cv2.GaussianBlur(f, (0, 0), w / 30)
    t = np.linspace(0, 1, h, dtype=np.float32)[:, None]
    f = t * 1.6 + 0.25 * (f - f.mean()) / f.std()
    q = np.floor(f * n_bands) / n_bands
    q = cv2.GaussianBlur(q, (0, 0), 1.2)
    base = np.array(top, np.float32) * (1 - t[..., None]) + np.array(bottom, np.float32) * t[..., None]
    shade = 1 + strength * (q - q.mean())[..., None]
    return Image.fromarray(np.clip(base * shade, 0, 255).astype(np.uint8), "RGB")


def ctext(d, cx, y, text, f, fill):
    d.text((cx - d.textlength(text, font=f) / 2, y), text, font=f, fill=fill)


def footer(d, dark=True):
    d.line((92, 1330, 1348, 1330), fill=(70, 74, 78) if dark else (184, 180, 172), width=2)
    d.text((92, 1352), "SOLAR FRONTIER", font=font(40), fill=WHITE if dark else INK)
    tw = d.textlength("FOR INSTINCT 3 SOLAR", font=font(32))
    d.text((1348 - tw, 1358), "FOR INSTINCT 3 SOLAR", font=font(32), fill=ORANGE)


def save(img, name):
    path = os.path.join(OUT, name)
    img.convert("RGB").save(path, optimize=True)
    return os.path.getsize(path)


GAUGE_BB, GAUGE_DAY, GAUGE_STRESS, GAUGE_UV, GAUGE_SOLAR, GAUGE_RAIN, GAUGE_HUM, GAUGE_MOON = 1, 8, 0, 14, 3, 11, 10, 13

# ---------------------------------------------------------------- hero 1440 x 720
HERO = dict(layout="rim", circle=(c_weather("W_PARTLY", "16"), 40), time="10:08", l1=("TUE", "14"), moonAge=14.8,
            value=("battery", "76"), ramp=(None, 7), l3="DRY 12H+",
            cols=[(("ARROW", 270), "11"), ("N_UMBRELLA", "10%"), ("F_MOUNT", "1840")],
            gauges=((GAUGE_BB, 62), (GAUGE_DAY, 70)),
            series=[1840 + 520 * math.exp(-i / 16.0) + 15 * math.sin(i / 2.0) for i in range(54)])


def hero():
    out = gradient((16, 17, 19), (38, 42, 48), (1440, 720))
    d = ImageDraw.Draw(out)
    d.text((80, 112), "SOLAR", font=font(150), fill=WHITE)
    d.text((80, 252), "FRONTIER", font=font(150), fill=WHITE)
    d.text((86, 422), "FOR INSTINCT 3 SOLAR", font=font(44), fill=ORANGE)
    for j, ln in enumerate(["A calm, readable face that tells you what's", "next: rain, wind, light, your body.",
                            "Everything else is one setting away."]):
        d.text((86, 496 + j * 44), ln, font=font(34, "SemiBold"), fill=MUTED)
    d.text((86, 662 - 18), "Free  \u00b7  Weather by Open-Meteo or Garmin", font=font(26, "SemiBold"), fill=(120, 126, 132))
    sc = screen(face(HERO), 3, pad=12)
    out.paste(sc, (1440 - sc.width - 110, (720 - sc.height) // 2), sc)
    return out


# ---------------------------------------------------------------- a day with Context
DAY = [("07:30", "QUIET MORNING", "DRY 12H+", "Nothing urgent: dry for 12 hours.", 54, "8", 10, 95, 21, False),
       ("11:20", "CHANGE AHEAD", "RAIN IN 30M", "Rain in about 30 minutes.", 54, "18", 70, 62, 22, False),
       ("14:00", "ACT NOW", "GUST ~76 KMH", "Gusts to 76 km/h (47 mph) first.", 54, "38", 40, 38, 23, True),
       ("18:20", "LIGHT RUNNING OUT", "LIGHT 26M", "26 minutes of daylight left.", 54, "22", 20, 6, 25, False),
       ("21:00", "RAIN SETTLED IN", "RAIN +14MM", "14 mm (0.55 in) still to come.", 54, "10", 90, 0, 26, False)]


def context_day():
    out = gradient((16, 17, 19), (38, 42, 48))
    d = ImageDraw.Draw(out)
    d.text((86, 90), "A DAY WITH CONTEXT", font=font(104), fill=WHITE)
    d.text((92, 222), "One line that shows what matters next, and stays calm when nothing does.", font=font(40, "SemiBold"), fill=MUTED)
    pos = [(80, 306), (540, 306), (1000, 306), (310, 856), (770, 856)]
    for (t, label, msg, note, bb, wind, rain, light, moon, warn), (x, y) in zip(DAY, pos):
        spec = dict(layout="rim", circle="Pressure + trend", time=t, l1=("TUE", "05"), moonAge=1.0,
                    value=("I_BOLT", str(bb)), ramp=("N_UMBRELLA", max(1, rain // 10)), l3=f"MOON {moon}%",
                    cols=[(("ARROW", 270), wind), ("N_UMBRELLA", f"{rain}%"), ("N_THERMO", "11" + DEG)],
                    gauges=((GAUGE_BB, bb), (GAUGE_DAY, light)), big=msg, bigwarn=warn)
        sc = screen(face(spec), 2, pad=4)
        out.paste(sc, (x, y), sc)
        cx = x + sc.width // 2
        ctext(d, cx, y + 386, t, font(42), ORANGE)
        ctext(d, cx, y + 432, label, font(31), WHITE)
        ctext(d, cx, y + 474, note, font(26, "SemiBold"), MUTED)
    return out


# ---------------------------------------------------------------- two themes
TH = dict(HERO, l3="DRY 12H+")


def two_themes():
    W = 1440
    yy2, xx2 = np.mgrid[0:W, 0:W]
    light_side = xx2 > 1240 - (1240 - 640) * yy2 / W        # the diagonal from (1240, 0) to (640, 1440)
    dark = np.asarray(gradient((14, 15, 17), (34, 38, 44)))
    lite = np.asarray(gradient((236, 234, 228), (214, 210, 202)))
    out = Image.fromarray(np.where(light_side[..., None], lite, dark))
    a = face(TH)
    al = face(TH, light=True)
    S, PX, PY = 4, 360 + 8, 335 + 8
    sd, sl = screen(a, S, pad=8), screen(al, S, pad=8, light=True)
    m = Image.fromarray((light_side[PY - 8:PY - 8 + sd.height, PX - 8:PX - 8 + sd.width] * 255).astype(np.uint8))
    tile = sd.copy(); tile.paste(sl, (0, 0), Image.composite(sl.getchannel("A"), Image.new("L", sl.size, 0), m))
    out.paste(tile, (PX - 8, PY - 8), tile)
    d = ImageDraw.Draw(out)
    d.text((86, 100), "DARK", font=font(130), fill=WHITE)
    d.text((86 + d.textlength("DARK ", font=font(130)), 100), "OR", font=font(130), fill=ORANGE)
    d.text((92, 264), "One setting. The same face, light on dark or dark on light.", font=font(36, "SemiBold"), fill=MUTED)
    tw = d.textlength("LIGHT", font=font(130))
    d.text((1354 - tw, 1130), "LIGHT", font=font(130), fill=INK)
    for j, ln in enumerate(["Dark for evenings,", "light for bright sun and snow."]):
        f = font(36, "SemiBold"); ctw = d.textlength(ln, font=f)
        d.text((1354 - ctw, 1312 + j * 44), ln, font=f, fill=(92, 92, 90))
    return out


# ---------------------------------------------------------------- your way
ALPINE = dict(layout="rim", circle="Pressure + trend", time="06:42", l1=("TUE", "17"), moonAge=14.8,
              value=("I_BOLT", "62"), ramp=("F_BATT", 8), l3="0" + DEG + " AT 2400 M",
              cols=[("N_GUST", "5"), ("N_THERMO", "-4" + DEG), ("F_MOUNT", "2214")],
              gauges=((GAUGE_BB, 62), (GAUGE_DAY, 58)),
              series=[1380 + 834 * (i / 53.0) ** 1.15 + 20 * math.sin(i / 2.7) for i in range(54)])
SUNNY = dict(layout="rows", circle=(c_sun("20:51", "7H28"), 30), time="13:23", l1=("FEELS 33" + DEG, None), icon=None,
             value=("F_BATT", "41D"), ramp=(None, 9), l3="UV 9 HIGH", rail=(64, False),
             rows=[("N_UV", "9", 82, False), ("I_SUNHZ", "7H28", 62, False), ("G_SOLAR", "64%", 64, False)],
             gauges=((GAUGE_UV, 82), (GAUGE_DAY, 62)), light=True)
NIGHT = dict(layout="rim", circle=(c_moon(10.5, "94%"), 94), time="21:48", l1=("FIRST 7:16", None), icon=None,
             value=("N_HEART_O", "48"), ramp=("N_MOON", 9), l3="SNOW IN 2H",
             cols=[("N_THERMO", "-10" + DEG), ("N_SNOW", "12"), ("F_BARO", "1006")],
             gauges=((GAUGE_MOON, 94), (GAUGE_BB, 30)), chart="pressure")
OPTIONS = 781   # as in the store description (store/STORE.md)
SLOTS = 17   # line 1 icon + text, line 2 number + bar, the rail, line 3, circle, 2 gauges, 3 columns, chart / big text, 3 rows


def options_total():
    keys = ["Line 1 icon", "Line 1 text", "Date format", "Line 2 number", "Line 2 bar", "Line 3", "Circle shows",
            "Left gauge", "Right gauge", "Column 1", "Column 2", "Column 3", "Chart shows", "Big text shows",
            "Row 1", "Row 2", "Row 3", "Rail shows", "Layout", "Theme", "Gauge style", "Minutes style", "Colon style",
            "Wrist raise extras", "Time format"]
    return sum(len(T["o"][T["t"].index(k)]) for k in keys)


# ---------------------------------------------------------------- anatomy
def anatomy(layout):
    rim = layout == "rim"
    spec = dict(layout=layout, circle="Next 3 hours", time="10:08", l1=("TUE", "05"), moonAge=1.0, value=("I_BOLT", "54"),
                ramp=("N_UMBRELLA", 7), l3="RAIN IN 30M", gauges=((GAUGE_BB, 64), (GAUGE_BB if not rim else GAUGE_DAY, 40)),
                rail=(64, False))
    if rim:
        spec.update(cols=[(("ARROW", 270), "18"), ("N_UMBRELLA", "70%"), ("F_MOUNT", "2240")], chart="pressure")
    else:
        spec.update(rows=[("I_STEPS", "8432", 84, False), ("I_RUN", "96", 64, False), ("I_HEART", "92", 1, True)])
    S, PX, PY = 4, 60, 290
    out = gradient((16, 17, 19), (38, 42, 48))
    d = ImageDraw.Draw(out)
    d.text((86, 90), ("CHART" if rim else "ROWS") + " LAYOUT", font=font(104), fill=WHITE)
    d.text((92, 222), "Every numbered zone is yours to set, in Garmin Connect or on the watch.", font=font(38, "SemiBold"), fill=MUTED)
    sc = screen(face(spec), S, pad=0)
    out.paste(sc, (PX, PY), sc)
    zones = [(1, (11, 17), None, "LINE 1", f"Icon + text: {n('Line 1 icon')} icons, {n('Line 1 text')} readings, {n('Date format')} date formats"),
             (2, (11, 35), None, "LINE 2", f"A number ({n('Line 2 number')} choices), a bar ({n('Line 2 bar')}) and the rail under them ({n('Rail shows')})"),
             (3, (11, 58), None, "LINE 3", f"{n('Line 3')} readings, Context and rain timing included"),
             (4, (117, 64), (126, 52), "CIRCLE", f"{n('Circle shows')} views: weather, next 3 hours, wind, moon, seconds and more"),
             (5, (105, 70), None, "TIME", "12 or 24 h, 5 colon styles, 17 minute styles: 13 fill up with a value"),
             (6, (11, 150), (5, 128), "SIDE GAUGES", f"Left and right, {n('Left gauge')} readings each: a bar, or today's low, high and now")]
    if rim:
        zones += [(7, (64, 121), None, "COLUMNS", f"Three columns, {n('Column 1')} readings each"),
                  (8, (166, 151), (140, 160), "CHART OR BIG TEXT", f"8 histories over 1, 3 or 4 h, or any of {n('Big text shows')} readings in large type")]
    else:
        zones += [(7, (166, 151), (152, 144), "ROWS", f"Three progress rows, {n('Row 1')} readings each")]
    r, f_num = 22, font(30)
    for num, (bx, by), target, title, line in zones:
        ax, ay = PX + bx * S, PY + by * S
        if target:
            tx, ty = PX + target[0] * S, PY + target[1] * S
            d.line((ax, ay, tx, ty), fill=ORANGE, width=4)
            d.ellipse((tx - 6, ty - 6, tx + 6, ty + 6), fill=ORANGE)
        d.ellipse((ax - r, ay - r, ax + r, ay + r), fill=ORANGE, outline=(16, 16, 16), width=4)
        ctext(d, ax, ay - 21, str(num), f_num, WHITE)
    LX, ly = 830, 292
    for num, _, _, title, line in zones:
        d.ellipse((LX, ly + 4, LX + 44, ly + 48), fill=ORANGE)
        ctext(d, LX + 22, ly + 5, str(num), f_num, WHITE)
        d.text((LX + 64, ly), title, font=font(36), fill=WHITE)
        lines = wrap(d, line, font(26, "SemiBold"), 1440 - LX - 64 - 40)
        for j, ln in enumerate(lines):
            d.text((LX + 64, ly + 46 + j * 31), ln, font=font(26, "SemiBold"), fill=MUTED)
        ly += 56 + 31 * len(lines) + 16
    foot = ("Raise your wrist for the exact gauge values, the " + ("chart's range" if rim else "rows' percentages")
            + " and the seconds on the rail.")
    for j, ln in enumerate(wrap(d, foot, font(31, "SemiBold"), 680)):
        d.text((92, 1060 + j * 42), ln, font=font(31, "SemiBold"), fill=MUTED)
    footer(d)
    return out


# ---------------------------------------------------------------- app icon 125
def app_icon():
    k = 8                                              # drawn at 8x, scaled down once
    W = 125 * k
    out = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(out)
    d.rounded_rectangle((0, 0, W - 1, W - 1), radius=24 * k, fill=(28, 29, 31, 255))
    a = circle_layer((c_weather("W_PARTLY", "24"), None))[3:58, 117:172]   # the sub-screen content, 55 px
    cx, cy = int(62.5 * k), int(50 * k)
    side = 86 * k
    lay = Image.fromarray((a * 255).astype(np.uint8), "L").resize((side, side), Image.NEAREST)
    col = Image.new("RGBA", (side, side), (236, 236, 228, 255))
    out.paste(col, (cx - side // 2, cy - side // 2), lay)
    r = 46 * k
    d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=ORANGE + (255,), width=int(5 * k))
    for i in range(10):                                # the line 2 ramp under the circle
        x = 33 * k + i * 6 * k
        h = (2 + i) * k if i < 7 else 2 * k
        y1 = 113 * k
        d.rectangle((x, y1 - (h if i < 7 else 2 * k), x + 4 * k, y1), fill=(236, 236, 228, 255) if i < 7 else (150, 150, 146, 255))
    return out.resize((125, 125), Image.LANCZOS)



# ---------------------------------------------------------------- pick a starting point (three set-ups)
PRESETS = [
    ("HIKER", "Chart layout",
     dict(layout="rim", circle=(c_weather("W_PARTLY", "9"), 40), time="08:14", l1=("SAT", "12"), moonAge=1.0,
          value=("battery", "81"), ramp=(None, 6), l3="LIGHT 9H20",
          cols=[("N_GUST", "4"), ("N_FREEZE", "2400"), ("F_MOUNT", "1840")], ranges=(("N_FREEZE", 0, 24, 18), ("F_MOUNT", 8, 40, 37)), fill=94,
          series=[1120 + 720 * (i / 53.0) ** 1.2 + 18 * math.sin(i / 2.5) for i in range(54)]),
     [("Line 3", "Context"), ("Columns", "Wind force (Bft), Freezing lvl, Altitude"), ("Chart shows", "Altitude, 4 h"),
      ("Side gauges", "Range: freezing level, Range: altitude today"), ("Minutes style", "Fill: Daylight left")]),
    ("RUNNER", "Rows layout",
     dict(layout="rows", circle=(PC.m_bb_ring, 64), time="18:42", l1=("WED", "09"), moonAge=1.0,
          value=("I_HEART", "62"), ramp=("I_RUN", 6), l3="DRY 12H+",
          rows=[("I_STEPS", "9204", 92, False), ("I_RUN", "96", 64, False), ("I_HEART", "62", 1, True)],
          ranges=(("I_HEART", 3, 36, 7), ("I_BOLT", 27, 45, 31)), fill=92),
     [("Rows", "Steps vs goal, Intensity min/week, Heart rate zone"), ("Line 2 number", "Heart rate bpm"),
      ("Side gauges", "Range: heart rate, Range: Body Battery"), ("Minutes style", "Fill: Steps vs goal"), ("Circle shows", "Body Battery")]),
    ("MINIMAL", "Chart layout, the rest off",
     dict(layout="rim", circle=(c_weather("W_SUN", "21"), None), time="12:05", l1=("FRI", "18"), moonAge=1.0,
          value=("battery", "90"), ramp=None, l3=None, cols=[("I_STEPS", "6210"), None, ("I_HEART", "64")], gauges=None),
     [("Line 2 bar", "Off"), ("Line 3", "Off"), ("Side gauges", "Off"), ("Chart shows", "Off"), ("Column 2", "Off")]),
]


def pick_a_start():
    out = gradient((16, 17, 19), (38, 42, 48))
    d = ImageDraw.Draw(out)
    d.text((86, 90), "PICK A STARTING POINT.", font=font(104), fill=WHITE)
    d.text((92, 222), "Change four or five settings and it fits the way you use your watch.", font=font(38, "SemiBold"), fill=MUTED)
    for i, (name, sub, spec, sets) in enumerate(PRESETS):
        x = 60 + i * 450
        sc = screen(face(spec), 2, pad=4)
        out.paste(sc, (x + (420 - sc.width) // 2, 320), sc)
        ctext(d, x + 210, 712, name, font(54), ORANGE)
        ctext(d, x + 210, 776, sub, font(28, "SemiBold"), MUTED)
        y = 850
        for k, val in sets:
            d.text((x + 24, y), k.upper(), font=font(24), fill=WHITE)
            lines = wrap(d, val, font(26, "SemiBold"), 380)
            for j, ln in enumerate(lines):
                d.text((x + 24, y + 30 + j * 30), ln, font=font(26, "SemiBold"), fill=MUTED)
            y += 30 + 30 * len(lines) + 22
    footer(d)
    return out


# ---------------------------------------------------------------- raise your wrist
RAISE = dict(layout="rim", circle=(c_weather("W_PARTLY", "14"), 40), time="16:42", l1=("THU", "17"), moonAge=1.0,
             value=("battery", "76"), ramp=(None, 7), l3="DRY 12H+",
             cols=[(("ARROW", 270), "12"), ("I_STEPS", "8432"), ("I_HEART", "71")],
             gauges=((GAUGE_STRESS, 28), (GAUGE_BB, 64)), chart="hr")


def raise_wrist():
    out = gradient((16, 17, 19), (38, 42, 48))
    d = ImageDraw.Draw(out)
    d.text((86, 90), "RAISE YOUR WRIST.", font=font(104), fill=WHITE)
    d.text((92, 222), "A glance shows the essentials. A wrist raise shows the detail.", font=font(38, "SemiBold"), fill=MUTED)
    rest = screen(face(dict(RAISE)), 2, pad=4)
    up = screen(face(dict(RAISE, rail=(71, True), **{"raise": True})), 3, pad=6)
    out.paste(rest, (70, 470), rest)
    out.paste(up, (1440 - up.width - 60, 330), up)
    ctext(d, 70 + rest.width // 2, 470 + rest.height + 24, "AT REST", font(40), WHITE)
    ctext(d, 70 + rest.width // 2, 470 + rest.height + 76, "one redraw a minute", font(28, "SemiBold"), MUTED)
    ctext(d, 1440 - 60 - up.width // 2, 330 + up.height + 20, "AFTER A WRIST RAISE", font(40), ORANGE)
    d.polygon([(470, 650), (470, 710), (520, 680)], fill=ORANGE)
    S, ox, oy = 3, 1440 - up.width - 60 + 6, 330 + 6
    notes = [((92, 54), "The rail fills with the seconds"), ((4, 112), "Exact gauge values"),
             ((88, 150), "The chart's lowest and highest")]
    y = 1060
    for i, ((px, py), t) in enumerate(notes):
        tx, ty = ox + px * S, oy + py * S
        d.ellipse((tx - 16, ty - 16, tx + 16, ty + 16), fill=ORANGE, outline=(16, 16, 16), width=3)
        ctext(d, tx, ty - 15, str(i + 1), font(24), WHITE)
        x = 92 + i * 440
        d.ellipse((x, y + 2, x + 36, y + 38), fill=ORANGE)
        ctext(d, x + 18, y + 3, str(i + 1), font(24), WHITE)
        for j, ln in enumerate(wrap(d, t, font(30), 360)):
            d.text((x + 52, y + j * 36), ln, font=font(30), fill=WHITE)
    d.text((92, 1200), "Seconds on the rail are the default. The gauge values and chart range: Wrist raise extra values.",
           font=font(24, "SemiBold"), fill=MUTED)
    footer(d)
    return out


# ---------------------------------------------------------------- what's new: the day outlook
NEW = dict(layout="rim", circle=(c_weather("W_PARTLY", "16"), 40), time="14:26", l1=("TUE", "12"), moonAge=13,
           value=("battery", "76"), ramp=(None, 7), l3="DRY 12H+", chart="hr",
           cols=[("I_STEPS", "6420"), ("I_HEART", "72"), ("F_MOUNT", "845")], gauges=((GAUGE_STRESS, 28), (GAUGE_BB, 64)))
def c_day(day, icon, value):
    """The circle's day outlook: the weekday, the weather, one value (as drawCircle)."""
    def f(dc):
        PC.centered(dc, PC.SM, day, 4)
        px = assets.ICONS[icon]
        PC.draw_px(dc, px, PC.CX - len(px[0]) // 2, 16 + (23 - len(px)) // 2)
        PC.centered(dc, PC.SM, value, 40)
    return f


DAY_LADDER = [("TODAY", "No day in front. A time: when it peaks.",
               [("HIGH 24" + DEG + " 16:00", "the warmest hour"), ("RAIN 12MM", "the day's total"), ("7" + DEG + " WARMER", "than yesterday")]),
              ("TOMORROW", "With the day in front.",
               [("WED 5" + DEG + " COLDER", "than today"), ("WED GUST 62", "the strongest gust"),
                ("WED FROST -3" + DEG, "after a day without"), ("WED 7H SUN", "hours of sunshine")])]


def steps(d, items, y, width=540):
    """Orange headings with a few words under each, down the left side."""
    for k, t in items:
        d.text((92, y), k, font=font(30), fill=ORANGE)
        lines = wrap(d, t, font(27, "SemiBold"), width)
        for j, ln in enumerate(lines):
            d.text((92, y + 38 + j * 33), ln, font=font(27, "SemiBold"), fill=WHITE)
        y += 38 + 33 * len(lines) + 18


def whats_new():
    out = gradient((16, 17, 19), (38, 42, 48))
    d = ImageDraw.Draw(out)
    d.text((86, 76), "KNOW YOUR DAY.", font=font(120), fill=WHITE)
    d.text((92, 222), "NEW IN 1.12: ONE LINE FOR WHAT MAKES IT DIFFERENT", font=font(44), fill=ORANGE)
    spec = dict(NEW, time="19:40", l3="WED 5" + DEG + " COLDER", circle=(c_weather("W_CLOUD", "11"), 10), big="DRY 12H+", chart=None, rail=None)
    S, X, Y = 3, 80, 320
    sc = screen(face(spec), S, pad=6)
    out.paste(sc, (X, Y), sc)
    d.rounded_rectangle((X + 6 + 8 * S, Y + 6 + 52 * S, X + 6 + 111 * S, Y + 6 + 71 * S), radius=12, outline=ORANGE, width=5)
    steps(d, (("WHAT IT IS", "The one thing that sets a day apart. Today until 18:00, then tomorrow. Or always one of them."),
              ("WHERE IT GOES", "On line 3, in large letters or in the circle."),
              ("WHAT YOU DO", "New here? Nothing, it is on. Updating? Set Line 3 to Day outlook: auto.")), Y + sc.height + 26)
    y = 316
    for name, sub, rows in DAY_LADDER:
        d.text((700, y), name, font=font(40), fill=ORANGE)
        d.text((700 + d.textlength(name, font=font(40)) + 18, y + 14), sub, font=font(26, "SemiBold"), fill=MUTED)
        y += 58
        for msg, t in rows:
            chip(out, (700, y), msg)
            d.text((1116, y + 12), t, font=font(27, "SemiBold"), fill=WHITE)
            y += 70
        y += 32
    d.text((700, y), "IN THE CIRCLE", font=font(40), fill=ORANGE)
    d.text((700 + d.textlength("IN THE CIRCLE", font=font(40)) + 18, y + 14), "The day, its weather, one number.", font=font(26, "SemiBold"), fill=MUTED)
    for i, c in enumerate((("TUE", "W_RAIN", "12MM"), ("WED", "W_WIND", "62"), ("WED", "W_SUN", "7H"))):
        a = circle_layer((c_day(*c), None)).copy()
        a[~INSIDE] = False
        k = np.kron(a[0:62, 113:177 if a.shape[1] > 176 else 176], np.ones((3, 3), bool))
        rgb = np.zeros(k.shape + (3,), np.uint8); rgb[:] = (10, 11, 12); rgb[k] = (236, 236, 228)
        x, yy_ = 700 + i * 222, y + 64
        m = Image.new("L", (k.shape[1], k.shape[0]), 0)
        ImageDraw.Draw(m).ellipse((0, 0, k.shape[1] - 1, k.shape[0] - 1), fill=255)
        out.paste(Image.fromarray(rgb), (x, yy_), m)
        d.ellipse((x - 2, yy_ - 2, x + k.shape[1] + 1, yy_ + k.shape[0] + 1), outline=ORANGE, width=4)
    footer(d)
    return out


# ---------------------------------------------------------------- how to read it: what each sign means
def tile(out, a, box, xy, W, H, k):
    """The part box of a face at k x, centred on a dark tile of W x H at xy."""
    x0, y0, x1, y1 = box
    b = np.kron(a[y0:y1, x0:x1], np.ones((k, k), bool))
    rgb = np.zeros(b.shape + (3,), np.uint8); rgb[:] = (10, 11, 12); rgb[b] = (236, 236, 228)
    ImageDraw.Draw(out).rounded_rectangle((xy[0], xy[1], xy[0] + W, xy[1] + H), radius=20, fill=(10, 11, 12))
    out.paste(Image.fromarray(rgb), (xy[0] + (W - b.shape[1]) // 2, xy[1] + (H - b.shape[0]) // 2))


BARE = dict(cols=[None, None, None], chart=None)
SIGNS = [("A BOX MEANS NOW", "Act on it. The ~ is a forecast, not measured.", dict(l3="GUST ~72 KMH", warn=True), (13, 52, 109, 71), 3),
         ("DOTS IN THE CIRCLE", "The chance of rain. A full ring is 100%.", {}, (113, 0, 176, 62), 2),
         ("THE LINE", "Solid is gone, dotted is left. Here: the daylight.", dict(rail=(64, False)), (12, 43, 108, 52), 3),
         ("MINUTES FILL UP", "With a value you pick. Solid is reached, dotted is to go.", dict(fill=64, gauges=None, **BARE), (84, 72, 162, 118), 3),
         ("LOW, HIGH, NOW", "The block is today's range, the wide mark is now.", dict(ranges=(("N_THERMO", 8, 40, 28), None), gauges=((9, 0), (9, 0)), **BARE), (0, 72, 18, 137), 2),
         ("TWO DASHES", "No value yet: from the phone, GPS or a sensor.", dict(cols=[("I_HEART", "--"), None, None], gauges=None, chart=None), (70, 116, 106, 146), 3)]


def how_to_read():
    """The signs on the face, and what a wrist raise adds: the fifth store image."""
    out = gradient((16, 17, 19), (38, 42, 48))
    d = ImageDraw.Draw(out)
    d.text((86, 76), "HOW TO READ IT.", font=font(120), fill=WHITE)
    d.text((92, 222), "AND WHAT YOU SEE WHEN YOU RAISE YOUR WRIST", font=font(44), fill=ORANGE)
    S, X, Y = 3, 80, 320
    sc = screen(face(dict(RAISE, rail=(71, True), **{"raise": True})), S, pad=6)
    out.paste(sc, (X, Y), sc)
    def badge(cx, cy, n, r=20):
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=ORANGE, outline=(16, 16, 16), width=4)
        ctext(d, cx, cy - 18, str(n), font(26), WHITE)
    for n_, (px, py) in enumerate(((9, 47), (12, 106), (12, 156)), 1):
        badge(X + 6 + px * S, Y + 6 + py * S, n_)
    y = Y + sc.height + 22
    d.text((92, y), "RAISE YOUR WRIST", font=font(36), fill=ORANGE)
    y += 54
    for n_, t in enumerate(("The seconds run along the line.", "The gauges show their exact value.", "The chart shows its lowest and highest."), 1):
        badge(112, y + 23, n_)
        d.text((146, y + 2), t, font=font(28, "SemiBold"), fill=WHITE)
        y += 48
    for j, ln in enumerate(wrap(d, "Switch on 2 and 3 in the settings: Wrist raise.", font(25, "SemiBold"), 540)):
        d.text((92, y + 8 + j * 31), ln, font=font(25, "SemiBold"), fill=MUTED)
    y += 58
    d.text((92, y), "MAKE IT YOURS", font=font(36), fill=ORANGE)
    for j, ln in enumerate(wrap(d, "In Garmin Connect on your phone, or on the watch: hold MENU, Watch Face, Customize, Settings.", font(27, "SemiBold"), 540)):
        d.text((92, y + 50 + j * 33), ln, font=font(27, "SemiBold"), fill=WHITE)
    for i, (name, t, spec, box, k) in enumerate(SIGNS):
        y = 320 + i * 164
        tile(out, face(dict(NEW, **spec)), box, (700, y), 300, 148, k)
        d.text((1024, y + 8), name, font=font(34), fill=ORANGE)
        for j, ln in enumerate(wrap(d, t, font(27, "SemiBold"), 346)):
            d.text((1024, y + 54 + j * 32), ln, font=font(27, "SemiBold"), fill=WHITE)
    footer(d)
    return out


def c_prayer(t, name, left):
    def f(dc):                                         # as drawCircle: the time, its name, the time left
        for text, y in ((t, 10), (name, 25), (left, 43)):
            dc.text(145 - dc.text_w(PC.SM, text) // 2, y, PC.SM, text)
    return f


# ---------------------------------------------------------------- prayer times (times worked out by the face for 22 Dec 2026)
PRAYERS = [("MUSLIM", "12 methods. The next prayer, the time left, and the Hijri date.", "13:08", "14:50", "ASR", "-1H42", "13 RAJAB"),
           ("IN ARABIC OR HEBREW", "The same times and dates, in their own script.", "13:08", "14:50", word("asr"), "-1H42", word("rajab") + " 13"),
           ("JEWISH", "Dawn, Shema, midday, candles, sunset, nightfall and the Hebrew date.", "16:14", "16:40", "SUNSET", "-26M", "12 TEVET"),
           ("CATHOLIC", "The Angelus at 6, 12 and 18. Regina Caeli in Easter time.", "11:34", "12:00", "ANGELUS", "-26M", "DRY 12H+"),
           ("HINDU", "Brahma Muhurta, sunrise, Rahu Kaal and sunset.", "14:24", "14:54", "RAHU", "-30M", "DRY 12H+"),
           ("ORTHODOX", "Whether today is a fast day, in the new or the old calendar.", "10:20", "TODAY", "FAST DAY", "", "DRY 12H+")]


def prayer_times():
    out = gradient((16, 17, 19), (38, 42, 48))
    d = ImageDraw.Draw(out)
    d.text((86, 90), "PRAYER TIMES.", font=font(104), fill=WHITE)
    d.text((92, 222), "Off until you choose a tradition. Worked out on the watch, no phone needed. Beta.", font=font(36, "SemiBold"), fill=MUTED)
    for i, (name, t, clock, at, what, left, l3) in enumerate(PRAYERS):
        a = face(dict(NEW, time=clock, circle=(c_prayer(at, what, left), None), l3=l3, l1=("TUE", "22"), chart=None))
        x, y = 62 + (i % 3) * 446, 300 + (i // 3) * 440
        b = np.kron(a[4:118, :], np.ones((2, 2), bool))
        rgb = np.zeros(b.shape + (3,), np.uint8); rgb[:] = (10, 11, 12); rgb[b] = (236, 236, 228)
        d.rounded_rectangle((x, y, x + 424, y + 256), radius=22, fill=(10, 11, 12))
        out.paste(Image.fromarray(rgb), (x + 36, y + 14))
        cx, cy, q = x + 36 + 145 * 2, y + 14 + 27 * 2, 63
        d.arc((cx - q, cy - q, cx + q, cy + q), 0, 360, fill=ORANGE, width=3)
        d.text((x + 4, y + 268), name, font=font(34), fill=ORANGE)
        for j, ln in enumerate(wrap(d, t, font(26, "SemiBold"), 414)):
            d.text((x + 4, y + 312 + j * 31), ln, font=font(26, "SemiBold"), fill=WHITE)
    d.text((92, 1200), "Choose it under Prayer times, then set the Circle, Line 3 or Big text to \"Prayer times\".", font=font(30), fill=WHITE)
    d.text((92, 1246), "For orientation: your local timetable goes first.", font=font(30, "SemiBold"), fill=MUTED)
    footer(d)
    return out


# ---------------------------------------------------------------- first steps with the weather
STEPS = [("KEEP YOUR PHONE NEAR", "The forecast comes through Garmin Connect on your phone, over Bluetooth."),
         ("GIVE IT A POSITION", "Start an outdoor GPS activity for a minute. Once is enough."),
         ("WAIT FOR THE FIRST UPDATE", "It comes by itself, every 30 minutes unless you change it. Until then you see Garmin's weather.")]
CODES = [("NO GPS", "No position yet. Do step 2."), ("NO DATA", "No forecast yet. Wait for the next update."),
         ("ERR-104", "No phone. Check Bluetooth and Garmin Connect."), ("ERR-2, -300", "No answer in time. It tries again."),
         ("ERR429, 5xx", "Open-Meteo is busy. It tries again.")]


def weather_help():
    out = gradient((236, 234, 228), (214, 210, 202))
    d = ImageDraw.Draw(out)
    d.text((86, 90), "WEATHER, STEP BY STEP.", font=font(104), fill=INK)
    d.text((92, 222), "Free, no account, no key. Forecast by Open-Meteo.", font=font(38, "SemiBold"), fill=(92, 92, 90))
    y = 320
    for i, (k, t) in enumerate(STEPS):
        d.ellipse((92, y, 160, y + 68), fill=ORANGE)
        ctext(d, 126, y + 7, str(i + 1), font(46), WHITE)
        d.text((186, y - 4), k, font=font(40), fill=INK)
        lines = wrap(d, t, font(28, "SemiBold"), 620)
        for j, ln in enumerate(lines):
            d.text((186, y + 46 + j * 34), ln, font=font(28, "SemiBold"), fill=(92, 92, 90))
        y += 160
    sc = screen(face(dict(NEW, circle="Next 3 hours", l3="RAIN IN 30M", cols=[(("ARROW", 270), "18"), ("N_UMBRELLA", "70%"), ("N_UV", "3")],
                          ranges=(("N_THERMO", 8, 40, 28), ("N_GUST", 0, 38, 11)))), 2, pad=6)
    out.paste(sc, (1440 - sc.width - 80, 330), sc)
    d.text((92, 830), "IF THE CIRCLE SHOWS", font=font(40), fill=ORANGE)
    for i, (k, t) in enumerate(CODES):
        yy2 = 896 + i * 66
        d.rounded_rectangle((92, yy2, 392, yy2 + 52), radius=10, fill=(16, 17, 18))
        ctext(d, 242, yy2 + 5, k, font(34), (236, 236, 228))
        d.text((420, yy2 + 8), t, font=font(30, "SemiBold"), fill=INK)
    d.text((92, 1252), "Not listed here? Send me the number.", font=font(28, "SemiBold"), fill=(92, 92, 90))
    footer(d, dark=False)
    return out


# ---------------------------------------------------------------- your way, and all of it free
def c_heart(bpm):
    def f(dc):
        px = assets.ICONS["I_HEART"]
        PC.draw_px(dc, px, PC.CX - 5, 8)
        PC.centered(dc, PC.BIG, bpm, 21)
        PC.centered(dc, PC.SM, "BPM", 45)
    return f


def variety():
    """Six faces from the same app: (name, face)."""
    day = dict(NEW, time="16:05", l3="5" + DEG + " COLDER", big="GUST ~72 KMH", bigwarn=True, chart=None, rail=(80, False))
    run = dict(layout="rim", circle=(c_heart("148"), 78), time="18:27", l1=("THU", "14"), moonAge=4, icon="moon", value=("I_BOLT", "41"), ramp=(None, 3),
               l3="LIGHT 48M", fill=82, rail=(90, False), gauges=((GAUGE_BB, 41), (GAUGE_BB, 41)),
               ranges=(("I_HEART", 2, 44, 38), ("G_STRESS", 4, 30, 21)), cols=[("I_STEPS", "9840"), ("F_FLAME", "2310"), ("N_RECOVER", "18H")], chart="hr")
    pray = dict(layout="rim", circle=(c_prayer("14:50", "ASR", "-1H42"), None), time="13:08", l1=("TUE", "22"), moonAge=13, value=("battery", "76"), ramp=(None, 7),
                l3="13 RAJAB", rail=(55, False), gauges=((GAUGE_STRESS, 30), (GAUGE_BB, 72)), gaugeStyle=0, light=True,
                cols=[("I_STEPS", "5210"), ("I_HEART", "68"), ("N_THERMO", "17" + DEG)], big="ASR 14:50")
    return [("EVERY DAY", day), ("MOUNTAINS", ALPINE), ("SUMMER", SUNNY), ("TRAINING", run), ("PRAYER TIMES", pray), ("WINTER NIGHTS", NIGHT)]


def options_free():
    out = gradient((236, 234, 228), (214, 210, 202))
    d = ImageDraw.Draw(out)
    d.text((86, 52), f"{OPTIONS} OPTIONS.", font=font(112), fill=INK)
    d.text((86, 160), "ALL OF THEM FREE.", font=font(112), fill=ORANGE)
    d.text((92, 300), "Six faces, one app. Make your own: every part can change.", font=font(36, "SemiBold"), fill=(92, 92, 90))
    for i, (name, spec) in enumerate(variety()):
        sc = screen(face(spec), 2, pad=4, light=spec.get("light", False))
        x, y = 104 + (i % 3) * 432, 366 + (i // 3) * 432
        out.paste(sc, (x, y), sc)
        ctext(d, x + sc.width // 2, y + sc.height + 6, name, font(30), INK)
    for i, k in enumerate(["NO ACCOUNT", "NO UNLOCK CODE", "NO ADS", "NO WEATHER KEY"]):
        x, y = 92 + [0, 300, 662, 890][i], 1248
        d.rounded_rectangle((x, y, x + 40, y + 40), radius=8, fill=ORANGE)
        d.line((x + 9, y + 20, x + 17, y + 30, x + 31, y + 10), fill=WHITE, width=5)
        d.text((x + 54, y - 5), k, font=font(36), fill=INK)
    footer(d, dark=False)
    return out


# ---------------------------------------------------------------- the five store images: context, layout (+ whats_new, options_free, prayer_times)
def chip(out, xy, text, warn=False, k=3, W=396):
    """A Context message as the watch draws it, k screen px per pixel, on a dark strip of width W."""
    dc = Dc()
    w = dc.text_w(PC.SM, text)
    dc.text(4, 4, PC.SM, text)
    if warn:
        dc.invert(2, 3, w + 4, 15)
    a = (np.asarray(dc.im.convert("L")) > 0)[1:20, 0:w + 8]
    b = np.kron(a, np.ones((k, k), bool))
    rgb = np.zeros(b.shape + (3,), np.uint8); rgb[:] = (10, 11, 12); rgb[b] = (236, 236, 228)
    ImageDraw.Draw(out).rounded_rectangle((xy[0], xy[1], xy[0] + W, xy[1] + 19 * k), radius=12, fill=(10, 11, 12))
    out.paste(Image.fromarray(rgb), (xy[0] + 8, xy[1]))


LADDER = [("ACT NOW", "In a box: this needs you now.", True,
           [("GUST ~72 KMH", "strong gusts within the hour"), ("TSTORM ~16:00", "a storm within the hour"), ("FREEZING RAIN", "ice on roads and trails")]),
          ("PLAN AHEAD", "Plain text: good to know, no rush.", False,
           [("RAIN IN 30M", "when the rain starts"), ("DRY IN 25M", "or when it stops"), ("LIGHT 25M", "daylight left today"),
            ("SNOW >1800 M", "the snow line is near you")]),
          ("ALL GOOD", "Nothing to worry about.", False, [("DRY 12H+", "no rain for 12 hours"), ("WED 5" + DEG + " WARMER", "what tomorrow brings")])]


def context():
    out = gradient((16, 17, 19), (38, 42, 48))
    d = ImageDraw.Draw(out)
    d.text((86, 76), "CONTEXT.", font=font(120), fill=WHITE)
    d.text((92, 222), "ONE LINE THAT TELLS YOU WHAT MATTERS NEXT", font=font(44), fill=ORANGE)
    spec = dict(NEW, time="11:20", l3="RAIN IN 30M", ramp=("N_UMBRELLA", 7), rail=(38, False),
                cols=[(("ARROW", 270), "18"), ("N_UMBRELLA", "70%"), ("N_THERMO", "11" + DEG)], chart="pressure")
    S = 3
    sc = screen(face(spec), S, pad=6)
    X, Y = 80, 320
    out.paste(sc, (X, Y), sc)
    d.rounded_rectangle((X + 6 + 8 * S, Y + 6 + 52 * S, X + 6 + 110 * S, Y + 6 + 71 * S), radius=12, outline=ORANGE, width=5)
    y = Y + sc.height + 26
    for k, t in (("WHAT IT IS", "One line on the face: in large letters, or on line 3."),
                 ("WHAT IT DOES", "It checks rain, storms, wind, ice, snow, heat, cold, air, daylight and air pressure, and shows only the most important message."),
                 ("WHAT YOU DO", "Nothing. It is on from the start.")):
        d.text((92, y), k, font=font(30), fill=ORANGE)
        lines = wrap(d, t, font(27, "SemiBold"), 540)
        for j, ln in enumerate(lines):
            d.text((92, y + 38 + j * 33), ln, font=font(27, "SemiBold"), fill=WHITE)
        y += 38 + 33 * len(lines) + 18
    y = 316
    for name, sub, warn, rows in LADDER:
        d.text((700, y), name, font=font(40), fill=ORANGE)
        d.text((700 + d.textlength(name, font=font(40)) + 18, y + 14), sub, font=font(26, "SemiBold"), fill=MUTED)
        y += 58
        for msg, t in rows:
            chip(out, (700, y), msg, warn)
            for j, ln in enumerate(wrap(d, t, font(27, "SemiBold"), 250)):
                d.text((1116, y + (12 if d.textlength(t, font=font(27, "SemiBold")) <= 250 else -4) + j * 31), ln, font=font(27, "SemiBold"), fill=WHITE)
            y += 70
        y += 32
    for j, ln in enumerate(["The ~ means forecast, not measured.", "Falling air pressure is noticed without a phone too."]):
        d.text((700, 1196 + j * 38), ln, font=font(27, "SemiBold"), fill=MUTED)
    footer(d)
    return out


ZONES = [((11, 17), None, "LINE 1", "An icon and the date, or one of {l1} readings."),
         ((11, 35), None, "LINE 2", "A number and its small bar, both yours to choose."),
         ((108, 47), None, "THE LINE", "Solid is gone, dotted is left: daylight, the day, or seconds."),
         ((11, 60), None, "LINE 3", "The day outlook, Context, or any of {l3} readings."),
         ((115, 10), (126, 14), "CIRCLE", "{ci} views. In the weather view, the dots show the chance of rain."),
         ((102, 66), None, "TIME", "The minutes can fill up with a value: solid is reached, dotted is to go."),
         ((13, 146), (6, 130), "LEFT GAUGE", "Here low, high and now: the block is today's range, the mark is now."),
         ((164, 146), (171, 130), "RIGHT GAUGE", "Here a simple bar. {ga} readings on either side."),
         ((64, 121), None, "COLUMNS", "Three numbers, {co} readings each."),
         ((144, 168), (138, 163), "CHART", "8 histories over 1, 3 or 4 hours, or one message in large letters.")]


def layout():
    out = gradient((16, 17, 19), (38, 42, 48))
    d = ImageDraw.Draw(out)
    d.text((86, 76), "FIND YOUR WAY.", font=font(120), fill=WHITE)
    d.text((92, 222), "EVERY NUMBERED PART IS YOURS TO CHANGE", font=font(44), fill=ORANGE)
    spec = dict(NEW, time="14:26", l3="RAIN IN 3H", rail=(64, False), fill=64, circle=(c_weather("W_PARTLY", "9"), 40),
                ranges=(("N_THERMO", 8, 40, 28), None), chart="pressure")
    S, PX, PY = 4, 60, 310
    a = face(spec)
    sc = screen(a, S, pad=0)
    out.paste(sc, (PX, PY), sc)
    cnt = dict(l1=n("Line 1 text") - 1, l3=n("Line 3"), ci=n("Circle shows"), ga=n("Left gauge"), co=n("Column 1"))
    LX, ly = 810, 306
    for num, ((bx, by), target, title, t) in enumerate(ZONES, 1):
        ax, ay = PX + bx * S, PY + by * S
        if target:
            tx, ty = PX + target[0] * S, PY + target[1] * S
            d.line((ax, ay, tx, ty), fill=ORANGE, width=4)
        d.ellipse((ax - 20, ay - 20, ax + 20, ay + 20), fill=ORANGE, outline=(16, 16, 16), width=4)
        ctext(d, ax, ay - 18, str(num), font(26), WHITE)
        d.ellipse((LX, ly + 2, LX + 42, ly + 44), fill=ORANGE)
        ctext(d, LX + 21, ly + 4, str(num), font(28), WHITE)
        d.text((LX + 58, ly - 2), title, font=font(33), fill=WHITE)
        lines = wrap(d, t.format(**cnt), font(26, "SemiBold"), 1440 - LX - 58 - 46)
        for j, ln in enumerate(lines):
            d.text((LX + 58, ly + 38 + j * 30), ln, font=font(26, "SemiBold"), fill=MUTED)
        ly += 38 + 30 * len(lines) + 12
    # the other layout: only the lower part changes
    b = face(dict(layout="rows", time="14:26", l1=("TUE", "12"), moonAge=13, value=("battery", "76"), ramp=(None, 7), l3="", circle=(c_weather("W_PARTLY", "9"), 40),
                  rows=[("I_STEPS", "8432", 84, False), ("I_RUN", "96", 64, False), ("I_HEART", "92", 1, True)], gauges=None))[119:167, 24:152]
    k = np.kron(b, np.ones((2, 2), bool))
    rgb = np.zeros(k.shape + (3,), np.uint8); rgb[:] = (10, 11, 12); rgb[k] = (236, 236, 228)
    d.rounded_rectangle((PX + 10, 1050, PX + 10 + k.shape[1] + 32, 1050 + k.shape[0] + 28), radius=18, fill=(10, 11, 12))
    out.paste(Image.fromarray(rgb), (PX + 26, 1064))
    x = PX + k.shape[1] + 72
    d.text((x, 1048), "OR ROWS", font=font(36), fill=ORANGE)
    for j, ln in enumerate(wrap(d, "Prefer progress bars? The Rows layout shows three of them instead of 9 and 10.", font(26, "SemiBold"), 380)):
        d.text((x, 1092 + j * 31), ln, font=font(26, "SemiBold"), fill=WHITE)
    d.text((92, 1226), "Set it in Garmin Connect or on the watch.", font=font(30), fill=WHITE)
    d.text((92, 1266), "Raise your wrist to see the exact gauge values.", font=font(28, "SemiBold"), fill=MUTED)
    footer(d)
    return out


# ---------------------------------------------------------------- gentle on the battery
BATTERY_FACTS = [("1 REDRAW A MINUTE", "At rest the face does not tick every second. Seconds show only after a wrist raise."),
                 ("WEATHER EVERY 30 MIN", "The default for new installs. Choose 5 to 60 minutes."),
                 ("NO GPS SWITCHED ON", "It uses the last position the watch already has."),
                 ("SUN TIMES ON THE WATCH", "Calculated on the watch itself, no internet needed.")]


def battery():
    out = gradient((16, 17, 19), (38, 42, 48))
    d = ImageDraw.Draw(out)
    d.text((86, 90), "GENTLE ON", font=font(120), fill=WHITE)
    d.text((86, 218), "THE BATTERY.", font=font(120), fill=ORANGE)
    sc = screen(face(dict(HERO, gauges=((2, 76), (3, 64)))), 2, pad=4)
    out.paste(sc, (1440 - sc.width - 80, 420), sc)
    y = 420
    for k, t in BATTERY_FACTS:
        d.rectangle((92, y + 8, 100, y + 44), fill=ORANGE)
        d.text((122, y), k, font=font(40), fill=WHITE)
        for j, ln in enumerate(wrap(d, t, font(27, "SemiBold"), 760)):
            d.text((122, y + 52 + j * 32), ln, font=font(27, "SemiBold"), fill=MUTED)
        y += 170
    d.text((92, 1180), "Made for the Instinct 3 Solar: the line 2 bar and gauges can show your solar intake.",
           font=font(27, "SemiBold"), fill=MUTED)
    footer(d)
    return out

if __name__ == "__main__":
    jobs = [("hero-1440x720.png", hero), ("context.png", context), ("layout.png", layout), ("context-day.png", context_day), ("whats-new.png", whats_new),
            ("how-to-read.png", how_to_read), ("anatomy-chart.png", lambda: anatomy("rim")),
            ("anatomy-rows.png", lambda: anatomy("rows")), ("pick-a-start.png", pick_a_start),
            ("weather-help.png", weather_help), ("prayer-times.png", prayer_times), ("raise-your-wrist.png", raise_wrist),
            ("options-free.png", options_free), ("two-themes.png", two_themes), ("battery.png", battery)]
    for name, fn in jobs:
        print(f"{name:24s} {save(fn(), name) / 1024:7.1f} KB")
    app_icon().save(os.path.join(OUT, "app-icon-125.png"), optimize=True)
    print("app-icon-125.png; options in total:", options_total())
