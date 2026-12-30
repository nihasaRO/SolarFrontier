import Toybox.Application;
import Toybox.Background;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.PersistedContent;
import Toybox.System;
import Toybox.Time;

// Background process: fetches the weather from Open-Meteo (free, no key; data CC BY 4.0, open-meteo.com)
// for the remembered location and hands a small summary to the face. Air quality and pollen come from
// Open-Meteo's air-quality service (CAMS data), only while a slot shows them.
// The summary is an array of 58 values at fixed positions (an error is sent as its number alone):
// (the face reads it in place as wx[i], so these positions are its variable names: keep them in step)
//  0 ts  1 t  2 c  3 h  4 fl  5 ws  6 wb  7 g  8 cl  9 vis  10 r  11 uv  12 hi  13 lo  14 pc
//  15 n3t  16 n3c  17 n3p  18 tmh  19 tml  20 tmc  21 tmp  22 tmd  23 rs  24 uvx  25 rt  26 cp  27 fz  28 sn
//  29 aq  30 pl  31 pt  32 aqe (air quality error)  33 wet now (1/0); 34 snow (1/0); 35 amount next 12 h (cm snow / mm rain); 23 = time of the next dry/wet change
//  40 / 41 feels-like high / low today  42 strongest gust today
//  43 / 44 yesterday's high / low  45 today's condition  46 snow today  47 sunshine today (s)  48 worst air today (1..6)
//  49 rain, 50 strongest gust, 51 UV max, 52 sunshine, 53 snow, 54 worst air: the same for tomorrow
//  55 / 56 / 57 when today's strongest gust, highest UV and high are due (null once they are over)
//  36 flags  37 gust next hour  38 the coldest of the next 3 hours (C)  39 its time
// Units: C, m/s, %, m (visibility, freezing level), mm (rain), cm (snow);
// conditions as Garmin Weather.CONDITION_* numbers; tmd 0 = Sunday.
(:background)
class WeatherService extends System.ServiceDelegate {
    private var mLat;
    private var mLon;
    private var mResult;
    private var mAsk;                            // the last request: its lists name the values of the reply

    function initialize() {
        ServiceDelegate.initialize();
    }

    function onTemporalEvent() as Void {
        var loc = Application.Storage.getValue("loc");
        if (!(loc instanceof Lang.Array) || loc.size() < 2) {
            Background.exit(-1);                     // an error is sent as its number alone
            return;
        }
        mLat = loc[0];
        mLon = loc[1];
        // One request for everything the face shows: times as numbers and only the needed values,
        // which keeps the reply small enough for the background memory.
        ask(0, method(:onWeather));
    }

    // Sends request q (0 the forecast, 1 the air quality). Its address and fixed part come from a text that belongs to
    // the background process only (weather.xml): written in the code they took about 0.7 kB of the face's memory all
    // day, for a job of seconds.
    private function ask(q, back) as Void {
        var a = split(split(Application.loadResource(Rez.Strings.WxAsk) as Lang.String, "|")[q], ";");
        mAsk = { "latitude" => mLat, "longitude" => mLon };
        for (var i = 1; i < a.size(); i += 2) {
            mAsk[a[i]] = a[i + 1];
        }
        Communications.makeWebRequest(a[0], mAsk, {
                :method => Communications.HTTP_REQUEST_METHOD_GET,
                :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
            }, back);
    }

    // The parts of a text.
    private function split(s, by) {
        var a = [];
        var i = s.find(by);
        while (i != null) {
            a.add(s.substring(0, i));
            s = s.substring(i + 1, s.length());
            i = s.find(by);
        }
        a.add(s);
        return a;
    }

