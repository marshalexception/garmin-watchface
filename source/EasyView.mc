import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;
import Toybox.WatchUi;

// Werte müssen zu resources/settings/settings.xml passen
enum {
    FIELD_NONE = 0,
    FIELD_DATE = 1,
    FIELD_DATE_WEEKDAY = 2,
    FIELD_HEART_RATE = 3,
    FIELD_STEPS = 4,
    FIELD_BATTERY = 5,
    FIELD_CALORIES = 6,
    FIELD_DISTANCE = 7,
    FIELD_FLOORS = 8,
    FIELD_BODY_BATTERY = 9,
    FIELD_STRESS = 10,
    FIELD_TEMPERATURE = 11,
    FIELD_ACTIVE_MINUTES = 12,
    FIELD_NOTIFICATIONS = 13
}

// Reihenfolge = Listeneinträge 0..9 in settings.xml (99 = eigene Hex-Farbe)
const MINUTE_COLORS = [
    0xFF1493, // Pink
    0xFF2A2A, // Rot
    0xFF8C00, // Orange
    0xFFD700, // Gelb
    0x2EE06A, // Grün
    0x00D2C8, // Türkis
    0x2A8CFF, // Blau
    0xA64DFF, // Lila
    0xFFFFFF, // Weiß
    0x8CFFCF  // Mint
];
const COLOR_INDEX_CUSTOM = 99;

const TEXT_COLOR = 0xFFFFFF;
const RING_BG_COLOR = 0x2A2A2A;
const GRADIENT_START_COLOR = 0x3A3A3A;

class EasyView extends WatchUi.WatchFace {

    private var _topField = FIELD_DATE;
    private var _bottomField = FIELD_HEART_RATE;
    private var _minuteColor = 0xFF1493;
    private var _showRing = true;
    private var _showIcons = true;

    private var _heart;
    private var _timeFont;

    private var _isSleeping = false;
    private var _burnInProtection = false;

    function initialize() {
        WatchFace.initialize();
        _heart = WatchUi.loadResource(Rez.Drawables.Heart);
        _timeFont = WatchUi.loadResource(Rez.Fonts.TimeDigits);
        var ds = System.getDeviceSettings();
        if (ds has :requiresBurnInProtection) {
            _burnInProtection = ds.requiresBurnInProtection;
        }
        loadSettings();
    }

    // ------------------------------------------------------------------
    // Einstellungen
    // ------------------------------------------------------------------

    function loadSettings() as Void {
        _topField = readNumber("TopField", FIELD_DATE);
        _bottomField = readNumber("BottomField", FIELD_HEART_RATE);
        _showRing = readBoolean("ShowStepRing", true);
        _showIcons = readBoolean("ShowIcons", true);

        var colorIndex = readNumber("MinuteColor", 0);
        var color = null;
        if (colorIndex == COLOR_INDEX_CUSTOM) {
            color = parseHexColor(readValue("CustomColor"));
        } else if (colorIndex >= 0 && colorIndex < MINUTE_COLORS.size()) {
            color = MINUTE_COLORS[colorIndex];
        }
        _minuteColor = (color != null) ? color : MINUTE_COLORS[0];
    }

    private function readValue(key as String) {
        try {
            return Application.Properties.getValue(key);
        } catch (e) {
            return null;
        }
    }

    private function readNumber(key as String, def as Number) as Number {
        var v = readValue(key);
        if (v instanceof Number) {
            return v;
        }
        if (v instanceof String) {
            var n = v.toNumber();
            if (n != null) {
                return n;
            }
        }
        return def;
    }

    private function readBoolean(key as String, def as Boolean) as Boolean {
        var v = readValue(key);
        if (v instanceof Boolean) {
            return v;
        }
        return def;
    }

