# Solar Frontier (Instinct 3 Solar)

A watch face for the Instinct 3 Solar's 176 × 176, 1-bit MIP screen, fitted to the real visible panel. Two layouts in one app, chosen with the **Layout** setting: **Rows** (three progress rows) and **Chart** (three columns and a chart). `preview.png` shows both layouts in three states (normal, wrist raise, light theme); `preview-top.png` six top-slot combinations; `store/` the store images (cover-500.png, hero, eight screenshots).

## Shared by both layouts

Circle (20 views, default weather) · top block: moon (or phone / notifications / nothing) and the date with a larger day number, battery and the solar signal ramp, line 3 (the day outlook by default) · time with hours solid and minutes dithered / solid / outlined, and an optional colon.

- **Colon on the centre line.** The colon sits exactly on x 88, the face's centre, shared with the Chart layout's middle column and chart. Digits are placed by their ink (`source/TimeInk.mc`), so the gaps on both sides of the colon are equal.
- **Dotted arc.** Inside the circle, a run of dots shows a second value clockwise from the top (only filled dots are drawn): rain chance (Weather now), the current temperature between today's low and high, wind 0–50 km/h, heart rate between resting and max, the thunderstorm's approach over 6 hours, daylight left, the lunar cycle, pressure 950–1050 hPa. No arc where a mode already shows the value or has its own ring.
- **Wrist raise.** For the few seconds after a wrist raise (when the watch redraws every second anyway): Rows show % of goal and the heart-rate zone; both layouts show the exact gauge values just below the time, next to each gauge.
- **Over goal and no data.** Above 100% of a goal, the last bar cell becomes an arrowhead, and a side gauge gets a small arrow on top. Missing data in the rows shows as a hairline, never as 0%.
- **Unified icons** on one 11 px grid (steps, runner, heart, bolt, stress, sunrise).

## Layout: Rows

Three progress rows: icon, bar, value. Percentages use 10 cells (10% each), heart rate uses 5 cells (your training zones). Solid cells are done, dithered cells remain. Rows set to Off leave no gap: the rows in use are centred in the band.

## Layout: Chart (default)

Three columns with 15 px values (steps above 9,999 show as 15.0K) and a chart along the bottom: heart rate, stress, Body Battery, pressure, altitude, watch temperature, Pulse Ox or solar, over 1 or 4 hours. The column font and the solar history load only while Chart is selected. "Chart shows: Big text" (the default for new installs, with Context) replaces the chart with one line-3 metric in an 18 px font (chosen in "Big text shows"; the small font is used if a text is wider than 120 px). Columns set to Off leave no gap: two columns spread out with one divider, a single column is centred.

## Side gauges (both layouts)

