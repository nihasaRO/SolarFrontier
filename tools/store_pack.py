"""Pack the store images in upload order and check them: python3 tools/store_pack.py <out.zip>
Stops if an image is missing, has the wrong size or is over 150 kB."""
import os, sys, zipfile
from PIL import Image

STORE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "store")
UPLOAD = ["context", "whats-new", "layout", "options-free", "how-to-read"]     # the store takes five
MORE = ["prayer-times", "weather-help", "pick-a-start", "context-day", "anatomy-chart", "anatomy-rows",
        "raise-your-wrist", "two-themes", "battery"]
LIMIT = 150000

files = [("cover-500.png", "0-cover-500.png", (500, 500)), ("hero-1440x720.png", "0-hero-1440x720.png", (1440, 720))]
files += [(n + ".png", f"{i}-{n}.png", (1440, 1440)) for i, n in enumerate(UPLOAD, 1)]
files += [(n + ".png", f"more/{n}.png", (1440, 1440)) for n in MORE]
bad = []
for src, name, size in files:
    p = os.path.join(STORE, src)
    if not os.path.exists(p):
        bad.append(f"{src}: missing")
        continue
    if Image.open(p).size != size:
        bad.append(f"{src}: {Image.open(p).size}, should be {size}")
    if name[0] in "12345" and os.path.getsize(p) > LIMIT:
        bad.append(f"{src}: {os.path.getsize(p)} bytes, limit {LIMIT}")
if bad:
    sys.exit("NOT PACKED\n" + "\n".join(bad))
with zipfile.ZipFile(sys.argv[1], "w", zipfile.ZIP_DEFLATED) as z:
    for src, name, _ in files:
        z.write(os.path.join(STORE, src), name)
print("packed", len(files), "images, five to upload:", ", ".join(UPLOAD))
