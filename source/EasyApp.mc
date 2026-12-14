import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class EasyApp extends Application.AppBase {

    private var _view as EasyView?;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        _view = new EasyView();
        return [_view];
    }

    // Einstellungsmenü direkt auf der Uhr
    // (UP gedrückt halten -> Watchface -> Easy -> Anpassen)
    function getSettingsView() {
        return [new EasySettingsMenu(), new EasySettingsDelegate()];
    }

    // Wird aufgerufen, wenn die Einstellungen in der Garmin-Connect-App geändert wurden
    function onSettingsChanged() as Void {
        if (_view != null) {
            _view.loadSettings();
        }
        WatchUi.requestUpdate();
    }
}