A gauge is a bar (one value) or, with a "Range" option, three values: a block from the low to the high and a wide mark at the value now, on a dotted line. Ranges: temperature, feels-like, wind (to the day's strongest gust), UV, freezing level (mark above the block: it freezes where you are), and what the watch saw today: altitude, pressure, heart rate, Body Battery, stress, solar intensity, breaths a minute.

Two vertical gauges on the screen edges, filling from the bottom, with ticks at 25, 50 and 75% and the metric's glyph on top. **Gauge style**: Bar (a solid fill on a thin track, Enduro style) or Blocks (12 square blocks). Each side can show stress, Body Battery, watch battery, solar, steps goal, intensity goal, floors goal, move bar, daylight left, or be off. Above 100% of a goal, a small arrow tops the gauge.

## Settings

Same order on the watch (hold MENU > Watch Face > Customize > Settings) and in the Garmin Connect app, from the top of the face down. The phone app shows one page with longer, plainer wording (`pt` and `po` in `tools/settings_text.json`); the options below are the watch's. Wrist raise extras stand in two groups on the watch. Long option lists are grouped by theme (activity, health, weather, sun and moon, tactical and time, watch); units and limits are in the option names. The default is in bold.

**Theme**

| On the watch | In the phone app | Options |
|---|---|---|
| Theme | THEME: dark or light | **Dark**, Light |

**Top lines**

| On the watch | In the phone app | Options |
|---|---|---|
| Line 1 icon | TOP LINE 1: icon | **Moon**, Phone, Notifications, None, Alarm, Do Not Disturb, Bluetooth, Pressure drop |
| Line 1 text | TOP LINE 1: text | **Date**, Breaths/minute, Body Battery, Steps, Steps to goal, Altitude m/ft, Temp high/low, Night low, Feels like temp, Dew point temp, T-storm forecast, Pressure hPa+trend, Visibility km/mi, UV index, First/last light, Solar noon, Days to full moon, 2nd time zone, Watch sensor temp, Off |
| Date format | TOP LINE 1: how the date looks | **TUE 06**, 06 OCT, OCT 06, 06.10, Week number, Day of year, 10/06 |
| Line 2 number | TOP LINE 2: number | Heart rate bpm, Resting HR bpm, Stress, Body Battery, **Battery %**, Battery days left, Notifications, Off |
| Line 2 bar | TOP LINE 2: small bar | Heart rate zone, Stress, Body Battery, Steps vs goal, Intensity min/day, Intensity min/week, Humidity %, Rain chance %, Cloud cover %, Air quality, UV index, **Solar intensity**, Moon lit %, Battery %, Off |
| Rail shows | TOP LINE 2: thin line under it | Heart rate zone, Stress, Body Battery, Steps vs goal, Intensity min/day, Intensity min/week, Humidity %, Rain chance %, Cloud cover %, Air quality, UV index, Solar intensity, Daylight gone, Moon lit %, **Seconds (wrist raise)**, Day progress, Battery %, Off |
| Line 3 | TOP LINE 3 | Breaths/minute, Body Battery, Recovery time, Steps, ... (57 options; default **Day outlook: auto**) |

**Circle**

| On the watch | In the phone app | Options |
|---|---|---|
| Circle shows | CIRCLE | Heart rate bpm, Body Battery, Altitude m/ft, **Weather now**, Day outlook: auto, Day outlook: today, Day outlook: tomorrow, Next 3 hours, Tomorrow, Temp high/low, Rain chance %, Thunderstorm, Wind km/h or mph, Pressure hPa+trend, Next sunrise/set, Moon, Seconds (wrist raise), Prayer times (beta), Battery days left, Notifications, Off |

**Time**

| On the watch | In the phone app | Options |
|---|---|---|
| Time format | TIME: 12 or 24 hours | **Watch setting**, 24 hours, 12 hours, 12 hours, 09:05 |
| Minutes style | TIME: look of the minutes | **Dithered (Dark only)**, Solid, Outlined, Dithered always, Fill: Body Battery, Fill: Steps vs goal, Fill: Intensity/day, Fill: Intensity/week, Fill: Move alert, Fill: Floors vs goal, Fill: Humidity, Fill: Rain chance, Fill: Air quality, Fill: UV index, Fill: Daylight left, Fill: Moon lit, Fill: Battery % |
| Colon style | TIME: colon | No colon, Circles, **Squares**, AM/PM squares (12 h), Alert squares |
| 2nd time zone | TIME: second time zone | **Zulu (UTC)**, UTC-12, UTC-11, UTC-10, UTC-9, UTC-8, UTC-7, UTC-6, UTC-5, UTC-4, UTC-3:30, UTC-3, UTC-2:30, UTC-2, UTC-1, UTC+0, UTC+1, UTC+2, UTC+3, UTC+3:30, UTC+4, UTC+4:30, UTC+5, UTC+5:30, UTC+5:45, UTC+6, UTC+6:30, UTC+7, UTC+8, UTC+9, UTC+9:30, UTC+10, UTC+10:30, UTC+11, UTC+12, UTC+13, UTC+14 |

**Side gauges**

| On the watch | In the phone app | Options |
|---|---|---|
| Left gauge | SIDE GAUGES: left | Range: heart rate, Range: breaths/minute, **Stress**, Range: stress, Body Battery, Range: Body Battery, Steps vs goal, Intensity min/day, Intensity min/week, Move alert level, Floors vs goal, Range: altitude today, Range: temperature, Range: feels like, Humidity %, Range: freezing level, Rain chance %, Range: wind today, Range: pressure today, Cloud cover %, Air quality, UV index, Range: UV today, Solar intensity, Range: solar intensity, Daylight left, Moon lit %, Battery %, Off |
| Right gauge | SIDE GAUGES: right | Range: heart rate, Range: breaths/minute, Stress, Range: stress, **Body Battery**, Range: Body Battery, Steps vs goal, Intensity min/day, Intensity min/week, Move alert level, Floors vs goal, Range: altitude today, Range: temperature, Range: feels like, Humidity %, Range: freezing level, Rain chance %, Range: wind today, Range: pressure today, Cloud cover %, Air quality, UV index, Range: UV today, Solar intensity, Range: solar intensity, Daylight left, Moon lit %, Battery %, Off |
| Gauge style | SIDE GAUGES: blocks or bar | **Blocks**, Bar |
| Wrist raise extras | WRIST RAISE: also show exact values on | Rows+gauges+chart, Gauges+chart, Rows+chart, Chart only, Rows+gauges, Gauges only, Rows only, **Off** |

**Charts & rows**

| On the watch | In the phone app | Options |
|---|---|---|
| Layout | LOWER HALF: columns or rows | Rows, **Chart** |
| Chart shows | LOWER HALF: chart, or big text | Heart rate, 1 h, Heart rate, 3 h, Heart rate, 4 h, Stress, 1 h, Stress, 3 h, Stress, 4 h, Body Battery, 1 h, Body Battery, 3 h, Body Battery, 4 h, Pulse Ox, 1 h, Pulse Ox, 3 h, Pulse Ox, 4 h, Altitude, 1 h, Altitude, 3 h, Altitude, 4 h, Pressure, 1 h, Pressure, 3 h, Pressure, 4 h, Watch temp, 1 h, Watch temp, 3 h, Watch temp, 4 h, Solar (live), 1 h, Solar (live), 3 h, Solar (live), 4 h, **Big text**, Off |
| Big text shows | LOWER HALF: what the big text says | Breaths/minute, Body Battery, Recovery time, Steps, ... (57 options; default **Context**) |
| Column 1 | COLUMN 1, left | Heart rate bpm, Resting HR bpm, Breaths/minute, Pulse Ox %, ... (50 options; default **Intensity min/day**) |
| Column 2 | COLUMN 2, middle | Heart rate bpm, Resting HR bpm, Breaths/minute, Pulse Ox %, ... (50 options; default **Steps**) |
| Column 3 | COLUMN 3, right | **Heart rate bpm**, Resting HR bpm, Breaths/minute, Pulse Ox %, ... (50 options; default **Heart rate bpm**) |
| Row 1 | ROW 1, top (if you chose rows) | Heart rate zone, Stress, Body Battery, **Steps vs goal**, Intensity min/day, Intensity min/week, Move alert level, Floors vs goal, Humidity %, Rain chance %, Cloud cover %, Air quality, UV index, Solar intensity, Daylight left, Moon lit %, Battery %, Off |
| Row 2 | ROW 2, middle (if you chose rows) | Heart rate zone, Stress, Body Battery, Steps vs goal, Intensity min/day, **Intensity min/week**, Move alert level, Floors vs goal, Humidity %, Rain chance %, Cloud cover %, Air quality, UV index, Solar intensity, Daylight left, Moon lit %, Battery %, Off |
| Row 3 | ROW 3, bottom (if you chose rows) | **Heart rate zone**, Stress, Body Battery, Steps vs goal, Intensity min/day, Intensity min/week, Move alert level, Floors vs goal, Humidity %, Rain chance %, Cloud cover %, Air quality, UV index, Solar intensity, Daylight left, Moon lit %, Battery %, Off |
| Wrist raise extras | WRIST RAISE: also show exact values on | Rows+gauges+chart, Gauges+chart, Rows+chart, Chart only, Rows+gauges, Gauges only, Rows only, **Off** |

**Weather**

| On the watch | In the phone app | Options |
|---|---|---|
| Weather source | WEATHER: from where, how often | Garmin, Open-Meteo 5 min, Open-Meteo 10 min, Open-Meteo 15 min, Open-Meteo 20 min, **Open-Meteo 30 min**, Open-Meteo 45 min, Open-Meteo 60 min |

**Goal & countdown**

| On the watch | In the phone app | Options |
|---|---|---|
| Intensity goal/day | GOAL: intensity minutes a day | **Auto (week / 7)**, 15 min, 20 min, 30 min, 45 min, 60 min, 90 min |
| Countdown day | COUNTDOWN: day | 1, 2, 3, 4, ... (31 options; default **25**) |
| Countdown month | COUNTDOWN: month | JAN, FEB, MAR, APR, MAY, JUN, JUL, AUG, SEP, OCT, NOV, **DEC** |
| Countdown year | COUNTDOWN: year | **2026**, 2027, 2028, 2029, 2030, 2031, 2032, 2033, 2034, 2035, 2036, 2037, 2038, 2039, 2040, 2041, 2042, 2043, 2044, 2045, Every day |
| Countdown time | COUNTDOWN: time | 00:00, 00:15, 00:30, 00:45, ... (96 options; default **09:00**) |

Line 1 can show the date, the thunderstorm forecast (with a storm-icon glyph: "[storm]16:00", "NO STORM") or one of 16 short metrics (only those that fit its ~73 px); the icon is left out when both don't fit. Wrist raise extra values switches three things independently: the Rows layout's percent of goal and heart-rate zone ("Rows"), the Chart layout's side-gauge values ("gauges") and its chart range ("chart"). With "chart" on, the chart shows its lowest value (left edge) and highest value (right edge) in its unit, in the space beside it. Open-Meteo can update every 5 to 60 minutes (new installs: 30); shorter intervals use more battery. **Rail shows** turns the line under row 2 into a gauge: the seconds after a wrist raise (a 3 px bar filling over the minute, about 2 seconds per dot; the default), daylight gone (sunrise to sunset, dots at night), the day's progress, or one of the line 2 bar's readings (a 1 px line), or Off (the plain line).

**Prayer times**

| Setting | Options |
|---|---|
| Prayer times (beta); phone: PRAYER TIMES: tradition (beta) | **Off**, Catholic: Angelus, Hindu: Rahu Kaal, Jewish: zmanim, Hebrew: zmanim (the Jewish times with Hebrew names), Muslim: Egypt, France (UOIF 12), Gulf, Indonesia, Malaysia, ISNA, ISNA Hanafi, Karachi, Karachi Hanafi, Morocco, Portugal, Russia, Umm al-Qura, World League, World League Hanafi, Arabic (the Muslim times with Arabic names): Egypt, France (UOIF 12), Gulf, ISNA, Jordan, Morocco, Tunisia, Umm al-Qura, World League, Orthodox: fast days, Orthodox: old calendar. Hanafi: the later Asr |

Pick the tradition, then choose "Prayer times (beta)" on Line 3, in Big text or in the Circle ("Religious date (beta)" on Line 3 or in Big text). The Hijri date is that of the Umm al-Qura calendar (Saudi Arabia); countries that go by their own moon sighting can be a day behind it. Times are calculated from the watch's last position and can differ by a few minutes from a printed local timetable, which goes first. They are for orientation, not a ruling: local custom (candle lighting other than 18 minutes before sunset, holiday candle lighting, Ramadan start by sighting, wine/oil/fish days) is not included.

## Day outlook

One short text for what sets a day apart, on line 3, as big text or in the circle: **auto** (today until 18:00, then tomorrow), **today** or **tomorrow**. A weekday in front means tomorrow ("THU RAIN 12MM"), no weekday today ("RAIN 12MM"); a time at the end is today's peak, while it is still ahead ("HIGH 24° 16:00"). The circle has the weekday as its title on both days. The first that applies:

| Text | When |
|---|---|
| TSTORM | a thunderstorm code in the day's forecast |
| SNOW 4CM | 1 cm of new snow or more |
| RAIN 12MM | 1 mm of rain and showers or more |
| GUST 62 | gusts of 55 km/h or more, in the watch's unit (with the time) |
| FROST -3° | a low of 0° or below, after a day whose low was above 0° |
| 5° COLDER / WARMER | the high differs by 3 °C or more from the day before |
| UV 8 | UV 6 or more (with the time) |
| AIR POOR / V.POOR / SEVERE | the day's worst hour at level 4, 5 or 6 (European index, or the US index in North America) |
| 6H SUN / NO SUN | 6 hours of sunshine or more / less than one |
| HIGH 24° | otherwise (with the time) |

The circle shows the weekday, an icon and one value; there the air is a level ("AIR 5") and colder or warmer a small triangle. Everything but the high needs Open-Meteo. Context shows the same text on calm days, unless the face already shows the day outlook.

## Mountain metrics

**Freezing margin** (0° with an up triangle: the freezing level is that far above you; down triangle: you are already above it; from the forecast freezing level and the watch's altitude) and **Feels + wind** (feels-like temperature and wind speed together). Available in line 3 and as big text.

**Seconds** (line 3 or big text): SEC 42 while the watch is awake after a wrist raise (the face redraws every second then), SEC -- while it rests.

**Position**: the watch's own GPS fix when it is under 2 hours old (checked every 15 minutes), otherwise Garmin's weather position (which may be a weather station), otherwise the last activity's position. **Off-grid weather**: Open-Meteo forecasts (today's high/low, UV max, rain today, freezing level, snow 24 h, pollen, Tomorrow) are kept up to 12 hours (past midnight, tomorrow's high/low become today's until the next fetch); current conditions and the next hours expire after two update intervals plus 10 minutes. After a server error the face retries every 5 minutes; without the phone or a position it keeps the normal interval. **Pressure** shows the live sea-level pressure (the station pressure if the watch has no sea-level value), read each minute without a history read; the 3-hour change, trend arrow and storm alert compare the pressure history (station pressure, like with like), read every 15 minutes. **Sun times** are worked out with the face's own formula (within about 2 minutes of NOAA's) when the face is shown and when the watch goes back to sleep, at most every 15 minutes, not in the minute's redraw; where the sun does not rise or set, **POLAR DAY** or **POLAR NIGHT** is shown. The Body Battery and Battery days circle views show their level with the dotted arc. **Descended m/ft today** is a column option, **Day of year** a date format. **Units** follow the watch: temperature (°C/°F), distance (km/mi, also wind km/h or mph and visibility), elevation (m/ft); rain and snow follow the temperature setting (inches with °F, mm and cm with °C), so the UK gets millimetres. Pressure in inHg and wind in knots are separate line-3 / big-text options; "10/06" is a month/day date format. **Thunderstorm potential** (TSTORM LOW / MOD / HIGH / V.HIGH) is estimated from the forecast's CAPE and is not an official warning; the **Pressure drop** icon marks a falling barometer. **Air quality** uses the six European levels (GOOD, FAIR, MODERATE, POOR, V.POOR, EXTREME), or in North America the US index (GOOD, MODERATE, SENSITIVE, UNHEALTHY, VERY BAD, HAZARDOUS). **Wind force (Bft)** follows the official Beaufort limits. The countdown can be set up to 2045. **Rain / dry change** (line 3, columns, big text) tells when it turns wet or dry, approximately on purpose: "RAIN ~25M" counts down (in 5-minute steps) to the start of the 15-minute block in which precipitation of at least 0.1 mm is forecast to begin (Open-Meteo, 2 hours ahead; outside Central Europe and North America these blocks are often interpolated from hourly data), then hourly up to 12 hours ("RAIN ~4H", "DRY 12H+"); while it rains, "DRY ~25M", or "RAIN +14MM" when no end is forecast within 12 hours (the rain or snow still to come in those hours; "RAIN 12H+" if under 0.5 mm). Once the forecast moment passes without a new forecast it says "RAIN DUE". Real 15-minute forecasts exist only for the US (HRRR) and Central Europe (ICON-D2, AROME); elsewhere (for example in Romania) the 15-minute data is hourly data spread out, so the face uses the hourly forecast there and says the hour the change will have happened by: "RAIN BY 16:00" (it may start any time in that hour), "DRY BY 18:00"; columns show the hour. An hour counts as wet from 0.3 mm of rain, showers or snow (the hourly amount), not from the weather code, whose drizzle codes (51+) include trace amounts. SNOW comes from the forecast's snowfall (or the hourly weather code), otherwise from the temperature (1 °C or below). **Context** (line 3, big text) shows the weather or light message most likely to change what you do next: first anything to act on now (gusts of force 8+ now or forecast within the hour, "GUST ~72 KMH"; a thunderstorm forecast within the hour, snow with gusts of 15.6+ m/s "SNOW + GUSTS", gusts of force 8+, heat "HEAT 41°" at feels-like 40°+ or air 38°+, windchill "WINDCHILL -30°" at feels-like -28° or below, dense fog: a fog code and visibility under 400 m, EXTREME air quality, freezing rain or drizzle: its forecast codes, now or within the hour, "ICE RAIN ~1H"), then under 30 minutes of light left, rain or snow starting or stopping within 2 hours, light running out ("LIGHT 1:20"), conditions worth adapting to (force 7 gusts, fog, UV 8+, POOR air or worse), and when nothing matters a calm default: the day outlook if it stays dry for 12 hours (unless the face shows it already), otherwise the dry/wet outlook ("DRY 12H+", "DRY ~3H", or "RAIN +14MM" when it rains with no end in 12 hours), or without weather the next sun event ("SETS 20:25", "RISES 06:10"). Fog needs a fog code (model visibility alone drops in humid air without fog); below 0° it says FREEZING FOG. Context never claims a thunderstorm from storm energy (CAPE) alone, which is not a storm forecast; the T-storm potential metric still shows that energy. Weather messages disappear when the forecast is too old; none of them is an official warning. The countdown can repeat **every day** (choose DAILY as the year): it counts to that time each day, then T+ until midnight. The circle can show **Seconds (wrist raise)**: large seconds for the few seconds after a wrist raise, with the dotted ring filling over the minute; at rest the circle stays empty, so nothing is redrawn every second (always-on seconds would need about 0.45 kB more). The right side gauge sits 2 px further in than a mirror of the left one: on the Instinct 3 Solar 45 mm the bezel covers the outermost columns on the right. In 1.9.5, BMNT/EENT, the latitude/longitude and the sun elevation gave their option slots to **Visibility km/mi** and **Rain last 1h mm/in** (line 3) and **Night low** (line 3, line 1, columns: tonight's low, tomorrow's minimum). In 1.9.8 the **T-storm potential** metric (storm energy, CAPE) gave its slots to **Descended m/ft today** (line 3: "DOWN 420 M"). In 1.9.9 the **second time zone** (with Zulu) gave its slots to the **thunderstorm forecast** (line 1, line 3, big text) and a **Thunderstorm** circle view (start time, ring filling as it nears); the zone setting is retired (its storage number k8 stays reserved). Thunderstorms come from the forecast's codes 95-99 within 6 hours: act now within the hour, above its own rain within 2 hours. In 1.9.12 **BB change last 2h** became plain **Body Battery**, **Solstice/equinox** became **Gusts next hour** ("GUST ~72 KMH", the strongest gust forecast for the coming hour), and the Diamonds colon was removed (a stored Diamonds falls back to Squares). In 1.9.15 the air-quality gauge shows the level as sixths (GOOD fills the first sixth instead of looking empty) and the number under it is the level 1-6; the 3-hour pressure trend and the stress and Body Battery reads moved out of the minute's redraw (wrist raise, sleep; in a redraw only as a fallback), and after the settings menu the chart refills at the next quiet moment (about 10 s). In 1.9.14 the option is simply called **Air quality**, and Context fetches air data on its own (no air metric needed for its air warnings). In 1.9.13 air quality uses the **US index** in North America (GOOD, MODERATE, SENSITIVE, UNHEALTHY, VERY BAD, HAZARDOUS: the same six levels, so Context's thresholds hold), and a change from rain to dry only counts when the next 75 minutes of 15-minute data (or the next hour of hourly data) stay dry too. In 1.9.16 the rain chance (next 3 hours) and the gusts look only ahead, hourly-forecast regions take "now" from the hour in progress ("DRY BY" is the start of the first dry hour), and with Garmin weather the Next 3 Hours and Tomorrow circles say OPEN METEO; altitude is read live (the history only when there is no live value), and SpO2 and the watch temperature are read with stress and Body Battery. In 1.9.17 the moon (16 phases in the circle, 8 on line 1), the wind arrow (16 directions), the high/low triangles and the colon became glyphs of the icon font: fonts live in the watch's graphics pool, not in the app's memory (measured in the simulator), so their code no longer takes room. **Times** follow the face's Time format; Zulu is always 24-hour, and the 2nd time zone adds A/P in 12-hour mode. In 1.9.20 the **2nd time zone** came back (line 1, line 3, big text; storage number k8 holds the zone): Zulu ("Z 07:12") or a fixed offset from UTC-12 to UTC+14 with the half-hour zones ("+3 10:12", "-3:30 6:42P"); a fixed offset does not follow daylight saving.

