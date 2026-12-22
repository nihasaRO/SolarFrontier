"""The Connect IQ Store images (1.10 look): hero, a day with Context, two themes, your way, the adventure
collage, an anatomy image per layout, and the 125 px app icon. The cover is made by store_covers_topo.py.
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
        PC.O.draw_moon(dc, PC.CX, PC.CY - 5, 12, age)
        PC.centered(dc, PC.SM, pct, 45, hang_last=1)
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
OPTIONS = 720   # as in the store description (store/STORE.md)
SLOTS = 17   # line 1 icon + text, line 2 number + bar, the rail, line 3, circle, 2 gauges, 3 columns, chart / big text, 3 rows


def options_total():
    keys = ["Line 1 icon", "Line 1 text", "Date format", "Line 2 number", "Line 2 bar", "Line 3", "Circle shows",
            "Left gauge", "Right gauge", "Column 1", "Column 2", "Column 3", "Chart shows", "Big text shows",
            "Row 1", "Row 2", "Row 3", "Rail shows", "Layout", "Theme", "Minutes style", "Colon style", "Gauge style",
            "Wrist raise extras", "Time format"]
    return sum(len(T["o"][T["t"].index(k)]) for k in keys)


def your_way():
    out = gradient((236, 234, 228), (214, 210, 202))
    d = ImageDraw.Draw(out)
    d.text((86, 110), f"{OPTIONS} OPTIONS.", font=font(130), fill=INK)
    d.text((86, 236), "YOUR WAY.", font=font(130), fill=ORANGE)
    d.text((92, 404), f"{SLOTS} slots, two layouts. Show what you use, switch off the rest.", font=font(38, "SemiBold"), fill=(92, 92, 90))
    for spec, (x, y) in ((ALPINE, (150, 480)), (SUNNY, (540, 530)), (NIGHT, (930, 480))):
        sc = screen(face(spec), 2, pad=4, light=spec.get("light", False))
        out.paste(sc, (x, y), sc)
    stats = [(n("Circle shows"), "CIRCLE VIEWS"), (n("Line 3"), "LINE 3 READINGS"), (n("Column 1"), "COLUMN READINGS"),
             (n("Left gauge"), "GAUGE READINGS"), (n("Row 1"), "ROW READINGS"), (8, "HISTORY CHARTS")]
    for i, (num, label) in enumerate(stats):
        x, y = 108 + (i % 3) * 420, 1010 + (i // 3) * 150
        d.text((x, y), str(num), font=font(96), fill=ORANGE)
        d.text((x + d.textlength(str(num), font=font(96)) + 22, y + 44), label, font=font(32), fill=INK)
    footer(d, dark=False)
    return out


# ---------------------------------------------------------------- adventure collage (4 scenes, 720 each)
SCENES = [
    dict(name="ALPINE", tag="Altitude, freezing level and wind, at a glance.", colors=((18, 26, 34), (58, 80, 100)),
         notes=[("0" + DEG + " AT 2400 M", "freezing level from the forecast"), ("FORCE 5", "the wind on the Beaufort scale"),
                ("ALTITUDE CHART", "834 m of climb over the last 4 hours")], spec=ALPINE),
    dict(name="RAIN", tag="When it starts, in big type, before you get wet.", colors=((14, 22, 32), (44, 64, 82)),
         notes=[("RAIN IN 30M", "Context counts down to the rain"), ("NEXT 3 HOURS", "temperature, sky and rain chance"),
                ("70% \u00b7 93%", "rain chance and humidity, side by side")],
         spec=dict(layout="rim", circle="Next 3 hours", time="11:20", l1=("06.10", None), moonAge=7.4,
                   value=("I_BOLT", "54"), ramp=("N_UMBRELLA", 7), l3=("wind", 270, "15 KMH"),
                   cols=[("N_UMBRELLA", "70%"), ("F_DROP", "93%"), (("ARROW", 270), "15")],
                   gauges=((GAUGE_HUM, 93), (GAUGE_RAIN, 70)), big="RAIN IN 30M")),
    dict(name="SUN", tag="UV, daylight and solar charge, readable in full sun.", colors=((58, 36, 14), (160, 104, 42)),
         notes=[("UV 9 HIGH", "Context: time for sun protection"), ("ROWS + LIGHT", "progress rows, dark on light"),
                ("THE RAIL", "daylight gone, under the battery")], spec=SUNNY),
    dict(name="NIGHT", tag="Moon, first light and snow on the way.", colors=((8, 10, 22), (30, 34, 74)),
         notes=[("SNOW IN 2H", "when the snow should start"), ("FIRST 7:16", "first light for an early start"),
                ("MOON 94%", "phase and how much of it is lit")], spec=NIGHT),
]


def scene(i, sc):
    out = bands(*sc["colors"], (720, 720), seed=30 + i)
    d = ImageDraw.Draw(out)
    d.text((44, 40), f"{i + 1} / 4", font=font(18, "SemiBold"), fill=ORANGE)
    d.text((40, 66), sc["name"], font=font(72), fill=WHITE)
    d.text((46, 152), sc["tag"], font=font(23, "SemiBold"), fill=MUTED)
    s = screen(face(sc["spec"]), 2, pad=4, light=sc["spec"].get("light", False))
    out.paste(s, ((720 - s.width) // 2, 196), s)
    for (k, t), x in zip(sc["notes"], (44, 268, 492)):
        d.ellipse((x, 622, x + 8, 630), fill=ORANGE)
        d.text((x + 16, 614), k, font=font(19), fill=WHITE)
        for j, ln in enumerate(wrap(d, t, font(14, "SemiBold"), 190)):
            d.text((x + 16, 640 + j * 17), ln, font=font(14, "SemiBold"), fill=MUTED)
    return out


def collage():
    out = Image.new("RGB", (1440, 1440))
    for i, sc in enumerate(SCENES):
        out.paste(scene(i, sc), ((i % 2) * 720, (i // 2) * 720))
    return out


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
             (5, (105, 70), None, "TIME", "12 or 24 h, 3 colon and 4 minute styles"),
             (6, (11, 150), (5, 128), "SIDE GAUGES", f"Left and right, {n('Left gauge')} readings each, as a bar or blocks")]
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
          cols=[("N_GUST", "4"), ("N_FREEZE", "2400"), ("F_MOUNT", "1840")], gauges=((GAUGE_BB, 72), (GAUGE_DAY, 80)),
          series=[1120 + 720 * (i / 53.0) ** 1.2 + 18 * math.sin(i / 2.5) for i in range(54)]),
     [("Line 3", "Context"), ("Columns", "Wind force (Bft), Freezing lvl, Altitude"), ("Chart shows", "Altitude, 4 h"),
      ("Side gauges", "Body Battery, Daylight left")]),
    ("RUNNER", "Rows layout",
     dict(layout="rows", circle=(PC.m_bb_ring, 64), time="18:42", l1=("WED", "09"), moonAge=1.0,
          value=("I_HEART", "62"), ramp=("I_RUN", 6), l3="DRY 12H+",
          rows=[("I_STEPS", "9204", 92, False), ("I_RUN", "96", 64, False), ("I_HEART", "62", 1, True)],
          gauges=((GAUGE_STRESS, 28), (GAUGE_BB, 64))),
     [("Rows", "Steps vs goal, Intensity min/week, Heart rate zone"), ("Line 2 number", "Heart rate bpm"),
      ("Line 3", "Rain / dry change"), ("Circle shows", "Body Battery")]),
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


# ---------------------------------------------------------------- free, all of it
FREE_POINTS = [("NO ACCOUNT", "Nothing to sign up for."), ("NO UNLOCK", "No trial, no code, no payment."),
               ("NO ADS", "Just the face."), ("ALL 720 OPTIONS", "Every setting, from day one."),
               ("NO WEATHER KEY", "Open-Meteo needs no key; Garmin weather works too.")]


def free():
    out = gradient((236, 234, 228), (214, 210, 202))
    d = ImageDraw.Draw(out)
    d.text((86, 110), "FREE.", font=font(150), fill=INK)
    d.text((86, 254), "ALL OF IT.", font=font(150), fill=ORANGE)
    sc = screen(face(HERO), 3, pad=6)
    out.paste(sc, (1440 - sc.width - 70, 470), sc)
    y = 500
    for k, t in FREE_POINTS:
        d.rounded_rectangle((92, y + 6, 128, y + 42), radius=8, fill=ORANGE)
        d.line((100, y + 24, 108, y + 33, 121, y + 15), fill=WHITE, width=5)
        d.text((150, y), k, font=font(40), fill=INK)
        for j, ln in enumerate(wrap(d, t, font(27, "SemiBold"), 520)):
            d.text((150, y + 50 + j * 32), ln, font=font(27, "SemiBold"), fill=(92, 92, 90))
        y += 150
    footer(d, dark=False)
    return out


# ---------------------------------------------------------------- what's new: prayer times
def c_prayer(t, name, left):
    def f(dc):                                         # as drawCircle: the time, its name, the time left
        for text, y in ((t, 10), (name, 25), (left, 43)):
            dc.text(145 - dc.text_w(PC.SM, text) // 2, y, PC.SM, text)
    return f


NEW_TOP = dict(layout="rim", circle=(c_weather("W_PARTLY", "16"), 40), time="16:23", l1=("TUE", "22"), moonAge=13,
               value=("battery", "76"), ramp=(None, 7), l3="", cols=[None, None, None], gauges=None)
NEW_VIEWS = [("THE NEXT TIME, IN THE CIRCLE", "With the time left. Off until you choose a tradition.",
              dict(circle=(c_prayer("18:05", "MAGHRIB", "-1H42"), None), l3="DRY 12H+"), (111, 0, 175, 62)),
             ("OR ON LINE 3, OR IN BIG TEXT", "A countdown in the last hour.", dict(l3="ANGELUS -26M"), (10, 52, 108, 69)),
             ("RELIGIOUS DATE", "Hijri or Hebrew date, or Orthodox fast days.", dict(l3="12 TEVET"), (10, 52, 108, 69)),
             ("ALSO NEW: RECOVERY TIME", "Plus nautical dawn and dusk, and your position.", dict(l3="RECOVERY 18H"), (10, 52, 108, 69))]


def whats_new():
    out = gradient((16, 17, 19), (38, 42, 48))
    d = ImageDraw.Draw(out)
    d.text((92, 84), "NEW IN 1.10 (BETA FEATURE)", font=font(34), fill=ORANGE)
    d.text((86, 124), "PRAYER TIMES.", font=font(120), fill=WHITE)
    d.text((92, 270), "Catholic, Hindu, Jewish, Muslim or Orthodox. Calculated on the watch.", font=font(36, "SemiBold"), fill=MUTED)
    S = 3
    for i, (name, t, spec, (x0, y0, x1, y1)) in enumerate(NEW_VIEWS):
        a = face(dict(NEW_TOP, **spec))[0:71, :]
        h, w = a.shape
        x, y = 70 + (i % 2) * 670, 360 + (i // 2) * 480
        d.rounded_rectangle((x, y, x + 630, y + h * S + 40), radius=26, fill=(10, 11, 12))
        big = np.kron(a, np.ones((S, S), bool))
        rgb = np.zeros(big.shape + (3,), np.uint8); rgb[:] = (10, 11, 12); rgb[big] = (236, 236, 228)
        ox, oy = x + (630 - w * S) // 2, y + 20
        out.paste(Image.fromarray(rgb), (ox, oy))
        d.rounded_rectangle((ox + x0 * S, oy + y0 * S, ox + x1 * S, oy + y1 * S), radius=10, outline=ORANGE, width=3)
        d.text((x + 4, y + h * S + 64), name, font=font(34), fill=ORANGE if i == 0 else WHITE)
        for j, ln in enumerate(wrap(d, t, font(26, "SemiBold"), 620)):
            d.text((x + 4, y + h * S + 108 + j * 30), ln, font=font(26, "SemiBold"), fill=MUTED)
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
    jobs = [("hero-1440x720.png", hero), ("context-day.png", context_day), ("two-themes.png", two_themes),
            ("your-way.png", your_way), ("adventure-collage.png", collage),
            ("anatomy-chart.png", lambda: anatomy("rim")), ("anatomy-rows.png", lambda: anatomy("rows")),
            ("pick-a-start.png", pick_a_start), ("raise-your-wrist.png", raise_wrist), ("free.png", free),
            ("whats-new.png", whats_new), ("battery.png", battery)]
    for name, fn in jobs:
        print(f"{name:24s} {save(fn(), name) / 1024:7.1f} KB")
    app_icon().save(os.path.join(OUT, "app-icon-125.png"), optimize=True)
    print("app-icon-125.png; options in total:", options_total())
