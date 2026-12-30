# Solar Frontier: Connect IQ Store listing

## App name
Solar Frontier

## Short description
An adventure watch face that shows what matters next.

## Description (paste into the store)

MOST WATCH FACES SHOW NUMBERS. THIS ONE TELLS YOU WHAT MATTERS NEXT.
Solar Frontier watches the rain, wind, light and air pressure for you, and says it in one short line. Drawn pixel by pixel for the Instinct 3 Solar (45 and 50 mm), with a big time you can read at a glance. Every option is free.

CONTEXT: YOUR EYE ON THE SKY
Out of everything it checks, it shows the one message most likely to change what you do:
- Act now, in a box: "GUST ~72 KMH", "TSTORM ~16:00", "FREEZING RAIN", "HEAT 41°".
- Plan ahead: "RAIN IN 30M", "DRY IN 25M", "LIGHT 25M" (daylight left), "SNOW >1800 M" (snow just above you).
- "BARO FALLING": pressure is dropping fast, a storm sign. It works without a phone.
- "DRY 12H+": nothing to worry about.

DAY OUTLOOK: KNOW YOUR DAY
What makes today different and, from 18:00, tomorrow:
- "7° WARMER", "RAIN 12MM": no day in front means today.
- "THU 5° COLDER": a day in front means tomorrow.
- "HIGH 24° 16:00": a time at the end is when today's peak is due.

READY FROM THE START
Install it, keep your phone nearby and the weather arrives by itself. The day outlook is on line 3, Context in large letters at the bottom, the weather now in the circle.

HOW TO READ IT
- Dots in the weather circle: the chance of rain. A full ring is 100%.
- The line under the battery: solid is gone, dotted is left.
- Side gauges: more blocks, more of it. Or low, high and now: the block is today's range, the wide mark is now.
- "~" means forecast, not measured. "--" means no value yet.
- Raise your wrist: the seconds run along the line. Switch on "Wrist raise" to see exact gauge values and the chart's range too.

MAKE IT YOURS
781 options, in Garmin Connect or on the watch (hold MENU > Watch Face > Customize > Settings):
- Circle: 20 views, such as weather, tomorrow, wind, moon, heart rate or altitude.
- Line 3 or large letters: 56 readings.
- Lower half: three numbers over a history chart (heart rate, stress, Body Battery, pressure, altitude and more) or large text, or three progress bars.
- Minutes that fill up with your steps, battery or Body Battery.
- Dark or light, 12 or 24 hours, a second time zone, a countdown.

WHAT IT CAN SHOW
- Sky: feels-like, wind, gusts, rain, snow, UV, air quality, pollen (Europe), freezing level, visibility.
- Light: sunrise, sunset, first and last light, golden hour, moon.
- Mountain: altitude, metres climbed and descended, pressure and its trend.
- You: heart rate and zone, Body Battery, stress, Pulse Ox, steps, floors, intensity, recovery.
- Prayer times (beta, off at first): Muslim, Jewish, Catholic, Hindu, Orthodox. Your local timetable goes first.

WEATHER
From Open-Meteo: free, no account, no key. Every 30 minutes, or 5 to 60. With Garmin's own weather you get the current conditions, but no day outlook and only part of Context.
If it doesn't show, the circle says why:
- NO GPS: start an outdoor activity for a minute.
- NO DATA: wait for the next update.
- ERR-104: the phone is out of reach.
- Other ERR numbers: usually a busy server. It tries again by itself.

GOOD TO KNOW
- It cannot vibrate or sound an alarm, and its messages are not official warnings.
- Permissions: health data, location (sun and weather), background and internet (weather).
- Weather: Open-Meteo.com (CC BY 4.0). Air and pollen: Copernicus CAMS.

A personal project, built with the help of AI and shared for free. If it helps you outdoors, a review helps others find it.

## What's new (paste from WHAT'S NEW to the end of the version history; together under 4,000 characters)

WHAT'S NEW IN 1.12

One short line now tells you what makes today or tomorrow different.