## Weather source

After a failed fetch (for example ERR503, a busy server), the face retries every 5 minutes until a fetch succeeds, then returns to the chosen interval.

Open-Meteo (default, every 30 minutes on new installs; until its first forecast arrives, Garmin's weather is shown; free, no account or key) or Garmin: a background task makes one weather request (current conditions, the next 24 hours, yesterday, today and tomorrow, and the next hour in 15-minute steps) and, only while air quality, pollen, Context or the day outlook is shown, one air-quality request, at the chosen interval (5 to 60 minutes; source and interval are one setting) while the phone is connected. Every weather value then comes from Open-Meteo; the watch only supplies the position. Weather data by Open-Meteo.com (CC BY 4.0); air quality and pollen from the Copernicus Atmosphere Monitoring Service (CAMS) via Open-Meteo.


**If the weather doesn't show**, the Next 3 Hours and Tomorrow circles show the reason: NO GPS (no position yet: start an outdoor GPS activity for a minute), NO DATA (no forecast yet: wait for the next update), or ERR with a number. Negative numbers are Garmin's communication errors: ERR-104 the watch can't reach the phone (Bluetooth off or Garmin Connect closed), ERR-2 or ERR-300 no answer in time (retried at the next update), ERR-402 or ERR-403 the reply was too large for the watch's memory. Positive numbers come from Open-Meteo: ERR429 too many requests (clears by itself), ERR500 to ERR503 the server is busy (retried after 5 minutes). AIR ERR with a number means the same for the air-quality request. Garmin's weather source gives the current conditions only (temperature, feels-like, today's high and low, rain chance, wind, humidity); Next 3 Hours, Tomorrow and every forecast-based value and Context message need Open-Meteo.
## Settings on the phone, units, and publishing

