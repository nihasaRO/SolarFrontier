import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Background;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.UserProfile;
import Toybox.WatchUi;
import Toybox.Weather;

// Solar Frontier: watch face for the Instinct 3 Solar (176 x 176 px, 1-bit MIP).
// Shared: weather circle (15 modes, plus Off), top block (date, battery + solar signal ramp, sun),
// time with an optional colon, and two vertical side gauges (Enduro-style bar or blocks,
// ticks at 25/50/75 %). Lower part, chosen by the Layout setting:
//  Rows   three progress rows (icon, bar, value); 10 cells for percentages, 5 for HR zones.
//  Chart  three columns and a chart.
class SolarFrontierView extends WatchUi.WatchFace {

    private const CX = 88;
    private const GRAPH_X = 35;            // Rim chart, centred on x 88
    private const GRAPH_BOTTOM = 168;      // first row below the bars (the bottom edge is free now)
    private const GRAPH_BARS = 54;
    private const GRAPH_MAX_H = 20;
    private const SOLAR_LEN = 240;         // solar samples, one a minute (4 hours)
    private const DAYS = "SUNMONTUEWEDTHUFRISAT";       // 3 letters each: one string, not 7
    private const MONTHS = "JANFEBMARAPRMAYJUNJULAUGSEPOCTNOVDEC";
    private const SYNODIC = 29.530588853;  // days
    private const NEW_MOON = 947182440;    // 2000-01-06 18:14 UTC

    // Garmin weather condition (0..53) -> icon group:
    // 0 clear, 1 partly cloudy, 2 cloudy, 3 rain, 4 snow, 5 storm, 6 fog, 7 wind
    private const WX_MAP = [ 0, 1, 2, 3, 4, 7, 5, 3, 6, 6, 4, 3, 5, 3, 3, 3, 4, 4, 3, 3,
                             2, 3, 1, 0, 3, 3, 3, 3, 5, 6, 6, 3, 7, 6, 4, 6, 7, 6, 6, 6,
                             0, 7, 7, 4, 3, 3, 4, 3, 4, 3, 3, 4, 1, 2 ]b;

    // Row layout
    private const ROW_Y = 123;       // first row top
    private const ROW_PITCH = 15;
    private const ROW_ICON_X = 28;
    private const ROW_BAR_X = 42;
    private const ROW_VALUE_R = 148; // values right-aligned here

    private var fg = Graphics.COLOR_WHITE;
    private var bg = Graphics.COLOR_BLACK;
    // One font holds every glyph but the outlined minutes and big text (each font costs 0.3 kB and more): the small text
    // at its own characters, the icons from 192, and five more sizes, a page of 256 characters each from 20480 (see
    // glyphs()): 0 date, 1 circle, 2 columns, 3 wrist-raise digits, 4 time. The pages sit among the Chinese characters:
    // drawn one by one, never joined or reordered as Arabic or combining characters would be.
    private var fSmall;
    private var fMinutes;          // the solid time font, or the outlined one when selected
    private var ditherMinutes = true;  // minutes drawn solid, then dithered with a checkerboard
    private var minutesStyle = -1;
    private var cfg;
    private var hrZones;           // zone boundaries from the user profile
    private var restHr;            // resting heart rate from the user profile
    private var watchTemp;         // the watch's own temperature sensor, C
    private var wxNote;           // why there is no weather data ("NO DATA", "NO GPS", "ERR..."), or null
    private var wx;                // the weather summary (40 values, WeatherService.mc), never null after initialize
    private var wxTs = null;      // timestamp of the applied weather data (null: none applied)
    private var sunRead = -1000;   // when the position and sun times were last worked out (seconds)
    private var l1code = -1;       // the line-3 metric shown in line 1, or -1
    private var hrNow;             // heart rate read once per redraw
    var behindMenu = false;        // the face's settings menu is open: skip redraws (set by the app)
    var skipOnce = false;          // just left the menu: skip one more redraw (set by the menu)
    private var wxRetry = false;
    private var wxStale = false;   // the "now" values were cleared; the forecasts are kept   // the server failed: fetch every 5 minutes until one succeeds
    private var pressRead = -1000; // when the 3 hours of pressure history were last read (for the trend)
    private var pressLast;         // the newest history value (station pressure), a fallback for the shown value
    private var cSum;              // incremental history chart: sums and counts per slot (null when not shown),
    private var cCnt;              // the newest slot's number, the newest sample read, and the chart setting
    private var cSlot = 0;
    private var cRead = 0;
    private var cKey = -1;
    private var cStale = false;
    private var cLast;             // the latest sample value read, for the newest bar while history lags
    private var chartLo;           // the chart's lowest and highest value (for the wrist-raise labels)
    private var chartHi;
                                                // and type (0 alder, 1 birch, 2 grass, 3 mugwort, 4 olive, 5 ragweed)
    private var hrLive = false;
    private var outRead = -1000;   // the last readOutside (stress, Body Battery, pressure trend outside the redraw)
    private var pressShown = false;  // pressure (or its trend) is on the face    // the last heart-rate read was live (not from the history)
    private var h24 = true;        // 24-hour time, set at the start of each redraw (forecast times)
    private var pressureDrop = 0.0;   // Pa lost over the last 3 hours (storm alert above 300)
    private var tempF = false;     // units follow the watch: Fahrenheit, miles (and mph), feet
    private var distMi = false;
    private var elevFt = false;
    private var notifs;            // from the device settings and system stats, once per redraw (readDevice)
    private var phoneOn;
    private var alarmsOn;
    private var dndOn;
    private var battery;
    private var battDays;
    private var solarNow;
    private var awake = false;     // true for the few seconds after a wrist raise
    private var ctxWarn = false;   // the last Context message asks for action now (drawn boxed)
    private var chartWait = 0;     // redraws left before the chart is rebuilt after a menu (0: none pending)
    private var arcX;              // dotted-arc positions inside the subscreen
    private var arcY;
    private var fBig;              // Chart layout "Big text" (only loaded in that mode)
    private var bigCode = -1;      // the line-3 metric shown as big text, or -1

    // Rim layout (loaded only while it is selected)
    private var spo2;
    private var chartBars;
    private var solarBuf;          // solar history recorded by the face itself
    private var solarPos = 0;
    private var solarLastMin = -1;
    private var solarSaveCount = 0;

    // Subscreen geometry; replaced by WatchUi.getSubscreen() when available
    private var subCx = 145;
    private var subCy = 31;

    // Refreshed once a minute
    private var lastMinute = -1;
    private var stress;
    private var bodyBattery;
    private var hrNewest;
    private var altitude;
    private var altNow;            // the live altitude from readHrNow's activity snapshot, m
    private var pressure;
    private var pressureTrend = 0;
    private var regMinutes = -1; // weather fetch interval currently registered

    // Last known location (degrees), kept across restarts
    private var locLat;
    private var locLon;

    // Sun times
    private var sunriseText = "--:--";
    private var sunsetText = "--:--";
    private var sunriseMin = -1;
    private var pray;              // prayer times (beta): [ minute, name, minute, name ... ] in order, or null
    private var faithDate;         // the religious date (or the Orthodox fast), as text, or null
    private var faithKey = 0;      // the settings these were worked out for
    private var polar = 0;         // 1 polar day, -1 polar night (no sunrise or sunset today), 0 otherwise
    private var sunsetMin = -1;

    function initialize() {
        WatchFace.initialize();
        cfg = Cfg.loadAll();
        wx = new [40];
        wx[31] = 0;
        applyTheme();
        // icon per row metric, in Cfg.RW_* order
        var saved = stored("loc");
        if (saved instanceof Lang.Array && saved.size() >= 2) {
            locLat = saved[0];
            locLon = saved[1];
        }
    }

    // Screen geometry only; fonts and layout resources are loaded by onShow, which always follows.
    function onLayout(dc as Dc) as Void {
        var box = WatchUi.getSubscreen();
        if (box != null) {
            subCx = box.x + box.width / 2;
            subCy = box.y + box.height / 2;
        }
        // the arc's dots, clockwise from the top (after the circle's position is known)
        arcX = new [30]b;                                // positions fit in a byte
        arcY = new [30]b;
        for (var i = 0; i < 30; i += 1) {
            var a = (i * 12 - 90) * Math.PI / 180.0;
            var x = (subCx + 28 * Math.cos(a) + 0.5).toNumber();
            var y = (subCy + 28 * Math.sin(a) + 0.5).toNumber();
            arcX[i] = (x > subCx) ? x - 1 : x;
            arcY[i] = (y > subCy) ? y - 1 : y;
        }
    }

    function onUpdate(dc as Dc) as Void {
        if (behindMenu) {
            return;                                  // the settings menu covers the screen: no reload, no drawing
        }
        if (skipOnce) {
            skipOnce = false;                        // just left the menu: draw on the next pass, once it is freed
            WatchUi.requestUpdate();
            return;
        }
        if (fSmall == null) {
            reloadLight();                           // fonts were freed for the settings menu: the light reload only
        }
        if (chartWait > 0) {
            chartWait -= 1;
            if (chartWait == 0) {
                // back from a menu ~2 s ago: the chart's history now, before anything is drawn (its read is freed
                // before the drawing starts; under 2.5 kB free it is skipped and the chart waits for sleep)
                rebuildChart();
            }
        }
        // heart rate and altitude, once per redraw: getActivityInfo() builds a full activity record each time
        var act = Activity.getActivityInfo();
        hrLive = act != null && act.currentHeartRate != null;
        hrNow = hrLive ? act.currentHeartRate : hrNewest;
        altNow = (act != null) ? act.altitude : null;    // for refreshMinute: the altitude without a history read
        act = null;
        var now = Time.now();
        var clock = System.getClockTime();
        if (System.getSystemStats().freeMemory > 1500) {
            readDevice();                            // the few values needed; the large objects are gone again
        }                                            // (no room for them now: the values of the last redraw)

        if (clock.min != lastMinute) {
            lastMinute = clock.min;
            // onShow() and onSettingsChanged() handle configuration reloads.
            // Avoid 31 property reads and redundant resource checks every minute.
            refreshMinute(now);
        }


        dc.setColor(bg, bg);
        dc.clear();
        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);

        drawCircle(dc, now, clock);
        var av = arcValue(cfg[Cfg.CIRCLE], now, clock);
        if (av != null && av < 0) {
            av = 0;
        }
        drawArc(dc, av);
        drawTopBlock(dc, now);
        drawTime(dc, clock);