    function onWeather(code as Lang.Number, data as Lang.Dictionary or Lang.String or PersistedContent.Iterator or Null) as Void {
        if (code != 200 || !(data instanceof Lang.Dictionary)) {
            Background.exit(code);
            return;
        }
        var d = data as Lang.Dictionary;
        var res = new [58];                          // fixed positions, see the table above (far lighter than a dictionary)
        mResult = res;
        res[0] = Time.now().value();
        var c = d["current"];
        if (c instanceof Lang.Dictionary) {
            var ct = [ 1, 3, 4, 2, 8, 5, 6, 7, 9, 11 ]b;  // where each CUR value goes
            var cn = split(mAsk["current"], ",");
            for (var i = 0; i < 10; i += 1) {
                res[ct[i]] = c[cn[i]];
            }
            res[2] = cond(res[2]);
        }
        var h = d["hourly"];
        var r12 = 0.0;                                   // rain + showers (mm) and snowfall (cm), next 12 hours
        var s12 = 0.0;
        var n = split(mAsk["hourly"], ",");              // the hourly names: 0 temperature 1 code 2 chance 3 rain 4 showers
                                                         // 5 freezing level 6 snowfall 7 precipitation 8 gusts 9 UV index
        if (h instanceof Lang.Dictionary) {
            var q = new [9];                             // the values' lists, in that order
            for (var i = 0; i < 9; i += 1) {
                q[i] = h[n[i]];
            }
            var pop = q[2];
            res[14] = maxOf(pop, 1, 4);                    // rain chance, next 3 hours (index 0 is the hour just ended)
            res[10] = plus(at(q[3], 0), at(q[4], 0));   // rain + showers, last hour, mm (no snow)
            res[15] = at(q[0], 3);
            res[16] = cond(at(q[1], 3));
            res[17] = at(pop, 3);
            // 26: the thunderstorm start, set below from the weather codes (storm energy alone is no forecast)
            res[27] = at(q[5], 0);   // m
            res[37] = maxOf(q[8], 1, 3);    // strongest gust, the hour in progress and the next, m/s
            // one walk over the hours (at() is null past the end or for missing data): new snow, hours 1-24 (each
            // value is the hour before its time); rain + showers and snow, hours 1-12; the first thunderstorm hour
            // (codes 95-99), hours 0-6
            var sum = 0.0;
            for (var i = 0; i <= 24; i += 1) {
                var sv = at(q[6], i);
                if (i > 0 && sv != null) {
                    sum += sv;
                    if (i <= 12) {
                        s12 += sv;
                    }
                }
                if (i > 0 && i <= 12) {
                    var rv = plus(at(q[3], i), at(q[4], i));
                    if (rv != null) {
                        r12 += rv;
                    }
                }
                var cw = at(q[1], i);
                if (i <= 6 && cw != null && cw >= 95 && res[26] == null) {
                    res[26] = at(h["time"], i);
                }
                var tv = at(q[0], i);           // the coldest of hours 1-3 (instant values), for
                if (i > 0 && i <= 3 && tv != null && (res[38] == null || tv < res[38])) {   // a front by day
                    res[38] = tv;
                    res[39] = at(h["time"], i);
                }
            }
            if (q[6] instanceof Lang.Array) {
                res[28] = sum;
            }
        }
        var dl = d["daily"];
        if (dl instanceof Lang.Dictionary) {
            // pairs: DAY name, place in the summary; ten for today, nine for tomorrow, two for yesterday (each list
            // starts with yesterday: past_days=1, which leaves the hourly lists as they are)
            var dt = [ 1, 12, 2, 13, 6, 24, 4, 25, 7, 40, 8, 41, 9, 42, 0, 45, 10, 46, 11, 47,
                       1, 18, 2, 19, 0, 20, 3, 21, 4, 49, 9, 50, 6, 51, 11, 52, 10, 53, 1, 43, 2, 44 ]b;
            var dn = split(mAsk["daily"], ",");
            for (var i = 0; i < 42; i += 2) {
                res[dt[i + 1]] = at(dl[dn[dt[i]]], (i < 20) ? 1 : ((i < 38) ? 2 : 0));
            }
            res[25] = plus(res[25], at(dl[dn[5]], 1));   // rain + showers today, mm
            res[49] = plus(res[49], at(dl[dn[5]], 2));
            res[20] = cond(res[20]);
            res[45] = cond(res[45]);
            // when today's strongest gust, highest UV and high are due: the first highest hour left today, if no
            // earlier hour of the day beat it
            var end = at(dl["time"], 2);                 // midnight
            var pt = key(h, "time");
            for (var k = 0; k < 3 && end != null; k += 1) {
                var a = key(h, n[[ 8, 9, 0 ]b[k]]);
                var best = res[[ 42, 24, 12 ]b[k]];
                if (best != null) {
                    best -= 0.6;
                    for (var i = 1; i <= 24; i += 1) {
                        var v = at(a, i);
                        var t = at(pt, i);
                        if (v != null && t != null && t < end && v > best) {
                            best = v;
                            res[55 + k] = (k == 0) ? t - 3600 : t;   // a gust value is for the hour before its time
                        }
                    }
                }
            }
            var today = (Time.now().value() + System.getClockTime().timeZoneOffset) / 86400;
            res[22] = (today + 1 + 4) % 7;               // 1970-01-01 was a Thursday
        }
        var m = d["minutely_15"];
        var pr = key(m, n[7]);   // any precipitation (rain or snow)
        // Wet or dry now, and the time it changes: the 15-minute data for 2 hours, then the hourly weather codes
        // (51..99: drizzle, rain, snow, showers, thunderstorms) up to 12 hours ahead. 23: change time or null.
        // A 15-minute block is wet from 0.1 mm (trace amounts ignored). 34: whether the precipitation that matters
        // (the current one, or the coming one) is snow: from the forecast's snowfall, or the hourly weather code.
        // Native 15-minute forecasts exist only for the US (HRRR) and Central Europe (ICON-D2, AROME); elsewhere the
        // 15-minute data is hourly data spread out, so only the hourly forecast is used (boxes set a little inside
        // the real domains, as verified for Context Ahead). 36: 1 native, 0 hourly only.
        var fine = (mLat >= 25 && mLat <= 49 && mLon >= -125 && mLon <= -67)
                   || (mLat >= 43.5 && mLat <= 55.5 && mLon >= -4 && mLon <= 19.5);
        res[36] = fine ? 1 : 0;                      // (+2 below: freezing rain within the hour)
        var mt = key(m, "time");
        var sf = key(m, n[6]);
        var wet = null;
        var chg = null;
        var tEnd = 0;
        var from = 0;
        if (fine && pr instanceof Lang.Array && mt instanceof Lang.Array && pr.size() > 0 && mt.size() >= pr.size()) {
            wet = pr[0] != null && pr[0] >= 0.1;
            for (var k = 1; k < pr.size(); k += 1) {
                if (pr[k] != null && (pr[k] >= 0.1) != wet) {
                    var dry = true;                      // rain to dry counts only if the next blocks (75 min, as
                    for (var q = k + 1; wet && q < pr.size() && q <= k + 5; q += 1) {   // far as the data goes) stay dry
                        if (pr[q] != null && pr[q] >= 0.1) {
                            dry = false;
                        }
                    }
                    if (dry) {
                        chg = mt[k];
                        from = wet ? 0 : k;                // raining: the current block; dry: the block it starts
                        break;
                    }
                }
            }
            tEnd = mt[pr.size() - 1] + 900;
            if (sf instanceof Lang.Array && sf.size() > from && sf[from] != null && (wet || chg != null)) {
                res[34] = (sf[from] > 0) ? 1 : 0;
            }
        }
        var hc = key(h, n[1]);
        var ht = key(h, "time");
        var pa = key(h, n[7]);
        var c1 = at(hc, 1);
        if (c1 == 56 || c1 == 57 || c1 == 66 || c1 == 67) {
            res[36] += 2;                            // freezing drizzle or rain within the hour
        }
        if (chg == null && hc instanceof Lang.Array && ht instanceof Lang.Array && pa instanceof Lang.Array) {
            // from index 1: the hour in progress (index 0 is the hour that just ended, so "now" would lag an hour)
            for (var j = 1; j < hc.size() && j < ht.size() && j < pa.size() && j <= 12; j += 1) {
                if (hc[j] != null && pa[j] != null && ht[j] >= tEnd) {   // the hours after the 15-minute data
                    var w = pa[j] >= 0.3;                // wet from the hour's amount: codes 51+ include light drizzle
                    var s = (hc[j] >= 71 && hc[j] <= 77) || hc[j] == 85 || hc[j] == 86;   // snow codes
                    if (wet == null) {
                        wet = w;
                        res[34] = w ? (s ? 1 : 0) : null;
                    } else if (w != wet && !(wet && j + 1 < pa.size() && pa[j + 1] != null && pa[j + 1] >= 0.3)) {
                                                         // (rain to dry: the next hour dry too)
                        chg = w ? ht[j] : ht[j] - 3600;   // rain: by the end of its hour; dry: from the start of the dry hour
                        if (w) {
                            res[34] = s ? 1 : 0;     // the coming precipitation
                        }
                        break;
                    }
                }
            }
        }
        res[23] = chg;
        res[35] = (res[34] == 1) ? s12 : r12;    // the amount of the kind that falls (snow: cm, rain: mm)
        res[33] = (wet == null) ? null : (wet ? 1 : 0);
        d = null;
        // air quality and pollen (setting index, option): line 3, columns, rows, gauges, line-2 bar; and Context
        // (line 3 and big text), so its air warnings work without an air metric on the face
        if (!isSet([ 22, 32, 15, 38, 16, 38, 17, 38, 2, 17, 3, 17, 4, 17, 13, 16, 14, 16, 21, 14,
                     22, 38, 6, 16, 15, 44, 16, 44, 17, 44, 31, 32, 31, 38, 22, 47, 31, 47,
                     22, 54, 22, 55, 22, 56, 31, 54, 31, 55, 31, 56, 7, 18, 7, 19, 7, 20 ]b)) {   // + big text (31),
                                                 // + Context (47), + minutes (6), + the day outlook (54.., circle 18..)
            Background.exit(res);
            return;
        }
        ask(1, method(:onAir));
    }

