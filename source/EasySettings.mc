import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// ----------------------------------------------------------------------
// Einstellungsmenü direkt auf der Uhr
// ----------------------------------------------------------------------

// Reihenfolge = FIELD_*-Werte (0..13)
function fieldLabelIds() as Array {
    return [
        Rez.Strings.FieldNone, Rez.Strings.FieldDate, Rez.Strings.FieldDateWeekday,
        Rez.Strings.FieldHeartRate, Rez.Strings.FieldSteps, Rez.Strings.FieldBattery,
        Rez.Strings.FieldCalories, Rez.Strings.FieldDistance, Rez.Strings.FieldFloors,
        Rez.Strings.FieldBodyBattery, Rez.Strings.FieldStress, Rez.Strings.FieldTemperature,
        Rez.Strings.FieldActiveMinutes, Rez.Strings.FieldNotifications
    ];
}

// Reihenfolge = MINUTE_COLORS
function colorLabelIds() as Array {
    return [
        Rez.Strings.ColorPink, Rez.Strings.ColorRed, Rez.Strings.ColorOrange,
        Rez.Strings.ColorYellow, Rez.Strings.ColorGreen, Rez.Strings.ColorTurquoise,
        Rez.Strings.ColorBlue, Rez.Strings.ColorPurple, Rez.Strings.ColorWhite,
        Rez.Strings.ColorMint
    ];
}

function rezString(id) as String {
    return WatchUi.loadResource(id) as String;
}

function settingNumber(key as String, def as Number) as Number {
    var v = null;
    try {
        v = Application.Properties.getValue(key);
    } catch (e) {
        v = null;
    }
    return (v instanceof Number) ? v : def;
}

function settingBoolean(key as String, def as Boolean) as Boolean {
    var v = null;
    try {
        v = Application.Properties.getValue(key);
    } catch (e) {
        v = null;
    }
    return (v instanceof Boolean) ? v : def;
}

function fieldName(index as Number) as String {
    var ids = fieldLabelIds();
    if (index < 0 || index >= ids.size()) {
        index = 0;
    }
    return rezString(ids[index]);
}

function colorName(index as Number) as String {
    if (index == COLOR_INDEX_CUSTOM) {
        return rezString(Rez.Strings.ColorCustom);
    }
    var ids = colorLabelIds();
    if (index < 0 || index >= ids.size()) {
        index = 0;
    }
    return rezString(ids[index]);
}

// Farbe für die Vorschau im Menü (eigene Hex-Farbe wird nur als Grau angedeutet)
function swatchColor(index as Number) as Number {
    if (index >= 0 && index < MINUTE_COLORS.size()) {
        return MINUTE_COLORS[index];
    }
    return 0x888888;
}

// Neue Werte sofort im Watchface übernehmen
function applySettings() as Void {
    var app = Application.getApp();
    if (app instanceof EasyApp) {
        app.onSettingsChanged();
    }
}

// Farbiger Kreis als Symbol in Menüeinträgen
class ColorSwatch extends WatchUi.Drawable {
    private var _color as Number;

    function initialize(color as Number) {
        Drawable.initialize({});
        _color = color;
    }

    function draw(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var r = ((w < h) ? w : h) / 2 - 2;
        if (r < 3) {
            r = 3;
        }
        dc.setColor(_color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(w / 2, h / 2, r);
    }
}

// ---------------- Hauptmenü ----------------

class EasySettingsMenu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({:title => rezString(Rez.Strings.AppName)});

        addItem(new WatchUi.MenuItem(rezString(Rez.Strings.TopFieldTitle),
            fieldName(settingNumber("TopField", FIELD_DATE)), "TopField", null));
        addItem(new WatchUi.MenuItem(rezString(Rez.Strings.BottomFieldTitle),
            fieldName(settingNumber("BottomField", FIELD_HEART_RATE)), "BottomField", null));

        var colorIndex = settingNumber("MinuteColor", 0);
        addItem(new WatchUi.IconMenuItem(rezString(Rez.Strings.MinuteColorTitle),
            colorName(colorIndex), "MinuteColor", new ColorSwatch(swatchColor(colorIndex)), null));

        addItem(new WatchUi.ToggleMenuItem(rezString(Rez.Strings.ShowStepRingTitle),
            null, "ShowStepRing", settingBoolean("ShowStepRing", true), null));
        addItem(new WatchUi.ToggleMenuItem(rezString(Rez.Strings.ShowIconsTitle),
            null, "ShowIcons", settingBoolean("ShowIcons", true), null));
    }
}

class EasySettingsDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId() as String;

        if (item instanceof WatchUi.ToggleMenuItem) {
            Application.Properties.setValue(id, item.isEnabled());
            applySettings();
            return;
        }

        if (id.equals("MinuteColor")) {
            WatchUi.pushView(new ColorPickerMenu(), new ColorPickerDelegate(item), WatchUi.SLIDE_LEFT);
        } else {
            WatchUi.pushView(new FieldPickerMenu(id, item.getLabel()), new FieldPickerDelegate(id, item),
                WatchUi.SLIDE_LEFT);
        }
    }
}

// ---------------- Auswahl Datenfeld ----------------

class FieldPickerMenu extends WatchUi.Menu2 {
    function initialize(key as String, title as String) {
        Menu2.initialize({:title => title});
        var ids = fieldLabelIds();
        for (var i = 0; i < ids.size(); i++) {
            addItem(new WatchUi.MenuItem(rezString(ids[i]), null, i, null));
        }
        var current = settingNumber(key, 0);
        if (current >= 0 && current < ids.size()) {
            setFocus(current);
        }
    }
}

class FieldPickerDelegate extends WatchUi.Menu2InputDelegate {
    private var _key as String;
    private var _parentItem as WatchUi.MenuItem;

    function initialize(key as String, parentItem as WatchUi.MenuItem) {
        Menu2InputDelegate.initialize();
        _key = key;
        _parentItem = parentItem;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var value = item.getId() as Number;
        Application.Properties.setValue(_key, value);
        _parentItem.setSubLabel(fieldName(value));
        applySettings();
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

// ---------------- Auswahl Farbe ----------------

class ColorPickerMenu extends WatchUi.Menu2 {
    function initialize() {
        Menu2.initialize({:title => rezString(Rez.Strings.MinuteColorTitle)});
        var ids = colorLabelIds();
        for (var i = 0; i < ids.size(); i++) {
            addItem(new WatchUi.IconMenuItem(rezString(ids[i]), null, i,
                new ColorSwatch(MINUTE_COLORS[i]), null));
        }
        var current = settingNumber("MinuteColor", 0);
        if (current >= 0 && current < ids.size()) {
            setFocus(current);
        }
    }
}

class ColorPickerDelegate extends WatchUi.Menu2InputDelegate {
    private var _parentItem as WatchUi.MenuItem;

    function initialize(parentItem as WatchUi.MenuItem) {
        Menu2InputDelegate.initialize();
        _parentItem = parentItem;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var index = item.getId() as Number;
        Application.Properties.setValue("MinuteColor", index);
        _parentItem.setSubLabel(colorName(index));
        if (_parentItem instanceof WatchUi.IconMenuItem) {
            _parentItem.setIcon(new ColorSwatch(swatchColor(index)));
        }
        applySettings();
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
