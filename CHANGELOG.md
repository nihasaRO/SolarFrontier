# Changelog

Store numbers and these build numbers may differ; each release here notes the build.

## 1.12

Store release: the same code as beta 9. New: the day outlook, Theme and Gauge style as two settings, weather source and interval as one, a new settings order with its own wording on the phone, a new face for new installs. The clean-up made the room for it. Details under the betas below.

Tested on the watch: an update from 1.11 with untouched settings keeps the face.

## 1.12 (beta 9)

- Day outlook: today's texts have no weekday any more ("7° WARMER"; it was "WED 7° WARMER", which read as tomorrow). A weekday means tomorrow. The circle keeps the weekday as its title.

## 1.12 (beta 8)

- A forecast stored by beta 2 to 5 is longer, with other values at the end; the day outlook read one as snow ("WED SNOW 135659520CM") until the next fetch. Those values are dropped now. 1.11 never stored them.
- Update from 1.11: if the watch replaces untouched settings by the new defaults, the old ones (Context, heart rate chart) are put back at the first start, so existing faces do not change.

## 1.12 (beta 7)

- Wrist raise: the chart's low and high stand 2 px lower, clear of the column values, with an empty row between the digits and the bars.
- Line 3: long texts start further left instead of running up to the circle's ring. The outlook says "AIR SEVERE" (it was "AIR EXTREME", too wide).
- Beta 6 measured in the simulator: 58.6 kB at the peak, 56.9 kB at rest, chart visible after the settings menu (1.11: 58.8 and 57.1).

## 1.12 (beta 6: day outlook)

New:

- Day outlook, on line 3, in the big text and as a circle view: the one thing that sets a day apart. Auto (today until 18:00, then tomorrow), today or tomorrow. The first that applies: thunderstorm, snow from 1 cm, rain from 1 mm, gusts from 55 km/h, frost after a day without, 3° or more colder or warmer than the day before, UV 6 or more, poor air, 6 hours of sun or more, no sun (under an hour), otherwise the high.
- A weekday in front means the whole day ("WED RAIN 12MM"); a time at the end is today's peak, while it is still ahead ("HIGH 24° 16:00").
- Context shows the day outlook on calm days instead of "DRY 12H+", and in the evening instead of "TMRW HIGH", unless the face shows the outlook already.
- After midnight, today's UV maximum, rain and strongest gust come from yesterday's forecast for tomorrow instead of "--".

Settings:

- Theme (dark, light) and Gauge style (blocks, bar) are two settings again. Light faces and bar gauges from 1.11 are kept: the old combined value is converted at the first start.
- Weather source and Update every are one setting (Garmin, or Open-Meteo every 5 to 60 minutes), so there are still 33 settings (more made Garmin's settings table grow by 0.5 kB). Garmin stays Garmin; an interval other than 30 minutes must be chosen again.
- New order in both menus, from the top of the face down. The phone has its own, longer wording (settings_text.json: pt, po).
- New default face: line 3 shows the day outlook, big text with Context instead of the chart.

Checked: 40,000 random faces identical to clean-up 2 (Context's new messages aside), 5,000 forecasts with the same old values, the new values and 60,000 outlook texts against separate calculations, midnight, a forecast stored by 1.11, all 781 menu options. The request's reply (yesterday only in the daily lists) was read from Open-Meteo itself.

## 1.12 (clean-up 2)

Nothing changes on the screen, in the settings or in the weather. About 1 kB of memory less than the first clean-up:

- Functions that read the weather summary or the settings many times use a local copy (3 bytes less for each read).
- Line 2, the rows and the columns take their icons and texts from one function.
- Small triangles, arrowheads and battery outlines are characters of the font instead of rectangles.
- Small tables instead of long conditions; the hourly weather lists are looked up once.
- Beta 2 to 5 (forecast charts, hour gauges, slim columns, a new menu order) are shelved.

## 1.12 (beta: clean-up only)

Memory clean-up (nothing changes on the screen), to make room for new features:

- The circle's centre and the 30 dots of its arc are numbers in the code (tools/arc.py) instead of being worked out at every start. The centre is the simulator's WatchUi.getSubscreen() for this watch: x 144, y 31.
- The dotted arc's value is set where each circle view is drawn (arcValue and drawArc are gone).
- Context returns a message with one trigger at once, without a second list of tests.
- Sunrise and sunset texts are made when shown, not kept.
- Shared: the time now (secs), dates (civil), text widths (wide); clock texts are made from minutes; numbers join texts without format(); the Rows layout uses the columns' texts; history is always read newest first; weather codes are looked up in a small table.
- Not done: larger pages for the settings menu's texts. They would save about 0.2 kB all day, but the open menu is the highest memory moment.
- Checked against 1.11: 40,000 random faces with the same drawing commands, 6,000 random days and places (sun, polar, prayer times, dates, countdown, time zones), 2,000 pressure trends, 5,000 forecasts, every weather code, midnight, all 773 menu options.

## 1.11

Store release.

- Minutes style: thirteen "Fill" options, all values that change slowly. The minutes fill from below: solid is reached, dotted is still to go. Body Battery, battery, steps, floors, intensity (day, week), move alert, daylight left, moon, rain chance, humidity, UV, air quality.
- Side gauges: twelve "Range" options, on either side. A block from the low to the high and a wide mark at the value now: temperature, feels-like, wind (to the day's strongest gust), UV, your altitude and the freezing level, and what the watch saw today: altitude, pressure, heart rate, Body Battery, stress, solar intensity, breaths a minute.
- Colon style: "AM/PM squares" (12-hour time: the solid square on top is AM, below PM) and "Alert squares" (hollow on top: no phone; hollow below: unread messages).
- Three new values from Open-Meteo: feels-like high and low, and the strongest gust of the day.
- A gauge's exact value (after a wrist raise) is left out when it has four characters or more: it ran into the column's icon.

Memory clean-up (nothing changes on the screen):

- The weather service's addresses and value names (0.7 kB of text) are no longer in the face's memory: they are a text for the background process only (resources/strings/weather.xml).
- Repeated code is shared: lit parts of bars, gauges, arc and meters (lit), minutes since midnight (nowMinute), text and colour calls (txt, ink), daylight left, status icons, sensor readings that keep their last value.
- The time is drawn digit by digit in both colon styles.
- build.ps1 has -Opt to try another compiler optimisation level (default 2z, as before).
- Checked against 1.10.5: 20,000 random faces with the same pixels, 5,000 random forecasts with the same requests and the same summary.
- Checked for 1.11: every fill and range shows its own value; the day's ranges restart at local midnight and survive a restart; a forecast saved by 1.10.5 is kept after the update; no crash without any data.

## 1.10.5

Store release.

- Circle views aligned: on "+3 hours", "Tomorrow" and "Today high / low" each icon and its text are now centred together; before, they started at fixed places and sat up to 3.5 px off centre on "+3 hours". Asked for by a user (Instinct 3 Solar 45 mm).
- Fixed: on "+3 hours" most temperatures of two digits or more ("22°", "-12°", "68°", "104°") ran into the cloud next to them. Beside a wide icon they now use the smaller digits; "100%" rain leaves out the drops.
- "Tomorrow" leaves out the two triangles when both temperatures are very wide (-23 / -34).
- Moon, altitude, battery days, Body Battery, thunderstorm and NO DATA: moved 1 to 4 px so they sit evenly in the ring. "TSTORM" is now "STORM".
- Checked by running the face's own drawing code in all combinations of metric / US units and 24 / 12 hours: 2,188 circle views and 8,258 whole faces (all line 1, line 3, column and big text options, every hour of the day, extreme cold, heat and altitude).

## 1.10.4.1

- Fixed: the Context message for a snow line near you ("SNOW >800 M": rain here, snow not far above) showed an empty box instead of ">": the character was missing from both text fonts. Reported by a user.
- tools/make_project.py now stops if a text in the view uses a character the fonts don't have.

## 1.10.4

Store release after an audit of all traditions against independent calendars and formulas.

- Orthodox: 6 January (Theophany; 19 January in the old calendar) is never a fast day, also on a Wednesday or Friday.
- Jewish: nightfall (8.5 degrees) and dawn (16.1) are no longer pulled in by the share-of-the-night rule, which belongs to the Muslim times: in northern summers NIGHT came too early (London up to 13 minutes) and DAWN too late. Where the sun does not go that low, the time is left out.
- Catholic: REGINA (Regina Caeli) instead of ANGELUS from Easter Sunday to Pentecost.
- A last time that falls after midnight, or began shortly before it, stays on show after midnight (Isha in northern summers).
- Fixed: on very full setups the new day's prayer times and religious date could be skipped for lack of memory and stay on the day before. The limit was still that of the larger tables before 1.10.1 (now 1,200 bytes free instead of 1,800), and the second try when the watch goes back to sleep never came.
- Checked: Orthodox fasts in both calendars, Hebrew and Hijri dates for 2027 to 2034 (no differences); Rahu Kaal within 1.5 minutes; Jewish times in five cities within 1.5 minutes, nightfall within 5 minutes in the days around the ones without one.

## 1.10.3

Store release: the code of beta 3.

## 1.10.3 (beta 3)

Clearer names, same calculations: "France 12" is now "France (UOIF 12)", "Indonesia 20" is "Indonesia, Malaysia", "League Hanafi" is "World League Hanafi".

## 1.10.3 (beta 2)

(1.10.2 on the store is 1.10.1 uploaded again. An earlier 1.10.3 beta with a separate language setting was not released.)

- Six more Muslim options with Arabic names: ISNA, France 12, Tunisia, Jordan, Morocco, Gulf. Four more with English names: Morocco, Gulf, Portugal, Russia. Appended as 20 to 29; no stored setting changes its meaning.
- Jordan and Portugal start Maghrib 5 and 3 minutes after sunset, Morocco 5; Morocco and Portugal start Dhuhr 5 minutes after noon. The parameters are those of AlAdhan (api.aladhan.com/v1/methods). Compared with its times for nine city days in December and June: within 1 minute.
- The tradition list is shown in a neutral order: Off, then the traditions by name (Catholic, Hindu, Jewish, Muslim, Orthodox), each script right after its own tradition, and the methods by name.

## 1.10.1

Store release: the code of beta 5. Measured in the simulator with the Hebrew heavy chart setup, past midnight: 58.4 kB at the peak, of 59.9 kB. The Arabic and Hebrew words have not been checked by a native reader yet, so they are marked beta.

## 1.10.1 (beta 5)

Muslim times stay on show for 30 minutes after they begin ("ASR +25M") instead of 15, a user's idea. A time also gives way as soon as the following one begins (short northern summer nights).

Fixed: where the sun sets after midnight (Iceland and northern Scandinavia around June), sunset counted as early morning of the same day. Midday prayers came out wrong (Dhuhr at 01:21 at 65 N), the Jewish date changed a day early, and daylight left and the next sunset were missing. This was in 1.10 too.

## 1.10.1 (beta 4)

Hebrew names for the Jewish times and months, as a new option at the end of the tradition list ("Hebrew: zmanim", 19): 21 words as single glyphs (tools/hebrew, Heebo Bold). Same times and date as "Jewish: zmanim"; the name stands on the right. A draft, not yet checked by a Hebrew reader.

Beta 3 measured in the simulator with the Arabic heavy chart setup, after a change in the watch menu and past midnight: 58.3 kB at the peak (1.10: 58.5 kB after a change), and Garmin's settings table stays at 692 B with 33 settings.

## 1.10.1 (beta 3)

Two memory tests, no change to any prayer time or date (compared with 1.10 for every tradition).

- The prayer tables are split: one text for the Muslim options (397 characters), one for the Jewish (163), one for the others (375), and the month names likewise (178 and 202). At midnight only the chosen tradition's are loaded, instead of 1,061 and 380 characters. The two Muslim lists share their rows up to Maghrib.
- 33 settings instead of 34: Gauge style became part of Theme ("Theme and gauges", options 2 and 3 are the bar gauges). k25 is retired. This tests whether Garmin's settings table stays at 0.7 kB after a change on the watch. Whoever had bar gauges must choose them again.

## 1.10.1 (beta 2)

Arabic is now part of the tradition list ("Arabic: Umm al-Qura", "Arabic: Egypt", "Arabic: World League", appended as 16 to 18) instead of a setting of its own. Beta 1 had 35 settings, which made Garmin's settings table 0.5 kB larger, from the first start. During a background event the simulator then reported "Unable to serialize app data" (it could not save the app's data). Little free memory is the likely cause, not a proven one. The words stand on the text's own baseline and are in the big font too, so the drawing code needs no special case.

## 1.10.1 (beta 1)

Arabic prayer names and Hijri months (beta), asked for by a user, for the Muslim options. The 19 words are single glyphs (tools/arabic, 16 px high), so there is no Arabic text processing on the watch. The name stands on the right with the time to its left; the day stands to the right of the month. The lettering is a draft waiting for a native reader's corrections.

## 1.10

Store release: the code of beta 9. Everything below down to 1.9.27 (which was not released) is new for users of 1.9.26. Measured in the simulator: 57.5 kB peak with the default setup, 58.5 to 58.7 kB in the heaviest ones after changing a setting on the watch, of 59.9 kB.

## 1.10 (beta 9)

Fixed: a chart whose history could not be read for lack of memory (under 2.5 kB free) stayed blank until the watch next went to sleep; it is tried again two redraws later.

## 1.10 (beta 8)

Memory: the open watch menu was the highest peak (59.5 kB in beta 7), in every setup. Its option lists are now cut into 10 pages of up to 600 characters instead of 7 texts of up to 980; a page is loaded only to look up one label and no list is kept while the menu is open.

## 1.10 (beta 7)

Memory: the watch menu's texts are plain text instead of JSON (unpacking an option list made the highest memory peak, 59.8 kB, when a setting was opened), one text is loaded at a time, and after the menu closes the device settings and sensor values are read at the next redraw, when the menu is gone, instead of beside it.

## 1.10 (beta 6)

Prayer times without a time to show say why: "PRAYER SET UP" (no tradition chosen) or "PRAYER NO GPS" (no position yet) instead of "PRAYER --"; the circle writes TODAY over the Orthodox fast. Jewish times move on at once: Shema and candle lighting are deadlines, so "+5M" after them made no sense.
Memory: a settings change from the phone frees the old fonts and chart before loading again.

## 1.10 (beta 5)

Fixed: the time and the column values were cut off below 12 px in beta 4 (the shared font had the small text's line height).

## 1.10 (beta 4)

Fixed: out of memory (IQ!) at the first redraw in heavy setups, while the device settings were read. They are now read at start, before the weather and the chart, and a redraw with under 1.5 kB free keeps the last values instead.
Memory: seven of the nine fonts are now one font. Text in another size uses the same characters moved to that size's page (glyphs() in the view); every glyph is pixel for pixel the same. Only big text and the outlined minutes keep a font of their own.
The Hanafi Asr is part of the tradition list (Karachi, ISNA and World League with Hanafi Asr) instead of a setting of its own.

## 1.10 (beta 3)

Fixed: out of memory (IQ!) at start in heavy setups with a tradition chosen, while the calendar table was read. The prayer and calendar tables are now two plain texts (965 and 380 characters) instead of JSON, are read before the chart's buffers are created, and are skipped for a minute when under 1.8 kB is free. No change to any time or date.

## 1.10 (beta 2)

Prayer times (beta), off by default: pick one tradition (Catholic: Angelus; Orthodox: fast days, new or old calendar; Hindu: Brahma muhurta and Rahu Kaal; Jewish: zmanim and candle lighting; Muslim: seven calculation methods, Asr standard or Hanafi). The next time shows on line 3, in Big text or in the circle; the Hijri or Hebrew date is a separate option. Everything is calculated on the watch from the last position; the tables are read for a moment when the day's times are worked out (tools/faith_data.json), calendars cover 2026 to 2041.
Also new on line 3 and in Big text: recovery time, nautical dawn and dusk (BMNT / EENT), position. Recovery time is also a column.
Memory: the activity data is asked for where a value is needed instead of being held through the whole redraw.

## 1.10 (beta 1)

Memory only, no visible change: the weather reply's current and daily values are read through small tables (the same names the request is built from), the line 3 / column texts share one label-value-unit path, and seven functions with a single caller are merged into it.

## 1.9.27 (beta)

Memory: the device settings and system stats are read at the start of a redraw and released before anything is drawn (readDevice); the peak measured in 1.9.26 was inside the redraw, not while the watch loads the face. The small digits font is loaded only when wrist raise extra values are on. The watch menu's option lists are packed in 6 resources instead of 13. Several small functions merged.
Battery: the chart reads its history once per bar (every 67, 200 or 267 seconds) instead of every minute; stress, Body Battery, Pulse Ox and the watch temperature are read at most every 5 minutes at wrist raises.
New installs: until the first Open-Meteo forecast arrives, the face shows Garmin's weather instead of NO DATA (after a failed fetch the circle still shows why). The +3H and tomorrow views still need the forecast.
Look: the line under row 2 is straight and ends 2 px before the circle, without the short diagonal; the line under the time in the Rows layout is straight too.
Wording: "RAIN IN 30M" / "DRY IN 3H" instead of "RAIN ~30M" / "DRY ~3H" ("DRY ~3H" could be read as dry for 3 hours, while it means raining now); columns keep "~30M". Durations as "1H20" and "26M" instead of "1:20" and "0:26".
Context: only messages that ask for action now are boxed (a storm within the hour, gusts of force 8+, snow with gusts, dense fog, freezing rain, extreme air, heat, windchill). High UV, poor air, falling pressure, a cold front, the snow line, later storms and force 7 gusts are plain text.
Wrist-raise values: the gauge's 25 % tick no longer touches the number (28 read as -28), and the small 1, 4 and 8 are redrawn (the 8 read as a B).

## 1.9.26

The rail under row 2 can carry one reading (new setting "Rail shows", Layout & look): the seconds after a wrist raise (default: a 3 px bar fills over the minute, dots for the rest, then the plain line again), daylight gone (sunrise to sunset; dots at night), the day's progress, or one of the line 2 bar's readings (a 1 px line, dots for the rest), or Off. Stored as k32, appended, so no other setting changes.

## 1.9.25

Line 3 sits centred between the rail and the time (8 px either side; it was 6 above and 10 below), and the warning box has an even 2 px above and below the text and 3 px at the sides (it had 3 above and 1 below). Thanks to the user who spotted it. Also centred: Big text on the chart's band (2 px lower), and NO DATA / NO GPS / ERR in the circle in the temperature's place (2 px lower). In 12-hour time without a leading zero, a one-digit hour (1:38, 8:12) is centred on its digits instead of keeping the colon in the middle.

## 1.9.24

Battery: new installs update the weather every 30 minutes instead of 15 (existing settings are kept).
Steadier: when the sun times are recalculated inside a redraw (after 6 hours without a wrist raise or a sleep change), the position lookup now holds one large system object at a time instead of three; with less memory free this could run out of memory.
Easier settings: in the Garmin Connect app the settings are listed in screen order under 10 headings (Layout & look, Top lines, Circle, Time, Side gauges, Chart layout, Rows layout, Weather, Countdown, Goals), with clearer titles ("Wrist raise extra values", "Column 1 (left)", "Big text (if Chart = Big)"); the watch menu uses the same 10 groups. The left side gauge moved 2 px in from the bezel, matching the right one. No stored value or option number changed. (Connect IQ's settings groups were tried and left out: the phone app showed no settings with them.)

## 1.9.23

Context warnings stand out: storms, gusts, fog, ice, heat, windchill, high UV, poor air, a cold front, falling pressure and the snow line are drawn in a filled box (line 3 and big text); everyday messages (dry/wet change, light, sun, tomorrow) stay plain.
Low battery: under 15 % the battery icon and number are inverted.
Lighter code: the feature checks for other watch models are gone (the face targets only the Instinct 3 Solar 45 mm; see README, "Adding a watch model"), and the saved-data reads share one helper.

## 1.9.22

The date on line 1 is easier to read in every format: numbers in the bold font, words in the small one, as the default (28.11, 11/28, 28 NOV, NOV 28, W48, DAY 332).
The first weather after installing arrives right away again (the 1.9.21 wait did not prevent the install crash, which comes from the watch's firmware: Garmin CIQQA-4281).

## 1.9.21

Steadier first start after a store install: the first weather fetch waits about 90 seconds (to the next minute), and a settings read that fails before the settings reach the watch falls back to the defaults.

## 1.9.20

Columns and rows set to Off no longer leave a gap: the ones in use are centred (2 columns at 52/124 with one divider, 1 column centred; 2 rows 7 px lower, 1 row 15 px lower). The weather summary is read in place (one array instead of 39 copies). A 2nd time zone is back (line 1, line 3, big text): Zulu ("Z 07:12", always 24-hour) or a fixed UTC offset from -12 to +14, including the half-hour zones ("+3 10:12"); it does not follow daylight saving.

## 1.9.19

Time format "12 hours, 09:05" (a leading zero in 12-hour time). Chart history read in fixed windows (30 minutes, or exactly 1, 3 or 4 hours), newest first, stopping at samples the chart already has (at most 600 per read): some firmware stops the app when the stress history is asked for an odd number of seconds.

## 1.9.18

Context: a cold front within 3 hours by day (5° colder or more), tomorrow's high from 17:00 when it is 8° away from today's, the snow line (about 300 m below the freezing level, shown while it rains and when it is less than 800 m above you), and storm signs (more than 3 hPa lost in 3 hours, read at wrist raise). Wrist-raise gauge values in the Rows layout too. The chart is rebuilt about 3 seconds after a menu, not at the next sleep.

## 1.9.17

Lighter: the moon, the wind arrow, the high/low triangles and the colon are now drawn from the icon font instead of code (the moon in 16 phases on the circle, 8 on line 1; the arrow in 16 directions), freeing about 0.6 kB of the watch's app memory.

## 1.9.16

Weather no longer goes blank at midnight: tomorrow's high and low become today's until the next update. Rain chance and gusts look at the hours ahead (the hour that just ended no longer counts). Outside Central Europe and North America, rain and dry times follow the hour in progress, so "DRY BY" no longer runs an hour late. With Garmin weather, Next 3 Hours and Tomorrow say they need Open-Meteo instead of showing dashes. Fixed a menu fault past the last colon style. New installs start with Open-Meteo weather (every 15 minutes), the Chart layout with the 3-hour heart rate chart, and Context on line 3 (existing settings stay as they are). Lighter: fewer sensor reads inside the minute's redraw, and the settings menu's tables only use memory while the menu is open.

## 1.9.15

Lighter at busy moments: the 3-hour pressure trend, stress and Body Battery are read when you raise your wrist or the watch goes to sleep, not inside the minute's redraw; after the settings menu, the chart refills a few seconds later. The air-quality gauge shows GOOD as a first segment (it looked empty before) and its number is the level (1-6).

## 1.9.14

Context gets air quality on its own, so its air warnings work without an air metric on the face; the option is now simply called "Air quality".

## 1.9.13

In North America, air quality uses the US index and its words (GOOD to HAZARDOUS); a short break in the rain no longer counts as dry (the next 75 minutes, or the next hour, must stay dry too).

## 1.9.12

Gusts warned before they arrive: Context now also uses the strongest gust forecast for the coming hour ("GUST ~72 KMH"), plus a Gusts next hour metric. To make room: the Body Battery 2-hour change, the solstice/equinox countdown and the Diamonds colon are removed (their slots show Body Battery and the next hour's gusts).

## 1.9.11

Steadier: one activity read per redraw, and one pass over the hourly forecast for snow, rain amounts and thunderstorms.

## 1.9.10

Fix: a crash outside Central Europe and the US when Context showed a rain or storm time ("RAIN BY 16:00").

## 1.9.9

Thunderstorm warnings from the forecast's thunderstorm codes: act now within the hour, ahead of its own rain within 2 hours, and a forecast within 6 hours ("TSTORM ~16:00"); a T-storm forecast metric and a Thunderstorm circle view. The second time zone (with Zulu) is removed to make room; its slots show the thunderstorm forecast.

## 1.9.8

Lighter: the thunderstorm-potential metric (storm energy, not a storm forecast) is replaced by metres descended in the same slots; the second time zone is calculated without a date object; the countdown's day and year are plain lists in the watch menu.

## 1.9.7

Three more act-now messages: HEAT (feels-like 40°+ or 38° in the shade), WINDCHILL (feels-like -28° or below), SNOW + GUSTS (snow with gusts of 56+ km/h).

## 1.9.6

Freezing rain warned an hour ahead ("ICE RAIN ~1H"), and hourly rain timing from the forecast amount (0.3 mm), so light drizzle codes no longer trigger rain messages.

## 1.9.5

Honest rain timing outside Central Europe and the US ("RAIN BY 16:00": the forecast there is hourly), and BMNT/EENT, the position and sun elevation replaced by visibility, rain in the last hour and tonight's low in the same option slots.

## 1.9.4

Context is more honest: fog only from a fog code (dense fog under 400 m first, FREEZING FOG below 0°), freezing rain only from its codes, no thunderstorm from storm energy alone, and "SETS 20:25" / "RISES 06:10" without weather.

## 1.9.3

The right side gauge moved 2 px inward, so it is no longer cut off by the bezel on the 45 mm Instinct 3 Solar.

## 1.9.2

Seconds in the circle after a wrist raise, with the dotted ring filling over the minute.

## 1.9.1

Context is about weather and light only (Body Battery removed); during steady rain it shows how much is still to come ("RAIN +14MM"); leaner Context code.

## 1.9

Context ordered by what to act on; approximate rain and snow timing with snow from the forecast; compact on-watch menu with current values; allocation-free clock.

## 1.8

Rain and snow start and stop times up to 12 hours ahead, Context, daily countdown.

## 1.7

Six European air-quality levels, Beaufort wind force, clearer thunderstorm-potential and pressure-drop wording, countdowns up to 2045.

## 1.6

Pressure in inHg, wind in knots, a month/day date format, rain and snow units that follow the temperature setting; watch temperature and side gauges always fill; internal optimisations.

## 1.5

Memory and stability: single-screen settings menu, wind compass, side-gauge fix.

## 1.4

Big text mode, 1/3/4-hour charts, smoother charts while resting.

## 1.3

Open-Meteo (no API key): thunderstorm potential, pollen, freezing level, snow, UV maximum, rain today.

## 1.2

Air quality, precipitation timing, Body Battery trend, sun elevation, chart minimum and maximum on wrist raise.

## 1.1

Countdown, intensity goal, new metrics.

## 1.0

Initial release.
