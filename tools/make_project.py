"""Rim face: regenerates fonts (incl. the 15 px data font), the icon font, source/Ic.mc and the
JSON resources (rim gauge geometry with piece counts, settings-menu text).
Put SairaSemiCondensed-Bold.ttf and -ExtraBold.ttf in tools/fonts/ (or set SAIRA_FONT_DIR), then run:
    python3 tools/make_project.py
"""
import os, sys, json, re
from xml.sax.saxutils import escape
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import assets
from PIL import Image

TOOLS = os.path.dirname(os.path.abspath(__file__))
PROJ = os.path.dirname(TOOLS)
fonts = assets.all_fonts()
fdir = os.path.join(PROJ, "resources", "fonts")
PAGES = ("med", "mid", "data", "tiny", "time")            # page k: characters 20480 + 256 * k + code (glyphs() in the view)
paged = lambda key, k: {chr(20480 + 256 * k + ord(ch)): g for ch, g in fonts[key]["glyphs"].items()}
# One font for nearly everything: every font resource costs the face 0.3 kB of memory and more, a glyph costs none.
one = dict(fonts["small"]["glyphs"])
assert max(map(ord, one)) < 192
one.update(assets.icon_glyphs())
for k, key in enumerate(PAGES):
    one.update(paged(key, k))
# The Arabic and Hebrew names of times and months (tools/arabic, tools/hebrew): one 16 px high image per word, characters 21888 + k. Their
# baseline (row 11) is the small text's; in big text they stand on that font's baseline.
WORDS = ["fajr", "shuruq", "dhuhr", "jumuah", "asr", "maghrib", "isha", "muharram", "safar", "rabi-1", "rabi-2", "jumada-1",
         "jumada-2", "rajab", "shaban", "ramadan", "shawwal", "dhul-qida", "dhul-hijja"]
HEBREW = ["alot", "zericha", "shema", "chatzot", "nerot", "shkia", "layla", "tishrei", "cheshvan", "kislev", "tevet",
          "shevat", "adar-1", "adar-2", "nisan", "iyar", "sivan", "tammuz", "av", "elul", "adar"]
low = lambda f: max(yo + g.size[1] for g, xo, yo, adv in (f["glyphs"][c] for c in "HT17"))     # the row under the capitals
for k, w in enumerate(WORDS + HEBREW):
    im = Image.open(os.path.join(TOOLS, "arabic" if k < 19 else "hebrew", w + ".png")).convert("L").point(lambda p: 255 if p < 128 else 0)
    assert im.size[1] == 16 and im.size[0] <= (50 if k % 19 < 7 and k < 26 else 72), (w, im.size)
    one[chr(21888 + k)] = (im, 0, low(fonts["small"]) - 11, im.size[0] + 1)
    fonts["big"]["glyphs"][chr(21888 + k)] = (im, 0, low(fonts["big"]) - 11, im.size[0] + 1)
fonts["big"]["line"] = max(fonts["big"]["line"], low(fonts["big"]) - 11 + 16)
print("Arabic and Hebrew words: row", low(fonts["small"]) - 11, "in the small text,", low(fonts["big"]) - 11, "in big text")
# every text written in the view must have its characters (a missing one shows as a box on the watch)
_src = open(os.path.join(PROJ, "source", "SolarFrontierView.mc")).read()
_src = re.sub(r"//[^\n\"]*$", "", _src, flags=re.M)
for lit in set(re.findall(r'"((?:[^"\\\n]|\\.)*)"', _src)):
    lit = re.sub(r"\\u([0-9a-fA-F]{4})", lambda m: chr(int(m[1], 16)), lit)
    if lit == "," or lit.startswith("%") or re.search("[a-z]", lit):
        continue                                             # a separator, a number format, a storage key
    for f in (one, fonts["big"]["glyphs"]):
        assert all(ch in f for ch in lit), "not in the font: %r in %r" % ([ch for ch in lit if ch not in f], lit)
for old in os.listdir(fdir):
    os.remove(os.path.join(fdir, old))