    // "FF1493" oder "#FF1493" -> 0xFF1493, sonst null
    private function parseHexColor(value) as Number? {
        if (value == null) {
            return null;
        }
        var str = value.toString().toUpper();
        if (str.length() > 0 && str.substring(0, 1).equals("#")) {
            str = str.substring(1, str.length());
        }
        if (str.length() != 6) {
            return null;
        }
        var chars = str.toCharArray();
        var result = 0;
        for (var i = 0; i < chars.size(); i++) {
            var c = chars[i].toNumber();
            var digit;
            if (c >= 48 && c <= 57) {          // 0-9
                digit = c - 48;
            } else if (c >= 65 && c <= 70) {   // A-F
                digit = c - 55;
            } else {
                return null;
            }
            result = result * 16 + digit;
        }
        return result;
    }

    // ------------------------------------------------------------------
    // Zeichnen
    // ------------------------------------------------------------------

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }

        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var cy = h / 2;

        // Always-On auf AMOLED: nur Uhrzeit, klein und leicht verschoben (Einbrennschutz)
        if (_isSleeping && _burnInProtection) {
            drawLowPower(dc, cx, cy);
            return;
        }

        if (_showRing) {
            drawStepRing(dc, w, cx, cy);
        }

        drawStackedTime(dc, cx, cy, h);
        drawField(dc, _topField, cx, (h * 0.15).toNumber());
        drawField(dc, _bottomField, cx, (h * 0.85).toNumber());
    }

    // Stunden oben in Weiß, Minuten darunter mit Verlauf von Dunkelgrau zur
    // Minutenfarbe. Die Stunden überlappen die Minuten leicht.
    private function drawStackedTime(dc as Graphics.Dc, cx as Number, cy as Number, h as Number) as Void {
        var clock = System.getClockTime();
        var hour = clock.hour;
        if (!System.getDeviceSettings().is24Hour) {
            hour = hour % 12;
            if (hour == 0) {
                hour = 12;
            }
        }
        var hourStr = hour.format("%02d");
        var minStr = clock.min.format("%02d");

        var fh = dc.getFontHeight(_timeFont);
        var minTop = cy - (h * 0.016).toNumber();
        var hourTop = cy + (h * 0.016).toNumber() - fh;
        var just = Graphics.TEXT_JUSTIFY_CENTER;

        // Verlauf: gleicher Text in schmalen Streifen, jeder mit eigener Farbe
        var band = 2;
        for (var i = 0; i < fh; i += band) {
            dc.setClip(0, minTop + i, dc.getWidth(), band);
            dc.setColor(mixColor(GRADIENT_START_COLOR, _minuteColor, i.toFloat() / fh), Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, minTop, _timeFont, minStr, just);
        }
        dc.clearClip();

        dc.setColor(TEXT_COLOR, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, hourTop, _timeFont, hourStr, just);
    }

    // t = 0.0 -> from, t = 1.0 -> to
    private function mixColor(from as Number, to as Number, t as Float) as Number {
        var result = 0;
        for (var shift = 16; shift >= 0; shift -= 8) {
            var a = (from >> shift) & 0xFF;
            var b = (to >> shift) & 0xFF;
            result |= (a + ((b - a) * t).toNumber()) << shift;
        }
        return result;
    }

    // Einzeilige Uhrzeit für den Always-On-Modus
    private function drawTime(dc as Graphics.Dc, cx as Number, cy as Number, font) as Void {
        var clock = System.getClockTime();
        var hour = clock.hour;
        var hourStr;
        if (System.getDeviceSettings().is24Hour) {
            hourStr = hour.format("%02d");
        } else {
            hour = hour % 12;
            if (hour == 0) {
                hour = 12;
            }
            hourStr = hour.format("%d");
        }
        var minStr = clock.min.format("%02d");
        var colon = ":";

        var wHour = dc.getTextWidthInPixels(hourStr, font);
        var wColon = dc.getTextWidthInPixels(colon, font);
        var wMin = dc.getTextWidthInPixels(minStr, font);
        var x = cx - (wHour + wColon + wMin) / 2;
        var just = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;

        dc.setColor(TEXT_COLOR, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, cy, font, hourStr, just);
        x += wHour;
        dc.drawText(x, cy, font, colon, just);
        x += wColon;
        dc.setColor(_minuteColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, cy, font, minStr, just);
    }

    private function drawLowPower(dc as Graphics.Dc, cx as Number, cy as Number) as Void {
        // Jede Minute ein anderer Versatz, damit keine Pixel dauerhaft leuchten
        var offsets = [[0, 0], [-6, -6], [6, 6], [-6, 6], [6, -6]];
        var o = offsets[System.getClockTime().min % offsets.size()];
        drawTime(dc, cx + o[0], cy + o[1], Graphics.FONT_NUMBER_MEDIUM);
    }

    private function drawStepRing(dc as Graphics.Dc, w as Number, cx as Number, cy as Number) as Void {
        var info = ActivityMonitor.getInfo();
        var steps = (info.steps != null) ? info.steps : 0;
        var goal = (info.stepGoal != null && info.stepGoal > 0) ? info.stepGoal : 10000;
        var pct = steps.toFloat() / goal.toFloat();
        if (pct > 1.0) {
            pct = 1.0;
        }

        var pen = w / 38;
        if (pen < 4) {
            pen = 4;
        }
        var r = w / 2 - pen / 2 - 1;

        dc.setPenWidth(pen);
        dc.setColor(RING_BG_COLOR, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(cx, cy, r);

        dc.setColor(_minuteColor, Graphics.COLOR_TRANSPARENT);
        if (pct >= 0.999) {
            dc.drawCircle(cx, cy, r);
        } else if (pct > 0.003) {
            // Start bei 12 Uhr (90°), im Uhrzeigersinn
            var endDeg = (90 - 360 * pct).toNumber();
            if (endDeg < 0) {
                endDeg += 360;
            }
            dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, 90, endDeg);
        }
        dc.setPenWidth(1);
    }

    private function drawField(dc as Graphics.Dc, type as Number, cx as Number, y as Number) as Void {
        if (type == FIELD_NONE) {
            return;
        }
        var text = getFieldText(type);
        var font = Graphics.FONT_SMALL;
        var fh = dc.getFontHeight(font);
        var tw = dc.getTextWidthInPixels(text, font);

        var hasIcon = _showIcons && (type == FIELD_HEART_RATE || type == FIELD_BATTERY);
        var iconW = 0;
        var gap = 0;
        if (hasIcon) {
            iconW = (type == FIELD_HEART_RATE) ? _heart.getWidth() : (fh * 0.55).toNumber();
            gap = (fh * 0.15).toNumber();
        }
        var x = cx - (iconW + gap + tw) / 2;

        dc.setColor(TEXT_COLOR, Graphics.COLOR_TRANSPARENT);
        if (!hasIcon) {
            // kein Symbol
        } else if (type == FIELD_HEART_RATE) {
            // Grafik ist weiß und bekommt hier die Farbe von Minuten und Ring (ab API 4.2.1)
            var iconY = y - _heart.getHeight() / 2;
            if (dc has :drawBitmap2) {
                dc.drawBitmap2(x, iconY, _heart, {:tintColor => _minuteColor});
            } else {
                dc.drawBitmap(x, iconY, _heart);
            }
        } else if (type == FIELD_BATTERY) {
            drawBatteryIcon(dc, x, y, iconW);
        }
        dc.drawText(x + iconW + gap, y, font, text,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function drawBatteryIcon(dc as Graphics.Dc, x as Number, y as Number, iconW as Number) as Void {
        var bh = (iconW * 0.55).toNumber();
        var nub = 2;
        var bw = iconW - nub;
        var top = y - bh / 2;
        dc.setPenWidth(2);
        dc.drawRectangle(x, top, bw, bh);
        dc.fillRectangle(x + bw, top + bh / 4, nub, bh / 2);
        dc.setPenWidth(1);
        var level = System.getSystemStats().battery / 100.0;
        var fillW = ((bw - 6) * level).toNumber();
        if (fillW > 0) {
            dc.fillRectangle(x + 3, top + 3, fillW, bh - 6);
        }
    }

    // ------------------------------------------------------------------
    // Daten
    // ------------------------------------------------------------------

    private function getFieldText(type as Number) as String {
        var na = "--";
        if (type == FIELD_DATE || type == FIELD_DATE_WEEKDAY) {
            var d = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
            if (type == FIELD_DATE) {
                return Lang.format("$1$ $2$", [d.month, d.day]);
            }
            return Lang.format("$1$ $2$ $3$", [d.day_of_week, d.day, d.month]);
        }
        if (type == FIELD_HEART_RATE) {
            var hr = getHeartRate();
            return (hr != null) ? hr.toString() : na;
        }
        if (type == FIELD_BATTERY) {
            return System.getSystemStats().battery.format("%d") + "%";
        }
        if (type == FIELD_BODY_BATTERY) {
            var bb = getBodyBattery();
            return loadString(Rez.Strings.LabelBodyBattery) + " " + ((bb != null) ? bb.toString() : na);
        }
        if (type == FIELD_STRESS) {
            var st = getStress();
            return loadString(Rez.Strings.LabelStress) + " " + ((st != null) ? st.toString() : na);
        }
        if (type == FIELD_TEMPERATURE) {
            return getTemperature();
        }
        if (type == FIELD_NOTIFICATIONS) {
            var n = System.getDeviceSettings().notificationCount;
            return n.toString() + " " + loadString(Rez.Strings.LabelNotif);
        }

        var info = ActivityMonitor.getInfo();
        if (type == FIELD_STEPS) {
            return (info.steps != null) ? info.steps.toString() : na;
        }
        if (type == FIELD_CALORIES) {
            return (info.calories != null) ? info.calories.toString() + " kcal" : na;
        }
        if (type == FIELD_DISTANCE) {
            var cm = info.distance;
            if (cm == null) {
                return na;
            }
            if (System.getDeviceSettings().distanceUnits == System.UNIT_STATUTE) {
                return (cm / 160934.4).format("%.1f") + " mi";
            }
            return (cm / 100000.0).format("%.1f") + " km";
        }
        if (type == FIELD_FLOORS) {
            if (info has :floorsClimbed && info.floorsClimbed != null) {
                return info.floorsClimbed.toString() + " " + loadString(Rez.Strings.LabelFloors);
            }
            return na;
        }
        if (type == FIELD_ACTIVE_MINUTES) {
            if (info has :activeMinutesWeek && info.activeMinutesWeek != null) {
                return info.activeMinutesWeek.total.toString() + " " + loadString(Rez.Strings.LabelActive);
            }
            return na;
        }
        return "";
    }

    private function loadString(id) as String {
        return WatchUi.loadResource(id) as String;
    }

    private function getHeartRate() as Number? {
        var act = Activity.getActivityInfo();
        if (act != null && act.currentHeartRate != null) {
            return act.currentHeartRate;
        }
        if (ActivityMonitor has :getHeartRateHistory) {
            var sample = ActivityMonitor.getHeartRateHistory(1, true).next();
            if (sample != null && sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                return sample.heartRate;
            }
        }
        return null;
    }

    private function getBodyBattery() as Number? {
        if ((Toybox has :SensorHistory) && (SensorHistory has :getBodyBatteryHistory)) {
            var sample = SensorHistory.getBodyBatteryHistory({:period => 1}).next();
            if (sample != null && sample.data != null) {
                return sample.data.toNumber();
            }
        }
        return null;
    }

    private function getStress() as Number? {
        if ((Toybox has :SensorHistory) && (SensorHistory has :getStressHistory)) {
            var sample = SensorHistory.getStressHistory({:period => 1}).next();
            if (sample != null && sample.data != null) {
                return sample.data.toNumber();
            }
        }
        return null;
    }

    private function getTemperature() as String {
        if (Toybox has :Weather) {
            var cond = Weather.getCurrentConditions();
            if (cond != null && cond.temperature != null) {
                var t = cond.temperature.toFloat();
                if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) {
                    return (t * 9.0 / 5.0 + 32.0).format("%d") + "°F";
                }
                return t.format("%d") + "°C";
            }
        }
        return "--";
    }

    // ------------------------------------------------------------------
    // Sleep / Always-On
    // ------------------------------------------------------------------

    function onEnterSleep() as Void {
        _isSleeping = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _isSleeping = false;
        WatchUi.requestUpdate();
    }
}