    function onAir(code as Lang.Number, data as Lang.Dictionary or Lang.String or PersistedContent.Iterator or Null) as Void {
        var res = mResult;
        if (code != 200) {
            res[32] = code;                       // the face shows "AIR ERR" + code
        } else if (data instanceof Lang.Dictionary) {
            var c = (data as Lang.Dictionary)["current"];
            if (c instanceof Lang.Dictionary) {
                var an = split(mAsk["current"], ",");    // 0 European index, 1 US index, then the six pollen types
                // North America: the US index; flag 4: US words
                var us = mLon < -50 && mLat > 14 && c[an[1]] != null;
                if (us && res[36] != null) {
                    res[36] += 4;
                }
                var e = an[us ? 1 : 0];
                res[29] = level(c[e], us);
                var ah = key((data as Lang.Dictionary)["hourly"], e);
                res[48] = level(maxOf(ah, 0, 24), us);       // the worst hour of today and of tomorrow
                res[54] = level(maxOf(ah, 24, 48), us);
                // pollen (Europe, in season): the highest level of the six types, and which type it is
                var best = null;
                var type = 0;
                for (var i = 0; i < 6; i += 1) {
                    var v = c[an[i + 2]];
                    if (v != null) {
                        // grains/m3: trees (alder, birch, olive) moderate <100, high <=500; grasses and weeds
                        // moderate <30 (mugwort <50), high <=100; low <10, none <1
                        var tree = i == 0 || i == 1 || i == 4;
                        var lv = (v < 1) ? 0 : ((v < 10) ? 1 : ((v < (tree ? 100 : ((i == 3) ? 50 : 30))) ? 2
                                 : ((v <= (tree ? 500 : 100)) ? 3 : 4)));
                        if (best == null || lv > best) {
                            best = lv;
                            type = i;
                        }
                    }
                }
                res[30] = best;                    // 0 none, 1 low, 2 moderate, 3 high, 4 very high
                res[31] = type;                    // 0 alder, 1 birch, 2 grass, 3 mugwort, 4 olive, 5 ragweed
            }
        }
        Background.exit(res);
    }