# a Modified Version of Saira Semi Condensed (OFL): it may not use the Reserved Font Name "Saira"
# The watch cuts glyphs off at the font's line height, so the shared font has the time digits' height (41 of 42 rows).
one = {"base": fonts["time"]["base"], "line": fonts["time"]["line"], "glyphs": dict(sorted(one.items()))}
assert all(g is None or yo + g.size[1] <= one["line"] for g, xo, yo, adv in one["glyphs"].values())
for f, name in ((one, "small"), (fonts["big"], "big"),
                (dict(fonts["timeo"], glyphs=paged("timeo", 4)), "time_outline")):
    assets.write_bmfont(f, name, fdir, "Solar Frontier Pixel " + name)
# which icon goes with which option (None = no icon); index = option index
ICON_TABLES = {
    "ROW": ["I_STEPS", "I_RUN", "I_HEART", "I_BOLT", "F_ZIG", "F_STAIRS", "F_BATT", "G_SOLAR", "G_MOVE", "I_SUNHZ", None,
            "F_DROP", "N_UMBRELLA", "N_CLOUD", "N_MOON", "N_UV", "I_RUN", "N_AIR"],
    "RAMP": [None, "F_BATT", "I_BOLT", "F_ZIG", "I_STEPS", "I_RUN", "I_HEART", None,
             "F_DROP", "N_UMBRELLA", "N_CLOUD", "N_MOON", "N_UV", "I_RUN", "N_AIR"],
    "GAUGE": ["G_STRESS", "I_BOLT", "G_BATT", "G_SOLAR", "G_STEPS", "G_INT", "G_FLOORS", "G_MOVE", "G_DAY", None,
              "F_DROP", "N_UMBRELLA", "N_CLOUD", "N_MOON", "N_UV", "G_INT", "N_AIR",
              "N_THERMO", "N_THERMO", "N_GUST", "N_UV", "N_FREEZE", "F_MOUNT", "F_BARO", "I_HEART", "I_BOLT", "G_STRESS", "G_SOLAR", "N_LUNGS"],
    "FIELD": ["I_STEPS", "I_RUN", "F_WEEK", "F_FLAME", "F_DIST", "F_STAIRS", "F_MOUNT", "F_BARO", "F_MAIL", "F_BATT", "I_BOLT", "F_ZIG"],
    "COL": [None, "N_UMBRELLA", "F_DROP", "N_THERMO", "N_DEW", "N_THERMO", "N_HEART_O", "N_LUNGS", "F_MOUNT", "N_STAIRS_D", "F_WEEK", "N_GUST", "N_CLOUD", "N_EYE", "N_RAIN", None, "N_UV", "N_MOON", "I_STEPS", "N_THERMO", "F_BARO", "N_MOON", "N_GUST", "N_UMBRELLA", "N_AIR", "I_BOLT", "N_THERMO", "N_UV", "N_RAIN", "N_STAIRS_D", "N_POLLEN", "N_FREEZE", "N_SNOW", "N_STAIRS_D", "N_GUST", "N_RECOVER"],
}
assets.emit_icon_module(os.path.join(PROJ, "source", "Ic.mc"), ICON_TABLES)
print("time ink:", assets.time_ink_module(fonts["time"], os.path.join(PROJ, "source", "TimeInk.mc")))
text = json.load(open(os.path.join(TOOLS, "settings_text.json")))


def display_order(i):
    """Positions of the options of setting i in the order they are shown (stored values unchanged):
    long lists by theme, the update interval by minutes, everything else as stored."""
    title, opts = text["t"][i], text["o"][i]
    if title in text["sorted"]:
        rank = {lab: r for r, lab in enumerate(text["order"])}
        return sorted(range(len(opts)), key=lambda j: (rank.get(opts[j], 999), j))
    if title == "Weather source":                        # Garmin, then Open-Meteo by minutes
        return sorted(range(len(opts)), key=lambda j: int("0" + re.sub(r"\D", "", opts[j])))
    if title == "Prayer times (beta)":
        # Off, then the traditions by name, each script right after its own tradition; within Muslim and Arabic by
        # method, a Hanafi one after its method
        groups_ = ["Off", "Catholic", "Hindu", "Jewish", "Hebrew", "Muslim", "Arabic", "Orthodox"]
        key = lambda j: opts[j].partition(": ")
        return sorted(range(len(opts)), key=lambda j: (groups_.index(key(j)[0]), key(j)[2].lower()))
    return list(range(len(opts)))
