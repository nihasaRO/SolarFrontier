"""Rim face: regenerates fonts (incl. the 15 px data font), the icon font, source/Ic.mc and the
JSON resources (rim gauge geometry with piece counts, settings-menu text).
Put SairaSemiCondensed-Bold.ttf and -ExtraBold.ttf in tools/fonts/ (or set SAIRA_FONT_DIR), then run:
    python3 tools/make_project.py
"""
import os, sys, json, re
from xml.sax.saxutils import escape
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import assets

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
              "F_DROP", "N_UMBRELLA", "N_CLOUD", "N_MOON", "N_UV", "G_INT", "N_AIR"],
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
    if title == "Update every":
        return sorted(range(len(opts)), key=lambda j: int(opts[j].split()[0]))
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

# ---- prayer times and religious calendars (tools/faith_data.json): two plain texts, read only while the day's times are
# worked out. Plain text costs 1 byte per character; the same as JSON took about 3 times that while it was read.
faith = json.load(open(os.path.join(TOOLS, "faith_data.json")))
names, events, sel, fajr, isha, rahu, periods = faith["FE"]
num = lambda v: "%04d" % (v + 2000)
HEAD, EV = 16 * len(sel), 21
start = [HEAD + 7]
for ev in events:
    start.append(start[-1] + len(ev) // 5 * EV)
fe = "".join(num(start[c]) + num(start[c + 1]) + num(a) + num(b) for c, a, b in zip(sel, fajr, isha)) + "".join(map(str, rahu))
for ev in events:
    for k in range(0, len(ev), 5):
        nm, kind, a, b, w = ev[k:k + 5]
        assert len(names[nm]) <= 7
        fe += (names[nm] + ",").ljust(8, ",") + str(kind) + num(a) + num(b) + num(w)
assert len(fe) == start[-1]
assert "for (var i = %d; i < r.length(); i += 10)" % len(fe) in open(os.path.join(PROJ, "source", "SolarFrontierView.mc")).read()
fe += "".join(str(periods[k + 3]) + str(periods[k]) + num(periods[k + 1]) + num(periods[k + 2]) for k in range(0, len(periods), 4))
hij, jew, hb, jb, base = faith["FD"]
nib = lambda bits: "".join("%X%X" % (b & 15, b >> 4) for b in bits)
fd = "".join((m + ",").ljust(11, ",") for m in hij + jew) + nib(hb) + nib(jb)
assert len(hij) == 12 and len(jew) == 14 and len(nib(hb)) == 46 and base == [20620, 20708] and all(len(m) <= 10 for m in hij + jew)
with open(os.path.join(PROJ, "resources", "strings", "faith.xml"), "w", newline="\n") as fh:
    fh.write(f'<strings>\n    <string id="FE" translatable="false">{fe}</string>\n    <string id="FD" translatable="false">{fd}</string>\n</strings>\n')
print("prayer tables:", len(fe), "and", len(fd), "characters")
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
assert cuts[0] == 0 and cuts[-1] == len(order)
assert len(group_titles) == len(groups) == len(text["gd"])
assert len(set(order)) == len(order) and set(order) <= set(range(len(keys)))   # a setting outside every group is
                                                     # retired: its storage number stays reserved, no menu, no phone entry
sdir = os.path.join(PROJ, "resources", "settings")
os.makedirs(sdir, exist_ok=True)
with open(os.path.join(sdir, "properties.xml"), "w", newline="\n") as fh:
    fh.write("<properties>\n")
    for k, d in zip(keys, defaults):
        fh.write(f'    <property id="{k}" type="number">{d}</property>\n')
    fh.write('</properties>\n')
strings = []
with open(os.path.join(sdir, "settings.xml"), "w", newline="\n") as fh:
    # Connect IQ settings groups (System 5+): each group is a sub-page in the phone app with its description on top.
    # The phone title (pt) can be longer than the watch's (t); an empty pt means the same text.
    # One page with "Group: Title" by default. Connect IQ settings groups (GROUPED_SETTINGS=1) showed no settings at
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
            strings.append((f"st{i}", (group_titles[g] + ": " if flat else "") + (text["pt"][i] or text["t"][i])))
            fh.write(f'        <setting propertyKey="@Properties.{keys[i]}" title="@Strings.st{i}">\n')
            fh.write('            <settingConfig type="list">\n')
            for j in display_order(i):              # same order as the watch; value = the stored option
                strings.append((f"so{i}_{j}", text["o"][i][j]))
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