    // An air quality index as a level 1..6, or null. European: 0-20 good, 20-40 fair, 40-60 moderate, 60-80 poor,
    // 80-100 very poor, above extremely poor. US (halved: 300 does not fit in a byte): 0-50 good, -100 moderate,
    // -150 unhealthy for sensitive groups, -200 unhealthy, -300 very unhealthy, above hazardous.
    private function level(e, us) {
        if (e == null) {
            return null;
        }
        var t = us ? [ 25, 50, 75, 100, 150 ]b : [ 19, 39, 59, 79, 100 ]b;
        if (us) {
            e = (e + 1) / 2;
        }
        var n = 0;
        while (n < 5 && e > t[n]) {
            n += 1;
        }
        return n + 1;
    }

    // Value list n of a part of the reply ("hourly" ...), or null.
    private function key(d, n) {
        return (d instanceof Lang.Dictionary) ? d[n] : null;
    }

    // Element i of an array, or null.
    private function at(a, i) {
        return (a instanceof Lang.Array && a.size() > i) ? a[i] : null;
    }

    // a + b, where either may be missing.
    private function plus(a, b) {
        return (a == null) ? b : ((b == null) ? a : a + b);
    }

    // Largest of elements from..to-1, or null.
    private function maxOf(a, from, to) {
        var best = null;
        for (var i = from; i < to; i += 1) {
            var v = at(a, i);
            if (v != null && (best == null || v > best)) {
                best = v;
            }
        }
        return best;
    }

    // WMO weather code -> Garmin Weather.CONDITION_* number (the face's icons).
    private function cond(w) {
        if (w == null) {
            return null;
        }
        // pairs: codes below this, condition. Clear, mainly clear, partly cloudy, overcast, fog, drizzle, freezing drizzle,
        // rain, light rain, rain, heavy rain, freezing rain, snow, light / plain / heavy / plain showers, snow showers;
        // the rest: thunderstorm
        var t = [ 1, 0, 3, 1, 4, 20, 50, 8, 56, 31, 60, 49, 61, 3, 62, 14, 65, 3, 66, 15, 70, 49, 80, 4,
                  81, 14, 82, 3, 83, 15, 85, 3, 90, 4, 255, 6 ]b;
        var i = 0;
        while (w >= t[i]) {
            i += 2;
        }
        return t[i + 1];
    }

    // True when any (setting index, option) pair holds: the setting (storage name "k" + index) has that option.
    private function isSet(t) {
        for (var i = 0; i < t.size(); i += 2) {
            if (Application.Properties.getValue("k" + t[i]) == t[i + 1]) {
                return true;
            }
        }
        return false;
    }
}
