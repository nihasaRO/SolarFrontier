# Solar Frontier: Connect IQ Store listing

## App name
Solar Frontier

## Short description
An adventure watch face that shows what matters next.

## Description (paste into the store)

YOUR WEATHER, LIGHT AND TRAIL, AT A GLANCE.
A free adventure watch face for the Instinct 3 Solar (45 and 50 mm), drawn pixel by pixel for its screen. A big, clear time, every other zone yours to fill, and one line that thinks ahead for you.

CONTEXT: ONE LINE THAT WATCHES THE SKY
Context shows the one message most likely to change what you do next, and stays quiet when nothing does:
- "TSTORM ~16:00": a thunderstorm in the forecast, hours before it arrives.
- "GUST ~72 KMH": strong gusts expected within the hour.
- "RAIN ~30M" / "DRY ~25M": when the rain starts or stops ("RAIN BY 16:00" where the forecast is hourly).
- "LIGHT 0:25": daylight left before sunset.
- "HEAT 41°", "WINDCHILL -30°", "FREEZING RAIN", "FOG 0.3 KM": act now.
- "TO 9° BY 15:00", "SNOW >1800 M", "BARO FALLING": a cold front, snow just above you, storm signs (even offline).
- "DRY 12H+": nothing to worry about.
Warnings come in a box. The "~" means forecast: the face never pretends to know the minute.

ONE FACE, ARRANGED YOUR WAY
74 metrics and 690 options, all set on the watch itself or in Garmin Connect:
- Circle: 16 views, from the weather now, next 3 hours or tomorrow to the moon, wind or seconds.
- Top lines: a status icon (alarm, Bluetooth, pressure drop and more), the date in 7 formats or a metric, a number with its own bar.
- Line 3: any of 48 metrics, or Context, or one metric in large type.
- Two side gauges, as bars or blocks.
- The line under the battery: seconds after a wrist raise, daylight gone or a reading.
- Two layouts: three progress rows, or three columns with a history chart (8 sources over 1, 3 or 4 hours).
- Wrist raise adds exact values.
- Your style: dark or light theme, solid, outlined or dithered minutes, three colon styles, 12 or 24 hours, a second time zone.

BUILT FOR THE OUTDOORS
- Weather: feels-like, wind and Beaufort force, gusts, rain chance and amounts, snow, freezing level and the margin to your altitude, visibility, UV, air quality (European or US index), pollen (Europe).
- Light: sunrise and sunset, first and last light, golden hour, day length, moon phase.
- Terrain: altitude, barometric pressure and its trend, metres climbed and descended.
- Body: heart rate and zone, Body Battery, stress, breathing, Pulse Ox, steps, floors, intensity minutes.
- Watch: battery and days left, solar intensity, notifications, and a countdown to a date or a daily time.

WEATHER: OPEN-METEO OR GARMIN
Open-Meteo is the default. Garmin's weather gives only the current conditions (temperature, today's high and low, rain chance, wind, humidity). Everything forecast-based needs Open-Meteo (free, no account, no data collected): Next 3 Hours, Tomorrow, rain and dry timing, thunderstorms, gusts, UV, visibility, air quality, pollen, freezing level, snow, and most of Context.
It downloads through your phone every 5 to 60 minutes and needs a position: GPS, Garmin's weather or your last activity.

IF THE WEATHER DOESN'T SHOW
The circle shows the reason:
- NO GPS: no position yet. Run an outdoor GPS activity for a minute.
- NO DATA: no forecast yet. Wait for the next update.
- ERR-104: no phone connection (Bluetooth off or Garmin Connect closed).
- ERR-2 or ERR-300: no answer in time. It retries.
- ERR-402 or ERR-403: the forecast was too large for the watch. Please report it.
- ERR429: too many requests. It clears by itself.
- ERR500 to ERR503: Open-Meteo is busy. It retries in 5 minutes.
"AIR ERR" with a number means the same for the air-quality request.

GOOD TO KNOW
- The face cannot vibrate or sound an alarm. Context and the pressure-drop icon are indications, not official warnings; the Instinct's own storm alert remains the alarm.
- Weather data by Open-Meteo.com (CC BY 4.0). Air quality and pollen: Copernicus Atmosphere Monitoring Service (CAMS) via Open-Meteo.
- Permissions: health data, location (sun times, weather), background and internet (Open-Meteo only).

A personal project, built with the help of AI and shared for free.

## What's new

WHAT'S NEW
- The line under the battery can now show something: by default the seconds after a wrist raise, filling like a sweep hand. Or choose daylight gone, the day's progress, or any reading from the line 2 bar (battery, Body Battery, steps, rain chance and more), shown as a thin line at all times. Set it with "Rail shows" under Layout & look.