On the watch, the settings show one entry per screen: the group, then each setting with its current value, then its options (the stored one marked CURRENT). UP and DOWN move, GPS opens a group or a setting or saves the option shown, BACK cancels or goes up a level; BACK at the top hands back to the watch, which closes the settings. The countdown time is set in two steps, hour then minutes; choosing DAILY as the countdown year makes it repeat every day. The menu keeps no label cache: it loads only the option list of the setting on screen, so it uses little memory (compact design suggested in the ChatGPT review, adapted).

- **Phone settings.** All settings are stored as properties, so faces installed from the Connect IQ Store can be configured in the Garmin Connect app as well as on the watch (`resources/settings/`, generated by `tools/make_project.py`).
- **Limits.** Pollen covers Europe only, during the pollen season (otherwise "POLLEN --"). Thunderstorm risk is the atmosphere's storm energy (CAPE, J/kg) over the next 6 hours: LOW below 300, MOD below 1000, HIGH below 2500, SEVERE above; it is not lightning detection. The free Open-Meteo service is for non-commercial use (under 10,000 calls a day; the face makes at most 576).
- **Weather check.** With an Open-Meteo weather source, while there is no fresh data the weather values show "--", and the circle (Weather now, Next 3 hours, Tomorrow) shows why: NO DATA (nothing arrived yet; normal for the first interval), NO GPS (no position yet) or ERR followed by the error number (for example ERR-104: phone not connected). A successful fetch clears it.
- **Units.** Temperature, distance (and wind), and altitude follow the watch's unit settings.
- **Store package.** `.\build.ps1 -Export` (or `./build.sh --export`) writes `bin/SolarFrontier.iq`, signed with your developer key; keep that key, every update must use it.
- **Store listing.** `store/STORE.md` has the name, description and permission notes; `store/` also holds the store icon and screenshots.