# Menu texts. An option list is one text: per option the stored value (two digits), the label's length (two digits), then
# the label; the watch steps over these lengths (no searching). Identical lists (the three columns, line 3 and big text,
# both gauges, the three rows) are stored once. The countdown time is computed on the watch ("time").
lists, list_of, idx = [], {}, []
for i, (title, opts) in enumerate(zip(text["t"], text["o"])):
    spec = {"Countdown time": "time"}.get(title)                 # day and year: ordinary lists
    if spec:
        pieces = ()
    else:
        assert len(opts) <= 100 and all(0 < len(o) <= 99 and o.isascii() for o in opts)
        order = display_order(i)
        pieces = tuple("%02d%02d" % (j, len(opts[j])) + opts[j] for j in order)
    if pieces not in list_of:
        list_of[pieces] = len(lists)
        lists.append(pieces)
    idx.append(list_of[pieces])
assert len(lists) < 100
# All lists, one after the other, are cut into pages of up to PAGE characters, between two options: the menu loads one
# page at a time, only to look up one label, and lets it go at once. Plain text, not JSON (unpacking takes 3 times its
# size), and no page is large: the open menu is the face's highest memory peak, the same in every setup. A page costs
# 45 bytes all the time.
PAGE = 600
pages, first = [""], []
count = [0]                                                  # options in each page
for l in lists:
    for k, entry in enumerate(l):
        if len(pages[-1]) + len(entry) > PAGE:
            pages.append("")
            count.append(0)
        if k == 0:
            first.append((len(pages) - 1, count[-1]))
        pages[-1] += entry
        count[-1] += 1
    if not l:
        first.append((0, 0))
labels = lambda words: "".join("%02d" % len(w) + w for w in words)
menu = {f"L{k}": p for k, p in enumerate(pages)}
menu.update(LT=labels(text["t"]), LG=labels(text["g"]))
assert max(map(len, menu.values())) <= PAGE and not any("  " in m or m != m.strip() for m in menu.values())
with open(os.path.join(PROJ, "resources", "strings", "menu.xml"), "w", newline="\n") as fh:
    fh.write("<strings>\n" + "".join(f'    <string id="{k}" translatable="false">{escape(m)}</string>\n' for k, m in menu.items()) + "</strings>\n")

# ---- prayer times and religious calendars (tools/faith_data.json): plain texts, one per group of traditions, read only while the day's times are
# worked out. Plain text costs 1 byte per character; the same as JSON took about 3 times that while it was read.
faith = json.load(open(os.path.join(TOOLS, "faith_data.json")))
names, events, sel, fajr, isha, rahu, periods = faith["FE"]
num = lambda v: "%04d" % (v + 2000)
EV = 21


def faith_text(opts, tail, rows):
    """One text for the options opts: 16 characters each (first and last event, angles), tail, then the events."""
    at, out = 16 * len(opts) + len(tail), ""
    for f in opts:
        lo, hi = rows[1][sel[f]]
        out += num(at + lo * EV) + num(at + hi * EV) + num(fajr[f]) + num(isha[f])
    out += tail
    for ev in rows[0]:
        nm, kind, a, b, w = ev
        assert len(names[nm]) <= 7
        out += (names[nm] + ",").ljust(8, ",") + str(kind) + num(a) + num(b) + num(w)
    return out


