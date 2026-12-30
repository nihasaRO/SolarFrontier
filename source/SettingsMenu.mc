import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// On-watch settings: all settings and every option, in one view with three levels (groups, the settings of a
// group with their current values, the options of one setting). No stacked menus and no stored label cache:
// one page of labels is loaded at a time, only to look one up.
// UP/DOWN move, GPS opens or saves, BACK cancels or goes up; BACK at the top lets the watch close the settings.
// Based on the compact design suggested in the ChatGPT review (Build 3).
class MenuView extends WatchUi.View {
    private var mFace;           // the watch face, told when the settings close
    private var mLevel = 0;      // 0 groups, 1 settings, 2 options
    private var mGroup = 0;
    private var mItem = 0;
    private var mOption = 0;
    private var mKey = 0;        // the setting being shown or edited
    private var mStored = 0;     // the stored value of the highlighted option
    private var mSaved = 0;      // the setting's value when it was shown or opened
    private var mHour = -1;      // countdown time: the chosen hour while picking the minutes, -1 while picking hours
    private var mHead = "SETTINGS";
    private var mEntry = "";
    private var mValue = "";     // level 1: the current value; level 2: CURRENT when it is the stored one
    private var mItems;          // the settings grouped by theme, only while the menu exists
    private var mStarts;         // where each group starts in mItems, and the end

    function initialize(face) {
        View.initialize();
        mFace = face;
        // Settings grouped by the part of the face, from the top down. The menu lists the group titles; the Garmin Connect
        // app has its own titles, in the same order (tools/make_project.py reads this list). The wrist raise extras stand
        // in two groups here, where they are looked for; on the phone only once (WATCH_ONLY there).
        mItems = [ 5,  0, 19, 1, 20, 21, 32, 22,  7,  23, 6, 11, 8,  13, 14, 25, 24,
                   12, 18, 31, 15, 16, 17, 2, 3, 4, 24,  9,  30, 26, 27, 28, 29,  33 ]b;
        mStarts = [ 0, 1, 8, 9, 13, 17, 27, 28, 33, 34 ]b;
        show();
    }

    private function count() {
        if (mLevel == 0) {
            return mStarts.size() - 1;
        }
        if (mLevel == 1) {
            return mStarts[mGroup + 1] - mStarts[mGroup];
        }
        if (mKey == Cfg.CD_TIME) {
            return (mHour < 0) ? 24 : 4;           // hours, then quarter hours
        }
        return Cfg.COUNTS[mKey];
    }

    function step(d) as Void {
        var n = count();
        if (mLevel == 0) {
            mGroup = (mGroup + d + n) % n;
        } else if (mLevel == 1) {
            mItem = (mItem + d + n) % n;
        } else {
            mOption = (mOption + d + n) % n;
        }
        show();
    }

    // Finds option position p, or (p -1) the option with the stored value v; sets mStored and mEntry, returns the
    // position. An option is two digits of stored value, two digits of label length, then the label, in the phone
    // settings' order; a list may run on into the next page. One page is loaded at a time, and none is kept.
    private function find(p, v) {
        if (mKey == Cfg.CD_TIME) {
            if (p < 0) {
                p = v / 4;
            }
            var h = (mHour < 0) ? p : mHour;
            var q = (mHour < 0) ? mSaved % 4 : p;
            mStored = h * 4 + q;
            mEntry = h.format("%02d") + ":" + (q * 15).format("%02d");
            return p;
        }
        var from = SetText.start(mKey);
        var page = from[0];
        var s = SetText.page(page);
        var at = 0;
        for (var pos = -from[1]; pos < Cfg.COUNTS[mKey]; pos += 1) {
            if (at >= s.length()) {
                s = null;                          // never two pages at once
                page += 1;
                s = SetText.page(page);
                at = 0;
            }
            var len = s.substring(at + 2, at + 4).toNumber();
            mStored = s.substring(at, at + 2).toNumber();
            if (pos >= 0 && (pos == p || mStored == v)) {
                mEntry = s.substring(at + 4, at + 4 + len);
                return pos;
            }
            at += 4 + len;
        }
        return 0;
    }

    // Opens the setting at the current item: its stored value.
    private function open() as Void {
        mKey = mItems[mStarts[mGroup] + mItem];
        mSaved = Cfg.get(mKey);
        mHour = -1;
    }

    private function show() as Void {
        mValue = "";
        if (mLevel == 0) {
            mHead = "SETTINGS";
            mEntry = SetText.group(mGroup);
        } else if (mLevel == 1) {
            mHead = SetText.group(mGroup);
            open();
            find(-1, mSaved);
            mValue = mEntry;
            mEntry = SetText.title(mKey);
        } else {
            find(mOption, -1);
            if (mStored == mSaved) {
                mValue = "CURRENT";
            }
        }
        WatchUi.requestUpdate();
    }

    function select() as Void {
        if (mLevel == 0) {
            mLevel = 1;
            mItem = 0;
        } else if (mLevel == 1) {
            open();
            mHead = SetText.title(mKey);
            mOption = find(-1, mSaved);
            mLevel = 2;
        } else if (mKey == Cfg.CD_TIME && mHour < 0) {
            mHour = mOption;                       // hour chosen: now the minutes
            mOption = mSaved % 4;
        } else {
            Cfg.set(mKey, mStored);
            mLevel = 1;
        }
        show();
    }

    // BACK in a picker cancels without saving; at the top, false lets the watch close the settings.
    function back() as Lang.Boolean {
        if (mLevel == 0) {
            return false;
        }
        if (mLevel == 2) {
            mLevel = 1;
        } else {
            mLevel = 0;
        }
        show();
        return true;
    }

    function onHide() as Void {
        mEntry = "";
        mHead = "";
        mValue = "";
        if (mFace != null) {
            mFace.behindMenu = false;              // the face draws again, after one skipped redraw
            mFace.skipOnce = true;                 // so the settings are released first
        }
    }

    // Centred text; the main line takes the largest system font that fits 150 px (measured: proportional fonts).
    private function line(dc as Graphics.Dc, y, big, text) as Void {
        var f = big ? Graphics.FONT_SMALL : Graphics.FONT_XTINY;
        if (big && dc.getTextWidthInPixels(text, f) > 150) {
            f = Graphics.FONT_TINY;
        }
        if (big && dc.getTextWidthInPixels(text, f) > 150) {
            f = Graphics.FONT_XTINY;
        }
        dc.drawText(88, y, f, text, Graphics.TEXT_JUSTIFY_CENTER);
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        line(dc, 62, false, mHead);      // below the round sub-screen
        dc.drawLine(26, 81, 150, 81);
        line(dc, 92, true, mEntry);
        line(dc, 122, false, mValue);
        dc.drawLine(30, 148, 146, 148);
        var pos = (mLevel == 0) ? mGroup : ((mLevel == 1) ? mItem : mOption);
        dc.drawText(88, 151, Graphics.FONT_XTINY, (pos + 1).format("%d") + "/" + count().format("%d"),
                    Graphics.TEXT_JUSTIFY_CENTER);
    }
}

class MenuDelegate extends WatchUi.BehaviorDelegate {
    private var mMenu;

    function initialize(menu) {
        BehaviorDelegate.initialize();
        mMenu = menu;
    }

    function onNextPage() {
        mMenu.step(1);
        return true;
    }

    function onPreviousPage() {
        mMenu.step(-1);
        return true;
    }

    function onSelect() {
        mMenu.select();
        return true;
    }

    function onBack() {
        return mMenu.back();
    }
}