## Build and install

1. SDK Manager with the **Instinct 3 Solar 45mm / 50mm** device and Java 17+.
2. From this folder: `powershell -ExecutionPolicy Bypass -File .\build.ps1` (Windows) or `./build.sh`. Add `-Sim` / `--sim` for the simulator (**File > View Memory** shows memory use).
3. In `GARMIN/APPS`, delete any older `SolarVanguard.prg` or test faces, copy in `bin/SolarFrontier.prg`, unplug, and pick **Solar Frontier**. It has its own app ID, so its settings start at the defaults.

## Notes

- Permissions: SensorHistory, UserProfile (heart-rate zones), Positioning (sunrise/sunset), Background and Communications (Open-Meteo weather).
- Regenerate fonts, icons and menu text with `python3 tools/make_project.py` (Saira Semi Condensed TTFs in `tools/fonts/`, Python 3 with Pillow); `python3 tools/preview.py` redraws the previews, `python3 tools/store_images.py` the store images and `python3 tools/store_covers_topo.py` the cover.
- Fonts: Saira Semi Condensed by Omnibus-Type, SIL Open Font License (`OFL-SairaSemiCondensed.txt`).

- `tools/store_images.py`: the store images and the 125 px icon (listed in `store/STORE.md`); `tools/store_covers_topo.py`: the cover.