ev5 = [[tuple(e[k:k + 5]) for k in range(0, len(e), 5)] for e in events]
# the two Muslim lists share all rows up to Maghrib; then Isha by angle, or Umm al-Qura's 90 and 120 minutes
assert ev5[3][:6] == ev5[4][:6] and len(ev5[3]) == 7 and len(ev5[4]) == 8
fe = faith_text(range(5), "".join(map(str, rahu)), (ev5[0] + ev5[1], {0: (0, 6), 1: (6, 11)}))
view_src = open(os.path.join(PROJ, "source", "SolarFrontierView.mc")).read()
assert "for (var i = %d; i < r.length(); i += 10)" % len(fe) in view_src
fe += "".join(str(periods[k + 3]) + str(periods[k]) + num(periods[k + 1]) + num(periods[k + 2]) for k in range(0, len(periods), 4))
fj = faith_text([5], "", (ev5[2], {2: (0, 7)}))
# the Muslim text: a digit per option (its method), then each method once
methods = sorted({(sel[f], fajr[f], isha[f]) for f in range(6, len(sel)) if f != 19})      # (19 is Jewish, in Hebrew)
digits = "".join("0" if f == 19 else "%X" % methods.index((sel[f], fajr[f], isha[f])) for f in range(6, len(sel)))
assert len(digits) == 24 and len(methods) <= 16 and "24 + 16 * e.substring(f - 6, f - 5)" in view_src
at, fm = 24 + 16 * len(methods), digits
for s, a, b in methods:
    fm += num(at) + num(at + (9 if s == 4 else 7) * EV) + num(a) + num(b)
fm += faith_text([], "", (ev5[3] + ev5[4][6:], {}))
hij, jew, hb, jb, base = faith["FD"]
nib = lambda bits: "".join("%X%X" % (b & 15, b >> 4) for b in bits)
months = lambda ms: "".join((m + ",").ljust(11, ",") for m in ms)
assert len(hij) == 12 and len(jew) == 14 and len(nib(hb)) == 46 and base == [20620, 20708] and all(len(m) <= 10 for m in hij + jew)
tables = {"FE": fe, "FJ": fj, "FM": fm, "FH": months(hij) + nib(hb), "FD": months(jew) + nib(jb)}
with open(os.path.join(PROJ, "resources", "strings", "faith.xml"), "w", newline="\n") as fh:
    fh.write("<strings>\n" + "".join(f'    <string id="{k}" translatable="false">{v}</string>\n' for k, v in tables.items()) + "</strings>\n")
print("prayer tables:", {k: len(v) for k, v in tables.items()}, "characters")
n = len(text["t"])
with open(os.path.join(PROJ, "source", "SetText.mc"), "w", newline="\n") as fh:
    fh.write("""// Generated by tools/make_project.py: the settings menu's texts, loaded only while the menu needs them.
import Toybox.Lang;
import Toybox.WatchUi;

module SetText {
    // Page p of the option lists (tools/make_project.py).
    function page(p) as Lang.String {
        var ids = [ %s ];
        return WatchUi.loadResource(ids[p]) as Lang.String;
    }

    // Where setting i's list starts (identical lists are shared): its page, and the options before it on that page.
    // Built here, so no table stays in memory.
    function start(i) as Lang.Array {
        return [ [ %s ]b[i], [ %s ]b[i] ];
    }

    // The n-th label of a text of labels, each after its length (two digits).
    function label(id, n) as Lang.String {
        var s = WatchUi.loadResource(id) as Lang.String;
        var at = 2;
        for (var j = 0; j < n; j += 1) {
            at += 2 + s.substring(at - 2, at).toNumber();
        }
        return s.substring(at, at + s.substring(at - 2, at).toNumber()) as Lang.String;
    }

    function title(i) as Lang.String {
        return label(Rez.Strings.LT, i);
    }

    function group(g) as Lang.String {
        return label(Rez.Strings.LG, g);
    }
}
""" % (", ".join(f"Rez.Strings.L{k}" for k in range(len(pages))), ", ".join(str(first[a][0]) for a in idx), ", ".join(str(first[a][1]) for a in idx)))
print("menu texts:", len(lists), "lists in", len(pages), "pages, largest", max(map(len, menu.values())), "characters")