        drawSideGauges(dc);
        if (cfg[Cfg.LAYOUT] == 1) {
            drawChartLower(dc);
        } else {
            // The line under the time. On wrist raise a gauge's exact value takes the place of its end of it (x 12..33 and
            // 140..161, y 116..123)
            var gv = detailsGauges();
            var l = gv && cfg[Cfg.GAUGE_L] != Cfg.GA_OFF;
            var r = gv && cfg[Cfg.GAUGE_R] != Cfg.GA_OFF;
            dc.drawLine(l ? 37 : 20, 118, r ? 136 : 156, 118);
            // only the rows in use, centred in the band of three (2 rows 7 px lower, 1 row 15 px lower)
            var n = 0;
            for (var k = 0; k < 3; k += 1) {
                n += (cfg[Cfg.ROW1 + k] == Cfg.RW_OFF) ? 0 : 1;
            }
            var y = ROW_Y + (3 - n) * ROW_PITCH / 2;
            for (var k = 0; k < 3; k += 1) {
                if (cfg[Cfg.ROW1 + k] != Cfg.RW_OFF) {
                    drawRow(dc, cfg[Cfg.ROW1 + k], y);
                    y += ROW_PITCH;
                }
            }
        }
    }

    // What a redraw needs from the device settings and the system stats, read before anything is drawn. Both are
    // large objects: held through the whole redraw (as up to 1.9.26) they were part of its memory peak.
    private function readDevice() as Void {
        var o = System.getDeviceSettings();
        var f = cfg[Cfg.TIMEFMT];
        h24 = (f == 0) ? o.is24Hour : f == 1;
        tempF = o.temperatureUnits == System.UNIT_STATUTE;
        distMi = o.distanceUnits == System.UNIT_STATUTE;
        elevFt = o.elevationUnits == System.UNIT_STATUTE;
        notifs = o.notificationCount;
        phoneOn = o.phoneConnected;
        alarmsOn = o.alarmCount > 0;
        dndOn = o.doNotDisturb;
        o = null;
        var st = System.getSystemStats();
        battery = st.battery;
        battDays = st.batteryInDays;
        solarNow = st.solarIntensity;
    }

    // ------------------------------------------------------------ once a minute

    private function refreshMinute(now) as Void {
        var nowSec = now.value();
        l1code = (cfg[Cfg.TOP_TEXT] >= 3) ? Cfg.L1[cfg[Cfg.TOP_TEXT] - 3] : -1;
        bigCode = (cfg[Cfg.LAYOUT] == 1 && cfg[Cfg.CHART] == 25) ? cfg[Cfg.BIG] : -1;
        // a skipped read (little memory) or an empty one keeps the last value, so gauges never go blank
        var nv;
        if (nowSec - outRead > 900) {                    // read at wrist raises and sleep (readOutside); in a redraw
            outRead = nowSec;                            // only when that has not happened for 15 minutes, and then
            readSlow();                                  // every 15 minutes, not every minute
        }
        if (!hrLive) {                                   // readHrNow's answer (no second activity snapshot):
                                                         // the history only stands in for a missing live value
            nv = newest(Cfg.CH_HR);
            hrNewest = (nv != null) ? nv : hrNewest;
        }
        var circle = cfg[Cfg.CIRCLE];
        var rim = cfg[Cfg.LAYOUT] == 1;
        altitude = null;
        if (circle == Cfg.CM_ALTITUDE || (rim && colWants(Cfg.FI_ALTITUDE)) || lineShows(5) || lineShows(41)
                || lineShows(47)) {                    // (Context: the snow line)
            altitude = altNow;                           // live first (no history read); the history only stands in
            if (altitude == null) {
                altitude = newest(Cfg.CH_ALTITUDE);
            }
            if (altitude != null && elevFt) {
                altitude = altitude * 3.28084;
            }
        }
        if (circle == Cfg.CM_PRESSURE || (rim && (colWants(Cfg.FI_PRESSURE) || colWants(34))) || lineShows(3)
                || lineShows(28) || lineShows(44) || cfg[Cfg.CORNER] == Cfg.CORNER_STORM) {
            pressShown = true;
            readPressure(nowSec);                        // keeps the last value if no new sample came in
        } else {
            pressShown = false;
            pressure = null;                             // not shown: nothing to keep
            pressRead = -1000;
        }
        if (rim) {
            recordSolar(nowSec);                         // (SpO2 and the watch temperature: readSlow)
        }
        readWeatherAndSun();
        var ct = System.getClockTime();
        var cm = ct.hour * 60 + ct.min;
        if (nowSec - sunRead > 21600 || faithKey != cfg[Cfg.FAITH]
                || (faithKey > 0 && (cm == 0 || cm == sunsetMin))) {
            updateSun();                                 // safety net: no wake-up for 6 hours; prayer times: a new setting,
        }                                                // midnight (new day) and sunset (new Jewish date)
        checkWeatherAge(nowSec);
        var want = (cfg[Cfg.WX_SOURCE] == 1) ? (wxRetry ? 5 : Cfg.WX_MINUTES[cfg[Cfg.WX_INTERVAL]]) : 0;   // after an error: every 5 min
        if (regMinutes < 0) {
            var r = stored("wxReg");
            regMinutes = (r instanceof Lang.Number) ? r : 0;
        }
        var registered = Background.getTemporalEventRegisteredTime();
        if (want == 0) {
            if (registered != null) {
                Background.deleteTemporalEvent();
            }
        } else if (registered == null || regMinutes != want) {
            Background.registerForTemporalEvent(new Time.Duration(want * 60));
        }
        if (regMinutes != want) {
            regMinutes = want;
            Application.Storage.setValue("wxReg", want);
        }
        if (hrZones == null || nowSec % 3600 < 60) {      // zones and resting HR: on show, then once an hour
            hrZones = UserProfile.getHeartRateZones(UserProfile.HR_ZONE_SPORT_GENERIC);
            var prof = UserProfile.getProfile();
            restHr = (prof != null) ? prof.restingHeartRate : null;
        }
        if (rim) {
            if (cfg[Cfg.CHART] / 3 == Cfg.CH_SOLAR) {
                chartBars = computeChart(Cfg.CH_SOLAR, chartSpan(), nowSec);
            } else {
                updateChart(nowSec);                         // a few minutes of history, not the whole window
            }
        }
    }


    // 0 below zone 1, else 1..5 from the profile's zone boundaries.
    private function hrZone(hr) {
        var z = hrZones;
        if (hr == null || z == null || z.size() < 6) {
            return 0;
        }
        if (hr < z[0]) {
            return 0;
        }
        var zone = 1;
        for (var k = 1; k < 5; k += 1) {
            if (hr > z[k]) {
                zone = k + 1;
            }
        }
        return zone;
    }

    // ------------------------------------------------------------ top block

    // Top block: three slots chosen in settings (row 1 icon + text, row 2 value + bar, row 3).
    // Defaults: moon + date, battery + solar ramp, next sun event.
    private function drawTopBlock(dc as Dc, now) as Void {
        var icon = cfg[Cfg.CORNER];
        var cw = (icon == 3) ? 0 : 17;
        var x;
        if (cfg[Cfg.TOP_TEXT] >= 3 || cfg[Cfg.TOP_TEXT] == 1) {
            // a short metric (as in line 3), or the thunderstorm forecast (option 1, replaced the 2nd time zone);
            // the icon only when both fit line 1's ~73 px
            var lt = (cfg[Cfg.TOP_TEXT] == 1) ? stormText(true) : line3Text(Cfg.L1[cfg[Cfg.TOP_TEXT] - 3], now);
            var lw = dc.getTextWidthInPixels(lt, fSmall);
            var iw = (cw > 0 && cw + lw <= 73) ? cw : 0;
            x = 64 - (iw + lw) / 2;
            if (x < 29) {
                x = 29;
            }
            if (iw > 0) {
                drawCornerItem(dc, icon, x, now);
            }
            dc.drawText(x + iw, 13, fSmall, lt, Graphics.TEXT_JUSTIFY_LEFT);
        } else if (cfg[Cfg.TOP_TEXT] == Cfg.TOPTEXT_OFF) {
            drawCornerItem(dc, icon, 58, now);   // icon alone, centred
        } else {
            var g = Gregorian.info(now, Time.FORMAT_SHORT);
            var fmt = cfg[Cfg.DATE];
            // words in the small font, numbers in the bold medium font (as the default TUE 06): w the word, n the number
            var n = g.day.format("%02d");
            var w = DAYS.substring(3 * (g.day_of_week - 1), 3 * g.day_of_week);
            if (fmt == 1 || fmt == 2) {
                w = MONTHS.substring(3 * (g.month - 1), 3 * g.month);   // 06 OCT, OCT 06
            } else if (fmt == 3) {
                w = "";
                n = n + "." + g.month.format("%02d");
            } else if (fmt == 4) {
                w = "W";
                n = isoWeek(g.year, g.month, g.day, g.day_of_week).format("%d");
            } else if (fmt == 5) {
                w = "DAY";
                n = dayOfYear(g.year, g.month, g.day).format("%d");
            } else if (fmt == 6) {
                w = "";
                n = g.month.format("%02d") + "/" + n;             // US: month / day
            }
            var wW = (w.length() > 0) ? dc.getTextWidthInPixels(w, fSmall) + 4 : 0;
            n = glyphs(0, n);
            var nW = dc.getTextWidthInPixels(n, fSmall);
            if (cw + wW + nW > 73) {                           // too wide with the icon (DAY 349): the date alone,
                cw = 0;                                        // as for line-3 texts, clear of the circle
            }
            x = 64 - (cw + wW + nW) / 2;
            if (x < 29) {
                x = 29;
            }
            if (cw > 0) {
                drawCornerItem(dc, icon, x, now);
            }
            x += cw;
            if (fmt == 1) {                                    // number first: 06 OCT
                dc.drawText(x + nW + 4, 13, fSmall, w, Graphics.TEXT_JUSTIFY_LEFT);
            } else {
                dc.drawText(x, 13, fSmall, w, Graphics.TEXT_JUSTIFY_LEFT);
                x += wW;
            }
            dc.drawText(x, 11, fSmall, n, Graphics.TEXT_JUSTIFY_LEFT);
        }

        drawRow2(dc);

        // The rail: one straight line, ending 2 px before the circle's ring. It can carry one reading (setting
        // "Rail shows"): the seconds after
        // a wrist raise (3 px bar, the face redraws every second then), or at all times daylight, the day, or one of
        // the line 2 bar's readings (1 px line); dots for the rest. Off or no value: the plain line.
        drawRail(dc, railValue(), cfg[Cfg.SECS] == 0);

        drawRow3(dc, now);
    }

    // Row 2: a short value (battery draws its own icon) and a 10-bar signal ramp; any ramp
    // other than solar gets a glyph. Shifts left when wide, so it never reaches the ring.
    private function drawRow2(dc as Dc) as Void {
        var vk = cfg[Cfg.R2_VALUE];
        var vIcon = null;
        var text;
        if (vk == 1) {
            vIcon = Ic.F_BATT;
            text = (battDays != null) ? num(battDays) + "D" : "--";
        } else if (vk == 2) {
            vIcon = Ic.I_BOLT;
            text = num(bodyBattery);
        } else if (vk == 3) {
            vIcon = Ic.F_ZIG;
            text = num(stress);
        } else if (vk == 4) {
            vIcon = Ic.F_MAIL;
            text = num(notifs);
        } else if (vk == 5) {
            vIcon = Ic.I_HEART;
            text = num(hrNow);
        } else if (vk == Cfg.R2V_RESTHR) {
            vIcon = Ic.N_HEART_O;
            text = num(restHr);
        } else {
            text = num(battery);
        }
        var valueOn = vk != Cfg.R2V_OFF;
        var rk = cfg[Cfg.R2_RAMP];
        var rampOn = rk != Cfg.R2R_OFF;
        if (!valueOn && !rampOn) {
            return;
        }
        var lit = rampOn ? rampLit(rk) : 0;
        var glyph = rampOn ? Ic.RAMP[rk] : 255;
        var tw = valueOn ? dc.getTextWidthInPixels(text, fSmall) : 0;
        var vw = valueOn ? ((vIcon == null) ? 19 : 15) : 0;
        var gw = (glyph == 255) ? 0 : 11;
        var w = vw + tw + (valueOn && rampOn ? 6 : 0) + gw + (rampOn ? 29 : 0);
        var x = 60 - w / 2;
        if (x + w > 100) {
            x = 100 - w;
        }
        if (x < 11) {
            x = 11;
        }
        if (!valueOn) {
            // bar alone
        } else if (vIcon == null) {                 // battery icon, filled with charge
            if (battery < 15) {               // low: icon and number inverted, on a filled box
                dc.fillRectangle(x - 2, 29, vw + tw + 2, 14);
                dc.setColor(bg, Graphics.COLOR_TRANSPARENT);
            }
            dc.drawRectangle(x, 31, 13, 10);
            dc.fillRectangle(x + 13, 34, 2, 4);
            var fill = (battery * 9.0 / 100.0 + 0.5).toNumber();
            if (fill > 9) {
                fill = 9;
            }
            if (fill > 0) {
                dc.fillRectangle(x + 2, 33, fill, 6);
            }
        } else {
            drawIconBox(dc, vIcon, x, 30, 11, 11);
        }
        if (valueOn) {
            dc.drawText(x + vw, 30, fSmall, text, Graphics.TEXT_JUSTIFY_LEFT);
            dc.setColor(fg, Graphics.COLOR_TRANSPARENT);    // (after a low battery's inverted box)
        }
        if (!rampOn) {
            return;
        }
        var rx = x + vw + tw + (valueOn ? 6 : 0);
        if (glyph != 255) {
            drawIconBox(dc, glyph, rx, 32, 9, 9);
            rx += gw;
        }
        for (var i = 0; i < 10; i += 1) {
            if (i < lit) {
                dc.fillRectangle(rx + 3 * i, 39 - i, 2, 2 + i);
            } else {
                dc.fillRectangle(rx + 3 * i, 40, 2, 1);
            }
        }
    }

    // The solar recorder's state, saved so it survives a restart.
    private function saveSolar() as Void {
        Application.Storage.setValue("solarBuf", solarBuf);
        Application.Storage.setValue("solarPos", solarPos);
        Application.Storage.setValue("solarT", solarLastMin);
    }

    // A saved value (Application.Storage), or null.
    private function stored(k) {
        return Application.Storage.getValue(k);
    }

    // What the rail shows (0..100), or null for the plain line (setting "Rail shows").
    private function railValue() {
        var rs = cfg[Cfg.SECS];
        var cl = System.getClockTime();
        if (rs == 0) {
            return awake ? cl.sec * 100 / 59 : null;     // the seconds, only after a wrist raise
        }
        if (rs >= 3) {                                   // the line 2 bar's readings, in its order (without its Off)
            rs -= 3;
            return (rs < 14) ? rampLit((rs >= Cfg.R2R_OFF) ? rs + 1 : rs) * 10 : null;
        }
        // 1 daylight gone (sunrise to sunset; dots at night, full in polar day), 2 the day (midnight to midnight)
        var a = 0;
        var b = 1440;
        if (rs == 1) {
            if (polar != 0 || sunriseMin < 0) {
                return (polar > 0) ? 100 : 0;
            }
            a = sunriseMin;
            b = sunsetMin;
        }
        var m = cl.hour * 60 + cl.min;
        return (m < a || m >= b) ? 0 : (m - a) * 100 / (b - a);
    }

    // The rail with a reading p (0..100): a bar to there (3 px thick or 1 px), dots every 3 px after it; null: plain.
    private function drawRail(dc as Dc, p, thick) as Void {
        if (p == null) {
            dc.drawLine(14, 47, 103, 47);
            return;
        }
        var e = 14 + (p * 89 / 100).toNumber();
        dc.fillRectangle(14, thick ? 46 : 47, e - 13, thick ? 3 : 1);
        for (var d = e + 3 - e % 3; d <= 103; d += 3) {
            dc.drawPoint(d, 47);
        }
    }

    // Lit bars (0..10) for the row-2 ramp.
    private function rampLit(rk) {
        var v = null;
        if (rk == 0) {
            var si = solarNow;
            if (si != null && si > 0) {
                var l = (si.toNumber() + 9) / 10;
                return (l > 10) ? 10 : l;
            }
            return 0;
        }
        if (rk > Cfg.R2R_OFF) {
            v = pctMetric(rk - Cfg.R2R_OFF - 1);
        } else if (rk <= 5) {
            // battery, Body Battery, stress, steps, intensity: the same values as the gauges
            // (bar options 1..5 -> gauge kinds 2, 1, 0, 4, 5); above 100 % the bar is full either way
            v = gaugeValue((rk <= 3) ? 3 - rk : rk);
        } else {
            return hrZone(hrNow) * 2;
        }
        if (v == null) {
            return 0;
        }
        var lit = (v * 10 / 100.0 + 0.5).toNumber();
        if (lit > 10) {
            lit = 10;
        }
        return (lit < 0) ? 0 : lit;
    }

    // Line 3: plain text in the small font; pictograms (sun, triangles, mountain, steps, the dot)
    // are characters of that font, so every option is drawn by the same few lines.
    // The original options (0-6) stay centred on x 62, the newer ones on x 60, as before.
    private function drawRow3(dc as Dc, now) as Void {
        var r3 = cfg[Cfg.R3];
        if (r3 == Cfg.R3_OFF) {
            return;
        }
        var x;
        if (r3 == 7) {                                       // wind: direction arrow + speed
            var wt = speedText(wx[5]);
            x = 60 - (12 + dc.getTextWidthInPixels(wt, fSmall)) / 2;
            drawArrowSmall(dc, x + 4, 61, wx[6]);
            dc.drawText(x + 12, 55, fSmall, wt, Graphics.TEXT_JUSTIFY_LEFT);
            return;
        }
        var lt = line3Text(r3, now);
        var lw = dc.getTextWidthInPixels(lt, fSmall);
        x = ((r3 <= 6) ? 62 : 60) - lw / 2;
        if (x + lw > 106) {                                  // keep clear of the circle's ring
            x = 106 - lw;
        }
        lineText(dc, (x < 8) ? 8 : x, 55, fSmall, lt, Graphics.TEXT_JUSTIFY_LEFT, r3);   // centred between rail and time
    }

    // Line 3 and big text: the text, and when it is a Context warning (code 47), boxed: a filled box with the
    // text in the background colour.
    private function lineText(dc as Dc, x, y, f, t, j, code) as Void {
        if (code == 47 && ctxWarn) {
            var w = dc.getTextWidthInPixels(t, f);
            // 2 px above and below the capitals (drawn 1 px under y), 3 px left and right of the ink
            dc.fillRectangle(((j == Graphics.TEXT_JUSTIFY_CENTER) ? x - w / 2 : x) - 2, y - 1, w + 4, (f == fBig) ? 16 : 15);
            dc.setColor(bg, Graphics.COLOR_TRANSPARENT);
        }
        dc.drawText(x, y, f, t, j);
        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
    }

    // Row-1 icon slot: 0 moon, 1 phone, 2 notifications, 3 none, 4 alarm, 5 Do Not Disturb, 6 Bluetooth.
    // Status icons only appear while their state is on.
    private function drawCornerItem(dc as Dc, corner, x, now) as Void {
        if (corner == 0) {
            drawIcon(dc, Ic.MS0 + moonGlyph(now.value(), 8), x, 11);
        } else if (corner == 1) {
            drawIconBox(dc, phoneOn ? Ic.C_PHONE : Ic.C_PHONE_X, x, 11, 13, 13);
        } else if (corner == 2) {
            if (notifs > 0) {
                drawIconBox(dc, Ic.F_MAIL, x, 11, 13, 13);
            }
        } else if (corner == 4) {
            if (alarmsOn) {
                drawIconBox(dc, Ic.S_ALARM, x, 11, 13, 13);
            }
        } else if (corner == 5) {
            if (dndOn) {
                drawIconBox(dc, Ic.S_DND, x, 11, 13, 13);
            }
        } else if (corner == 6) {
            if (phoneOn) {
                drawIconBox(dc, Ic.S_BT, x, 11, 13, 13);
            }
        } else if (corner == Cfg.CORNER_STORM) {
            if (pressureDrop > 300.0) {                     // more than 3 hPa lost in 3 hours
                drawIconBox(dc, Ic.S_STORM, x, 11, 13, 13);
            }
        }
    }


    // ------------------------------------------------------------ progress rows

    // One row: icon, bar (10 cells for a percentage, 5 for heart-rate zones), value.
    // The gauge for each row kind (rows and gauges show the same levels); the heart-rate row has none.
    private const ROW_GA = [ 4, 5, 0, 1, 0, 6, 2, 3, 7, 8 ]b;

    private function drawRow(dc as Dc, kind, y) as Void {
        if (kind == Cfg.RW_OFF) {
            return;
        }
        drawIconBox(dc, Ic.ROW[kind], ROW_ICON_X, y, 11, 11);
        var zone = -1;       // 0..5 for the heart-rate row
        // the level (0..100) is the side gauge's; the extra rows follow the gauge list one place earlier
        var level = (kind == Cfg.RW_HR) ? null : gaugeValue((kind > Cfg.RW_OFF) ? kind - 1 : ROW_GA[kind]);
        var text;
        if (kind > Cfg.RW_OFF) {
            text = (kind == Cfg.RW_OFF + 5) ? num(wx[11]) : ((kind == Cfg.RW_OFF + 6) ? num(minutesToday())
                   : ((kind == Cfg.RW_OFF + 7) ? num(wx[29]) : pctText(level)));
        } else if (kind == Cfg.RW_STEPS) {
            text = compact(actInfo().steps);
        } else if (kind == Cfg.RW_INTENSITY) {
            var wk = actInfo().activeMinutesWeek;
            text = (wk == null) ? "--" : num(wk.total);
        } else if (kind == Cfg.RW_HR) {
            var hr = hrNow;
            text = num(hr);
            zone = hrZone(hr);
        } else if (kind == Cfg.RW_FLOORS) {
            text = num(actInfo().floorsClimbed);
        } else if (kind == Cfg.RW_MOVE) {
            text = num((level == null) ? null : level / 20);
        } else if (kind == Cfg.RW_DAYLIGHT) {
            text = daylightText();
        } else {
            text = (kind == Cfg.RW_BATTERY || kind == Cfg.RW_SOLAR) ? pctText(level) : num(level);   // BB, stress
        }

        // Wrist raise: goal rows show their percentage, the heart-rate row its zone
        var goalRow = kind == Cfg.RW_STEPS || kind == Cfg.RW_INTENSITY || kind == Cfg.RW_FLOORS || kind == Cfg.RW_OFF + 6;
        if (detailsRows() && goalRow && level != null) {
            text = num(level) + "%";
        } else if (detailsRows() && kind == Cfg.RW_HR && zone > 0) {
            text = "Z" + zone.format("%d");
        }

        if (kind == Cfg.RW_HR && (hrZones == null || hrNow == null)) {
            dc.fillRectangle(ROW_BAR_X, y + 5, 69, 1);          // no data: a hairline, not 0 %
        } else if (zone >= 0) {
            drawMeter(dc, ROW_BAR_X, y + 2, 5, 13, zone, Ic.M_D13);
        } else if (level == null) {
            dc.fillRectangle(ROW_BAR_X, y + 5, 69, 1);          // no data: a hairline, not 0 %
        } else {
            var cells = 0;
            if (level != null) {
                cells = (level * 10 / 100.0 + 0.5).toNumber();
                if (cells > 10) {
                    cells = 10;
                }
                if (cells < 0) {
                    cells = 0;
                }
            }
            drawMeter(dc, ROW_BAR_X, y + 2, 10, 6, cells, Ic.M_D6);
            if (level > 100) {
                // over goal: the last cell becomes an arrowhead pointing past the end of the bar
                var ax = ROW_BAR_X + 63;
                dc.setColor(bg, bg);
                dc.fillRectangle(ax, y + 2, 6, 7);
                dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(ax, y + 2, 3, 7);
                dc.fillRectangle(ax + 3, y + 3, 1, 5);
                dc.fillRectangle(ax + 4, y + 4, 1, 3);
                dc.fillRectangle(ax + 5, y + 5, 1, 1);
            }
        }
        dc.drawText(ROW_VALUE_R - dc.getTextWidthInPixels(text, fSmall), y, fSmall, text, Graphics.TEXT_JUSTIFY_LEFT);
    }


    private function ratioRaw(a, b) {
        if (a == null || b == null || b <= 0) {
            return null;
        }
        return a * 100.0 / b;
    }

    // Solid cells for what is done, dithered cells (an icon glyph) for what remains.
    private function drawMeter(dc as Dc, x, y, cells, cellW, lit, ditherIcon) as Void {
        for (var i = 0; i < cells; i += 1) {
            var cx = x + i * (cellW + 1);
            if (i < lit) {
                dc.fillRectangle(cx, y, cellW, 7);
            } else {
                drawIcon(dc, ditherIcon, cx, y);
            }
        }
    }

    // 15000 -> "15.0K" so the value column never overflows.
    private function compact(v) {
        if (v == null) {
            return "--";
        }
        if (v > 9999) {
            return (v / 1000.0).format("%.1f") + "K";
        }
        return num(v);
    }

    // Share of today's daylight still to come, 0..100.
    private function daylightLeft() {
        if (sunriseMin < 0 || sunsetMin <= sunriseMin) {
            return null;
        }
        var t = System.getClockTime();
        var m = t.hour * 60 + t.min;
        if (m <= sunriseMin) {
            return 100;
        }
        if (m >= sunsetMin) {
            return 0;
        }
        return (sunsetMin - m) * 100.0 / (sunsetMin - sunriseMin);
    }

    // Daylight still to come, as "7H28".
    private function daylightText() {
        if (sunriseMin < 0 || sunsetMin <= sunriseMin) {
            return "--";
        }
        var t = System.getClockTime();
        var m = t.hour * 60 + t.min;
        var left = sunsetMin - ((m > sunriseMin) ? m : sunriseMin);
        if (left < 0) {
            left = 0;
        }
        return hm(left);
    }

    // ------------------------------------------------------------ Rim layout

    // Loads the Rim-only resources when Rim is selected and frees them otherwise.
    private function loadLayoutResources() as Void {
        if (cfg[Cfg.LAYOUT] == 1) {
            if (cfg[Cfg.CHART] == 25) {
                if (fBig == null) {
                    fBig = WatchUi.loadResource(Rez.Fonts.Big);
                }
            } else {
                fBig = null;
            }

            if (cfg[Cfg.CHART] / 3 == Cfg.CH_SOLAR) {
                if (solarBuf == null) {
                    initSolar();                         // 240 readings: only for the solar chart
                }
            } else if (solarBuf != null) {
                saveSolar();
                solarBuf = null;
            }
        } else {
            fBig = null;
            chartBars = null;
            solarBuf = null;
        }
    }

    private function initSolar() as Void {
        var buf = stored("solarBuf");
        if (buf instanceof Lang.ByteArray && buf.size() == SOLAR_LEN) {
            solarBuf = buf;
            var pos = stored("solarPos");
            var last = stored("solarT");
            if (pos instanceof Lang.Number && last instanceof Lang.Number) {
                solarPos = pos % SOLAR_LEN;
                solarLastMin = last;
            }
        } else {
            solarBuf = new [SOLAR_LEN]b;                 // 0..100 %, 255 = no reading
            for (var i = 0; i < SOLAR_LEN; i += 1) {
                solarBuf[i] = 255;
            }
            solarPos = 0;
            solarLastMin = -1;
        }
    }

    // ---------------- metrics added in Solar Frontier 1.0 ----------------

    // 0..100 metrics usable in every bar and gauge: humidity, rain chance, cloud cover,
    // moon illumination, UV index (11+ = full).
    private function pctMetric(i) {
        if (i == 0) {
            return wx[3];
        } else if (i == 1) {
            return wx[14];
        } else if (i == 2) {
            return wx[8];
        } else if (i == 3) {
            return moonLit(Time.now().value());
        } else if (i == 5) {
            return ratioRaw(minutesToday(), dailyGoal());
        } else if (i == 6) {
            return (wx[29] == null) ? null : wx[29] * 50 / 3;   // six levels: GOOD fills 1/6, so it never looks empty
        }
        if (wx[11] == null) {
            return null;
        }
        var u = wx[11] * 100.0 / 11.0;
        return (u > 100.0) ? 100.0 : u;
    }

    // Shared by line 3 (with a label) and the columns (value only):
    // 0 UV, 1 steps left to goal, 2 watch temperature, 3 pressure change over 3 h, 4 days to new moon,
    // 5 days to the next solstice or equinox.
    private function lateText(i, labelled) {
        var v = null;
        var l = "";                                      // the label before and the unit after (line 3, line 1, big text)
        var u = "";
        if (i == 0) {
            l = "UV ";
            v = num(wx[11]);
        } else if (i == 1) {
            var info = actInfo();
            var left = (info.stepGoal == null || info.steps == null) ? null : info.stepGoal - info.steps;
            l = "\u00aa";
            v = (left == null) ? "--" : ((left > 0) ? "-" + compact(left) : "+" + compact(-left));
        } else if (i == 2) {
            l = "WATCH ";
            v = degText(watchTemp);
        } else if (i == 3) {
            l = "3H ";
            v = (pressure == null) ? "--" : ((pressureDrop > 0) ? "-" : "+") + (pressureDrop.abs() / 100.0).format("%.1f");
            u = " HPA";
        } else if (i == 4) {
            l = "NEW MOON ";
            v = (SYNODIC - moonAge(Time.now().value())).toNumber().format("%d") + "D";
        } else if (i == 6) {                                 // when it turns wet or dry
            return wetText(labelled, minsLeft());
        } else if (i == 7) {                                 // air quality 1..6
            if (wx[29] == null && wx[32] != null) {
                return (labelled ? "AIR ERR" : "E") + wx[32];       // the air quality request failed: show why
            }
            l = "AIR ";
            v = num(wx[29]);
            if (labelled && wx[29] != null && wx[29] >= 1 && wx[29] <= 6) {
                v = ((wx[36] != null && (wx[36] & 4) == 4)           // North America: the US words
                     ? [ "GOOD", "MODERATE", "SENSITIVE", "UNHEALTHY", "VERY BAD", "HAZARDOUS" ]
                     : [ "GOOD", "FAIR", "MODERATE", "POOR", "V.POOR", "EXTREME" ])[wx[29] - 1];
            }
        } else if (i == 8) {                                 // Body Battery (replaced its 2-hour change)
            l = "BB ";
            v = num(bodyBattery);
        } else if (i == 9) {                                 // tonight's low (tomorrow's minimum; replaced sun elevation)
            l = "NIGHT ";
            v = degText(wx[19]);
        } else if (i == 10) {                                // UV max today
            l = "UV MAX ";
            v = num(wx[24]);
        } else if (i == 11) {                                // rain total today (mm or in)
            l = "RAIN ";
            v = (wx[25] == null) ? "--" : (tempF ? (wx[25] / 25.4).format("%.2f") : ((wx[25] < 10) ? wx[25].format("%.1f") : num(wx[25])));
            u = tempF ? " IN" : " MM";
        } else if (i == 12) {                                // metres descended today (replaced the storm energy metric)
            l = "DOWN ";
            v = extraText(33);
            u = eUnit();
        } else if (i == 13) {                                // pollen (Europe, in season): type and level, or level 0-4
            if (!labelled || wx[30] == null) {
                return labelled ? "POLLEN --" : num(wx[30]);
            }
            return (wx[30] == 0) ? "NO POLLEN"
                : [ "ALDER", "BIRCH", "GRASS", "MUGWORT", "OLIVE", "RAGWEED" ][wx[31]] + " " + [ "", "LOW", "MOD", "HIGH", "V.HI" ][wx[30]];
        } else if (i == 14) {                                // freezing level (m or ft)
            l = "0\u00b0 AT ";
            v = (wx[27] == null) ? "--" : num(ft(wx[27]));
            u = eUnit();
        } else if (i == 15) {                                // new snow, next 24 hours (cm or in)
            l = "SNOW ";
            v = "--";
            if (wx[28] != null) {
                var sn = tempF ? wx[28] / 2.54 : wx[28];
                v = (sn < 10) ? sn.format("%.1f") : num(sn);
            }
            u = tempF ? " IN" : " CM";
        } else if (i == 16) {                                // freezing level relative to the watch's altitude
            if (wx[27] == null || altitude == null) {
                return "0\u00b0 --";
            }
            var d = ft(wx[27]) - altitude;                   // altitude is already in the user's units
            // up triangle: the freezing level is above you; down: you are already above it
            return "0\u00b0 " + ((d < 0) ? "\u00a4" : "\u00a3") + num(d.abs()) + eUnit();
        } else if (i == 17) {                                // cold exposure: feels-like and wind together
            return degText(wx[4]) + "\u00a8" + speedText(wx[5]);
        } else if (i == 18) {                                // seconds: after a wrist raise the face redraws every
            return awake ? "SEC " + System.getClockTime().sec.format("%02d") : "SEC --";   // second; asleep: --
        } else if (i == 19) {                                // pressure in inches of mercury, with the trend
            return trendGlyph() + ((pressure == null) ? "--" : (pressure / 3386.39).format("%.2f") + " INHG");
        } else if (i == 20) {                                // wind in knots
            return "WIND " + ((wx[5] == null) ? "--" : num(wx[5] * 1.94384)) + " KN";
        } else if (i == 21) {                                // wind force on the Beaufort scale
            return "FORCE " + bft(wx[5]);
        } else if (i == 22) {                                // context: the most important message right now
            return contextText();
        } else if (i == 23) {                                // 2nd time zone
            return zoneText();
        } else if (i == 24) {
            var p = nextPrayer();                            // "ASR 15:42", in the last hour "ASR -26M", then "ASR +5M"
            if (pray == null) {
                return (faithDate == null) ? "PRAYER " + p[0] : p[0];
            }
            return p[0] + " " + p[(p[3] > 60) ? 1 : 2];
        } else if (i == 25) {
            return (faithDate == null) ? "DATE --" : faithDate;
        } else if (i == 26) {                                // recovery time after training
            l = "RECOVERY ";
            v = num(actInfo().timeToRecovery) + "H";
        } else if (i == 27) {                                // nautical twilight: first / last usable light
            return pairText(102.0, "BMNT", "EENT");
        } else if (i == 28) {                                // the last known position
            return (locLat == null || locLon == null) ? "POSITION --"
                : locLat.abs().format("%.2f") + ((locLat < 0) ? "S " : "N ") + locLon.abs().format("%.2f") + ((locLon < 0) ? "W" : "E");
        } else {                                             // the strongest gust of the coming hour
            l = (wx[37] == null) ? "GUST " : "GUST ~";
            v = labelled ? speedText(wx[37]) : speedNum(wx[37]);
        }
        return labelled ? l + v + u : v;
    }

    // The 2nd time zone: "Z 07:12" (Zulu, always 24-hour) or "+3 10:12" / "-3:30 6:42P" (a fixed offset, no
    // daylight saving; the face's time format). Offsets in quarter hours + 48, in the order of the setting's options.
    private function zoneText() {
        var z = cfg[Cfg.ZONE];
        var o = (z == 0) ? 0 : ([ 0, 4, 8, 12, 16, 20, 24, 28, 32, 34, 36, 38, 40, 44, 48, 52, 56, 60, 62, 64, 66, 68,
                                  70, 71, 72, 74, 76, 80, 84, 86, 88, 90, 92, 96, 100, 104 ]b[z - 1] - 48) * 15;
        var t = (Time.now().value() / 60 + o) % 1440;       // minutes into that zone's day
        var h = t / 60;
        var l = "Z ";
        var p = "";
        if (z > 0) {
            var a = o.abs();
            l = ((o < 0) ? "-" : "+") + a / 60 + ((a % 60 == 0) ? " " : ":" + a % 60 + " ");   // a % 60 is 30 or 45
            if (!h24) {
                p = (h < 12) ? "A" : "P";
                h = (h + 11) % 12 + 1;
            }
        }
        return l + h.format((z == 0 || h24 || cfg[Cfg.TIMEFMT] == 3) ? "%02d" : "%d") + ":" + (t % 60).format("%02d") + p;
    }

    // True when line 3 or line 1 shows line-3 metric c (so its value has to be read).
    private function lineShows(c) {
        return cfg[Cfg.R3] == c || l1code == c || bigCode == c;     // line 3, line 1 or the big text
    }

    // Daily intensity goal: the setting, or the Garmin weekly goal / 7 on Auto.
    private function minutesToday() {
        var info = actInfo();
        return (info.activeMinutesDay != null) ? info.activeMinutesDay.total : null;
    }

    private function dailyGoal() {
        var gi = cfg[Cfg.INT_GOAL];
        if (gi > 0) {
            return [ 15, 20, 30, 45, 60, 90 ][gi - 1];
        }
        var info = actInfo();
        var wg = info.activeMinutesWeekGoal;
        return (wg == null || wg <= 0) ? 30 : (wg + 6) / 7;
    }


    // Wind force on the Beaufort scale (0..12) from a speed in m/s, by the official upper limits (in 0.1 m/s);
    // forces 11 and 12 start at 28.5 and 32.7 m/s.
    private const BFT = [ 5, 16, 34, 55, 80, 108, 139, 172, 208, 245 ]b;

    private function bft(ms) {
        if (ms == null) {
            return "--";
        }
        var v = ms * 10;
        var b = (v >= 327) ? 12 : ((v >= 285) ? 11 : 10);
        for (var i = 9; i >= 0; i -= 1) {
            if (v < BFT[i]) {
                b = i;
            }
        }
        return b.format("%d");
    }

    // A forecast moment as a clock time in the face's format ("16:00"). Only called while drawing: it uses the
    // 12/24-hour flag set at the start of the redraw, not a second copy of the device settings (a large object;
    // on the hourly-forecast path, e.g. in Romania, that copy at the deepest point of the redraw ran out of memory).
    private function clockAt(t) {
        var g = Gregorian.info(new Time.Moment(t), Time.FORMAT_SHORT);
        return clockText(g.hour, g.min);
    }

    // Thunderstorm forecast from the weather codes (95-99, within 6 h), never from storm energy alone:
    // TSTORM ~16:00, TSTORM NOW, NO TSTORM 6H; line 1 (73 px) uses the storm-icon glyph: [storm]16:00, [storm]NOW, NO STORM.
    private function stormText(short) {
        var p = short ? "\u00ab" : "TSTORM ";
        if (wx[36] == null) {
            return p + "--";
        }
        if (wx[26] == null) {
            return short ? "NO STORM" : "NO TSTORM 6H";
        }
        if (wx[26] <= Time.now().value() + 900) {
            return p + "NOW";
        }
        return p + (short ? "" : "~") + clockAt(wx[26]);
    }

    // Minutes until the next change between dry and wet, or null (none within 12 h).
    private function minsLeft() {
        return (wx[23] == null) ? null : (wx[23] - Time.now().value()) / 60;
    }

    // The next change between dry and wet, approximate on purpose. With native 15-minute data (US, Central Europe)
    // a countdown to the 15-minute block; elsewhere the forecast is hourly, so the hour it will have changed by:
    // "RAIN BY 16:00" (the end of the first wet hour; it may start any time in that hour), "DRY BY 15:00" (the start
    // of the first dry hour). Line 3: "RAIN IN 25M", "SNOW IN 4H",
    // "DRY 12H+", "DRY IN 25M" (raining now), "RAIN +14MM" (raining with no end in 12 h: the amount still to come in those 12 h;
    // "RAIN 12H+" when it is under 0.5), and "RAIN DUE" / "DRY DUE"
    // once the forecast moment has passed; minutes rounded to 5 below 100 minutes, then whole hours.
    // Columns: "~25M", "~4H", "DRY", "DUE", and "NOW" while it falls.
    private function wetText(labelled, left) {
        if (wx[33] == null) {
            return labelled ? "PRECIP --" : "--";
        }
        var t = null;
        if (left != null && left > 0) {
            if (wx[36] != null && (wx[36] & 1) == 1) {   // native 15-minute data: a countdown
                var r = (left + 2) / 5 * 5;
                t = (labelled ? "IN " : "~") + ((left < 100) ? ((r < 5) ? 5 : r).format("%d") + "M" : ((left + 30) / 60).format("%d") + "H");
            } else {                                     // hourly data only: the hour it will have changed by
                t = labelled ? "BY " + clockAt(wx[23]) : clockAt(wx[23]);   // "RAIN BY 16:00"; columns: "16:00"
            }
        }
        var wet = wx[33] == 1;
        if (!labelled) {
            return wet ? "NOW" : ((left == null) ? "DRY" : ((t == null) ? "DUE" : t));
        }
        var snow = (wx[34] != null) ? wx[34] == 1 : (wx[1] != null && wx[1] <= 1);
        var word = snow ? "SNOW" : "RAIN";
        if (left == null) {
            if (!wet) {
                return "DRY 12H+";
            }
            if (wx[35] == null || wx[35] < 0.5) {
                return word + " 12H+";
            }
            return word + " +" + (tempF ? (wx[35] / ((wx[34] == 1) ? 2.54 : 25.4)).format("%.1f") + "IN"
                                        : num(wx[35]) + ((wx[34] == 1) ? "CM" : "MM"));   // more to come in 12 h
        }
        return (wet ? "DRY" : word) + ((t == null) ? " DUE" : " " + t);
    }

    // Context: the weather or light message most likely to change what you do next. 1 act now: snow with gusts
    // (snow falling, gusts 15.6+ m/s), gusts of force 8+, heat (feels-like 40°+ or air 38°+), windchill (feels-like
    // -28° or below), and
    // dense fog (a fog code and visibility under 400 m), EXTREME air, freezing rain (its codes); 2 under 30 min of
    // light left; 3 rain or snow starting or stopping within 2 h; 4 light running out (2 h); 5 worth adapting to:
    // force 7 gusts, fog (a fog code), UV 8+, POOR air or worse; 6 quiet: the dry/wet outlook, or without weather
    // the next sun event ("SETS 20:25" / "RISES 06:10"). Fog needs a fog code: model visibility alone drops in humid
    // air without fog. No thunderstorm from storm energy (CAPE) alone: that is not a storm forecast. Weather values
    // expire with the forecast (clearNow), so old data cannot produce a message.
    private function contextText() {
        var left = minsLeft();
        var t1 = wx[1];                                  // temperature, feels-like, wet now, snow: read many times
        var fl = wx[4];
        var w = wx[33];
        var sn = wx[34];
        var ct = System.getClockTime();
        var nowMin = ct.hour * 60 + ct.min;
        var light = (sunsetMin >= 0 && nowMin >= sunriseMin && nowMin < sunsetMin) ? sunsetMin - nowMin : 999;
        var g = (wx[7] == null) ? 0 : wx[7];
        var a = (wx[29] == null) ? 0 : wx[29];
        var fog = wx[2] == 8;                      // a fog code (45/48; Garmin: fog), not visibility alone
        var k = 6;                                       // 1 gust, 2 fog, 3 air, 4 freezing rain, 5 light, 6 dry/wet, 8 UV,
                                                         // 12 snow line, 13 colder by day, 14 storm signs, 15 tomorrow
        var feels = (fl == null) ? 0 : fl;
        var gh = (wx[37] == null) ? 0 : wx[37];        // the strongest gust of the coming hour (forecast)
        var nowS = Time.now().value();
        var storm = (wx[26] == null) ? 9999 : (wx[26] - nowS) / 60;   // minutes to a forecast storm
        // the snow line, about 300 m below the freezing level (rule of thumb), up to 800 m above you while it
        // rains or will within 3 hours; in the user's units, like the altitude
        var sl = (wx[27] == null || altitude == null || sn == 1) ? -1 : ft(wx[27] - 300) - altitude;
        ctxWarn = true;                                  // the messages up to "cold" ask for action now: boxed
        if (w == 1 && sn == 1 && g >= 15.6) {
            k = 11;                                      // blowing snow: snow falling, gusts 15.6+ m/s (blizzard wind)
        } else if (g >= 17.2 || gh >= 17.2) {
            k = 1;                                       // gusts of force 8+, now or within the hour
        } else if (storm <= 60) {
            k = 7;                                       // a thunderstorm within the hour: act now
        } else if (fog && wx[9] != null && wx[9] < 400) {
            k = 2;                                       // dense fog: act now
        } else if (a >= 6) {
            k = 3;
        } else if (wx[2] == 49 || (wx[36] != null && (wx[36] & 2) == 2)) {
            k = 4;                                       // freezing drizzle or rain codes (56, 57, 66, 67), now or next hour
        } else if (t1 != null && (feels >= 40 || t1 >= 38)) {
            k = 9;                                       // heat: feels-like 40°+ or air 38°+
        } else if (fl != null && feels <= -28) {
            k = 10;                                      // cold: feels-like (wind chill) -28° or below
        } else {
            ctxWarn = false;                                 // from here on: plain text
            if (light <= 30) {
                k = 5;
            } else if (storm <= 120) {
                k = 7;                                       // a thunderstorm beats the rain it brings
            } else if (w != null && left != null && left <= 120) {
                k = 6;
            } else if (sl > 0 && sl <= ft(800) && (w == 1 || (w == 0 && left != null && left <= 180))) {
                k = 12;                                      // rain here, snow not far above
            } else if (light <= 120) {
                k = 5;
            } else if (storm <= 360) {
                k = 7;                                       // a thunderstorm forecast within 6 h
            } else if (wx[38] != null && wx[39] != null && t1 != null && t1 - wx[38] >= 5 && sunriseMin >= 0
                       && nowMin >= sunriseMin && nowMin + (wx[39] - nowS) / 60 <= sunsetMin - 60) {
                k = 13;                                      // 5°+ colder within 3 h, by day: a front. A normal afternoon
                                                             // cools slower than that, and the last hour before sunset and
                                                             // the night cool on their own, so they don't count
            } else if (pressureDrop > 300.0) {
                k = 14;                                      // storm signs: more than 3 hPa lost in 3 hours (works offline)
            } else if (g >= 13.9 || gh >= 13.9) {
                k = 1;
            } else if (fog) {
                k = 2;
            } else if (wx[11] != null && wx[11] >= 8) {
                k = 8;
            } else if (a >= 4) {
                k = 3;
            } else if (nowMin >= 1020 && wx[18] != null && wx[12] != null && (wx[18] - wx[12]).abs() >= 8) {
                k = 15;                                      // from 17:00: tomorrow's high 8°+ away from today's
            }
        }
        if (k == 1) {                                    // now, or "~" when only the coming hour has them
            return (g >= gh) ? "GUST " + speedText(wx[7]) : "GUST ~" + speedText(wx[37]);   // "~": forecast
        } else if (k == 2) {
            if (t1 != null && t1 <= 0) {
                return "FREEZING FOG";
            }
            return (wx[9] == null) ? "FOG" : "FOG " + extraText(13) + (distMi ? " MI" : " KM");
        } else if (k == 3) {
            return lateText(7, true);
        } else if (k == 4) {
            return (wx[2] == 49) ? "FREEZING RAIN" : "ICE RAIN ~1H";
        } else if (k == 5) {
            return "LIGHT " + hm(light);
        } else if (k == 7) {
            return stormText(false);
        } else if (k == 9) {
            return "HEAT " + degText((feels > t1) ? feels : t1);
        } else if (k == 10) {
            return "WINDCHILL " + degText(feels);
        } else if (k == 11) {
            return "SNOW + GUSTS";
        } else if (k == 8) {
            return "UV " + num(wx[11]) + " HIGH";
        } else if (k == 12) {
            return "SNOW >" + (((ft(wx[27] - 300) + 50) / 100).toNumber() * 100) + eUnit();   // "SNOW >1800 M"
        } else if (k == 13) {
            return "TO " + degText(wx[38]) + " BY " + clockAt(wx[39]);
        } else if (k == 14) {
            return "BARO FALLING";
        } else if (k == 15) {
            return "TMRW HIGH " + degText(wx[18]);
        }
        if (w != null) {
            return wetText(true, left);
        }
        var ns = nextSun(nowMin);
        return (ns == null) ? "--" : ((ns[0] == sunsetText) ? "SETS " : "RISES ") + ns[0];   // which sun event
    }

    // A speed in m/s as a number in km/h or mph ("--" if missing).
    private function speedNum(ms) {
        return (ms == null) ? "--" : num(ms * (distMi ? 2.23694 : 3.6));
    }

    private function speedText(ms) {
        return (ms == null) ? "--" : speedNum(ms) + (distMi ? " MPH" : " KMH");
    }

    // A height in metres in the user's elevation units, and the unit text.
    private function ft(m) {
        return elevFt ? m * 3.28084 : m;
    }

    private function eUnit() {
        return elevFt ? " FT" : " M";
    }

    // A duration in minutes: "26M", "1H20" (not 1:20, which reads as a clock time).
    private function hm(m) {
        return (m < 60) ? m.format("%d") + "M" : (m / 60).format("%d") + "H" + (m % 60).format("%02d");
    }

    // The share of the moon that is lit, 0..100.
    private function moonLit(nowS) {
        return (1.0 - Math.cos(2.0 * Math.PI * moonAge(nowS) / SYNODIC)) * 50.0;
    }

    // The pressure trend as a glyph: up, down or level.
    private function trendGlyph() {
        return (pressureTrend > 0) ? "\u00a5" : ((pressureTrend < 0) ? "\u00a6" : "\u00a7");
    }

    // The next sunrise or sunset: [its time text, minutes until it], or null without sun times.
    private function nextSun(nowMin) {
        if (sunriseMin < 0 || sunsetMin < 0) {
            return null;
        }
        if (nowMin < sunriseMin) {
            return [ sunriseText, sunriseMin - nowMin ];
        }
        if (nowMin < sunsetMin) {
            return [ sunsetText, sunsetMin - nowMin ];
        }
        return [ sunriseText, sunriseMin + 1440 - nowMin ];
    }

    // Today's activity data. Asked for where a value is needed and let go at once: a record is 0.5 kB, and holding
    // one through the redraw (as up to 1.9.27) was part of its memory peak.
    private function actInfo() {
        return ActivityMonitor.getInfo();
    }

    private function degText(c) {
        return (c == null) ? "--" : num(userTemp(c)) + "\u00b0";
    }

    private function pctText(v) {
        return (v == null) ? "--" : num(v) + "%";
    }

    // Dew point from temperature and humidity (Magnus formula), C.
    private function dewPoint() {
        if (wx[1] == null || wx[3] == null || wx[3] <= 0) {
            return null;
        }
        var t = wx[1].toFloat();
        var g = Math.ln(wx[3] / 100.0) + 17.62 * t / (243.12 + t);
        return 243.12 * g / (17.62 - g);
    }

    // Today's local time (minutes) when the sun crosses a zenith angle; -1 if unknown.
    private function sunAt(zen, rising, dayShift) {
        if (locLat == null || locLon == null) {
            return -1;
        }
        var d = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var m = sunEvent(dayOfYear(d.year, d.month, d.day) + dayShift, locLat, locLon,
                         System.getClockTime().timeZoneOffset / 3600.0, rising, zen);
        return (m == null) ? -1 : m;
    }

    // "LABEL time" for the next of a morning / evening pair, e.g. BMNT 5:41 or EENT 19:52.
    private function pairText(zen, morningLabel, eveningLabel) {
        var a = sunAt(zen, true, 0);
        var b = sunAt(zen, false, 0);
        if (a < 0 || b < 0) {
            return morningLabel + " --";
        }
        var ct = System.getClockTime();
        var nowMin = ct.hour * 60 + ct.min;
        var m = (nowMin < a || nowMin >= b) ? a : b;
        return ((m == a) ? morningLabel : eveningLabel) + " " + clockText(m / 60, m % 60);
    }

    // Days from 1970-01-01 to a civil date (no time zone involved).
    private function dayNumber(y, m, d) {
        if (m <= 2) {
            y -= 1;
        }
        var era = y / 400;
        var yoe = y - era * 400;
        var mp = (m + 9) % 12;
        var doy = (153 * mp + 2) / 5 + d - 1;
        return era * 146097 + yoe * 365 + yoe / 4 - yoe / 100 + doy - 719468;
    }

    // Countdown to the date and time set in Time: "D-12 T-21:44" (line 3) or "D-12" (columns);
    // on the last day "T-05:42"; after the moment the signs flip to "+".
    private function countdownText(full) {
        var g = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var diff = cfg[Cfg.CD_TIME] * 900 - g.hour * 3600 - g.min * 60;
        if (cfg[Cfg.CD_YEAR] != 20) {                    // 20: every day (only the time counts; after it, T+)
            diff += (dayNumber(2026 + cfg[Cfg.CD_YEAR], cfg[Cfg.CD_MONTH] + 1, cfg[Cfg.CD_DAY] + 1)
                     - dayNumber(g.year, g.month, g.day)) * 86400;
        }
        var sign = (diff >= 0) ? "-" : "+";
        diff = diff.abs();
        var t = "T" + sign + (diff % 86400 / 3600).format("%02d") + ":" + (diff % 3600 / 60).format("%02d");
        if (diff < 86400) {
            return t;
        }
        var d = "D" + sign + (diff / 86400).format("%d");
        return full ? d + " " + t : d;
    }


    // Line 3 texts for the options from Rain chance on (index 8 and up).
    private function line3Text(k, now) {
        if (k > Cfg.R3_OFF) {
            return lateText(k - Cfg.R3_OFF - 1, true);
        }
        if ((k == 0 || k == 1) && polar != 0) {
            return (polar > 0) ? "POLAR DAY" : "POLAR NIGHT";
        }
        if (k == 0) {                                        // next sunrise/set, dot, time left
            var ct = System.getClockTime();
            var ns = nextSun(ct.hour * 60 + ct.min);
            return (ns == null) ? "\u00a1--:--" : "\u00a1" + ns[0] + "\u00a8" + hm(ns[1]);
        } else if (k == 1) {
            return sunriseText + "\u00a2" + sunsetText;
        } else if (k == 2) {                               // thunderstorm forecast (replaced the 2nd time zone)
            return stormText(false);
        } else if (k == 3) {
            return trendGlyph() + ((pressure == null) ? "--" : num(pressure / 100.0) + " HPA");
        } else if (k == 4) {
            return "\u00a3" + num(userTemp(wx[12])) + "\u00a4" + num(userTemp(wx[13]));
        } else if (k == 5) {
            return "\u00a9" + ((altitude == null) ? "--" : num(altitude) + eUnit());
        } else if (k == 6) {
            return "\u00aa" + compact(actInfo().steps);
        }
        if (k == 8) {
            return ((wxTs != null) ? "RAIN 3H " : "RAIN ") + pctText(wx[14]);   // Open-Meteo: next 3 hours
        } else if (k <= 11) {
            return [ "HUMID ", "FEELS ", "DEW " ][k - 9] + extraText(k - 7);   // the columns' texts 2, 3, 4
        } else if (k == 12) {
            if (sunriseMin < 0 || sunsetMin < 0) {
                return (polar == 0) ? "DAY --" : ((polar > 0) ? "DAY 24H" : "DAY 0H");
            }
            var len = sunsetMin - sunriseMin;
            var t = "DAY " + hm(len);
            var y0 = sunAt(90.833, true, -1);
            var y1 = sunAt(90.833, false, -1);
            if (y0 >= 0 && y1 >= 0) {
                var dl = len - (y1 - y0);
                t += " " + ((dl >= 0) ? "+" : "") + dl.format("%d") + "M";
            }
            return t;
        } else if (k == 13) {
            if (sunriseMin < 0 || sunsetMin < 0) {
                return "NOON --";
            }
            var nm = (sunriseMin + sunsetMin) / 2;
            return "NOON " + clockText(nm / 60, nm % 60);
        } else if (k == 14) {
            return pairText(84.0, "GOLD TIL", "GOLD");
        } else if (k == 15) {
            return pairText(96.0, "FIRST", "LAST");
        } else if (k == 16) {                               // visibility (replaced BMNT/EENT)
            return (wx[9] == null) ? "VIS --" : "VIS " + extraText(13) + (distMi ? " MI" : " KM");
        } else if (k == 17) {
            return "MOON " + extraText(17);
        } else if (k == 18) {
            var dd = 14.765 - moonAge(now.value());
            if (dd < 0) {
                dd += SYNODIC;
            }
            return (dd < 1.0) ? "FULL MOON" : "FULL " + dd.toNumber().format("%d") + "D";
        } else if (k == 19) {                               // rain in the last hour (replaced the position)
            if (wx[10] == null) {
                return "RAIN 1H --";
            }
            return "RAIN 1H " + ((!tempF && wx[10] >= 10) ? num(wx[10]) : extraText(14)) + (tempF ? " IN" : " MM");
        } else if (k == 20) {
            return countdownText(true);
        } else if (k == 21) {
            return "BREATH " + num(actInfo().respirationRate);
        } else if (k == 22) {
            return "GUST " + speedText(wx[7]);
        }
        return "CLOUD " + pctText(wx[8]);
    }

    // Column texts for the options from Wind on (k = kind - 14).
    private function extraText(k) {
        if (k == 34) {                                   // wind force (Beaufort), column
            return bft(wx[5]);
        }
        if (k == 35) {
            return lateText(26, false);                  // recovery time
        }
        if (k == 33) {                                   // metres descended today (column), in elevation units
            var md = actInfo().metersDescended;
            return (md == null) ? "--" : num(ft(md));
        }
        if (k >= 18) {
            return lateText(k - 17, false);
        }
        if (k == 16) {
            return num(wx[11]);
        } else if (k == 17) {
            return pctText(pctMetric(3));
        }
        if (k == 0) {
            return speedNum(wx[5]);
        } else if (k == 1) {
            return pctText(wx[14]);
        } else if (k == 2) {
            return pctText(wx[3]);
        } else if (k == 3) {
            return degText(wx[4]);
        } else if (k == 4) {
            return degText(dewPoint());
        } else if (k == 5) {
            return num(userTemp(wx[12])) + "/" + num(userTemp(wx[13]));
        } else if (k == 6) {
            return num(restHr);
        } else if (k == 7) {
            return num(actInfo().respirationRate);
        } else if (k == 8) {
            var mc = actInfo().metersClimbed;
            return (mc == null) ? "--" : num(ft(mc));
        } else if (k == 9) {
            return num(actInfo().floorsDescended);
        } else if (k == 10) {
            return countdownText(false);
        } else if (k == 11) {
            return speedNum(wx[7]);
        } else if (k == 12) {
            return pctText(wx[8]);
        } else if (k == 13) {
            return (wx[9] == null) ? "--" : (wx[9] / (distMi ? 1609.34 : 1000.0)).format("%.1f");
        }
        return (wx[10] == null) ? "--" : (tempF ? (wx[10] / 25.4).format("%.2f") : wx[10].format("%.1f"));
    }

    // Small direction arrow (wind blowing toward the arrow), 9 px.
    // Wind arrow (pointing downwind) centred on cx, cy: one of 16 pre-turned glyphs (icon font, outside the app's
    // memory); a dash without a direction.
    private function drawArrowSmall(dc as Dc, cx, cy, bearing) as Void {
        if (bearing == null) {
            dc.fillRectangle(cx - 2, cy, 5, 1);
            return;
        }
        drawIcon(dc, Ic.AR0 + ((bearing + 11.25) / 22.5).toNumber() % 16, cx - 5, cy - 5);
    }

    // The moon's phase as one of n glyphs (16 for the circle, 8 for line 1), mirrored in the southern hemisphere.
    private function moonGlyph(nowS, n) {
        var i = (moonAge(nowS) * n / SYNODIC + 0.5).toNumber() % n;
        return (locLat != null && locLat < 0) ? (n - i) % n : i;
    }

    // Chart layout: three columns, dotted dividers and the chart.
    private function drawChartLower(dc as Dc) as Void {
        // only the columns in use, spread evenly: 3 at 40/88/136, 2 at 52/124 (one divider), 1 centred
        var n = 0;
        for (var c = 0; c < 3; c += 1) {
            n += (cfg[Cfg.COL1 + c] == Cfg.CO_OFF) ? 0 : 1;
        }
        var x = (n == 3) ? 40 : ((n == 2) ? 52 : 88);
        for (var c = 0; c < 3; c += 1) {
            if (cfg[Cfg.COL1 + c] != Cfg.CO_OFF) {
                drawColumn(dc, cfg[Cfg.COL1 + c], x);
                x += (n == 3) ? 48 : 72;
            }
        }
        for (var y = 118; y <= 143; y += 2) {
            if (n == 3) {
                dc.drawPoint(64, y);
                dc.drawPoint(112, y);
            } else if (n == 2) {
                dc.drawPoint(88, y);
            }
        }
        if (cfg[Cfg.CHART] == 25) {
            // Big text instead of the chart: a line-3 metric in the 18 px font (the small font if too wide)
            var bc = cfg[Cfg.BIG];
            if (bc != Cfg.R3_OFF && fBig != null) {
                var bt = (bc == 7) ? "WIND " + speedText(wx[5]) : line3Text(bc, Time.now());
                var bf = (dc.getTextWidthInPixels(bt, fBig) <= 120) ? fBig : fSmall;   // panel: x 26..150 at row 161
                lineText(dc, 88, (bf == fBig) ? 151 : 154, bf, bt, Graphics.TEXT_JUSTIFY_CENTER, bc);   // centred on the chart's band
            }
        }
        if (chartBars != null) {
            for (var i = 0; i < GRAPH_BARS; i += 1) {
                var hgt = chartBars[i];
                if (hgt > 0) {
                    dc.fillRectangle(GRAPH_X + 2 * i, GRAPH_BOTTOM - hgt, 1, hgt);
                }
            }
        }
        if (awake && (cfg[Cfg.WRIST] & 4) == 0 && chartBars != null) {
            // wrist raise: lowest value at the left edge, highest at the right edge, in the space beside the
            // chart (rows 146-153); they only overlap the outermost bars, on cleared patches
            var loT = glyphs(3, chartText(chartLo));
            var hiT = glyphs(3, chartText(chartHi));
            var lw = dc.getTextWidthInPixels(loT, fSmall);
            var hw = dc.getTextWidthInPixels(hiT, fSmall);
            dc.setColor(bg, bg);
            dc.fillRectangle(16, 145, lw + 9, 10);
            dc.fillRectangle(150 - hw, 145, hw + 9, 10);
            dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(17, 148, 5, 1);                 // down triangle, then the lowest value
            dc.fillRectangle(18, 149, 3, 1);
            dc.fillRectangle(19, 150, 1, 1);
            dc.drawText(23, 146, fSmall, loT, Graphics.TEXT_JUSTIFY_LEFT);
            dc.drawText(151, 146, fSmall, hiT, Graphics.TEXT_JUSTIFY_RIGHT);
            dc.fillRectangle(155, 148, 1, 1);                // the highest value, then an up triangle
            dc.fillRectangle(154, 149, 3, 1);
            dc.fillRectangle(153, 150, 5, 1);
        }
    }

    // A chart value in its unit: pressure in hPa, altitude in m or ft, temperature in C or F.
    private function chartText(v) {
        var k = cfg[Cfg.CHART] / 3;
        if (k == Cfg.CH_PRESSURE) {
            v = v / 100.0;
        } else if (k == Cfg.CH_ALTITUDE && elevFt) {
            v = v * 3.28084;
        } else if (k == Cfg.CH_TEMP) {
            v = userTemp(v);
        }
        return num(v);
    }

    // Vertical side gauges on both edges (rows 85..132, the same span for both styles):
    //  style 0 Bar    thick fill from the bottom on a 1 px track (Enduro style)
    //  style 1 Blocks 12 square blocks (3 px, 1 px gaps); empty blocks show as a centre line
    // Ticks point inward at 25 / 50 / 75 % (the 50 % tick is longer); the glyph sits on top.
    // The right gauge sits 2 px further in than the left one mirrored: on the Instinct 3 Solar 45 mm the bezel
    // covers the screen's outermost columns on the right (user report), which cut the gauge off.
    // Left gauge mirrors the right one: 2 px in from the bezel on both sides (left moved in 1.9.24).
    private function drawSideGauges(dc as Dc) as Void {
        for (var side = 0; side < 2; side += 1) {
            var kind = cfg[(side == 0) ? Cfg.GAUGE_L : Cfg.GAUGE_R];
            if (kind == Cfg.GA_OFF) {
                continue;
            }
            var left = side == 0;
            var value = gaugeValue(kind);
            if (value != null && detailsGauges()) {
                // wrist raise, both layouts: the exact value just below the time (UV and air quality as is)
                dc.drawText(left ? 14 : 161, 116, fSmall,
                            glyphs(3, num((kind == Cfg.GA_OFF + 5) ? wx[11] : ((kind == Cfg.GA_OFF + 7) ? wx[29] : value))),
                            left ? Graphics.TEXT_JUSTIFY_LEFT : Graphics.TEXT_JUSTIFY_RIGHT);
            }
            var blocks = cfg[Cfg.GAUGE_STYLE] == 1;
            if (blocks) {
                var bx = left ? 3 : 167;
                var lit = (value == null) ? 0 : (value * 12 / 100.0 + 0.5).toNumber();
                for (var i = 0; i < 12; i += 1) {
                    var y0 = 130 - 4 * i;
                    if (i < lit) {
                        dc.fillRectangle(bx, y0, 6, 3);
                    } else {
                        dc.fillRectangle(left ? 6 : 170, y0, 1, 3);
                    }
                }
            } else {
                dc.fillRectangle(left ? 4 : 171, 85, 1, 48);
                if (value != null) {
                    var h = (48 * ((value > 100) ? 100 : value) / 100.0 + 0.5).toNumber();
                    if (h > 0) {
                        dc.fillRectangle(left ? 3 : 169, 133 - h, 4, h);
                    }
                }
            }
            var tx = left ? (blocks ? 10 : 8) : (blocks ? 162 : 164);
            // on wrist raise the value sits beside the 25 % tick, which then read as a minus sign: left out
            for (var q = (value != null && detailsGauges()) ? 1 : 0; q < 3; q += 1) {
                var ty = 121 - 12 * q;                       // 25 %, 50 %, 75 %
                var len = (q == 1) ? 3 : 2;
                dc.fillRectangle(left ? tx : tx + 3 - len, ty, len, 1);
            }
            if (value != null && value > 100) {              // over goal: a small arrow on top
                var ax = left ? 4 : 168;
                dc.fillRectangle(ax + 1, 82, 2, 1);
                dc.fillRectangle(ax, 83, 4, 1);
            }
            drawIconBox(dc, Ic.GAUGE[kind], left ? 2 : 163, 73, 11, 9);
        }
    }

    // 0..100 for an edge gauge, or null when there is no data.
    private function gaugeValue(kind) {
        if (kind > Cfg.GA_OFF) {
            return pctMetric(kind - Cfg.GA_OFF - 1);
        }
        if (kind == Cfg.GA_STRESS) {
            return stress;
        }
        if (kind == Cfg.GA_BB) {
            return bodyBattery;
        }
        if (kind == Cfg.GA_BATTERY) {
            return battery;
        }
        if (kind == Cfg.GA_SOLAR) {
            return solarNow;
        }
        if (kind == Cfg.GA_DAYLIGHT) {
            return daylightLeft();                       // share of today's daylight still to come
        }
        var info = actInfo();
        if (kind == Cfg.GA_STEPS) {
            return ratioRaw(info.steps, info.stepGoal);
        }
        if (kind == Cfg.GA_INTENSITY) {
            var wk = info.activeMinutesWeek;
            if (wk != null) {
                return ratioRaw(wk.total, info.activeMinutesWeekGoal);
            }
            return null;
        }
        if (kind == Cfg.GA_FLOORS) {
            return ratioRaw(info.floorsClimbed, info.floorsClimbedGoal);
        }
        return (info.moveBarLevel != null) ? info.moveBarLevel * 20 : null;   // move alert: levels 0..5
    }

    private function fieldText(kind) {
        var info = actInfo();
        if (kind == Cfg.FI_STEPS) {
            return compact(info.steps);
        }
        if (kind == Cfg.FI_INT_DAY || kind == Cfg.FI_INT_WEEK) {
            var am = null;
            if (kind == Cfg.FI_INT_DAY) {
                am = info.activeMinutesDay;
            }
            if (kind == Cfg.FI_INT_WEEK) {
                am = info.activeMinutesWeek;
            }
            return (am == null) ? "--" : num(am.total);
        }
        if (kind == Cfg.FI_CALORIES) {
            return num(info.calories);
        }
        if (kind == Cfg.FI_DISTANCE) {
            var cm = info.distance;
            if (cm == null) {
                return "--";
            }
            var km = cm / (distMi ? 160934.4 : 100000.0);      // miles or km, per the watch
            return (km < 100.0) ? km.format("%.1f") : num(km);
        }
        if (kind == Cfg.FI_FLOORS) {
            return num(info.floorsClimbed);
        }
        if (kind == Cfg.FI_ALTITUDE) {
            return num(altitude);
        }
        if (kind == Cfg.FI_PRESSURE) {
            return (pressure == null) ? "--" : num(pressure / 100.0);
        }
        if (kind == Cfg.FI_NOTIF) {
            return num(notifs);
        }
        if (kind == Cfg.FI_BATT_DAYS) {
            return num(battDays);
        }
        if (kind == Cfg.FI_BB) {
            return num(bodyBattery);
        }
        return num(stress);
    }

    // ------------------------------------------------------------ drawing

    // One column: icon on top, value in the 15 px data font below, centred.
    private function drawColumn(dc as Dc, kind, cx) as Void {
        if (kind == Cfg.CO_OFF) {
            return;
        }
        var icon;
        var text;
        if (kind >= 14) {
            text = extraText(kind - 14);
            icon = Ic.COL[kind - 14];
            if (kind == 14) {                                // wind: the icon is the direction arrow
                drawArrowSmall(dc, cx, 122, wx[6]);
                icon = 255;
            }
        } else if (kind == Cfg.CO_HR) {
            icon = Ic.I_HEART;
            text = num(hrNow);
        } else if (kind == Cfg.CO_SPO2) {
            icon = Ic.F_DROP;
            text = (spo2 == null) ? "--" : num(spo2) + "%";
        } else {
            icon = Ic.FIELD[kind];
            text = fieldText(kind);
        }
        if (icon != 255) {
            drawIconBox(dc, icon, cx - 5, 117, 11, 11);
        }
        var t = glyphs(2, text);                      // the small text when it is too wide in the column size
        var small = dc.getTextWidthInPixels(t, fSmall) > 46;
        dc.drawText(cx, small ? 131 : 129, fSmall, small ? text : t, Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function colWants(kind) {
        return cfg[Cfg.COL1] == kind || cfg[Cfg.COL2] == kind || cfg[Cfg.COL3] == kind;
    }

    // Average per slot over the span; null if there is no data at all.
    // Solar chart: from its own recorder (one reading a minute), sorted into the slots.
    private function computeChart(kind, span, nowSec) {
        var n = GRAPH_BARS;
        var sums = new [n];
        var counts = new [n]b;
        for (var i = 0; i < n; i += 1) {
            sums[i] = 0.0;
        }
        var start = nowSec - span;
        for (var k = 0; k < span / 60 && k < SOLAR_LEN; k += 1) {
            var sv = solarBuf[(solarPos - 1 - k + 2 * SOLAR_LEN) % SOLAR_LEN];
            if (sv != 255) {
                var slotS = (((solarLastMin - k) * 60 - start) * n) / span;
                if (slotS >= 0 && slotS < n) {
                    sums[slotS] += sv;
                    counts[slotS] += 1;
                }
            }
        }
        return barsOf(sums, counts);
    }

    // Slot averages -> bar heights 1..GRAPH_MAX_H (0 = no data), as bytes; also keeps the chart's range.
    private function barsOf(sums, counts) {
        var lo = null;
        var hi = null;
        var i;
        for (i = 0; i < GRAPH_BARS; i += 1) {
            if (counts[i] > 0) {
                var a = sums[i] / counts[i];
                lo = (lo == null || a < lo) ? a : lo;
                hi = (hi == null || a > hi) ? a : hi;
            }
        }
        if (lo == null) {
            return null;
        }
        chartLo = lo;
        chartHi = hi;
        var bars = new [GRAPH_BARS]b;
        for (i = 0; i < GRAPH_BARS; i += 1) {
            if (counts[i] > 0) {
                bars[i] = (hi > lo) ? 1 + ((sums[i] / counts[i] - lo) * (GRAPH_MAX_H - 1) / (hi - lo)).toNumber() : 6;
            }
        }
        return bars;
    }

    // History charts (heart rate, stress, Body Battery, pressure, altitude, temperature, Pulse Ox) are kept
    // incrementally on a fixed time grid: the whole window is read only outside redraws (rebuildChart, from
    // onShow or onEnterSleep); each minute only the samples since the last read are added (updateChart).
    private function slotOf(sec, span) {
        return (sec.toLong() * GRAPH_BARS / span).toNumber();
    }

    private function chartSpan() {
        var n = cfg[Cfg.CHART] % 3;
        return (n == 0) ? 3600 : ((n == 1) ? 10800 : 14400); // 1 h, 3 h, 4 h
    }

    private function rebuildChart() as Void {
        chartWait = 0;                                       // (done: no second rebuild if sleep came first)
        var kind = cfg[Cfg.CHART] / 3;
        cKey = cfg[Cfg.CHART];
        cStale = false;
        if (cfg[Cfg.LAYOUT] != 1 || kind >= Cfg.CH_SOLAR) {   // Rows layout, solar (own recorder) or off
            cSum = null;
            cCnt = null;
            chartBars = null;
            return;
        }
        var span = chartSpan();
        var now = Time.now().value();
        cSum = new [GRAPH_BARS];
        cCnt = new [GRAPH_BARS]b;
        for (var i = 0; i < GRAPH_BARS; i += 1) {
            cSum[i] = 0.0;
        }
        cSlot = slotOf(now, span);
        cRead = now - span;
        if (!addHistory(kind, span, span)) {                 // exactly 1, 3 or 4 hours
            cSum = null;                                     // no room even here: try again two redraws from now
            chartWait = 2;                                   // (up to 1.10 beta 8 only at the next sleep: a blank chart)
            return;
        }
        chartBars = barsOf(cSum, cCnt);
    }

    // Each minute (inside the redraw): move the window to now and add the samples since the last read.
    private function updateChart(nowSec) as Void {
        if (cSum == null || cKey != cfg[Cfg.CHART]) {
            return;                                          // rebuilt outside redraws
        }
        var span = chartSpan();
        var shift = slotOf(nowSec, span) - cSlot;
        if (shift == 0 && cCnt[GRAPH_BARS - 1] > 0) {
            return;                                          // the same bar as at the last read (one bar is 67, 200 or
        }                                                    // 267 seconds): its samples are read when it is full
        if (shift > 9) {
            cStale = true;                                   // a long gap: read the whole window again at the
        }                                                    // next wrist raise (onEnterSleep), outside a redraw
        if (shift > 0) {
            for (var i = 0; i < GRAPH_BARS; i += 1) {
                var src = i + shift;
                cSum[i] = (src < GRAPH_BARS) ? cSum[src] : 0.0;
                cCnt[i] = (src < GRAPH_BARS) ? cCnt[src] : 0;
            }
            cSlot += shift;
        }
        // the watch writes its history in batches, often minutes late while asleep: the last 30 minutes, newest
        // first, down to the newest sample already added, so a late batch is never lost
        var kind = cfg[Cfg.CHART] / 3;
        addHistory(kind, span, 1800);
        // until the batch arrives, the newest bar shows the live value (heart rate) or the latest one read,
        // once, so the chart never trails behind; the real samples join the same bar later
        if (cCnt[GRAPH_BARS - 1] == 0) {
            var lv = (kind == Cfg.CH_HR && hrNow != null) ? hrNow.toFloat() : cLast;
            if (lv != null && validSample(kind, lv)) {
                cSum[GRAPH_BARS - 1] = lv;
                cCnt[GRAPH_BARS - 1] = 1;
            }
        }
        chartBars = barsOf(cSum, cCnt);
    }

    // Adds the samples newer than cRead (from the last `seconds`) to their slots; false if skipped for memory.
    // Reads newest first and stops at the first sample the chart already has, or after 600 samples, so a
    // firmware that returns more history than asked can never keep the face busy for long. Periods are always
    // round (30 min, 1, 3 or 4 h): some firmware stops the app on an odd number of seconds (Instinct 2,
    // stress history).
    private function addHistory(kind, span, seconds) {
        var iter = history(kind, seconds, true);
        if (iter == null) {
            return false;
        }
        var newest = cRead;
        var got = false;
        var smp = iter.next();
        for (var n = 0; smp != null && n < 600; n += 1) {
            var w = smp.when;
            if (w != null) {
                if (w.value() <= cRead) {
                    break;                                   // already in the chart (and so is all that follows)
                }
                var d = smp.data;
                if (d != null) {
                    var v = d.toFloat();
                    var k = GRAPH_BARS - 1 - (cSlot - slotOf(w.value(), span));
                    if (validSample(kind, v) && k >= 0 && k < GRAPH_BARS && cCnt[k] < 255) {
                        cSum[k] += v;
                        cCnt[k] += 1;
                        if (!got) {
                            cLast = v;                       // the latest value (the first valid one, newest first)
                            got = true;
                        }
                    }
                }
                newest = (w.value() > newest) ? w.value() : newest;
            }
            smp = iter.next();
        }
        cRead = newest;
        return true;
    }

    // One solar sample a minute into a ring buffer; saved every 10 minutes.
    private function recordSolar(nowSec) as Void {
        if (solarBuf == null) {
            return;                                      // history only kept for the solar chart
        }
        var v = 255;
        var si = solarNow;
        if (si != null && si >= 0) {
            v = (si > 100) ? 100 : si.toNumber();
        }
        var m = nowSec / 60;
        if (solarLastMin >= 0) {
            var gap = m - solarLastMin;
            if (gap <= 0) {
                return;
            }
            if (gap > SOLAR_LEN) {
                gap = SOLAR_LEN;
            }
            for (var i = 1; i < gap; i += 1) {
                solarBuf[solarPos] = 255;
                solarPos = (solarPos + 1) % SOLAR_LEN;
            }
        }
        solarBuf[solarPos] = v;
        solarPos = (solarPos + 1) % SOLAR_LEN;
        solarLastMin = m;
        solarSaveCount += 1;
        if (solarSaveCount >= 10) {
            solarSaveCount = 0;
            saveSolar();
        }
    }


    // ------------------------------------------------------------ kept from build 2

    // Wrist raise: the watch redraws every second for a few seconds; show exact values meanwhile.
    function onExitSleep() as Void {
        awake = true;
        if (fSmall != null) {
            readOutside();                               // fresh gauge values the moment the wrist is raised
        }
        WatchUi.requestUpdate();
    }

    function onEnterSleep() as Void {
        awake = false;
        behindMenu = false;                              // safety net: the watch went idle, so no menu is in use
        if (fSmall != null && (cSum == null || cKey != cfg[Cfg.CHART] || cStale)) {
            rebuildChart();                              // never recreate chart buffers while settings are open
        }
        if (fSmall != null && Time.now().value() - sunRead >= 900) {
            updateSun();                                 // position and sun times, outside a redraw
        }
        if (fSmall != null) {
            readOutside();                               // stress, Body Battery, watch temperature, outside a redraw
        }
        WatchUi.requestUpdate();
    }

    // Wrist-raise details, switched on or off per layout in the settings.
    private function detailsRows() {
        return awake && (cfg[Cfg.WRIST] & 1) == 0;       // Rows layout: percent of goal, heart-rate zone
    }

    // Chart layout on wrist raise: side-gauge values (bit 2) and the chart's min / max (bit 4), each on its own.
    private function detailsGauges() {
        return awake && (cfg[Cfg.WRIST] & 2) == 0;
    }


    // While the face is hidden (for example its settings menu is open), drop everything that
    // can be reloaded, so the menu has room. onShow loads it again.
    function onHide() as Void {
        if (solarBuf != null) {
            saveSolar();
        }
        chartBars = null;
        solarBuf = null;
        fBig = null;
        cSum = null;                                   // chart history is rebuilt by onShow()
        cCnt = null;
        hrZones = null;                                // profile zones are reread on the next minute
        fMinutes = null;
        minutesStyle = -1;
        fSmall = null;                               // all fonts go: the menu gets the room
    }

    // Called by the app when settings change in the Garmin Connect app.
    function settingsChanged() as Void {
        onHide();                                        // let the old fonts and chart go before loading again
        onShow();
    }

    // Back in front (start, or after the settings menu): the light reload, plus the saved weather and the
    // chart's full history, which may only be read here and outside redraws.
    function onShow() as Void {
        behindMenu = false;
        reloadLight();
        wxTs = null;                                    // settings may have changed: apply the saved weather again
        loadWeather(stored("wx"), Time.now().value());
        if (sunRead < 0) {
            readDevice();                                // the first values, while there is plenty of room
            updateSun();                                 // first start: the sun times, then the chart's history (its
            rebuildChart();                              // buffers stay: the prayer tables are read before them)
        } else {
            sunRead = Time.now().value() - 900;          // after the menu (or the widgets): sun times at the next quiet
            chartWait = 3;                               // moment (back to sleep); the chart two redraws after this one
            outRead = -1000;                             // (onHide cleared it; onEnterSleep stays the fallback). The
            return;                                      // sensors at the next redraw: the menu is still in memory here
        }
        readOutside();
    }

    // Fonts, settings, theme and layout resources only. Used by onShow and by a redraw that finds the fonts
    // released (the watch can redraw the face while its settings menu opens): a redraw never reads the saved
    // weather or the chart's history; the chart is rebuilt at the next onShow or wrist raise instead.
    private function reloadLight() as Void {
        if (fSmall == null) {                            // first show, or after the settings menu freed them
            fSmall = WatchUi.loadResource(Rez.Fonts.Small);
        }
        cfg = Cfg.loadAll();
        applyTheme();
        loadMinutesFont();
        loadLayoutResources();
        lastMinute = -1;
    }

    // Minutes style: 0 dithered (solid in the light theme), 1 solid, 2 outlined, 3 dithered always.
    // Dithered minutes use the solid time font plus a checkerboard drawn over them in the
    // background colour (see drawTime), so no second 41 px font has to be in memory.
    private function loadMinutesFont() as Void {
        var style = cfg[Cfg.MINUTES];
        if (style == 0 && cfg[Cfg.THEME] == 1) {
            style = 1;
        } else if (style == 3) {
            style = 0;
        }
        ditherMinutes = style == 0;
        if (style == minutesStyle && fMinutes != null) {
            return;
        }
        fMinutes = null;
        fMinutes = (style == 2) ? WatchUi.loadResource(Rez.Fonts.TimeOutline) : fSmall;
        minutesStyle = style;
    }
    private function applyTheme() as Void {
        var light = cfg[Cfg.THEME] == 1;
        fg = light ? Graphics.COLOR_BLACK : Graphics.COLOR_WHITE;
        bg = light ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK;
    }

    private function history(kind, seconds, newestFirst) {
        // Safety net: the watch prepares the history in memory. With little room left (heavy setups,
        // inside a redraw) skip it this minute; the callers keep their previous values.
        if (System.getSystemStats().freeMemory < 2500) {
            return null;
        }
        var opts = {
            :period => new Time.Duration(seconds),
            :order => newestFirst ? SensorHistory.ORDER_NEWEST_FIRST : SensorHistory.ORDER_OLDEST_FIRST
        };
        if (kind == Cfg.CH_HR) {
            return SensorHistory.getHeartRateHistory(opts);
        }
        if (kind == Cfg.CH_STRESS) {
            return SensorHistory.getStressHistory(opts);
        }
        if (kind == Cfg.CH_BB) {
            return SensorHistory.getBodyBatteryHistory(opts);
        }
        if (kind == Cfg.CH_PRESSURE) {
            return SensorHistory.getPressureHistory(opts);
        }
        if (kind == Cfg.CH_ALTITUDE) {
            return SensorHistory.getElevationHistory(opts);
        }
        if (kind == Cfg.CH_TEMP) {
            return SensorHistory.getTemperatureHistory(opts);
        }
        if (kind == Cfg.CH_SPO2) {
            return SensorHistory.getOxygenSaturationHistory(opts);
        }
        return null;
    }

    private function validSample(kind, v) {
        if (kind == Cfg.CH_HR) {
            return v > 0 && v < 255;
        }
        if (kind == Cfg.CH_STRESS || kind == Cfg.CH_BB || kind == Cfg.CH_SPO2) {
            return v >= 0 && v <= 100;
        }
        if (kind == Cfg.CH_PRESSURE) {
            return v > 10000;   // Pa
        }
        return true;
    }

    // The latest valid sample of the last hour (enough for the watch's delayed history writing while asleep,
    // and half the memory of two hours), or null.

    // Outside redraws (onShow, wrist raise, back to sleep): the history reads for stress, Body Battery and the
    // watch temperature get the room the minute's redraw may lack (with heavy setups it skips them every
    // minute). A skipped or empty read keeps the last value.
    private function readOutside() as Void {
        var t = Time.now().value();
        if (pressShown || lineShows(47)) {
            readPressTrend(t);                           // the 3-hour trend, outside the redraw (Context: storm signs)
        }
        if (t - outRead >= 300 || t < outRead) {         // a wrist raise calls this twice (up and down): readings under
            outRead = t;                                 // 5 minutes old are kept, the sensors log them that slowly
            readSlow();
        }
    }

    // The history reads that can wait: stress, Body Battery, SpO2 and the watch temperature (each only changes
    // every few minutes). Outside redraws, or from refreshMinute at most every 15 minutes.
    private function readSlow() as Void {
        var v = newest(Cfg.CH_STRESS);
        stress = (v != null) ? v : stress;
        v = newest(Cfg.CH_BB);
        bodyBattery = (v != null) ? v : bodyBattery;
        var rim = cfg[Cfg.LAYOUT] == 1;
        if (rim && colWants(Cfg.CO_SPO2)) {
            v = newest(Cfg.CH_SPO2);
            spo2 = (v != null) ? v : spo2;
        } else {
            spo2 = null;
        }
        if (lineShows(27) || (rim && colWants(33))) {
            v = newest(Cfg.CH_TEMP);                     // (skipped or empty: the last value stays)
            watchTemp = (v != null) ? v : watchTemp;
        }
    }

    private function newest(kind) {
        var iter = history(kind, (kind == Cfg.CH_TEMP) ? 7200 : ((kind == Cfg.CH_STRESS || kind == Cfg.CH_BB) ? 1800 : 3600), true);
        if (iter == null) {
            return null;
        }
        var sample = iter.next();
        while (sample != null) {
            var d = sample.data;
            if (d != null) {
                var v = d.toFloat();
                if (validSample(kind, v)) {
                    return v;
                }
            }
            sample = iter.next();
        }
        return null;
    }

    private function readWeatherAndSun() as Void {
        // Garmin weather: read every minute. With Open-Meteo selected only until its first forecast arrives (a new
        // install waits minutes for it), and not when a fetch failed: then the circle shows why.
        if (cfg[Cfg.WX_SOURCE] == 1 && (wxTs != null || stored("wxErr") != null)) {
            return;
        }
        clearWeather();
        var cc = Weather.getCurrentConditions();
        if (cc != null) {
            wx[2] = cc.condition;
            wx[1] = cc.temperature;
            wx[12] = cc.highTemperature;
            wx[13] = cc.lowTemperature;
            wx[14] = cc.precipitationChance;
            wx[5] = cc.windSpeed;
            wx[6] = cc.windBearing;
            wx[3] = cc.relativeHumidity;
            wx[4] = cc.feelsLikeTemperature;
            if (cc.temperature != null) {
                wxNote = null;                           // something to show instead of NO DATA
            }
        }
    }

    // Position and sun times, worked out outside redraws (onShow, and onEnterSleep at most every 15 minutes; in
    // a redraw only after 6 hours without), with the face's own sun formula (within about 2 minutes of NOAA).
    private function updateSun() as Void {
        var now = Time.now();
        sunRead = now.value();
        // Each source is a large system object (position info, Garmin's current conditions, activity info): each is
        // dropped before the next is asked for, so at most one is held at a time (this can run inside a redraw).
        var loc = null;
        var o = Position.getInfo();                      // the watch's own fix, if under 2 hours old
        if (o != null && o.position != null && o.when != null && now.value() - o.when.value() < 7200
                && o.accuracy != Position.QUALITY_NOT_AVAILABLE) {
            loc = o.position;
        }
        o = null;
        if (loc == null) {
            o = Weather.getCurrentConditions();
            if (o != null) {
                loc = o.observationLocationPosition;     // where Garmin's weather comes from (may be a station)
            }
            o = null;
        }
        if (loc == null) {
            o = Activity.getActivityInfo();
            if (o != null) {
                loc = o.currentLocation;
            }
            o = null;
        }
        if (loc != null) {
            rememberLocation(loc.toDegrees());
        }
        var day = Gregorian.info(now, Time.FORMAT_SHORT);
        var n = dayOfYear(day.year, day.month, day.day);
        var tz = System.getClockTime().timeZoneOffset / 3600.0;
        if (locLat != null && locLon != null) {
            var r = sunEvent(n, locLat, locLon, tz, true, 90.833);
            var f = sunEvent(n, locLat, locLon, tz, false, 90.833);
            if (r != null && f != null) {
                polar = 0;
                sunriseMin = r;
                sunsetMin = f;
                sunriseText = clockText(r / 60, r % 60);
                sunsetText = clockText(f / 60, f % 60);
            } else {
                // no sunrise or sunset today: polar day if the sun is above the horizon at noon, else polar night
                var dec = 23.44 * Math.sin(2 * Math.PI * (284 + n) / 365.0);
                polar = (90.0 - (locLat - dec).abs() > 0) ? 1 : -1;
                sunriseMin = -1;
                sunsetMin = -1;
                sunriseText = "--:--";
                sunsetText = "--:--";
            }
        }
        updateFaith(n, tz, now, day);
    }

    // ------------------------------------------------------------ prayer times (beta)
    // One tradition is chosen (setting FAITH); its day becomes one list of times (pray) and one date text (faithDate),
    // shown by line 3, big text and the circle. What each tradition needs is data, not code: tools/faith_data.json
    // lists its events, and is loaded only here, for a moment, so a tradition costs the running face nothing.

    // Works out the day: with the sun times (updateSun), at midnight, at sunset and after a settings change.
    private function updateFaith(n, tz, now, day) as Void {
        var f = cfg[Cfg.FAITH];
        faithKey = -1;
        if (f > 0 && System.getSystemStats().freeMemory < 1800) {
            return;                                      // no room for the tables now: keep the times, try next minute
        }
        faithKey = f;
        pray = null;
        faithDate = null;
        if (f == 0) {
            return;
        }
        var dn = dayNumber(day.year, day.month, day.day);
        var month = -1;
        if (f >= 5) {                                    // the Jewish date (5) changes at sunset
            month = religiousDate((f == 5 && sunsetMin >= 0 && day.hour * 60 + day.min >= sunsetMin) ? dn + 1 : dn, (f == 5) ? 1 : 0);
        }
        // One text of 4-digit numbers (value + 2000; faithNum): a JSON table took 3 times the memory while it was read.
        // Layout (tools/make_project.py): per option its first and last event, Fajr and Isha angle; the Rahu slot per
        // weekday; the events; the Orthodox periods.
        var e = WatchUi.loadResource(Rez.Strings.FE) as Lang.String;
        if (f == 2 || f == 3) {
            faithDate = isFast(dn, day, now, f == 3, e) ? "FAST DAY" : "NO FAST";
            return;
        }
        if (sunriseMin < 0 && f != 1) {
            return;                                      // no sunrise or sunset today, or no position yet
        }
        var p = [];
        var last = faithNum(e, f * 16 + 4);
        for (var i = faithNum(e, f * 16); i < last; i += 21) {   // an event: name, kind, a, b, when
            var w = faithNum(e, i + 17);                 // 1..7 that weekday only, 20 Ramadan only, negative: except then
            if (w != 0 && ((w.abs() == 20) ? month == 8 : day.day_of_week == w.abs()) != (w > 0)) {
                continue;
            }
            var a = faithNum(e, i + 9);
            var v = faithNum(e, i + 13);
            var k = e.substring(i + 8, i + 9).toNumber();
            if (a < 0 && k < 3) {
                a = faithNum(e, f * 16 + 4 - 4 * a);     // the method's Fajr (-1) or Isha (-2) angle
            }
            if (k == 1 || k == 2) {
                v = twilight(n, tz, a, k == 1);
            } else if (k == 4) {
                v = sunEvent(n, locLat, locLon, tz, false, (f > 12) ? -2 : -1);
            } else if (k != 0) {                         // a 48ths of the daylight after sunrise, and b minutes
                if (k == 5) {
                    a += 6 * e.substring(day.day_of_week + 255, day.day_of_week + 256).toNumber();
                }
                v += sunriseMin + (sunsetMin - sunriseMin) * a / 48;
            }
            if (v != null) {
                p.add(v);
                p.add(cut(e, i));
            }
        }
        pray = p;
    }

    // The number at place i of a prayer table, and the name there (up to its comma).
    private function faithNum(e, i) {
        return e.substring(i, i + 4).toNumber() - 2000;
    }
    private function cut(e, i) {
        e = e.substring(i, i + 11);
        return e.substring(0, e.find(","));
    }

    // When the sun is a tenths of a degree below the horizon, before sunrise or after sunset. Where it never gets that
    // low (summer in the north) or only near midnight: the angle's share of the night (angle / 60), the usual rule.
    private function twilight(n, tz, a, rising) {
        var b = rising ? sunriseMin : sunsetMin;
        var most = (1440 - sunsetMin + sunriseMin) * a / 600;
        var t = sunEvent(n, locLat, locLon, tz, rising, 90 + a / 10.0);
        var d = (t == null) ? most : (rising ? b - t : t - b);
        if (d < 0) {
            d += 1440;                                   // after midnight
        }
        if (d > most) {
            d = most;
        }
        return rising ? ((b > d) ? b - d : 0) : b + d;
    }

    // Sets faithDate from the month lengths of the Umm al-Qura (which 0) or Jewish (1) calendar; returns the month (0..).
    private function religiousDate(dn, which) {
        // 26 month names of 11 characters, then the lengths: a hex digit per 4 months, 46 for the Umm al-Qura
        var c = WatchUi.loadResource(Rez.Strings.FD) as Lang.String;
        var d = dn - ((which == 0) ? 20620 : 20708);     // the first day of each list
        var o = 286 + which * 46;
        var end = (which == 0) ? 180 : 186;
        var y = 5787;
        var m = 0;
        for (var i = 0; d >= 0 && i < end; i += 1) {
            var len = 29 + ((c.substring(o + i / 4, o + i / 4 + 1).toNumberWithBase(16) >> (i % 4)) & 1);
            var leap = which == 1 && (7 * y + 1) % 19 < 7;
            if (d < len) {
                // the Jewish list has ADAR 1 and ADAR 2 at 5 and 6, and the plain ADAR of ordinary years last
                faithDate = (d + 1).format("%d") + " " + cut(c, 11 * (which * 12 + ((which == 0 || leap || m < 5) ? m : ((m == 5) ? 13 : m + 1))));
                return m;
            }
            d -= len;
            m += 1;
            if (m == (leap ? 13 : 12)) {
                m = 0;
                y += 1;
            }
        }
        return -1;                                       // before 2026 or after 2041
    }

    // Orthodox fast days (Romanian and Greek practice; the old calendar's fixed dates come 13 days later).
    private function isFast(dn, day, now, old, r) {
        var g = Gregorian.info(new Time.Moment(now.value() - (old ? 1123200 : 0)), Time.FORMAT_SHORT);
        var y = day.year;                                // days since Orthodox Easter (Meeus, Julian calendar + 13 days)
        var k = (19 * (y % 19) + 15) % 30;
        k = k + (2 * (y % 4) + 4 * (y % 7) - k + 34) % 7 + 114;
        // [ days since Easter, month * 100 + day ]; the Apostles' fast has one end in each: from Easter + 57 to 28 June
        var x = [ dn - dayNumber(y, k / 31, k % 31 + 14), g.month * 100 + g.day ];
        if (x[0] >= 57 && x[1] <= 628) {
            return true;
        }
        for (var i = 893; i < r.length(); i += 10) {     // periods: fast (1) or free (0), which of the two, from, to
            g = x[r.substring(i + 1, i + 2).toNumber()];
            if (g >= faithNum(r, i + 2) && g <= faithNum(r, i + 6)) {
                return r.substring(i, i + 1).equals("1");
            }
        }
        return day.day_of_week == 4 || day.day_of_week == 6;   // otherwise Wednesdays and Fridays
    }

    // The next time: [ name, clock time, "-26M" left or "+5M" since it began, minutes left ]. After the day's last time: tomorrow's
    // first. A time stays "next" for 15
    // minutes after it begins, except the Jewish ones, which are mostly deadlines (Shema, candles): those go at
    // once. Without times: the Orthodox fast or the date, or why (PRAYER SET UP: no tradition chosen; PRAYER NO GPS).
    private function nextPrayer() {
        if (pray == null) {
            return (faithDate == null) ? [ (cfg[Cfg.FAITH] == 0) ? "SET UP" : "NO GPS", "PRAYER", "", 0 ]
                : [ faithDate, "TODAY", "", 0 ];
        }
        var t = System.getClockTime();
        var m = t.hour * 60 + t.min;
        var i = 0;
        var stay = (cfg[Cfg.FAITH] == 5) ? 0 : 15;
        while (i < pray.size() && m >= pray[i] + stay) {
            i += 2;
        }
        if (i == pray.size()) {
            i = 0;                                       // tomorrow's first
            m -= 1440;
        }
        m = pray[i] - m;
        return [ pray[i + 1], clockText(pray[i] / 60 % 24, pray[i] % 60), ((m > 0) ? "-" : "+") + hm(m.abs()), m ];
    }

    // Pressure now, its 3-hour change and trend. The whole 3 hours (for the change, trend and storm alert)
    // are read every 15 minutes; in between only the last 10 minutes, for the current value.
    // Pressure shown: the live sea-level pressure (station pressure if the watch has no sea-level value, then
    // the last history value), read each minute without a history read. The 3-hour change, trend and storm
    // alert compare history values only (station pressure, like with like), read every 15 minutes.
    // The 3-hour pressure trend: a long history read, so outside the redraw (readOutside: wrist raise, sleep, show),
    // at most every 15 minutes.
    private function readPressTrend(nowSec) as Void {
        if (nowSec - pressRead >= 900) {
            var iter = history(Cfg.CH_PRESSURE, 10800, false);
            if (iter != null) {                          // skipped for memory: keep the previous values
                pressRead = nowSec;
                var first = null;
                var last = null;
                var sample = iter.next();
                while (sample != null) {
                    var d = sample.data;
                    if (d != null) {
                        var v = d.toFloat();
                        if (validSample(Cfg.CH_PRESSURE, v)) {
                            if (first == null) {
                                first = v;
                            }
                            last = v;
                        }
                    }
                    sample = iter.next();
                }
                iter = null;
                pressLast = last;
                pressureDrop = (first != null && last != null) ? first - last : 0.0;
                pressureTrend = (pressureDrop < -100.0) ? 1 : ((pressureDrop > 100.0) ? -1 : 0);
            }
        }
    }

    private function readPressure(nowSec) as Void {
        if (pressRead >= 0 && nowSec - pressRead > 3600) {
            readPressTrend(nowSec);                      // safety net: no quiet moment for an hour
        }
        var ai = Activity.getActivityInfo();
        var live = null;
        if (ai != null) {
            if (ai.meanSeaLevelPressure != null) {
                live = ai.meanSeaLevelPressure;
            } else if (ai.ambientPressure != null) {
                live = ai.ambientPressure;
            }
        }
        if (live != null && validSample(Cfg.CH_PRESSURE, live.toFloat())) {
            pressure = live.toFloat();
        } else if (pressLast != null) {
            pressure = pressLast;
        }
    }

    // Weather (Open-Meteo) values. The saved data is never read during a redraw (it is the largest single
    // read): it is applied when a fetch arrives (weatherArrived, with the data already in memory) and when the
    // face is shown (onShow). Each minute only its age is checked.
    private function checkWeatherAge(nowSec) as Void {
        if (cfg[Cfg.WX_SOURCE] != 1) {
            wxNote = null;
            return;
        }
        if (wxTs == null) {
            return;
        }
        var age = nowSec - wxTs;
        if (age > 43200) {
            wxTs = null;                                // forecasts too old: clear all
            clearWeather();
            wxNote = errNote(stored("wxErr"));
            return;
        }
        if (wx[22] != null && dayOf(wxTs) != dayOf(nowSec)) {
            // past midnight before the next fetch: yesterday's "tomorrow" is today. The hourly values stay valid.
            wx[12] = wx[18];
            wx[13] = wx[19];
            wx[24] = null;
            wx[25] = null;
            wx[18] = null;
            wx[19] = null;
            wx[20] = null;
            wx[21] = null;
            wx[22] = null;                               // (done once: the next minutes skip this)
        }
        if (!wxStale && age > Cfg.WX_MINUTES[cfg[Cfg.WX_INTERVAL]] * 120 + 600) {   // 2 intervals + 10 min
            wxStale = true;                             // only the "now" values: forecasts stay, off-grid too
            var k = [ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 14, 15, 16, 17, 23, 26, 29, 32, 33, 34, 35, 36, 37 ]b;
            for (var i = 0; i < k.size(); i += 1) {
                wx[k[i]] = null;
            }
            wxNote = errNote(stored("wxErr"));
        }
    }


    private function errNote(err) {
        return (err instanceof Lang.Number) ? ((err == -1) ? "NO GPS" : "ERR" + err) : "NO DATA";
    }

    // Applies a weather summary (from a fetch or from storage), or shows why there is none.
    private function loadWeather(o, nowSec) as Void {
        if (cfg == null || cfg[Cfg.WX_SOURCE] != 1) {
            return;
        }
        var ts = (o instanceof Lang.Array && o.size() >= 40) ? o[0] : null;   // a summary (40 values), or an error number
        if (ts == null || nowSec - ts > 43200) {        // forecasts: up to 12 h (past midnight: checkWeatherAge)
            if (wxTs == null) {                         // keep fresh values when only an error arrived
                clearWeather();
                wxNote = errNote((o instanceof Lang.Number) ? o : stored("wxErr"));
            }
            return;
        }
        if (!(o instanceof Lang.Array)) {                // tells the compiler: from here on, o is an array
            return;
        }
        wxNote = null;
        wxStale = false;
        wxTs = ts;
        wx = o;                                          // read in place: wx[i] is the summary's value i
        checkWeatherAge(nowSec);                         // older than the "now" limit: keep only the forecasts
    }

    // Called by the app when a background fetch (or its error) arrived, outside a redraw.
    function weatherArrived(data) as Void {
        // a server error (5xx): fetch again in 5 minutes, until a success; without phone (-104) or position (-1)
        // stay at the normal interval, so a phone left behind does not wake the watch every 5 minutes
        wxRetry = (data instanceof Lang.Number) && data >= 500;
        loadWeather(data, Time.now().value());
        lastMinute = -1;
    }

    // Day of the month of a time in seconds (forecasts are only kept on the day they were fetched).
    private function dayOf(sec) {
        return Gregorian.info(new Time.Moment(sec), Time.FORMAT_SHORT).day;
    }

    // All weather values.
    // The weather summary (WeatherService's 40 values) is kept as is, in wx, and read in place.
    private function clearWeather() as Void {
        for (var i = 0; i < 40; i += 1) {
            wx[i] = null;
        }
        wx[31] = 0;                                      // pollen type: none
    }

    private function rememberLocation(deg) as Void {
        if (deg == null || deg.size() < 2) {
            return;
        }
        var la = deg[0].toFloat();
        var lo = deg[1].toFloat();
        if (la < -90.0 || la > 90.0 || lo < -180.0 || lo > 180.0 || (la == 0.0 && lo == 0.0)) {
            return;
        }
        var moved = locLat == null || locLon == null || (la - locLat).abs() > 0.05 || (lo - locLon).abs() > 0.05;
        locLat = la;
        locLon = lo;
        if (moved) {
            Application.Storage.setValue("loc", [ la, lo ]);
        }
    }

    // ------------------------------------------------------------ values

    private function num(v) {
        if (v == null) {
            return "--";
        }
        var f = v.toFloat();
        return (f + (f < 0 ? -0.5 : 0.5)).toNumber().format("%d");
    }

    private function drawWeather(dc as Dc) as Void {
        var night = polar < 0;                           // polar night: the night icons all day
        if (sunriseMin >= 0 && sunsetMin >= 0) {
            var t = System.getClockTime();
            var nowMin = t.hour * 60 + t.min;
            night = (nowMin < sunriseMin) || (nowMin >= sunsetMin);
        }
        var icon = weatherIcon(wx[2], night);
        drawIcon(dc, icon, subCx - Ic.W[icon] / 2, subCy - 25 + (23 - Ic.H[icon]) / 2);

        if (wxNote != null) {                           // Open-Meteo selected but no data: say why
            dc.drawText(subCx, subCy + 6, fSmall, wxNote, Graphics.TEXT_JUSTIFY_CENTER);   // centred in the temperature's place
            return;
        }
        drawTemp(dc, wx[1], subCy + 2);           // centred on its digits; the degree sign hangs to the right
    }

    // ISO week: the week belongs to the year its Thursday falls in.
    private function isoWeek(year, month, day, dow) {
        var th = dayNumber(year, month, day) + 3 - (dow + 5) % 7;    // (dow: 1 Sunday .. 7 Saturday)
        if (th >= dayNumber(year + 1, 1, 1)) {
            year += 1;
        } else if (th < dayNumber(year, 1, 1)) {
            year -= 1;
        }
        return (th - dayNumber(year, 1, 1)) / 7 + 1;
    }

    private function moonAge(nowSec) {
        var age = (nowSec - NEW_MOON) / 86400.0;
        return age - (age / SYNODIC).toNumber() * SYNODIC;
    }

    // Time anchored on the colon at x 88: hours end and minutes start 3 px from the colon,
    // measured on the digits' ink (TimeInk), so both gaps are equal. Without a colon the
    // digits get 2 px extra spacing and the gap between hours and minutes is centred.
    // Hours end 4 px left of the colon's edge and minutes start 4 px right of it, by the digits' ink. Positions
    // come from the font's own metrics (TimeInk: ink offset X, ink width W, advance A per digit, generated with
    // the fonts), so the clock is drawn without temporary texts or measurements (idea from the ChatGPT review).
    private function drawTime(dc as Dc, clock) as Void {
        var h = clock.hour;
        var two = h24;                       // 24 h: always two hour digits
        if (!two) {
            h = h % 12;
            if (h == 0) {
                h = 12;
            }
            two = h >= 10 || cfg[Cfg.TIMEFMT] == 3;    // "12 hours, 09:05": always two hour digits
        }
        var m = clock.min;
        var style = cfg[Cfg.COLON];
        var extra = (style == 0) ? 2 : 0;                // no colon: 2 px more between digits
        var half = (style == 0) ? 0 : 2;                 // circles and squares: 5 px wide
        var hu = h % 10;
        var mt = m / 10;
        var mu = m % 10;
        // The colon sits at the centre. With one hour digit (12 hours, 1:38, 8:12) the whole time is centred on its
        // ink instead, so it can shift a few px from one minute to the next (narrow digits such as 1).
        var c = CX;
        var hx = c - half - 4 - ((two ? TimeInk.A[h / 10] + extra : 0) + TimeInk.X[hu] + TimeInk.W[hu] - 1);
        var mx = c + half + 4 - TimeInk.X[mt];
        if (!two) {
            c = CX - (hx + TimeInk.X[hu] + mx + TimeInk.A[mt] + extra + TimeInk.X[mu] + TimeInk.W[mu] - 1) / 2 + CX;
            hx += c - CX;
            mx += c - CX;
        }
        if (extra == 0) {
            dc.drawText(hx, 74, fSmall, glyphs(4, h.format(two ? "%02d" : "%d")), Graphics.TEXT_JUSTIFY_LEFT);
            drawIcon(dc, (style == 1) ? Ic.K_DOT : Ic.K_SQ, c - 2, 86);   // colon: circles or squares
            dc.drawText(mx, 74, fMinutes, glyphs(4, m.format("%02d")), Graphics.TEXT_JUSTIFY_LEFT);
        } else {
            if (two) {
                dc.drawText(hx, 74, fSmall, glyphs(4, (h / 10).format("%d")), Graphics.TEXT_JUSTIFY_LEFT);
                hx += TimeInk.A[h / 10] + extra;
            }
            dc.drawText(hx, 74, fSmall, glyphs(4, hu.format("%d")), Graphics.TEXT_JUSTIFY_LEFT);
            dc.drawText(mx, 74, fMinutes, glyphs(4, mt.format("%d")), Graphics.TEXT_JUSTIFY_LEFT);
            dc.drawText(mx + TimeInk.A[mt] + extra, 74, fMinutes, glyphs(4, mu.format("%d")), Graphics.TEXT_JUSTIFY_LEFT);
        }
        if (ditherMinutes) {
            // Knock out every other pixel of the solid minutes in the background colour.
            // Clipped to the minutes, so nothing else is touched; even x keeps the pattern aligned.
            var x0 = mx + TimeInk.X[mt];
            var x1 = mx + TimeInk.A[mt] + extra + TimeInk.X[mu] + TimeInk.W[mu] - 1;
            dc.setClip(x0, 74, x1 - x0 + 1, 42);         // rows 74..115: the device draws the digits 1 px lower
            dc.setColor(bg, Graphics.COLOR_TRANSPARENT);
            for (var tx = x0 - (x0 % 2); tx <= x1; tx += 16) {
                drawIcon(dc, Ic.M_CHK, tx, 74);
            }
            dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
            dc.clearClip();
        }
    }

    // Heart rate now: read once per redraw (readHrNow), then reused. Each Activity.getActivityInfo() call
    // builds a full activity record, and the face needs the heart rate in up to eight places.


    // ------------------------------------------------------------ circle (subscreen)

    private function drawCircle(dc as Dc, now, clock) as Void {
        var mode = cfg[Cfg.CIRCLE];
        if (mode == Cfg.CM_OFF) {
            return;
        }
        if (mode == Cfg.CM_SEC) {
            // Seconds only after a wrist raise (the face redraws every second then); at rest the circle stays
            // empty, so there is no redraw every second while the watch rests. The dotted arc fills over the minute.
            if (awake) {
                drawCentered(dc, glyphs(1, clock.sec.format("%02d")), subCy - 10);
            }
            return;
        }
        var cx = subCx;
        var cy = subCy;
        if (mode == Cfg.CM_HILO) {
            drawTri(dc, cx - 13, 11, true);
            dc.drawText(cx - 2, 8, fSmall, num(userTemp(wx[12])), Graphics.TEXT_JUSTIFY_LEFT);
            drawTemp(dc, wx[1], cy - 9);
            drawTri(dc, cx - 13, 47, false);
            dc.drawText(cx - 2, 44, fSmall, num(userTemp(wx[13])), Graphics.TEXT_JUSTIFY_LEFT);
        } else if ((mode == Cfg.CM_NEXT3H || (mode == Cfg.CM_TOMORROW && wx[18] == null))
                   && (wxNote != null || wxTs == null)) {
            // no forecast: the title, then why (NO DATA, NO GPS or the error number); with Garmin weather, the
            // source these two need (they come only from Open-Meteo)
            drawCentered(dc, (mode == Cfg.CM_NEXT3H) ? "+3H" : "TMRW", 6);
            if (wxNote != null || cfg[Cfg.WX_SOURCE] == 1) {
                drawCentered(dc, (wxNote != null) ? wxNote : "NO DATA", cy + 6);
            } else {
                drawCentered(dc, "OPEN", cy - 9);
                drawCentered(dc, "METEO", cy + 3);
            }
        } else if (mode == Cfg.CM_NEXT3H) {
            drawCentered(dc, "+3H", 6);
            drawIconBox(dc, weatherIcon(wx[16], false), cx - 27, cy - 13, 28, 23);
            var t3 = tempNum(wx[15]) + "°";
            t3 = glyphs(0, t3);
            var w3 = dc.getTextWidthInPixels(t3, fSmall);
            var x3 = cx + 3;
            if (x3 + w3 > cx + 29) {
                x3 = cx + 29 - w3;
            }
            dc.drawText(x3, cy - 7, fSmall, t3, Graphics.TEXT_JUSTIFY_LEFT);
            drawIcon(dc, Ic.C_DROPS, cx - 19, 44);
            dc.drawText(cx - 6, 45, fSmall, pctText(wx[17]), Graphics.TEXT_JUSTIFY_LEFT);
        } else if (mode == Cfg.CM_TOMORROW) {
            drawCentered(dc, (wx[22] == null) ? "TMRW" : DAYS.substring(3 * (wx[22]), 3 * (wx[22]) + 3), 6);
            drawIconBox(dc, weatherIcon(wx[20], false), cx - 27, cy - 13, 27, 23);
            drawHiLoLine(dc, num(userTemp(wx[18])), cy - 12, true);
            drawHiLoLine(dc, num(userTemp(wx[19])), cy + 2, false);
            drawIcon(dc, Ic.C_DROPS, cx - 19, 44);
            dc.drawText(cx - 6, 45, fSmall, pctText(wx[21]), Graphics.TEXT_JUSTIFY_LEFT);
        } else if (mode == Cfg.CM_RAIN) {
            drawIcon(dc, Ic.C_DROP, cx - 5, 5);
            bigValue(dc, pctText(wx[14]), 21, "RAIN", 45);
        } else if (mode == Cfg.CM_WIND) {
            if (wx[6] != null) {
                // where the wind comes from, as compass letters: cut from one text, start i + i / 2, length 1 or 2
                var i = (((wx[6].toFloat() + 382.5) / 45.0).toNumber()) % 8;
                dc.drawText(cx, 6, fSmall, "NNEESESSWWNW".substring(i + i / 2, i + i / 2 + 1 + i % 2), Graphics.TEXT_JUSTIFY_CENTER);
            }
            bigValue(dc, speedNum(wx[5]), 22, distMi ? "MPH" : "KMH", 45);
        } else if (mode == Cfg.CM_HR) {
            drawIcon(dc, Ic.I_HEART, cx - 5, 8);
            bigValue(dc, num(hrNow), 21, "BPM", 45);
        } else if (mode == Cfg.CM_BB) {
            drawIcon(dc, Ic.I_BOLT, cx - 5, 9);
            bigValue(dc, num(bodyBattery), 18, "BB", 40);
        } else if (mode == Cfg.CM_DUAL) {                  // thunderstorm forecast (replaced the 2nd time zone)
            drawIcon(dc, Ic.S_STORM, cx - 5, 9);
            if (wx[26] != null && wx[26] > now.value() + 900) {
                drawCentered(dc, glyphs(0, clockAt(wx[26])), cy - 6);           // its start, in the big digits
            } else {
                drawCentered(dc, (wx[36] == null) ? "--" : ((wx[26] == null) ? "NONE 6H" : "NOW"), cy - 2);
            }
            drawCentered(dc, "TSTORM", 44);
        } else if (mode == Cfg.CM_SUN) {
            var ns = nextSun(clock.hour * 60 + clock.min);
            drawIcon(dc, Ic.I_SUNHZ, cx - 6, 10);
            if (polar != 0) {                            // the sun neither rises nor sets today
                drawCentered(dc, "POLAR", cy - 7);
                drawCentered(dc, (polar > 0) ? "DAY" : "NIGHT", 44);
            } else {
                drawCentered(dc, glyphs(0, (ns == null) ? "--:--" : ns[0]), cy - 7);
                drawCentered(dc, (ns == null) ? "--" : hm(ns[1]), 44);
            }
        } else if (mode == Cfg.CM_MOON) {
            var nowS = now.value();
            drawIcon(dc, Ic.MB0 + moonGlyph(nowS, 16), cx - 12, cy - 17);
            var lText = num(moonLit(nowS));
            dc.drawText(cx - dc.getTextWidthInPixels(lText, fSmall) / 2, 45, fSmall, lText + "%", Graphics.TEXT_JUSTIFY_LEFT);
        } else if (mode == Cfg.CM_ALTITUDE) {
            drawIcon(dc, Ic.C_MOUNT, cx - 8, 8);
            bigValue(dc, num(altitude), 21, elevFt ? "FT" : "M", 45);
        } else if (mode == Cfg.CM_PRESSURE) {
            if (pressureTrend > 0) {
                drawTri(dc, cx - 4, 10, true);
            } else if (pressureTrend < 0) {
                drawTri(dc, cx - 4, 10, false);
            } else {
                dc.fillRectangle(cx - 4, 11, 9, 2);
            }
            drawCentered(dc, glyphs(0, (pressure == null) ? "--" : num(pressure / 100.0)), 23);
            drawCentered(dc, "HPA", 44);
        } else if (mode == Cfg.CM_PRAY) {
            var p = nextPrayer();                        // its time, its name, the time left (or since it began)
            drawCentered(dc, p[1], 9);
            drawCentered(dc, p[0], cy - 6);
            drawCentered(dc, p[2], 42);
        } else if (mode == Cfg.CM_NOTIF) {
            drawIcon(dc, Ic.C_MAIL, cx - 8, 7);
            bigValue(dc, num(notifs), 21, "NEW", 45);
        } else if (mode == Cfg.CM_BATTERY) {
            dc.drawRectangle(cx - 8, 9, 14, 8);
            dc.fillRectangle(cx + 6, 11, 2, 4);
            var bf = (battery * 10.0 / 100.0 + 0.5).toNumber();
            if (bf > 10) {
                bf = 10;
            }
            if (bf > 0) {
                dc.fillRectangle(cx - 6, 11, bf, 4);
            }
            bigValue(dc, num(battDays), 18, "DAYS", 40);
        } else {
            drawWeather(dc);
        }
    }

    // Dotted progress arc inside the circle: only the filled dots, clockwise from the top.
    private function drawArc(dc as Dc, pct) as Void {
        if (pct == null || arcX == null) {
            return;
        }
        var lit = (pct * 30 / 100.0 + 0.5).toNumber();
        if (lit > 30) {
            lit = 30;
        }
        for (var i = 0; i < lit; i += 1) {
            dc.fillRectangle(arcX[i], arcY[i], 2, 2);
        }
    }

    // What the arc shows in each circle mode (null: no arc).
    private function arcValue(mode, now, clock) {
        if (mode == Cfg.CM_SEC) {
            return awake ? clock.sec * 100 / 59 : null;  // the arc fills over the minute
        }
        if (mode == Cfg.CM_BB) {
            return bodyBattery;                          // the dotted arc shows the level (no ring)
        }
        if (mode == Cfg.CM_BATTERY) {
            return battery;
        }
        if (mode == Cfg.CM_WEATHER) {
            return wx[14];
        }
        if (mode == Cfg.CM_HILO) {
            if (wx[1] != null && wx[13] != null && wx[12] != null && wx[12] > wx[13]) {
                return (wx[1] - wx[13]) * 100.0 / (wx[12] - wx[13]);
            }
            return null;
        }
        if (mode == Cfg.CM_WIND) {
            return (wx[5] == null) ? null : wx[5] * 3.6 * 2.0;          // 0-50 km/h
        }
        if (mode == Cfg.CM_HR) {
            var hr = hrNow;
            if (hr != null && restHr != null && hrZones != null && hrZones.size() >= 6 && hrZones[5] > restHr) {
                return (hr - restHr) * 100.0 / (hrZones[5] - restHr);
            }
            return null;
        }
        if (mode == Cfg.CM_DUAL) {                          // the ring fills as the storm nears (6 h)
            if (wx[26] == null) {
                return null;
            }
            var v = 100.0 - (wx[26] - now.value()) / 216.0;
            return (v > 100) ? 100 : ((v < 0) ? 0 : v);
        }
        if (mode == Cfg.CM_SUN) {
            return daylightLeft();
        }
        if (mode == Cfg.CM_MOON) {
            return moonAge(now.value()) * 100.0 / SYNODIC;
        }
        if (mode == Cfg.CM_PRESSURE) {
            return (pressure == null) ? null : (pressure / 100.0 - 950.0);  // 950-1050 hPa
        }
        return null;
    }

    // Circle views: a big value and a small label under it, both centred.
    private function bigValue(dc as Dc, value, vy, label, ly) as Void {
        drawCentered(dc, glyphs(1, value), vy);
        drawCentered(dc, label, ly);
    }

    // Text in another size: the same characters, moved to that size's page of the font (see fSmall).
    private function glyphs(page, text) {
        var c = text.toCharArray();
        page = 20480 + page * 256;
        text = "";
        for (var i = 0; i < c.size(); i += 1) {
            text += (c[i].toNumber() + page).toChar();
        }
        return text;
    }

    private function drawCentered(dc as Dc, text, y) as Void {
        dc.drawText(subCx, y, fSmall, text, Graphics.TEXT_JUSTIFY_CENTER);
    }

    // Celsius from the weather sources -> the watch's temperature unit.
    private function userTemp(v) {
        if (v == null || !tempF) {
            return v;
        }
        return v * 9.0 / 5.0 + 32.0;
    }

    private function tempNum(v) {
        return num(userTemp(v));
    }

    private function drawTemp(dc as Dc, v, y) as Void {
        var t = tempNum(v);
        dc.drawText(subCx - dc.getTextWidthInPixels(glyphs(1, t), fSmall) / 2, y, fSmall, glyphs(1, t + "°"), Graphics.TEXT_JUSTIFY_LEFT);
    }

    private function drawHiLoLine(dc as Dc, text, y, up) as Void {
        var w = dc.getTextWidthInPixels(text, fSmall);
        var tx = subCx + 11;
        if (tx + w > subCx + 29) {
            tx = subCx + 29 - w;
        }
        drawTri(dc, tx - 10, y + 3, up);
        dc.drawText(tx, y, fSmall, text, Graphics.TEXT_JUSTIFY_LEFT);
    }

    private function drawTri(dc as Dc, x, y, up) as Void {
        drawIcon(dc, up ? Ic.T_UP : Ic.T_DN, x, y);      // 9 x 5 glyphs
    }

    private function weatherIcon(cond, night) {
        var group = 2;
        if (cond != null && cond >= 0 && cond < 54) {
            group = WX_MAP[cond];
        }
        if (group == 0) {
            return night ? Ic.W_MOON : Ic.W_SUN;
        }
        if (group == 1) {
            return night ? Ic.W_CLOUD : Ic.W_PARTLY;
        }
        return group + 1;                                // 2..7: W_CLOUD, W_RAIN, W_SNOW, W_STORM, W_FOG, W_WIND
    }

    // The face's Time format setting (watch setting / 24 h / 12 h / 12 h with a leading zero).
    private function clockText(hour, minute) {
        var h = hour;
        if (!h24) {
            h = h % 12;
            if (h == 0) {
                h = 12;
            }
        }
        return h.format("%d") + ":" + minute.format("%02d");
    }

    private function dayOfYear(year, month, day) {
        return dayNumber(year, month, day) - dayNumber(year, 1, 1) + 1;
    }

    // zen: 90.833 sunrise/sunset, 84 golden hour, 96 civil (first/last light), 102 nautical (BMNT/EENT)
    private function sunEvent(n, lat, lon, tz, rising, zen) {
        var d2r = Math.PI / 180.0;
        var lngHour = lon / 15.0;
        var t = n + ((rising ? 6.0 : 18.0) - lngHour) / 24.0;
        var m = 0.9856 * t - 3.289;
        var l = wrap(m + 1.916 * Math.sin(m * d2r) + 0.020 * Math.sin(2.0 * m * d2r) + 282.634, 360.0);
        var ra = wrap(Math.atan2(0.91764 * Math.sin(l * d2r), Math.cos(l * d2r)) / d2r, 360.0) / 15.0;
        var sinDec = 0.39782 * Math.sin(l * d2r);
        var dec = Math.asin(sinDec);
        var cosDec = Math.cos(dec);
        if (zen < 0) {                                   // Asr: a shadow of -zen (1 or 2) object lengths more than at noon
            zen = 90 - Math.atan(1.0 / (Math.tan((lat * d2r - dec).abs()) - zen)) / d2r;
        }
        var cosH = (Math.cos(zen * d2r) - sinDec * Math.sin(lat * d2r)) / (cosDec * Math.cos(lat * d2r));
        if (cosH > 1.0 || cosH < -1.0) {
            return null;
        }
        var h = Math.acos(cosH) / d2r;
        if (rising) {
            h = 360.0 - h;
        }
        var local = wrap(h / 15.0 + ra - 0.06571 * t - 6.622 - lngHour + tz, 24.0);
        return (local * 60.0 + 0.5).toNumber() % 1440;
    }

    private function wrap(v, range) {
        while (v < 0) {
            v += range;
        }
        while (v >= range) {
            v -= range;
        }
        return v;
    }

    // ------------------------------------------------------------ pixel helpers

    private function drawIcon(dc as Dc, idx, x, y) as Void {
        dc.drawText(x, y, fSmall, (192 + idx).toChar().toString(), Graphics.TEXT_JUSTIFY_LEFT);   // from 192: no control codes
    }

    private function drawIconBox(dc as Dc, idx, x, y, bw, bh) as Void {
        drawIcon(dc, idx, x + (bw - Ic.W[idx]) / 2, y + (bh - Ic.H[idx]) / 2);
    }
}