## Devices

Built for the **Instinct 3 Solar, 45 mm and 50 mm** (Connect IQ ID `instinct3solar45mm`, which Garmin uses for both sizes); `manifest.xml` lists only this device.

The Instinct 2 and 2X (`instinct2`, `instinct2x`) have the same 176 x 176 screen and could be added later: nothing in the face needs API 4 (everything newer is checked with `has`), so it would mean adding the two products and setting `minApiLevel` to 3.3.0, then testing memory, settings and weather in the simulator (`.\build.ps1 -Device instinct2 -Sim`). The Instinct 2S (156 x 156) would need its own layout.

## Licences and credits

**Code:** Solar Frontier is free software under the **GNU General Public License v3.0 or later** (see `LICENSE`). You may use, study, change and share it; if you distribute a modified version (on GitHub, in the Connect IQ store or anywhere else), you must publish its complete source under the same licence.

**Fonts:** the bitmap fonts in `resources/fonts/` ("Solar Frontier Pixel") are a Modified Version of **Saira Semi Condensed** by Omnibus-Type, under the **SIL Open Font License 1.1** (see `OFL-SairaSemiCondensed.txt`). They are renamed because the licence reserves the name "Saira" for the original font. To regenerate them, download Saira Semi Condensed from Google Fonts and set `SAIRA_FONT_DIR` (see Build).