PLEASE CHECK YOUR SETTINGS AFTER THE UPDATE
- Your settings should carry over, but this version reorganizes some of them, and an update can occasionally reset a watch face. If something looks different, please set it again. Sorry for the extra minute.
- If your weather updated at an interval other than 30 minutes, please choose it again: that one does reset.

DAY OUTLOOK
- "7° WARMER", "RAIN 12MM": no day in front means today, compared with yesterday.
- "THU 5° COLDER", "THU GUST 62": a day in front means tomorrow.
- "HIGH 24° 16:00": a time at the end is when today's high, UV or strongest gust is due.
- It picks what stands out most: storm, snow, rain, strong gusts, frost, a jump in temperature, high UV, poor air or sunshine. On a quiet day you see the high.
- Choose auto (today until 18:00, then tomorrow), today or tomorrow, on line 3, as big text or in the circle.
- Context shows it too, on calm days when it has nothing to warn about.

EASIER SETTINGS
- In the phone app, settings follow the face from top to bottom, in plainer words.
- Dark or light, and the style of the side gauges, are two settings again.
- Weather source and update time are now one setting.

ALSO
- New installs start with the day outlook on line 3 and Context in large letters. Try it: Line 3 = Day outlook: auto, Chart = Big text, Big text = Context.
- After a wrist raise, the chart's low and high are easier to read.
- After midnight, today's highest UV, rain and strongest gust no longer wait for the next forecast.
- The day outlook needs Open-Meteo and starts with the next forecast.

NEW IN 1.11
- Minutes that fill up with a value: 13 choices, from Body Battery and steps to daylight left.
- Side gauges with today's low, high and now: temperature, wind, UV, altitude, heart rate and more.
- A colon that shows AM or PM, or alerts.

NEW IN 1.10
- Prayer times and religious dates (beta), off until you want them: Catholic, Hindu, Jewish, Muslim (12 methods) and Orthodox. Your local timetable always goes first.
- Recovery time after training, nautical dawn and dusk, and your position.
- Clearer Context messages. Only what needs action now comes in a box.

EARLIER VERSIONS
- 1.9: Context, the line that warns you about storms, gusts, rain, ice, heat and fading light. Second time zone, thunderstorm forecast, 12-hour time.
- 1.1 to 1.8: Open-Meteo weather, air quality, pollen, rain timing, history charts, big text, countdown.
- 1.0: first release.

## Store assets in this folder (1.12)
Regenerate: SAIRA_FONT_DIR=<Saira TTFs> python3 tools/store_images.py (everything below except the cover) and
tools/store_covers_topo.py (the cover). Faces come from tools/preview.py, kept in step with the watch.

The store takes five screen images (developers report 150 kB each). Upload order:
0. cover-500.png (500 x 500) and hero-1440x720.png.
1. context.png: "Context. One line that tells you what matters next": what it is, what it does, and its messages in three steps (act now, plan ahead, all good). The reason to install.
2. whats-new.png: the current version ("Know your day. New in 1.12"), in the layout of context.png: the face, what it is, where it goes, what you do, and its messages. Replaced with each release.
3. layout.png: "Find your way": ten numbered parts, what each shows and how to read it (fills, ranges, the line, dots), and the Rows layout.
4. options-free.png: "781 options. All of them free." and six different faces (every day, mountains, summer, training, prayer times, winter nights).
5. how-to-read.png: "How to read it": six signs, what a wrist raise adds, and where the settings are.

More images, not in the store (for the GitHub page, forum posts, replies to users), all 1440 x 1440:
- prayer-times.png (the five traditions, Arabic and Hebrew; in the store up to 1.11), weather-help.png (three steps, and what NO GPS, NO DATA and the ERR numbers mean), pick-a-start.png (three set-ups), context-day.png, anatomy-chart.png, anatomy-rows.png, raise-your-wrist.png, two-themes.png, battery.png.

- app-icon-125.png: the small app icon (weather circle + the line 2 ramp).
- device-icon-128.png: optional on-device store icon, 128 x 128 px, black and white.