Version history:
- 1.9.26 The rail under row 2 can carry one reading (setting "Rail shows"): the seconds after a wrist raise (default), daylight gone, the day's progress, or one of the line 2 bar's readings, or Off.
- 1.9.25 Better centred: line 3 sits midway between the rail and the time, and the Context warning box has even space around the text; Big text and the circle's NO DATA / NO GPS messages are centred too. In 12-hour time, a one-digit hour (1:38, 8:12) is centred on its digits.
- 1.9.24 Easier settings: the phone app lists them in screen order under clear headings, with clearer names; the watch menu uses the same groups. The left side gauge sits clear of the bezel like the right one. A rare out-of-memory case when the sun times are recalculated is fixed. New installs update the weather every 30 minutes.
- 1.9.23 Context warnings (storms, gusts, fog, ice, heat, windchill, high UV, poor air, a cold front, falling pressure, the snow line) appear in a filled box on line 3 and in big text. Low battery: under 15 % the battery icon and number are inverted. About 1 kB lighter.
- 1.9.22 The date is easier to read in every format: numbers in bold, words in the small font. The first weather after installing arrives right away again.
- 1.9.21 A steadier first start after installing: settings that are not on the watch yet fall back to the defaults.
- 1.9.20 Columns and rows set to Off no longer leave a gap: the ones in use are centred (2 columns at 52/124 with one divider, 1 column centred; 2 rows 7 px lower, 1 row 15 px lower). The weather summary is read in place (one array instead of 39 copies). A 2nd time zone is back (line 1, line 3, big text): Zulu ("Z 07:12", always 24-hour) or a fixed UTC offset from -12 to +14, including the half-hour zones ("+3 10:12"); it does not follow daylight saving.
- 1.9.19 Time format "12 hours, 09:05" (a leading zero in 12-hour time). Chart history read in fixed windows (30 minutes, or exactly 1, 3 or 4 hours), newest first, stopping at samples the chart already has (at most 600 per read): some firmware stops the app when the stress history is asked for an odd number of seconds.
- 1.9.18 Context: a cold front within 3 hours by day (5° colder or more), tomorrow's high from 17:00 when it is 8° away from today's, the snow line (about 300 m below the freezing level, shown while it rains and when it is less than 800 m above you), and storm signs (more than 3 hPa lost in 3 hours, read at wrist raise). Wrist-raise gauge values in the Rows layout too. The chart is rebuilt about 3 seconds after a menu, not at the next sleep.
- 1.9.17 Lighter: the moon, the wind arrow, the high/low triangles and the colon are now drawn from the icon font instead of code (the moon in 16 phases on the circle, 8 on line 1; the arrow in 16 directions), freeing about 0.6 kB of the watch's app memory.
- 1.9.16 Weather no longer goes blank at midnight: tomorrow's high and low become today's until the next update. Rain chance and gusts look at the hours ahead (the hour that just ended no longer counts). Outside Central Europe and North America, rain and dry times follow the hour in progress, so "DRY BY" no longer runs an hour late. With Garmin weather, Next 3 Hours and Tomorrow say they need Open-Meteo instead of showing dashes. Fixed a menu fault past the last colon style. New installs start with Open-Meteo weather (every 15 minutes), the Chart layout with the 3-hour heart rate chart, and Context on line 3 (existing settings stay as they are). Lighter: fewer sensor reads inside the minute's redraw, and the settings menu's tables only use memory while the menu is open.
- 1.9.15 Lighter at busy moments: the 3-hour pressure trend, stress and Body Battery are read when you raise your wrist or the watch goes to sleep, not inside the minute's redraw; after the settings menu, the chart refills a few seconds later. The air-quality gauge shows GOOD as a first segment (it looked empty before) and its number is the level (1-6).
- 1.9.14 Context gets air quality on its own, so its air warnings work without an air metric on the face; the option is now simply called "Air quality".
- 1.9.13 In North America, air quality uses the US index and its words (GOOD to HAZARDOUS); a short break in the rain no longer counts as dry (the next 75 minutes, or the next hour, must stay dry too).
- 1.9.12 Gusts warned before they arrive: Context now also uses the strongest gust forecast for the coming hour ("GUST ~72 KMH"), plus a Gusts next hour metric. To make room: the Body Battery 2-hour change, the solstice/equinox countdown and the Diamonds colon are removed (their slots show Body Battery and the next hour's gusts).
- 1.9.11 Steadier: one activity read per redraw, and one pass over the hourly forecast for snow, rain amounts and thunderstorms.
- 1.9.10 Fix: a crash outside Central Europe and the US when Context showed a rain or storm time ("RAIN BY 16:00").
- 1.9.9 Thunderstorm warnings from the forecast's thunderstorm codes: act now within the hour, ahead of its own rain within 2 hours, and a forecast within 6 hours ("TSTORM ~16:00"); a T-storm forecast metric and a Thunderstorm circle view. The second time zone (with Zulu) is removed to make room; its slots show the thunderstorm forecast.
- 1.9.8 Lighter: the thunderstorm-potential metric (storm energy, not a storm forecast) is replaced by metres descended in the same slots; the second time zone is calculated without a date object; the countdown's day and year are plain lists in the watch menu.
- 1.9.7 Three more act-now messages: HEAT (feels-like 40°+ or 38° in the shade), WINDCHILL (feels-like -28° or below), SNOW + GUSTS (snow with gusts of 56+ km/h).
- 1.9.6 Freezing rain warned an hour ahead ("ICE RAIN ~1H"), and hourly rain timing from the forecast amount (0.3 mm), so light drizzle codes no longer trigger rain messages.
- 1.9.5 Honest rain timing outside Central Europe and the US ("RAIN BY 16:00": the forecast there is hourly), and BMNT/EENT, the position and sun elevation replaced by visibility, rain in the last hour and tonight's low in the same option slots.
- 1.9.4 Context is more honest: fog only from a fog code (dense fog under 400 m first, FREEZING FOG below 0°), freezing rain only from its codes, no thunderstorm from storm energy alone, and "SETS 20:25" / "RISES 06:10" without weather.
- 1.9.3 The right side gauge moved 2 px inward, so it is no longer cut off by the bezel on the 45 mm Instinct 3 Solar.
- 1.9.2 Seconds in the circle after a wrist raise, with the dotted ring filling over the minute.
- 1.9.1 Context is about weather and light only (Body Battery removed); during steady rain it shows how much is still to come ("RAIN +14MM"); leaner Context code.
- 1.9 Context ordered by what to act on; approximate rain and snow timing with snow from the forecast; compact on-watch menu with current values; allocation-free clock.
- 1.8 Rain and snow start and stop times up to 12 hours ahead, Context, daily countdown.
- 1.7 Six European air-quality levels, Beaufort wind force, clearer thunderstorm-potential and pressure-drop wording, countdowns up to 2045.
- 1.6 Pressure in inHg, wind in knots, a month/day date format, rain and snow units that follow the temperature setting; watch temperature and side gauges always fill; internal optimisations.
- 1.5 Memory and stability: single-screen settings menu, wind compass, side-gauge fix.
- 1.4 Big text mode, 1/3/4-hour charts, smoother charts while resting.
- 1.3 Open-Meteo (no API key): thunderstorm potential, pollen, freezing level, snow, UV maximum, rain today.
- 1.2 Air quality, precipitation timing, Body Battery trend, sun elevation, chart minimum and maximum on wrist raise.
- 1.1 Countdown, intensity goal, new metrics.
- 1.0 Initial release.

## Store assets in this folder (1.9.26)
Regenerate: SAIRA_FONT_DIR=<Saira TTFs> python3 tools/store_images.py (everything below except the cover) and
tools/store_covers_topo.py (the cover). Faces come from tools/preview.py, kept in step with the watch.

Upload order suggested: cover, then hero, then the square images in this order.
- cover-500.png (500 x 500): the cover. Chart layout with a Context warning (GUST ~72 KMH) in an Instinct-style case on an orange contour map ("cover-4b-orange" in store_covers_topo.py).
- hero-1440x720.png: name, "for Instinct 3 Solar", a three-line pitch, "Free · Weather by Open-Meteo or Garmin", one large face.
- context-day.png (1440 x 1440): "A day with Context": the same face at five times of day (DRY 12H+, RAIN ~30M, GUST ~76 KMH boxed as a warning, LIGHT 0:26, RAIN +14MM).
- two-themes.png (1440 x 1440): "Dark or Light": one face split along a diagonal into the two themes.
- your-way.png (1440 x 1440): "690 options. Your way.": three different set-ups (Chart, Rows in the light theme, Chart at night) and six counts read from the real option lists.
- adventure-collage.png (1440 x 1440): Alpine, Rain, Sun (Rows + light theme + the rail), Night, each with three notes.
- anatomy-chart.png / anatomy-rows.png (1440 x 1440): each layout with numbered zones and what each can show (counts from the real option lists).
- pick-a-start.png (1440 x 1440): three set-ups (Hiker, Runner, Minimal), each with the 4-5 settings that make it, using the real setting and option names.
- raise-your-wrist.png (1440 x 1440): the same face at rest and after a wrist raise (seconds on the rail, exact gauge values, the chart's range).
- free.png (1440 x 1440): "Free. All of it.": no account, no unlock, no ads, all 690 options, no weather key.
- whats-new.png (1440 x 1440): "New in 1.9.26: the rail", its four kinds of reading. Replace it with each release.
- battery.png (1440 x 1440): "Gentle on the battery": one redraw a minute at rest, weather every 30 min by default, no GPS switched on, sun times at most every 15 minutes. Facts only, no battery-life numbers (none measured).
- app-icon-125.png: the small app icon (weather circle + the line 2 ramp).
- device-icon-128.png: optional on-device store icon, 128 x 128 px, black and white.