# ---- phone settings (Garmin Connect app): properties with defaults, the setting list, its strings
cfg_src = open(os.path.join(PROJ, "source", "Settings.mc")).read()
menu_src = open(os.path.join(PROJ, "source", "SettingsMenu.mc")).read()
keys = [f"k{i}" for i in range(len(text["t"]))]          # storage names are computed on the watch: "k" + index
defaults = list(map(int, re.findall(r"\d+", re.search(r"DEFAULTS = \[(.*?)\]b?;", cfg_src, re.S).group(1))))
group_titles = text["g"]
order, cuts = (list(map(int, re.findall(r"\d+", re.search(name + r" = \[(.*?)\]b;", menu_src, re.S).group(1)))) for name in ("mItems", "mStarts"))
groups = [order[a:b] for a, b in zip(cuts, cuts[1:])]
assert cuts[-1] == len(order)
WATCH_ONLY = {(4, 24)}                                    # (group, setting): the phone has each setting once
groups = [[i for i in grp if (g, i) not in WATCH_ONLY] for g, grp in enumerate(groups)]
order = [i for grp in groups for i in grp]
assert cuts[0] == 0
assert len(group_titles) == len(groups) == len(text["gd"])
assert len(set(order)) == len(order) and set(order) <= set(range(len(keys)))   # a setting outside every group is
                                                     # retired: its storage number stays reserved, no menu, no phone entry
sdir = os.path.join(PROJ, "resources", "settings")
os.makedirs(sdir, exist_ok=True)
with open(os.path.join(sdir, "properties.xml"), "w", newline="\n") as fh:
    fh.write("<properties>\n")
    for i, (k, d) in enumerate(zip(keys, defaults)):
        if i in order:                                   # a retired setting has no property
            fh.write(f'    <property id="{k}" type="number">{d}</property>\n')
    fh.write('</properties>\n')
strings = []
with open(os.path.join(sdir, "settings.xml"), "w", newline="\n") as fh:
    # Connect IQ settings groups (System 5+): each group is a sub-page in the phone app with its description on top.
    # The phone has its own, longer wording: titles in pt, options in po (watch label -> phone label; the same if absent).
    # One page by default, the part of the face in capitals first. Connect IQ settings groups (GROUPED_SETTINGS=1) showed no settings at
    # all in the phone app in the 1.9.24 beta, and Garmin's forums report grouped settings that are not saved or not
    # passed to the watch (Android and iPhone); keep them off until Garmin fixes that.
    flat = os.environ.get("GROUPED_SETTINGS") != "1"
    fh.write("<settings>\n")
    for g, grp in enumerate(groups):
        if not flat:
            strings.append((f"sg{g}", group_titles[g]))
            strings.append((f"sgd{g}", text["gd"][g]))
            fh.write(f'    <group id="g{g}" title="@Strings.sg{g}" description="@Strings.sgd{g}">\n')
        for i in grp:
            strings.append((f"st{i}", text["pt"][i]))
            fh.write(f'        <setting propertyKey="@Properties.{keys[i]}" title="@Strings.st{i}">\n')
            fh.write('            <settingConfig type="list">\n')
            for j in display_order(i):              # same order as the watch; value = the stored option
                strings.append((f"so{i}_{j}", text["po"].get(text["o"][i][j], text["o"][i][j])))
                fh.write(f'                <listEntry value="{j}">@Strings.so{i}_{j}</listEntry>\n')
            fh.write("            </settingConfig>\n        </setting>\n")
        if not flat:
            fh.write("    </group>\n")
    fh.write("</settings>\n")
with open(os.path.join(sdir, "strings.xml"), "w", newline="\n") as fh:
    fh.write("<strings>\n")
    for sid, val in strings:
        # scope="settings": used only by the Garmin Connect app, removed from the watch's runtime memory
        fh.write(f'    <string id="{sid}" scope="settings">{escape(val)}</string>\n')
    fh.write("</strings>\n")
print("phone settings:", len(order), "settings |", len(strings), "strings")
import xml.dom.minidom
for root, _, files in os.walk(os.path.join(PROJ, "resources")):
    for f in files:
        if f.endswith(".xml"):
            xml.dom.minidom.parse(os.path.join(root, f))     # raises on any invalid XML
print("all resource XML files validated")
print("written")