**Weather data:** Open-Meteo.com (CC BY 4.0); air quality and pollen: Copernicus Atmosphere Monitoring Service via Open-Meteo. Free for non-commercial use.

**Trademarks:** Garmin, Instinct and Connect IQ are trademarks of Garmin Ltd. This project is not affiliated with or endorsed by Garmin.

**If you publish your own version:** generate a new app ID (a new UUID in `manifest.xml`) so it doesn't clash with Solar Frontier in the Connect IQ store, use your own developer key, and keep the licence notices.

Written with the help of AI assistants (Anthropic's Claude, OpenAI's ChatGPT).

## Your own language

Solar Frontier is in English, with Arabic and Hebrew names for prayer times and religious dates. You may make your own version in your language, or send a translation back: [TRANSLATING.md](TRANSLATING.md) says where the words are, what the watch can show, and what the licence asks. In short: if you share your version, publish its full source under the same licence, keep the notices, and use your own app id, key and name.

## Adding a watch model

Since 1.9.23 the face targets one model, `instinct3solar45mm`, and its code no longer asks the watch whether a
feature exists (`has :solarIntensity`, `has :floorsClimbed`, `SensorHistory has :get...History`, and so on): that
watch has all of them, and the checks cost about 0.3-0.5 kB. Before adding another model to `manifest.xml`, put the
checks back for every feature that model lacks (for example solar intensity on a watch without solar charging),
or the face crashes there. The checks for missing values (null) are unchanged. The background weather service
(`WeatherService.mc`) kept its checks.

