# Translating Solar Frontier

You are welcome to make your own version of Solar Frontier in your language, or to send a translation back to this project. This page says where the words are, what the watch can take, and what the licence asks of you.

The official version is in English. Since 1.10.1 the Muslim prayer names and Hijri months can also be shown in Arabic, and the Jewish times and months in Hebrew. Corrections from native readers are very welcome: the words are small pictures in `tools/arabic` and `tools/hebrew`.

## What the licence asks

The code is under the **GNU General Public License, version 3 or later** (`LICENSE`). The fonts are under the **SIL Open Font License 1.1** (`OFL-SairaSemiCondensed.txt`). This is a summary; the licence texts are what counts.

**For yourself:** change anything, build it, use it on your own watch. You don't have to publish anything.

**If you give it to others** (Connect IQ Store, GitHub, a forum, a file sent to a friend):

1. Publish the complete source code of your version under the same licence, GPL v3 or later, and tell people where to find it.
2. Keep `LICENSE`, the font licence and the existing copyright and credit notices.
3. Say that your version is changed, and when.
4. Don't add terms that take these rights away from the people who get your version.
5. Fonts you change stay under the Open Font License and may not be called "Saira". Letters taken from another font must come from one whose licence allows it. Add that font's licence file and credit.

**So the two versions don't collide:**

- Put a new app id (a new UUID) in `manifest.xml`. The ids in this repository belong to the official listings.
- Sign it with your own developer key.
- Please choose a name and a cover that make clear it isn't the official version, and link back to this repository.

Weather comes from Open-Meteo's free service, which is for non-commercial use, and needs the credit "Weather data by Open-Meteo.com (CC BY 4.0)".

## Where the words are

From easy to hard.

### 1. Settings in the Garmin Connect app

No code, no fonts, and no watch memory.

1. Copy `resources/settings/strings.xml` to a folder for your language, for example `resources-deu/settings/strings.xml` for German. Garmin's language codes are listed at https://developer.garmin.com/connect-iq/core-topics/resources/
2. Translate the text between the tags. Leave every `id` and `scope="settings"` as they are. Accents and other scripts are fine here.
3. Add the language to `manifest.xml`, next to `<iq:language>eng</iq:language>`.

Translate every line: a missing one should fall back to English, but Garmin's forum has reports of Garmin Express getting that wrong.

### 2. The settings menu on the watch

The titles (`t`), options (`o`) and group names (`g`) are in `tools/settings_text.json`. This file also feeds the English phone texts (`pt` holds the phone's own titles, `po` its own wording for options, by watch label), so changing it changes both.

- Translate in place. **Never reorder, add or remove options:** the watch stores an option's position, not its name.
- `order` and `sorted` repeat some of the labels to sort long lists. Change them there too, with the same spelling.
- Leave the title `Countdown time` in English, or change it in `tools/make_project.py` too. The script looks for that name.
- Labels must be plain letters without accents, at most 99 characters. Much shorter is better: the screen is 176 pixels wide.
- Then run `python3 tools/make_project.py` (see "Building").

### 3. Words on the watch face

These are in quotes in `source/SolarFrontierView.mc`: `"RAIN BY "`, `"SETS "`, `"NO DATA"` and so on.

- `DAYS` and `MONTHS` are single strings with exactly **3 letters** per name.
- Prayer and event names (at most 7 letters) and Hijri and Hebrew months (at most 10) are in `tools/faith_data.json`.
- The font has these characters only: `0-9 A-Z : % - . + / ° ~` and the space, plus the icons. Use capitals, without accents. Anything else shows as nothing, or as an icon.
- Keep the length close to the English. Line 3 has about 98 pixels, 10 to 14 characters, and the circle has room for about 8.

### 4. Accents and other scripts on the watch face

The watch doesn't draw your text with a system font, and it does not join Arabic letters, reorder right-to-left text or combine Indic signs for this font. What works is to **draw each whole word as one picture** and put it in the font as a single character. A character in the font costs almost no app memory on the Instinct 3.

1. Draw the word in black on white, one PNG per word, exactly 16 pixels high, with the baseline under row 11 (the capitals are 10 pixels high). Keep it under about 50 pixels wide for the circle and 70 for line 3. No grey pixels.
2. Put the files in `tools/words/`. In `tools/make_project.py`, add this right **before** the line that starts with `for old in os.listdir(fdir):`

```python
from PIL import Image
WORDS = ["fajr", "dhuhr"]                                    # tools/words/fajr.png, tools/words/dhuhr.png
for k, w in enumerate(WORDS):
    im = Image.open(os.path.join(TOOLS, "words", w + ".png")).convert("L").point(lambda p: 255 if p < 128 else 0)
    assert im.size[1] == 16
    one[chr(22016 + k)] = (im, 0, 0, im.size[0] + 1)          # small text, line 3 and the circle
    fonts["big"]["glyphs"][chr(22016 + k)] = (im, 0, 1, im.size[0] + 1)      # big text
fonts["big"]["line"] = max(fonts["big"]["line"], 17)
```

3. In the code, word number `k` is `(22016 + k).toChar().toString()`. Use it where the English word was.

Codes below 192 are letters and signs, the icons start at 192, 20480 to 21759 hold the other text sizes, and 21888 to 21927 the Arabic and Hebrew words (`word()` in the view shows how they are used). 22016 and up are free.

For a right-to-left language, put the pieces in the order they should appear on screen: the time or number first in the code, the word after it.

## Memory

The face has 59.9 kB and uses nearly all of it: about 58.4 kB at its peak in a heavy setup. Swapping one word for another costs next to nothing. New code does, and at the limit the face crashes with "Out Of Memory".

After every change, open the simulator's **File > View Memory** and look at the peak, also after changing a setting on the watch and after midnight. Stay below about 59.3 kB.

## Building

You need the Connect IQ SDK, a developer key of your own, and for `make_project.py` Python 3 with Pillow and the Saira Semi Condensed fonts (`SairaSemiCondensed-Bold.ttf` and `-ExtraBold.ttf`, free from Google Fonts) in `tools/fonts/`. See "Build and install" in `README.md`.

## Sending a translation back

Open an issue first, so we can agree on what fits in the memory. In a pull request, please say:

- which language, and whether you are a native speaker (religious words need one),
- where any drawn letters come from, and their licence,
- the peak memory you measured.

By sending it you agree to publish it under the project's licences: GPL v3 or later for code and texts, the Open Font License for letters.