## If you see "--"

- **Weather values:** the first forecast has not arrived yet (it needs your phone nearby and a GPS fix once), or the value only exists with Open-Meteo (Weather source: Garmin). The circle says why: NO GPS, NO DATA or ERR + a code.
- **Body values** (stress, Body Battery, Pulse Ox, respiration): the watch has not measured them yet, or the measurement is switched off on the watch.
- **Sun times, altitude:** no position yet. Start any GPS activity once, or wait for the weather to bring one.
- **Air quality:** AIR ERR + a code means the air-quality request failed; pollen exists only in Europe, in season.

## Store release checklist

Every store release zip carries the whole `store/` folder, regenerated for that version:

1. Update `store/STORE.md`: the description (under 4,000 characters), "What's new" (the WHAT'S NEW block) and the version history, one short line per version: together under 4,000 characters (details go in CHANGELOG.md).
2. Regenerate the images: `SAIRA_FONT_DIR=<Saira TTFs> python3 tools/store_images.py` (listed in `store/STORE.md`) and, if the face's look changed, `tools/store_covers_topo.py` for `cover-500.png`. If the face changed, bring `tools/preview.py` in step with the watch first.
3. Keep the five-image set and its style (see "Store image style" below). Replace only `whats-new.png` (`whats_new()` in store_images.py) with the new version's features; the other four change only when the face does.
4. Check the counts on options-free.png, layout.png and the anatomy images (read from `tools/settings_text.json`) and the "781 options" total (`OPTIONS` in store_images.py, the same number as in the store description).
5. The live zip carries the LIVE app id, the beta zip the BETA id (see APP-IDS.md); the store folder is the same in both.
6. Pack the images in upload order: `python3 tools/store_pack.py store-images-<version>.zip`. It stops if an image is missing, has the wrong size or is over 150 kB. Look at every image before sending it.

### Store image style

The store takes five images. Each answers one question, in this order:

| # | File | Question it answers |
|---|---|---|
| 1 | context.png | Why this face? What Context is, what it does, what you do. |
| 2 | whats-new.png | What is new in this version? Replaced with every release. |
| 3 | layout.png | What is each part, and how do I read it? |
| 4 | options-free.png | What does it cost? How different can it look? Six faces. |
| 5 | how-to-read.png | What do the signs mean, what does a wrist raise add, where are the settings? |

- One idea per image. A short headline in capitals with a full stop, one line under it, then the proof.
- Show the face as the watch draws it (`tools/preview.py`), never a mock-up of something it cannot do.
- 1440 x 1440, Saira Semi Condensed. Dark background, white text, orange for headings, badges and outlines; options-free.png is the only light one. The footer has the name on the left and the watch on the right.
- Plain words that somebody new understands, and no em dashes. Say what a sign means, not how it is made.
- whats-new.png has the layout of context.png: the face and three short answers on the left, the messages on the right.
- Every number comes from the settings and every example is something the face can show.
- A new feature starts on whats-new.png. If it earns a permanent place, it goes into one of the other four, or replaces one: never a sixth.
- All other images are extras for GitHub, the forum and replies to users.

## Building your own copy

Everything needed to build is in this repository: the app class and views in `source/`, `manifest.xml`, `monkey.jungle`, the resources, and `tools/settings_text.json` with `tools/make_project.py` (which writes the settings files from it). Build with `build.sh` or `build.ps1` and your own developer key; no key is included, and none is needed for the weather (Open-Meteo has no API key).

If you sideload your own build next to the store version, give it its own app id first: replace the id in `manifest.xml` with a new UUID (for example from `uuidgen`) and change `AppName` in `resources/strings/strings.xml`. With the store id, the watch treats both as the same app.

The code is GPLv3 (see LICENSE); the fonts are Saira Semi Condensed under the SIL Open Font License (see OFL-SairaSemiCondensed.txt). The Arabic words in tools/arabic are set in Tajawal (OFL-Tajawal.txt), also under the SIL Open Font License, and the Hebrew ones in tools/hebrew in Heebo (OFL-Heebo.txt).
